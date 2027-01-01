shader_type spatial;
// Le aure di classe (aura_via.gd): quello che gira attorno a chi le accende, in una mesh sola. Cose vere dipinte a mano con la loro pelle (pelli_antiche), e dietro a ognuna il suo fuoco, fatto col pennello.
// (Erano figure di luce velata: di giorno i pugnali non si vedevano, e le anime si tiravano dietro un cono verde di plastica.)
//   UV2.x  0 il corpo · 1 la fiamma che gli resta indietro, piegata sul giro · 2 una lingua che sale da terra · 3 una piuma che cade · 4 una lingua della vampata, quando si accende · 5 una lingua sul ferro di una spada (UV2.y: a che punto della lama)
// COLOR: r·16 quale figura, g quanto scotta lì, b quanto è sporca, a·8 la sua pelle. UV: di traverso (-1..1 nelle fiamme, metri per metro di figura nei corpi) e per il lungo.
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform vec3 colore : source_color = vec3(1.0, 0.3, 0.1);          // quello che arde
uniform vec3 corpo : source_color = vec3(0.4, 0.4, 0.4);           // la materia
uniform vec4 giro[16];                    // raggio, quota, velocità (col verso), fase: uno per figura
uniform float appese = 1.0;               // 1: stanno dritte con la punta in giù · 0: volano di punta lungo il giro
uniform float misura = 1.0;               // quanto è lunga una figura, in metri
uniform vec2 fiamma_m = vec2(0.3, 0.6);   // mezza larga e quanto lunga la fiamma dietro, in metri
uniform float lingue_alte = 0.8;
uniform float nera = 0.0;                 // 1: la fiamma è d'inchiostro, col colore solo in fondo
uniform float rotola = 0.0;
global uniform float notte;
instance uniform vec4 stato = vec4(0.0);          // il suo tempo, quanto è preso a combattere, e di quanto resta indietro quando si corre
instance uniform vec2 pende = vec2(0.0);           // il suolo sotto: di quanto sale andando a destra e avanti (le lingue escono da lì, non da un piano)
instance uniform float nata = 1.0;                // 0 ancora nel petto, 1 al suo posto
instance uniform float vampa = 0.0;               // appena accesa: un giro di lingue vere divampa da terra e si allarga, 1 → 0

varying vec3 dati;
varying vec2 uvm;
varying flat float chi;
varying flat int pelle;
varying flat int cosa;

float sboccia(float x) { x = clamp(x, 0.0, 1.0) - 1.0; return 1.0 + 2.2 * x * x * x + 1.2 * x * x; }          // va un poco oltre e torna

// Il giro pende dalla parte di chi guarda: bassi di qua, alti di là. Così girando non passano mai davanti alla schiena di chi gioca.
float quota(float a, float y, vec3 occhio) {
	float di_qua = dot(vec2(sin(a), cos(a)), occhio.xz) / max(length(occhio.xz), 0.01);
	return max(y - 0.52 * di_qua, appese > 0.5 ? misura * 0.58 : 0.30);
}

// … e davanti a lui ci passano in fretta: il giro rallenta di là e corre di qua
float di_corsa(float a, vec3 occhio) { return a + 0.55 * sin(a - atan(occhio.x, occhio.z)); }

void vertex() {
	int i = int(COLOR.r * 16.0 + 0.5);
	float k = float(i), q = sboccia(nata * 1.7 - 0.10 * k), lotta_qui = stato.y, t = stato.x;
	vec4 g = giro[i];
	chi = k * 3.1 + 0.7;
	cosa = int(UV2.x + 0.5);
	pelle = int(COLOR.a * 8.0 + 0.5);
	dati = vec3(COLOR.g, COLOR.b, lotta_qui);
	uvm = UV;
	vec3 occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float verso = sign(g.z), a0 = g.w * 6.28318 + t * g.z, a = cosa == 2 ? a0 : di_corsa(a0, occhio), raggio = g.x * (1.0 + 0.16 * lotta_qui) * q;
	float ondeggia = g.y + 0.06 * sin(t * 1.7 + chi), alto = mix(1.1, quota(a, ondeggia, occhio), clamp(q, 0.0, 1.0));
	vec3 fuori = vec3(sin(a), 0.0, cos(a)), avanti = vec3(cos(a), 0.0, -sin(a)) * verso, resta = vec3(stato.z, 0.0, stato.w);
	vec3 asse = appese > 0.5 ? normalize(vec3(0.0, -1.0, 0.0) - fuori * (0.15 + 0.30 * lotta_qui) - avanti * 0.10) : normalize(avanti + vec3(0.0, 0.16 * cos(t * 1.7 + chi), 0.0));
	vec3 dove = fuori * raggio + vec3(0.0, alto, 0.0) + resta * (0.5 + 0.35 * pn_h(chi));
	if (cosa == 0) {
		vec3 fianco = appese > 0.5 ? normalize(avanti - asse * dot(avanti, asse)) : normalize(cross(asse, vec3(0.0, 1.0, 0.0)));
		mat3 b = mat3(fianco, asse, cross(fianco, asse));
		float r = rotola * t * verso + (rotola > 0.0 ? chi : 0.0);
		vec3 v = vec3(VERTEX.x * cos(r) + VERTEX.z * sin(r), VERTEX.y, VERTEX.z * cos(r) - VERTEX.x * sin(r)), n = vec3(NORMAL.x * cos(r) + NORMAL.z * sin(r), NORMAL.y, NORMAL.z * cos(r) - NORMAL.x * sin(r));
		VERTEX = dove + b * (v * misura * clamp(q, 0.0, 1.0));
		NORMAL = normalize(b * n);
	} else if (cosa == 1) {
		float u = UV.y, indietro = (u - 0.10) * fiamma_m.y * (1.0 + 0.35 * lotta_qui), a2 = di_corsa(a0 - verso * indietro / max(g.x, 0.2), occhio);
		vec3 f2 = vec3(sin(a2), 0.0, cos(a2)), av2 = vec3(cos(a2), 0.0, -sin(a2)) * verso, p = f2 * raggio + vec3(0.0, mix(1.1, quota(a2, ondeggia, occhio), clamp(q, 0.0, 1.0)) + 0.16 * u * u, 0.0) + resta * (0.5 + 0.35 * pn_h(chi) + 0.7 * u);
		vec3 largo = cross(av2, occhio - p);
		largo /= max(length(largo), 0.001);
		VERTEX = p + largo * (UV.x * fiamma_m.x * clamp(q, 0.0, 1.0));
		NORMAL = vec3(0.0, 1.0, 0.0);
	} else if (cosa == 5) {
		float s = chi + UV2.y * 23.0, alta = (0.30 + 0.24 * pn_h(s)) * (1.0 + 0.30 * lotta_qui) * clamp(q, 0.0, 1.0);          // sale, e resta indietro: è la lama che corre
		vec3 su = normalize(vec3(0.0, 1.0, 0.0) - avanti * (0.34 + 0.34 * lotta_qui) + resta * 0.5), p = dove + asse * (UV2.y * misura), lato = cross(su, occhio - p);
		lato /= max(length(lato), 0.001);
		VERTEX = p + lato * (UV.x * alta * 0.34) + su * ((UV.y - 0.16) * alta);
		NORMAL = vec3(0.0, 1.0, 0.0);
		chi = s;
	} else if (cosa == 4) {
		float via = 1.0 - vampa, s = k * 2.7 + 1.3 + UV2.y * 31.0, an = (k + 1.1 * pn_h(s)) / 14.0 * 6.28318 + via * 0.7, alta = (0.38 + 1.15 * pn_h(s + 2.0) * pn_h(s + 2.0)) * smoothstep(0.0, 0.16, via) * smoothstep(1.0, 0.45, via) * step(0.001, vampa);
		vec3 f4 = vec3(sin(an), 0.0, cos(an)), p = f4 * (0.45 + 1.35 * sqrt(via) + 0.60 * pn_h(s + 5.0)), lato = cross(vec3(0.0, 1.0, 0.0), occhio - p);
		lato /= max(length(lato), 0.001);
		VERTEX = p + lato * (UV.x * alta * 0.25) + vec3(0.0, UV.y * alta - 0.05 + dot(p.xz, pende), 0.0) + f4 * 0.35 * UV.y * UV.y * alta;
		NORMAL = vec3(0.0, 1.0, 0.0);
		chi = s;
		dati.z = via;
	} else if (cosa == 2) {
		float alta = lingue_alte * (0.72 + 0.56 * pn_h(chi)) * clamp(nata, 0.0, 1.0) * (1.0 + 0.25 * lotta_qui);
		vec3 p = fuori * g.x * (1.0 + 0.10 * lotta_qui) + resta * 0.35, lato = cross(vec3(0.0, 1.0, 0.0), occhio - p);
		lato /= max(length(lato), 0.001);
		VERTEX = p + lato * (UV.x * alta * 0.32) + vec3(0.0, UV.y * alta * 1.16 - 0.16 * alta + dot(p.xz, pende), 0.0) + (resta * 1.1 - fuori * 0.16) * UV.y * UV.y;
		NORMAL = vec3(0.0, 1.0, 0.0);
	} else {
		float giri = t * (0.17 + 0.07 * pn_h(chi)) + pn_h(chi + 3.0), u = fract(giri), s = chi + floor(giri) * 5.3, a3 = pn_h(s) * 6.28318 + 0.8 * u, dondola = sin(u * 15.0 + s);
		vec3 f3 = vec3(sin(a3), 0.0, cos(a3)), p = f3 * (0.62 + 0.62 * pn_h(s + 2.0)) + vec3(-f3.z, 0.0, f3.x) * dondola * 0.17 + vec3(0.0, 2.35 * (1.0 - u) + 0.05 * abs(dondola), 0.0) + resta * (0.6 + u);
		vec3 lungo = normalize(vec3(-f3.z, 0.25, f3.x) + f3 * dondola * 0.5), verso_noi = normalize(occhio - p), largo = normalize(cross(lungo, normalize(verso_noi + vec3(0.0, 0.6 * dondola, 0.0))));
		float m = smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u) * clamp(nata, 0.0, 1.0) * (0.46 + 0.20 * pn_h(s + 4.0));
		VERTEX = p + (lungo * (UV.y - 0.5) + largo * UV.x * 0.17) * m;
		NORMAL = verso_noi;
		chi = s;
	}
}

void fragment() {
	float guizza = pn_rr(vec2(uvm.y * 5.0 + chi, stato.x * 2.3));
	if (cosa == 1 || cosa == 2 || cosa >= 4) {
		// quella che resta indietro si sfila: lungo il giro gli strappi corrono via, e sono righe e non campiture
		float v = uvm.y, righe = pn_rr(vec2(uvm.x * 5.5 + chi, v * 2.2 - stato.x * 2.6)) * 0.6 + pn_rr(vec2(uvm.x * 13.0 - chi, v * 4.0 - stato.x * 4.4)) * 0.4;
		float x = uvm.x * 1.06 / (cosa == 1 || cosa == 5 ? 1.0 : cosa == 2 ? mix(0.34, 0.78, smoothstep(0.02, 0.42, v)) - 0.34 * v : 0.80 - 0.34 * v);
		float calore, c = pn_fiamma(vec2(x, v), chi * 0.37, stato.x * (cosa == 2 ? 0.62 : 1.0), cosa == 4 ? 0.9 * dati.z * dati.z : 0.24 * (1.0 - dati.z), calore);
		if (c < 0.5 || (cosa == 1 && righe < 0.30 + 0.36 * v) || (cosa == 2 && righe < 0.34 - 0.20 * v)) discard;          // (il velo nero è fatto di fili: pieno, sul pendio erano pilastri)
		if ((cosa == 2 || cosa == 4) && pn_rr(vec2(uvm.x * 3.4 + chi, v * 7.0 - stato.x * 0.9)) > 0.10 + (cosa == 4 ? 1.7 : 3.0) * v) discard;          // al piede è a brandelli: tagliato dritto era una tenda, tondo un pallone

		// il fuoco d'ombra è inchiostro: il colore gli sta solo sull'orlo e in qualche filo
		float acceso = calore * (0.66 + 0.62 * righe) - 0.10 * v + (cosa >= 4 ? 0.46 * pow(1.0 - v, 2.0) * smoothstep(0.35, 0.75, righe) - 0.16 * v : 0.0), buio = 0.04 + 0.62 * smoothstep(0.60, 0.82, righe) * smoothstep(0.22, 0.5, calore) + 0.55 * smoothstep(0.92, 0.55, c);
		calore = mix(acceso, buio, nera);
		ALBEDO = vec3(0.0);
		calore = clamp(calore * (0.92 + 0.30 * (cosa == 4 ? 0.0 : dati.z)), 0.0, 1.0);
		if (cosa == 1) calore = mix(0.06, min(calore, 0.78), smoothstep(0.44, 0.60, righe));          // (fili neri e fili accesi: tutta d'un verde, era un nastro di plastica)
		EMISSION = nera > 0.5 && calore < 0.22 ? vec3(0.0035, 0.0028, 0.0045) : pn_brace(colore, calore) * mix(1.05, 0.80, nera);
	} else if (cosa == 3) {
		// una piuma: lo stelo chiaro, le barbe con gli strappi, l'orlo che cova
		float v = uvm.y, mezza = 1.05 * smoothstep(0.14, 0.50, v) * sqrt(max(1.0 - pow(v, 2.4), 0.0)), barbe = v * 15.0 - abs(uvm.x) * 3.2;
		mezza *= 1.0 - 0.46 * step(0.78, pn_h(floor(barbe * 0.5) + chi + step(0.0, uvm.x) * 7.0)) - 0.10 * fract(barbe);
		float passo = fwidth(uvm.x), stelo = max(0.085 * (1.0 - 0.7 * v), 0.6 * passo), d = mezza - abs(uvm.x);
		if (d < 0.0 && abs(uvm.x) > stelo) discard;
		float cova = smoothstep(0.16 + 1.6 * passo, 0.02 + 0.8 * passo, d) * step(stelo, abs(uvm.x)) * (0.30 + 0.70 * guizza) * smoothstep(0.30, 0.85, v);
		ALBEDO = abs(uvm.x) < stelo ? vec3(0.17, 0.145, 0.12) : mix(vec3(0.012, 0.011, 0.014), vec3(0.050, 0.046, 0.056), step(0.5, fract(barbe)) * (0.4 + 0.6 * pn_h(floor(barbe) + chi)));
		EMISSION = pn_brace(colore, cova * (0.75 + 0.4 * dati.z)) * smoothstep(0.20, 0.34, cova);
	} else {
		vec2 m = uvm * misura, f = vec2(3.2) / LATO;
		vec4 k = texture(scolpite, vec3((pelle == LEGNO || pelle == OSSO ? m : m.yx) * f + chi * 0.17, float(pelle)));
		vec3 base = antica(corpo, 0.4);
		if (pelle == OSSO) base = mix(base * 0.62, vec3(0.090, 0.056, 0.030), smoothstep(0.38, 0.66, pn_rr(uvm * 6.0 + chi)) * 0.80);          // ingiallito a chiazze: pulito era una pallina
		else if (pelle == LEGNO) base = vec3(0.118, 0.074, 0.040);
		else if (pelle == TELA) base = vec3(0.105, 0.030, 0.022) * (0.55 + 0.75 * step(0.42, fract((m.y + m.x * 0.6) * 21.0)));          // la fasciatura a strisce
		else if (pelle == BRONZO) base = vec3(0.235, 0.150, 0.062);
		else if (pelle == FERRO) base *= vec3(0.86, 1.0, 1.22);
		float t = 0.42 + (k.r - 0.40) * 1.05 - 0.24 * dati.y;
		base = mix(base, vec3(0.045, 0.030, 0.019), 0.65 * dati.y * (0.4 + k.g));
		float cova = dati.x * (pelle == OSSO ? 0.55 + 0.5 * guizza : (0.40 + 0.62 * guizza) * (0.50 + 0.75 * pn_rr(vec2(uvm.x * 60.0, uvm.y * 23.0) + chi)));
		cova += dati.z * 0.22 * step(0.12, dati.x);
		ALBEDO = rampa(base, clamp(t, 0.0, 1.0));
		EMISSION = ALBEDO * mix(0.10, 0.22, notte) + pn_brace(colore, clamp(cova, 0.0, 1.0)) * smoothstep(0.22, 0.34, cova);
	}
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

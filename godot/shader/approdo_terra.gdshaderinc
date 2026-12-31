// Il selciato dell'Approdo: ciottoli di fiume posati a onde. Partono dal pozzo una dentro l'altra, ognuna con la sua scia di spuma, la cresta di sassi bianchi e qua e là la voluta che si arriccia,
// e vanno a rompersi contro le case. Sono dopo la pioggia: lucidi, con qualche pozza che specchia il cielo vero (`cielo()`, gli stessi valori della volta: Tenebra.copia_cielo) e le perle delle
// lanterne. Sta un dito sopra il terreno e lo copre: dove copre, il terreno non si disegna. Con ORLO definito è la frangia fuori dalle porte: i sassi si diradano nella terra della strada.
// Le onde le ricalca allo scalpello `drago_ricciolo` (tools/effetti/villaggio_drago.py, `cresta_onda`): i numeri qui sotto stanno anche lì.
#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"

const vec2 POZZO = vec2(0.0, -7.0);
const float PRIMA = 2.75, PASSO = 3.10, FRONTE = 4.3, GOBBA = 0.62;
// gli edifici e i banchi: mezzo (x, z) e mezze misure
const vec4 CASE[9] = vec4[9](vec4(0.0, -25.0, 5.0, 5.0), vec4(-16.0, -25.0, 4.5, 3.0), vec4(16.0, -25.0, 4.0, 3.0), vec4(-22.0, -11.0, 3.5, 5.0), vec4(22.0, -11.0, 3.5, 5.0),
	vec4(-22.0, 14.0, 3.5, 5.0), vec4(22.0, 14.0, 3.5, 5.0), vec4(-9.0, 2.0, 2.1, 0.8), vec4(9.0, 2.0, 2.1, 0.8));
const vec3 PERLE[8] = vec3[8](vec3(4.0, 1.42, 18.0), vec3(-4.0, 1.42, 18.0), vec3(4.0, 1.42, 28.0), vec3(-4.0, 1.42, 28.0), vec3(14.0, 1.42, -8.0), vec3(-14.0, 1.42, -8.0), vec3(14.0, 1.42, 8.0), vec3(-14.0, 1.42, 8.0));

uniform vec3 fonda : source_color = vec3(0.150, 0.258, 0.292);             // la conca davanti alla cresta
uniform vec3 acqua_1 : source_color = vec3(0.225, 0.374, 0.384);
uniform vec3 acqua_2 : source_color = vec3(0.352, 0.488, 0.460);
uniform vec3 scia : source_color = vec3(0.518, 0.606, 0.566);              // la spuma che resta dietro
uniform vec3 bianca : source_color = vec3(0.660, 0.690, 0.640);            // le creste e le volute
uniform vec3 calda : source_color = vec3(0.480, 0.400, 0.325);             // un sasso ogni tanto viene da un altro fiume
uniform vec3 rena : source_color = vec3(0.330, 0.300, 0.235);
uniform vec3 muschio : source_color = vec3(0.235, 0.318, 0.165);
uniform vec3 perla : source_color = vec3(0.420, 1.000, 0.880);
global uniform float notte;
global uniform float bagnato;

varying vec3 pv;
varying vec3 pm;

vec3 di_notte(vec3 c) { return mix(dot(c, vec3(0.34, 0.48, 0.18)) * vec3(0.98, 0.98, 1.84), c * vec3(0.90, 0.98, 1.95), 0.32); }

// La cresta dell'onda `k` nella direzione `giro` (in giri): quanto dista dal pozzo; `fase`: a che punto è del suo dorso (0…1, il ricciolo è a 0,8).
float cresta(float k, float giro, out float fase, out float quale, out float quante) {
	float R = PRIMA + PASSO * k; quante = max(3.0, floor(6.2831853 * R / FRONTE + 0.5));
	float s = giro * quante + fract(k * 0.6180339 + 0.21); quale = mod(floor(s), quante); fase = fract(s);
	if (fract(quale * 0.7548777 + k * 0.5698403) > 0.62) { return R + GOBBA * 0.72 * pow(sin(3.14159 * pow(fase, 1.35)), 1.4); }      // dove non si arriccia passa liscia
	return R + GOBBA * (fase < 0.8 ? pow(fase / 0.8, 1.7) : 1.0 - smoothstep(0.8, 1.0, fase));
}

// I ciottoli: x lungo la cresta (si richiude su `quanti`), y fra una cresta e l'altra. Rende quanto è lontana la fuga, il numero del sasso, dove sta il suo mezzo di traverso.
vec3 ciottoli(vec2 p, float quanti, float k) {
	vec2 i = floor(p), f = p - i; float d1 = 9.0, d2 = 9.0; vec2 m = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)), c = vec2(mod(i.x + g.x, quanti), i.y + g.y + k * 37.0), o = vec2(h21(c), h21(c + 17.0)) * 0.66 + 0.17;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; m = vec2(h21(c + 3.0), i.y + g.y + o.y); } else if (d < d2) d2 = d;
	}
	return vec3(d2 - d1, m);
}

void vertex() { pv = VERTEX; pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = pv.xz - POZZO; float r = length(p), giro = atan(p.x, p.y) / 6.2831853 + 0.5, lont = -VERTEX.z;
	vec2 dx = dFdx(pv.xz), dy = dFdy(pv.xz); float px = pow(max(length(dx), length(dy)), 0.68) * pow(max(min(length(dx), length(dy)), 1e-4), 0.32);      // quanti metri copre un punto dello schermo
	float ampia = fbm(pm.xz * 0.36 + 3.0), media = rum(pm.xz * 2.1 + 11.0), fine = rum(pm.xz * 19.0), grana = rum(pm.xz * 83.0);

	// in che onda sono
	float k = max(floor((r - PRIMA) / PASSO), -1.0), fa, qa, na, fb, qb, nb, ca = 0.0, cb = cresta(k + 1.0, giro, fb, qb, nb);
	if (r > cb) { k += 1.0; ca = cb; fa = fb; qa = qb; na = nb; cb = cresta(k + 1.0, giro, fb, qb, nb); }
	else if (k >= 0.0) { ca = cresta(k, giro, fa, qa, na); if (r < ca) { k -= 1.0; cb = ca; fb = fa; qb = qa; nb = na; ca = k >= 0.0 ? cresta(k, giro, fa, qa, na) : 0.0; } }
	float larga = cb - ca, t = clamp((r - ca) / larga, 0.0, 1.0), manca = cb - r;                               // t: 0 subito fuori dall'onda di prima, 1 sulla cresta di questa

	// quanto è vicino ai muri, dove si cammina, dove resta l'acqua
	float muro = 99.0; for (int i = 0; i < 9; i++) { vec2 q = abs(pv.xz - CASE[i].xy) - CASE[i].zw; muro = min(muro, length(max(q, 0.0)) + min(max(q.x, q.y), 0.0)); }
	float da_mezzo = length(pv.xz), cammina = smoothstep(2.6, 0.6, abs(pv.x) + 1.6 * (media - 0.5) + 1.2 * (ampia - 0.5)) * smoothstep(-19.5, -17.0, pv.z);
	cammina = max(cammina, smoothstep(2.4, 0.6, abs(pv.z - 1.0) + 1.6 * (media - 0.5)) * smoothstep(14.0, 20.0, abs(pv.x)) * 0.8);

	// i sassi
	float R = PRIMA + PASSO * (k + 0.5), nu = max(6.0, floor(6.2831853 * max(R, 1.6) / 0.200 + 0.5)), righe = max(4.0, floor((k < 0.0 ? PRIMA : PASSO) / 0.135 + 0.5)), leggi = 1.0 - smoothstep(0.30, 0.95, px / 0.135);
	vec3 s = leggi > 0.01 ? ciottoli(vec2(giro * nu, t * righe), nu, k + 2.0) : vec3(0.35, 0.5, t * righe);
	float caso = mix(0.5, s.y, leggi), tondo = mix(0.75, smoothstep(0.02, 0.52, s.x), leggi), fuga = (1.0 - smoothstep(0.03, 0.15, s.x)) * leggi, tt = mix(t, clamp(s.z / righe, 0.0, 1.0), leggi) + 0.24 * (caso - 0.5);
	vec3 c = mix(fonda, acqua_1, smoothstep(0.02, 0.34, tt)); c = mix(c, acqua_2, smoothstep(0.36, 0.66, tt)); c = mix(c, scia, smoothstep(0.66, 0.96, tt));
	c = mix(c, bianca, step(0.965 - 0.10 * smoothstep(0.55, 1.0, t), fract(caso * 17.0)) * leggi);                       // qualche sasso bianco sparso, più fitto verso la cresta
	c = mix(c, calda * (0.75 + 0.5 * fract(caso * 41.0)), step(0.845, fract(caso * 29.0)) * mix(0.12, 0.80, leggi));   // e uno su sei viene da un altro fiume
	c *= 0.82 + 0.36 * fract(caso * 11.0);

	// la cresta: sassi lunghi e bianchi in fila, un po' più alti degli altri
	float larga_c = 0.27 + 0.07 * sin(fb * 6.28 + 1.0), nc = floor(6.2831853 * (PRIMA + PASSO * (k + 1.0)) / 0.46 + 0.5), uc = giro * nc + 0.22 * sin(giro * nc * 0.7), leggi_c = 1.0 - smoothstep(0.25, 0.9, px / 0.30);
	float in_c = smoothstep(larga_c + 0.012 + px, larga_c - 0.012 - px * 0.5, manca), giunto = abs(fract(uc) - 0.5) * 2.0, dorso = 1.0 - pow(abs(manca / larga_c * 2.0 - 1.0), 3.0), sasso_c = min(smoothstep(1.0, 0.86, giunto), dorso);
	vec3 cc = bianca * (0.80 + 0.34 * h21(vec2(floor(uc), k + 5.0)));

	// la voluta: un sasso tondo scolpito a chiocciola, dove l'onda si rompe
	float dietro_ = step(t, 0.5) * step(0.0, k), qv = mix(qb, qa, dietro_), nv = mix(nb, na, dietro_), ng = k + 1.0 - dietro_, gc = (qv + 0.86 - fract(ng * 0.6180339 + 0.21)) / nv, dg = giro - gc; dg -= floor(dg + 0.5); dg *= 6.2831853;
	vec2 v = vec2(r * sin(dg), r * cos(dg) - (PRIMA + PASSO * ng + GOBBA - 0.51)); float ha = step(fract(qv * 0.7548777 + ng * 0.5698403), 0.62), ro = length(v), av = fract(atan(v.x, v.y) / 6.2831853);
	float dentro = ha * smoothstep(0.50 + px * 0.5, 0.485 - px * 0.5, ro), giri = (1.0 - ro / 0.46) * 1.75, vicina = abs(fract(giri - av + 0.5) - 0.5) * 0.263, w_ = mix(0.088, 0.040, clamp(giri / 1.75, 0.0, 1.0));
	float nastro = smoothstep(w_ + px * 0.5, w_ - 0.012 - px * 0.5, vicina) * step(ro, 0.55), leva = 1.0 - pow(clamp(vicina / w_, 0.0, 1.0), 2.5);
	vec3 cv = mix(mix(fonda, acqua_1, 0.35) * (0.8 + 0.3 * fine), bianca * (0.92 + 0.12 * media), nastro);
	float alta = 0.62 * tondo + 0.10 * fine; c = mix(c, cc, in_c); alta = mix(alta, 0.92 * sasso_c + 0.06 * fine, in_c * leggi_c); fuga = mix(fuga, (1.0 - smoothstep(0.02, 0.35, sasso_c)) * leggi_c, in_c); tondo = mix(tondo, sasso_c, in_c * leggi_c);
	c = mix(c, cv, dentro); alta = mix(alta, 0.15 + 0.85 * leva * nastro, dentro); fuga = mix(fuga, (1.0 - nastro) * 0.35, dentro);

	// contro i muri l'onda si rompe: spuma, a sassi bianchi, e poi il muschio dove non batte il sole
	float rotta = smoothstep(1.05, 0.15, muro + 0.7 * (media - 0.5) + 0.5 * (caso - 0.5)); c = mix(c, bianca * (0.80 + 0.32 * fract(caso * 7.0)), rotta * step(fract(caso * 5.0), 0.72 + 0.28 * (1.0 - leggi)) * (1.0 - dentro));
	float verde = smoothstep(33.0, 39.5, da_mezzo) * 0.78 + 0.55 * smoothstep(2.2, 0.0, muro) * smoothstep(17.0, 24.0, da_mezzo) + 0.30 * smoothstep(0.52, 0.80, ampia) - 0.9 * cammina, cresce = verde + 0.75 * (ampia - 0.5) + 0.34 * (media - 0.5) + 0.12 * (fine - 0.5);
	float a_m = smoothstep(0.98 * smoothstep(0.02, 0.95, cresce) + 0.06, 0.98 * smoothstep(0.02, 0.95, cresce) - 0.12, mix(0.45, alta, leggi)) * smoothstep(0.05, 0.25, cresce);

	// fra i sassi c'è la rena del fiume; dove passano tutti i dorsi sono lisi e chiari
	vec3 giu = mix(rena * vec3(0.62, 0.70, 0.74), rena * 1.05, cammina) * (0.75 + 0.35 * fine + 0.20 * (grana - 0.5)); c = mix(c, giu, fuga * 0.88); c = mix(c, c * 1.16 + 0.022, cammina * tondo * 0.8);
	c *= 0.90 + 0.18 * media; c *= 0.96 + 0.10 * (grana - 0.5) * leggi;
	c = mix(c, muschio * (0.62 + 0.62 * fine) * (0.8 + 0.4 * media), a_m);

	// le pozze: l'acqua sta nelle conche, in piano, e i sassi più alti spuntano. Con la pioggia crescono
	float conca = smoothstep(0.62, 0.86, fbm(pm.xz * 0.23 + 41.0) + 0.24 * bagnato + 0.10 * (media - 0.5)) * (1.0 - 0.6 * cammina) * smoothstep(0.3, 1.1, muro), pelo = conca * 1.30, sotto = smoothstep(-0.05, 0.10, pelo - mix(0.55, alta, leggi)) * smoothstep(0.02, 0.12, conca);

	float umido = mix(0.55, 1.0, bagnato) * (1.0 - a_m);
	vec3 n = NORMAL; float sporge = (0.034 * (1.0 - smoothstep(14.0, 40.0, lont))) * mix(1.0, 0.35, a_m);
	NORMAL = rilievo(NORMAL, VERTEX, alta * smoothstep(0.0, 0.02, t) * smoothstep(1.0, 0.985, t) + 0.5 * a_m * fine, sporge * (1.0 - sotto));
	ALBEDO = mix(c, di_notte(c), notte) * mix(1.0, 0.72, umido * 0.6) * mix(1.0, 0.34, sotto);
	ROUGHNESS = mix(mix(0.62, 0.34, umido * tondo) + 0.25 * fuga, 0.05, sotto); ROUGHNESS = mix(ROUGHNESS, 0.95, a_m * (1.0 - sotto));
	SPECULAR = mix(0.42, 0.55, sotto); AO = mix(1.0, 0.45 + 0.55 * smoothstep(0.0, 0.5, alta), leggi * (1.0 - sotto)); AO_LIGHT_AFFECT = 0.35;
	vec3 luce = vec3(0.0);
	if (sotto > 0.02 && lont < 70.0) {
		// nell'acqua ferma si vede quello che c'è sopra: il cielo di adesso e le perle accese
		vec3 su = normalize(vec3(0.020 * (rum(pm.xz * 3.1 + TIME * 0.35) - 0.5) + 0.010 * (rum(pm.xz * 9.0 - TIME * 0.6) - 0.5), 1.0, 0.020 * (rum(pm.zx * 3.3 - TIME * 0.31) - 0.5) + 0.010 * (rum(pm.zx * 8.6 + TIME * 0.5) - 0.5)));
		vec3 guarda = normalize(CAMERA_POSITION_WORLD - pm), rf = reflect(-guarda, su); float fr = 0.05 + 0.95 * pow(1.0 - clamp(dot(su, guarda), 0.0, 1.0), 4.0);
		luce = cielo(normalize(vec3(rf.x, max(rf.y, 0.03), rf.z))) * fr * mix(0.75, 0.80, notte); luce = mix(vec3(dot(luce, vec3(0.3, 0.55, 0.15))), luce, mix(1.0, 0.45, notte)) * mix(vec3(1.0), vec3(0.72, 0.96, 1.10), notte);      // (un'aurora rossa, riflessa per terra, pareva sangue)
		vec3 rl = rf * mat3(MODEL_MATRIX);                                                                                     // (nel villaggio: il giro del nodo)
		for (int i = 0; i < 8; i++) { vec3 q = PERLE[i] - pv; float l = dot(q, rl), d = length(q - rl * max(l, 0.0)); luce += perla * (smoothstep(0.34, 0.24, d) * 0.9 + 0.16 * exp(-d * 2.6)) * step(0.0, l) * smoothstep(0.3, 0.8, notte) * smoothstep(26.0, 8.0, l); }
		luce *= sotto;
	}
	// un filo di chiarore sui dorsi bagnati, di notte: il cielo c'è anche lì
	EMISSION = luce + mix(vec3(0.0), vec3(0.018, 0.040, 0.062), notte) * tondo * (0.35 + 0.65 * smoothstep(0.55, 1.0, t)) * (1.0 - sotto);
#ifdef ORLO
	// fuori dalle porte i sassi si diradano nella terra: uno sì e uno no, prima i piccoli, per ultimi quelli bianchi della cresta
	float via = max(smoothstep(42.6, 50.5, pv.z), smoothstep(42.6, 49.5, abs(pv.x))) + 0.30 * (ampia - 0.5) * step(42.0, max(pv.z, abs(pv.x))) + 0.45 * smoothstep(5.2, 7.6, abs(pv.z) > abs(pv.x) ? abs(pv.x) : abs(pv.z)) * smoothstep(42.0, 45.0, max(pv.z, abs(pv.x)));
	float resta = mix(fract(caso * 3.0), 0.45 + 0.55 * h21(vec2(floor(uc), k + 9.0)), in_c); resta = mix(resta, 0.95, dentro * nastro);
	if (via > resta || (fuga > 0.4 && via > 0.28) || (via > 0.55 && leggi < 0.05 && resta < 0.8)) { discard; }
#endif
}

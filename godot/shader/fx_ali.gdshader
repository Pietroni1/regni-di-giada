shader_type spatial;
// Le ali del lampo (ali_lampo.gd): cinque figure per lato in una mesh sola, che nascono dalle scapole come le penne di un'ala. Cose vere dipinte a mano: ferro, osso, roccia e legno con la loro pelle
// (pelli_antiche), la brace solo sul filo; e fatti col pennello quelli che non hanno corpo: la folgore, le anime, il sangue. (Erano pittogrammi a raggiera: saette da fumetto, frecce gialle, gocce rosse.)
//   `che` 0 corpo pieno · 1 folgore: nastri spezzati coi rami · 2 anima: la fiamma che resta indietro al suo teschio · 3 sangue: gocce tirate in un filo
// COLOR: r·8 quale figura, g quanto scotta lì (filo, punta), b quanto è sporca, a·8 la sua pelle. UV: di traverso (-1..1 nei nastri, metri per metro di figura nei corpi) e per il lungo (0 radice, 1 punta).
// UV2.x: quale ramo della folgore; 3 il teschio di un'anima. `vola` = 1: la figura è una sola e la porta il suo nodo.
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform int che = 0;
uniform vec3 colore : source_color = vec3(0.3, 0.6, 1.0);          // la tinta di quello che scotta
uniform vec3 corpo : source_color = vec3(0.3, 0.3, 0.3);           // … e quella della materia
uniform float misura = 0.74;              // quanto è lunga una figura, in metri
uniform float larga = 0.10;               // mezzo nastro, in metri (folgore, anime, sangue)
uniform float vene = 0.0;                 // la roccia: crepe roventi che le corrono dentro
uniform float vola = 0.0;
uniform vec4 posa[10];                    // dove nasce ogni figura, da che parte guarda, quanto è lunga (AliLampo.POSA): cinque per il lato destro e cinque per il sinistro
global uniform float notte;
instance uniform vec4 nati = vec4(1.0);          // le prime quattro: 0 non c'è, 1 al suo posto, sopra 1 è appena arrivata
instance uniform float quinta = 1.0;
instance uniform float batte = 0.0;             // il battito, 0-1
instance uniform float di_la = 0.0;             // 1: il lato sinistro, che non è la copia allo specchio del destro

varying vec3 dati;          // quanto scotta, quanto è sporca, quanto è nuova
varying vec2 uvm;
varying flat float chi;
varying flat int pelle;
varying flat float grande;
varying flat float pieno;       // 1: un corpo; 0: un nastro dipinto
varying float punti;         // mezzo nastro, in punti dello schermo: da lontano gli strappi più fini di un punto lo facevano a pallini

float zig(float y, float s) { float i = floor(y); return mix(pn_h(i + s), pn_h(i + 1.0 + s), fract(y)) - 0.5; }
// la strada della folgore: quanto si sposta di lato a ogni quota (in parti della figura), a spigoli
float strada(float v, float s) { return (zig(v * 4.3, s) * 0.34 + zig(v * 11.0, s + 9.0) * 0.13) * min(1.0, v * 5.0); }

void vertex() {
	int i = int(COLOR.r * 8.0 + 0.5), quale = i + (di_la > 0.5 ? 5 : 0);
	float q = i < 4 ? nati[i] : quinta;
	vec4 p = posa[quale];
	vec3 dove = vec3(0.0), asse = vec3(0.0, 1.0, 0.0), fianco = vec3(1.0, 0.0, 0.0);
	float lunga = misura;
	chi = float(quale) * 3.1 + 0.7;
	if (vola < 0.5) {
		float k = float(i) * 0.25, th = p.z + 0.045 * sin(TIME * 3.4 - k * 2.4 + di_la);
		asse = vec3(cos(th), sin(th), 0.0);
		fianco = vec3(sin(th), -cos(th), 0.0);
		lunga *= p.w * q * (1.0 + 0.05 * batte);
		dove = vec3(p.xy, 0.0) + asse * (lunga * 0.5 + 0.022 * sin(TIME * 2.6 + k * 3.0));
	}
	grande = lunga;
	pieno = che == 0 || (che == 2 && UV2.x > 2.5) ? 1.0 : 0.0;
	if (pieno > 0.5) {
		float g = vola > 0.5 || che == 2 ? 0.0 : (pn_h(chi) - 0.5) * 1.1;          // ognuna mostra un'altra faccia
		vec3 v = vec3(VERTEX.x * cos(g) + VERTEX.z * sin(g), VERTEX.y, VERTEX.z * cos(g) - VERTEX.x * sin(g)), n = vec3(NORMAL.x * cos(g) + NORMAL.z * sin(g), NORMAL.y, NORMAL.z * cos(g) - NORMAL.x * sin(g));
		mat3 b = mat3(fianco, asse, cross(fianco, asse));
		VERTEX = dove + b * (v * lunga);
		NORMAL = normalize(b * n);
	} else {
		vec3 occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, lato = cross(asse, occhio - dove);
		lato /= max(length(lato), 0.001);
		float v = UV.y, fuori = 0.0, grossa = larga, punto = length(occhio - dove) * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
		if (che == 1) {
			float s = chi + floor(TIME * 9.0 + chi) * 3.7, r = UV2.x;          // si rifà storta di continuo
			if (r < 0.5) {
				fuori = strada(v, s);
				grossa *= 1.0 - 0.72 * v;
			} else {                                                          // un ramo: parte dal tronco e se ne va di lato
				float da = r < 1.5 ? 0.30 + 0.12 * pn_h(s + 4.0) : 0.56 + 0.14 * pn_h(s + 5.0), verso = (r < 1.5 ? 1.0 : -1.0) * (pn_h(floor(TIME * 2.0) + chi) < 0.5 ? 1.0 : -1.0);
				fuori = strada(da, s) + verso * 0.30 * v + zig(v * 4.0, s + r * 21.0) * 0.16 * min(1.0, v * 4.0);
				grossa *= 0.55 * (1.0 - 0.8 * v);
				v = da + v * 0.30;
			}
			grossa = max(grossa, punto * (r < 0.5 ? 3.0 : 1.9));
		}
		VERTEX = dove + asse * ((v - 0.5) * lunga) + lato * (fuori * lunga + UV.x * grossa * (vola > 0.5 ? 1.0 : clamp(q, 0.0, 1.0)));
		NORMAL = normalize(occhio - dove);
		punti = grossa / punto;
	}
	dati = vec3(COLOR.g, COLOR.b, clamp(q - 1.0, 0.0, 1.0) * (1.0 - step(0.5, vola)));
	uvm = UV;
	pelle = int(COLOR.a * 8.0 + 0.5);
}

void fragment() {
	float guizza = pn_rr(vec2(uvm.y * 5.0 + chi, TIME * 2.3)), vivo = 0.86 + 0.14 * batte + 0.5 * dati.z;
	if (che == 1) {
		float fini = smoothstep(4.0, 11.0, punti), mezza = mix(0.86, 0.46 + 0.34 * pn_r(uvm.y * 9.0 + chi), fini), t = 1.0 - abs(uvm.x + (pn_r(uvm.y * 21.0 + chi) - 0.5) * 0.30 * fini) / mezza;
		t -= pn_rr(vec2(uvm.x * 5.0 + chi, uvm.y * 26.0)) * 0.45 * fini * (1.0 - smoothstep(0.5, 0.95, t));
		if (t < 0.02) discard;
		ALBEDO = vec3(0.0);
		EMISSION = pn_brace(colore, (0.20 + 0.62 * t + 0.50 * smoothstep(0.42, 0.74, t)) * vivo);
	} else if (che == 2 && pieno < 0.5) {
		float v = clamp((0.86 - uvm.y) / 0.86, 0.0, 1.0), tempo = TIME + chi, calore;          // 0 dietro alla nuca, 1 alla scapola: gli strappi corrono verso chi le ha chiamate
		if (uvm.y > 0.86) discard;
		float righe = pn_rr(vec2(uvm.x * 5.5 + chi, v * 2.2 - tempo * 2.6)) * 0.6 + pn_rr(vec2(uvm.x * 13.0 - chi, v * 4.0 - tempo * 4.4)) * 0.4;
		float c = pn_fiamma(vec2(uvm.x * 1.06, v), chi * 0.37, tempo, 0.0, calore);
		if (c < 0.5 || righe < 0.06 + 0.24 * v) discard;
		ALBEDO = vec3(0.0);
		EMISSION = pn_brace(colore, clamp((calore * (0.70 + 0.62 * righe) - 0.08 * v) * vivo, 0.0, 1.0));
	} else if (che == 3) {
		// tre gocce in fila, la più grossa davanti, tirate in un filo che si strozza
		vec2 m = vec2(uvm.x * larga, (uvm.y - 0.5) * misura);
		float d = 9.0, luce = 0.0;
		for (int k = 0; k < 3; k++) {
			float h = float(k), r = (0.088 - 0.024 * h) * (0.86 + 0.28 * pn_h(chi + h * 5.0));
			vec2 c = vec2((pn_h(chi + h * 2.3) - 0.5) * 0.035, misura * (0.32 - 0.29 * h - 0.05 * pn_h(chi + h)));
			vec2 o = m - c;
			o.y *= o.y < 0.0 ? 0.52 : 1.0;                                     // la coda resta indietro
			float e = length(o) - r * (1.0 + 0.16 * (pn_rr(vec2(atan(o.y, o.x) * 1.6 + chi, h)) - 0.5));
			luce = max(luce, smoothstep(0.30, 0.10, length(o / r - vec2(-0.34, 0.36)) * (0.8 + 0.5 * pn_rr(o * 60.0 + chi))));
			d = min(d, e);
		}
		d = min(d, abs(m.x + 0.012 * sin(m.y * 21.0 + chi)) - 0.011 * (0.55 + 0.9 * pn_r(m.y * 16.0 + chi)) * smoothstep(-0.46, -0.20, m.y / misura) * step(m.y, misura * 0.30));
		if (d > 0.0) discard;
		float dentro = smoothstep(0.0, -0.045, d), righe = pn_rr(vec2(m.x * 70.0 + chi, m.y * 11.0));
		ALBEDO = mix(vec3(0.030, 0.002, 0.003), corpo * 0.55, dentro * (0.55 + 0.45 * righe));
		EMISSION = pn_brace(colore, clamp(0.40 * (1.0 - dentro) + 0.30 * smoothstep(0.55, 0.80, righe) * dentro, 0.0, 1.0) * vivo) * 0.55 + vec3(0.95, 0.42, 0.30) * luce * 0.55;
	} else {
		vec2 m = uvm * misura * 1.0, f = vec2(3.6) / LATO;
		vec4 k = texture(scolpite, vec3((pelle == LEGNO || pelle == OSSO ? m : m.yx) * f + chi * 0.17, float(pelle)));
		vec3 base = antica(corpo, 0.4);
		if (che == 2) base = mix(base * 0.80, vec3(0.105, 0.070, 0.040), smoothstep(0.42, 0.70, pn_rr(uvm * 22.0 + chi)) * 0.75);
		if (pelle == LEGNO) base = vec3(0.118, 0.074, 0.040);
		else if (pelle == TELA) base = mix(vec3(0.190, 0.162, 0.125), vec3(0.034, 0.029, 0.026), step(0.5, fract(uvm.y * 9.0 + 0.3 * pn_r(uvm.x * 30.0))));          // penne barrate di falco
		else if (pelle == FERRO) base *= vec3(0.86, 1.0, 1.22);          // (il ferro grigio la passata finale lo fa legno)
		float t = 0.44 + (k.r - 0.40) * 1.05 - 0.22 * dati.y;
		base = mix(base, vec3(0.045, 0.030, 0.019), 0.65 * dati.y * (0.4 + k.g));
		float cova = dati.x * (0.46 + 0.62 * guizza) * (0.55 + 0.75 * pn_rr(vec2(uvm.x * 60.0, uvm.y * 23.0) + chi));
		if (vene > 0.0) {                                       // crepe: poche, lunghe, e dentro è fuso
			float vicino = 1.0 - smoothstep(0.004, 0.016, fwidth(uvm.y) * misura), r = abs(mix(pn_rr(m * vec2(7.0, 3.4) + chi), pn_rr(m.yx * 17.0 + chi), 0.30 * vicino) - 0.50);
			cova = max(cova, vene * smoothstep(0.11, 0.035, r) * (0.60 + 0.45 * guizza));
			t -= 0.24 * smoothstep(0.19, 0.10, r);
		}
		ALBEDO = rampa(base, clamp(t, 0.0, 1.0));
		EMISSION = ALBEDO * mix(0.10, 0.22, notte) + pn_brace(colore, clamp(cova * vivo, 0.0, 1.0)) * smoothstep(0.22, 0.34, cova);
	}
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

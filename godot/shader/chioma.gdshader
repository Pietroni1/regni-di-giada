shader_type spatial;
// Chiome di alberi e cespugli: le UV dei modelli puntano a un atlante 2×2 (ciliegio, pino / acero, foglie);
// qui l'atlante è disegnato dallo shader. Ondeggiano col vento. Da vicino ogni macchia è una foglia intera con la sua forma (fiori
// di ciliegio a cinque petali, foglie d'acero, aghi, foglie a mandorla con la nervatura); da lontano, dove sarebbero più piccole di
// qualche punto e tremolerebbero, restano macchie tonde.
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;

#include "res://shader/traspare.gdshaderinc"

uniform float soglia = 0.42;
// di notte le foglie virano verso la tinta della zona e tengono un filo di luce (tenebra.gd mette `notte`)
uniform vec3 tinta_notte : source_color = vec3(0.6, 0.85, 1.0);
uniform float forza_notte = 0.3;
uniform float luce_notte = 0.0;
uniform float cenere = 0.0;          // quanto colore perdono le foglie (le Vestigia)
global uniform float notte;

varying vec3 tinta;
varying vec3 mondo;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void vertex() {
	tinta = COLOR.rgb;
	vec3 pi = MODEL_MATRIX[3].xyz;
	float hh = max(0.0, VERTEX.y) / 6.0;
	float sw = sin(TIME * 1.2 + pi.x * 0.21 + pi.z * 0.17) * 0.16 + sin(TIME * 3.3 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * 0.05;
	VERTEX.x += sw * hh;
	VERTEX.z += sw * 0.6 * hh;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// La forma, nello spazio della foglia (1 = dal centro alla punta): > 0 dentro. `v` esce con le venature (0-1).
float forma(int specie, vec2 p, out float v) {
	if (specie == 0 || specie == 2) {
		float r = length(p), k = abs(cos(atan(p.y, p.x) * 2.5));            // cinque punte
		if (specie == 0) {                                                // fiore: petali tondi con la tacca, cuore scuro
			v = smoothstep(0.36, 0.05, r) + 0.35 * smoothstep(0.90, 1.0, k) * smoothstep(0.75, 0.2, r);
			return 0.52 + 0.46 * sqrt(k) - 0.15 * smoothstep(0.92, 1.0, k) - r;
		}
		// acero: cinque punte aguzze, più lunghe quelle davanti, una vena per punta e il gambo dietro
		float a = atan(p.y, p.x), t = abs(fract(a * 0.79577 + 0.5) - 0.5) * 2.0;
		v = smoothstep(0.10, 0.0, t * r) * smoothstep(1.0, 0.5, r);
		float orlo = (1.0 - 0.70 * pow(t, 0.62)) * (0.80 + 0.22 * cos(a));
		float gambo = p.x < 0.0 ? 0.035 - max(abs(p.y), (-p.x - 0.95)) : -1.0;
		return max(orlo - r, gambo);
	}
	float w = (specie == 1 ? 0.25 : 0.46) * (1.0 - p.x * p.x) * (1.0 - 0.30 * p.x);
	v = smoothstep(0.06, 0.015, abs(p.y));
	if (specie == 3) v = max(v, 0.6 * smoothstep(0.86, 1.0, abs(fract((p.x - abs(p.y) * 1.2) * 3.5) * 2.0 - 1.0)));
	return w - abs(p.y);
}

void fragment() {
	if (mi_copre_da(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD, 4.6)) discard;
	vec2 q = floor(clamp(UV, 0.0, 0.999) * 2.0);
	vec2 l = fract(UV * 2.0);
	int specie = int(q.x) + int(q.y) * 2;   // 0 ciliegio, 1 pino, 2 acero, 3 foglie
	float fitte = specie == 1 ? 13.0 : 9.0;
	vec2 g = l * fitte, i = floor(g), f = fract(g);
	float passo = max(length(dFdx(UV)), length(dFdy(UV))) * 2.0 * fitte;       // celle per punto dello schermo
	float lontano = smoothstep(0.13, 0.30, passo);
	float luce = 1.08 - l.y * 0.5;
	float alfa = 0.0, id = 0.0, scuro = 1.0, vena = 0.0;
	vec2 piega = vec2(0.0);
	if (lontano > 0.0) {                    // macchie: celle sparse dentro un disco
		float d = 9.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + vec2(h21(i + o), h21(i + o + 9.0)) - f;
			if (specie == 1) r.x *= 2.4;          // aghi: macchie strette
			float dd = length(r);
			if (dd < d) { d = dd; id = h21(i + o + 5.0); }
		}
		float disco = 1.0 - smoothstep(0.36, 0.47, length((l - 0.5) * vec2(1.0, 1.08)));
		alfa = (1.0 - smoothstep(0.30, 0.52, d)) * disco * lontano;
		scuro = 1.0 - smoothstep(0.1, 0.5, d) * 0.35;
	}
	if (lontano < 1.0) {                    // foglie intere, una sull'altra: vince quella col numero più alto
		float lunga = specie == 0 ? 0.62 : specie == 1 ? 1.30 : specie == 2 ? 0.98 : 0.88;
		float cima = -1.0, dentro = 0.0, idf = 0.0, vf = 0.0;
		vec2 pf = vec2(0.0), gira = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 centro = o + vec2(h21(i + o), h21(i + o + 9.0));
			if (length(((i + centro) / fitte - 0.5) * vec2(1.0, 1.08)) > 0.41) continue;      // il cespo è tondo, le foglie sul bordo intere
			float n = h21(i + o + 5.0), a = h21(i + o + 3.0);
			if (n < cima) continue;
			a = specie == 1 ? 1.5708 + (a - 0.5) * 1.3 : a * 6.2832;
			vec2 r = f - centro;
			vec2 p = vec2(r.x * cos(a) + r.y * sin(a), r.y * cos(a) - r.x * sin(a)) / (lunga * (0.82 + 0.36 * h21(i + o + 7.0)));
			float v;
			float e = forma(specie, p, v);
			if (e > 0.0) { cima = n; dentro = e; idf = n; vf = v; pf = p; gira = vec2(cos(a), sin(a)); }
		}
		float vicino = 1.0 - lontano;
		alfa += clamp(dentro / max(passo * 1.6, 0.02), 0.0, 1.0) * vicino;
		id = mix(idf, id, lontano);
		// quelle sotto stanno all'ombra di quelle sopra; ogni foglia è un po' curva e prende la luce a modo suo
		scuro = mix((0.62 + 0.38 * idf) * (0.86 + 0.20 * clamp(pf.x * 0.5 + 0.5, 0.0, 1.0)), scuro, lontano);
		vena = vf * vicino;
		piega = (vec2(h21(vec2(idf, 1.7)), h21(vec2(idf, 4.1))) - 0.5 + gira.yx * vec2(-1.0, 1.0) * clamp(pf.y * 2.0, -1.0, 1.0) * 0.6) * vicino;
	}
	vec3 col, segno;
	if (specie == 0) { col = mix(vec3(0.88, 0.45, 0.60), vec3(1.0, 0.86, 0.91), id); segno = vec3(0.80, 0.18, 0.36); }
	else if (specie == 1) { col = mix(vec3(0.10, 0.24, 0.13), vec3(0.34, 0.54, 0.26), id); segno = vec3(0.50, 0.66, 0.36); }
	else if (specie == 2) { col = mix(vec3(0.66, 0.16, 0.09), vec3(0.94, 0.60, 0.18), id); segno = vec3(1.0, 0.72, 0.30); }
	else { col = mix(vec3(0.22, 0.42, 0.14), vec3(0.42, 0.62, 0.22), id); segno = vec3(0.62, 0.78, 0.36); }
	vec3 foglia = mix(col, segno, clamp(vena, 0.0, 1.0) * 0.55) * luce * tinta * scuro;
	float grigio = dot(foglia, vec3(0.3, 0.55, 0.15));
	foglia = mix(foglia, vec3(1.06, 1.0, 0.92) * grigio, cenere);
	foglia = mix(foglia, mix(foglia, vec3(grigio), 0.5) * tinta_notte * 1.2, notte * forza_notte);
	ALBEDO = foglia;
	EMISSION = foglia * tinta_notte * (0.4 + 0.6 * id) * luce_notte * notte;
	ALPHA = alfa;
	ALPHA_SCISSOR_THRESHOLD = soglia;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = col * 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(NORMAL + vec3(piega * 0.75, 0.0));
}

shader_type spatial;
// Chiome di alberi e cespugli: le UV dei modelli puntano a un atlante 2×2 (ciliegio, pino / acero, foglie), dipinto una volta per tutte da tools/antico/foglie.py
// (prima lo si ricalcolava qui, foglia per foglia, in ogni punto dello schermo: era la spesa più grossa del bosco). Ondeggiano col vento. Da vicino ogni macchia è una foglia intera con la sua forma (fiori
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
global uniform sampler2D foglie : filter_nearest, repeat_disable;     // da lontano, da vicino, la piega: tre riquadri uno sotto l'altro

varying vec3 tinta;
varying vec3 mondo;

void vertex() {
	tinta = COLOR.rgb;
	vec3 pi = MODEL_MATRIX[3].xyz;
	float hh = max(0.0, VERTEX.y) / 6.0;
	float sw = sin(TIME * 1.2 + pi.x * 0.21 + pi.z * 0.17) * 0.16 + sin(TIME * 3.3 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * 0.05;
	VERTEX.x += sw * hh;
	VERTEX.z += sw * 0.6 * hh;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = floor(clamp(UV, 0.0, 0.999) * 2.0);
	vec2 l = fract(UV * 2.0);
	int specie = int(q.x) + int(q.y) * 2;   // 0 ciliegio, 1 pino, 2 acero, 3 foglie
	float fitte = specie == 1 ? 13.0 : 9.0;
	float passo = max(length(dFdx(UV)), length(dFdy(UV))) * 2.0 * fitte;       // celle per punto dello schermo
	float lontano = smoothstep(0.13, 0.30, passo);
	float luce = 1.08 - l.y * 0.5;
	float alfa = 0.0, id = 0.0, scuro = 1.0, vena = 0.0;
	vec2 piega = vec2(0.0);
	vec2 uv = clamp(UV, 0.001, 0.999);
	if (lontano > 0.0) {                    // macchie sparse dentro un disco
		vec3 t = textureLod(foglie, vec2(uv.x, uv.y / 3.0), 0.0).rgb;
		alfa = t.r * lontano;
		id = t.g;
		scuro = t.b;
	}
	if (lontano < 1.0) {                    // foglie intere, una sull'altra
		vec3 t = textureLod(foglie, vec2(uv.x, (uv.y + 1.0) / 3.0), 0.0).rgb;
		vec3 p = textureLod(foglie, vec2(uv.x, (uv.y + 2.0) / 3.0), 0.0).rgb;
		float vicino = 1.0 - lontano;
		alfa += clamp(t.r * t.r / max(passo * 1.6, 0.02), 0.0, 1.0) * vicino;
		id = mix(t.g, id, lontano);
		// quelle sotto stanno all'ombra di quelle sopra; ogni foglia è un po' curva e prende la luce a modo suo
		scuro = mix(p.b * 1.1, scuro, lontano);
		vena = t.b * vicino;
		piega = (p.rg - 0.5) * 2.2 * vicino;
	}
	if (alfa < soglia || mi_copre_foglie(mondo, CAMERA_POSITION_WORLD, 4.6, id, specie == 3 ? 0.0 : 0.2)) discard;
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

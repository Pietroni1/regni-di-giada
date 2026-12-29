shader_type spatial;
// Il braciere della Fornace Chiusa (anime.gd; le piastre: tools/effetti/anime.py). `calore` 0-1: il bronzo si arroventa dal basso e dalle feritoie, rosso cupo, arancio, quasi bianco; dietro le
// feritoie (COLOR.g = 0) la brace c'è sempre.
render_mode cull_disabled, shadows_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.80, 0.50, 0.20);
uniform float calore = 0.0;
uniform float fase = 0.0;
varying vec3 pm;

vec3 fuoco(float k) { return mix(mix(vec3(0.42, 0.01, 0.0), vec3(1.0, 0.19, 0.01), smoothstep(0.0, 0.55, k)), vec3(1.0, 0.44, 0.07), smoothstep(0.6, 1.1, k)); }

void vertex() { pm = VERTEX; }

void fragment() {
	float k = rum3(pm * 9.0) * 0.7 + rum3(pm * 21.0) * 0.3;
	if (k < fase * 1.1) discard;
	if (COLOR.g < 0.5) {
		float b = fbm3(pm * 7.0 + vec3(0.0, -TIME * 0.9, 0.0));
		float q = clamp(b * 1.1 - 0.10 + calore * 0.65 - pm.y * 0.25 * (1.0 - calore), 0.0, 1.0);
		ALBEDO = vec3(0.02);
		EMISSION = fuoco(q) * (0.35 + 1.25 * q * (0.35 + calore));
		ROUGHNESS = 1.0;
	} else {
		float verde = smoothstep(0.60, 0.80, rum3(pm * 6.0 + 3.0)) * (1.0 - COLOR.r) * (1.0 - calore);
		ALBEDO = mix(colore * (0.40 + 0.75 * COLOR.r), vec3(0.16, 0.34, 0.28), verde * 0.7);
		METALLIC = 0.72;
		ROUGHNESS = 0.36 + 0.22 * (1.0 - COLOR.r);
		// il rovente sale dal basso, a chiazze
		float r = clamp(calore * 1.45 - 0.10 - pm.y * 0.95 * (1.0 - calore * 0.75) + (k - 0.5) * 0.45, 0.0, 1.0);
		EMISSION = colore * 0.13 * COLOR.r + fuoco(r) * r * r * 0.72 * (0.25 + 0.75 * COLOR.r * COLOR.r);
		ALBEDO *= 1.0 - 0.75 * r;          // rovente non riflette: è lui la luce
	}
	EMISSION += vec3(1.0, 0.6, 0.2) * 2.0 * (1.0 - smoothstep(fase * 1.1, fase * 1.1 + 0.1, k)) * step(0.001, fase);
}

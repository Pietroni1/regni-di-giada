shader_type spatial;
// La carpa che risale la cascata (salita.gd; la forma: tools/effetti/carpa.py). La strada è quella del drago (fx_drago.gdshaderinc): dove finisce (u = 1) c'è la porta, e di là non si vede più.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_drago.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0, 0.66, 0.16, 1.0);
uniform vec4 colore2 : source_color = vec4(1.0, 0.95, 0.78, 1.0);
uniform vec4 macchie : source_color = vec4(1.0, 0.20, 0.04, 1.0);
varying float strada;
varying float pinna;

// 0 al centro di una scaglia, 1 sul suo orlo; quelle verso la testa coprono le altre
float scaglia(vec2 q) {
	for (int k = 0; k < 2; k++) {
		float riga = floor(q.y) - float(k);
		float x = fract(q.x + 0.5 * mod(riga, 2.0)) - 0.5;
		float d = length(vec2(x * 1.05, (q.y - riga) * 0.62));
		if (k == 1 || d < 0.62) {
			return clamp(d / 0.62, 0.0, 1.0);
		}
	}
	return 1.0;
}

void vertex() {
	vec3 v = VERTEX, n = NORMAL;
	float q = -v.y, s = COLOR.g;
	// nuota: l'onda corre dalla testa alla coda e cresce; le pinne le vanno dietro
	v.x += sin(q * 6.2 - TIME * 17.0) * (0.010 + 0.085 * min(q * q, 1.6));
	v.x += s * sin(q * 9.0 + v.z * 7.0 - TIME * 14.0) * 0.050;
	v.z += s * step(0.05, abs(VERTEX.x)) * sin(TIME * 11.0 - q * 4.0) * 0.07;
	float u;
	VERTEX = piega(v, n, u);
	NORMAL = n;
	strada = u;
	pinna = COLOR.b;
}

void fragment() {
	if (strada > 1.0 || strada < 0.004) discard;
	vec3 N = normalize(NORMAL);
	float su = 0.5 + 0.5 * dot(N, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float orlo = pow(1.0 - clamp(abs(dot(N, normalize(VIEW))), 0.0, 1.0), 2.0);
	vec3 c;
	float a = 1.0;
	if (UV.x > 4.5) {
		c = mix(vec3(0.02, 0.015, 0.01), colore2.rgb * 1.6, smoothstep(0.75, 0.95, UV.y * 0.5 + su * 0.55));
		c = mix(c, colore.rgb * 1.2, 1.0 - smoothstep(0.10, 0.30, UV.y));
	} else if (UV.x > 1.5) {
		float h = UV.x - 2.0;                                      // 0 alla radice, 1 in punta
		float raggio_p = pow(abs(cos(UV.y * PI)), 14.0);
		float velo = 0.5 + 0.5 * rum(vec2(UV.y * 1.7, h * 3.0 - TIME * 1.6));
		c = mix(colore.rgb, colore2.rgb * 1.25, clamp(h * 0.75 + raggio_p * 0.45, 0.0, 1.0));
		c = mix(c, macchie.rgb, smoothstep(0.55, 0.75, rum(vec2(UV.y * 0.35, h * 2.0) + 3.0)) * 0.55);
		a = mix(0.92, 0.42 * velo + 0.55 * raggio_p, smoothstep(0.05, 0.55, h)) * (1.0 - smoothstep(0.80, 1.0, h + (rum(vec2(UV.y * 3.0, h * 9.0)) - 0.5) * 0.35));
	} else {
		float giro = abs(fract(UV.x + 0.5) - 0.5) * 2.0;          // 0 sul dorso, 1 sul ventre
		float testa_c = 1.0 - smoothstep(0.19, 0.24, UV.y - 0.02 * cos(UV.x * TAU));
		float s = scaglia(vec2(UV.x * 24.0, UV.y * 42.0));
		float filo = smoothstep(0.70, 0.98, s) * (1.0 - testa_c);
		vec3 base = mix(colore.rgb, colore2.rgb, smoothstep(0.45, 0.95, giro));
		float chiazza = smoothstep(0.52, 0.60, fbm(vec2(UV.y * 5.5, cos(UV.x * TAU) * 0.9 + 1.7)) + 0.16 * (1.0 - giro) - 0.05) * (1.0 - smoothstep(0.55, 0.85, giro));
		base = mix(base, macchie.rgb, chiazza);
		c = base * (0.30 + 0.72 * su) * (0.72 + 0.28 * (1.0 - s * (1.0 - testa_c))) * COLOR.r * 1.15;
		c = mix(c, colore2.rgb * 1.35, clamp(filo * (0.22 + 0.42 * su) + orlo * 0.75, 0.0, 1.0));
	}
	// vicino alla porta si fa tutta luce
	c = mix(c, colore2.rgb * 1.7, smoothstep(0.93, 1.0, strada));
	ALBEDO = c;
	ALPHA = a * colore.a;
}

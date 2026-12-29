shader_type spatial;
// Le corde fra chi tiene insieme un branco delle Prove e i suoi compagni (legame.gd). INSTANCE_CUSTOM: quale corda, dove comincia il pezzo lungo la corda (0-1), quanto è lungo, un seme.
// Con `cosa` si disegna quello che ci sta appeso: strisce di carta scritte (tipo 0), carboni che corrono verso i compagni (1), fiammelle che tornano indietro (2).
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled, specular_disabled;
#include "res://shader/comune.gdshaderinc"

uniform int tipo = 0;
uniform bool cosa = false;
uniform vec3 colore : source_color = vec3(0.6, 0.5, 1.0);
uniform vec3 mete[6];                                       // dal capo, in metri
uniform float quanto[6];                                    // 0 non c'è, 1 tesa
uniform float tempo = 0.0;

varying float v_u;
varying float v_seme;
varying float v_c;
varying vec2 v_q;

vec3 punto(int i, float u) {
	vec3 b = mete[i];
	float l = length(b);
	vec3 lato = normalize(cross(b + vec3(0.001, 0.0, 0.002), vec3(0.0, 1.0, 0.0)));
	float pancia = sin(u * PI);
	return b * u - vec3(0.0, 1.0, 0.0) * pancia * (tipo == 1 ? 0.05 : 0.11) * l * (1.0 + 0.12 * sin(tempo * 1.6 + float(i))) + lato * pancia * 0.10 * sin(u * 8.0 - tempo * (tipo == 1 ? 7.0 : 2.4) + float(i) * 2.0);
}

void vertex() {
	int i = int(INSTANCE_CUSTOM.x + 0.5);
	float q = quanto[i];
	v_seme = INSTANCE_CUSTOM.w;
	v_c = q;
	v_q = UV;
	if (q <= 0.001) {
		VERTEX = vec3(0.0, -60.0, 0.0);
	} else if (!cosa) {
		float u0 = INSTANCE_CUSTOM.y * q, u1 = (INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.z * 1.04) * q;
		vec3 a = punto(i, u0), b = punto(i, min(u1, 1.0)), d = normalize(b - a + vec3(0.0, 0.0001, 0.0));
		vec3 x = normalize(cross(d, abs(d.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0))), y = cross(x, d);
		float t = VERTEX.y + 0.5, grossa = tipo == 0 ? 0.046 : tipo == 1 ? 0.052 + 0.018 * sin((u0 + t * (u1 - u0)) * 24.0 - tempo * 9.0) : 0.028;
		v_u = mix(u0, u1, t);
		VERTEX = mix(a, b, t) + (x * VERTEX.x + y * VERTEX.z) * grossa;
		NORMAL = normalize(x * NORMAL.x + y * NORMAL.z);
	} else {
		float verso = tipo == 1 ? 1.0 : tipo == 2 ? -1.0 : 0.0;
		float u = fract(INSTANCE_CUSTOM.y + 0.07 + tempo * 0.42 * verso);
		v_u = u;
		float c = smoothstep(u - 0.02, u + 0.05, q) * (verso == 0.0 ? 1.0 : smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u));
		vec3 p = punto(i, u);
		if (tipo == 0) {
			// la carta pende dalla corda e il vento la gira
			vec3 lungo = normalize(mete[i] * vec3(1.0, 0.0, 1.0) + vec3(0.001, 0.0, 0.0));
			float giu = -VERTEX.y, g = 0.5 * sin(tempo * 1.7 + v_seme * 30.0);
			vec3 l = normalize(lungo * cos(g) + cross(lungo, vec3(0.0, 1.0, 0.0)) * sin(g)), f = cross(l, vec3(0.0, 1.0, 0.0));
			float vento = giu * giu * 0.16 * sin(tempo * 3.1 + v_seme * 20.0 + giu * 2.0);
			VERTEX = p + (l * VERTEX.x * 0.19 - vec3(0.0, 1.0, 0.0) * giu * (0.46 + 0.14 * v_seme) + f * vento) * c;
			NORMAL = f;
		} else {
			float m = (tipo == 1 ? 0.24 : 0.34) * (0.7 + 0.6 * v_seme) * c;
			VERTEX = p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + (tipo == 2 ? vec3(0.0, 1.0, 0.0) : INV_VIEW_MATRIX[1].xyz) * VERTEX.y) * m;
			NORMAL = INV_VIEW_MATRIX[2].xyz;
		}
	}
}

void fragment() {
	if (!cosa) {
		if (tipo == 0) {
			// paglia di riso ritorta
			float trefoli = 0.5 + 0.5 * sin((v_u * 130.0 + v_q.x * 2.0) * PI);
			ALBEDO = mix(vec3(0.16, 0.12, 0.07), vec3(0.62, 0.52, 0.34), trefoli);
			EMISSION = colore * (0.18 + 1.10 * pow(0.5 + 0.5 * sin(v_u * 14.0 - tempo * 3.0), 6.0));
		} else if (tipo == 1) {
			float corre = pow(0.5 + 0.5 * sin(v_u * 24.0 - tempo * 9.0), 3.0);
			ALBEDO = vec3(0.05, 0.03, 0.025);
			EMISSION = colore * (0.35 + 2.4 * corre) + vec3(1.0, 0.7, 0.3) * corre * corre * 0.6;
		} else {
			float corre = pow(0.5 + 0.5 * sin(v_u * 18.0 + tempo * 6.0), 4.0);
			ALBEDO = vec3(0.02, 0.05, 0.03);
			EMISSION = mix(colore, vec3(1.0), 0.25 * corre) * (0.6 + 1.6 * corre);
		}
		ROUGHNESS = 0.9;
	} else if (tipo == 0) {
		// tre segni di pennello, uno diverso dall'altro su ogni carta; in fondo il sigillo rosso
		vec2 q = v_q;
		float carta = rum(q * vec2(9.0, 22.0) + v_seme * 50.0), nero = 0.0;
		for (int k = 0; k < 4; k++) {
			float y = 0.16 + 0.17 * float(k), s = fract(v_seme * (7.0 + float(k) * 3.1));
			nero = max(nero, smoothstep(0.030, 0.012, abs(q.y - y - (q.x - 0.5) * (s - 0.5) * 0.25)) * smoothstep(0.34, 0.26, abs(q.x - 0.5 + (s - 0.5) * 0.18)));
			nero = max(nero, smoothstep(0.055, 0.030, abs(q.x - 0.35 - 0.3 * s)) * smoothstep(0.085, 0.060, abs(q.y - y - 0.04)));
		}
		float sigillo = step(abs(q.x - 0.5), 0.17) * step(abs(q.y - 0.88), 0.055);
		if (q.y > 0.965 + 0.05 * (carta - 0.5)) discard;
		ALBEDO = mix(mix(vec3(0.70, 0.63, 0.46) * (0.75 + 0.4 * carta), vec3(0.02, 0.015, 0.03), nero), vec3(0.55, 0.05, 0.04), sigillo);
		EMISSION = colore * (0.30 + 2.2 * nero * (0.55 + 0.45 * sin(tempo * 2.6 + v_seme * 30.0)));
		ROUGHNESS = 0.95;
	} else {
		vec2 q = (v_q - 0.5) * 2.0;
		float n = rum(q * 2.6 + vec2(v_seme * 40.0, tempo * (tipo == 1 ? 2.0 : 5.0)));
		float d;
		if (tipo == 1) d = length(q) + (n - 0.5) * 0.55;                                        // un carbone, coi bordi rotti
		else d = length(vec2(q.x * (1.5 + 1.1 * clamp(-q.y, -0.4, 1.0)), q.y * 0.95)) + (n - 0.5) * 0.5;      // una fiammella a goccia
		if (d > 0.78) discard;
		float cuore = smoothstep(0.62, 0.10, d);
		ALBEDO = tipo == 1 ? vec3(0.06, 0.03, 0.02) : vec3(0.0);
		EMISSION = colore * (0.7 + 1.1 * cuore) + mix(colore, vec3(1.0), 0.6) * cuore * cuore * 1.3;
	}
}

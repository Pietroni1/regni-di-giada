shader_type spatial;
// Gli oggetti attorno al copricapo potenziato (elmi.gd): tamburi del tuono, lame da lancio, falci, teschi. Il movimento è tutto qui.
// INSTANCE_CUSTOM: angolo, distanza, altezza (o quanto sta dietro, se il giro è in piedi), seme. COLOR della copia: metà della misura, metà più mezzo giro al secondo, se il giro è in piedi.
render_mode shadows_disabled, cull_disabled;
#include "res://shader/comune.gdshaderinc"

uniform int quale = 0;                                      // 0 tamburi, 1 lame, 2 falci, 3 teschi
uniform float giri = 0.0;                                    // al secondo, per chi segue una cometa: nella copia il numero è arrotondato, e dopo mezz'ora la scia era altrove
instance uniform vec4 colore : source_color = vec4(0.6, 0.8, 1.0, 1.0);
instance uniform vec4 colore2 : source_color = vec4(1.0);
instance uniform vec4 stato = vec4(0.0);                    // tempo, slancio di un colpo

varying vec3 v_q;
varying float v_seme;
varying float v_colpo;                                      // il tamburo appena battuto

mat3 asse_z(float a) { return mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0)); }

void vertex() {
	float t = stato.x, s = INSTANCE_CUSTOM.w, misura = COLOR.r * 2.0, vel = (COLOR.g - 0.5) * 2.0;
	bool in_piedi = COLOR.b > 0.5;
	vec3 centro, p = VERTEX, n = NORMAL;
	mat3 m = mat3(1.0);
	v_q = VERTEX;
	v_seme = s;
	v_colpo = 0.0;
	if (quale == 0) {
		// un colpo di mazza dopo l'altro, dal primo all'ultimo: la pelle si accende e il tamburo sobbalza
		float a = INSTANCE_CUSTOM.x, giro = fract(t * 0.42 - s * 0.62);
		v_colpo = exp(-giro * 7.0) + stato.y * exp(-fract(t * 2.6 - s * 0.9) * 4.0);
		float r = INSTANCE_CUSTOM.y + 0.022 * sin(t * 1.6 + s * 20.0) + 0.05 * stato.y;
		centro = vec3(sin(a) * r, 0.10 + cos(a) * r, INSTANCE_CUSTOM.z);
		m = asse_z(-a);
		misura *= 1.0 + 0.16 * v_colpo;
		p.z *= 1.0 - 0.10 * v_colpo;
	} else if (quale == 1) {
		float a = INSTANCE_CUSTOM.x + TAU * (in_piedi ? vel * t : giri * TIME);
		if (in_piedi) {                                     // a raggiera, le punte in fuori
			float r = INSTANCE_CUSTOM.y + 0.020 * sin(t * 1.9 + s * 30.0) + 0.10 * stato.y;
			vec3 fuori = vec3(cos(a), sin(a), 0.0);
			centro = fuori * r + vec3(0.0, 0.155, INSTANCE_CUSTOM.z);
			m = mat3(vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0), fuori);
		} else {                                            // la strada è quella delle comete (stesso giro, stessa pendenza): la scia esce dall'anello
			vec3 q = vec3(cos(a), 0.0, sin(a)) * INSTANCE_CUSTOM.y, d = vec3(-sin(a), 0.0, cos(a)) * sign(giri);
			vec2 k = vec2(0.16, 0.10);
			mat3 px = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(k.x), sin(k.x)), vec3(0.0, -sin(k.x), cos(k.x)));
			mat3 g = asse_z(k.y) * px;
			centro = g * q + vec3(0.0, INSTANCE_CUSTOM.z, 0.0);
			d = normalize(g * d);
			vec3 su = normalize(vec3(0.0, 1.0, 0.0) - d * d.y);
			float rollio = t * 1.4 + s * 6.0;
			vec3 l = cross(su, d);
			m = mat3(l * cos(rollio) + su * sin(rollio), su * cos(rollio) - l * sin(rollio), d);
			centro += d * 0.05;
		}
	} else if (quale == 2) {
		// una sega attorno alla testa: ogni falce sdraiata sul giro, il filo verso il centro, la punta avanti
		float a = INSTANCE_CUSTOM.x + TAU * vel * t + 2.2 * stato.y;
		float r = INSTANCE_CUSTOM.y + 0.08 * stato.y;
		vec3 fuori = vec3(cos(a), 0.0, sin(a)), lungo = vec3(-sin(a), 0.0, cos(a));
		centro = fuori * (r - 0.08) + vec3(0.0, INSTANCE_CUSTOM.z + 0.030 * sin(a * 2.0 + t * 1.3), -0.03);
		float china = 0.80 + 0.14 * sin(t * 1.1 + s * 25.0);     // mezze alzate: da dietro una corona, dall'alto una sega
		vec3 giu = normalize(-fuori * cos(china) * 0.4 + vec3(0.0, sin(china), 0.0));
		m = mat3(lungo, giu, cross(lungo, giu));
	} else {
		float a = INSTANCE_CUSTOM.x + TAU * giri * TIME;
		vec3 fuori = vec3(cos(a), 0.0, sin(a)), avanti = vec3(-sin(a), 0.0, cos(a)) * sign(giri);
		centro = fuori * INSTANCE_CUSTOM.y + vec3(0.0, INSTANCE_CUSTOM.z, 0.0);
		float china = -0.25 + 0.22 * sin(t * 1.7 + s * 40.0);
		vec3 av = normalize(avanti * cos(china) + vec3(0.0, sin(china), 0.0)), su = normalize(vec3(0.0, 1.0, 0.0) + fuori * -0.25 - av * dot(vec3(0.0, 1.0, 0.0) + fuori * -0.25, av));
		m = mat3(cross(su, av), su, av);
	}
	VERTEX = centro + (m * p) * misura;
	NORMAL = normalize(m * n);
}

void fragment() {
	vec3 c1 = colore.rgb, c2 = colore2.rgb;
	float nv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), t = stato.x;
	if (quale == 0) {
		float r = length(v_q.xy), a = atan(v_q.x, v_q.y);
		bool pelle = abs(v_q.z) > 0.495 && r < 0.83;
		if (pelle) {
			// tre virgole che si rincorrono, dipinte sulla pelle: si accendono a ogni colpo
			float g = 0.0;
			for (int i = 0; i < 3; i++) {
				float b = float(i) * TAU / 3.0 + (v_q.z > 0.0 ? 0.4 : -0.4);
				vec2 c = vec2(sin(b), cos(b)) * 0.34;
				float testa = smoothstep(0.215, 0.185, length(v_q.xy - c));
				float da = mod(a - b + TAU, TAU), rc = mix(0.44, 0.70, da / 2.5), w = 0.135 * (1.0 - da / 2.6);
				float coda = da < 2.5 ? smoothstep(w, w - 0.03, abs(r - rc)) : 0.0;
				g = max(g, max(testa, coda));
			}
			float vena = rum(v_q.xy * 9.0 + v_seme * 40.0);
			ALBEDO = mix(vec3(0.46, 0.38, 0.27) * (0.72 + 0.45 * vena), vec3(0.03, 0.03, 0.05), g);
			EMISSION = c1 * g * (0.55 + 4.2 * v_colpo) + c2 * (1.0 - smoothstep(0.0, 0.8, r)) * v_colpo * 0.55;
			ROUGHNESS = 0.75;
		} else {
			float chiodi = smoothstep(0.30, 0.16, length(vec2(fract(a / TAU * 16.0) - 0.5, (abs(v_q.z) - 0.42) * 4.2)));
			float orlo = step(0.375, abs(v_q.z));
			vec3 lacca = vec3(0.028, 0.030, 0.042) * (0.7 + 0.6 * rum(vec2(a * 7.0, v_q.z * 3.0)));
			ALBEDO = mix(mix(lacca, vec3(0.13, 0.12, 0.13), orlo), vec3(0.62, 0.60, 0.62), chiodi * orlo);
			METALLIC = 0.7 * max(orlo * 0.6, chiodi * orlo);
			ROUGHNESS = mix(0.28, 0.42, orlo);
			EMISSION = c1 * pow(1.0 - nv, 2.6) * (0.25 + 0.9 * v_colpo);
		}
	} else if (quale == 1) {
		float filo = smoothstep(0.0, 0.024, abs(v_q.x)), lama = step(-0.012, v_q.z);
		ALBEDO = mix(vec3(0.07, 0.045, 0.05) * (0.6 + 0.8 * step(0.5, fract(v_q.z * 90.0 + v_q.x * 40.0))), mix(vec3(0.10, 0.10, 0.12), vec3(0.72, 0.74, 0.80), filo), lama);
		METALLIC = 0.8 * lama;
		ROUGHNESS = 0.30;
		EMISSION = c1 * lama * (0.18 + 0.75 * smoothstep(0.45, 1.0, filo) + 1.4 * stato.y * filo);
	} else if (quale == 2) {
		// il ferro è nero, il filo rovente
		float dal_filo = UV.y, n = fbm3(v_q * 30.0 + v_seme * 9.0);
		ALBEDO = mix(vec3(0.10, 0.085, 0.085), vec3(0.40, 0.37, 0.36), n * 0.7);
		METALLIC = 0.75;
		ROUGHNESS = 0.36;
		float arde = smoothstep(0.42, 0.0, dal_filo), corre = 0.6 + 0.4 * sin(UV.x * 9.0 - t * 6.0 + v_seme * 30.0);
		EMISSION = c1 * arde * (1.5 + 1.3 * corre + 2.0 * stato.y) + c1 * pow(1.0 - nv, 3.0) * 0.4;
	} else {
		// anneriti dal fuoco, con la brace negli occhi e nelle crepe
		float n = fbm3(v_q * 26.0 + vec3(0.0, 0.0, v_seme * 9.0));
		float orbita = (1.0 - smoothstep(0.013, 0.026, length(vec2(abs(v_q.x) - 0.032, v_q.y + 0.004)))) * smoothstep(0.02, 0.05, v_q.z);
		float crepa = (1.0 - smoothstep(0.010, 0.038, abs(fbm3(v_q * 21.0 + v_seme * 7.0) - 0.5))) * (0.55 + 0.45 * sin(t * 5.0 + v_seme * 30.0));
		ALBEDO = mix(mix(vec3(0.085, 0.066, 0.048), vec3(0.44, 0.38, 0.28), smoothstep(0.30, 0.72, n)), vec3(0.015), max(orbita, crepa));
		ROUGHNESS = 0.9;
		SPECULAR = 0.2;
		EMISSION = c1 * (3.4 * orbita + crepa * (1.1 + 1.4 * stato.y));
	}
}

shader_type spatial;
// Gli oggetti attorno al copricapo potenziato (elmi.gd): tamburi del tuono, lame da lancio, falci, teschi. Il movimento è tutto qui.
// INSTANCE_CUSTOM: angolo, distanza, altezza (o quanto sta dietro, se il giro è in piedi), seme. COLOR della copia: metà della misura, metà più mezzo giro al secondo, se il giro è in piedi.
// Le materie sono quelle dipinte a mano dello stile antico (pelli_antiche), al posto dei riquadri di tre centimetri del traduttore: un tamburo largo una spanna ne prendeva cinque, ed era una pallina chiara.
render_mode diffuse_lambert, specular_disabled, shadows_disabled, cull_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform int quale = 0;                                      // 0 tamburi, 1 lame, 2 falci, 3 teschi
global uniform float notte;
uniform float giri = 0.0;                                    // al secondo, per chi segue una cometa: nella copia il numero è arrotondato, e dopo mezz'ora la scia era altrove
instance uniform vec4 colore : source_color = vec4(0.6, 0.8, 1.0, 1.0);
instance uniform vec4 colore2 : source_color = vec4(1.0);
instance uniform vec4 stato = vec4(0.0);                    // tempo, slancio di un colpo

varying vec3 v_q;
varying flat float v_grande;                                // i metri di un'unità della forma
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
	v_grande = misura;
	VERTEX = centro + (m * p) * misura;
	NORMAL = normalize(m * n);
}

// una pelle stesa in metri, e il suo tono
vec4 pelle(vec2 m, int strato) { return texture(scolpite, vec3(m * 3.2 / LATO + v_seme * 7.3, float(strato))); }
vec3 ferro(vec3 tinta, vec4 k, float sporco) { return rampa(mix(tinta * vec3(0.86, 1.0, 1.22), vec3(0.050, 0.030, 0.018), 0.55 * k.g), clamp(0.40 + (k.r - 0.40) * 1.05 - sporco, 0.0, 1.0)); }

void fragment() {
	vec3 c1 = colore.rgb;
	float t = stato.x, arde = 0.0;
	vec2 m = v_q.xy * v_grande;
	vec3 c;
	if (quale == 0) {
		float r = length(v_q.xy), a = atan(v_q.x, v_q.y);
		if (abs(v_q.z) > 0.495 && r < 0.83) {
			// cuoio vecchio, scuro dove batte la mazza e verso l'orlo; sopra, tre virgole d'inchiostro che si rincorrono: a ogni colpo ci passa la brace
			float g = 0.0;
			for (int i = 0; i < 3; i++) {
				float b = float(i) * TAU / 3.0 + (v_q.z > 0.0 ? 0.4 : -0.4);
				vec2 q = vec2(sin(b), cos(b)) * 0.34;
				float testa = smoothstep(0.235, 0.205, length(v_q.xy - q));
				float da = mod(a - b + TAU, TAU), rc = mix(0.44, 0.70, da / 2.5), w = 0.155 * (1.0 - da / 2.6);
				float coda = da < 2.5 ? smoothstep(w, w - 0.03, abs(r - rc)) : 0.0;
				g = max(g, max(testa, coda));
			}
			vec4 k = pelle(m, OSSO);
			float unto = pn_rr(v_q.xy * 5.0 + v_seme * 40.0);
			c = rampa(mix(vec3(0.150, 0.092, 0.044), vec3(0.060, 0.032, 0.016), clamp(smoothstep(0.42, 0.78, unto) * 0.7 + smoothstep(0.58, 0.84, r) * 0.8, 0.0, 1.0)), clamp(0.42 + (k.r - 0.40) * 0.9, 0.0, 1.0));
			g *= step(0.16, pn_rr(v_q.xy * 13.0 - v_seme * 9.0));                               // l'inchiostro è consumato
			c = mix(c, vec3(0.006, 0.005, 0.007), g * 0.94);
			arde = g * (0.20 + 0.85 * v_colpo) * (0.72 + 0.5 * pn_rr(v_q.xy * 8.0 + t));
		} else {
			// la botte di lacca rossa, screpolata, fra due cerchi di ferro coi chiodi
			float chiodo = smoothstep(0.34, 0.24, length(vec2(fract(a / TAU * 12.0) - 0.5, (abs(v_q.z) - 0.42) * 3.6))), orlo = step(0.375, abs(v_q.z));
			vec4 k = pelle(vec2(a * v_grande, v_q.z * v_grande), orlo > 0.5 ? FERRO : LEGNO);
			c = orlo > 0.5 ? ferro(vec3(0.070), k, 0.16 - 0.52 * chiodo) : rampa(mix(vec3(0.120, 0.016, 0.011), vec3(0.055, 0.032, 0.018), step(0.60, k.g)), clamp(0.40 + (k.r - 0.40) * 1.1, 0.0, 1.0));
			arde = 0.55 * v_colpo * orlo * chiodo;
		}
	} else if (quale == 1) {
		// una lama da lancio: ferro scuro battuto, la costola e il filo affilati di fresco; il codolo fasciato di stoffa
		m = vec2(v_q.x, v_q.z) * v_grande;
		float larga = mix(0.024, 0.0, clamp((v_q.z - 0.030) / 0.090, 0.0, 1.0)), filo = smoothstep(0.55, 0.85, abs(v_q.x) / max(larga, 0.003));
		vec4 k = pelle(m, FERRO);
		if (v_q.z > -0.012) {
			c = ferro(vec3(0.098), k, 0.10 - 0.42 * filo * step(0.20, pn_rr(vec2(v_q.z * 90.0, v_seme * 20.0))));
			arde = filo * (0.26 + 0.60 * stato.y) * smoothstep(0.30, 0.55, pn_rr(vec2(v_q.z * 60.0 - t * 1.6, v_seme * 31.0)));
		} else {
			c = vec3(0.090, 0.022, 0.018) * (0.5 + 0.8 * step(0.45, fract(v_q.z * 90.0 + v_q.x * 40.0)));
		}
	} else if (quale == 2) {
		// il ferro è nero e sbeccato; la brace sta solo sul filo, a tratti che corrono
		vec4 k = pelle(m, FERRO);
		c = ferro(vec3(0.066), k, 0.10 * (1.0 - UV.y));
		arde = smoothstep(0.30, 0.04, UV.y) * (0.34 + 0.50 * smoothstep(0.35, 0.65, pn_r(UV.x * 9.0 - t * 2.2 + v_seme * 30.0)) + 0.4 * stato.y);
	} else {
		// ossa ingiallite e sporche nei buchi; la brace negli occhi, e in qualche crepa
		vec4 k = pelle(vec2(v_q.x + v_q.z * 0.7, v_q.y + v_q.z * 0.35) * v_grande, OSSO);
		float orbita = (1.0 - smoothstep(0.013, 0.026, length(vec2(abs(v_q.x) - 0.032, v_q.y + 0.004)))) * smoothstep(0.02, 0.05, v_q.z), sporco = smoothstep(0.42, 0.72, pn_rr(vec2(v_q.x + v_q.z, v_q.y) * 26.0 + v_seme * 9.0));
		c = rampa(mix(vec3(0.205, 0.160, 0.100), vec3(0.075, 0.046, 0.024), sporco * 0.8), clamp(0.40 + (k.r - 0.40) * 1.1, 0.0, 1.0)) * (1.0 - 0.9 * orbita);
		arde = max(orbita * (0.80 + 0.20 * sin(t * 5.0 + v_seme * 30.0)), step(0.66, k.g) * 0.30 * (0.6 + stato.y));
	}
	ALBEDO = c;
	arde = clamp(arde, 0.0, 1.0);
	EMISSION = c * mix(0.10, 0.22, notte) + pn_brace(c1, arde) * smoothstep(0.16, 0.30, arde);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

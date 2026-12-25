shader_type spatial;
// Quello che sta dietro ai tre, su un quadrato grande. `tipo`: 0 la raggiera da teatro di Rong · 1 il sole d'inchiostro di Hao · 2 l'eclissi di Nuo (il disco è nero davvero: copre le stelle)
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform int tipo = 0;
uniform vec3 colore : source_color = vec3(1.0, 0.35, 0.10);
uniform vec3 colore_b : source_color = vec3(1.0, 0.75, 0.35);
uniform float forza = 1.0;
uniform float buco = 0.0;                                        // la parte in basso che sfuma

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = atan(p.x, -p.y), t = TIME, com = smoothstep(0.10, 0.85, comparsa);
	vec3 c = vec3(0.0);
	float al = 0.0;
	if (tipo == 0) {
		float raggi = 0.0, lungo = 0.92;
		for (int k = 0; k < 9; k++) {
			float fk = float(k), mira = (h21(vec2(fk, 3.0)) - 0.5) * 4.6 + 0.30 * sin(t * (0.13 + 0.05 * h21(vec2(fk, 7.0))) + fk * 2.0), largo = mix(0.035, 0.130, h21(vec2(fk, 11.0)));
			raggi += pow(smoothstep(largo * 1.6, 0.0, abs(a - mira)), 1.5) * mix(0.35, 1.0, h21(vec2(fk, 13.0)));
		}
		float polvere = 0.45 + 1.0 * fbm(vec2(a * 5.0, r * 4.0 - t * 0.25)), q = r / lungo;
		float f = pow(clamp(1.0 - q, 0.0, 1.0), 1.4) * (0.16 + 0.95 * raggi) * polvere;
		c = mix(colore, colore_b, smoothstep(0.60, 0.10, r)) * f * forza + colore_b * pow(smoothstep(0.50, 0.0, r), 3.0) * 0.55 * forza;
	} else if (tipo == 1) {
		// un cerchio fatto con un colpo solo: comincia pieno d'inchiostro e finisce asciutto, a setole; attorno, l'acqua che si macchia
		float g = fract((a + 2.35) / 6.2831853), setole = rum(vec2((r - 0.50) * 90.0, g * 5.0 + 2.0)) * 0.6 + rum(vec2((r - 0.50) * 210.0, g * 9.0)) * 0.4, spesso = mix(0.115, 0.050, pow(g, 0.8)) * (0.85 + 0.3 * rum(vec2(g * 14.0, 1.0)));
		float via_ = abs(r - 0.52 - 0.020 * sin(g * 9.0)) / spesso, colpo = smoothstep(1.0, 0.82, via_ + 0.18 * (setole - 0.5)) * smoothstep(g * 0.95, g * 0.95 + 0.22, setole + 0.16) * smoothstep(0.0, 0.012, g) * smoothstep(1.0, 0.90, g);
		float n = fbm(vec2(a * 3.0, r * 5.0 - t * 0.12) + fbm(vec2(a * 5.0, r * 6.0 + t * 0.05)) * 1.2), macchia = smoothstep(0.95, 0.30, r + 0.60 * (n - 0.45));
		al = macchia * 0.70;
		c = colore * colpo * forza * (0.55 + 0.75 * setole + 0.9 * pow(0.5 + 0.5 * sin(g * 6.28 - t * 0.8), 8.0)) + colore * smoothstep(3.2, 0.6, via_) * 0.10 * forza + colore_b * smoothstep(0.52, 0.10, r) * 0.05 * forza;
	} else {
		float n = fbm(vec2(a * 6.0, r * 1.8 - t * 0.05)), m = rum(vec2(a * 34.0, r * 1.2)), bordo = 0.40;
		float fuori = max(r - bordo, 0.0), chioma = exp(-fuori * (7.5 - 5.0 * n)) * (0.45 + 0.75 * m * n * 2.0) * step(bordo, r), filo = smoothstep(0.020, 0.0, abs(r - bordo)), perla = pow(smoothstep(0.105, 0.0, length(p - vec2(sin(-0.75), -cos(-0.75)) * bordo * vec2(1.0, 1.0))), 2.0);
		float disco = smoothstep(bordo + 0.004, bordo - 0.004, r);
		c = (mix(colore, colore_b, exp(-fuori * 9.0)) * chioma * 1.5 + colore_b * filo * 1.8 + vec3(1.0, 0.95, 0.85) * perla * 2.2) * forza * (0.92 + 0.08 * sin(t * 0.7));
		al = disco * 0.985;
		c *= 1.0 - disco * 0.9;
	}
	float via = smoothstep(1.0, 0.70, r) * mix(1.0, smoothstep(0.95, 0.35, UV.y), buco) * com;
	ALBEDO = c * via;
	ALPHA = al * via;
}

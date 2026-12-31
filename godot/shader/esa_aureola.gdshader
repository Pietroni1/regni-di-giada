shader_type spatial;
// Quello che sta dietro ai tre, su un quadrato grande. `tipo`: 0 la luna di sangue di Omote · 1 il cerchio d'inchiostro di Nanashi · 2 l'eclissi di Kotoba (il disco è nero davvero: copre le stelle). `quadretti`: quanti quadretti per mezzo lato
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shader/esattori.gdshaderinc"
#include "res://shader/mano.gdshaderinc"
uniform int tipo = 0;
uniform float preme = 1.0;                                       // tipo 3: quanto la mano è già sulla luna
uniform vec3 colore : source_color = vec3(1.0, 0.35, 0.10);
uniform vec3 colore_b : source_color = vec3(1.0, 0.75, 0.35);
uniform float forza = 1.0;
uniform float quadretti = 170.0;
uniform float buco = 0.0;                                        // la parte in basso che sfuma

void fragment() {
	vec2 p = (floor((UV * 2.0 - 1.0) * quadretti) + 0.5) / quadretti;
	float r = length(p), a = atan(p.x, -p.y), t = TIME, com = smoothstep(0.10, 0.85, comparsa);
	vec3 c = vec3(0.0);
	float al = 0.0;
	if (tipo == 0) {
		// una luna grande, rossa e malata, coi mari scuri; attorno il fumo che lei arrossa
		float bordo = 0.46, disco = step(r, bordo), k = clamp(r / bordo, 0.0, 1.0), mari = fbm(p * 4.6 + 3.0) * 0.6 + fbm(p * 11.0) * 0.4, buche = 0.0;
		for (int h = 0; h < 7; h++) { vec2 o = (vec2(h21(vec2(float(h), 3.0)), h21(vec2(float(h), 8.0))) - 0.5) * 0.72; float rr = mix(0.030, 0.085, h21(vec2(float(h), 12.0))), d = length(p - o); buche += smoothstep(rr * 0.22, 0.0, abs(d - rr)) * 0.35 - smoothstep(rr, rr * 0.6, d) * 0.22; }
		float luce_ = floor(clamp((0.40 + 0.75 * smoothstep(0.30, 0.70, mari) + buche) * (1.0 - 0.55 * k * k * k), 0.0, 1.5) * 9.0 + 0.5) / 9.0;
		float fumo = fbm(vec2(a * 2.2, r * 4.0 - t * 0.10)), alone = pow(clamp(1.0 - (r - bordo) / 0.50, 0.0, 1.0), 2.5) * (0.35 + 1.1 * fumo) * (1.0 - disco);
		c = mix(colore, colore_b, luce_) * luce_ * disco * forza + colore * floor(alone * 10.0 + 0.5) / 10.0 * 0.34 * forza;
		al = disco;
	} else if (tipo == 1) {
		// un cerchio fatto con un colpo solo: comincia pieno d'inchiostro e finisce asciutto, a setole; attorno, l'acqua che si macchia
		float g = fract((a + 2.35) / 6.2831853), setole = rum(vec2((r - 0.50) * 90.0, g * 5.0 + 2.0)) * 0.6 + rum(vec2((r - 0.50) * 210.0, g * 9.0)) * 0.4, spesso = mix(0.115, 0.050, pow(g, 0.8)) * (0.85 + 0.3 * rum(vec2(g * 14.0, 1.0)));
		float via_ = abs(r - 0.52 - 0.020 * sin(g * 9.0)) / spesso, colpo = smoothstep(1.0, 0.82, via_ + 0.18 * (setole - 0.5)) * smoothstep(g * 0.95, g * 0.95 + 0.22, setole + 0.16) * smoothstep(0.0, 0.012, g) * smoothstep(1.0, 0.90, g);
		float n = fbm(vec2(a * 3.0, r * 5.0 - t * 0.12) + fbm(vec2(a * 5.0, r * 6.0 + t * 0.05)) * 1.2), macchia = smoothstep(0.95, 0.30, r + 0.60 * (n - 0.45));
		al = macchia * 0.82;
		colpo = floor(colpo * 5.0 + 0.5) / 5.0;
		c = colore * colpo * forza * (0.30 + 0.50 * setole + 0.45 * pow(0.5 + 0.5 * sin(g * 6.28 - t * 0.8), 8.0)) + colore * smoothstep(2.4, 0.6, via_) * 0.035 * forza;
	} else if (tipo == 3) {
		// la prossima luna: grande, pallida, timbrata da una mano rossa che cola. Attorno, un alone freddo a gradini
		float bordo = 0.62, disco = step(r, bordo), kk = clamp(r / bordo, 0.0, 1.0), mari = fbm(p * 3.9 + 8.0) * 0.6 + fbm(p * 9.0 + 1.0) * 0.4, buche = 0.0;
		for (int h = 0; h < 6; h++) { vec2 o = (vec2(h21(vec2(float(h), 13.0)), h21(vec2(float(h), 18.0))) - 0.5) * 0.95; float rr = mix(0.030, 0.075, h21(vec2(float(h), 22.0))), dd = length(p - o); buche += smoothstep(rr * 0.22, 0.0, abs(dd - rr)) * 0.16 - smoothstep(rr, 0.0, dd) * 0.10; }
		float luce_ = floor(clamp((0.52 + 0.55 * smoothstep(0.28, 0.72, mari) + buche) * (1.0 - 0.42 * kk * kk * kk), 0.0, 1.4) * 9.0 + 0.5) / 9.0;
		vec2 g = vec2(p.x, -p.y + 0.12) / 0.42;
		float cola = 0.0;
		for (int h = 0; h < 5; h++) { float x0 = -0.36 + 0.19 * float(h), lungo = 0.25 + 0.5 * h21(vec2(float(h), 4.0)); cola = max(cola, step(abs(g.x - x0 - 0.02 * sin(g.y * 9.0 + float(h))), 0.030 * (1.0 + 0.6 * smoothstep(-0.45 - lungo * 0.8, -0.45 - lungo, g.y))) * step(g.y, -0.30) * step(-0.45 - lungo * preme, g.y)); }
		float timbro = max(mano_timbro(g, rum(p * 34.0) * 0.6 + rum(p * 80.0) * 0.4), cola * 0.95) * preme;
		vec3 pallida = mix(colore * 0.55, colore, luce_) * luce_;
		c = mix(pallida, colore_b * (0.55 + 0.5 * luce_), timbro) * disco * forza;
		float alone = pow(clamp(1.0 - (r - bordo) / 0.38, 0.0, 1.0), 2.6) * (0.5 + 0.8 * fbm(vec2(a * 2.0, r * 3.0 - t * 0.04))) * (1.0 - disco);
		c += mix(colore, colore_b, 0.35 * preme) * floor(alone * 16.0 + 0.5) / 16.0 * 0.15 * forza;
		al = disco;
	} else {
		float n = fbm(vec2(a * 6.0, r * 1.8 - t * 0.05)), m = rum(vec2(a * 34.0, r * 1.2)), bordo = 0.40;
		float fuori = max(r - bordo, 0.0), chioma = exp(-fuori * (7.5 - 5.0 * n)) * (0.45 + 0.75 * m * n * 2.0) * step(bordo, r), filo = smoothstep(0.020, 0.0, abs(r - bordo)), perla = pow(smoothstep(0.105, 0.0, length(p - vec2(sin(-0.75), -cos(-0.75)) * bordo * vec2(1.0, 1.0))), 2.0);
		float disco = smoothstep(bordo + 0.004, bordo - 0.004, r);
		c = (mix(colore, colore_b, exp(-fuori * 9.0)) * floor(chioma * 9.0 + 0.5) / 9.0 * 1.15 + colore_b * filo * 1.5 + vec3(1.0, 0.95, 0.85) * perla * 2.2) * forza * (0.92 + 0.08 * sin(t * 0.7));
		al = disco * 0.985;
		c *= 1.0 - disco * 0.9;
	}
	float via = smoothstep(1.0, 0.70, r) * mix(1.0, smoothstep(0.95, 0.35, UV.y), buco) * com;
	ALBEDO = c * via;
	ALPHA = al * via;
}

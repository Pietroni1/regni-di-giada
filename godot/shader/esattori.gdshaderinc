// I tre Esattori (script/esattori.gd): quello che hanno in comune i loro materiali. Compaiono e svaniscono dal basso in alto, mangiati da un orlo che arde; i segni di pennello
// (inventati: nessuna scrittura vera) stanno sulle tavolette, sui rotoli, sulla campana e nell'aria.
#include "res://shader/comune.gdshaderinc"

uniform float comparsa = 1.0;                                    // 0 = non c'è, 1 = tutto intero
uniform float piede = 0.0;                                       // l'altezza del suolo, nel mondo
uniform float alta = 20.0;                                       // quanto è alta la figura
uniform vec3 brucia : source_color = vec3(1.0, 0.45, 0.15);      // l'orlo mentre compare

// Lo stile antico (note/stile-antico.md), anche su di loro: il disegno sta fermo su quadretti di `quadro` metri, i colori si fermano su pochi toni, la luce va a gradini e il lucido è dipinto.
uniform float quadro = 0.10;
uniform float toni = 13.0;
vec3 a_quadri(vec3 p) { return quadro > 0.0 ? (floor(p / quadro) + 0.5) * quadro : p; }
vec2 a_quadri_uv(vec2 p, vec2 passo) { return quadro > 0.0 ? (floor(p / passo) + 0.5) * passo : p; }
float a_scatti(float v, float n) { return floor(v * n + 0.5) / n; }
vec3 pochi_toni(vec3 c, vec3 p) {
	float l = sqrt(max(dot(max(c, vec3(0.0)), vec3(0.30, 0.59, 0.11)), 1e-5)), g = h31(floor(p / max(quadro, 0.01))) - 0.5, q = floor(l * toni + g * 0.28 + 0.5) / toni;
	return c * clamp(q * q / (l * l), 0.0, 1.7);
}
// Il metallo dipinto: una macchia di luce a tre gradini, che segue lo sguardo.
float lustro(vec3 n, vec3 v) { return a_scatti(pow(clamp(dot(n, normalize(v + vec3(-0.35, 0.55, 0.0))), 0.0, 1.0), 7.0), 3.0); }

// Sotto zero: qui non è ancora comparso. Appena sopra, l'orlo che arde.
float apparso(vec3 m) {
	if (comparsa >= 0.999) return 1.0;
	m = a_quadri(m);
	return comparsa * 1.42 - clamp((m.y - piede) / alta, 0.0, 1.0) - fbm3(m * 0.55) * 0.32 - rum3(m * 2.7) * 0.07;
}
vec3 orlo_acceso(float q) { return brucia * (smoothstep(0.075, 0.0, q) * 7.0 + smoothstep(0.20, 0.0, q) * 0.7); }

// Un segno di pennello in un quadrato (0…1). Tratti curvi, grossi dove il pennello si posa e sottili dove si alza, più una voluta: sembra una scrittura, non è nessuna. Rende la distanza.
float tratto(vec2 g, vec2 a, vec2 m, vec2 b, float r0, float r1) {
	vec2 u = m - a, v = b - m;
	float s = clamp(dot(g - a, u) / dot(u, u), 0.0, 1.0), t = clamp(dot(g - m, v) / dot(v, v), 0.0, 1.0), rm = mix(r0, r1, 0.45);
	return min(length(g - a - u * s) - mix(r0, rm, s), length(g - m - v * t) - mix(rm, r1, t));
}
// Un tratto d'arco: centro, raggio, da che angolo, quanto gira.
float arco(vec2 g, vec2 c, float r, float da, float gira, float r0, float r1) {
	vec2 q = g - c;
	float a = mod(atan(q.x, q.y) - da, 6.2831853), t = a / gira;
	if (a > gira) t = (a - gira) < (6.2831853 - a) ? 1.0 : 0.0;
	float f = da + t * gira;
	return length(q - r * vec2(sin(f), cos(f))) - mix(r0, r1, t);
}
float segno(vec2 g, float quale) {
	vec4 a = vec4(h21(vec2(quale, 1.0)), h21(vec2(quale, 2.3)), h21(vec2(quale, 3.7)), h21(vec2(quale, 5.1))), b = vec4(h21(vec2(quale, 7.9)), h21(vec2(quale, 11.3)), h21(vec2(quale, 13.1)), h21(vec2(quale, 17.7)));
	if (b.w > 0.5) g.x = 1.0 - g.x;
	if (a.w > 0.6) g = g.yx;
	float d = arco(g, vec2(0.46 + 0.10 * a.x, 0.42), 0.27 + 0.05 * a.y, 6.2831853 * a.z, 2.2 + 2.0 * b.x, 0.058, 0.012);                                      // la voluta grande
	d = min(d, tratto(g, vec2(0.10, 0.70 + 0.12 * b.y), vec2(0.46, 0.80 + 0.10 * a.x), vec2(0.90, 0.62 + 0.10 * b.z), 0.050, 0.016));                          // la base, a barca
	if (b.x > 0.30) d = min(d, arco(g, vec2(0.60 - 0.2 * b.y, 0.36 + 0.14 * a.y), 0.10, 6.2831853 * b.z, 4.2, 0.030, 0.018));                                    // l'occhiello
	if (b.y > 0.45) d = min(d, tratto(g, vec2(0.80, 0.14), vec2(0.70, 0.40), vec2(0.86, 0.54), 0.044, 0.010));
	if (a.y > 0.55) d = min(d, length(g - vec2(0.20 + 0.10 * a.z, 0.22)) - 0.050);
	return min(d, length(g - vec2(0.86, 0.86 - 0.05 * a.x)) - 0.040 * step(0.4, b.z));
}

// Il vuoto: una notte che sta dentro le cose, e non si muove con loro (guarda solo da che parte si guarda).
vec3 vuoto(vec3 dir, float t) {
	float n = fbm3(dir * 3.2 + vec3(0.0, t * 0.010, 3.0)), m = fbm3(dir * 7.0 - vec3(t * 0.014, 0.0, 1.0));
	vec3 c = mix(vec3(0.004, 0.003, 0.005), vec3(0.060, 0.012, 0.010), smoothstep(0.35, 0.75, n)) + vec3(0.20, 0.070, 0.018) * pow(smoothstep(0.45, 0.85, n * 0.6 + m * 0.5), 2.0);
	for (int k = 0; k < 2; k++) {
		vec3 q = dir * (k == 0 ? 46.0 : 95.0), i = floor(q);
		vec3 o = vec3(h31(i), h31(i + 5.0), h31(i + 9.0)) * 0.7 + 0.15;
		float s = h31(i + 21.0);
		c += vec3(0.85, 0.90, 1.0) * step(0.86, s) * smoothstep(k == 0 ? 0.11 : 0.15, 0.0, length(fract(q) - o)) * (0.6 + 0.4 * sin(t * 1.9 + s * 90.0)) * (k == 0 ? 2.2 : 0.9);
	}
	return c;
}

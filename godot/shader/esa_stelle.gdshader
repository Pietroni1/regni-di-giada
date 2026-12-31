shader_type spatial;
// L'ultima immagine del «No» (finale.gd): il contratto è bruciato, l'inchiostro si schiarisce e sotto c'è il cielo. Si apre da chi ha risposto verso fuori (`raggio`).
// Stelle a quadretti, una via lattea, la luna pulita che si specchia.
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never;
#include "res://shader/esattori.gdshaderinc"
uniform float raggio = 0.0;
uniform vec2 centro = vec2(0.0);
uniform vec4 luna = vec4(0.0, 40.0, 11.0, 1.0);                  // dove si specchia (x, z nel foglio), quanto è larga, quanto si vede
varying vec3 mondo;
varying vec2 qui;

// il rumore a tre dimensioni, letto su un piano
float fbm2(vec2 p) { return fbm3(vec3(p, 0.37)); }

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	qui = VERTEX.xz;
}

float stella(vec2 p, float lato, float quante, vec2 mis, out float caso) {
	vec2 c = floor(p / lato), f = fract(p / lato);
	caso = h21(c + 7.3);
	vec2 dove = vec2(0.2) + 0.6 * vec2(h21(c + 1.7), h21(c + 3.9));
	return step(1.0 - quante, h21(c)) * step(max(abs(f.x - dove.x), abs(f.y - dove.y)) * lato, 0.5 * mix(mis.x, mis.y, caso));
}

void fragment() {
	vec2 q = floor(qui / 0.055) * 0.055;
	float n = fbm2(q * 0.35), d = length(q - centro) + (n - 0.5) * 7.0 - raggio;
	if (d > 0.0) discard;
	float via = fbm2(q * 0.055 + vec2(3.0, 9.0) + 0.02 * TIME), banda = exp(-pow((q.x * 0.55 - q.y * 0.42 + 9.0 * (via - 0.5)) / 13.0, 2.0));
	vec3 c = mix(vec3(0.0012, 0.0016, 0.0050), vec3(0.0085, 0.0095, 0.0260), banda * (0.35 + 0.9 * via));
	c += vec3(0.030, 0.020, 0.042) * banda * smoothstep(0.50, 0.80, fbm2(q * 0.16 + 21.0));
	float a, b, e;
	float s1 = stella(q, 0.88, 0.34 + 0.36 * banda, vec2(0.05, 0.12), a), s2 = stella(q + 5.0, 2.42, 0.36, vec2(0.11, 0.22), b), s3 = stella(q + 11.0, 7.7, 0.30, vec2(0.30, 0.46), e);
	c += vec3(0.55, 0.58, 0.70) * s1 * (0.35 + 0.65 * a) * (0.7 + 0.3 * sin(TIME * (1.0 + 3.0 * a) + a * 60.0));
	c += mix(vec3(0.80, 0.86, 1.0), vec3(1.0, 0.80, 0.55), step(0.6, b)) * s2 * (0.75 + 0.25 * sin(TIME * 2.1 + b * 50.0));
	c += vec3(1.0, 0.95, 0.85) * s3;
	// la luna riflessa, spezzata dalle increspature
	vec2 l = q - luna.xy;
	l.x += 0.7 * sin(l.y * 1.9 + TIME * 0.9) * smoothstep(0.0, 10.0, abs(l.y));
	float lr = length(l) / luna.z;
	c += vec3(0.80, 0.78, 0.70) * step(lr, 1.0) * (0.55 + 0.35 * fbm2(q * 0.30 + 4.0)) * luna.w * step(0.24, h21(vec2(floor(q.y / 0.33), 2.0)) + 0.5 * (1.0 - lr));
	c += vec3(0.20, 0.19, 0.17) * smoothstep(2.4, 1.0, lr) * step(1.0, lr) * 0.35 * luna.w;
	ALBEDO = c;
	ALPHA = smoothstep(0.0, -2.5, d) >= h21(floor(FRAGCOORD.xy)) ? 1.0 : 0.0;
}

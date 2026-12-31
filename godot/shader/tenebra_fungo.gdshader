shader_type spatial;
// Funghi luminosi, cuscini fioriti ed edera (MultiMesh): COLOR.rgb = colore, COLOR.a = quanto fa luce (1 fungo acceso, 0 solo fiori). UV.y = altezza nella
// forma. I funghi hanno puntini tondi sul cappello, i cuscini fiorellini a cinque petali sopra le foglie scure.
#include "res://shader/comune.gdshaderinc"
global uniform float notte;                // di giorno la luce propria quasi si spegne
varying vec3 pm;
varying vec4 tinta;

void vertex() {
	pm = VERTEX;
	tinta = COLOR;
}

// Un fiore per casella: x = petali, y = cuore, z = numero a caso del fiore. (`celle` misura la distanza dal bordo della casella: qui disegnava una rete.)
vec3 fiorellini(vec2 p, float petali) {
	vec2 i = floor(p), f = fract(p);
	vec3 r = vec3(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = g + vec2(h21(i + g), h21(i + g + 17.0)) * 0.7 + 0.15 - f;
		float l = length(o), a = atan(o.y, o.x) + h21(i + g + 5.0) * 6.28;
		float orlo = mix(0.30, 0.24 + 0.20 * abs(cos(a * 2.5)), petali);
		float d = smoothstep(orlo, orlo - 0.10, l);
		if (d > r.x) r = vec3(d, smoothstep(0.14, 0.08, l) * petali, h21(i + g + 3.0));
	}
	return r;
}

void fragment() {
	float fungo = step(0.95, tinta.a);
	vec3 q = fiorellini(pm.xz * mix(5.5, 9.0, fungo) + pm.y * 3.0, 1.0 - fungo);
	float su = smoothstep(0.0, 0.5, UV.y);
	vec3 foglie = mix(vec3(0.025, 0.060, 0.030), vec3(0.075, 0.150, 0.060), rum(pm.xz * 19.0 + pm.y * 13.0));
	vec3 fiore = mix(tinta.rgb * (0.72 + 0.40 * q.z), vec3(1.0, 0.86, 0.42), q.y);
	vec3 base = mix(foglie, fiore, mix(q.x, 0.35 + 0.65 * q.x, fungo));
	ALBEDO = base;
	ROUGHNESS = 0.8;
	EMISSION = fiore * (tinta.a * (0.5 + 1.6 * q.x) * (0.6 + 0.4 * su) + (1.0 - tinta.a) * q.x * 0.35) * (0.85 + 0.15 * sin(TIME * 1.2 + pm.x * 3.0)) * mix(0.1, 1.0, notte);
}

shader_type spatial;
// Funghi, cuscini fioriti ed edera (MultiMesh): COLOR.rgb = colore, COLOR.a = che cosa è (da 0,95 in su fungo: 0,96 il gambo, 0,975 le lamelle di sotto, 1 il cappello e 0,992 il suo orlo; 0 solo fiori).
// I funghi hanno il cappello bruno con qualche puntino, e di notte si accendono i puntini e il sotto, che traspare appena dall'orlo; i cuscini fiorellini a cinque petali sopra le foglie scure.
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
	if (tinta.a > 0.95) {
		float cappello = step(0.988, tinta.a), sotto = step(0.968, tinta.a) * (1.0 - cappello);
		float m = rum(pm.xz * 17.0 + pm.y * 11.0), g = rum(pm.xz * 41.0 - pm.y * 23.0);
		float punti = step(0.84, h21(floor(pm.xz * 19.0 + 3.7))) * cappello, orlo = clamp((1.0 - tinta.a) / 0.00784, 0.0, 1.0) * cappello;
		vec3 bruno = mix(vec3(0.085, 0.030, 0.018), vec3(0.235, 0.100, 0.048), m) * (1.0 - 0.45 * orlo);
		vec3 osso = mix(vec3(0.115, 0.082, 0.050), vec3(0.230, 0.180, 0.115), m * 0.6 + g * 0.4);
		ALBEDO = mix(mix(osso, bruno, cappello), osso * mix(vec3(1.0), tinta.rgb, 0.65) * mix(1.0, 0.45 + 0.35 * step(0.5, fract(g * 6.0)), sotto), max(punti, sotto));          // le lamelle, a righe: unite erano dischi di cartone
		ROUGHNESS = 0.8;
		EMISSION = tinta.rgb * (punti * 0.10 * (1.0 - orlo) + orlo * orlo * 0.055 + sotto * 0.15 + (1.0 - cappello) * (1.0 - sotto) * 0.015) * (0.82 + 0.18 * sin(TIME * 1.2 + pm.x * 3.0)) * mix(0.06, 1.0, notte);
	} else {
		vec3 q = fiorellini(pm.xz * 5.5 + pm.y * 3.0, 1.0);
		vec3 foglie = mix(vec3(0.025, 0.060, 0.030), vec3(0.075, 0.150, 0.060), rum(pm.xz * 19.0 + pm.y * 13.0));
		vec3 fiore = mix(tinta.rgb * (0.72 + 0.40 * q.z), vec3(1.0, 0.86, 0.42), q.y);
		ALBEDO = mix(foglie, fiore, q.x);
		ROUGHNESS = 0.8;
		EMISSION = fiore * (1.0 - tinta.a) * q.x * 0.35 * (0.85 + 0.15 * sin(TIME * 1.2 + pm.x * 3.0)) * mix(0.1, 1.0, notte);
	}
}

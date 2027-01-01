shader_type spatial;
// Ninfee e fiori di loto nello stile antico (lago.gd): prende il posto di loto.gdshader (Antico.RIFATTI). Petali d'osso con le vene, sporchi di sangue vecchio verso la punta e secchi sull'orlo; foglie d'oliva,
// coi raggi, le macchie brune e i buchi degli insetti. Di notte il cuore del fiore tiene un filo di brace, non una lampada rosa.
// UV: petalo (da un orlo all'altro 0-1, dal cuore alla punta 0-1) · cuore (2, …) · foglia (-1, dal centro all'orlo). Il colore sta nei vertici.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/pelli_antiche.gdshaderinc"
uniform float luce_notte = 0.55;
global uniform float notte;
global uniform float bagnato;

varying vec3 tinta;
varying vec3 pm;
varying flat float seme;

void vertex() {
	tinta = COLOR.rgb;
	pm = VERTEX;
	seme = a_caso(floor(MODEL_MATRIX[3].xz * 4.0));
}

float macchie(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(a_caso(i), a_caso(i + vec2(1.0, 0.0)), f.x), mix(a_caso(i + vec2(0.0, 1.0)), a_caso(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec3 c;
	float brace = 0.0;
	if (UV.x < -0.5) {
		// la foglia: 42 centimetri di raggio, a quadretti di uno e mezzo
		vec2 q = (floor(pm.xz * 64.0) + 0.5) / 64.0;
		float r = length(q) / 0.42, giro = atan(q.x, q.y), raggi = abs(fract(giro / TAU * 11.0 + 0.5) - 0.5) / 11.0 * TAU * length(q);          // quanto si è lontani dal raggio più vicino, in metri
		float ch = macchie(q * 9.0 + seme * 37.0), fine = macchie(q * 30.0 + seme * 11.0);
		if (ch + 0.30 * fine + 0.35 * r > 1.16 && r > 0.30) discard;
		float vena = step(raggi, 0.0078) * step(0.14, r) * step(0.30, fine), secco = smoothstep(0.66, 1.02, r + 0.55 * (ch - 0.5) + 0.20 * (fine - 0.5));
		vec3 verde = antica(tinta * 0.9, 0.30), bruno = vec3(0.052, 0.032, 0.014);
		c = rampa(mix(verde, bruno, 0.85 * secco), clamp(0.33 + 0.24 * (fine - 0.5) + 0.26 * (ch - 0.5) + 0.10 * vena, 0.05, 0.9));
	} else if (UV.x > 1.5) {
		float fine = a_caso(floor(pm.xz * 90.0) + seme);
		c = rampa(vec3(0.110, 0.064, 0.018), 0.22 + 0.42 * fine);
		brace = 0.5 + 0.5 * fine;
	} else {
		float su = (floor(UV.y * 14.0) + 0.5) / 14.0, lato = (floor(UV.x * 9.0) + 0.5) / 9.0, petalo = floor(atan(pm.x, pm.z) * 3.0) + floor(length(pm.xz) * 3.0) * 7.0;
		float suo = a_caso(vec2(petalo, seme)), fila = a_caso(vec2(floor(UV.x * 9.0), petalo)), orlo = smoothstep(0.30, 0.48, abs(lato - 0.5));
		vec3 osso = antica(vec3(0.52, 0.43, 0.30), 0.3), sangue = antica(vec3(0.30, 0.055, 0.045), 0.0) * 0.80;
		float arriva = smoothstep(0.30, 0.86, su + 0.34 * (fila - 0.5) + 0.20 * (suo - 0.5)), secco = smoothstep(0.80, 1.0, su + 0.20 * (fila - 0.5) + 0.12 * orlo) * (0.35 + 0.65 * suo);
		c = mix(mix(osso, sangue, arriva), vec3(0.046, 0.026, 0.013), secco);
		c = rampa(c, clamp(0.16 + 0.42 * smoothstep(0.0, 0.45, su) + 0.16 * (fila - 0.5) - 0.13 * orlo - 0.10 * step(abs(lato - 0.5), 0.06) * (1.0 - su), 0.04, 0.9));
		brace = smoothstep(0.28, 0.0, su) * 0.5;
	}
	ALBEDO = c * (1.0 - 0.15 * bagnato);
	EMISSION = vec3(0.30, 0.095, 0.018) * brace * notte * luce_notte;
	ROUGHNESS = 1.0;
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), UV.x < -0.5 ? 0.7 : 0.2));
}

void light() {
	float a = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, max(a, -a * 0.55) * 0.90 + 0.06, ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

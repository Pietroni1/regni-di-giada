shader_type spatial;
// Gigli ragno e fiori dei prati nello stile antico: prende il posto di fiore_notte.gdshader (Antico.RIFATTI). Petali color sangue rappreso o d'osso, scuri in gola e appassiti in punta; gambi d'oliva. Non fanno luce:
// di notte ne resta un filo in cima agli stami, brace.
// UV.x = che cosa è (0 stelo e foglie, 0.5 stami, 1 petalo), UV.y = quanto si è verso la punta.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/pelli_antiche.gdshaderinc"
global uniform float notte;
global uniform float bagnato;

varying vec3 tinta;
varying flat float seme;

void vertex() {
	tinta = COLOR.rgb;
	vec3 dove = MODEL_MATRIX[3].xyz;
	seme = a_caso(floor(dove.xz * 16.0));
	float su = max(VERTEX.y, 0.0);
	float vento = sin(TIME * 1.5 + dove.x * 0.7 + dove.z * 0.5) * 0.10 + sin(TIME * 3.7 + VERTEX.x * 5.0 + dove.z) * 0.025;
	VERTEX.x += vento * su;
	VERTEX.z += vento * su * 0.6;
}

void fragment() {
	float petalo = step(0.75, UV.x), stame = step(0.25, UV.x) * (1.0 - petalo), su = (floor(UV.y * 9.0) + 0.5) / 9.0;
	vec3 c = rampa(mix(vec3(0.0135, 0.0160, 0.0060), vec3(0.0340, 0.0325, 0.0125), su), 0.28 + 0.22 * seme);
	if (petalo > 0.5) {
		vec3 t = antica(tinta, 0.45) * 0.62;
		c = mix(rampa(t, mix(0.16, 0.50, smoothstep(0.0, 0.60, su))), vec3(0.046, 0.026, 0.013), smoothstep(0.62, 1.0, su) * (0.25 + 0.65 * seme));
	} else if (stame > 0.5) c = mix(vec3(0.060, 0.030, 0.014), vec3(0.130, 0.085, 0.030), step(0.85, UV.y));
	ALBEDO = c * (1.0 - 0.2 * bagnato);
	EMISSION = vec3(0.34, 0.105, 0.018) * stame * step(0.85, UV.y) * notte * (0.45 + 0.35 * sin(TIME * 1.1 + seme * 20.0));
	ROUGHNESS = 1.0;
}

void light() {
	float a = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, max(a, -a * 0.60) * 0.85 + 0.10, ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

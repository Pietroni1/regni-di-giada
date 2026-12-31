shader_type spatial;
// Il faro dell'Approdo: due lame di luce opposte che di notte girano piano attorno alla perla in cima alla pagoda, un giro in mezzo minuto. Ogni lama è una striscia che si volta da sé verso chi
// guarda; quando gli passa addosso la striscia si vede di punta e sparisce, e al suo posto si allarga l'alone della perla. Nei punti: x = metri lungo la lama (il segno dice quale delle due),
// y = di traverso (-1…1); oltre i mille metri è l'alone (x - 2000 e y, da -1 a 1).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled;
#include "res://shader/comune.gdshaderinc"

uniform vec3 tinta : source_color = vec3(0.560, 1.000, 0.900);
uniform float passo = 0.21;              // radianti al secondo
uniform float lunga = 46.0;              // metri
uniform float forza = 0.20;
global uniform float notte;

varying float lungo;
varying float traverso;
varying float di_lato;                   // quanto la lama si vede di fianco (0 = ci punta addosso)
varying float alone;

void vertex() {
	vec3 occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float an = TIME * passo;
	vec3 d = normalize(vec3(cos(an), -0.030, sin(an)));
	traverso = VERTEX.y;
	if (VERTEX.x > 1000.0) {
		vec3 z = normalize(occhio), x = normalize(cross(vec3(0.0, 1.0, 0.0), z)), y = cross(z, x);
		float guarda = max(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(occhio.x, 0.0, occhio.z))), dot(normalize(vec3(-d.x, 0.0, -d.z)), normalize(vec3(occhio.x, 0.0, occhio.z))));
		alone = 0.30 + 0.90 * pow(max(guarda, 0.0), 26.0); lungo = VERTEX.x - 2000.0; di_lato = 1.0;
		VERTEX = (x * lungo + y * VERTEX.y) * (2.6 + 1.6 * alone) + z * 1.0;
	} else {
		if (VERTEX.x < 0.0) { d.xz = -d.xz; }
		alone = 0.0; lungo = abs(VERTEX.x) / lunga;
		vec3 p = d * abs(VERTEX.x), c = cross(d, normalize(occhio - p)); di_lato = length(c);
		VERTEX = p + c / max(di_lato, 0.001) * VERTEX.y * mix(0.70, 5.2, lungo);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float n_ = smoothstep(0.30, 0.80, notte);
	if (n_ < 0.01) { discard; }
	float f;
	if (alone > 0.0) {
		float r = length(vec2(lungo, traverso));
		f = pow(max(0.0, 1.0 - r), 2.6) * alone * 0.75;
	} else {
		// dentro la lama passa la nebbia, a banchi
		float bordo = 1.0 - traverso * traverso, nebbia = 0.55 + 0.75 * fbm(vec2(lungo * 7.0 - TIME * 0.05, traverso * 1.1 + TIME * 0.03 + 4.0));
		f = bordo * bordo * pow(1.0 - lungo, 1.35) * smoothstep(0.012, 0.045, lungo) * nebbia * smoothstep(0.05, 0.42, di_lato) * forza;
	}
	ALBEDO = tinta * f * n_;
	ALPHA = 1.0;
}

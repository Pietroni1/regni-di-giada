shader_type spatial;
// Le tre pagode dei regni, lontane sul lago. COLOR dice la parte: r tetti, g finestre, b finiture e lanterne sotto le
// gronde. `acceso` (0-1) è quanto è scelta: le finestre si accendono e la luce sale sotto i tetti.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shader/soglia_comune.gdshaderinc"

uniform vec3 corpo : source_color = vec3(0.45, 0.12, 0.09);
uniform vec3 tetto : source_color = vec3(0.20, 0.06, 0.05);
uniform vec3 luce : source_color = vec3(1.0, 0.45, 0.25);
uniform float acceso = 0.0;
uniform float smorza = 0.0;             // un altro regno è scelto: questa si spegne quasi
uniform vec3 origine = vec3(3000.0, 0.0, 0.0);
varying vec3 pw;
varying vec3 nw;

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nw = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? nw : -nw);
	vec3 v = CAMERA_POSITION_WORLD - origine - pw;
	float dist = length(v);
	v /= dist;
	vec3 c = mix(corpo, tetto, COLOR.r) * 1.5;
	c = mix(c, vec3(0.75, 0.52, 0.22), COLOR.b * 0.8);
	vec3 calda = mix(vec3(1.0, 0.58, 0.24), luce, 0.35 + 0.25 * acceso);
	float vita = 0.92 + 0.08 * sin(TIME * 2.3 + pw.y * 3.0 + pw.x);
	float quanto = mix(0.62, 1.90, acceso) * (1.0 - 0.62 * smorza) * vita;
	vec3 e = calda * COLOR.g * quanto;
	// la luce delle finestre lava le pareti e il sotto delle gronde
	e += calda * (1.0 - COLOR.g) * (1.0 - COLOR.r) * max(-n.y * 0.9 + 0.35, 0.0) * quanto * 0.16;
	e += luce * COLOR.b * acceso * 0.55;
	vec3 col = da_lontano(c, n, v, pw, dist);
	// la luce buca la foschia più della pietra
	ALBEDO = col + e * exp(-dist * 0.0022) * (1.0 - varco_aria);
}

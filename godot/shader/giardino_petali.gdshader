shader_type spatial;
// I petali che cadono dai glicini: uno per copia, sempre gli stessi, che ricominciano da capo (sale_giardino.gd, `_petali`). Dati della copia: quattro numeri a caso.
render_mode cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/giardino.gdshaderinc"

uniform float alto = 5.2;             // da dove cadono (metri)
varying flat vec4 q;
varying vec3 mondo;

void vertex() {
	q = INSTANCE_CUSTOM;
	float t = fract(TIME * (0.055 + 0.045 * q.x) + q.y), g = TIME * (1.1 + q.z) + q.w * 30.0, h = g * 0.7 + q.x * 9.0;
	mat3 a = mat3(vec3(cos(g), 0.0, -sin(g)), vec3(0.0, 1.0, 0.0), vec3(sin(g), 0.0, cos(g))), b = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(h), sin(h)), vec3(0.0, -sin(h), cos(h)));
	VERTEX = a * b * VERTEX * (0.8 + 0.7 * q.z) * smoothstep(0.0, 0.06, t) * smoothstep(1.0, 0.96, t);
	NORMAL = a * b * NORMAL;
	VERTEX += vec3(0.75 * sin(TIME * 0.8 + q.w * 40.0) + 0.9 * t, alto * (1.0 - t), 0.75 * cos(TIME * 0.65 + q.z * 40.0));
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 u;
	if (fuori_dal_petalo(UV, u)) discard;
	vec3 c = mix(vec3(0.105, 0.042, 0.072), vec3(0.235, 0.150, 0.120), q.w), n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL), niente, e_lato, e_lungo;
	versi_uv(VERTEX, UV, e_lato, e_lungo);
	n = normalize(n - mat3(INV_VIEW_MATRIX) * (e_lato * u.x * 0.75 + e_lungo * (u.y * 0.55 - 0.10)));
	c = mix(c, vec3(0.260, 0.200, 0.110), 0.6 * smoothstep(0.42, 0.10, length(vec2(u.x * 0.9, u.y + 0.52))));
	ALBEDO = c;
	EMISSION = c * (lumi_sala(mondo - origine, n, n, normalize(CAMERA_POSITION_WORLD - mondo), 1.0, niente) + chiaror_di_fondo(n) * 1.6);
	BACKLIGHT = c;
	ROUGHNESS = 0.7;
}

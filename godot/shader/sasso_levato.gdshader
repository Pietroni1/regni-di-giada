shader_type spatial;
// Le schegge di pietra sollevate attorno a élite e capi (segno_terra.gd). Tutto il movimento è qui: ogni pietra gira attorno alla figura, dondola e rotola su un asse suo.
render_mode shadows_disabled, diffuse_burley, specular_disabled;

#include "res://shader/sasso.gdshaderinc"

uniform vec3 pietra : source_color = vec3(0.40, 0.345, 0.29);
instance uniform vec4 colore : source_color = vec4(1.0, 0.75, 0.3, 1.0);
instance uniform vec3 stato = vec3(0.0, 1.0, 1.0);          // tempo delle pietre, quanto sono alte, quanta luce hanno sotto

global uniform float notte;

varying vec3 v_q;            // dove sta il punto, in metri, a pietra ferma: il disegno rotola con lei
varying vec3 v_su;           // da che parte guarda la faccia adesso
varying float v_alta;
varying flat float v_seme;

mat3 gira(vec3 a, float x) {
	float s = sin(x), c = cos(x), o = 1.0 - c;
	return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s),
			vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s),
			vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c));
}

void vertex() {
	float t = stato.x, su = stato.y, s = INSTANCE_CUSTOM.w;
	float giro = INSTANCE_CUSTOM.x * TAU + t * COLOR.b;
	float r = INSTANCE_CUSTOM.z * (1.0 + 0.05 * sin(t * 0.8 + s * 40.0));
	float alto = max(0.0, INSTANCE_CUSTOM.y * su + 0.018 * sin(t * (1.0 + s) + s * 70.0) * min(su, 1.0));
	float misura = COLOR.r;
	vec3 f = vec3(1.08, COLOR.g, 0.62 + 0.46 * fract(s * 13.1));
	v_seme = s;
	mat3 m = gira(normalize(vec3(sin(s * 91.0), 0.35 + cos(s * 57.0) * 0.6, sin(s * 23.0 + 1.0))), s * 30.0 + t * (0.35 + 1.1 * fract(s * 7.3)) * sign(s - 0.5));
	v_q = VERTEX * f * misura * length(MODEL_MATRIX[0].xyz) + s * 17.0;
	v_alta = clamp(alto * 8.0, 0.0, 1.0);
	VERTEX = m * (VERTEX * f) * misura + vec3(cos(giro) * r, alto + misura * 0.35, sin(giro) * r);
	NORMAL = normalize(m * (NORMAL / f));
	v_su = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float crepa, fina;
	ALBEDO = sasso(v_q, v_su, UV, v_seme, pietra, crepa, fina);
	ROUGHNESS = 1.0;
	// la luce viene da sotto: brace nella crepa, e un velo sulle facce che guardano la terra; di giorno quasi niente
	vec3 brace = pow(colore.rgb, vec3(1.7)) * stato.z * v_alta;
	EMISSION = brace * (crepa * smoothstep(0.75, -0.35, v_su.y) * mix(0.9, 1.5, notte) + floor(clamp(-v_su.y - 0.15, 0.0, 1.0) * 3.0 + fina) / 3.0 * mix(0.02, 0.16, notte));
}

shader_type spatial;
// Le schegge di pietra sollevate attorno a élite e capi (segno_terra.gd). Tutto il movimento è qui: ogni pietra gira attorno alla figura, dondola e rotola su un asse suo.
render_mode shadows_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec3 pietra : source_color = vec3(0.33, 0.30, 0.275);
instance uniform vec4 colore : source_color = vec4(1.0, 0.75, 0.3, 1.0);
instance uniform vec3 stato = vec3(0.0, 1.0, 1.0);          // tempo delle pietre, quanto sono alte, quanta luce hanno sotto

global uniform float notte;

varying vec3 v_q;
varying float v_bordo;
varying float v_alta;
varying float v_seme;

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
	v_q = VERTEX * 1.6 + s * 17.0;
	v_bordo = UV.x;
	v_alta = clamp(alto * 8.0, 0.0, 1.0);
	VERTEX = m * (VERTEX * f) * misura + vec3(cos(giro) * r, alto + misura * 0.35, sin(giro) * r);
	NORMAL = normalize(m * (NORMAL / f));
}

void fragment() {
	float g = fbm3(v_q * 1.7), grana = rum3(v_q * 9.0);
	vec3 c = pietra * (0.42 + 0.85 * g) * (0.80 + 0.40 * grana) * (0.70 + 0.65 * fract(v_seme * 31.7));
	c = mix(c, pietra * 2.1, smoothstep(0.35, 1.0, v_bordo + (grana - 0.5) * 0.5) * 0.6);      // dove si è rotta è più chiara
	c *= mix(0.75, 1.0, v_alta);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
	float giu = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float sotto = clamp(0.45 - 0.75 * giu, 0.0, 1.0);
	// una crepa sola per pietra, che si spegne verso l'alto: brace sotto, sasso sopra
	float vena = smoothstep(0.022, 0.0, abs(rum3(v_q * 0.8 + 5.0) - 0.5)) * smoothstep(-0.55, 0.35, -giu + 0.35 * g);
	sotto = floor(sotto * 4.0 + grana) * 0.25;                      // a gradini: sfumata liscia pareva gelatina, e di giorno la luce da sotto non deve vincere sul sole
	EMISSION = colore.rgb * stato.z * v_alta * (sotto * sotto * mix(0.16, 0.80, notte) + vena * mix(1.3, 2.2, notte));
}

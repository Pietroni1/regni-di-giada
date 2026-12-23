shader_type spatial;
// La fiamma dei bracieri: un quadro rivolto alla visuale (gira solo attorno alla verticale) con le lingue disegnate dal
// rumore che sale. Il corpo resta arancio e solo il cuore è chiaro: così non diventa una macchia bianca.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shader/soglia_comune.gdshaderinc"
uniform float fase = 0.0;
uniform float forza = 1.0;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 z = CAMERA_POSITION_WORLD - c;
	z.y = 0.0;
	z = normalize(z);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * length(MODEL_MATRIX[0].xyz), 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(z, 0.0), vec4(c, 1.0));
}

void fragment() {
	float t = TIME + fase * 13.0;
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float n1 = nb(vec2(q.x * 0.10 + fase, q.y * 0.11 - t * 0.150)) - 0.5;
	float n2 = nb(vec2(q.x * 0.26 - fase, q.y * 0.21 - t * 0.310)) - 0.5;
	float n3 = nb(vec2(q.x * 0.62 + 0.3, q.y * 0.40 - t * 0.520)) - 0.5;
	float x = q.x + (n1 * 1.25 + n2 * 0.55) * smoothstep(0.05, 0.9, q.y);
	float largo = 0.50 * pow(max(1.0 - q.y, 0.0), 0.62) * smoothstep(-0.10, 0.16, q.y) + 0.02;
	float v = 1.0 - abs(x) / largo + (n2 * 1.6 + n3 * 1.3) * (0.35 + q.y) - q.y * q.y * 0.95;
	float a = smoothstep(0.02, 0.42, v) * smoothstep(0.0, 0.05, q.y) * smoothstep(1.0, 0.86, q.y);
	float cuore = smoothstep(0.42, 1.05, v) * (1.0 - smoothstep(0.10, 0.62, q.y));
	vec3 c = mix(vec3(0.42, 0.045, 0.012), vec3(1.0, 0.270, 0.045), smoothstep(0.10, 0.72, v));
	c = mix(c, vec3(1.25, 0.62, 0.17), smoothstep(0.55, 1.10, v) * (1.0 - 0.55 * q.y));
	c += vec3(0.75, 0.62, 0.30) * cuore * 0.75;
	// alla base, il blu del fuoco che prende
	c += vec3(0.05, 0.10, 0.36) * smoothstep(0.10, 0.0, q.y) * a;
	ALBEDO = c * a * forza;
}

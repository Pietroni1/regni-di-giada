shader_type spatial;
// Luce che si vede nell'aria: aloni tondi, fasci che salgono, raggi della luna attraverso l'anello. Quadrati additivi.
// COLOR = colore e forza (a), INSTANCE_CUSTOM.x = forma (0 alone, 1 fascio verticale, 2 raggio), .y = fase.
// Gli aloni guardano la visuale; i fasci girano solo attorno alla verticale; i raggi stanno come sono messi.
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shader/soglia_comune.gdshaderinc"
uniform float forza = 1.0;
varying flat vec2 forma;

void vertex() {
	forma = INSTANCE_CUSTOM.xy;
	vec3 c = MODEL_MATRIX[3].xyz;
	vec2 dim = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	if (forma.x < 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * dim.x, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * dim.y, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), vec4(c, 1.0));
	} else if (forma.x < 1.5) {
		vec3 z = CAMERA_POSITION_WORLD - c;
		z.y = 0.0;
		z = normalize(z);
		vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * dim.x, 0.0), vec4(0.0, dim.y, 0.0, 0.0), vec4(z, 0.0), vec4(c, 1.0));
	}
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a;
	if (forma.x < 0.5) {
		float r = length(q);
		a = max(0.0, 1.0 - r);
		a = a * a * (0.55 + 0.45 * a) * (0.94 + 0.06 * sin(TIME * 5.1 + forma.y * 40.0) * sin(TIME * 2.3 + forma.y * 17.0));
	} else if (forma.x < 1.5) {
		float y = 1.0 - UV.y;
		float w = mix(0.16, 0.85, y);
		a = exp(-al2(q.x / w) * 3.5) * pow(1.0 - y, 1.6) * smoothstep(0.0, 0.015, y);
		a += exp(-al2(q.x / (w * 0.22)) * 3.0) * pow(1.0 - y, 2.6) * 0.8;
		a *= 0.80 + 0.40 * nb(vec2(q.x * 0.10, y * 0.35 - TIME * 0.012));
	} else {
		a = exp(-al2(q.x) * 4.0) * smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.35, 1.0, UV.y));
		a *= 0.45 + 1.1 * nb(vec2(q.x * 0.12 + forma.y, UV.y * 0.10 + TIME * 0.006));
	}
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(a * COLOR.a * forza, 0.0, 1.0);
}

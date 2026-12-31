shader_type spatial;
// Lucciole: puntini di luce verde-oro che vagano attorno alla terrazza e sull'acqua, e pulviscolo di luna (freddo, più
// fermo). INSTANCE_CUSTOM: fase, ampiezza del giro (metri), velocità, grandezza (metri). COLOR: colore, a = 1 lampeggia.
// salgono = 1: le faville dei bracieri (custom: fase, metri di salita, salite al secondo, grandezza).
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;

uniform float salgono = 0.0;
varying float viva;

void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float t = TIME * k.z + k.x * 100.0;
	vec3 c = MODEL_MATRIX[3].xyz;
	if (salgono > 0.5) {
		float f = fract(k.x + TIME * k.z);
		c += vec3(sin(f * 7.0 + k.x * 60.0) * 0.30 * f + f * 0.35, f * k.y, cos(f * 6.0 + k.x * 90.0) * 0.25 * f);
		viva = (1.0 - f) * smoothstep(0.0, 0.06, f) * (0.7 + 0.3 * sin(TIME * 23.0 + k.x * 70.0)) * 1.5;
	} else {
	c += vec3(sin(t * 0.61 + k.x * 7.0) + 0.5 * sin(t * 1.37), 0.45 * sin(t * 0.83 + k.x * 19.0) + 0.2 * sin(t * 1.9), cos(t * 0.53 + k.x * 11.0) + 0.5 * sin(t * 1.13)) * k.y;
	viva = mix(0.55 + 0.45 * sin(t * 0.9 + k.x * 50.0), smoothstep(0.15, 0.75, 0.5 + 0.5 * sin(t * 1.25 + k.x * 60.0)), COLOR.a);
	}
	// troppo vicino alla visuale un granello diventerebbe una palla
	float d = distance(c, CAMERA_POSITION_WORLD);
	viva *= smoothstep(1.2, 3.5, d);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * k.w, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * k.w, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), vec4(c, 1.0));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = max(0.0, 1.0 - r);
	ALBEDO = COLOR.rgb * (a * a * 0.55 + smoothstep(0.80, 1.0, a) * 1.6) * viva;
}

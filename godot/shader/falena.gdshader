shader_type spatial;
// Falena attorno a una lanterna: un quadrato rivolto alla visuale con due ali che battono (prima era un quadratino pieno).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 colore : source_color = vec3(1.0, 0.88, 0.62);

varying float aperte;          // quanto sono aperte le ali: 1 distese, quasi 0 chiuse
varying float velo;

void vertex() {
	float fase = float(INSTANCE_ID) * 2.399;
	aperte = 0.22 + 0.78 * abs(sin(TIME * 15.0 + fase));
	float a = fase + sin(TIME * 1.9 + fase) * 0.8;          // vola storta, girandosi piano
	mat2 giro = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = giro * VERTEX.xy;
	float misura = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * misura, INV_VIEW_MATRIX[1] * misura, INV_VIEW_MATRIX[2] * misura, MODEL_MATRIX[3]);
	velo = smoothstep(0.8, 2.5, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);          // non davanti al naso di chi guarda
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	q.x = abs(q.x) / aperte;
	// ala di sopra, ala di sotto, corpo
	float v = 1.0 - smoothstep(0.75, 1.0, length((q - vec2(0.50, -0.24)) / vec2(0.50, 0.40)));
	v = max(v, 0.75 * (1.0 - smoothstep(0.7, 1.0, length((q - vec2(0.34, 0.40)) / vec2(0.34, 0.36)))));
	v = max(v, 1.0 - smoothstep(0.6, 1.0, length(vec2(q.x * aperte, q.y) / vec2(0.10, 0.62))));
	ALBEDO = colore;
	ALPHA = 0.85 * v * velo;
}

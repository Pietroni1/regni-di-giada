shader_type spatial;
// Alone attorno a un'arma accesa: un quadrato steso lungo la lama (asse y del nodo) che gira verso la visuale solo attorno a
// quell'asse. Prima stava sempre in verticale: con la spada inclinata era una fascia di luce in aria accanto alla lama, e in
// sella finiva davanti al petto del cavaliere.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 colore : source_color = vec4(1.0, 1.0, 1.0, 0.3);

varying float di_fianco;          // 1 = la lama si vede tutta, 0 = punta verso chi guarda (il quadrato diventava una riga di traverso)

void vertex() {
	vec3 asse = normalize(MODEL_MATRIX[1].xyz);
	vec3 lato = cross(asse, normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz));
	di_fianco = smoothstep(0.3, 0.85, length(lato));
	lato = dot(lato, lato) > 1e-5 ? normalize(lato) : INV_VIEW_MATRIX[0].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lato, 0.0), MODEL_MATRIX[1], vec4(cross(lato, asse), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	// piena lungo la lama, sfumata di lato e verso i capi
	float v = exp(-q.x * q.x * 5.0) * smoothstep(1.0, 0.6, q.x) * smoothstep(1.0, 0.45, q.y);
	ALBEDO = colore.rgb;
	ALPHA = colore.a * v * di_fianco;
}

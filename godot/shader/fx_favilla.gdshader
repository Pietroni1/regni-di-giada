shader_type spatial;
// Una scintilla che schizza: striscia sottile lungo la sua corsa, testa bianca e coda del suo colore, più corta man mano che rallenta.
// La particella dev'essere allineata alla corsa (particle_flag_align_y).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform float forza = 1.5;
varying float fase;

void vertex() {
	fase = INSTANCE_CUSTOM.y;
	float g = length(MODEL_MATRIX[1].xyz);
	vec3 corsa = g > 0.0001 ? MODEL_MATRIX[1].xyz / g : vec3(0.0, 1.0, 0.0);
	vec3 qui = MODEL_MATRIX[3].xyz;
	vec3 occhio = normalize(INV_VIEW_MATRIX[3].xyz - qui);
	vec3 dest = cross(corsa, occhio);
	float l = length(dest);
	dest = l > 0.02 ? dest / l : INV_VIEW_MATRIX[0].xyz;
	float lunga = mix(1.0, 0.22, smoothstep(0.0, 0.8, fase));
	vec3 posto = qui + (dest * VERTEX.x + corsa * (VERTEX.y - 0.5) * lunga) * g;       // la testa sta nel punto, la coda dietro
	VERTEX = (VIEW_MATRIX * vec4(posto, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = 1.0 - UV.y;                              // 0 in coda, 1 in testa
	float filo = pow(max(1.0 - x, 0.0), 1.6) * smoothstep(0.0, 0.85, y) * (1.0 - smoothstep(0.93, 1.0, y)) * smoothstep(0.7, 2.8, length(VERTEX));          // davanti agli occhi di chi guarda sparisce: sembrava un'asse bianca
	float bianco = filo * smoothstep(0.55, 1.0, y) * (1.0 - fase);
	vec3 c = COLOR.rgb * filo + vec3(1.0) * bianco * 0.8;
	ALBEDO = c * COLOR.a * forza;
	ALPHA = filo * COLOR.a * 0.55;
}

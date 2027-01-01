shader_type spatial;
// Una scintilla che schizza: un truciolo di ferro rovente lungo la sua corsa, la testa che scotta e la coda che si raffredda fino al tizzone. Più corta man mano che rallenta.
// La particella dev'essere allineata alla corsa (particle_flag_align_y).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform float forza = 1.0;
varying float fase;
varying vec3 tinta;

void vertex() {
	fase = INSTANCE_CUSTOM.y;
	tinta = pow(COLOR.rgb, vec3(2.2));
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
	float grossa = mix(0.20, 0.72, smoothstep(0.0, 0.80, y)) * (1.0 - 0.55 * smoothstep(0.86, 1.0, y)) * sqrt(clamp(COLOR.a, 0.0, 1.0));
	float c = smoothstep(grossa, grossa * 0.72, x);
	float t = 0.28 + 0.80 * y * y * (1.0 - 0.75 * fase) * (1.0 - 0.45 * x / max(grossa, 0.05)) - 0.10 * fase;
	ALBEDO = pn_brace(tinta, t) * c * forza;
	ALPHA = c * 0.95;
}

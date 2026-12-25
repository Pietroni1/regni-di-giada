shader_type spatial;
// Il fondo del corpo del drago (vedi fx_spettro_fondo): scrive solo la profondità, un soffio più indietro.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shader/fx_drago.gdshaderinc"
varying float strada;

void vertex() {
	vec3 n = NORMAL;
	float u;
	vec3 v = piega(VERTEX, n, u);
	strada = u;
	VERTEX = (MODELVIEW_MATRIX * vec4(v, 1.0)).xyz * 1.002;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	if (ciclo < 0.5 && strada < 0.006) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}

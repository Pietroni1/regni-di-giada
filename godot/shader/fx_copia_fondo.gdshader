shader_type spatial;
// Il fondo di una copia (fx_copia): non si vede, scrive solo la profondità. Va disegnato prima (render_priority -1), con lo stesso spostamento
// dei vertici, appena più indietro, e dove la copia si è già consumata non c'è più.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_copia.gdshaderinc"

void vertex() {
	pm = VERTEX * length(MODEL_MATRIX[0].xyz);
	VERTEX += strappo(pm) - NORMAL * 0.008;
}

void fragment() {
	if (grana_vita(pm / grossi(-VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1])) < soglia_vita() + 0.03) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}

shader_type spatial;
// Il fondo del miraggio (miraggio_re.gdshader): non si vede, scrive solo la profondità. Si disegna prima (render_priority -1): così delle torri si vede quella davanti e
// basta, non tutte quelle dietro.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/miraggio_re.gdshaderinc"

void vertex() {
	pc = VERTEX;
	VERTEX += trema(pc) - NORMAL * 0.003;
}

void fragment() {
	if (resta(pc) < 0.06) {
		discard;
	}
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}

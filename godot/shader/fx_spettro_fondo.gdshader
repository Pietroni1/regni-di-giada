shader_type spatial;
// Il fondo delle forme scolpite (Tecniche.scolpita): non si vede, scrive solo la profondità, un soffio più indietro della superficie. Così di una
// mano o di una spada di luce si vede la faccia davanti e basta, non tutte quelle dentro. Si disegna prima (render_priority -1), poi `next_pass`.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 1.002;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (COLOR.a < 0.55) {
		discard;                 // dove la forma si perde nel nulla (il polso) non deve coprire quello che sta dietro
	}
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}

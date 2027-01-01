shader_type spatial;
// Quello che sale da terra attorno a qualcuno: pennellate in piedi, una per setola, ognuna alta quanto il suo inchiostro. Le due pareti, davanti e dietro, si coprono.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0);
uniform float fase = 0.0;

void fragment() {
	float su = 1.0 - UV.y;                                   // 0 alla base, 1 in cima
	float dentro = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float sbanda = (pn_r(su * 4.0 - TIME * 1.7) - 0.5) * 2.0;          // dritte e a mezza tinta erano lamine di vetro
	float setola = pn_giro(vec2(UV.x * 30.0 + sbanda, 3.0 + su * 0.7), 30.0) * 0.55 + pn_giro(vec2(UV.x * 76.0 + sbanda * 2.3, 9.0 + su * 2.6 - TIME * 1.3), 76.0) * 0.45;
	float corre = pn_giro(vec2(UV.x * 30.0 + sbanda, su * 4.0 - TIME * 3.4), 30.0);
	float carico = 1.02 - su * 1.25 + (corre - 0.5) * 0.75;
	float segno = smoothstep(-0.05, 0.05, carico - (1.12 - setola)) * smoothstep(0.10, 0.45, dentro) * smoothstep(0.0, 0.05, su - 0.05 * corre);
	float vita = smoothstep(0.0, 0.12, fase) * (1.0 - smoothstep(0.55, 1.0, fase));
	float caldo = clamp(0.20 + (1.0 - su) * 0.42 * (0.4 + setola) + smoothstep(0.70, 0.95, corre) * 0.45, 0.0, 1.0);
	float copre = segno * vita * 0.90 * colore.a;
	ALBEDO = pn_brace(colore.rgb, caldo) * copre;
	ALPHA = copre * mix(0.95, 0.60, smoothstep(0.7, 1.0, caldo));
}

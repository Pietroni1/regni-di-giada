shader_type spatial;
// Scia di uno scatto o di un colpo che attraversa: una pennellata dritta, che in coda si asciuga. UV.x di traverso, UV.y = 0 alla partenza … 1 all'arrivo.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0);
uniform float fase = 0.0;

void fragment() {
	float x = clamp(abs(UV.x - 0.5) * 2.0, 0.0, 1.0), lungo = smoothstep(fase - 0.1, fase + 0.55, UV.y);
	float fitte = max(pn_fitte(16.0, fwidth(UV.x)), 4.0), setola = pn_setole(UV.x * fitte + 3.0), brucia;
	float segno = pn_tratto(setola, pn_rr(vec2(UV.y * 11.0 + setola * 3.0, UV.x * fitte)), lungo * 1.25 - x * x * 0.75 - 0.05, lungo, brucia) * step(0.02, lungo) * (1.0 - smoothstep(0.90, 1.0, x));
	float filo = (1.0 - smoothstep(0.07, 0.17, x)) * smoothstep(0.25, 0.8, lungo) * smoothstep(0.30, 0.46, pn_r(UV.y * 17.0 + 5.0) + UV.y * 0.45);          // a tratti, e rovente solo in testa: tutto bianco era un tubo al neon
	float via = 1.0 - smoothstep(0.55, 1.0, fase);
	float caldo = max(filo * (0.30 + 0.70 * smoothstep(0.62, 0.98, UV.y)), segno * brucia * (1.0 - 0.55 * x));
	float copre = max(segno * 0.90, filo) * via * colore.a;
	ALBEDO = pn_brace(colore.rgb, caldo) * copre;
	ALPHA = copre * mix(0.95, 0.50, smoothstep(0.75, 1.0, caldo));
}

shader_type spatial;
// Scia di uno scatto o di un colpo che attraversa: una pennellata sola, che sbanda un poco, parte sottile e in coda si asciuga. UV.x di traverso, UV.y = 0 alla partenza … 1 all'arrivo.
// (Dritta e larga uguale da capo a fondo, tre insieme dietro all'arciere erano tre aste d'ottone appese per aria.)
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0);
uniform float fase = 0.0;
varying flat float seme;

void vertex() { seme = fract(dot(NODE_POSITION_WORLD, vec3(0.731, 1.913, 0.377))) * 40.0; }

void fragment() {
	float y = UV.y, lungo = smoothstep(fase - 0.1, fase + 0.55, y);
	float mezzo = 0.5 + (0.13 * sin(y * 4.3 + seme) + 0.06 * sin(y * 9.7 + seme * 2.3)) * (1.15 - y);                          // la mano che sbanda: molto in coda, niente in testa
	float largo = 0.33 * smoothstep(-0.10, 0.55, y) * (1.0 - 0.75 * smoothstep(0.90, 1.0, y)) * (0.75 + 0.5 * pn_r(y * 6.0 + seme));
	float di = (UV.x - mezzo) / largo, x = abs(di);
	float fitte = max(pn_fitte(12.0, fwidth(UV.x) / max(largo * 2.0, 0.05)), 3.0), setola = pn_setole((di * 0.5 + 0.5) * fitte + 3.0 + floor(seme)), brucia;
	float segno = pn_tratto(setola, pn_rr(vec2(y * 9.0 + setola * 3.0 + seme, di * fitte * 0.5)), lungo * 1.20 - x * x * 0.70 - 0.10 - 0.35 * smoothstep(0.55, 0.0, y), lungo, brucia) * step(0.02, lungo) * (1.0 - smoothstep(0.90, 1.0, x));
	float filo = (1.0 - smoothstep(0.10, 0.24, abs(di + 0.35))) * smoothstep(0.35, 0.85, lungo) * smoothstep(0.42, 0.56, pn_r(y * 13.0 + seme) + y * 0.35);          // a tratti, da un lato, e rovente solo in testa: tutto bianco era un tubo al neon
	float via = 1.0 - smoothstep(0.55, 1.0, fase);
	float caldo = max(filo * (0.25 + 0.65 * smoothstep(0.70, 0.98, y)), segno * brucia * (1.0 - 0.55 * x));
	float copre = max(segno * 0.90, filo * step(0.02, segno)) * via * colore.a;
	ALBEDO = pn_brace(colore.rgb, caldo) * copre;
	ALPHA = copre * mix(0.95, 0.50, smoothstep(0.75, 1.0, caldo));
}

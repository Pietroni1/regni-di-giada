shader_type spatial;
// Scia dei colpi d'arma (Equip.Scia): una pennellata, col filo della punta rovente e le setole che si asciugano verso l'impugnatura e con l'età.
// UV.x = 0 dentro, 1 punta; UV.y = età (0 adesso, 1 svanita); COLOR.a = forza del colpo. Copre: si legge sul cielo chiaro come nel buio.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.75, 0.88, 1.0);

void fragment() {
	float x = UV.x, viva = 1.0 - clamp(UV.y, 0.0, 1.0);
	float orlo = 1.0 - smoothstep(0.965, 0.995, x);
	float fitte = max(pn_fitte(17.0, fwidth(x)), 4.0), setola = pn_setole(x * fitte + pn_r(UV.y * 4.0) * 0.9), brucia;
	float segno = pn_tratto(setola, pn_rr(vec2(UV.y * 9.0 + setola * 3.0, x * fitte)), viva * 0.95 + x * 0.72 - 0.62, viva, brucia) * smoothstep(0.06, 0.22, x) * orlo;
	float acceso = smoothstep(0.86, 0.93, x + 0.05 * (setola - 0.5)) * orlo * smoothstep(0.16, 0.34, pn_r(UV.y * 13.0 + 3.0) + 0.55 * viva) * smoothstep(0.0, 0.35, viva);          // il filo: a tratti, intero era una riga tirata
	float caldo = max(acceso * (0.50 + 0.50 * viva), segno * brucia * (0.30 + 0.70 * x));
	ALBEDO = pn_brace(colore, caldo);
	ALPHA = clamp(max(segno * 0.95 * smoothstep(0.0, 0.25, viva), acceso) * COLOR.a, 0.0, 0.97);
}

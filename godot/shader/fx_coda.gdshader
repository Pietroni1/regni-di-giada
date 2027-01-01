shader_type spatial;
// La coda di ciò che vola: una pennellata lungo Y (uv.y = 0 dalla parte della testa). Ogni setola finisce per conto suo, la coda sbanda all'indietro, e di rovente c'è solo l'attacco.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.8, 0.4);
uniform float forza = 1.0;
uniform float scotta = 1.0;          // quanto è calda la testa: le comete 1, l'aria dietro a una freccia un terzo (rovente, erano tre tubi al neon)

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);          // (vedi fx_scia: mai pow di un numero negativo)
	float x = (UV.x - 0.5) * 2.0 + (pn_r(v * 2.6 - TIME * 4.0) - 0.5) * 1.1 * v * v;
	x /= mix(1.0, 0.34, pow(v, 0.8));
	float lato = abs(x);
	float setola = pn_setole(x * 3.6 + 21.0), corre = pn_rr(vec2(x * 4.0, v * 5.0 - TIME * 11.0));
	float fili = pn_rr(vec2(x * min(9.0, pn_fitte(12.0, fwidth(x))) + 7.0, v * 3.2 - TIME * 8.0)) * 0.6 + pn_rr(vec2(x * min(15.0, pn_fitte(24.0, fwidth(x))) - 3.0, v * 6.5 - TIME * 13.0)) * 0.4;          // i fili dentro alla pennellata: con quattro setole sole, grande, era una foglia di porro
	float finisce = 0.30 + 0.72 * setola - 0.22 * lato;                                   // dove si asciuga questa setola
	float c = smoothstep(0.0, 0.07, finisce - v) * smoothstep(1.0, 0.90, lato + 0.22 * corre) * smoothstep(0.10, 0.20, setola + 0.45 * (1.0 - v) * (1.0 - lato) + 0.25 * (corre - 0.5));
	c *= smoothstep(0.26, 0.34, fili + 0.42 * (1.0 - v) * (1.0 - lato)) * smoothstep(0.0, 0.05, v - 0.13 * fili + 0.03 * (1.0 - lato));          // strappata anche davanti: tagliata dritta era una tenda
	float t = (1.0 - v / max(finisce, 0.05)) * (0.60 + 0.50 * setola) * (1.0 - 0.45 * lato) + 0.24 * (corre - 0.5);
	t *= 0.42 + 1.15 * smoothstep(0.30, 0.68, fili);
	ALBEDO = pn_brace(colore, clamp(t * scotta, 0.06, 1.0)) * c * mix(0.80, 1.10, clamp(forza, 0.0, 1.0)) * mix(0.60, 1.0, scotta);
	ALPHA = c * mix(0.55, 0.94, scotta);
}

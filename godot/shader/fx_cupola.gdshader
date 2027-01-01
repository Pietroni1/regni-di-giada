shader_type spatial;
// Il velo che protegge (Effetti.cupola): una campana di fili di fumo e brace attorno a chi sta dentro. Salgono avvolgendosi, fitti sull'orlo e rari davanti, così dentro si vede. (Larghi un metro, erano lastre di vetro.)
// Era una semisfera di luce con le celle da alveare.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(0.3, 1.0, 0.6, 1.0);
uniform vec4 colore2 : source_color = vec4(1.0, 0.9, 0.4, 1.0);
uniform float fase = 0.0;

void fragment() {
	// Due mazzi di fili veri che s'incrociano, ognuno con la sua larghezza e il suo carico. (A mazzi larghi, tagliati da una soglia, da vicino erano strisce di plastica verde.)
	float su = 1.0 - UV.y, sale = smoothstep(0.0, 0.28, fase) * 1.25, via = smoothstep(0.62, 1.0, fase);       // su: 0 a terra, 1 in cima
	float passo_u = min(fwidth(UV.x), 0.02), c = 0.0, t = 0.0;
	for (int g = 0; g < 2; g++) {
		float k = float(g), quanti = k < 0.5 ? 38.0 : 29.0, passo = min(passo_u * quanti, 0.5);
		float v = UV.x + (pn_giro(vec2(UV.x * 7.0 + k * 3.0, su * 2.2 - TIME * 0.7 + k * 9.0), 7.0) - 0.5) * (k < 0.5 ? 0.13 : 0.10) * sin(su * PI) + su * (k < 0.5 ? 0.17 : -0.23);
		float p = v * quanti, s = pn_h(mod(floor(p), quanti) + k * 50.0), d = abs(fract(p) - 0.5);
		float secca = pn_r(su * (7.0 + 6.0 * s) + s * 31.0 - TIME * (1.1 + s));
		float larga = (0.030 + 0.062 * s * s * s) * (0.35 + 0.9 * secca) - 0.14 * via * (0.4 + secca);
		if (larga < 0.006 || s * 0.6 + 0.7 * secca < 0.42 || su > min(min(sale * (0.5 + 0.8 * s), 0.50 + 0.62 * pn_h(s * 91.0 + k)), 0.965)) continue;
		if (d > clamp(max(larga, passo * 0.5), 0.0, 0.24)) continue;
		c = 1.0;
		t = max(t, (0.12 + 0.50 * s * smoothstep(0.25, 0.75, secca) + (d < max(larga * 0.36, passo * 0.3) ? 0.42 : 0.0) * step(0.62, s) * smoothstep(0.52, 0.80, secca)) * (1.0 - 0.6 * via));
	}
	ALBEDO = pn_brace(mix(colore.rgb, colore2.rgb, 0.25 * su), t) * c * colore.a;
	ALPHA = c * 0.94 * colore.a;
}

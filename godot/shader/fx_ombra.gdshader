shader_type spatial;
// Taglio d'ombra: una pennellata nera (colore2) che si stringe come un artiglio, col filo sottile e acceso (colore). Copre: il nero resta nero anche sopra gli sfondi chiari.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(0.5, 1.0, 0.2, 1.0);
uniform vec4 colore2 : source_color = vec4(0.2, 0.05, 0.3, 1.0);
uniform float fase = 0.0;
uniform float arco = 2.4;
uniform float interno = 0.7;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float ang = atan(p.x, -p.y);
	float testa = -arco * 0.5 + arco * smoothstep(0.0, 0.6, fase);
	float coda = -arco * 0.5 + arco * smoothstep(0.2, 1.0, fase);
	float dentro = step(coda, ang) * step(ang, testa);
	float lungo = clamp((ang - coda) / max(0.001, testa - coda), 0.0, 1.0);
	// verso la punta la lama si stringe sul filo, come un artiglio: finiva tagliata di netto, e a guardarla sembrava un pezzo di carta
	float stretta = smoothstep(0.50, 1.0, lungo), da = mix(interno, 0.965, stretta);
	float passo = fwidth(d), fitte = max(pn_fitte(27.0, passo), 2.5 / max(1.0 - interno, 0.02)), setola = pn_setole(d * fitte + pn_r(ang * 3.0) * 0.9), brucia;
	float fianco = smoothstep(da, da + 0.16 * (1.0 - stretta) + 0.01, d);
	float orlo = 1.0 - smoothstep(0.955, 0.985, d);
	float segno = dentro * step(0.001, fianco) * pn_tratto(setola, pn_rr(vec2(ang * 7.0 + setola * 3.0, d * fitte)), lungo + fianco * 0.55 - 0.48, lungo, brucia) * orlo;
	float sottile = clamp(passo * 2.5, 0.006, 0.040) * (1.0 - 0.5 * stretta);          // sempre pochi centimetri, per quanto sia grande l'arco
	float filo = dentro * smoothstep(0.972 - sottile - passo, 0.972 - sottile, d) * (1.0 - smoothstep(0.972, 0.99, d)) * smoothstep(0.12, 0.5, lungo) * smoothstep(0.16, 0.34, pn_r(ang * 7.0 + 3.0) + 0.60 * lungo);
	float sfumo = 1.0 - smoothstep(0.7, 1.0, fase);
	vec3 buio = colore2.rgb * (0.10 + 0.90 * brucia) + vec3(0.006, 0.004, 0.008);
	ALBEDO = mix(buio, pn_brace(colore.rgb, 0.55 + 0.40 * lungo), filo);
	ALPHA = clamp(max(segno * 0.94, filo), 0.0, 1.0) * sfumo * colore.a;
}

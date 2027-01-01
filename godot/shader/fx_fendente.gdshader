shader_type spatial;
// Scia di un fendente: una pennellata che spazza un arco (fase 0 → 1). Il corpo è inchiostro tirato a setole, che in coda si asciuga e resta a righe; il filo della lama arde.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0);
uniform float fase = 0.0;
uniform float arco = 2.6;       // ampiezza in radianti
uniform float interno = 0.55;   // raggio interno della lama (0..1)
uniform float bianco = 1.0;     // quanto il filo è rovente (1 = come sempre, 0 = resta del colore)
uniform float artiglio = 0.0;   // 1 = verso la punta la lama si stringe fino al filo (i tagli d'ombra); 0 = resta un poco più larga, a setole

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float ang = atan(p.x, -p.y);                         // 0 davanti, cresce in senso orario
	float giro = ang / TAU + 0.5, dentro_ = min(interno, 0.80);          // (mai più sottile di così: a 0,93 un giro intero era un filo di ferro attorno alla figura)
	float d = length(p) + 0.085 * pn_giro(vec2(giro * 5.0, interno * 9.0 + 0.5), 5.0) * (1.0 - 0.6 * artiglio);          // la mano non fa il cerchio perfetto
	float testa = -arco * 0.5 + arco * smoothstep(0.0, 0.7, fase);
	float coda = -arco * 0.5 + arco * smoothstep(0.25, 1.0, fase);
	float lungo = clamp((ang - coda) / max(0.001, testa - coda), 0.0, 1.0);   // 0 in coda, 1 sul filo
	float passo = fwidth(d), fascia = max(1.0 - dentro_, 0.02), fitte = max(pn_fitte(max(21.0, 6.0 / fascia), passo), 2.5 / fascia);          // da sei setole a due e mezza nella striscia, mai una sola: era un nastro di plastica
	float setola = pn_setole(d * fitte + pn_r(ang * 3.0) * 0.9), brucia;
	float stretta = mix(0.88, 1.0, artiglio) * smoothstep(0.50, 1.0, lungo), da = mix(dentro_, 0.95, stretta);
	float dentro = step(coda, ang) * step(ang, testa - setola * 0.16 * (1.0 - artiglio));
	float fianco = smoothstep(da, da + 0.30 * (1.0 - stretta) * min(1.0, fascia / 0.45) + 0.02, d);
	float orlo = 1.0 - smoothstep(0.955, 0.985, d + (pn_r(ang * 9.0) - 0.5) * 0.03);
	float contorno = smoothstep(0.940, 0.952, d) * orlo;          // fuori dal filo, una riga d'inchiostro: il chiaro si legge anche sulla sabbia e sulla neve
	float sottile = clamp(passo * 2.5, 0.006, 0.040) * (0.55 + 0.9 * pn_r(ang * 3.1 + interno * 7.0));          // due quadretti e mezzo, per quanto sia grande l'arco: in proporzione, a cinque metri il filo era un tubo
	float filo = smoothstep(0.940 - sottile - passo, 0.940 - sottile, d) * orlo * (1.0 - contorno);
	// quanto si calca: molto sul filo e vicino alla lama, poco in coda e verso l'interno; e ogni tanto la mano si alza (intero, un giro pieno era un cerchio da botte)
	float calca = lungo * 0.95 + fianco * 0.62 - 0.60 + (pn_r(ang * 2.3 + interno * 40.0) - 0.5) * 0.45 - 0.80 * smoothstep(0.50, 1.0, fase);          // e finendo si asciuga: svanendo tutto insieme era vetro
	float segno = dentro * step(0.001, fianco) * pn_tratto(setola, pn_rr(vec2(ang * 6.0 + setola * 3.0, d * fitte)), calca, lungo, brucia) * orlo;
	float acceso = dentro * filo * smoothstep(0.10, 0.45, lungo) * smoothstep(0.30, 0.44, pn_r(ang * 5.0 + 3.0) + 0.34 * lungo * lungo - 0.95 * smoothstep(0.55, 1.0, fase));
	float via = 1.0 - smoothstep(0.88, 1.0, fase);
	float caldo = (1.0 - contorno) * max(acceso * (0.62 + 0.38 * lungo * bianco), segno * brucia * (0.35 + 0.65 * fianco));
	float copre = clamp(max(max(segno * 0.94, acceso), dentro * contorno * smoothstep(0.10, 0.45, lungo) * smoothstep(0.95, 0.60, fase) * 0.85), 0.0, 1.0) * via * colore.a;
	ALBEDO = pn_brace(colore.rgb, caldo) * copre;
	ALPHA = copre * mix(0.96, 0.55, smoothstep(0.75, 1.0, caldo));
}

shader_type spatial;
// I nastri delle saette (Equip.Saette): una frustata d'inchiostro coi bordi a setole, e dentro un filo rovente che va di qua e di là e ogni tanto si spezza. UV.x = -1…1 di traverso, UV.y = metri di
// strada, UV2.x = quanto è vicina alla punta (1); COLOR = la tinta. (Erano fettucce larghe uguali, celesti col cuore bianco: un adesivo.)
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
varying flat float seme;

void vertex() { seme = COLOR.a * 97.0; }          // in alfa il caso di ogni nastro (Equip.Saette._nastro)

void fragment() {
	vec3 tinta = pow(COLOR.rgb, vec3(2.2));
	float x = UV.x, y = UV.y, punti = 1.0 / max(fwidth(UV.x), 0.0001);          // quanti punti dello schermo è larga mezza fettuccia
	float s = seme + floor(TIME * 15.0) * 3.7;
	// il filo: vaga dentro il nastro, ora grosso ora niente
	float dove_ = (pn_r(y * 7.0 + s) - 0.5) * 0.85 + (pn_r(y * 23.0 + s * 1.7) - 0.5) * 0.45;
	float grosso = (0.07 + 0.17 * pn_r(y * 11.0 + s + 9.0)) * (1.0 - 0.6 * UV2.x);
	float filo = smoothstep(1.0, 0.45, abs(x - dove_) / max(grosso, 1.3 / punti)) * smoothstep(0.16, 0.24, pn_r(y * 5.0 + s + 31.0));
	// la frustata: setole lungo il nastro, più rade verso l'orlo
	float setola = pn_setole(x * 5.5 + s) * 0.65 + pn_rr(vec2(x * 9.0 + s, y * 9.0)) * 0.35;
	float c = smoothstep(-0.05, 0.05, 1.02 - abs(x) * 0.95 - setola * 0.80 - 0.35 * UV2.x);
	float vicino_al_filo = smoothstep(0.75, 0.05, abs(x - dove_));
	float caldo = 0.10 + 0.52 * vicino_al_filo * (0.45 + 0.75 * setola);
	c = max(c * (0.45 + 0.50 * vicino_al_filo), filo);
	vec3 col = mix(pn_brace(tinta, caldo), pn_brace(tinta, 1.0), filo);
	// da lontano, o se è sottile come un capello, resta una riga sola: del suo colore, che ogni tanto scotta (tutta bianca, erano fili tirati col righello)
	float riga = smoothstep(4.0, 1.8, punti);
	col = mix(col, pn_brace(tinta, 0.46 + 0.50 * smoothstep(0.35, 0.75, pn_r(y * 3.1 + s + 17.0)) * (1.0 - UV2.x)), riga);
	c = mix(c, smoothstep(1.0, 0.5, abs(x) * 1.6), riga);
	c *= smoothstep(0.5, 2.5, length(VERTEX));
	ALBEDO = col * c;
	ALPHA = c * 0.96;
}

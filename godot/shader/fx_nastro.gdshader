shader_type spatial;
// La scia di chi corre (Destrieri.Scia): una pennellata che resta nell'aria e si asciuga una setola alla volta. UV.x = quanto è vecchia (0 appena data, 1 finita), UV.y = di traverso da −1 a 1,
// UV2.x = i metri di strada, così le setole stanno ferme dove sono passate. Era un nastro liscio di luce sommata.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
varying float v_vecchia;
varying float v_lato;
varying float v_metri;
varying float v_forza;
varying vec3 v_tinta;

void vertex() {
	v_vecchia = UV.x;
	v_lato = UV.y;
	v_metri = UV2.x;
	v_forza = COLOR.a;
	v_tinta = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float u = clamp(v_vecchia, 0.0, 1.0), x = v_lato, lato = abs(x);
	float setola = pn_setole(x * 2.8 + 9.0), corre = pn_rr(vec2(x * 2.4, v_metri * 1.7)) * 0.65 + pn_rr(vec2(x * 6.0, v_metri * 4.3)) * 0.35;
	float finisce = 0.30 + 0.78 * setola - 0.15 * lato;
	float c = smoothstep(0.0, 0.10, finisce - u + 0.25 * (corre - 0.5)) * smoothstep(1.0, 0.84, lato + 0.30 * corre);
	float t = (1.0 - u / max(finisce, 0.05)) * (0.56 + 0.34 * setola) * (1.0 - 0.45 * lato) + 0.22 * (corre - 0.5);
	ALBEDO = pn_brace(v_tinta, clamp(t, 0.05, 1.0)) * c * v_forza;
	ALPHA = c * v_forza;
}

shader_type spatial;
// Scia dei colpi d'arma (Equip.Scia): una falce, accesa sul filo della punta e velata verso l'impugnatura, con le
// striature dell'aria tagliata. UV.x = 0 dentro, 1 punta; UV.y = età (0 adesso, 1 svanita); COLOR.a = forza del colpo.
// Fusione normale con colori oltre l'uno: si legge sul cielo chiaro come nel buio, e il filo accende il bagliore.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.75, 0.88, 1.0);

void fragment() {
	float x = UV.x, viva = 1.0 - clamp(UV.y, 0.0, 1.0);
	float orlo = 1.0 - smoothstep(0.975, 1.0, x);
	float filo = smoothstep(0.72, 0.95, x) * orlo;
	float righe = rum(vec2(x * 30.0, UV.y * 1.4)) * 0.65 + rum(vec2(x * 71.0, UV.y * 2.2 + 3.0)) * 0.35;
	float velo = pow(x, 1.8) * orlo * smoothstep(0.25, 0.8, righe);
	float a = (velo * 0.8 * pow(viva, 1.3) + filo * 0.8 * pow(viva, 0.9)) * COLOR.a;
	float acceso = filo * viva;
	ALBEDO = mix(colore * 1.05, vec3(1.0), acceso * acceso * 0.6) * (1.0 + 1.1 * acceso);
	ALPHA = clamp(a, 0.0, 0.95);
}

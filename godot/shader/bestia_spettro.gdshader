shader_type spatial;
// Bestie spettrali (tigri dei mostri): corpo traslucido che sfuma, velature che scorrono, strisce e contorno luminosi.
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley;

#include "res://shader/bestia.gdshaderinc"

uniform vec3 luce : source_color = vec3(0.6, 0.85, 1.0);       // colore dello spirito (contorno e strisce)
uniform float opacita = 0.55;

void fragment() {
	vec3 alb, emi;
	float rough, metal, alto;
	float segno = mantello(UV, UV2, alb, emi, rough, metal, alto);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float vel = fbm3(pl * 3.5 + vec3(0.0, TIME * 0.6, TIME * 0.3));
	// un'ombra di tigre: il corpo è fumo scuro, fanno luce solo le strisce e, a brandelli, l'orlo (tutta chiara sembrava di vetro)
	ALBEDO = alb * vec3(0.10, 0.12, 0.15) + luce * luce * 0.018 * (0.4 + alto);
	EMISSION = luce * luce * (fr * smoothstep(0.35, 0.70, vel) * 0.55 + vel * vel * 0.030) + luce * segno * (0.55 + 0.9 * smoothstep(0.30, 0.65, vel)) + emi;
	ALPHA = clamp(opacita * (0.70 + 0.7 * vel) + fr * 0.4 + segno * 0.6, 0.0, 1.0);
	ROUGHNESS = 0.4;
	SPECULAR = 0.3;
}

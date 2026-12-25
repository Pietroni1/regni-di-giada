shader_type spatial;
// Corpo, crini e zoccoli dei destrieri: vedi destriero.gdshaderinc.
render_mode diffuse_burley;

#include "res://shader/destriero.gdshaderinc"

uniform float bordo_luce = 0.22;        // luce di contorno dipinta (stile illustrato)
uniform vec3 bordo_col : source_color = vec3(0.0);   // contorno colorato che non dipende dal mantello (cavalli neri)

void fragment() {
	vec3 alb, emi;
	float rough, metal;
	destriero(UV, UV2, NORMAL, VIEW, alb, emi, rough, metal);
	// le zampe del destriero notturno si sfrangiano in fumo verso gli zoccoli
	if (stile_luce > 0 && notte > 0.3 && rp.y < 0.5) {
		float via = smoothstep(0.42, 0.02, rp.y) * smoothstep(0.3, 0.95, notte) * 0.72;
		float grana = rum3(rp * vec3(34.0, 15.0, 34.0) + vec3(0.0, TIME * 1.6, 0.0));
		if (grana < via * 0.78) { discard; }
		emi += luce1 * (1.0 - smoothstep(0.0, 0.10, grana - via * 0.78)) * 0.9 * forza_luce;
	}
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = alb;
	EMISSION = emi + alb * fr * bordo_luce + bordo_col * fr;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.3;
}

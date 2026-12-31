shader_type spatial;
// La luna che si vede dal foro nello schienale di Colui che Sedeva, e la luce che trabocca sulla pietra attorno (Capi._sedeva). Tre quadri in un disegno solo: il primo sta
// a metà della lastra, e la pietra lo copre dappertutto tranne nel foro; gli altri due, davanti e dietro, sono solo alone.
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec3 chiara : source_color = vec3(0.95, 0.92, 1.0);
uniform vec3 alone : source_color = vec3(0.60, 0.46, 1.0);
uniform float forza = 1.5;
global uniform float notte;

varying flat float quale;

void vertex() {
	quale = float(INSTANCE_ID);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (quale < 0.5) {
		// mari e crateri, dipinti larghi; l'orlo più scuro e viola
		float mari = fbm(p * 2.3 + 3.0), polvere = fbm(p * 7.0 + 11.0);
		vec3 c = mix(chiara, alone * vec3(0.78, 0.80, 0.95), smoothstep(0.42, 0.66, mari) * 0.62) * (0.86 + 0.26 * polvere);
		c = mix(c, alone, smoothstep(0.55, 1.0, r) * 0.55);
		float su = smoothstep(1.0, 0.97, r);
		ALBEDO = c * forza * su;
		ALPHA = su;
	} else {
		// l'alone respira piano; di giorno si vede appena
		float a = pow(max(1.0 - r, 0.0), 2.2) * smoothstep(0.10, 0.42, r) * (0.90 + 0.10 * sin(TIME * 0.8));
		ALBEDO = alone * a * mix(0.55, 0.95, notte) * forza * 0.55;
		ALPHA = a * 0.10;
	}
}

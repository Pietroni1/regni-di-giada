shader_type spatial;
// La luna nel foro del trono di Colui che Sedeva, nello stile antico: prende il posto di luna_foro.gdshader (Antico.RIFATTI), stessi tre quadri. Una luna di osso vecchio, coi mari scuri e le botte; e attorno non
// un alone viola a cipolla ma la polvere della sala che ne prende il chiarore, a fili storti.
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"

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
		vec2 q = (floor(p * 22.0) + 0.5) / 22.0;
		float mari = fbm(q * 2.3 + 3.0), polvere = rum(q * 9.0 + 11.0), botte = celle(q * 3.1 + 5.0).x;
		float tono = mix(1.0, 0.42, smoothstep(0.44, 0.60, mari)) * (0.74 + 0.42 * polvere) * mix(0.60, 1.0, smoothstep(0.02, 0.12, botte)) * mix(1.0, 0.45, smoothstep(0.55, 1.0, r + 0.10 * (polvere - 0.5)));
		ALBEDO = vec3(0.40, 0.34, 0.235) * tono * mix(0.70, 0.95, notte) * step(r, 1.0);
		ALPHA = step(r, 1.0);
	} else {
		float g = atan(p.y, p.x), fili = pn_rr(vec2(cos(g), sin(g)) * 3.2 + vec2(TIME * 0.05, r * 1.1)) * 0.6 + pn_rr(vec2(cos(g), sin(g)) * 8.0 + vec2(r * 2.0, -TIME * 0.07)) * 0.4;
		float a = pow(max(1.0 - r / (0.62 + 0.55 * fili), 0.0), 1.6) * smoothstep(0.22, 0.40, r) * (0.35 + 1.1 * fili) * (0.90 + 0.10 * sin(TIME * 0.8));
		ALBEDO = vec3(0.50, 0.40, 0.26) * a * mix(0.14, 0.26, notte);
		ALPHA = a * 0.05;
	}
}

shader_type spatial;
// Il terreno spaccato da un colpo: celle di Voronoi coi bordi aperti. La fessura è nera di bruciato, dentro arde un filo; corre dal centro verso fuori e poi si spegne.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float fase = 0.0;
uniform float seme = 0.0;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	vec2 g = p * 4.5 + seme + (vec2(pn_rr(p * 9.0 + seme), pn_rr(p * 9.0 + 7.0 + seme)) - 0.5) * 0.45;      // storte: una crepa non è mai dritta
	vec2 i = floor(g), f = fract(g);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 c = o + vec2(h21(i + o), h21(i + o + 7.0)) - f;
		float dd = dot(c, c);
		if (dd < d1) { d2 = d1; d1 = dd; } else if (dd < d2) d2 = dd;
	}
	float bordo = sqrt(d2) - sqrt(d1);
	float apre = 0.05 + 0.11 * (1.0 - d);
	float fronte = smoothstep(0.0, 0.18, fase) * 1.2;                       // le crepe corrono verso l'esterno
	float raggiunto = 1.0 - smoothstep(fronte - 0.06, fronte, d + (pn_hh(i) - 0.5) * 0.35);
	float vita = 1.0 - smoothstep(0.45, 1.0, fase);
	float fine = 1.0 - smoothstep(0.72, 1.0, d);
	float nera = (1.0 - smoothstep(apre * 1.5, apre * 2.3, bordo)) * raggiunto * fine;
	float arde = (1.0 - smoothstep(apre * 0.35, apre * 0.8, bordo)) * raggiunto * fine * vita;
	float caldo = arde * (0.35 + 0.65 * (1.0 - d)) * (0.65 + 0.5 * pn_rr(p * 14.0 + seme)) * (1.0 - 0.45 * smoothstep(0.1, 0.6, fase));
	float copre = nera * (1.0 - smoothstep(0.75, 1.0, fase)) * 0.86 * colore.a;
	ALBEDO = pn_brace(colore.rgb, min(caldo, 0.86)) * copre * mix(1.0, 1.3, arde);
	ALPHA = copre * mix(1.0, 0.7, arde);
}

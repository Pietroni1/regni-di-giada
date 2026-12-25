shader_type spatial;
// Occhi dei corpi dipinti: la sclera è quella del modello, iride e pupilla si disegnano qui (fibre, anello scuro, luce
// che si raccoglie in basso, riflesso) nel colore scelto. L'iride sta al centro della texture, raggio 0,105.
render_mode diffuse_burley, cull_back;
#include "res://shader/comune.gdshaderinc"

uniform sampler2D dipinto : source_color, filter_linear_mipmap;
uniform vec3 colore : source_color = vec3(0.10, 0.034, 0.008);
uniform float acceso = 0.0;         // luce propria dell'iride

void fragment() {
	vec2 p = (fract(UV) - vec2(0.496, 0.499)) / 0.105;
	float d = length(p), a = atan(p.y, p.x);
	vec3 sclera = texture(dipinto, UV).rgb;
	sclera = mix(sclera, vec3(0.78, 0.76, 0.72), 0.45);
	float fibre = rum(vec2(a * 9.0, d * 2.2)) * 0.6 + rum(vec2(a * 23.0, d * 3.0 + 5.0)) * 0.4;
	float chiaro = 0.55 + 0.9 * fibre;
	vec3 iride = colore * chiaro * mix(1.5, 0.85, smoothstep(0.42, 0.95, d));
	iride += colore * 1.5 * smoothstep(-0.1, 0.9, p.y) * smoothstep(0.35, 0.6, d) * (1.0 - smoothstep(0.75, 0.95, d)) * (0.5 + fibre);      // luce raccolta in basso
	iride += vec3(0.10, 0.07, 0.03) * (1.0 - smoothstep(0.40, 0.62, d)) * fibre;                 // corona chiara attorno alla pupilla
	iride *= 0.55 + 0.45 * smoothstep(-0.9, 0.1, p.y);                                            // ombra della palpebra
	iride = mix(iride, colore * 0.10, smoothstep(0.80, 0.97, d));                                 // anello scuro
	vec3 c = mix(vec3(0.004), iride, smoothstep(0.36, 0.44, d));
	c = mix(c, sclera, smoothstep(0.96, 1.05, d));
	// riflessi dipinti: uno grande in alto, uno piccolo opposto
	float lampo = 1.0 - smoothstep(0.16, 0.22, length((p - vec2(0.10, -0.34)) / vec2(1.0, 1.15)));
	lampo = max(lampo, 0.55 * (1.0 - smoothstep(0.07, 0.12, length(p - vec2(-0.30, 0.42)))));
	c = mix(c, vec3(0.95), lampo);
	ALBEDO = c;
	ROUGHNESS = 0.16;
	SPECULAR = 0.55;
	EMISSION = iride * smoothstep(0.38, 0.5, d) * (1.0 - smoothstep(0.9, 1.0, d)) * (0.05 + acceso) + vec3(0.10) * lampo;
}

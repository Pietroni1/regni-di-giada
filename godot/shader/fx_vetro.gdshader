shader_type spatial;
// Vetro e specchio a facce piane: le schegge di Specchio Infranto, la Stella che resta appesa (anime.gd). Non riflette il mondo vero: un cielo finto dentro ogni faccia, che scorre quando la faccia
// si gira, basta a farlo sembrare specchio anche nel buio di una Prova. COLOR.b: lo spigolo molato, che è sempre acceso.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always, blend_mix;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.30, 0.90, 0.64);
uniform vec3 cuore : source_color = vec3(0.92, 1.0, 0.96);
uniform vec3 buio : source_color = vec3(0.02, 0.20, 0.17);
uniform float copre = 0.80;
uniform float forza = 1.0;
uniform float fase = 0.0;
varying vec3 pm;

void vertex() { pm = VERTEX; }

void fragment() {
	float k = rum3(pm * 11.0), muore = fase * 1.1;
	if (k < muore) discard;
	vec3 N = normalize(NORMAL);
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-normalize(VIEW), N), 0.0)).xyz);
	float cielo = smoothstep(-0.35, 0.85, r.y);
	float strisce = smoothstep(0.52, 0.66, rum(vec2(r.x * 3.1 + r.z * 2.3 + pm.y * 0.7, r.y * 2.4 + pm.x * 1.3)));
	float lampo = pow(max(dot(r, normalize(vec3(0.35, 0.72, 0.60))), 0.0), 26.0);
	float orlo = pow(1.0 - clamp(abs(dot(N, normalize(VIEW))), 0.0, 1.0), 2.0);
	vec3 c = mix(buio, colore, cielo * 0.75 + 0.15) * (0.55 + 0.45 * COLOR.r);
	c = mix(c, mix(colore, cuore, 0.65), strisce * 0.55);
	c += cuore * lampo * 1.4 + mix(colore, cuore, 0.4) * (COLOR.b * (0.35 + 0.5 * COLOR.r) + orlo * 0.55);
	c += cuore * 1.6 * (1.0 - smoothstep(muore, muore + 0.12, k)) * step(0.001, fase);
	ALBEDO = c * forza;
	ALPHA = clamp(mix(copre, 1.0, max(COLOR.b * 0.9, max(strisce * 0.4, lampo))), 0.0, 1.0);
}

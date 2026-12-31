shader_type spatial;
// L'acqua che la carpa risale (salita.gd): un canale senza sponde, mezzo tubo piegato lungo la strada del drago, con le strie che corrono all'indietro e la schiuma sugli orli.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_drago.gdshaderinc"
uniform vec4 colore : source_color = vec4(0.30, 0.78, 0.92, 1.0);
uniform vec4 colore2 : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform float spento = 0.0;          // 1 = svanita
varying float strada;

void vertex() {
	float u = min(testa, 1.0) - lungo * (1.0 - UV.y) * clamp(min(testa, 1.0) / lungo, 0.0, 1.0);
	vec3 p = punto(u);
	vec3 y = normalize(punto(u + 0.004) - p);
	vec3 z = normalize(vec3(0.0, 1.0, 0.0) - y * y.y);
	vec3 x = cross(y, z);
	float a = (UV.x * 2.0 - 1.0) * 1.9;                             // da un orlo all'altro, sotto la pancia
	float w = grosso * (0.30 + 0.70 * smoothstep(0.0, 0.7, UV.y)) * (0.86 + 0.28 * rum(vec2(UV.x * 3.0, UV.y * 9.0 + TIME * 5.0)));
	VERTEX = p + (x * sin(a) - z * cos(a) * 0.85) * w;
	NORMAL = x * sin(a) - z * cos(a);
	strada = u;
}

void fragment() {
	// strie lunghe che scappano all'indietro, e la schiuma solo sugli orli e dove si accavallano
	float x = UV.x * 13.0 + (rum(vec2(UV.x * 5.0, UV.y * 5.0 + TIME * 2.2)) - 0.5) * 2.4;
	float n = rum(vec2(x, UV.y * 5.0 + TIME * 4.2)) * 0.52 + rum(vec2(x * 2.3 + 7.0, UV.y * 11.0 + TIME * 8.0)) * 0.48;
	float sponda = smoothstep(0.55, 1.0, abs(UV.x * 2.0 - 1.0));
	float schiuma = smoothstep(0.60, 0.74, n + sponda * 0.26);
	float corpo = 0.16 + 0.42 * smoothstep(0.34, 0.60, n);
	float strappa = 1.0 - smoothstep(0.55, 1.0, sponda + (1.0 - n) * 0.55);
	float coda = smoothstep(0.0, 0.45, UV.y + (n - 0.5) * 0.3) * smoothstep(0.0, 0.02, strada);
	float a = (corpo + schiuma * 0.55) * strappa * coda * (1.0 - spento);
	vec3 c = mix(colore.rgb, colore2.rgb, schiuma * 0.8);
	ALBEDO = c * a * 1.25;
	ALPHA = clamp(a * 0.72, 0.0, 1.0);
}

shader_type spatial;
// Due pennellate che salgono a spirale attorno a un punto e si asciugano in cima (Effetti.spirale): la mesh è una striscia sola, la strada la calcola il
// vertice (UV.x = quanto è avanti, UV.y = lato, COLOR.r = quale dei due). La testa corre, la coda si assottiglia dietro.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float fase = 0.0;
uniform float raggio = 1.0;
uniform float altezza = 3.0;
uniform float giri = 2.5;
uniform float largo = 0.07;
varying float lato;
varying float vivo;
varying float corso;

vec3 punto(float t, float k) {
	float a = 6.2831853 * (t * giri + k * 0.5);
	float r = raggio * (1.0 - 0.6 * t);
	return vec3(cos(a) * r, altezza * t, sin(a) * r);
}

void vertex() {
	lato = UV.y * 2.0 - 1.0;
	corso = UV.x;
	float k = step(0.5, COLOR.r);
	float testa = fase * 1.55;
	vec3 p = punto(UV.x, k);
	vec3 qui = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 lungo = (MODELVIEW_MATRIX * vec4(punto(UV.x + 0.01, k) - p, 0.0)).xyz;
	vivo = clamp((UV.x - testa + 0.55) / 0.55, 0.0, 1.0) * (1.0 - smoothstep(testa - 0.035, testa, UV.x));
	VERTEX = qui + normalize(cross(normalize(lungo), normalize(-qui)) + vec3(0.0, 0.0001, 0.0)) * lato * largo * (0.15 + 0.85 * vivo);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = clamp(abs(lato), 0.0, 1.0);
	float setola = pn_setole(lato * 3.0 + 9.0);
	float carico = vivo * 1.25 - x * x * 0.55 + (pn_rr(vec2(corso * 70.0, lato * 2.0)) - 0.5) * 0.45;
	float segno = smoothstep(-0.06, 0.06, carico - setola * 1.05 - 0.55 * smoothstep(0.55, 0.80, pn_r(corso * 23.0 + 4.0))) * (1.0 - smoothstep(0.88, 1.0, x)) * step(0.01, vivo);
	float caldo = vivo * (1.0 - x * 0.7) * (0.12 + 0.72 * setola * setola + 0.28 * pn_rr(vec2(corso * 34.0, lato * 2.0 + 3.0)));          // (tutto caldo allo stesso modo, era un tubo di vetro dorato)
	ALBEDO = pn_brace(colore.rgb, caldo) * segno * colore.a * 1.15;
	ALPHA = segno * colore.a * mix(0.90, 0.55, smoothstep(0.75, 1.0, caldo));
}

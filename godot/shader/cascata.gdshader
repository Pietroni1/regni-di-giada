shader_type spatial;
// Una cascata: lenzuola d'acqua che cadono ognuna col suo tempo, sfrangiate ai lati e sempre più bianche verso il piede. UV.y = 0 al labbro, 1 in fondo;
// UV.x di traverso. Con `svapora` il salto si scioglie in nebbia prima di arrivare (i fili che cadono dalle isole sospese).
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.84, 0.94, 1.0);
uniform vec3 colore_notte : source_color = vec3(0.56, 0.74, 1.0);
uniform float lunga = 20.0;       // metri di salto
uniform float larga = 4.0;        // metri di traverso
uniform float svapora = 0.0;      // quanta parte del salto, in fondo, si scioglie
global uniform float notte;

void fragment() {
	float giu = pow(max(UV.y, 0.0001), 0.62) * lunga, v = TIME * 5.0, x = UV.x * larga;      // cadendo accelera: le trame si allungano
	float largo = rum(vec2(x * 1.0, (giu - v) * 0.15));
	float medio = rum(vec2(x * 3.1 + 7.0, (giu - v * 1.15) * 0.30));
	float fine = rum(vec2(x * 8.5 + 3.0, (giu - v * 1.3) * 0.50));
	float fili = largo * 0.42 + medio * 0.34 + fine * 0.24;
	float mezzo = abs(UV.x - 0.5) * 2.0;
	float orlo = 0.70 + 0.30 * rum(vec2((giu - v * 0.8) * 0.33, UV.x > 0.5 ? 13.0 : 5.0));
	float lati = smoothstep(orlo, orlo - 0.34, mezzo);
	float a = smoothstep(0.27, 0.60, fili + 0.18 * UV.y) * lati;
	a = max(a, smoothstep(0.80, 1.0, UV.y) * lati * 0.8 * step(svapora, 0.001));             // la spuma al piede
	a *= smoothstep(0.0, 0.02, UV.y);
	if (svapora > 0.001) a *= smoothstep(1.0, 1.0 - svapora, UV.y + 0.12 * (largo - 0.5));
	ALBEDO = mix(colore * (0.60 + 0.55 * fili), colore_notte * (0.45 + 0.95 * fili), notte);
	ALPHA = clamp(a * 0.88, 0.0, 1.0);
}

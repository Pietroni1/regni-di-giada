shader_type spatial;
// Un fuoco fatuo nello stile antico: prende il posto di fatuo.gdshader (Antico.RIFATTI) coi suoi stessi parametri. La stessa goccia col vuoto in mezzo, ma dipinta a quadretti e a tinte piatte, dieci pose al
// secondo: il lume verde e giallo del legno marcio, non una lampadina celeste. Un quadrato sempre rivolto a chi guarda.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/lume_antico.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.26, 0.94, 0.76);
uniform float forza = 1.35;
instance uniform float fase = 0.0;

void vertex() {
	vec3 largo = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = mat4(vec4(largo.x, 0.0, 0.0, 0.0), vec4(0.0, largo.y, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0));
}

void fragment() {
	vec2 g = (floor(UV * 30.0) + 0.5) / 30.0, q = vec2(g.x - 0.5, 0.5 - g.y) * 2.0;
	float t = floor(TIME * 10.0) * 0.08 + fase * 5.3, y = q.y + 0.46, su = clamp(y / 1.35, 0.0, 1.0);          // y = 0 nel cuore della goccia
	float x = q.x - (sin(su * 4.2 - t * 1.9 + fase) * 0.13 + (fbm(vec2(su * 1.7 - t * 0.6, fase * 3.1)) - 0.5) * 0.65) * su * (0.35 + su);
	float n = fbm(vec2(x * 4.0 + fase, y * 2.6 - t * 1.5)), r = 0.34;
	float w = y < 0.0 ? r * sqrt(max(1.0 - y * y / (r * r), 0.0)) : r * pow(max(1.0 - y / 1.35, 0.0), 1.5) * (0.82 + 0.5 * n);
	float u = abs(x) / max(w, 0.004), corpo = (1.0 - u) * step(-r, y) * smoothstep(1.35, 0.5, y + (n - 0.5) * 0.9);
	if (corpo < 0.10) discard;
	float vuoto = exp(-(x * x * 1.6 + (y + 0.02) * (y + 0.02)) / 0.020), v = corpo + 0.25 * (n - 0.5) - vuoto * 0.55;
	vec3 lume = lume_antico(colore);
	ALBEDO = (v < 0.16 ? lume * 0.42 : (v < 0.36 ? lume * 0.90 : mix(lume, vec3(0.80, 0.78, 0.52), v < 0.56 ? 0.40 : 0.75))) * forza * 0.72;
}

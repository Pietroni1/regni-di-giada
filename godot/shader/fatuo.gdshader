shader_type spatial;
// Un fuoco fatuo: una goccia di fiamma fredda che ha in mezzo un vuoto più scuro, con la coda che si allunga e si piega come se qualcuno ci soffiasse piano.
// Un quadrato solo, sempre rivolto a chi guarda; l'alone attorno è un altro quadrato (alone_lume).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.26, 0.94, 0.76);
uniform float forza = 1.35;
instance uniform float fase = 0.0;

void vertex() {
	vec3 largo = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = mat4(vec4(largo.x, 0.0, 0.0, 0.0), vec4(0.0, largo.y, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0));
}

void fragment() {
	vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float t = TIME * 0.8 + fase * 5.3, y = q.y + 0.46, su = clamp(y / 1.35, 0.0, 1.0);          // y = 0 nel cuore della goccia
	float x = q.x - (sin(su * 4.2 - t * 1.9 + fase) * 0.13 + (fbm(vec2(su * 1.7 - t * 0.6, fase * 3.1)) - 0.5) * 0.65) * su * (0.35 + su);
	float n = fbm(vec2(x * 4.0 + fase, y * 2.6 - t * 1.5)), fino = fbm(vec2(x * 9.0 - fase, y * 5.0 - t * 2.6));
	float r = 0.34, w = y < 0.0 ? r * sqrt(max(1.0 - y * y / (r * r), 0.0)) : r * pow(max(1.0 - y / 1.35, 0.0), 1.5) * (0.82 + 0.5 * n);
	float u = abs(x) / max(w, 0.004);
	float corpo = smoothstep(1.0, 0.25, u) * step(-r, y) * smoothstep(1.35, 0.55, y + (fino - 0.5) * 0.7);
	float orlo = smoothstep(0.30, 0.78, u) * smoothstep(1.05, 0.80, u) * smoothstep(0.9, 0.1, su);                 // la pelle della fiamma, più viva del dentro
	float vuoto = exp(-(x * x * 1.6 + (y + 0.02) * (y + 0.02)) / 0.020);
	float v = corpo * (0.55 + 0.55 * n) + orlo * 0.45 - vuoto * 0.42;
	v = max(v, 0.0) * smoothstep(1.0, 0.86, max(abs(q.x), abs(q.y)));
	ALBEDO = mix(colore * vec3(0.35, 0.62, 1.0), mix(colore, vec3(0.86, 1.0, 0.96), 0.72), smoothstep(0.25, 0.95, v)) * v * forza;
	ALPHA = clamp(v, 0.0, 1.0);
}

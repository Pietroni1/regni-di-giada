shader_type spatial;
// L'acqua dei laghi nello stile antico: prende il posto di acqua.gdshader coi suoi stessi parametri. Una texture sola che ondeggia tutta intera, torbida, coi riflessi a pixel; a riva il fondo
// si vede a pixel sparsi e la schiuma è una riga netta che va e viene.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;
#include "fondale.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.10, 0.33, 0.42);
uniform vec3 alto : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 basso : source_color = vec3(0.8, 0.86, 0.92);
uniform float stelle = 0.0;
global uniform float notte;
varying vec3 pm;

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float onda(vec2 u) {
	float c = 0.0;
	c += sin(u.x + 2.0 * u.y + 1.2 * sin(2.0 * u.x - u.y));
	c += sin(2.0 * u.x - u.y + 1.7 + 1.2 * sin(u.x + 2.0 * u.y + 3.4));
	c += sin(-u.x + 3.0 * u.y + 4.0) + sin(3.0 * u.x + u.y + 2.2);
	return abs(c) / 4.0;
}

void fragment() {
	float t = floor(TIME * 10.0) / 10.0;
	vec2 p = floor((pm.xz - quote_origine) * 16.0) / 16.0;                     // pixel di sei centimetri
	vec2 w = p + vec2(sin(p.y * 0.9 + t * 1.1), sin(p.x * 0.8 + t * 1.3)) * 0.42;
	w = floor(w * 16.0) / 16.0;
	float dist = length(VERTEX), vicino = 1.0 - smoothstep(30.0, 90.0, dist);
	float vena = onda(w * 0.74), fine = onda(w.yx * 1.9 + 3.0);
	float l = 0.42 + 0.50 * smoothstep(0.30, 0.0, vena) * mix(0.35, 1.0, vicino) + 0.22 * smoothstep(0.22, 0.0, fine) * vicino;
	l = floor(l * 9.0) / 9.0;
	float fondo = max(0.0, fondale(vec3(p.x + quote_origine.x, pm.y, p.y + quote_origine.y)));
	vec3 v = normalize(CAMERA_POSITION_WORLD - pm);
	float f = pow(1.0 - clamp(v.y, 0.0, 1.0), 3.0);
	vec3 torba = mix(colore, vec3(dot(colore, vec3(0.3, 0.59, 0.11))) * vec3(0.92, 1.0, 0.84), 0.55);
	vec3 specchio_ = mix(basso, alto, 0.35) * 0.55;
	ALBEDO = torba * l * 0.9;
	EMISSION = specchio_ * f * (0.25 + 0.55 * l) * mix(1.0, 0.65, notte);
	float marea = 0.10 + 0.05 * sin(t * 0.8 + macchie(p * 0.15) * 12.0), rotta = macchie(p * 2.6 + floor(t * 1.5) * 0.7);
	float schiuma = step(fondo, marea) * step(0.40, rotta) * vicino;
	ALBEDO = mix(ALBEDO, vec3(0.55, 0.52, 0.44), schiuma * 0.8);
	float densa = mix(0.45, 1.0, smoothstep(0.03, 0.9, fondo));
	float caso = f21(floor((pm.xz - quote_origine) * 16.0));
	ALPHA = step(caso * 0.9 + 0.05, densa) * step(0.012, fondo) * 0.97;
	LIGHT_VERTEX = VERTEX;
}

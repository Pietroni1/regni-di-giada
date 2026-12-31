shader_type spatial;
// L'acqua dei laghi nello stile antico: prende il posto di acqua.gdshader coi suoi stessi parametri. Una texture sola che ondeggia tutta intera, torbida, coi riflessi a pixel; a riva il fondo
// traspare a gradini e la schiuma è un cordone sottile che va e viene.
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
	// a riva: il fondo traspare a gradini, coi bordi sgranati; la schiuma è un merletto sottile che va e viene (la larghezza è in metri: sulle rive piatte la quota sola faceva lastre bianche), e un filo più rado al largo
	float caso = f21(floor((pm.xz - quote_origine) * 16.0));
	float schiuma = 0.0;
	if (fondo < 0.6 && vicino > 0.0) {
		vec3 q = vec3(p.x + quote_origine.x, pm.y, p.y + quote_origine.y);
		float pende = max(0.06, length(vec2(fondale(q + vec3(0.7, 0.0, 0.0)), fondale(q + vec3(0.0, 0.0, 0.7))) - fondo) / 0.7);
		float marea = 0.085 + 0.035 * sin(t * 0.8 + macchie(p * 0.15) * 12.0);
		float trama = macchie(p * 1.1 + floor(t * 1.5) * 0.17) * 0.45 + macchie(p * 7.0 - floor(t * 2.0) * 0.31) * 0.55;
		float d = (fondo - marea) / pende, al_largo = (fondo - marea * 3.1) / pende;
		schiuma = step(abs(d), 0.02 + 0.11 * trama) * step(0.34, trama);                                          // l'orlo
		schiuma = max(schiuma, 0.8 * step(0.0, d) * step(onda(w * 4.4), 0.34 * (1.0 - d / (0.25 + 0.7 * trama))));     // e quello che si trascina dietro, a maglie
		schiuma = max(schiuma, 0.45 * step(onda(w * 3.4 + 2.0), 0.20 * (1.0 - abs(al_largo) / (0.1 + 0.7 * trama)))) * step(caso, vicino);
	}
	ALBEDO = mix(ALBEDO, vec3(0.150, 0.155, 0.135) * mix(1.0, 0.72, notte), schiuma);
	EMISSION *= 1.0 - 0.7 * schiuma;
	float densa = mix(0.26, 0.97, smoothstep(0.02, 0.85, fondo));
	densa = floor(densa * 7.0 + 0.5 + (caso - 0.5) * 0.45) / 7.0;
	ALPHA = clamp(max(densa, schiuma * 0.95), 0.0, 0.97) * step(0.012, fondo);
	LIGHT_VERTEX = VERTEX;
}

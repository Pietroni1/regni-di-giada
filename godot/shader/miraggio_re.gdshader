shader_type spatial;
// La città capovolta sopra la corona del Re del Miraggio: d'aria calda, turchese in ombra e oro dalla parte del sole, con le finestre accese.
// Vertici: G = 1 dentro alle finestre; UV.x = il materiale (4 oro, 5 vetro).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/miraggio_re.gdshaderinc"
uniform vec3 ombra : source_color = vec3(0.04, 0.42, 0.54);
uniform vec3 sole : source_color = vec3(1.0, 0.62, 0.30);
uniform vec3 oro : source_color = vec3(1.0, 0.66, 0.20);
uniform vec3 lume : source_color = vec3(1.0, 0.76, 0.34);
uniform float quanto = 0.98;
global uniform float notte;

void vertex() {
	pc = VERTEX;
	chi = vec2(UV.x, COLOR.g);
	VERTEX += trema(pc);
}

void fragment() {
	vec3 n = faceforward(normalize(NORMAL), -normalize(VIEW), normalize(NORMAL));       // il nodo è specchiato: davanti e dietro non sono quelli di sempre
	float su = 0.5 + 0.5 * dot(n, normalize((VIEW_MATRIX * vec4(0.45, 0.75, 0.45, 0.0)).xyz));
	float orlo = pow(1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0), 2.0);
	vec3 c = mix(ombra * 0.70, sole, smoothstep(0.35, 0.90, su));
	c = mix(c, oro * (0.55 + 0.65 * su), step(3.5, chi.x) * step(chi.x, 4.5));
	c = mix(c, mix(ombra, sole, 0.35), orlo * 0.5);
	c = mix(c, lume * 1.7, step(0.5, chi.y));
	ALBEDO = c * mix(0.62, 0.80, notte);                       // sul cielo chiaro del giorno si vede perché è più scuro, su quello della notte perché è più chiaro
	ALPHA = clamp(resta(pc) * quanto * (0.80 + 0.35 * orlo + 0.45 * step(0.5, chi.y)), 0.0, 1.0);
}

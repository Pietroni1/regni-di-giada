shader_type spatial;
// Il segno di un'arma lunga venti metri, nell'istante in cui passa: una pennellata nera col filo che arde. `largo`: un giro attorno a chi colpisce (sta a z = +24 del quadrato), sennò un taglio dritto.
render_mode unshaded, cull_disabled, shadows_disabled, blend_premul_alpha, depth_draw_never, fog_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.16, 0.05);
uniform bool largo = false;
uniform float t = 0.0;
varying vec2 p;

void vertex() { p = VERTEX.xz; }

void fragment() {
	vec2 q = (floor(p / 0.10) + 0.5) * 0.10;
	float lungo, traverso, spesso;
	if (largo) {
		vec2 v = q - vec2(0.0, 24.0);
		float r = length(v), a = atan(v.x, -v.y);                      // da -1,2 a 1,2 davanti a lui
		lungo = (a + 1.15) / 2.3; traverso = (r - 30.0) / 9.0; spesso = 1.0;
	} else { lungo = 0.5 - q.y / 44.0; traverso = q.x / 4.5; spesso = 1.0; }
	float testa = t * 1.5, dietro = testa - lungo, setole = rum(vec2(traverso * 16.0, lungo * 5.0)) * 0.6 + rum(vec2(traverso * 38.0, lungo * 9.0)) * 0.4;
	float dentro = step(0.0, dietro) * step(0.0, lungo) * step(lungo, 1.0) * step(abs(traverso), spesso * (0.95 - 0.25 * setole));
	float resta = clamp(1.0 - dietro * 1.6, 0.0, 1.0) * step(dietro * 1.25, setole + 0.25);
	float filo = smoothstep(0.10, 0.0, abs(traverso + 0.80 - 0.2 * setole)) + smoothstep(0.05, 0.0, dietro) * 0.8;
	float al = dentro * resta;
	ALBEDO = (vec3(0.012, 0.008, 0.009) + colore * filo * 2.6 + vec3(1.0, 0.7, 0.4) * smoothstep(0.03, 0.0, dietro) * 1.2) * al;
	ALPHA = al * 0.92;
}

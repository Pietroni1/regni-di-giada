shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;
#include "comune.gdshaderinc"
// Sangue denso e vecchio: le onde, le spine e le gocce del Mietitore (vie_sangue.gd). È fatto di fili che colano lungo la forma, quasi neri nel fondo e rossi dove prendono
// luce; di bagnato c'è solo qualche lampo sottile, e in cima si sfrangia in dita. (Era liscio e lucido: petali di plastica.) UV: di traverso 0-1, e metri lungo la forma.
uniform float fase = 0.0;            // 0 appena nato, 1 non c'è più (la muove Effetti._anima)
uniform float misura = 1.0;          // metri: quanto è grande la forma, per la grana
uniform float schiuma = 1.0;
uniform vec3 tinta : source_color = vec3(0.95, 0.06, 0.04);          // sangue; le gocce d'anima e di veleno portano il loro colore
global uniform float notte;
varying vec3 q;

void vertex() {
	q = VERTEX / misura;
	vec3 p = vec3(q.x * 5.0, q.y * 3.0 - TIME * 1.2, q.z * 5.0);
	VERTEX += (vec3(rum3(p), rum3(p + 17.0), rum3(p + 31.0)) - 0.5) * vec3(0.20, 0.07, 0.20) * misura * (0.25 + 0.75 * schiuma);          // a grumi: lo spostamento dipende solo da dove si è, sennò le facce si staccano
}

void fragment() {
	float lungo = UV.y / misura, corre = lungo * 1.7 - TIME * 1.15;
	vec3 p = vec3(UV.x * 7.0, corre, q.z * 15.0);
	float n = rum3(p) * 0.58 + rum3(p * vec3(2.3, 1.9, 2.3) + 5.0) * 0.42;
	float dita = rum3(vec3(UV.x * 6.0, lungo * 0.9 - TIME * 0.25, q.z * 20.0 + 3.0)) * 0.7 + n * 0.3;
	if (dita < smoothstep(0.55, 1.05, fase) + smoothstep(0.74, 1.20, lungo) * 0.62 * schiuma) { discard; }
	float tono = floor(clamp(n * 1.5 - 0.28, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
	vec3 c = mix(tinta * 0.011 + vec3(0.001), tinta * 0.172 + vec3(0.002, 0.006, 0.005), tono);
	c = mix(c, tinta * 0.40 + vec3(0.005, 0.022, 0.012), smoothstep(0.055, 0.012, abs(n - 0.555)) * 0.75);                     // i fili tesi
	c = mix(c, tinta * 0.33 + vec3(0.005, 0.026, 0.016), smoothstep(0.80, 1.15, lungo) * schiuma * step(0.5, dita) * 0.6);          // la cresta
	ALBEDO = c;
	NORMAL = normalize(NORMAL + (vec3(n, rum3(p * 1.7 + 9.0), tono) - 0.5) * 0.7);
	ROUGHNESS = 1.0;
	float bagnato = smoothstep(0.78, 0.84, rum3(vec3(UV.x * 9.0, corre * 3.0, q.z * 24.0))) * smoothstep(0.45, 0.75, tono);
	EMISSION = c * mix(0.30, 1.0, notte) + (tinta * 0.56 + vec3(0.02, 0.12, 0.08)) * bagnato * 0.55;
}

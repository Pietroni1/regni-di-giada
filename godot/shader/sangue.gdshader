shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "comune.gdshaderinc"
// Sangue vero, denso e lucido: le onde e le spine del Mietitore (vie_sangue.gd). Prende luce, cola lungo la forma, in cima si fa chiaro e si sfrangia.
uniform float fase = 0.0;            // 0 appena nato, 1 non c'è più (la muove Effetti._anima)
uniform float misura = 1.0;          // metri: quanto è grande la forma, per la grana
uniform float schiuma = 1.0;
varying vec3 q;
void vertex() {
	q = VERTEX / misura;
	float onda = sin(q.y * 9.0 - TIME * 11.0 + q.x * 5.0) * 0.012 + sin(q.y * 17.0 - TIME * 16.0) * 0.006;
	VERTEX += NORMAL * onda * misura;
}
void fragment() {
	vec3 p = vec3(q.x * 5.0, q.y * 2.2 - TIME * 1.3, q.z * 5.0);
	float corre = fbm3(p), fine = rum3(p * 3.1);
	float sfrangia = smoothstep(0.62, 1.05, fase) + smoothstep(0.75, 1.15, q.y) * 0.35 * schiuma;
	if (corre * 0.6 + fine * 0.4 < sfrangia) { discard; }
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(vec3(0.085, 0.0, 0.003), vec3(0.42, 0.004, 0.008), smoothstep(0.30, 0.72, corre));
	c = mix(c, vec3(0.78, 0.05, 0.03), smoothstep(0.62, 0.78, fine) * 0.35);
	ALBEDO = c;
	NORMAL = normalize(NORMAL + (vec3(fine, corre, rum3(p * 2.3 + 9.0)) - 0.5) * 0.85);
	ROUGHNESS = 0.10;
	SPECULAR = 0.9;
	EMISSION = vec3(0.55, 0.012, 0.008) * pow(1.0 - nv, 2.5) * 1.4 + vec3(0.9, 0.10, 0.05) * smoothstep(0.80, 0.90, fine) * 0.25;
}

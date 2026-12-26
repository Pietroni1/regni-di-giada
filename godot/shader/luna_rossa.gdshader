shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never;
#include "comune.gdshaderinc"
// La luna del Risveglio del Mietitore (tecniche_morte.gd): un disco rosso coi mari scuri, che sanguina dal basso.
uniform float c_e = 1.0;             // 0 non c'è, 1 c'è tutta
varying vec3 q;
void vertex() { q = normalize(VERTEX); }
void fragment() {
	float mari = fbm3(q * 2.1 + 3.0), crateri = rum3(q * 7.0);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(vec3(0.20, 0.004, 0.006), vec3(0.95, 0.10, 0.05), smoothstep(0.38, 0.60, mari)) * (0.72 + 0.45 * crateri);
	c = mix(vec3(1.0, 0.30, 0.12), c, smoothstep(0.05, 0.45, nv));
	float cola = smoothstep(0.55, 0.9, rum(vec2(atan(q.x, q.z) * 9.0, q.y * 2.0 + TIME * 0.5))) * smoothstep(0.1, -0.7, q.y);
	c = mix(c, vec3(0.12, 0.0, 0.004), cola * 0.8);
	if (rum3(q * 11.0) > c_e * 1.1) { discard; }
	ALBEDO = c;
	ALPHA = 0.88 * smoothstep(0.0, 0.18, nv);
}

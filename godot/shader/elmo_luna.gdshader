shader_type spatial;
// La luna rossa dietro la testa del Mietitore (elmi.gd): una falce di pietra lunare, col filo che arde e il sangue che le cola addosso. Dondola piano, come appesa.
render_mode shadows_disabled, cull_disabled;
#include "res://shader/comune.gdshaderinc"

instance uniform vec4 colore : source_color = vec4(1.0, 0.1, 0.04, 1.0);
instance uniform vec4 stato = vec4(0.0);
varying vec3 v_q;

void vertex() {
	float a = 0.07 * sin(stato.x * 0.8) - 0.30 * stato.y;
	v_q = VERTEX;
	VERTEX.xy = vec2(VERTEX.x * cos(a) - VERTEX.y * sin(a), VERTEX.x * sin(a) + VERTEX.y * cos(a));
	NORMAL.xy = vec2(NORMAL.x * cos(a) - NORMAL.y * sin(a), NORMAL.x * sin(a) + NORMAL.y * cos(a));
}

void fragment() {
	float nv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), t = stato.x, dal_filo = UV.y;
	float mari = fbm3(v_q * 7.0 + 3.0), crateri = smoothstep(0.60, 0.70, rum3(v_q * 26.0));
	float cola = smoothstep(0.52, 0.70, rum(vec2(v_q.x * 34.0, v_q.y * 2.6 + t * 0.16)));
	vec3 c = colore.rgb;
	ALBEDO = mix(vec3(0.16, 0.030, 0.026), vec3(0.50, 0.15, 0.115), smoothstep(0.32, 0.68, mari)) * (1.0 - 0.45 * crateri) * mix(1.0, 0.28, cola * 0.8);
	ROUGHNESS = mix(0.92, 0.22, cola);
	SPECULAR = 0.35;
	float filo = smoothstep(0.30, 0.0, dal_filo);
	EMISSION = c * (0.10 + 0.22 * smoothstep(0.40, 0.65, mari)) + c * filo * (1.3 + 0.5 * sin(t * 2.2 + UV.x * 6.0) + 1.6 * stato.y) + c * pow(1.0 - nv, 2.2) * 0.45;
}

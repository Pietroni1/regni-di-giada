shader_type spatial;
// La luna rossa dietro la testa del Mietitore (elmi.gd): una falce di pietra vecchia color ruggine, coi crateri, il sangue secco che le è colato addosso e la brace solo sul filo di dentro e in
// qualche crepa. Dondola piano, come appesa. (Passando dal traduttore era un'insegna al neon a quadri.)
render_mode diffuse_lambert, specular_disabled, shadows_disabled, cull_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

global uniform float notte;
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
	float t = stato.x, dal_filo = UV.y;
	vec4 k = texture(scolpite, vec3(v_q.xy * 1.9 / LATO + 0.31, float(PIETRA)));
	float mari = pn_rr(v_q.xy * 5.5 + 3.0) * 0.65 + pn_rr(v_q.xy * 13.0) * 0.35;
	// i crateri: una conca scura con l'orlo chiaro da una parte sola
	vec2 u = v_q.xy * 6.4 + 1.7, c = floor(u), d = fract(u) - 0.5 - (vec2(pn_hh(c), pn_hh(c + 7.0)) - 0.5) * 0.45;
	float raggio = 0.10 + 0.22 * pn_hh(c + 3.0), dentro = length(d) / raggio, conca = step(0.38, pn_hh(c + 11.0)) * step(dentro, 1.0), orlo = conca * smoothstep(0.70, 0.95, dentro) * step(0.0, d.x - d.y);
	float cola = smoothstep(0.50, 0.62, pn_rr(vec2(v_q.x * 30.0, v_q.y * 2.2)));
	vec3 pietra = mix(vec3(0.052, 0.021, 0.016), vec3(0.175, 0.066, 0.044), smoothstep(0.34, 0.62, mari));
	float tono = clamp(0.40 + (k.r - 0.40) * 1.25 - 0.20 * conca + 0.42 * orlo, 0.0, 1.0);
	vec3 base = rampa(mix(pietra, vec3(0.060, 0.004, 0.005), cola * 0.75), tono);
	// la brace: un filo sbeccato lungo il taglio, che respira a tratti; qualche crepa che ci arriva
	float filo = smoothstep(0.20 + 0.16 * pn_r(UV.x * 23.0), 0.02, dal_filo), crepa = step(0.60, k.g) * smoothstep(0.75, 0.15, dal_filo);
	float arde = clamp(filo * (0.44 + 0.46 * smoothstep(0.30, 0.70, pn_r(UV.x * 7.0 - t * 0.9))) + 0.30 * crepa * (0.6 + 0.4 * sin(t * 1.9 + UV.x * 9.0)) + 0.30 * stato.y * max(filo, crepa), 0.0, 1.0);
	ALBEDO = base;
	EMISSION = base * mix(0.10, 0.26, notte) + pn_brace(colore.rgb, arde) * smoothstep(0.14, 0.26, arde);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

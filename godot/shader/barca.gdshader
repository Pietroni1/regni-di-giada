shader_type spatial;
// Lo scafo del Traghettatore (vie_ossa.gd, Barca): tavole incatramate, sconnesse, coi chiodi; fra una e l'altra si vede la brace delle anime che porta. UV in metri: x lungo la barca, y di traverso.
// (Era un guscio di vetro verde.)
render_mode cull_back, diffuse_burley, specular_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.26, 0.60, 0.36);

void fragment() {
	float fila = floor(UV.y / 0.30), dentro = fract(UV.y / 0.30), storto = (pn_r(UV.x * 1.3 + fila * 9.0) - 0.5) * 0.16;
	dentro += storto;
	float testa = UV.x + pn_h(fila + 3.0) * 5.0, asse = floor(testa / 2.6), capo = abs(fract(testa / 2.6) - 0.5) * 2.6;
	float vena = pn_rr(vec2(UV.x * 3.0 + fila * 5.0, UV.y * 46.0)) * 0.6 + pn_rr(vec2(UV.x * 9.0, UV.y * 110.0)) * 0.4;
	float tono = floor(clamp(0.30 + 0.34 * pn_h(fila * 3.0 + asse) + (vena - 0.5) * 0.95, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
	vec3 legno = mix(vec3(0.016, 0.012, 0.010), vec3(0.200, 0.150, 0.105), tono);
	float fessura = max(smoothstep(0.10, 0.03, dentro) + smoothstep(0.93, 0.99, dentro), smoothstep(1.27, 1.295, capo));
	float chiodo = 1.0 - smoothstep(0.018, 0.028, length(vec2(capo - 1.20, (abs(dentro - 0.5) - 0.28) * 0.30)));
	legno = mix(legno, vec3(0.16, 0.075, 0.035), chiodo);
	ALBEDO = legno * (1.0 - 0.9 * fessura);
	// la brace respira da prua a poppa
	float fiato = smoothstep(0.46, 0.72, pn_rr(vec2(UV.x * 0.9 - TIME * 1.1, fila * 0.7 + TIME * 0.3)));
	EMISSION = pn_brace(colore, 0.34 + 0.50 * fiato) * fessura * (0.25 + 0.75 * fiato);
	ROUGHNESS = 1.0;
}

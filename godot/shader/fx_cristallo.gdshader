shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Scheggia di roccia nera con la brace dentro (Tecniche.cristallo): facce piane che prendono la luce ognuna a suo modo, gli spigoli roventi, le vene accese verso la punta.
// Piena, non velata: di giorno e controluce resta un oggetto. `fase` 0-1 come gli altri effetti: in fondo si sbriciola. (Era un cristallo azzurro lucido, da gioielleria.)
// Le mesh sono coni a `lati` facce lungo Y (Forme.cil).
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.45, 0.65, 1.0);
uniform float forza = 1.5;
uniform float lati = 6.0;
uniform float lungo = 1.0;
uniform float fase = 0.0;
varying vec3 q;

float caso(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.5);
}

void vertex() {
	q = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	n = n.z < 0.0 ? -n : n;
	float ang = atan(q.x, q.z) / TAU * lati;
	float a_filo = abs(fract(ang) - 0.5) * 2.0;                 // 1 sugli spigoli, 0 in mezzo alla faccia
	float filo = smoothstep(0.80, 0.97, a_filo);
	float quale = caso(vec3(floor(ang), sign(q.y), 3.0));       // ogni faccia ha un tono suo
	float luce = max(dot(n, normalize(vec3(-0.35, 0.8, 0.45))), 0.0);
	float grana = pn_rr(vec2(ang * 3.0, q.y * 9.0 / max(lungo, 0.2))), vena = 1.0 - smoothstep(0.02, 0.09, abs(pn_rr(vec2(ang * 2.0 + 7.0, q.y * 6.0 / max(lungo, 0.2))) - 0.5));
	float scotta = max(filo * (0.62 + 0.45 * grana), vena * 0.80 * smoothstep(-0.25, 0.45, q.y / max(lungo, 0.2)));
	vec3 pietra = mix(vec3(0.020, 0.017, 0.016), vec3(0.150, 0.130, 0.115), luce * 0.75 + 0.35 * quale) * (0.70 + 0.5 * grana);
	vec3 c = mix(pietra, pn_brace(colore, 0.30 + 0.66 * scotta), smoothstep(0.25, 0.45, scotta));
	float via = smoothstep(0.86, 1.0, fase);
	if (via > 0.0 && caso(q * 26.0 / max(lungo, 0.2) + 7.0) < via) {
		discard;
	}
	ALBEDO = c * min(forza, 1.15);
}

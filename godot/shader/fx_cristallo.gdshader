shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Cristallo di luce (dardi del Mistico): facce piane che prendono la luce ognuna a suo modo, spigoli accesi, un cuore chiaro verso la punta.
// Pieno, non velato: di giorno e controluce resta un oggetto. `fase` 0-1 come gli altri effetti: in fondo si sbriciola.
// Le mesh sono coni a `lati` facce lungo Y (Forme.cil).
uniform vec3 colore : source_color = vec3(0.45, 0.65, 1.0);
uniform vec3 cuore : source_color = vec3(1.0, 0.95, 0.85);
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
	float lampo = pow(max(dot(reflect(-VIEW, n), normalize(vec3(0.3, 0.75, 0.55))), 0.0), 18.0);
	float dentro = 1.0 - a_filo;
	vec3 c = colore * (0.28 + 0.62 * luce + 0.28 * quale);
	c = mix(c, colore * 1.25 + cuore * 0.15, dentro * 0.35);
	c += cuore * (filo * 0.75 + lampo * 1.1);
	float via = smoothstep(0.86, 1.0, fase);
	if (via > 0.0 && caso(q * 26.0 / max(lungo, 0.2) + 7.0) < via) {
		discard;
	}
	ALBEDO = c * forza;
}

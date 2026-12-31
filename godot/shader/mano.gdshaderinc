// L'impronta di una mano, vista da sopra: il palmo e cinque dita. Le misure sono quelle di MANO in shared/incursioni.js (chi ne tocca una le tocca tutte: regole del server, incursione.gd e qui).
// p: x di traverso, y verso le punte. Rende la distanza dal bordo, negativa dentro.
float mano_dito(vec2 p, vec2 a, vec2 b, float r) { vec2 v = b - a; return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0)) - r; }
float mano(vec2 p) {
	float d = (length((p - vec2(0.0, -0.02)) / vec2(0.46, 0.50)) - 1.0) * 0.46;
	d = min(d, mano_dito(p, vec2(-0.30, 0.30), vec2(-0.42, 0.98), 0.115));
	d = min(d, mano_dito(p, vec2(-0.09, 0.36), vec2(-0.10, 1.12), 0.120));
	d = min(d, mano_dito(p, vec2(0.13, 0.34), vec2(0.20, 1.04), 0.115));
	d = min(d, mano_dito(p, vec2(0.33, 0.24), vec2(0.47, 0.80), 0.100));
	return min(d, mano_dito(p, vec2(-0.36, -0.10), vec2(-0.82, 0.28), 0.130));
}
// Quanto colore resta dove la mano ha premuto (0…1): pieno sui cuscinetti, vuoto nelle pieghe del palmo e fra una falange e l'altra, a granelli verso l'orlo. `grana`: un rumore 0…1.
float mano_timbro(vec2 p, float grana) {
	float d = mano(p), pieno = smoothstep(0.012, -0.035, d);
	if (pieno <= 0.0) return 0.0;
	float solchi = min(abs(length(p - vec2(-0.62, 0.52)) - 0.62), min(abs(length(p - vec2(0.05, 1.05)) - 0.95), abs(length(p - vec2(-0.72, -0.18)) - 0.52)));          // le linee del palmo
	float palmo = step(p.y, 0.40) * step(-0.50, p.x);
	float falangi = min(abs(p.y - 0.60 + 0.12 * abs(p.x)), abs(p.y - 0.83 + 0.16 * abs(p.x)));
	pieno *= 1.0 - palmo * smoothstep(0.032, 0.010, solchi) * 0.95;
	pieno *= 1.0 - step(0.44, p.y) * smoothstep(0.030, 0.012, falangi) * 0.85;
	return pieno * step(0.20 + 0.34 * smoothstep(-0.10, 0.0, d), grana + 0.12);
}

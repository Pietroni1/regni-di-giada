// La città che il Re del Miraggio vede ancora: intera, capovolta sopra quella che gli resta in testa (capi.gd, tools/effetti/capo_re.py `citta_intera`).
// L'aria calda la fa tremare a fasce orizzontali, tanto più quanto è lontana dalla sua città vera.
varying vec3 pc;                                                      // il punto nella scultura: y da 2,30 (il piede delle mura) a 3,06 (la guglia)
varying vec2 chi;

vec3 trema(vec3 p) {
	float via = smoothstep(3.06, 2.40, p.y);
	float a = sin(p.y * 61.0 + TIME * 2.3) + 0.7 * sin(p.y * 97.0 - TIME * 3.1) + 0.8 * sin(p.y * 23.0 + TIME * 1.1);
	return vec3(a, 0.0, 0.6 * a) * 0.0060 * via;
}

// Quanto si vede: piena nel mezzo, si scioglie verso il piede (che è in alto) e a strisce che scorrono.
float resta(vec3 p) {
	float strisce = 0.5 + 0.5 * sin(p.y * 74.0 - TIME * 0.9 + 2.0 * sin(p.y * 19.0 + TIME * 0.5));
	return smoothstep(2.33, 2.62, p.y + 0.09 * strisce) * (0.72 + 0.28 * strisce) * (0.86 + 0.14 * sin(TIME * 0.8));
}

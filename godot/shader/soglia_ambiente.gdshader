shader_type sky;
// La luce d'ambiente della soglia: non si vede (il cielo vero è la cupola soglia_cielo), serve a illuminare e a riflettersi
// sulle figure come le luci di un fotografo: una grande finestra fredda alle spalle (la luna), una calda e morbida dalla
// parte della visuale (i bracieri), il lago scuro sotto. Non usa TIME: si calcola una volta sola.
uniform float luna = 1.0;
uniform float calda = 1.0;

void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(vec3(0.070, 0.085, 0.200), vec3(0.055, 0.075, 0.230), smoothstep(-0.2, 0.8, d.y));
	c = mix(vec3(0.030, 0.038, 0.095), c, smoothstep(-0.55, 0.05, d.y));
	c += vec3(0.62, 0.80, 1.20) * pow(max(dot(d, normalize(vec3(0.0, 0.30, -1.0))), 0.0), 7.0) * 1.9 * luna;
	c += vec3(0.26, 0.36, 0.78) * pow(max(dot(d, normalize(vec3(0.85, 0.40, -0.35))), 0.0), 5.0) * 0.55 * luna;
	c += vec3(0.26, 0.36, 0.78) * pow(max(dot(d, normalize(vec3(-0.85, 0.40, -0.35))), 0.0), 5.0) * 0.55 * luna;
	c += vec3(1.15, 0.78, 0.50) * pow(max(dot(d, normalize(vec3(-0.45, 0.32, 0.83))), 0.0), 4.0) * 0.62 * calda;
	c += vec3(1.10, 0.52, 0.22) * pow(max(dot(d, normalize(vec3(0.95, -0.05, 0.25))), 0.0), 10.0) * 0.75 * calda;
	c += vec3(1.10, 0.52, 0.22) * pow(max(dot(d, normalize(vec3(-0.95, -0.05, 0.25))), 0.0), 10.0) * 0.75 * calda;
	COLOR = c;
}

// I monti in fondo al cielo antico, e la città morta che sta oltre, dipinti (tools/antico/monti.py): un paesaggio vero guardato dal centro, non sagome ritagliate. Il foglio dice quanta luce prende
// ogni punto col sole da una parte e dall'altra, che cosa lo copre e quanto è lontano; la tinta, l'ora e l'aria le mette qui il cielo di quel posto. Lo include cielo.gdshaderinc, se c'è NUBI_ANTICHE.
uniform sampler2DArray monti_falda : filter_nearest, repeat_enable;
uniform vec3 aria_monti = vec3(0.05);          // l'aria davanti ai monti veri di quel posto: la foschia più il chiarore della nebbia (Tenebra._aria_dei_monti), già lineare
uniform float foschia_chiara = 1.0;            // quanto è più chiara quella che vela il cielo: di notte, col tempo brutto, i banchi bassi hanno un chiarore loro
// la pietra e ciò che le sta sopra, forma per forma: pilastri (bosco), tavolati (strato chiaro), creste (cenere), innevati (neve)
const vec3 MO_PIETRA[4] = { vec3(0.130, 0.104, 0.080), vec3(0.250, 0.085, 0.040), vec3(0.052, 0.045, 0.048), vec3(0.072, 0.072, 0.070) };
const vec3 MO_COPERTA[4] = { vec3(0.030, 0.040, 0.016), vec3(0.330, 0.170, 0.090), vec3(0.100, 0.092, 0.097), vec3(0.380, 0.395, 0.410) };

// un punto di quel paesaggio: la luce del sole o della luna di adesso, e l'aria in mezzo. È la stessa aria che vela i monti veri che gli stanno davanti (chiara come il cielo, erano ritagli illuminati
// dietro a un mondo scuro): cresce con la strada e ristagna nelle valli
vec3 di_lontano(vec4 m, vec3 tinta, vec3 acceso, float gradi, vec2 g, vec3 aria, float quanta_aria) {
	float r = 1100.0 * pow(14.5454, (m.a * 255.0 - 1.0) / 254.0), quota = tan(radians(gradi)) * r + 80.0;          // quanto è lontano e quanto è in alto, in metri
	float notte_qui = step(0.5, astro_forza);
	vec2 verso = normalize(mix(sole_dir, astro_dir, notte_qui).xz + 1e-4);
	float luce = mix(m.r * m.r, m.g * m.g, smoothstep(-0.65, 0.65, dot(verso, vec2(-g.y, g.x)))) * mix(1.0, 0.42, smoothstep(0.1, 0.95, dot(verso, g)));          // controluce sono più scuri
	luce = mix(luce, 0.16, 0.7 * coperto);
	vec3 calda = sole_col * mix(vec3(1.0), basso / max(max(basso.r, basso.g), max(basso.b, 0.01)), 0.45);
	vec3 lume = mix(mix(calda * 2.6 * sole_forza, orizzonte * 3.0, orizzonte_forza * 0.6), astro * 0.55, notte_qui) * (1.0 - 0.5 * coperto);
	float velo = mix(0.50, 0.84, clamp(log(r / 1500.0) / 2.3, 0.0, 1.0));
	velo = max(velo, smoothstep(1300.0, 4200.0, r) * 0.95 * exp(-max(quota, 0.0) / (70.0 + 0.030 * r)));
	velo = max(velo, smoothstep(1.3, -0.9, gradi));          // sotto l'orizzonte c'è solo pianura persa nella foschia
	vec3 c = tinta * (lume * luce + aria_monti * 0.8 + vec3(0.8, 0.86, 1.0) * lampo * luce * 2.0);
	velo *= quanta_aria;
	return mix(c, mix(aria_monti, aria, 0.16 + 0.16 * notte_qui + 0.20 * smoothstep(3000.0, 15000.0, r)), velo) + acceso * (1.0 - velo);          // (di notte un po' più del cielo: la foschia ha un filo di verde)
}

vec3 monti_dipinti(vec3 d, vec3 col, vec3 aria) {
	float gradi = degrees(asin(clamp(d.y, -1.0, 1.0)));
	if (gradi > 23.9) return col;
	vec2 g = normalize(d.xz + 1e-5);
	float giro = atan(g.y, g.x) / 6.2831853 + 0.5;
	vec4 m = vec4(0.0);
	if (monti > 0.01) {
		int f = int(monti_forma + 0.5);
		m = textureLod(monti_falda, vec3(giro, clamp((19.6 - gradi / monti) / 25.6, 0.004, 0.996), float(f)), 0.0);
		if (m.a > 0.002) col = di_lontano(m, mix(MO_PIETRA[f], MO_COPERTA[f], m.b), vec3(0.0), gradi / monti, g, aria, 1.0);
	}
	if (guglie_forza > 0.01) {
		float alzata = monti > 0.01 ? 1.5 : 4.5, su = gradi - alzata;          // sta su un'altura: nei regni, dietro ai monti veri, che sono più alti, spunta solo la cima
		vec4 c = textureLod(monti_falda, vec3(giro, clamp((19.6 - su) / 25.6, 0.004, 0.996), 4.0), 0.0);
		if (c.a > 0.002 && (m.a < 0.002 || c.a < m.a))          // qualche finestra, di notte, è ancora accesa
			col = mix(col, di_lontano(c, vec3(0.085, 0.076, 0.078), vec3(1.0, 0.40, 0.10) * c.b * astro_forza * 1.3, gradi, g, aria, 0.72), min(guglie_forza * 1.4, 1.0) * smoothstep(0.0, 2.2, su));
	}
	return col;
}

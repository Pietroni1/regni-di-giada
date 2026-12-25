shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// La bocca della montagna nella Forgia: un'apertura sul giorno. Il pannello è piatto, ma quello che ci si vede sta lontano:
// cielo, tre file di monti nella foschia e la neve della soglia si leggono dalla direzione dello sguardo, come da una finestra.

uniform float forza = 1.15;
varying vec3 mondo;

float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }

float onda(float x) {
	float i = floor(x), f = fract(x);
	return mix(h11(i), h11(i + 1.0), f * f * (3.0 - 2.0 * f));
}

// profilo di una fila di monti: punte rotte in punte più piccole
float cresta(float x) {
	return abs(onda(x) - 0.5) * 1.1 + abs(onda(x * 2.3 + 7.0) - 0.5) * 0.5 + onda(x * 7.0 + 3.0) * 0.10 + onda(x * 19.0) * 0.03;
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(mondo - CAMERA_POSITION_WORLD);
	float az = atan(d.x, -d.z);
	float el = d.y / max(length(d.xz), 0.05) + 0.10;                 // l'orizzonte un po' sotto gli occhi: si guarda dall'alto
	vec3 c = mix(vec3(1.0, 0.86, 0.68), vec3(0.36, 0.57, 0.92), smoothstep(-0.02, 0.62, el));
	float nubi = smoothstep(0.52, 0.86, onda(az * 3.0 + el * 9.0 + TIME * 0.01) * 0.6 + onda(az * 9.0 - el * 14.0) * 0.4);
	c = mix(c, vec3(1.0, 0.95, 0.90), nubi * 0.55 * smoothstep(0.05, 0.4, el));
	vec3 tinta[3] = vec3[3](vec3(0.66, 0.74, 0.92), vec3(0.44, 0.53, 0.76), vec3(0.22, 0.28, 0.46));
	for (int i = 0; i < 3; i++) {
		float q = float(i);
		float alto = 0.27 - q * 0.09 + (cresta(az * (2.6 + q * 1.3) + q * 31.0) - 0.35) * (0.42 - q * 0.07);
		float m = smoothstep(alto + 0.004, alto - 0.004, el);
		vec3 roccia = tinta[i];
		// la neve sulle cime, più larga dove il fianco guarda il sole
		float luce = onda(az * 22.0 + el * 30.0 + q * 5.0);
		roccia = mix(roccia, vec3(0.96, 0.95, 0.98), smoothstep(alto - 0.13, alto - 0.02, el + luce * 0.06) * (0.85 - q * 0.22));
		roccia = mix(roccia, vec3(0.95, 0.86, 0.78), smoothstep(0.16, -0.12, el) * (0.55 - q * 0.12));     // la foschia a valle
		c = mix(c, roccia, m);
	}
	// la neve calpestata davanti alla soglia
	float suolo = smoothstep(-0.10, -0.16, el + onda(az * 5.0) * 0.03);
	c = mix(c, mix(vec3(0.80, 0.86, 0.98), vec3(0.62, 0.70, 0.90), onda(az * 11.0 + el * 26.0)), suolo);
	ALBEDO = c * c * forza;
}

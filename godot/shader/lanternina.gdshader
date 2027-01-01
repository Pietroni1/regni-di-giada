shader_type spatial;
// La carta delle lanterne che galleggiano sul Lago (lago.gd, `_ninfee`): gialla di vecchiaia, macchiata d'acqua in basso, con un cerchio d'inchiostro su quasi ogni faccia. Di notte si vede la candela
// dietro: calda in basso nel mezzo, e la carta attorno resta scura. Col solo `lume.gdshader` era un cubo di un colore, crema di giorno e bianco di notte.
render_mode diffuse_burley;
uniform vec3 colore : source_color = vec3(1.0, 0.72, 0.36);
uniform float acceso = 1.7;
global uniform float notte;
varying float chi;

void vertex() {
	vec2 dove = floor(MODEL_MATRIX[3].xz * 0.7);
	chi = fract(sin(dot(dove, vec2(12.99, 78.23))) * 43758.5);
}

float grana(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.23)), dot(i + vec2(1.0, 0.0), vec2(12.99, 78.23)), dot(i + vec2(0.0, 1.0), vec2(12.99, 78.23)), dot(i + vec2(1.0), vec2(12.99, 78.23)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	// quattro facce: `u` da un angolo all'altro, `v` da cima a fondo
	float giro = UV.x * 4.0, faccia = floor(giro), u = fract(giro) - 0.5, v = clamp(UV.y * 2.0, 0.0, 1.0);
	float fibra = grana(vec2(giro * 7.0 + chi * 30.0, v * 5.0 + faccia * 7.0)), macchia = grana(vec2(giro * 1.9 + chi * 11.0, v * 2.2));
	// la carta: più scura agli angoli, dove è incollata alle stecche, e in basso, dove beve
	vec3 carta = mix(vec3(0.250, 0.165, 0.080), vec3(0.480, 0.365, 0.205), clamp(0.15 + 0.75 * fibra + 0.25 * macchia, 0.0, 1.0));
	carta *= 1.0 - 0.45 * smoothstep(0.34, 0.50, abs(u));
	carta = mix(carta, carta * vec3(0.48, 0.42, 0.36), smoothstep(0.66, 0.95, v + 0.25 * (macchia - 0.5)));
	// un cerchio tirato in un colpo solo, che non si chiude, e la goccia che ne è scesa (una pennellata dritta con un tratto di traverso, da lontano, era una croce)
	vec2 dal = vec2(u + 0.01, (v - 0.44) * 1.15);
	float raggio = length(dal), giro_suo = atan(dal.y, dal.x) / 6.2831853 + 0.5, da = fract(giro_suo + 0.17 + 0.25 * fract(chi * 5.0 + faccia * 0.21));
	float segno = step(abs(raggio - 0.215 - 0.02 * da), (0.030 + 0.055 * da) * (0.55 + 0.7 * fibra)) * step(0.10, da);
	segno += step(abs(u - 0.16 + 0.10 * fract(chi * 3.0 + faccia * 0.4)), 0.022 + 0.02 * fibra) * step(0.58, v) * step(v, 0.70 + 0.16 * fract(chi * 9.0 + faccia * 0.6));
	segno = min(segno, 1.0) * step(0.25, fract(chi * 7.0 + faccia * 0.37));          // (una faccia su quattro è rimasta bianca)
	carta = mix(carta, vec3(0.022, 0.014, 0.010), segno * 0.85);
	float n = smoothstep(0.2, 0.7, notte), trema = 1.0 + 0.10 * sin(TIME * 4.3 + chi * 40.0) * sin(TIME * 1.7 + chi * 70.0);
	float candela = exp(-(u * u * 11.0 + (v - 0.68) * (v - 0.68) * 5.5));
	ALBEDO = carta * mix(1.0, 0.55, n);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = colore * (carta * 2.1 + 0.03) * mix(0.03, acceso * trema, n) * (0.16 + 1.10 * candela);
}

shader_type spatial;
// Le lanterne di carta che tengono il segno degli oggetti caduti: la forma dice la rarità (bariletto, tonda, zucca doppia, loto), il colore lo ripete. UV.x: 0 il corpo, 1 il filo (alto uno: lo tende
// lo shader), 2 la nappa; UV.y: quanto è in alto. Colori dei vertici: R la carta più chiara verso la fiamma, B la stecca, G = 0 l'ottone, A = 0 il filo e la nappa.
render_mode cull_disabled, shadows_disabled;
instance uniform vec4 colore : source_color = vec4(1.0, 0.6, 0.2, 1.0);
instance uniform vec4 stato = vec4(1.0, 1.0, 0.0, 1.0);          // x: filo teso (m) · y: quanto è aperta (0 piegata, 1 aperta) · z: la sua fase · w: la fiamma
global uniform float notte;
varying vec4 dati;

void vertex() {
	dati = COLOR;
	vec3 p = VERTEX;
	if (UV.x > 0.5 && UV.x < 1.5) {
		p.y *= stato.x;
		// mai più sottile di un punto e mezzo dello schermo: da lontano si spezzava in trattini
		float punto = 2.0 * length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
		p.xz *= max(1.0, 0.85 * punto / 0.0052);
	} else {
		float a = TIME * 0.30 + stato.z * 6.283, s = sin(a), c = cos(a);
		p.xz = mat2(vec2(c, -s), vec2(s, c)) * p.xz;
		NORMAL.xz = mat2(vec2(c, -s), vec2(s, c)) * NORMAL.xz;
		p.xz *= mix(0.42, 1.0, stato.y);
		p.y = p.y * mix(UV.x > 1.5 ? 0.5 : 0.10, 1.0, stato.y) + stato.x;
	}
	float q = p.y / max(stato.x, 0.35);                          // il filo è legato in basso: più su, più dondola
	p.xz += vec2(sin(TIME * 0.93 + stato.z * 17.0), cos(TIME * 0.71 + stato.z * 29.0)) * 0.040 * stato.x * q * q;
	VERTEX = p;
}

void fragment() {
	float guarda = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fiamma = stato.w * (0.90 + 0.10 * sin(TIME * 7.3 + stato.z * 40.0) * sin(TIME * 3.1 + stato.z * 11.0));
	float nucleo = exp(-pow((UV.y - 0.36) * 2.6, 2.0)) * mix(0.22, 1.0, pow(guarda, 1.7));
	vec3 carta = mix(vec3(0.86, 0.80, 0.70), colore.rgb, 0.90);
	float stecca = smoothstep(0.45, 0.9, dati.b);
	ALBEDO = carta * (0.35 + 0.5 * dati.r) * (1.0 - 0.45 * stecca);
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
	// la fiamma sta in mezzo, un po' in basso: lì la carta è chiara e calda, agli orli resta il colore pieno
	vec3 luce = colore.rgb * (0.16 + 0.95 * nucleo) + (colore.rgb * 0.75 + vec3(0.16, 0.11, 0.05)) * nucleo * nucleo * mix(0.5, 1.1, notte);
	EMISSION = luce * dati.r * fiamma * (1.0 - 0.72 * stecca) * mix(0.46, 1.0, notte);
	if (dati.g < 0.5) {
		ALBEDO = vec3(0.62, 0.42, 0.16); METALLIC = 0.75; ROUGHNESS = 0.38; EMISSION = vec3(0.30, 0.17, 0.05) * (0.25 + 0.5 * fiamma) + colore.rgb * 0.10 * fiamma;
	}
	if (dati.a < 0.5) {
		ALBEDO = colore.rgb * 0.7; EMISSION = colore.rgb * 0.34 * mix(0.6, 1.0, fiamma);
	}
}

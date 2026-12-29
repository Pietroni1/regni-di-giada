shader_type canvas_item;
// La passata finale dello stile antico. `modo` 1: immagine nitida, colori portati verso le terre (il rosso della lacca, il fuoco e la magia restano accesi), ombre che si chiudono, bordi scuri.
// `modo` 2: com'era davvero nel 1997, poche righe e i 256 colori della tavolozza (texture/antico/cubo.png: per ogni tono il più vicino, 32 x 32 x 32).
uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D cubo : filter_nearest, repeat_disable;
uniform float modo = 1.0;
uniform float righe = 400.0;
uniform float gamma = 0.94;
uniform float colore_antico = 0.92;
uniform vec3 terra : source_color = vec3(1.0, 1.0, 1.0);      // la tinta del posto (Antico.TINTE)
uniform float quanta_terra = 0.0;
uniform float bordi_antichi = 0.35;

void fragment() {
	vec2 uv = SCREEN_UV;
	if (modo > 1.5) {
		vec2 g = vec2(floor(righe / SCREEN_PIXEL_SIZE.x * SCREEN_PIXEL_SIZE.y), righe);
		uv = (floor(uv * g) + 0.5) / g;
	}
	vec3 c = texture(schermo, uv).rgb;
	c = pow(max(c, vec3(0.0)), vec3(gamma));
	float l = dot(c, vec3(0.30, 0.59, 0.11)), mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
	float sat = mx > 0.001 ? (mx - mn) / mx : 0.0;
	// verdi, azzurri e viola di cose non accese scendono verso la terra; rossi, ori e tutto ciò che fa luce restano loro
	float freddo = smoothstep(0.02, 0.30, max(c.g, c.b) - c.r + 0.10 * sat);
	float acceso = smoothstep(0.55, 0.85, mx) * smoothstep(0.35, 0.65, sat);
	float via = quanta_terra * mix(0.30, 0.62, freddo) * (1.0 - acceso);
	c = mix(c, vec3(l) * terra * 1.04, via);
	l = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(vec3(l), c, colore_antico);
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - bordi_antichi * smoothstep(0.35, 1.05, dot(q, q) * 2.2);
	if (modo > 1.5) {
		ivec3 i = ivec3(clamp(c, 0.0, 1.0) * 31.0 + 0.5);
		c = texelFetch(cubo, ivec2(i.r + i.b * 32, i.g), 0).rgb;
	}
	COLOR = vec4(c, 1.0);
}

shader_type canvas_item;
// La passata finale delle schermate prima del gioco (accesso, scelta, creazione) nello stile antico: prende il posto di soglia_passata.gdshader. La notte azzurra diventa sangue: tutto ciò
// che pende verso il blu scende su una scala sola, dal nero al rosso all'osso; pelle, fuoco, ori e stoffe calde restano loro. Pochi toni, e l'immagine ferma su punti doppi.
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform float colore = 1.1;
uniform float bordi = 0.5;

vec3 scala(float l) {
	vec3 a = vec3(0.010, 0.005, 0.005), b = vec3(0.150, 0.026, 0.018), c = vec3(0.480, 0.105, 0.050), d = vec3(0.840, 0.330, 0.150), e = vec3(0.985, 0.800, 0.560);
	return l < 0.22 ? mix(a, b, l / 0.22) : l < 0.50 ? mix(b, c, (l - 0.22) / 0.28) : l < 0.80 ? mix(c, d, (l - 0.50) / 0.30) : mix(d, e, clamp((l - 0.80) / 0.20, 0.0, 1.0));
}

float retino(vec2 p) {
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	ivec2 i = ivec2(mod(p, 4.0));
	return (float(m[i.x + i.y * 4]) + 0.5) / 16.0 - 0.5;
}

void fragment() {
	vec2 g = floor(1.0 / SCREEN_PIXEL_SIZE * 0.5), i = floor(SCREEN_UV * g);
	vec3 c = texture(schermo, (i + 0.5) / g).rgb;
	float l = dot(c, vec3(0.30, 0.59, 0.11)), mx = max(c.r, max(c.g, c.b));
	float freddo = smoothstep(-0.04, 0.12, (max(c.b, c.g * 0.92) - c.r) / max(mx, 0.08));
	// ciò che è verde acceso (le vesti del Drago) si spegne ma resta verde
	float verde = smoothstep(0.10, 0.30, (c.g - max(c.r, c.b)) / max(mx, 0.08));
	vec3 sangue = scala(clamp(l * 1.06 - 0.02, 0.0, 1.0)), col = mix(c, mix(sangue, mix(vec3(l), c, 0.45) * vec3(0.95, 0.90, 0.60), verde), freddo);
	col = mix(vec3(dot(col, vec3(0.30, 0.59, 0.11))), col, colore);
	col = clamp((col - 0.30) * 1.10 + 0.29, 0.0, 1.0);
	float t = max(sqrt(max(col.r, max(col.g, col.b))), 0.004), s = floor(t * 30.0 + retino(i) * 0.7 + 0.5) / 30.0;
	col *= (s * s) / (t * t);
	vec2 q = SCREEN_UV - 0.5;
	col *= 1.0 - bordi * smoothstep(0.35, 1.0, dot(q, q) * 2.2);
	COLOR = vec4(col, 1.0);
}

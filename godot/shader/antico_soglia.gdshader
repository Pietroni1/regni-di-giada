shader_type canvas_item;
render_mode blend_disabled;
// La passata finale delle schermate prima del gioco (accesso, scelta, creazione) nello stile antico: prende il posto di soglia_passata.gdshader. La notte azzurra diventa sangue: tutto ciò
// che pende verso il blu scende su una scala sola, dal nero al rosso all'osso; pelle, fuoco, ori e stoffe calde restano loro. Immagine nitida, come in gioco: i punti doppi e la
// retinatura dei primi giorni sono stati tolti (1 gennaio). La stendono anche i ritratti nei riquadri (ritratti.gd), che hanno lo sfondo vuoto: perciò l'alfa resta quella che c'era.
uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform float colore = 1.06;
uniform float bordi = 0.5;

vec3 scala(float l) {
	vec3 a = vec3(0.010, 0.005, 0.005), b = vec3(0.140, 0.027, 0.018), c = vec3(0.430, 0.105, 0.052), d = vec3(0.780, 0.360, 0.180), e = vec3(0.960, 0.790, 0.560);
	return l < 0.22 ? mix(a, b, l / 0.22) : l < 0.50 ? mix(b, c, (l - 0.22) / 0.28) : l < 0.78 ? mix(c, d, (l - 0.50) / 0.28) : mix(d, e, clamp((l - 0.78) / 0.22, 0.0, 1.0));
}

void fragment() {
	vec4 sotto = texture(schermo, SCREEN_UV);
	vec3 c = sotto.rgb;
	float l = dot(c, vec3(0.30, 0.59, 0.11)), mx = max(c.r, max(c.g, c.b));
	float freddo = smoothstep(-0.12, 0.14, (max(c.b, c.g * 0.92) - c.r) / max(mx, 0.08));
	// ciò che è verde acceso (le vesti del Drago) si spegne ma resta verde
	float verde = smoothstep(0.10, 0.30, (c.g - max(c.r, c.b)) / max(mx, 0.08));
	// dove l'alone di un fuoco si somma alla notte azzurra viene lilla: si dividono i due, l'azzurro scende nel sangue e il fuoco resta fuoco
	float lilla = smoothstep(0.010, 0.085, (min(c.r, c.b) - c.g) / max(mx, 0.08));
	float k = max((c.b - 0.12 * c.r) / 0.964, 0.0);
	vec3 diviso = max(c - k * vec3(0.30, 0.42, 1.0), vec3(0.0)) * vec3(1.05, 0.92, 0.80) + scala(k * 0.46);
	vec3 sangue = scala(clamp(l * 1.02 - 0.01, 0.0, 1.0));
	// il bianco qui non esiste: con questa luna il chiaro è osso
	float bianco = smoothstep(0.45, 0.10, (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.08));
	vec3 col = mix(c * mix(vec3(1.0), vec3(1.0, 0.86, 0.68), bianco), mix(sangue, mix(vec3(l), c, 0.45) * vec3(0.95, 0.90, 0.60), verde), freddo);
	col = mix(col, diviso, lilla * (1.0 - verde));
	col = mix(vec3(dot(col, vec3(0.30, 0.59, 0.11))), col, colore);
	col = clamp((col - 0.30) * 1.08 + 0.29, 0.0, 1.0);
	col.b = min(col.b, mix(col.g * 0.94, col.b, verde));          // niente lilla, mai: il blu non supera il verde, e resta fuoco o osso
	vec2 q = SCREEN_UV - 0.5;
	col *= 1.0 - bordi * smoothstep(0.35, 1.0, dot(q, q) * 2.2);
	COLOR = vec4(col, sotto.a);
}

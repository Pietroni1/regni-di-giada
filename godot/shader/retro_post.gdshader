shader_type canvas_item;
// Passata finale dello stile «retro» (prova PSX): l'immagine scende a poche righe con pixel quadrati interi, il colore
// a 15 bit (32 livelli per canale) con la retinatura ordinata 4×4 delle console di allora. Sta su un CanvasLayer sotto
// l'interfaccia, che resta nitida.
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 righe = vec2(480.0, 270.0);     // risoluzione finta (colonne, righe)
uniform float livelli = 31.0;                // 31 = 5 bit per canale
uniform float retino = 1.0;                  // forza della retinatura (0 = bande nette)
uniform float contrasto = 1.06;
uniform float colore = 1.1;

const float RETE[16] = float[](-4.0, 0.0, -3.0, 1.0, 2.0, -2.0, 3.0, -1.0, -3.0, 1.0, -4.0, 0.0, 3.0, -1.0, 2.0, -2.0);

void fragment() {
	vec2 px = floor(SCREEN_UV * righe);
	vec2 passo = 1.0 / righe;
	// quattro prese dentro il pixel grosso: meno sfarfallio di una sola
	vec3 c = vec3(0.0);
	for (int j = 0; j < 2; j++) for (int i = 0; i < 2; i++) {
		c += texture(schermo, (px + vec2(0.25 + 0.5 * float(i), 0.25 + 0.5 * float(j))) * passo).rgb;
	}
	c *= 0.25;
	float grigio = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grigio), c, colore);
	c = (c - 0.5) * contrasto + 0.5;
	int k = int(mod(px.x, 4.0)) + 4 * int(mod(px.y, 4.0));
	c = floor(clamp(c, 0.0, 1.0) * livelli + 0.5 + RETE[k] / 8.0 * retino) / livelli;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

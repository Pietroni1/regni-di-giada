shader_type canvas_item;
// Stile «notte incantata» (ramo prova-dark-fantasy, terza stesura): passata finale su tutto il 3D, sotto l'interfaccia.
// Immagine NITIDA (niente pixel grossi né retinatura: all'autore le prime due stesure sono parse «troppo low res» e ha
// chiesto «effetti ad alta risoluzione, texture in questo stile»): i contorni delle texture vengono rinforzati come
// pennellate, i colori saturi restano loro e si accendono, i grigi (pietra, selciati, tronchi, ombre) prendono la tinta
// della notte della zona (ombra → mezzo → luce), i bordi si scuriscono.
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 ombra : source_color = vec3(0.01, 0.01, 0.06);
uniform vec3 mezzo : source_color = vec3(0.28, 0.24, 0.62);
uniform vec3 luce : source_color = vec3(0.85, 0.88, 1.0);
uniform float forza = 0.6;                 // quanto i grigi prendono la tinta della notte
uniform float contrasto = 1.25;
uniform float scuro = 0.82;                // quanto la curva del contrasto abbassa il tutto (1 = per niente: di giorno)
uniform float fondo = 1.0;                 // quanto le ombre profonde scivolano nel colore della notte
uniform float soglia = 0.36;
uniform float colore = 1.45;               // saturazione dei colori veri
uniform float nitidezza = 0.4;
uniform float bordi = 0.5;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	// contorni rinforzati: differenza con la media dei quattro vicini
	vec3 vicini = (texture(schermo, SCREEN_UV + vec2(px.x, 0.0)).rgb + texture(schermo, SCREEN_UV - vec2(px.x, 0.0)).rgb
			+ texture(schermo, SCREEN_UV + vec2(0.0, px.y)).rgb + texture(schermo, SCREEN_UV - vec2(0.0, px.y)).rgb) * 0.25;
	c = max(c + (c - vicini) * nitidezza, vec3(0.0));
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = mx > 0.001 ? (mx - mn) / mx : 0.0;
	// il colore vero: più saturo, con il contrasto della notte
	vec3 vero = mix(vec3(l), c, colore);
	vero = clamp((vero - soglia) * contrasto + soglia * scuro, 0.0, 1.0);
	// la tinta della notte secondo la luminosità
	float lc = clamp((l - soglia) * contrasto + soglia * scuro, 0.0, 1.0);
	vec3 tinta = lc < 0.6 ? mix(ombra, mezzo, lc / 0.6) : mix(mezzo, luce, (lc - 0.6) / 0.4);
	// i grigi la prendono quasi tutta, i colori saturi quasi per niente
	float grigio = 1.0 - smoothstep(0.12, 0.6, sat);
	vec3 col = mix(vero, tinta, forza * (0.25 + 0.75 * grigio));
	// le ombre profonde scivolano comunque nel colore della notte
	col = mix(col, mix(ombra, col, smoothstep(0.0, 0.22, lc + 0.04)), fondo);
	vec2 q = SCREEN_UV - 0.5;
	col = mix(col, ombra * 0.6, bordi * smoothstep(0.4, 1.0, dot(q, q) * 2.2));
	COLOR = vec4(col, 1.0);
}

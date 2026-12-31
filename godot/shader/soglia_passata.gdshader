shader_type canvas_item;
// Passata finale della soglia: gli stessi colori di tenebra_post (stessi parametri) e, prima, i contorni lisciati sull'immagine
// già pronta. L'MSAA fa la media prima della curva dei toni: davanti a una luna così chiara le sagome restavano a gradini.
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 ombra : source_color = vec3(0.01, 0.01, 0.06);
uniform vec3 mezzo : source_color = vec3(0.28, 0.24, 0.62);
uniform vec3 luce : source_color = vec3(0.85, 0.88, 1.0);
uniform float forza = 0.6;                 // quanto i grigi prendono la tinta della notte
uniform float contrasto = 1.25;
uniform float scuro = 0.82;
uniform float fondo = 1.0;                 // quanto le ombre profonde scivolano nel colore della notte
uniform float soglia = 0.36;
uniform float colore = 1.45;               // saturazione dei colori veri
uniform float nitidezza = 0.4;
uniform float bordi = 0.5;
uniform float liscia = 1.0;                // 0 in qualità Bassa

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 c = texture(schermo, uv).rgb;
	vec3 cs = texture(schermo, uv - vec2(0.0, px.y)).rgb;
	vec3 cg = texture(schermo, uv + vec2(0.0, px.y)).rgb;
	vec3 cl = texture(schermo, uv - vec2(px.x, 0.0)).rgb;
	vec3 cr = texture(schermo, uv + vec2(px.x, 0.0)).rgb;
	float m = lum(c), s = lum(cs), g = lum(cg), l = lum(cl), r = lum(cr);
	float alto = max(m, max(max(s, g), max(l, r)));
	float salto = alto - min(m, min(min(s, g), min(l, r)));
	if (liscia > 0.5 && salto > max(0.055, alto * 0.16)) {
		// il contorno è orizzontale o verticale? da che parte sta? quanto è lungo il gradino? (la via classica dell'FXAA)
		float sl = lum(texture(schermo, uv - px).rgb), gr = lum(texture(schermo, uv + px).rgb);
		float sr = lum(texture(schermo, uv + vec2(px.x, -px.y)).rgb), gl = lum(texture(schermo, uv + vec2(-px.x, px.y)).rgb);
		float oriz = abs(sl + gl - 2.0 * l) + 2.0 * abs(s + g - 2.0 * m) + abs(sr + gr - 2.0 * r);
		float vert = abs(sl + sr - 2.0 * s) + 2.0 * abs(l + r - 2.0 * m) + abs(gl + gr - 2.0 * g);
		bool o = oriz >= vert;
		float a = o ? s : l, b = o ? g : r;
		float passo = o ? px.y : px.x;
		float mezza = 0.5 * (b + m);
		if (abs(a - m) >= abs(b - m)) { passo = -passo; mezza = 0.5 * (a + m); }
		float basta = 0.25 * max(abs(a - m), abs(b - m));
		vec2 qui = uv + (o ? vec2(0.0, passo) : vec2(passo, 0.0)) * 0.5;
		vec2 via = o ? vec2(px.x, 0.0) : vec2(0.0, px.y);
		vec2 u1 = qui - via, u2 = qui + via;
		float e1 = lum(texture(schermo, u1).rgb) - mezza, e2 = lum(texture(schermo, u2).rgb) - mezza;
		for (int i = 0; i < 7; i++) {
			float salta = i < 3 ? 1.0 : (i < 5 ? 2.0 : 4.0);
			if (abs(e1) < basta) { u1 -= via * salta; e1 = lum(texture(schermo, u1).rgb) - mezza; }
			if (abs(e2) < basta) { u2 += via * salta; e2 = lum(texture(schermo, u2).rgb) - mezza; }
		}
		float d1 = o ? uv.x - u1.x : uv.y - u1.y, d2 = o ? u2.x - uv.x : u2.y - uv.y;
		bool giusto = ((d1 < d2 ? e1 : e2) < 0.0) != (m < mezza);
		float sposta = giusto ? 0.5 - min(d1, d2) / (d1 + d2) : 0.0;
		float punta = clamp(abs((2.0 * (s + g + l + r) + sl + sr + gl + gr) / 12.0 - m) / salto, 0.0, 1.0);
		punta = (3.0 - 2.0 * punta) * punta * punta;
		sposta = max(sposta, punta * punta * 0.30);
		c = texture(schermo, uv + (o ? vec2(0.0, passo) : vec2(passo, 0.0)) * sposta).rgb;
	} else {
		c = max(c + (c - (cs + cg + cl + cr) * 0.25) * nitidezza, vec3(0.0));          // dentro le superfici: più nitido
	}
	// da qui in poi i colori di tenebra_post
	m = lum(c);
	float mx = max(c.r, max(c.g, c.b));
	float sat = mx > 0.001 ? (mx - min(c.r, min(c.g, c.b))) / mx : 0.0;
	vec3 vero = clamp((mix(vec3(m), c, colore) - soglia) * contrasto + soglia * scuro, 0.0, 1.0);
	float lc = clamp((m - soglia) * contrasto + soglia * scuro, 0.0, 1.0);
	vec3 tinta = lc < 0.6 ? mix(ombra, mezzo, lc / 0.6) : mix(mezzo, luce, (lc - 0.6) / 0.4);
	vec3 col = mix(vero, tinta, forza * (0.25 + 0.75 * (1.0 - smoothstep(0.12, 0.6, sat))));
	col = mix(col, mix(ombra, col, smoothstep(0.0, 0.22, lc + 0.04)), fondo);
	vec2 q = SCREEN_UV - 0.5;
	col = mix(col, ombra * 0.6, bordi * smoothstep(0.4, 1.0, dot(q, q) * 2.2));
	COLOR = vec4(col, 1.0);
}

shader_type spatial;
// L'eclissi sopra la testa dell'Ombra: un buco nero dall'orlo fatto a mano, la corona che se ne strappa a ciocche (lunghe di lato, corte sopra e sotto, come quella vera), un solo punto dell'orlo che arde e
// l'inchiostro che cola. Erano un disco, un anello e dodici punte uguali: il sole di un cartello.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.9, 0.1, 0.1);
uniform float fase = 0.0;                // 0 nasce, 0,25 c'è, 1 se n'è andata (vedi Tecniche.tieni)

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;          // da -1 a 1; il disco ha raggio 0,34
	q.y = -q.y;
	float nata = smoothstep(0.0, 0.22, fase), via = smoothstep(0.28, 1.0, fase);
	float a = atan(q.y, q.x) / TAU + 0.5;
	float r = length(q) + 0.020 * (pn_giro(vec2(a * 7.0, 3.0), 7.0) - 0.5) + 0.010 * (pn_giro(vec2(a * 31.0, 8.0), 31.0) - 0.5);
	float disco = smoothstep(0.345, 0.330, r / max(nata, 0.05)) * (1.0 - smoothstep(0.55, 0.95, via));

	// la corona: ciocche che salgono lente, larghe alla radice, ognuna lunga a modo suo
	float gira = (r - 0.34) * 0.045;          // si piegano appena, tutte dalla stessa parte
	float lenta = pn_giro(vec2((a + gira) * 9.0, 4.0 + TIME * 0.22), 9.0), media = pn_giro(vec2((a + gira) * 23.0, 9.0 - TIME * 0.55), 23.0), fine = pn_giro(vec2((a + gira * 2.0) * 71.0, 2.0 - r * 3.0 + TIME * 0.9), 71.0), filino = pn_giro(vec2((a + gira * 3.0) * 149.0, 6.0 - r * 5.0 + TIME * 1.4), 149.0);
	float lunga = (0.07 + 0.34 * pow(lenta, 1.7) + 0.24 * media * media + 0.46 * fine * fine * fine) * (0.55 + 0.60 * abs(cos(a * TAU + 0.35))) * nata * (1.0 - 0.8 * via);
	float esce = (r - 0.33) / max(lunga, 0.02);          // 0 all'orlo, 1 alla punta della ciocca
	float ciocca = smoothstep(1.0, 0.86, esce) * smoothstep(0.40, 0.50, filino * 0.46 + fine * 0.40 + media * 0.22 + 0.24 * (1.0 - esce)) * step(0.30, r);
	float t = 0.78 * pow(clamp(1.0 - esce, 0.0, 1.0), 1.5) * smoothstep(0.30, 0.72, filino * 0.5 + fine * 0.5) + 0.12;          // nere in punta, calde solo alla radice

	// l'anello di sole che non si copre del tutto: un filo che si assottiglia, e arde da una parte sola
	float parte = 0.5 + 0.5 * cos(a * TAU - 2.3);
	float filo = smoothstep(0.012 + 0.030 * parte * parte, 0.0, abs(r - 0.348)) * smoothstep(0.30, 0.55, parte + 0.60 * (media - 0.5) + 0.35 * (fine - 0.5)) * nata * (1.0 - via);

	// cola: fili neri sotto il disco
	float banda = floor(q.x * 19.0), dente = pn_h(banda + 3.0), cx = abs(fract(q.x * 19.0) - 0.5) * 2.0;
	float fondo = sqrt(max(0.1156 - q.x * q.x, 0.0)), cade = (0.06 + 0.42 * dente * dente) * nata * (0.85 + 0.15 * sin(TIME * 1.3 + dente * 20.0));
	float sotto = -q.y - fondo + 0.02;
	float cola = step(0.0, sotto) * step(abs(q.x), 0.31) * step(0.35, dente) * smoothstep(1.0, 0.75, sotto / max(cade, 0.01)) * smoothstep(0.75, 0.45, cx + 0.45 * sotto / max(cade, 0.01)) * (1.0 - via);

	vec3 tinta = pn_brace(colore, clamp(t, 0.05, 0.95));
	float c = clamp(ciocca, 0.0, 1.0);
	tinta = mix(tinta, pn_brace(colore, 1.0) * 1.25, filo);
	c = max(c, filo);
	float nero = max(disco * (1.0 - filo), cola);
	tinta = mix(tinta, vec3(0.006, 0.004, 0.007), nero);
	c = max(c, nero);
	ALBEDO = tinta * c;
	ALPHA = c * mix(1.0, 0.88, esce * (1.0 - nero) * step(0.345, r));
}

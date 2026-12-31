shader_type spatial;
// La luce che esce dai buchi e dalle bocche delle canne, nella Radura delle Canne Cantanti (radura_canne.gd). Di notte è la candela di chi ci è passato, ambra; quando la Madre sta per destarsi
// diventa verde, si vede anche di giorno, e corre da un buco all'altro come le dita su un flauto. Va a scatti, dieci volte al secondo, come i fuochi dello stile antico.
// Nei vertici: rosso quanta luce, verde a che altezza della canna (0 il buco più basso, 1 la bocca), blu quale canna.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float desta = 0.0;          // 0 dorme, 1 è qui
uniform float corsa = 0.0;          // a che punto è la melodia (la manda avanti radura_canne.gd)
uniform float canta = 0.0;          // 1 mentre lancia il suo canto: tutte le canne insieme
global uniform float notte;

varying vec3 dati;

void vertex() {
	dati = COLOR.rgb;
}

void fragment() {
	float t = floor(TIME * 10.0) * 0.1, quale = dati.b * 6.283;
	float trema = 0.80 + 0.13 * sin(t * 7.1 + quale * 5.0) + 0.07 * sin(t * 13.7 + quale * 11.0);
	// la nota: sale lungo la canna, si ferma un poco in cima, ricomincia; ogni canna ha il suo tempo
	float dove = abs(fract(corsa * (0.7 + 0.6 * fract(dati.b * 7.3)) + dati.b) * 2.4 - 1.2);
	float nota = smoothstep(0.34, 0.05, abs(dati.g - dove));
	float quanta = mix(notte * trema * 0.85, 0.34 + 1.15 * max(nota, canta), desta);
	vec3 colore = mix(vec3(1.0, 0.27, 0.035), vec3(0.055, 0.85, 0.19), smoothstep(0.0, 0.5, desta));
	float r = length(UV);                               // dal mezzo del buco: il lume sta in fondo
	ALBEDO = colore * dati.r * quanta * (1.0 - 0.80 * r * r) * mix(1.0, 0.62, (1.0 - notte) * (1.0 - desta * 0.6));
}

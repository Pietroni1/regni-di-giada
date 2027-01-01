shader_type spatial;
// Il botto di un colpo (Effetti.bagliore): inchiostro rovente schizzato via a raggi, a punta e di lunghezze diverse, tirati con le setole dal mezzo verso fuori; nasce pieno, poi si svuota dal mezzo e restano le punte che
// volano. Prima era un alone tondo di luce sommata, liscio come una lampadina; poi una stella piena a quattro toni, che larga quattro metri e di tinta fredda era una campitura celeste piatta.
// Avvicinandosi a terra si spegne: il pavimento lo tagliava di netto, e sotto ogni scoppio restava una riga dritta. (La profondità della scena non si può leggere: si sa la quota del suolo sotto il centro, e basta quella.)
// Sta in Antico.FUORI: i quadretti se li fa da sé, larghi uguale a qualunque misura.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0);
uniform float forza = 0.5;              // 0,5 appena nato … 0 spento
uniform float suolo = -1000.0;          // quota del terreno sotto il centro; molto in basso = non c'è niente da sfumare
varying float alto;
varying float morbido;
varying flat float lato;
varying flat float seme;

void vertex() {
	float largo = length(MODEL_MATRIX[0].xyz);
	vec3 centro = MODEL_MATRIX[3].xyz, qui = centro + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * largo;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * largo, INV_VIEW_MATRIX[1] * largo, INV_VIEW_MATRIX[2] * largo, vec4(centro, 1.0));
	alto = qui.y - suolo;
	morbido = clamp(centro.y - suolo, 0.05, largo * 0.32);          // il centro resta sempre pieno: uno scoppio raso terra non si spegne
	lato = largo;
	seme = fract(dot(centro, vec3(0.37, 0.71, 0.53))) * 20.0;
}

// Un giro di `quanti` raggi: quanto si è dentro il più vicino (> 0 dentro, in quote del suo spicchio) e, in `punta`, quanto manca alla sua punta (1 al mezzo, 0 in cima).
float raggi(float a, float r, float quanti, float giro, float corto, float lungo, out float punta) {
	float x = a * quanti + giro, k = mod(floor(x), quanti) + giro * 7.0;
	punta = 1.0 - r / mix(corto, lungo, pn_h(k * 1.7));
	return (0.22 + 0.30 * pn_h(k * 2.3 + 4.0)) * pow(max(punta, 0.0), 0.72) - abs(fract(x) - 0.5 + 0.34 * (pn_h(k + 9.0) - 0.5)) + min(punta, 0.0) * 4.0;
}

void fragment() {
	float n = clamp(lato * 110.0, 60.0, 640.0);
	vec2 q = ((floor(UV * n) + 0.5) / n - 0.5) * 2.0;
	float r = length(q), a = atan(q.y, q.x) / TAU + 0.5, vive = clamp(forza * 2.0, 0.0, 1.0), via = 1.0 - vive;
	float p1, p2, p3;
	float d1 = raggi(a, r, 7.0, fract(seme), 0.50, 1.00, p1), d2 = raggi(a, r, 12.0, fract(seme * 1.7), 0.34, 0.86, p2), d3 = raggi(a, r, 23.0, fract(seme * 2.9), 0.20, 0.96, p3);
	float dentro = max(max(d1, d2), d3 * 0.9), punta = d1 > max(d2, d3) ? p1 : (d2 > d3 ? p2 : p3);
	// le setole vanno dal mezzo alle punte; dove sono secche si vede quello che c'è dietro
	float s = pn_giro(vec2(a * 61.0, seme), 61.0) * 0.55 + pn_giro(vec2(a * 27.0, seme + 5.0), 27.0) * 0.45, secca = pn_giro(vec2(a * 19.0, r * 6.5 + seme + via * 2.0), 19.0);
	float cuore = 0.20 + 0.16 * pn_giro(vec2(a * 8.0, seme + 11.0), 8.0) - r, calore;
	float c = max(smoothstep(-0.01, 0.05, dentro), smoothstep(0.0, 0.05, cuore));
	c *= pn_tratto(s, secca, 0.62 + 0.55 * max(punta, 0.0) + 0.5 * max(cuore, 0.0) - 0.75 * via * via, vive, calore);
	c *= smoothstep(0.0, 0.10, r + 0.02 - 0.95 * via * (0.72 + 0.5 * s));          // si svuota dal mezzo
	c *= smoothstep(0.0, morbido, alto);
	calore = calore * mix(0.62, 1.0, clamp(punta * 1.3, 0.0, 1.0)) + 0.55 * smoothstep(0.05, 0.22, cuore) * vive * vive;
	ALBEDO = pn_brace(colore, calore) * c;
	ALPHA = c * 0.94;
}

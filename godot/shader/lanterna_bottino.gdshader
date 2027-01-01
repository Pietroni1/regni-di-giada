shader_type spatial;
// Le lanterne di carta che tengono il segno degli oggetti caduti: la forma dice la rarità (bariletto, tonda, zucca doppia, loto), il colore lo ripete. UV.x: 0 il corpo, 1 il filo (alto uno: lo tende
// lo shader), 2 la nappa; UV.y: quanto è in alto. Colori dei vertici: R la carta più chiara verso la fiamma, B la stecca, G = 0 l'ottone, A = 0 il filo e la nappa.
// Lo stile antico è scritto qui (come in bottino.gdshader): carta vecchia, affumicata in cima e strappata qua e là, a quadretti di un centimetro; il colore è pieno ma scuro, e solo dove sta la
// fiamma si accende. Prima era un palloncino pastello.
render_mode cull_disabled, shadows_disabled, specular_disabled;
#include "res://shader/comune.gdshaderinc"
const float FITTO = 95.0;
instance uniform vec4 colore : source_color = vec4(1.0, 0.6, 0.2, 1.0);
instance uniform vec4 stato = vec4(1.0, 1.0, 0.0, 1.0);          // x: filo teso (m) · y: quanto è aperta (0 piegata, 1 aperta) · z: la sua fase · w: la fiamma
global uniform float notte;
varying vec4 dati;
varying vec3 qui;

void vertex() {
	dati = COLOR;
	qui = VERTEX;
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
	float fiamma = stato.w * (0.90 + 0.10 * sin(TIME * 7.3 + stato.z * 40.0) * sin(TIME * 3.1 + stato.z * 11.0));
	float nitido = 1.0 - smoothstep(0.7, 1.6, length(fwidth(qui)) * FITTO);
	vec3 q = (floor(qui * FITTO) + 0.5) / FITTO;
	float fina = mix(0.5, h31(floor(qui * FITTO) + 3.0), nitido), media = rum3(q * 30.0 + stato.z * 9.0), larga = fbm3(q * 12.0 + stato.z * 5.0);
	float arde = step(0.8, colore.r);                             // la leggendaria: brace vera, più rossa e più forte (l'arancio della tabella qui diventa senape)
	vec3 pieno = colore.rgb * mix(vec3(1.0), vec3(1.0, 0.50, 0.4), arde), caldo = mix(pieno, sqrt(pieno), 0.62);            // lo stesso colore, com'è la carta e com'è contro la fiamma
	if (dati.a < 0.5) {                                           // il filo e la nappa
		ALBEDO = pieno * (0.14 + 0.30 * fina);
		EMISSION = pieno * mix(0.13, 0.20, fiamma);
	} else if (dati.g < 0.5) {                                    // i cerchi e i campanelli: bronzo annerito
		ALBEDO = vec3(0.20, 0.105, 0.040) * (0.35 + 0.90 * larga + 0.35 * (fina - 0.5));
		EMISSION = pieno * 0.03 * fiamma;
	} else {
		float stecca = step(0.5, dati.b);
		if (stecca < 0.5 && nitido > 0.3 && 0.62 * larga + 0.38 * media > 0.735) discard;          // gli strappi: si vede la carta di là, illuminata da dentro
		float guarda = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float nucleo = exp(-pow((UV.y - 0.35) * 2.5, 2.0)) * mix(0.12, 1.0, guarda * guarda);
		nucleo = floor(clamp(nucleo + (media - 0.5) * 0.34 + (fina - 0.5) * 0.10, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
		float fumo = smoothstep(0.52, 1.02, UV.y + (larga - 0.5) * 0.7);
		ALBEDO = mix(pieno * (0.08 + 0.22 * larga) * (1.0 - 0.75 * fumo), vec3(0.040, 0.022, 0.013), stecca);
		EMISSION = mix(pieno, caldo, nucleo) * (0.09 + 0.60 * nucleo) * (1.0 - 0.78 * fumo) * (0.45 + 0.55 * dati.r) * fiamma * (1.0 - 0.92 * stecca) * mix(0.72, 1.0, notte) * (1.0 + 0.9 * arde);
	}
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
}

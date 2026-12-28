shader_type spatial;
// Le corde della Cadenza (corde.gd): una per ogni nota della frase, tese da terra fin sopra chi si è scelto, come quelle di un'arpa che lo chiude dentro. Quando la frase si chiude si serrano
// e sbocciano: ogni corda diventa un petalo d'oro. Un nastro sottile che si volta sempre verso chi guarda; dove passa ogni corda lo calcola il vertice. UV.x = −1…1 di lato, UV.y = 0 a terra … 1 in cima; COLOR.r·8 = quale corda.
// Il filo copre e l'alone si somma (alfa già moltiplicata): così si legge contro la sabbia a mezzogiorno come nel buio di una Prova.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const int QUANTE = 5;
uniform float tese[QUANTE];               // quanto è salita ogni corda (0 = non c'è)
uniform float pizzico[QUANTE];            // quanto vibra (1 = appena toccata)
uniform float oro[QUANTE];                // la nota era precisa
uniform float giro = 0.0;
uniform float raggio = 1.5;
uniform float alto = 2.4;                 // la cima, sopra la testa
uniform float petto = 1.1;                // dove si serrano
uniform float serra = 0.0;                // la frase si chiude: le corde si serrano addosso al nemico (0…1)
uniform float cade = 0.0;                 // si è inciampato: saltano in cima e ricadono come fruste (0…1)
uniform float sboccia = 0.0;              // la frase è chiusa: ogni corda si apre in un petalo (0…1)
uniform float quanti = 5.0;               // … e quanti petali ha il fiore: uno per nota
uniform float fine = 0.030;               // un quarto di mezza larghezza, in metri (il filo; il resto è alone)
uniform vec4 quote_a = vec4(0.0);         // quanto è alto il suolo sotto ogni corda
uniform float quota_b = 0.0;
uniform vec3 colore : source_color = vec3(1.0, 0.72, 0.36);

varying float v_luce;
varying float v_vita;
varying float v_lato;
varying float v_su;
varying float v_oro;
varying float v_corsa;

vec3 dove(int i, float u, float t) {
	float a = giro + float(i) * TAU / float(QUANTE);
	float q = i < 4 ? quote_a[i] : quota_b;
	float r = raggio * (1.0 - 0.94 * serra);
	vec3 giu = vec3(sin(a) * r, mix(q + 0.06, petto, serra), cos(a) * r);
	float rs = r * 0.46;                                 // in cima restano larghe quanto le spalle: non spariscono dentro chi è grosso
	vec3 su = vec3(sin(a) * rs, mix(alto, petto + 0.25, serra * serra), cos(a) * rs);
	vec3 p = mix(giu, su, u);
	// pizzicata: la pancia della corda va e viene, sempre più piano
	vec3 fianco = vec3(cos(a), 0.0, -sin(a)), via = vec3(sin(a), 0.0, cos(a));
	float onda = sin(u * PI) * sin(t * (58.0 + 9.0 * float(i))) + 0.35 * sin(u * TAU) * sin(t * (97.0 + 7.0 * float(i)));
	p += fianco * onda * pizzico[i] * 0.16 * (1.0 - serra);
	// spezzata: salta la cima, che scatta in fuori arricciandosi, e il resto le cade dietro
	float cala = clamp(cade * 1.7 - (1.0 - u) * 0.55, 0.0, 1.0);
	p.y = mix(p.y, q + 0.05 + 0.10 * sin(u * 7.0 + float(i)), cala * cala);
	p += via * u * raggio * 0.95 * (1.0 - pow(1.0 - cade, 2.2));
	float riccio = 0.34 * u * smoothstep(0.0, 0.22, cade) * (1.0 - 0.45 * cade);
	p += fianco * riccio * sin(u * 10.0 - cade * 13.0 + float(i) * 1.7);
	p.y += riccio * 0.7 * cos(u * 10.0 - cade * 13.0 + float(i) * 1.7) * (1.0 - cala);
	return p;
}

// Il loto della chiusa: dal petto del nemico ogni petalo esce, si allarga e torna, a coppa; cresce di scatto e poi si posa.
vec3 petalo(int i, float u) {
	float a = giro + float(i) * TAU / max(quanti, 1.0) + 0.35 * sboccia;
	float apre = 1.0 - pow(1.0 - sboccia, 3.0);
	float lungo = raggio * mix(0.25, 1.75, apre), largo = lungo * 0.36;
	float f = sin(u * PI);
	float punta = pow(f, 0.8);                           // la punta è aguzza, il fondo tondo
	vec3 via = vec3(sin(a), 0.0, cos(a)), fianco = vec3(cos(a), 0.0, -sin(a));
	vec3 p = via * punta * lungo + fianco * sin(u * TAU) * largo * (0.55 + 0.45 * f);
	p.y = petto + pow(punta, 2.0) * lungo * 0.62 * (1.0 - 0.75 * sboccia) - 0.35 * sboccia * sboccia * punta;
	return p;
}

void vertex() {
	int i = int(COLOR.r * 8.0 + 0.5);
	float cima = tese[i];
	float u = UV.y * cima;
	float t = TIME;
	bool fiore = sboccia > 0.0;
	vec3 p = fiore ? petalo(i, UV.y) : dove(i, u, t), q = fiore ? petalo(i, UV.y + 0.015) : dove(i, min(u + 0.02, 1.02), t);
	vec3 qui = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 lungo = normalize(q - p + vec3(1e-5));
	vec3 occhio = normalize(CAMERA_POSITION_WORLD - qui);
	vec3 lato = cross(lungo, occhio);
	lato /= max(length(lato), 0.22);                     // dove il nastro si vede di punta si assottiglia, invece di girarsi a scatti
	float lontano = length(CAMERA_POSITION_WORLD - qui);
	float larga = max(fine, lontano * 0.0026) * (1.0 + 0.9 * pizzico[i] + 1.6 * serra);
	if (fiore) larga = max(fine, lontano * 0.0026) * (3.2 - 1.9 * sboccia) * (0.55 + 0.45 * sin(UV.y * PI));
	VERTEX = p + lato * UV.x * larga * 4.0;
	v_lato = UV.x;
	v_su = u;
	v_oro = oro[i];
	v_vita = step(0.001, cima) * (1.0 - smoothstep(0.55, 1.0, cade)) * (fiore ? 1.0 - smoothstep(0.45, 1.0, sboccia) : 1.0);
	v_luce = 0.72 + 1.3 * pizzico[i] + (fiore ? 2.4 * (1.0 - sboccia) : 2.2 * serra) - 0.35 * cade;
	if (fiore) { v_oro = 1.0; v_su = 0.5; }
	v_corsa = pizzico[i] > 0.02 && serra <= 0.0 && cade <= 0.0 ? 1.0 - pizzico[i] : 9.0;          // il colpo di luce che corre in su lungo la corda appena toccata
}

void fragment() {
	float d = abs(v_lato);
	float filo = 1.0 - smoothstep(0.15, 0.27, d);
	float alone = pow(max(1.0 - d, 0.0), 2.4);
	float capi = smoothstep(0.0, 0.05, v_su) * (0.6 + 0.4 * v_su) * (1.0 - smoothstep(0.90, 1.0, v_su));          // in cima svaniscono nell'aria
	float corsa = exp(-pow((v_su - v_corsa * 1.15) * 7.0, 2.0));
	vec3 c = mix(colore, vec3(1.0, 0.60, 0.12), v_oro * 0.8);
	vec3 caldo = mix(c, vec3(1.0, 0.93, 0.76), 0.26 + 0.5 * corsa);
	ALBEDO = (caldo * filo * 1.15 + c * alone * (0.30 + 0.9 * corsa)) * v_luce * v_vita * capi;
	ALPHA = clamp(filo * 0.94 + alone * 0.26, 0.0, 0.96) * v_vita * smoothstep(0.0, 0.03, v_su) * (1.0 - smoothstep(0.90, 1.0, v_su));
}

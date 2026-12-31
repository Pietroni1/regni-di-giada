shader_type spatial;
// I petali di pietra dell'Arena del Loto Cremisi (tools/effetti/arena.py): pietra a corsi, dipinta di cremisi tanto tempo fa, con l'orlo d'oro e il
// muschio al piede. Di notte nelle vene corre un filo di luce, più chiara in basso. Il disegno viene dalle UV (x = distanza dalla nervatura, y = 0 al
// piede e 1 in punta), così resta nitido anche nei livelli di dettaglio più poveri; dai colori dei vertici R = pieghe, G = 0 sull'oro, B = spigoli.
render_mode diffuse_burley;
#include "res://shader/pietra_loto.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 centro = vec3(0.0);                              // il centro dell'arena, a terra (tiene piccoli i numeri)
uniform float lungo = 17.6;                                   // metri del petalo, dal piede alla punta
uniform float mezzo = 5.9;                                    // metà larghezza nel punto più largo
uniform vec3 pietra : source_color = vec3(0.54, 0.47, 0.46);    // la pietra nuda, dove il colore è andato via
uniform vec3 cremisi : source_color = vec3(0.610, 0.090, 0.128);
uniform vec3 cupo : source_color = vec3(0.375, 0.045, 0.095);      // il cremisi nelle vene e verso il piede
uniform vec3 oro : source_color = vec3(0.92, 0.66, 0.25);
uniform vec3 verde : source_color = vec3(0.17, 0.25, 0.10);
uniform vec3 linfa : source_color = vec3(1.0, 0.16, 0.20);      // la luce delle vene
uniform float forza_linfa = 1.0;
uniform float rotto = 0.0;        // 1 = il petalo spezzato e la sua punta: vicino alla rottura la vernice è saltata e la pietra è viva
uniform float colpo = -1.0;       // secondi da quando qualcuno è caduto (ArenaLoto.onda): dopo il campo la luce sale nelle vene
global uniform float notte;
global uniform float bagnato;

varying vec3 pm;
varying vec3 nm;
varying vec3 di_lato;  // di traverso al petalo, nel mondo (per il rilievo delle vene)
varying float seme;
varying float testa;   // quanto la faccia guarda lungo il petalo: gli spigoli scheggiati e la rottura

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centro;
	nm = mat3(MODEL_MATRIX) * NORMAL;
	di_lato = normalize(MODEL_MATRIX[0].xyz);
	testa = NORMAL.y;
	seme = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(0.713, 0.379))) * 437.58);
}

float vena(float d, float mezza, float pixel) {               // una riga mai più sottile di un pixel: da lontano sbiadisce, non sfarfalla
	float m = max(mezza, pixel * 0.7);
	return exp(-d * d / (m * m)) * mezza / m;
}

void fragment() {
	if (mi_copre_grande(pm + centro, FRAGCOORD.xy, CAMERA_POSITION_WORLD, 9.0)) discard;
	vec3 n = normalize(nm);
	float t = UV.y, u = UV.x * 2.0 - 1.0, au = abs(u);
	float w = sagoma(t) * mezzo;
	float dist = length(VERTEX);
	float pixel = dist * 1.7 / VIEWPORT_SIZE.y;                // metri per pixel, alla buona
	float davanti = smoothstep(-0.15, 0.25, dot(n, normalize(vec3(-pm.x, 0.0, -pm.z)) + vec3(0.0, 0.35, 0.0)));       // 1 sulla faccia che guarda l'arena
	Pietra q = pietra_tre_lati(pm + seme * 7.0, n, 5.5);
	Pietra larga = pietra_tre_lati(pm.zyx + seme * 3.0, n.zyx, 23.0);
	float grande = larga.tono;
	// --- i corsi: conci alti due metri, che seguono la curva del petalo; ognuno ha preso il tempo a modo suo
	float riga = t * lungo / 2.05 + 0.42 * u * u + 0.05 * grande;
	float corso = floor(riga);
	float fetta = u * 2.35 + (mod(corso, 2.0) - 0.5) * 0.5 + (fract(sin(corso * 12.9 + seme * 40.0) * 437.5) - 0.5) * 0.25;
	float id = fract(sin(dot(vec2(corso, floor(fetta)), vec2(12.9898, 78.233)) + seme * 17.0) * 43758.5);
	float id2 = fract(id * 91.7);
	float fr = fract(riga), ff = fract(fetta);
	float bordo = min(min(fr, 1.0 - fr) * 2.05, min(ff, 1.0 - ff) * w / 2.35);         // metri dal giunto più vicino
	float giunto = smoothstep(0.045 + pixel, 0.0, bordo - 0.012) * min(1.0, 0.05 / max(pixel, 0.001));
	float smusso = smoothstep(0.17, 0.03, bordo) * (1.0 - smoothstep(0.10, 0.35, pixel));
	// --- il colore: cremisi dove la vernice ha tenuto, pietra nuda dove il tempo l'ha portata via (di più verso il piede e sugli spigoli)
	float tiene = smoothstep(-0.16, 0.13, grande * 1.25 + q.tono * 0.75 + (id - 0.5) * 0.16 + smoothstep(0.02, 0.62, t) * 0.36 - 0.125 - smoothstep(0.45, 0.9, COLOR.b) * 0.20);
	float rottura = rotto * max(smoothstep(1.9, 0.5, abs((t - 0.545) * lungo - 0.34 * u * w + 1.6 * q.tono)), smoothstep(0.62, 0.84, abs(testa)) * smoothstep(3.4, 2.2, abs((t - 0.545) * lungo)));
	tiene *= (1.0 - rottura) * mix(0.80, 1.0, davanti);
	vec3 tinta = mix(cupo, cremisi, smoothstep(0.0, 0.75, t + grande * 0.5)) * (0.86 + 0.30 * id2);
	tinta = mix(tinta, tinta * vec3(1.22, 1.10, 1.05) + vec3(0.06, 0.012, 0.020), smoothstep(0.55, 1.0, t));                       // la punta più accesa
	tinta = mix(tinta, tinta * 1.22 + vec3(0.075, 0.018, 0.030), smoothstep(2.0, 0.35, (1.0 - au) * w) * smoothstep(0.10, 0.35, t));  // e il bordo, come nei fiori
	// le nervature sottili: tredici per parte, si aprono dal piede e si richiudono in punta
	float raggera = au * 13.0 + 0.55 * grande + 0.22 * sin(t * 19.0 + seme * 9.0);
	float sottili = vena(abs(fract(raggera) - 0.5) * w / 13.0, 0.034, pixel) * smoothstep(0.03, 0.09, au) * (1.0 - smoothstep(0.88, 0.97, au)) * (1.0 - smoothstep(0.78, 0.95, t));
	tinta *= mix(vec3(1.0), vec3(0.60, 0.42, 0.50), sottili * 0.85 * davanti);
	tinta = mix(tinta, vec3(0.170, 0.030, 0.030) * (0.8 + 0.5 * id), 0.50 * (1.0 - davanti));                       // il dorso prende sole e pioggia da sempre: più spento
	vec3 nuda = pietra * (1.0 + 0.30 * rottura) * (0.74 + 0.42 * id) * mix(vec3(1.0), vec3(1.08, 0.98, 0.92), id2);
	vec3 c = mix(nuda, tinta, tiene * 0.92);
	c *= clamp(1.0 + q.tono * 1.9 + grande * 0.85, 0.35, 1.7);
	c = mix(c, c * 1.35 + 0.03, smoothstep(0.40, 0.90, COLOR.b) * 0.45);
	c *= mix(vec3(0.30, 0.26, 0.34), vec3(1.0), smoothstep(0.10, 0.80, COLOR.r));
	c *= 1.0 - giunto * mix(0.58, 0.30, tiene);                                              // (la vernice ha chiuso le fughe: si vede il petalo, non il muro)
	c *= 1.0 - 0.60 * q.crepa;
	// --- le vene: sette solchi (gli stessi che ha scolpiti, qui con la loro ombra e di notte con la loro luce)
	float solco = 0.0, luce = 0.0, sponda = 0.0;
	float onda = 0.70 + 0.30 * sin(t * 11.0 - TIME * 0.55 + seme * 20.0) + 0.12 * sin(t * 31.0 - TIME * 1.1);
	for (int i = 0; i < 4; i++) {
		float k = float(i) * 0.265;
		float d = abs(au - k) * w;
		float viva = 1.0 - smoothstep(0.86 - 0.30 * k, 0.97 - 0.34 * k, t);
		float forte = i == 0 ? 1.0 : 0.72 - 0.35 * k;
		solco += vena(d, 0.19, pixel) * viva * (i == 0 ? 1.0 : 0.8);
		float dw = (au - k) * w / max(0.34, pixel);                            // le sponde del solco: una prende luce, l'altra no
		sponda += dw * exp(-dw * dw) * viva * (i == 0 && au < 0.001 ? 0.0 : 1.0);
		luce += (vena(d, i == 0 ? 0.075 : 0.050, pixel) + 0.20 * vena(d, 0.30, pixel)) * viva * forte;
	}
	luce += 0.13 * sottili;
	solco *= davanti;
	c = mix(c, c * vec3(0.55, 0.40, 0.46), clamp(solco, 0.0, 1.0) * 0.75);
	// --- la pioggia: righe scure che scendono dall'orlo, e lo sporco che resta sotto
	float lungo_faccia = dot(pm.xz, normalize(vec2(n.z, -n.x) + 1e-4));
	float righe = texture(trama, vec2(lungo_faccia / 2.7, pm.y / 31.0 + seme)).r;
	c = mix(c, c * vec3(0.46, 0.43, 0.50), smoothstep(0.52, 0.66, righe) * (1.0 - abs(n.y)) * 0.65 * smoothstep(1.0, 0.5, t));
	// --- l'orlo: foglia d'oro sulla pietra, saltata a scaglie
	float al = max(1.0 - COLOR.g, smoothstep(0.42, 0.30, (1.0 - au) * w) * smoothstep(0.05, 0.10, t) * smoothstep(9.0, 30.0, dist) * step(0.35, COLOR.g + smoothstep(20.0, 60.0, dist)));
	float foglia = al * smoothstep(-0.20, -0.05, q.tono + grande * 0.7 + 0.10 * COLOR.b - 0.075 * (1.0 - davanti));      // sul dorso il tempo ne ha portata via di più
	vec3 sotto_oro = mix(vec3(0.34, 0.19, 0.12), vec3(0.30, 0.38, 0.30), smoothstep(-0.1, 0.1, grande));                      // il bolo e il verderame
	c = mix(c, sotto_oro * (0.8 + q.tono), al);
	c = mix(c, oro * clamp(0.86 + q.tono * 1.6 + 0.25 * COLOR.b, 0.4, 1.3) * mix(0.55, 1.0, COLOR.r), foglia);
	// --- il muschio: al piede, nelle pieghe in basso e dove la pietra guarda in su
	vec2 m = chiazze(pm, 9.0);
	float mu = smoothstep(6.5, 0.6, pm.y + 7.0 * (m.x - 0.5)) * smoothstep(0.40, 0.58, m.y + 0.30 * (1.0 - COLOR.r)) + smoothstep(0.55, 0.85, n.y) * smoothstep(0.44, 0.58, m.x) * 0.8;
	mu = clamp(mu, 0.0, 1.0) * (1.0 - foglia);
	c = mix(c, verde * (0.75 + 1.1 * (q.tono + 0.5)) * mix(vec3(1.0), vec3(1.35, 1.15, 0.75), m.x), mu * 0.85);
	ALBEDO = clamp(c, 0.0, 1.0) * (1.0 - 0.25 * bagnato);
	METALLIC = foglia * mix(0.66, 0.42, davanti);      // (il dorso prende il sole in pieno: con poco metallo l'oro sembrava vernice gialla)
	ROUGHNESS = mix(mix(0.88, 0.34, foglia), 0.97, mu) * (1.0 - 0.40 * bagnato * (1.0 - mu));
	SPECULAR = 0.30;
	vec3 nn = piega(n, q.pende + larga.pende * 0.6, 1.15 * (1.0 - 0.6 * smoothstep(40.0, 160.0, dist)));
	// il bordo smussato dei conci: la faccia si piega verso il giunto più vicino (in su o in giù)
	nn = normalize(nn + vec3(0.0, (fr < 0.5 ? -1.0 : 1.0), 0.0) * smusso * 0.30 * step(min(fr, 1.0 - fr) * 2.05, min(ff, 1.0 - ff) * w / 2.35));
	nn = normalize(nn - di_lato * sign(u) * sponda * 0.62 * davanti);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	// --- la notte: la linfa nelle vene, il suo riflesso sulla pietra vicina e un filo di luna sugli orli
	float sale = pow(clamp(1.0 - t, 0.0, 1.0), 1.35);
	float piede = exp(-max(pm.y, 0.0) / 6.5);
	float corsa = colpo < 1.0 ? 0.0 : exp(-pow((t - (colpo - 1.25) * 0.85) / 0.16, 2.0)) + 0.35 * smoothstep(1.15, 2.15, colpo) * exp(-max(colpo - 2.45, 0.0) * 1.6);
	float orlo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = linfa * luce * onda * davanti * ((0.10 + 1.55 * sale) * notte + corsa * mix(1.2, 2.6, notte)) * forza_linfa * (1.0 - 0.7 * al)
		+ (c + 0.015) * linfa * davanti * ((0.55 * piede + 0.16 * sale) * notte + 0.5 * corsa) * onda * forza_linfa
		+ vec3(0.34, 0.30, 0.80) * orlo * notte * 0.10 * (0.4 + 0.6 * COLOR.r)
		+ ALBEDO * rimbalzo(pm, nn, notte, bagnato) * mix(0.30, 1.0, COLOR.r) * 0.50 * (1.0 - 0.45 * foglia)
		+ oro_vivo(oro, nn, normalize(CAMERA_POSITION_WORLD - pm - centro), notte) * foglia * mix(0.35, 1.0, COLOR.r) * (0.75 + q.tono) * mix(0.30, 1.0, max(davanti, 1.0 - notte));      // (di notte la brace si riflette solo dalla parte del campo)
}

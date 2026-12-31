shader_type spatial;
// Il legno morto delle terre aperte (tools/effetti/oggetti.py): alberi secchi, ceppi, pali, aste, carri. La venatura sta nelle UV (metri attorno al ramo,
// metri lungo il ramo), perciò segue ogni curva. Dai colori dei vertici: R = quanta luce arriva nelle pieghe, G = 0 dov'è legno nudo (squarci, punte, tagli),
// B = quanto è spigolo, A = 0 il terzo materiale (`terzo`: il carbone del fulmine, la corda, la paglia).
// Come per le statue, il rumore si conta in metri dal piede dell'oggetto: nelle mappe lontane le coordinate sono a migliaia e si sgranerebbe.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 scorza : source_color = vec3(0.385, 0.345, 0.305);
uniform vec3 nudo : source_color = vec3(0.60, 0.53, 0.43);
uniform vec3 terzo : source_color = vec3(0.10, 0.09, 0.09);
uniform float terzo_arso = 1.0;          // 1 = carbone, spaccato a scaglie; 0 = corda, paglia
uniform float solchi = 1.0;              // quanto è solcata la corteccia; 0 = niente corteccia: pali, assi, manici
uniform float muschio = 0.55;
uniform float piede = 1.7;               // fin dove sale il muschio, in metri dall'origine della forma (per le cose basse: poco sopra terra)
uniform vec3 verde : source_color = vec3(0.20, 0.30, 0.11);
uniform float licheni = 0.6;
uniform float neve = 0.0;
global uniform float notte;
global uniform float bagnato;

varying vec3 ps;         // metri dal piede, con gli assi del mondo
varying vec3 nm;
varying float seme;

void vertex() {
	ps = mat3(MODEL_MATRIX) * VERTEX;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	seme = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917))) * 40.0;
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec3 q = ps + seme;
	vec3 n = normalize(nm);
	vec2 g = UV;
	float pieghe = COLOR.r, nuda = 1.0 - COLOR.g, spigolo = COLOR.b, altra = smoothstep(0.28, 0.72, 1.0 - COLOR.a);
	float vicino = 1.0 - smoothstep(8.0, 30.0, -VERTEX.z);             // da lontano la fibra fitta diventava una grana che brulica
	float grande = fbm3(q * 0.75);
	float media = rum3(q * 3.4 + 5.0);
	float storta = rum(vec2(g.x * 3.0 + seme, g.y * 1.4)) - 0.5;
	// una fibra più fitta dei punti dello schermo non si disegna: diventava una trama a trattini, e muovendosi brulicava
	float px = fwidth(g.x);
	vec4 nitida = 1.0 - smoothstep(vec4(0.30, 0.30, 0.30, 0.14), vec4(0.85, 0.85, 0.85, 0.45), px * vec4(131.0, 58.0, 27.0, 23.0));
	float fibra = 0.5 + ((rum(vec2(g.x * 58.0 + storta * 9.0, g.y * 2.6)) - 0.5) * 0.62 * nitida.y + (rum(vec2(g.x * 131.0, g.y * 6.0)) - 0.5) * 0.38 * nitida.x) * vicino;

	// la corteccia: costole lunghe che si intrecciano, coi solchi scuri in mezzo (le curve di livello di un rumore stirato: con le celle erano mattonelle)
	vec2 w = vec2(g.x * 13.0 + storta * 3.2, g.y * 1.5 + storta * 0.5 + seme);
	// (dove due radici si toccano le coordinate saltano dentro un triangolo solo: lì `px` è enorme e il solco si spegne, sennò lungo la piega correva una fila di trattini)
	float s1 = mix(0.36, abs(rum(w) - 0.5) * 2.0, 1.0 - smoothstep(0.22, 0.75, px * 13.0));
	float s2 = mix(0.36, abs(rum(w * vec2(2.1, 2.7) + 7.3) - 0.5) * 2.0, nitida.z);
	float solco = clamp((1.0 - smoothstep(0.0, 0.30, s1)) * (0.45 + 0.75 * grande) + (1.0 - smoothstep(0.0, 0.24, s2)) * 0.50 * media * vicino * nitida.w, 0.0, 1.0) * solchi * (1.0 - nuda) * (1.0 - altra);
	float costola = mix(1.0, 0.80 + 0.34 * s1 + 0.12 * s2, solchi);
	vec3 c = scorza * (0.64 + 0.52 * grande) * (0.82 + 0.34 * media) * costola * (0.72 + 0.56 * fibra);
	c = mix(c, c * vec3(1.12, 1.01, 0.86), smoothstep(0.45, 0.75, rum3(q * 1.3 + 9.0)));
	c = mix(c, c * vec3(0.88, 0.96, 1.10), smoothstep(0.50, 0.20, media));
	c *= mix(vec3(1.0), vec3(0.36, 0.34, 0.38), solco * 0.85);
	// i licheni: croste pallide dove batte poco il sole. Verso il bordo si sfarinano e sotto si vede la fibra: col bordo netto erano schizzi di vernice
	float ombroso = 0.45 + 0.55 * smoothstep(0.4, -0.6, n.z);
	float grana = rum3(q * 27.0);
	float crosta = fbm3(q * 5.4 + 31.0) + (0.26 * (grana - 0.5) + 0.16 * (fibra - 0.5)) * vicino;
	float chiazze = smoothstep(0.56, 0.74, crosta) * smoothstep(0.40, 0.66, grande) * ombroso * licheni * (1.0 - altra) * (1.0 - 0.7 * nuda);
	c = mix(c, vec3(0.37, 0.41, 0.31) * (0.62 + 0.30 * media + 0.34 * grana), chiazze * 0.62 * smoothstep(0.35, 0.8, pieghe));

	// il legno nudo: argento e miele, a righe lunghe, con le fessure del secco
	float riga = mix(0.5, rum(vec2(g.x * 27.0 + storta * 5.0, g.y * 0.85 + 3.0)), nitida.z);
	vec3 l = nudo * (0.70 + 0.40 * grande) * (0.66 + 0.40 * riga + 0.30 * fibra);
	l = mix(l, l * vec3(0.78, 0.84, 0.92), smoothstep(0.35, 0.75, media));
	float fessura = smoothstep(0.80, 0.90, rum(vec2(g.x * 19.0 + storta * 4.0, g.y * 0.62 + 11.0))) * vicino * nitida.w;
	l *= 1.0 - 0.66 * fessura;
	c = mix(c, l, nuda);

	// il terzo: carbone a scaglie col riflesso azzurro, oppure corda e paglia
	vec2 scaglia = celle(g * vec2(21.0, 13.0) + 5.0);
	float arso = terzo_arso * smoothstep(0.16, 0.0, scaglia.x);
	vec3 t = terzo * (0.72 + 0.55 * media) * mix(0.70 + 0.60 * fibra, 0.75 + 0.7 * scaglia.y, terzo_arso);
	t = mix(t, t * 0.35, arso);
	c = mix(c, t, altra);

	// spigoli consumati, pieghe scure (mai nere: nella notte l'albero diventava una sagoma)
	c = mix(c, c * 1.38 + 0.028, smoothstep(0.40, 0.90, spigolo) * (0.35 + 0.65 * media) * (1.0 - 0.6 * altra));
	c *= mix(vec3(0.34, 0.33, 0.40), vec3(1.0), smoothstep(0.10, 0.80, pieghe));

	// il muschio: al piede e sopra i rami, più fitto dalla parte in ombra
	float su = smoothstep(0.30, 0.85, n.y + 0.30 * (media - 0.5));
	float basso = smoothstep(piede, piede - max(0.25, piede * 0.94), ps.y + min(0.7, 0.25 + piede * 0.3) * (media - 0.5));
	float dove = smoothstep(0.44, 0.60, fbm3(q * 1.9 + 21.0));
	float mu = clamp((su * 0.75 + basso * 0.95) * dove * (0.45 + 0.55 * ombroso), 0.0, 1.0) * muschio * (1.0 - altra) * (1.0 - 0.55 * nuda);
	c = mix(c, verde * (0.62 + 0.70 * grana) * (0.75 + 0.5 * grande), mu);

	float ruvida = mix(0.95, mix(0.62, 0.9, 1.0 - terzo_arso), altra);
	float fiocca = 0.0;
	if (neve > 0.0) {
		fiocca = smoothstep(0.30, 0.58, n.y + 0.34 * (media - 0.5)) * neve * smoothstep(0.25, 0.6, pieghe);
		c = mix(c, vec3(0.80, 0.86, 0.95) * (0.90 + 0.12 * media), fiocca);
	}
	ALBEDO = c * (1.0 - 0.30 * bagnato * (1.0 - fiocca));
	ROUGHNESS = mix(mix(ruvida, 0.97, mu), 0.42, bagnato * 0.7 * (1.0 - fiocca));
	SPECULAR = 0.25;
	float alta = (1.0 - solco) * 1.0 + s1 * 0.4 * solchi * (1.0 - nuda) + fibra * 0.55 * (1.0 - altra * terzo_arso) - fessura * nuda * 0.9 - arso * altra * 0.7 + mu * 0.6 * media + fiocca * 0.8;
	NORMAL = rilievo(NORMAL, VERTEX, alta, 0.013 * (0.25 + 0.75 * vicino));
	// la luna sui bordi stacca il ramo dal cielo scuro
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	EMISSION = vec3(0.30, 0.40, 0.85) * bordo * notte * 0.15 * (0.3 + 0.7 * pieghe) * (0.45 + 0.55 * clamp(n.y + 0.5, 0.0, 1.0));
}

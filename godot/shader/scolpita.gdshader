shader_type spatial;
// Le statue scolpite (tools/effetti/statue.py): pietra dipinta che ha preso acqua e sole. Dai colori dei vertici: R = quanta luce arriva nelle pieghe,
// G = 0 dove il materiale è un altro (oro, gemma, il buio di un cappuccio), B = quanto è spigolo, A = 0 sulla rupe che regge la figura.
// Tutto si misura in metri del mondo ma contando dalla statua (nelle mappe lontane le coordinate sono a migliaia: il rumore si sgranerebbe).
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.40, 0.39, 0.42);
uniform vec3 rupe : source_color = vec3(0.24, 0.24, 0.27);        // la roccia sotto la tigre e il drago
uniform vec3 altro : source_color = vec3(0.62, 0.47, 0.20);       // il secondo materiale
uniform float altro_metallo = 0.8;
uniform float altro_ruvido = 0.38;
// ferro lasciato alla pioggia: 1 = il materiale principale (le spade piantate), 2 = il secondo (elmo e lame fra le ossa). Lì l'alfa dei vertici, fra 1 e 0,5, dice quanto è
// arrugginito; a zero è un'altra cosa: i sassi al piede (1) o il cuoio dell'impugnatura (2)
uniform int ferro = 0;
uniform vec3 cuoio : source_color = vec3(0.215, 0.145, 0.10);
uniform vec3 altro_luce : source_color = vec3(0.0);               // se fa luce (di notte tutta, di giorno `luce_giorno`: un terzo)
uniform float forza_luce = 0.0;
uniform float luce_giorno = 0.33;
uniform float alone = 0.0;          // pietre runiche: quanto il solco acceso rischiara la pietra attorno (lì l'alfa dei vertici non è la rupe ma quest'alone)
uniform float si_apre = 0.0;         // metri: le cose grandi come una casa, che vicino alla visuale spariscono intere (mi_copre_grande)
uniform float muschio = 0.5;
uniform vec3 verde : source_color = vec3(0.17, 0.27, 0.10);
uniform float colature = 0.6;       // le righe scure che lascia la pioggia
uniform float crepe = 0.5;
uniform float grana = 0.0;          // la pietra guardata da un passo: granelli e forellini (senza, le lapidi in ombra parevano di creta). Da lontano si spegne da sé
uniform float scrosta = 0.0;        // 1 = il primo colore è vernice sul legno: se ne va a scaglie, lungo la fibra
uniform float licheni = 0.0;        // croste pallide, e qualcuna ocra, che si sfarinano al bordo
uniform float metallo = 0.0;        // 1 = bronzo: patina verde nelle pieghe, lucido sugli spigoli
uniform float verderame = 1.0;      // quanta patina: poca dove il fuoco e le mani lo tengono pulito
uniform float lucida = 0.0;         // giada, pietra levigata
uniform float sporco = 0.0;         // ossa: quanto le ha macchiate la terra
uniform float neve = 0.0;           // sull'Altopiano, dove il terreno è bianco
uniform float luna = 0.0;           // ossa: quanto trattengono il chiaro di luna (pallide come sono, di notte sparivano nel buio)
uniform vec4 fiamma = vec4(0.0);    // una fiamma che la rischiara da vicino, senza una luce vera: dove sta (metri della statua) e fin dove arriva (0 = nessuna)
uniform vec3 fiamma_colore : source_color = vec3(0.4, 0.8, 1.0);
uniform float fiamma_giorno = 0.7;    // quanto ne resta a mezzogiorno (di notte 4,2): 0 per i chiarori che di giorno non devono esserci
// una mano che si stringe (tempio): quota e posto delle nocche (y, z, metri della statua); w = 0 si muove chi sta sopra le nocche, 1 chi sta oltre. `stretta`: di quanto si chiude, in radianti
uniform vec4 nocche = vec4(0.0);
uniform float stretta = 0.0;
uniform float velo : hint_range(0.0, 1.0) = 0.0;      // alabastro: quanto la luce della fiamma passa dall'altra parte
// la pietra dipinta (texture/pietra.png, tools/godot/pietra_dipinta.py) stesa sui tre piani: colpi di scalpello, scaglie, buchi, licheni. Per le cose grandi, che si toccano col naso
uniform sampler2D pelle : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float forza_pelle = 0.0;    // 0 = niente
uniform float lato_pelle = 2.4;     // metri coperti da un riquadro
// i muri fatti di conci: altezza della fila e lunghezza della pietra. Gli stessi numeri con cui li ha scolpiti rovine.py: le fughe dipinte cadono in quelle vere, e ogni pietra ha
// il suo tono e il suo pezzo di pelle. `tondo`: dove il muro gira attorno a un centro (x, z), fin dove, e il raggio su cui si contano le pietre (torri e torrette)
uniform vec2 corsi = vec2(0.0);
uniform vec4 tondo = vec4(0.0);
global uniform float notte;

varying vec3 ps;       // metri dalla base della statua, con gli assi del mondo
varying vec3 nm;
varying float seme;
varying vec3 alla_fiamma;
varying vec3 normale_sua;
varying vec3 suo;      // metri della cosa com'è stata scolpita, prima di girarla e stirarla

// Gli stessi rumori di rum3 e fbm3 con la loro pendenza: xyz = quanto crescono lungo i tre assi, w = il valore.
vec4 rum3p(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f), du = 6.0 * f * (1.0 - f);
	float a = h31(i), b = h31(i + vec3(1, 0, 0)), c = h31(i + vec3(0, 1, 0)), d = h31(i + vec3(1, 1, 0));
	float e = h31(i + vec3(0, 0, 1)), g = h31(i + vec3(1, 0, 1)), h = h31(i + vec3(0, 1, 1)), k = h31(i + vec3(1, 1, 1));
	float k4 = a - b - c + d, k5 = a - c - e + h, k6 = a - b - e + g, k7 = b + c + e + k - a - d - g - h;
	vec3 lati = vec3(b, c, e) - a;
	return vec4(du * (lati + u.yzx * vec3(k4, k5, k6) + u.zxy * vec3(k6, k4, k5) + k7 * u.yzx * u.zxy),
		a + dot(lati, u) + k4 * u.x * u.y + k5 * u.y * u.z + k6 * u.z * u.x + k7 * u.x * u.y * u.z);
}
vec4 fbm3p(vec3 p) {
	return rum3p(p) * 0.5 + rum3p(p * 2.03 + 7.1) * vec4(vec3(0.3 * 2.03), 0.3) + rum3p(p * 4.1 + 3.7) * vec4(vec3(0.2 * 4.1), 0.2);
}

void vertex() {
	if (stretta != 0.0) {
		float quanto = nocche.w < 0.5 ? smoothstep(nocche.x - 0.05, nocche.x + 0.30, VERTEX.y) * step(0.95, VERTEX.z) : smoothstep(nocche.y - 0.10, nocche.y + 0.35, VERTEX.z);
		float seno = sin(stretta * quanto), coseno = cos(stretta * quanto);
		vec2 via = VERTEX.yz - nocche.xy;
		VERTEX.yz = nocche.xy + vec2(via.x * coseno + via.y * seno, via.y * coseno - via.x * seno);
		NORMAL.yz = vec2(NORMAL.y * coseno + NORMAL.z * seno, NORMAL.z * coseno - NORMAL.y * seno);
	}
	ps = mat3(MODEL_MATRIX) * VERTEX;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	alla_fiamma = fiamma.xyz - VERTEX;
	normale_sua = NORMAL;
	suo = VERTEX;
	seme = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917))) * 40.0;
}

// Fondo grigio bruno, il filo e gli spigoli ancora lucidi, la ruggine a chiazze nelle cavità e dov'è più `vecchio`. `fatto`: quanto è metallo, quanto è ruvido.
// Il rumore si gira e si storce: dritto sugli assi, sulle facce piatte delle lame, veniva a quadretti. Ma di poco: storto molto si ripiega, e la ruggine faceva le volute della carta marmorizzata.
vec3 ferro_antico(vec3 q, float fitta, float pieghe, float spigolo, float vecchio, float media, out vec2 fatto) {
	vec3 w = mat3(vec3(0.36, 0.48, -0.80), vec3(-0.80, 0.60, 0.0), vec3(0.48, 0.64, 0.60)) * q * fitta;
	vec3 storta = vec3(rum3(w * 0.8 + 3.0), rum3(w * 0.8 + 11.0), rum3(w * 0.8 + 23.0)) - 0.5;
	float nube = fbm3(w + storta * 0.7);
	float buchi = fbm3(w * 4.7 + storta * 0.6 + 9.0);
	float filo = smoothstep(0.30, 0.80, spigolo) * (0.60 + 0.40 * smoothstep(0.30, 0.60, nube));
	float rug = smoothstep(0.54, 0.80, nube + 0.42 * (1.0 - pieghe) + 0.20 * vecchio + 0.38 * (buchi - 0.5) - 0.18 * filo);
	vec3 nudo = mix(vec3(0.088, 0.083, 0.084), vec3(0.172, 0.166, 0.166), media) * (0.70 + 0.60 * buchi);
	nudo = mix(nudo, vec3(0.42, 0.43, 0.46), filo * (0.55 + 0.45 * buchi));
	vec3 ruggine = mix(vec3(0.050, 0.028, 0.020), vec3(0.165, 0.074, 0.036), smoothstep(0.30, 0.72, buchi)) * (0.75 + 0.5 * media);
	fatto = vec2(mix(mix(0.35, 0.72, filo), 0.0, rug), mix(mix(0.50, 0.30, filo), 0.93, rug));
	return mix(nudo, ruggine, rug * 0.92) * mix(0.40, 1.0, smoothstep(0.10, 0.75, pieghe));
}

// Una riga d'acqua che scende: fitta di traverso, lunghissima in giù, e solo a tratti.
float cola(vec2 p) {
	return smoothstep(0.55, 0.80, rum(vec2(p.x * 5.5, p.y * 0.45))) * smoothstep(0.35, 0.65, rum(vec2(p.x * 1.3 + 3.0, p.y * 0.3 + 5.0)));
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (si_apre > 0.0 ? mi_copre_grande(mondo, CAMERA_POSITION_WORLD, si_apre) : mi_copre(mondo, CAMERA_POSITION_WORLD)) discard;
	vec3 q = ps + seme;
	float pieghe = COLOR.r, pietra_qui = COLOR.g, spigolo = COLOR.b, sotto = 1.0 - COLOR.a;
	vec3 n = normalize(nm);
	float grande = fbm3(q * 0.9);
	vec4 media_p = fbm3p(q * 3.1 + 4.0), fine_p = rum3p(q * 23.0);
	float media = media_p.w, fine = fine_p.w;
	// (gli assi girati: dritto sulle facce piane il rumore fitto viene a quadretti)
	mat3 gira = mat3(vec3(0.36, 0.48, -0.80), vec3(-0.80, 0.60, 0.0), vec3(0.48, 0.64, 0.60));
	vec3 qg = gira * q;
	float quale = ferro == 1 ? smoothstep(0.60, 0.95, sotto) : sotto;
	vec3 nudo_qui = rupe;
	float scaglia = 0.0;
	if (scrosta > 0.0) {
		// la vernice vecchia se ne va a scaglie lunghe come la fibra (le assi stanno in piedi); `sotto` dice quanto è consumata lì
		float vicino = smoothstep(0.0075, 0.0030, 0.85 * max(length(dFdx(ps)), length(dFdy(ps))));
		float fibra = fbm3(vec3(q.x, q.y * 0.18, q.z) * 34.0), fitta = (rum3(vec3(q.x, q.y * 0.23, q.z) * 150.0) - 0.5) * vicino;
		float nuda = smoothstep(0.475, 0.525, sotto + 0.62 * (fibra - 0.5) + 0.20 * fitta);
		quale = mix(quale, nuda, scrosta);
		nudo_qui *= 0.72 + 0.56 * fibra;
		scaglia = 4.0 * nuda * (1.0 - nuda) * scrosta;
	}
	// pennellate larghe: la stessa pietra, più calda e più fredda
	vec3 c = mix(colore, nudo_qui, quale) * (0.70 + 0.46 * grande) * (0.86 + 0.26 * media) * (1.0 - 0.35 * scaglia);
	c = mix(c, c * vec3(1.10, 1.02, 0.88), smoothstep(0.45, 0.70, rum3(q * 1.7 + 9.0)));
	c = mix(c, c * vec3(0.86, 0.94, 1.12), smoothstep(0.55, 0.30, media));
	c *= 0.93 + 0.12 * fine;
	// quanti metri copre un punto dello schermo
	float passo = 0.85 * max(length(dFdx(ps)), length(dFdy(ps)));
	// i conci
	float fuga = 0.0, tono = 0.0;
	vec3 storta = vec3(0.0), salto = vec3(0.0);
	if (corsi.x > 0.0) {
		vec3 ns = normalize(normale_sua);
		vec2 attorno = suo.xz - tondo.xy;
		float u = length(attorno) < tondo.z ? atan(attorno.x, attorno.y) * tondo.w : (abs(ns.x) > abs(ns.z) ? suo.z : suo.x);
		float fila = floor(suo.y / corsi.x), sf = 0.5 * mod(fila, 2.0);
		float col = floor(u / corsi.y + sf);
		float orlo = min(corsi.x * 0.5 - abs(suo.y - (fila + 0.5) * corsi.x), corsi.y * 0.5 - abs(u - (col + 0.5 - sf) * corsi.y));
		float pixel = max(length(dFdx(suo)), length(dFdy(suo)));
		float muro = smoothstep(0.80, 0.55, abs(ns.y)) * (1.0 - sotto) * pietra_qui;
		float larga = max(0.030, pixel * 1.5);
		fuga = smoothstep(larga, 0.0, orlo + 0.012 * (media - 0.5)) * min(1.0, 0.045 / larga) * muro;
		vec3 dado = fract(sin(vec3(dot(vec2(fila, col), vec2(12.98, 78.23)), dot(vec2(fila, col), vec2(39.34, 11.13)), dot(vec2(fila, col), vec2(73.15, 52.23))) + seme) * 43758.5453);
		tono = (dado.x - 0.5) * muro;
		storta = (dado - 0.5) * 0.11 * muro;
		salto = floor(dado * 16.0) * 0.37 * muro;
		c = mix(c, c * mix(vec3(1.12, 1.03, 0.88), vec3(0.88, 0.98, 1.10), dado.y), 0.55 * muro) * (1.0 + 0.42 * tono);
	}
	float alto_pelle = 0.5;
	if (forza_pelle > 0.0) {
		vec3 pesi = pow(abs(n), vec3(7.0));
		pesi /= pesi.x + pesi.y + pesi.z;
		vec3 w = q / lato_pelle, wx = dFdx(w), wy = dFdy(w);
		w += salto;
		vec4 t = textureGrad(pelle, w.zy, wx.zy, wy.zy) * pesi.x + textureGrad(pelle, w.xz, wx.xz, wy.xz) * pesi.y + textureGrad(pelle, w.xy, wx.xy, wy.xy) * pesi.z;
		c *= mix(vec3(1.0), t.rgb * 4.4, forza_pelle * pietra_qui * (1.0 - 0.6 * sotto));
		alto_pelle = mix(0.5, t.a, forza_pelle * pietra_qui);
	}
	c *= 1.0 - 0.62 * fuga;
	float granelli = 0.0;
	vec3 pende = vec3(0.0);             // la pendenza di granelli e forellini
	float da_vicino = grana * pietra_qui * smoothstep(0.0095, 0.0035, passo);
	if (da_vicino > 0.0) {
		vec4 gr = rum3p(qg * 62.0), fo = rum3p(qg * 34.0 + 17.0);
		float dove = smoothstep(0.40, 0.60, media) * da_vicino, giu_li = clamp((fo.w - 0.72) / 0.18, 0.0, 1.0);
		granelli = (gr.w - 0.5) * da_vicino;
		pende = (gr.xyz * (62.0 * 0.08 * da_vicino) - fo.xyz * (34.0 * 0.11 * 33.3 * giu_li * (1.0 - giu_li) * dove)) * gira;
		c *= 1.0 + 0.34 * granelli + 0.26 * (rum3(qg * 137.0 + 7.0) - 0.5) * grana * pietra_qui * smoothstep(0.0032, 0.0016, passo);
		c *= 1.0 - 0.45 * giu_li * giu_li * (3.0 - 2.0 * giu_li) * dove;
	}
	// gli spigoli consumati schiariscono, le pieghe si riempiono di sporco
	c = mix(c, c * 1.42 + 0.035, smoothstep(0.35, 0.85, spigolo) * (0.35 + 0.65 * media));
	c *= mix(vec3(0.30, 0.30, 0.38), vec3(1.0), smoothstep(0.12, 0.78, pieghe));
	// la giada: cupa dov'è spessa, chiara e accesa sugli orli sottili
	float giada = lucida * (1.0 - sotto);
	c = mix(c, c * mix(vec3(0.34, 0.50, 0.56), vec3(1.10, 1.14, 1.0), smoothstep(0.55, 1.0, pieghe) * 0.45 + smoothstep(0.30, 0.75, spigolo) * 0.55), giada);
	// le colature: righe scure che scendono dove la superficie è a picco
	float giu = 1.0 - abs(n.y);
	// (due piani mescolati secondo la faccia: una coordinata sola, girata con la normale che cambia un poco da un vertice all'altro, disegnava curve di livello su tutta la pietra)
	vec2 verso = pow(abs(n.zx), vec2(3.0)) + 1e-4;
	float riga = dot(verso / (verso.x + verso.y), vec2(cola(q.xy), cola(q.zy)));
	c = mix(c, c * vec3(0.44, 0.45, 0.50), riga * giu * colature);
	if (sporco > 0.0) {
		float terra = max(smoothstep(0.44, 0.66, fbm3(q * 3.3 + 13.0)) * 0.85, smoothstep(0.26, 0.0, ps.y + 0.10 * (media - 0.5)));
		c = mix(c, c * vec3(0.50, 0.38, 0.25) * (0.85 + 0.4 * fine), clamp(terra + 0.5 * smoothstep(0.7, 0.3, pieghe), 0.0, 1.0) * sporco * (1.0 - sotto));
	}
	// crepe sottili, mai meno di un pixel e mezzo. Il pixel si misura sui metri, non sulle celle, la cui derivata salta sul filo e dove cambia il piano (lì niente crepa); e nascono e
	// si spengono con un rumore continuo: accese cella per cella ne restava spesso mezza, e il gradino in mezzo disegnava un tratteggio a scacchi
	vec2 v = celle(piano(q, n) * 0.85 + media * 0.5);
	float largo = max(0.012, passo * 1.6);
	float crepa = smoothstep(largo, 0.0, v.x) * smoothstep(0.43, 0.57, rum3(q * 1.25 + 31.0)) * (0.012 / largo) * crepe * step(fwidth(v.x), passo * 8.0);
	c *= max(0.15, 1.0 - 0.72 * crepa * (grana > 0.0 ? 1.9 : 1.0));          // con la grana è una fessura scura senza rilievo: sulle facce in ombra il labbro acceso faceva una cucitura chiara
	float li_qui = licheni * pietra_qui * smoothstep(0.050, 0.028, passo);
	if (li_qui > 0.0) {
		float crosta = fbm3(qg * 6.8 + 31.0) + 0.22 * (fine - 0.5) + 0.20 * granelli;
		float li = smoothstep(0.55, 0.66, crosta) * smoothstep(0.42, 0.60, fbm3(qg * 1.25 + 41.0)) * smoothstep(0.35, 0.80, pieghe) * li_qui;
		vec3 tinta = mix(vec3(0.235, 0.255, 0.180), vec3(0.245, 0.165, 0.062), smoothstep(0.60, 0.70, rum3(qg * 2.3 + 5.0)));
		c = mix(c, tinta * (0.70 + 0.45 * fine + 0.5 * granelli), li * 0.72);
	}
	float ruvida = mix(0.92, 0.32, giada), met = 0.0;
	if (metallo > 0.0) {
		float patina = clamp(smoothstep(0.40, 0.72, media) * 0.8 * verderame + smoothstep(0.75, 0.25, pieghe) * (0.4 + 0.6 * verderame) * smoothstep(0.0, 0.10, verderame), 0.0, 1.0);
		c = mix(c * 1.15, vec3(0.16, 0.40, 0.34) * (0.7 + 0.5 * grande), patina * 0.75);
		met = metallo * mix(0.85, 0.05, patina);
		ruvida = mix(0.36, 0.85, patina);
	}
	vec2 fatto = vec2(0.0);
	if (ferro == 1) {
		float sasso = smoothstep(0.60, 0.95, sotto);
		vec3 cf = ferro_antico(q, 3.2, pieghe, spigolo, clamp(sotto * 2.0, 0.0, 1.0), media, fatto);
		c = mix(cf, c, sasso);
		met = fatto.x * (1.0 - sasso);
		ruvida = mix(fatto.y, ruvida, sasso);
	}
	// il secondo materiale
	float al = 1.0 - pietra_qui, met2 = altro_metallo, ruvida2 = altro_ruvido;
	vec3 ca = altro * (0.75 + 0.4 * media) * mix(0.45, 1.0, pieghe);
	if (ferro == 2) {
		float fascia = smoothstep(0.55, 0.95, sotto);
		ca = mix(ferro_antico(q, 9.0, pieghe, spigolo, clamp(sotto * 2.0, 0.0, 1.0), media, fatto), cuoio * (0.62 + 0.6 * fine) * mix(0.35, 1.0, pieghe), fascia);
		met2 = fatto.x * (1.0 - fascia);
		ruvida2 = mix(fatto.y, 0.80, fascia);
	}
	c = mix(c, ca, al);
	met = mix(met, met2, al);
	ruvida = mix(ruvida, ruvida2, al);
	// il muschio: dove la pietra guarda in su e nelle pieghe in basso, a chiazze
	float su = smoothstep(0.35, 0.80, n.y + 0.28 * (media - 0.5));
	float basso = smoothstep(1.6, 0.0, ps.y) * smoothstep(0.75, 0.35, pieghe);
	float chiazza = smoothstep(0.38, 0.60, fbm3(q * 1.6 + 21.0));
	float mu = clamp(su * chiazza + basso * 0.8 * chiazza, 0.0, 1.0) * muschio * pietra_qui;
	if (ferro == 1) mu *= mix(0.12, 1.0, smoothstep(0.60, 0.95, sotto));
	c = mix(c, verde * (0.65 + 0.75 * fine) * (0.8 + 0.4 * grande), mu);
	if (neve > 0.0) {
		float fiocca = smoothstep(0.34, 0.60, n.y + 0.30 * (media - 0.5)) * neve * smoothstep(0.22, 0.55, pieghe);
		c = mix(c, vec3(0.80, 0.86, 0.95) * (0.90 + 0.12 * media), fiocca);
		mu = max(mu, fiocca);
	}
	ALBEDO = c;
	ROUGHNESS = mix(ruvida, 0.96, mu);
	METALLIC = met * (1.0 - mu);
	SPECULAR = 0.28;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * storta, 0.0)).xyz);
	NORMAL = rilievo(NORMAL, VERTEX, (grana > 0.0 ? 0.0 : media * 0.55 + fine * 0.20 + mu * 0.5 * fine - crepa * 0.8 * smoothstep(0.0055, 0.0025, passo)) + (alto_pelle - 0.5) * 1.5 - fuga * 0.9, 0.028);
	if (grana > 0.0) {
		// con la grana, la pendenza vera del rumore: `rilievo` la legge sullo schermo a blocchi di due punti, e le facce in controluce si coprivano di trattini
		pende += media_p.xyz * (3.1 * 0.55) * smoothstep(0.035, 0.015, passo) + fine_p.xyz * (23.0 * (0.20 + 0.5 * mu)) * smoothstep(0.016, 0.007, passo);
		vec3 pv = (VIEW_MATRIX * vec4(pende, 0.0)).xyz;
		NORMAL = normalize(NORMAL - 0.028 * (pv - NORMAL * dot(NORMAL, pv)));
	}
	// di notte un filo di luna sui bordi stacca la figura dal buio
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	EMISSION = vec3(0.30, 0.40, 0.85) * bordo * notte * 0.13 * (0.3 + 0.7 * pieghe) * (0.5 + 0.5 * clamp(n.y + 0.4, 0.0, 1.0))
		+ altro_luce * forza_luce * al * mix(luce_giorno, 1.0, notte) * (0.8 + 0.2 * sin(TIME * 1.7 + seme));
	if (luna > 0.0) EMISSION += c * vec3(0.62, 0.74, 1.0) * luna * notte * (1.0 - al) * pieghe * (0.35 + 0.65 * clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
	if (alone > 0.0) EMISSION += altro_luce * alone * sotto * sotto * notte * (0.35 + c) * (0.8 + 0.2 * sin(TIME * 1.7 + seme));
	if (fiamma.w > 0.0) {
		float lontana = length(alla_fiamma);
		float verso_lei = dot(alla_fiamma / max(lontana, 0.001), normalize(normale_sua));
		// (alle facce di sbieco ne arriva un poco lo stesso; a quelle dall'altra parte niente, sennò il lume della nicchia macchiava di rosso il retro della lapide)
		float arriva = pow(clamp(1.0 - lontana / fiamma.w, 0.0, 1.0), 1.8) * (0.12 * mix(smoothstep(-0.75, -0.40, verso_lei), 1.0, velo) + 0.88 * clamp(verso_lei * 0.85 + 0.15, 0.0, 1.0) + velo * clamp(0.35 - verso_lei, 0.0, 1.0) * (0.45 + 0.75 * pieghe));
		EMISSION += (c + 0.02) * fiamma_colore * arriva * mix(fiamma_giorno, 4.2, notte) * (0.86 + 0.09 * sin(TIME * 9.0 + seme) + 0.05 * sin(TIME * 23.0 + seme * 3.0));
	}
}

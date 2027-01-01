// Mantello dipinto delle bestie dei mostri (tools/blender/mostri.py): ogni parte ha il suo colore (casella in UV.x),
// occlusione dipinta (UV2.y) e curvatura (UV.y, 0,5 = piatto) scuriscono gli incavi e schiariscono gli spigoli;
// sopra, il disegno del mantello calcolato nello spazio del modello a bestia ferma: dorso scuro, ventre chiaro, ciuffi, strisce, sella.
// Le bestie scolpite (tools/effetti/belve.py) portano in più, nel colore del vertice, il verso del pelo (rgb) e quanto si è vicini alla punta della
// ciocca (a), e in UV2.x il tono del mantello (0 = criniera, 0,5 = pelo, 1 = ventre): per loro il pelo è dipinto a pennellate che lo seguono. Le altre
// il colore del vertice non ce l'hanno (vale bianco, che non è un verso): restano com'erano.
#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.45, 0.43, 0.42);     // pelo
uniform vec3 ventre : source_color = vec3(0.0);                   // nero = ricavato dal pelo
uniform vec3 criniera : source_color = vec3(0.0);                 // nero = pelo più scuro
uniform vec3 scuro : source_color = vec3(0.08, 0.06, 0.06);       // naso, zoccoli, arcata della scimmia
uniform vec3 occhi : source_color = vec3(0.95, 0.65, 0.15);
uniform float occhi_luce = 1.6;                                   // gli occhi dei mostri brillano
uniform vec3 zanne : source_color = vec3(0.86, 0.8, 0.66);
uniform vec3 interno : source_color = vec3(0.45, 0.2, 0.2);
uniform vec3 faccia : source_color = vec3(0.78, 0.45, 0.4);
uniform vec3 cristallo : source_color = vec3(0.3, 0.9, 0.6);
uniform vec3 metallo : source_color = vec3(0.32, 0.33, 0.36);
uniform vec3 artigli : source_color = vec3(0.12, 0.1, 0.09);
uniform float strisce = 0.0;       // mantello tigrato
uniform float sella = 0.0;         // sella scura sul dorso (lupi del branco, sciacalli)
uniform float mezzaluna = 0.0;     // mezzaluna chiara sul petto (orso)
uniform vec3 segni : source_color = vec3(0.05, 0.04, 0.04);      // colore di strisce e sella
uniform float segni_luce = 0.0;    // le strisce brillano (tigri spettrali, élite)
uniform float ventre_luce = 0.0;   // il ventre brilla (orso dal ventre di giada)
uniform float usa_ombre = 1.0;     // 0 per i modelli senza occlusione dipinta

// solo le bestie scolpite (tools/effetti/belve.py)
uniform float tigrato = 0.0;       // mantello da tigre vero (solo sulla tigre scolpita: i segni della testa stanno dov'è la sua): strisce nere, e dentro quelle grosse arde `segni`
uniform float segni_pieni = 0.0;   // 1 = la striscia è tutta luce, senza il nero attorno (tigre spettrale)
uniform float filtra = 0.0;        // la luce del ventre esce anche fra una ciocca e l'altra, sui fianchi e sul petto (orso dal ventre di giada): di notte si vede da ogni parte
uniform float giada = 0.0;         // pelle di pietra dura invece del pelo (leone di giada): liscia, torbida dentro, spaccata e risaldata: le crepe sono piene del colore dei `segni`, e di notte si accendono
global uniform float notte;
uniform float pennello = 1.0;      // quanto si vedono le pennellate del pelo
uniform vec3 punte : source_color = vec3(0.0);                    // punte delle ciocche di un altro colore, brina o cenere (nero = no)
uniform float raso = 0.0;          // pelo raso (tigre, leone): pennellate corte e fini, e dorso e ventre non si mescolano a macchie
uniform float umida = 0.0;         // la casella della faccia è un naso bagnato (il disco del cinghiale) e pelle viva (i suoi graffi)
uniform float fuoco = 0.0;         // la casella del cristallo è fiamma: guizza, chiara in mezzo e del suo colore all'orlo; non fa ombra (le volpi)
uniform float ruggine = 0.0;       // la casella del metallo è ferro battuto: annerito, con la ruggine che cola dagli incavi, lustro sugli spigoli e dove striscia
uniform float coriacea = 0.0;      // mani e piedi nudi (scimmie): le parti scure sono pelle asciutta e grinzosa, non un naso bagnato, e sotto questa altezza (metri, a bestia
                                   // ferma) il pelo sfuma nel loro colore: con l'orlo netto parevano guanti
uniform float tizzone = 0.0;       // il pelo è carbone che arde in fondo (cane di brace): fra una ciocca e l'altra si vede la brace, del colore dei `segni`, a chiazze che si spostano piano; e la gola è accesa
instance uniform float vivo = 1.0;    // i fuochi di chi muore (Bestia._lumi): da 1 a 0 si raccolgono sopra di lei e si spengono

const float TRATTI = 46.0;
varying vec3 pl;
varying vec3 nl;
varying vec4 ciocca;               // verso del pelo a bestia ferma, e quanto si è vicini alla punta
varying flat float scolpita;
varying flat float v_tratti;         // quanti tratti di pelo stanno in un metro di bestia ferma: a figura ingrandita di più, così a schermo sono tutti larghi uguale
varying float centro;               // la superficie vista di faccia (1) o di taglio (0): una fiamma è chiara in mezzo e del suo colore all'orlo

void vertex() {
	// i baffi (casella dei denti, tono alto): più sottili di mezzo punto dello schermo sarebbero puntini che ballano, e allora non si disegnano
	if (UV2.x > 0.85 && floor(UV.x * 16.0) == 4.0 && -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z > 0.0020 * length(MODEL_MATRIX[0].xyz) * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) VERTEX = vec3(0.0);
	// dove sta e da che parte guarda il vertice a bestia ferma (Mostri._da_ferma): col vertice di adesso il disegno scorre sul corpo che si muove
	bool ferma = dot(CUSTOM1.xyz, CUSTOM1.xyz) > 0.25;          // una mesh senza le dà a zero
	pl = ferma ? CUSTOM0.xyz : VERTEX;
	nl = ferma ? CUSTOM1.xyz : NORMAL;
	scolpita = step(COLOR.r + COLOR.g + COLOR.b, 2.9);
	v_tratti = TRATTI * exp2(floor(2.0 * log2(max(length(MODEL_MATRIX[0].xyz), 0.25)) + 0.5) * 0.5);
	ciocca = vec4(COLOR.rgb * 2.0 - 1.0, COLOR.a);
	centro = abs(dot(normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz), normalize(MODELVIEW_NORMAL_MATRIX * NORMAL)));
	if (fuoco > 0.5 && floor(UV.x * 16.0) == 8.0) {
		// guizza, tanto di più quanto si è in alto nella fiamma (UV.y); e non fa ombra: mentre si disegnano le ombre la visuale è quella della luce, non quella
		// di chi guarda, e lui sta raccolto dentro il corpo
		float su = (UV.y - 0.5) * 2.0, onda = su * 4.2 - TIME * 6.5 + pl.x * 9.0 + pl.z * 7.0;
		VERTEX += vec3(sin(onda), 0.0, cos(onda * 0.83 + 1.7)) * su * su * 0.034 + vec3(0.0, su * 0.024 * sin(TIME * 4.1 + pl.x * 11.0 + pl.z * 5.0), 0.0);
		VERTEX = distance(INV_VIEW_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) > 0.01 ? vec3(0.0, 0.5, 0.0) : mix(vec3(0.0, 1.25, 0.0), VERTEX, vivo);
	}
}

// colore della parte; pelo = quanto è mantello (0 per denti, occhi, metallo...); em = luce propria
vec3 colore_parte(float slot, out float pelo, out vec3 em, out float rough, out float metal) {
	pelo = 0.0;
	em = vec3(0.0);
	rough = 0.9;
	metal = 0.0;
	vec3 v = ventre.r + ventre.g + ventre.b > 0.0 ? ventre : colore * 1.45 + 0.06;
	vec3 cr = criniera.r + criniera.g + criniera.b > 0.0 ? criniera : colore * 0.6;
	if (slot < 0.5) { pelo = 1.0; return colore; }
	if (slot < 1.5) { pelo = 0.6; em = v * ventre_luce; return v; }
	if (slot < 2.5) { rough = 0.6; return scuro; }
	if (slot < 3.5) { em = occhi * occhi_luce; rough = 0.2; return occhi; }
	if (slot < 4.5) { rough = 0.4; return zanne; }
	if (slot < 5.5) { pelo = 1.3; return cr; }
	if (slot < 6.5) { rough = 0.5; return interno; }
	if (slot < 7.5) { pelo = 0.15; rough = 0.7; return faccia; }
	if (slot < 8.5) { em = cristallo * 1.4; rough = 0.15; return cristallo; }
	if (slot < 9.5) { rough = 0.35; metal = 0.8; return metallo; }
	rough = 0.45;
	return artigli;
}

// Peli dipinti: rumore stirato lungo il verso `d` (la media di `2n + 1` assaggi lungo il pelo, uno ogni `passo` metri), fitto `f` per metro.
// `passo * f` sta attorno a mezzo: più rado, le copie si vedono e vengono righe di traverso.
float peli(vec3 p, vec3 d, float f, float passo, int n, float forza) {
	float s = 0.0, tot = 0.0;
	for (int i = -n; i <= n; i++) {
		float w = 1.0 - abs(float(i)) / (float(n) + 1.6);
		s += rum3((p + d * (float(i) * passo)) * f) * w;
		tot += w;
	}
	return clamp((s / tot - 0.5) * forza + 0.5, 0.0, 1.0);
}

// Il pelo a tratti: mattoncini larghi due centimetri e lunghi sei, stesi lungo il verso del pelo e sfalsati da una fila all'altra. Torna il centro del tratto (a bestia ferma) e un numero suo.
// Le pennellate lisce di prima, coi pochi toni dello stile antico, si fondevano in chiazze piatte da cartone animato: così invece è pelo anche con tre toni soli.
vec3 tratto(vec3 p, vec3 d, float fitto, out float caso) {
	vec3 n = normalize(nl), a = abs(d - n * dot(d, n)) * (1.02 - n * n);
	int lungo = a.z >= max(a.x, a.y) ? 2 : (a.y >= a.x ? 1 : 0);
	vec3 q = lungo == 2 ? p : (lungo == 1 ? p.zxy : p.yzx), f = vec3(fitto, fitto, fitto * 0.34);
	vec2 fila = floor(q.xy * f.xy);
	float via = h21(fila + 3.0), k = floor(q.z * f.z + via);
	caso = h31(vec3(fila, k) + 5.0);
	q = vec3((fila + 0.5) / f.xy, (k + 0.5 - via) / f.z);
	return lungo == 2 ? q : (lungo == 1 ? q.yzx : q.zxy);
}

// Il mantello delle bestie scolpite: il tono sfuma dalla criniera al ventre a pennellate, le radici sono scure e le punte prendono luce. Il pelo fitto
// sparisce da lontano, prima di sfarfallare (e lì non si calcola). `alto`: quanto sporge il pelo dipinto.
vec3 mantello_scolpito(vec3 base, float tono, out float alto) {
	vec3 v = ventre.r + ventre.g + ventre.b > 0.0 ? ventre : colore * 1.45 + 0.06;
	vec3 cr = criniera.r + criniera.g + criniera.b > 0.0 ? criniera : colore * 0.45;
	vec3 d = normalize(ciocca.xyz + 1e-4);
	float px = length(fwidth(pl)), caso = 0.5, fitto = v_tratti * mix(1.0, 1.35, raso);
	float nitido = pennello * (1.0 - smoothstep(0.55, 1.30, px * fitto));          // da lontano i tratti non si distinguono: resta il tono
	vec3 q = pl;
	if (nitido > 0.0) q = tratto(pl, d, fitto, caso);
	caso = mix(0.5, caso, nitido);
	float grosso = mix(0.5, clamp((rum3(q * mix(26.0, 40.0, raso)) - 0.5) * 1.7 + 0.5, 0.0, 1.0), pennello);
	float t = tono + (grosso - 0.5) * mix(0.34, 0.10, raso) + (caso - 0.5) * mix(0.20, 0.10, raso) + (fbm3(q * 5.0) - 0.5) * mix(0.16, 0.05, raso);
	vec3 c = mix(cr, base, smoothstep(0.02, 0.42, t));
	c = mix(c, v, smoothstep(mix(0.54, 0.61, raso), mix(0.92, 0.86, raso), t));          // sul pelo raso l'orlo del ventre è più netto: sfumato, sulle zampe veniva pezzato
	float punta = clamp(ciocca.w + (grosso - 0.5) * 0.30 + (caso - 0.5) * 0.45, 0.0, 1.0);
	alto = clamp(grosso * 0.45 + caso * 0.55, 0.0, 1.0);
	c *= mix(0.46, 1.16, smoothstep(0.20, 0.95, punta)) * (0.62 + 0.24 * grosso + 0.52 * caso * caso);
	c *= mix(1.0, mix(0.62, 1.12, smoothstep(-0.55, 0.70, nl.y)), raso);                 // dove il pelo è raso la luce dall'alto si dipinge sui muscoli: sopra chiari, sotto scuri
	return punte.r + punte.g + punte.b > 0.0 ? mix(c, punte * (0.75 + 0.5 * caso), 0.75 * smoothstep(0.66, 1.0, ciocca.w + (caso - 0.5) * 0.45)) : c;
}

// I segni della tigre scolpita, sul corpo a bestia ferma: di quanti metri si è dentro una striscia (sotto zero: fuori). Sui fianchi scendono dalla schiena
// assottigliandosi, qualcuna si sdoppia, mezze strisce stanno fra una e l'altra, altre corte salgono dal ventre; bande sulle zampe, anelli sulla coda e la
// punta nera; sulla testa il segno del re in fronte, due archi sopra gli occhi, la lacrima, gli archi sulle guance, le file dei baffi.
float segni_tigre(vec3 p) {
	float ax = abs(p.x), h = clamp((p.y - 0.42) / 0.52, 0.0, 1.0);
	if (p.z < -0.86) {
		float l = -p.z - 0.80 + max(0.0, p.y - 0.50) * smoothstep(-1.62, -1.72, p.z);
		return max((0.17 + 0.12 * smoothstep(0.45, 0.95, l) - abs(fract(l / 0.115) - 0.5)) * 0.115, min((l - 1.06) * 0.5, 0.009));
	}
	// fianchi
	float u = p.z + 0.030 * sin(p.y * 9.0 + 1.0) + (fbm(vec2(p.z * 2.7 + 4.0 + p.x * 0.7, p.y * 3.0)) - 0.5) * 0.115 + 0.09 * (h - 0.45) * clamp(-p.z * 1.6, -1.0, 1.0);
	float i = floor(u / 0.120), r1 = h21(vec2(i, 3.0)), r2 = h21(vec2(i, 11.0)), r3 = h21(vec2(i, 23.0)), r4 = h21(vec2(i, 31.0));
	float lung = mix(0.02, 0.50, r2), d = abs(fract(u / 0.120) - 0.5 + (r3 - 0.5) * 0.24);
	float w = (mix(0.18, 0.28, r1) * smoothstep(lung - 0.10, lung + 0.30, h) * mix(1.0, 0.80, smoothstep(0.80, 1.0, h)) - 0.022) * (0.72 + 0.60 * rum(vec2(p.z * 17.0, p.y * 7.0)));
	float occhiello = smoothstep(0.42, 0.54, r1) * smoothstep(0.22, 0.44, h) * smoothstep(0.92, 0.74, h);
	float e = min(w - d, d - w * 0.46 * occhiello + 0.5 * (1.0 - smoothstep(0.0, 0.25, occhiello)));
	float w2 = (0.19 * smoothstep(mix(0.32, 0.66, r3), 0.06, h) - 0.025) * (0.7 + 0.6 * rum(vec2(p.z * 14.0 + 9.0, p.y * 6.0)));
	float w4 = (0.14 * smoothstep(0.58 + 0.35 * r4, 0.95, h) - 0.02) * (0.7 + 0.6 * rum(vec2(p.z * 19.0 + 2.0, p.y * 9.0)));
	e = max(e, max(w2, w4) - abs(d - 0.5)) * 0.120 - 0.035 * smoothstep(0.60, 0.70, p.z) * smoothstep(0.94, 0.80, p.y);
	// zampe: davanti le strisce stanno dietro e dentro, dietro girano tutt'attorno
	float gamba = smoothstep(0.62, 0.50, p.y) * (p.z > 0.0 ? smoothstep(0.36, 0.46, p.z) : smoothstep(-0.24, -0.34, p.z));
	if (gamba > 0.0) {
		float v = p.y + 0.10 * (ax - 0.15) + 0.24 * (p.z > 0.0 ? p.z - 0.58 : -p.z - 0.56) + (fbm(vec2(p.z * 6.0, p.y * 5.0 + 3.0)) - 0.5) * 0.05;
		float dietro = p.z > 0.0 ? max(smoothstep(0.06, -0.07, p.z - 0.585), smoothstep(0.150, 0.105, ax)) * smoothstep(0.17, 0.30, p.y) : 0.42 + 0.75 * smoothstep(0.10, -0.05, p.z + 0.54);
		float w3 = (mix(0.20, 0.31, h21(vec2(floor(v / 0.074), 41.0))) * dietro - 0.035) * (0.65 + 0.7 * rum(vec2(p.z * 15.0, p.y * 11.0)));
		e = mix(e, (p.y > 0.13 ? w3 - abs(fract(v / 0.074) - 0.5) : -1.0) * 0.074, gamba);
	}
	if (p.z > 0.82) {
		vec3 q = vec3(ax, dot(p.yz - vec2(0.9697, 0.8635), vec2(0.9744, 0.2250)), dot(p.yz - vec2(0.9697, 0.8635), vec2(-0.2250, 0.9744))) / 1.38;
		float g = -1.0;
		if (q.y > 0.080) {
			float arco = q.z + q.x * q.x * 5.0 + (rum(vec2(q.x * 60.0, q.z * 40.0)) - 0.5) * 0.004;
			g = max(0.0075 * smoothstep(0.070, 0.028, q.x) - abs(arco - 0.046), max(0.0085 * smoothstep(0.076, 0.030, q.x) - abs(arco - 0.084), 0.0075 * smoothstep(0.056, 0.022, q.x) - abs(arco - 0.121))) - 0.0008;
			g = max(g, min(0.0062 - q.x, min(q.z - 0.034, 0.146 - q.z)));
		}
		vec3 o = q - vec3(0.057, 0.066, 0.186);
		float ro = length(o) + 1e-5, sopra = smoothstep(0.35, 0.72, dot(o, vec3(0.40, 0.86, -0.30)) / ro);
		g = max(g, max(0.0058 * sopra - abs(ro - 0.047), 0.0052 * sopra - abs(ro - 0.066)) - 0.0010);
		g = max(g, min(0.0042 * smoothstep(0.030, 0.008, abs(o.z - 0.022)) - abs(o.y + 0.010 + (o.z - 0.02) * 0.55), 0.06 - abs(o.x) * 3.0));
		ro = length(q.yz - vec2(-0.015, 0.240)) + (fbm(q.yz * 14.0) - 0.5) * 0.020;
		float an = atan(q.y + 0.015, 0.240 - q.z), b = h21(vec2(floor(ro / 0.034), 7.0)) * 0.5;
		float gu = smoothstep(0.070, 0.090, q.x) * smoothstep(0.095, 0.12, ro) * smoothstep(-0.80 + b, -0.35 + b, an) * smoothstep(1.20 - b, 0.75 - b, an);
		g = max(g, (0.27 * (0.7 + 0.6 * rum(q.yz * 40.0)) * gu - 0.03 - abs(fract(ro / 0.034) - 0.5)) * 0.034);
		vec2 file = vec2((q.z - 0.262) / 0.0115, (q.y + 0.0125 + (q.z - 0.262) * 0.20) / 0.0100);
		if (q.x > 0.045 && max(abs(file.x), abs(file.y)) < 2.0) g = max(g, 0.0019 - length((fract(file) - 0.5) * vec2(0.0115, 0.0100)));
		e = mix(e, g * 1.38, smoothstep(-0.02, 0.03, q.z) * smoothstep(0.82, 0.90, p.z));
	}
	return e;
}

// Tre numeri a caso per ogni cella, uguali su tutte le schede (senza seni: quelli ognuna li arrotonda a modo suo, e le crepe cambierebbero posto)
vec3 h33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

vec3 rum33(vec3 p) {
	vec3 i = floor(p), f = p - i, s = vec3(0.0);
	f = f * f * (3.0 - 2.0 * f);
	for (int k = 0; k < 8; k++) {
		vec3 d = vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2)), w = mix(1.0 - f, f, d);
		s += h33(i + d) * w.x * w.y * w.z;
	}
	return s;
}

// Una pietra andata in pezzi e rimessa insieme: quanto si è lontani dalla crepa più vicina, in metri (di qua più, di là meno). Le crepe sono i confini fra celle
// larghe una spanna e mezza, messe di traverso al corpo (diritte, ne venivano dei pannelli) e storte dal rumore; ce n'è una sì e una no: ognuna intera, da un
// incrocio all'altro. Dove cadono è scelto guardandole: una scende dalla fronte e attraversa il naso fino alla guancia sinistra, come una vecchia ferita.
float crepe(vec3 p) {
	p = 3.4 * vec3(dot(p, vec3(0.0, 0.80, 0.60)), dot(p, vec3(-0.80, 0.36, -0.48)), dot(p, vec3(-0.60, -0.48, 0.64))) + 0.30 * (rum33(p * 7.0) - 0.5) + 0.07 * (rum33(p * 26.0) - 0.5);
	vec3 i = floor(p - 0.5), a = vec3(0.0), b = vec3(0.0);
	float d1 = 9.0, d2 = 9.0, n1 = 0.0, n2 = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2));
		vec3 n = h33(c + vec3(94.0, 80.0, 116.0));
		vec3 q = c + 0.5 + 0.70 * (n - 0.5);
		float d = dot(q - p, q - p);
		if (d < d1) { d2 = d1; b = a; n2 = n1; d1 = d; a = q; n1 = n.x; } else if (d < d2) { d2 = d; b = q; n2 = n.x; }
	}
	float d = (d2 - d1) / (2.0 * max(length(b - a), 0.1)) / 3.4;
	return fract((n1 + n2) * 53.1) > 0.52 ? 1.0 : (n1 > n2 ? d : -d);
}

// L'occhio dipinto delle bestie scolpite: lì il «verso del pelo» è lo sguardo, e attorno gli stanno, a cerchi esatti, la pupilla e l'iride con l'orlo buio.
float occhio_dipinto() {
	float c = dot(normalize(nl), normalize(ciocca.xyz));
	float pupilla = smoothstep(0.945, 0.958, c) * (1.0 - smoothstep(0.004, 0.012, length(fwidth(pl))));
	return smoothstep(0.62, 0.76, c) * (1.0 - pupilla) * mix(0.40, 1.10, smoothstep(0.66, 0.93, c));
}

// Faccia, cristallo e metallo delle bestie scolpite quando la ricetta li vuole di pelle bagnata, di fuoco, di ferro battuto.
void parti_dipinte(float slot, vec2 uv, vec2 uv2, inout vec3 c, inout vec3 emi, inout float rough, inout float metal) {
	float cv = (uv.y - 0.5) * 2.0;
	if (slot < 7.5) {
		float m = fbm3(pl * 38.0);
		c *= mix(1.0, 0.62 + 0.76 * m, umida);
		rough = mix(rough, 0.26 + 0.30 * m, umida);
	} else if (slot < 8.5) {
		float v = fbm3(vec3(pl.x * 13.0, pl.y * 8.0 - TIME * 1.1, pl.z * 13.0)), cuore = smoothstep(0.35, 1.0, centro * 0.85 + (v - 0.5) * 0.8);
		vec3 f = mix(cristallo, vec3(1.0, 0.94, 0.84), 0.22 * cuore * cuore) * mix(0.75, 1.45, cuore) * mix(0.40, 1.0, ciocca.w) * (0.92 + 0.08 * sin(TIME * 2.3 + pl.z * 9.0));
		emi = mix(emi, f, fuoco);
		c = mix(c, f * 0.10, fuoco);                                                     // non riflette: al sole, chiara com'è, diventerebbe bianca
		rough = mix(rough, 0.8, fuoco);
	} else {
		float m = fbm3(pl * 12.0) * 0.7 + rum3(pl * 70.0) * 0.3;
		float cola = ruggine > 0.0 ? fbm3(vec3(pl.x * 34.0, pl.y * 6.0, pl.z * 34.0)) : 0.0;
		float r = smoothstep(0.47, 0.76, m * 0.45 + cola * 0.55 + (1.0 - uv2.y) * 0.45 - max(cv, 0.0) * 0.22 + max(-cv, 0.0) * 0.14) * ruggine;
		float lustro = smoothstep(0.45, 0.90, cv + (rum3(pl * 48.0) - 0.5) * 0.7) * ruggine;
		c = mix(c * mix(1.0, 0.52 + 0.75 * m, ruggine), mix(vec3(0.055, 0.022, 0.013), vec3(0.21, 0.074, 0.027), smoothstep(0.30, 0.95, r)) * (0.55 + 0.9 * m), smoothstep(0.0, 0.45, r) * 0.92);
		c = mix(c, metallo * 1.7 + 0.06, lustro * 0.75);
		rough = mix(mix(rough, 0.55, ruggine), mix(0.92, 0.27, lustro), max(r, lustro));
		metal = mix(mix(metal, 0.42, ruggine), mix(0.05, 0.80, lustro), max(r, lustro));            // annerito dal fuoco: più lucido, prende il cielo e diventa azzurro
	}
}

// colore, luce propria, ruvidità e metallo del mantello; restituisce quanto è «segno» (strisce o sella)
float mantello(vec2 uv, vec2 uv2, out vec3 alb, out vec3 emi, out float rough, out float metal, out float alto) {
	float slot = floor(uv.x * 16.0);
	float pelo;
	vec3 c = colore_parte(slot, pelo, emi, rough, metal);
	bool dipinto = scolpita > 0.5;
	alto = 0.5;
	if (dipinto && slot > 2.5 && slot < 3.5) {
		float iride = occhio_dipinto();
		c *= iride;
		emi *= iride * 0.75;
	}
	if (dipinto && slot > 1.5 && slot < 2.5) rough = coriacea > 0.0 ? 0.66 : 0.36;        // tartufo e labbra umidi
	if (coriacea > 0.0 && slot > 1.5 && slot < 2.5) c *= 0.55 + 0.95 * fbm3(pl * 42.0);
	if (tizzone > 0.0 && slot > 5.5 && slot < 6.5) emi = segni * tizzone * vivo * mix(1.6, 0.5, uv2.y);
	if (dipinto && slot > 6.5 && slot < 9.5) parti_dipinte(slot, uv, uv2, c, emi, rough, metal);
	float sopra = smoothstep(-0.5, 0.7, nl.y);
	float ciuffi = rum(vec2(pl.x * 26.0 + pl.y * 9.0, pl.z * 5.0)) * 0.6 + rum(pl.xz * 60.0) * 0.4;
	float segno = 0.0;
	if (pelo > 0.0) {
		float p1 = min(pelo, 1.0);
		if (dipinto) {
			c = mantello_scolpito(c, uv2.x, alto);
			if (coriacea > 0.0) c = mix(scuro * (0.7 + 0.6 * alto), c, smoothstep(0.4, 1.0, pl.y / coriacea + (alto - 0.5) * 0.5));
			// il ventre che brilla sfuma verso l'orlo col tono, resta buio in fondo alle ciocche e respira piano
			if (slot < 1.5) emi *= smoothstep(0.06, 0.44, uv2.x) * mix(0.30, 1.25, alto) * smoothstep(0.10, 0.90, uv2.y) * (0.86 + 0.14 * sin(TIME * 1.6 + pl.z * 5.0));
			if (filtra > 0.0) {
				float pancia = smoothstep(0.62, 0.20, length(vec3(pl.x, pl.y - 0.56, pl.z - clamp(pl.z, -0.46, 0.40))));          // più lontani dalla pancia, meno luce
				emi += ventre * ventre_luce * filtra * pancia * smoothstep(0.70, 0.18, uv2.y) * mix(1.15, 0.55, alto) * mix(0.30, 1.0, notte) * (0.80 + 0.20 * sin(TIME * 1.6 + pl.z * 5.0));
			}
			if (tizzone > 0.0) {
				float chiazza = smoothstep(0.40, 0.62, fbm3(pl * 3.2 + vec3(5.0, -TIME * 0.045, 0.0)) + 0.05 * sin(TIME * 1.5 + pl.z * 5.0 + pl.y * 3.0));
				float brace = smoothstep(0.74, 0.14, uv2.y) * mix(1.20, 0.30, alto) * mix(0.10, 1.0, chiazza) * vivo;
				c *= 1.0 - 0.7 * min(brace, 1.0);
				emi += mix(segni * vec3(0.70, 0.28, 0.20), segni * vec3(1.0, 1.35, 1.6), smoothstep(0.15, 0.85, brace)) * brace * 1.5 * tizzone;          // rossa dove si spegne, gialla dove è viva
			}
		} else {
			// dorso più scuro, ventre più chiaro, ciuffi a pennellate
			c = mix(c, c * mix(1.18, 0.78, sopra), p1);
			c *= 1.0 - pelo * 0.28 + pelo * 0.36 * ciuffi;
		}
		// strisce a bande trasversali che si piegano sui fianchi e si spezzano, più fitte sulle zampe
		float onda = sin(pl.z * 24.0 + abs(pl.x) * 9.0 + fbm(pl.zy * 4.0) * 5.0 + pl.y * 3.0);
		float tig = smoothstep(0.55, 0.85, onda) * step(0.32, rum(vec2(pl.z * 6.0, pl.y * 9.0 + abs(pl.x) * 4.0))) * smoothstep(-0.6, 0.2, nl.y) * strisce;
		float sel = smoothstep(0.25, 0.75, nl.y + 0.25 * rum(pl.xz * 9.0)) * smoothstep(-0.55, -0.1, pl.z) * smoothstep(0.75, 0.2, pl.z) * sella;
		segno = clamp(tig + sel, 0.0, 1.0) * p1;
		c = mix(c, segni, segno * 0.88);
		if (dipinto && tigrato > 0.0) {
			// strisce nere sfrangiate dal pelo; dentro quelle grosse, a tratti, il colore dei segni arde come una brace che risale (di notte si vede il doppio)
			float dentro = segni_tigre(pl) + (alto - 0.5) * 0.009;
			c = mix(c, segni * 0.04 + 0.010, smoothstep(-0.001, 0.004, dentro) * 0.94 * tigrato * (1.0 - segni_pieni));
			float brace = rum(vec2(pl.z * 21.0 + 3.0, pl.y * 10.0 - TIME * 0.12)) * 0.7 + alto * 0.3;
			brace = smoothstep(0.010, 0.021, dentro) * smoothstep(0.36, 0.72, brace) * mix(0.55, 1.10, notte);
			segno = mix(brace, smoothstep(-0.001, 0.007, dentro), segni_pieni) * tigrato * (0.84 + 0.16 * sin(TIME * 1.7 + pl.z * 7.0 + pl.y * 4.0));
		}
		if (dipinto && giada > 0.0) {
			// nuvole chiare e scure dentro la pietra; le crepe d'oro, sottili, si perdono qua e là, e nella criniera non ci sono
			vec3 ps = (floor(pl * v_tratti) + 0.5) / v_tratti;          // a riquadri anche lei: liscia, coi pochi toni dello stile antico, veniva a chiazze piatte
			c *= mix(1.0, (0.50 + 0.90 * fbm3(ps * vec3(3.0, 4.6, 3.0) + 2.0)) * (0.80 + 0.40 * h31(floor(pl * v_tratti))) * (0.74 + 0.52 * rum3(ps * 17.0)), giada);
			float larga = 0.0012 + 0.0052 * rum3(pl * 16.0), dista = crepe(pl);
			dista = abs(dista) / clamp(fwidth(dista) / max(length(fwidth(pl)), 1e-6), 0.12, 1.0);          // dove la crepa corre di striscio sotto la pelle resta sottile come altrove
			float vena = smoothstep(larga + 0.0014, larga - 0.0008, dista) * smoothstep(0.24, 0.40, uv2.x) * smoothstep(0.78, 0.66, uv2.x) * smoothstep(0.3, 0.6, pelo) * giada;
			vena *= max(smoothstep(0.86, 0.80, pl.z), smoothstep(-0.045, -0.010, (0.9744 * (pl.y - 0.9697) + 0.2250 * (pl.z - 0.8635)) / 1.38));          // il muso chiaro e la bocca restano puliti: una crepa lì sembrava un'altra bocca
			c = mix(c, segni, vena * 0.94);
			segno = max(segno, vena * mix(0.12, 1.0, notte));
			rough = mix(rough, mix(0.62, 0.48, smoothstep(0.20, 0.42, uv2.x)), giada);          // la criniera è meno lucida
			metal = vena * 0.6;
		}
		// mezzaluna chiara sul petto dell'orso (il muso guarda verso +z): grossa in basso, i corni sottili salgono verso le spalle, l'orlo sfrangiato dal pelo
		float corno = smoothstep(0.90, 0.66, pl.y);
		float ml = mezzaluna * smoothstep(0.004, -0.014, abs(length(vec2(pl.x, pl.y - 0.92)) - 0.27) - mix(-0.010, 0.054, sqrt(corno)) + (alto - 0.5) * 0.06) * step(0.45, pl.z) * step(pl.y, 0.92);
		c = mix(c, vec3(0.76, 0.63, 0.42) * (0.62 + 0.62 * alto), ml * p1);
		emi += segni * segni_luce * segno;
	}
	// occlusione dipinta e curvatura: incavi più scuri, spigoli più chiari
	float ao = mix(1.0, uv2.y, usa_ombre);
	float cv = (uv.y - 0.5) * 2.0 * usa_ombre;
	if (dipinto) c *= mix(vec3(0.34, 0.29, 0.40), vec3(1.0), smoothstep(0.05, 0.95, ao)) * (1.0 + 0.24 * cv);
	else c *= (0.45 + 0.55 * ao) * (1.0 + 0.16 * cv);
	alb = c;
	return segno;
}

shader_type spatial;
// L'interno del drago (tools/effetti/sale_forgia.py). Una forma porta quattro materie, scelte dai colori dei vertici: G = A = 1 la prima (`primo`), G = 0 la seconda
// (la brace: la carne sotto le scaglie, il metallo fuso), A = 0 la terza (il ferro battuto dei fabbri), tutt'e due 0 la quarta (`quarto`). R = quanta luce arriva nelle pieghe,
// B = quanto è spigolo.
// I lumi delle sale sono dipinti qui: torce e colate rischiarano di striscio la campata che le porta senza una luce vera. Quanto e di che colore lo dicono i dati di ogni copia
// (INSTANCE_CUSTOM, li mette sale_forgia.gd), secondo `lumi`:
//   1 = muro: x la torcia (sotto zero: la luna dallo squarcio), y la colata, z e w fra dove e dove si vede il modulo (metri; uguali = intero, e dicono di quanto è di lato il lume;
//       un modulo tagliato da una porta ha la torcia a 1,25 dallo stipite, o il fuoco sull'orlo).
//       y sotto -1 = il modulo sta sopra una porta: x il centro della porta, -y - 1 la sua mezza larghezza; si vede solo sopra l'arco delle zanne
//   2 = costola: x quanto è di lato il lume più vicino, y quanto è forte (2 = una colata, sotto zero = la luna), z quanto è larga la mezza sala, w quanto è alto il colmo
//       (z = 0: com'è scolpita; w sotto zero: sopra una porta, comincia dalle zanne)
//   3 = varco: il colore dell'ala e quanto è forte
//   4 = orma: x quanto scotta
//   5 = canaletta: x a quanti metri dal principio sta questo tratto
//   9 = niente dati: i lumi della sala, dalla fila dell'ala (`lumi_sala`): arredi, ostacoli, parapetti
//   0 = i parametri `fiamma` e `fiamma_colore`: per i pezzi da soli (con `lungo` la fiamma è alta: da fiamma.y a `lungo`)
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/forgia.gdshaderinc"

const vec3 OSSO_ROTTO = vec3(0.220, 0.258, 0.291);
uniform int primo = 0;              // 0 scaglia, 1 osso, 2 mattone, 3 legno, 4 cuoio, 5 scoria, 6 basalto, 7 lamiera, 8 la pelle della volta (scaglie disegnate, UV in metri),
                                    // 9 gengiva, 10 come 8 ma con le misure del mondo (le rive del lago), 11 la pelle del muso, 12 guscio d'uovo (il crogiolo), 13 la lingua
uniform int secondo = 0;            // la seconda materia: 0 scotta (crosta spaccata, o metallo che cola), 1 la carne di roccia sotto le scaglie, 2 carboni (quanto scottano lo dice B), 3 acqua fredda, 4 ferro rovente (B), 5 oro (`colore2`)
uniform int terzo = 0;              // 0 ferro battuto, 1 neve (la bocca d'ingresso; sopra il mezzo metro è ferro), 2 rame, 3 gengiva
uniform int quarto = 0;             // 0 rame, 1 osso, 2 legno, 3 mattone, 4 lo squarcio: neve, il cielo con la luna dove UV.x > 0.5, osso dove UV.x < -0.5, 5 la membrana del polmone, 6 cuoio
uniform vec3 colore : source_color = vec3(0.21, 0.21, 0.24);
uniform vec3 colore4 : source_color = vec3(0.62, 0.36, 0.22);
uniform vec3 colore_ferro : source_color = vec3(0.33, 0.33, 0.36);
uniform vec3 colore2 : source_color = vec3(0.90, 0.72, 0.36);
uniform vec3 brace : source_color = vec3(1.0, 0.40, 0.10);          // la luce che passa fra una scaglia e l'altra
uniform float filtra = 1.0;         // quanta ne passa
uniform float calore = 0.62;        // la seconda materia: 0 spenta, 1 bianca
uniform float per_b = 0.0;          // 1 = quanto scotta la seconda materia lo dice B (le lastre infrante: vivo in mezzo, spento lontano)
uniform float cola = 0.0;           // metallo che scorre in giù: metri al secondo (0 = crosta ferma)
uniform float getto = 0.0;          // 1 = dove ci sono le UV la seconda materia è metallo che cade (UV: angolo attorno, metri caduti)
uniform int lumi = 0;
uniform vec4 fiamma = vec4(0.0);    // dove sta (metri del pezzo) e fin dove arriva
uniform vec3 fiamma_colore : source_color = vec3(1.0, 0.62, 0.28);
uniform float fiamma_forza = 1.0;
uniform float lungo = 0.0;
uniform vec4 nucleo = vec4(0.0);    // dove la seconda materia è più viva: x, y, raggio, e quanto resta fuori di lì (raggio 0 = dappertutto uguale)
uniform float dritta = 0.0;         // 1 = dalla prima alla quarta materia si passa dritti (denti e gengive: a metà strada veniva un filo di brace)
uniform float squame = 0.0;         // 1 = dove ci sono le UV la prima materia è scaglia, di `colore4` (le scaglie alzate attorno alla ferita)
uniform float bianca = 0.0;         // le ossa: quanto la luce dei lumi ci arriva sbiancata (l'arancio sull'avorio diventa rosa)
uniform vec3 luna : source_color = vec3(0.46, 0.68, 1.0);
uniform vec3 colata_colore : source_color = vec3(1.0, 0.46, 0.12);
uniform vec3 sotto_colore : source_color = vec3(1.0, 0.36, 0.08);   // il chiarore della lava, che sale da sotto
uniform float sotto_forza = 0.0;
uniform float sotto_alto = 7.0;     // in quanti metri si spegne
uniform vec4 chiaro = vec4(0.0);     // un chiarore di luna su quello che guarda da quella parte (verso, nelle coordinate del mondo; quanto)
uniform vec4 cerchi = vec4(-9.0);   // le ossa: a che altezza le hanno strette col ferro (metri del pezzo)
uniform float porosa = 1.0;         // le ossa: 1 = in piedi per terra (dal basso salgono fuliggine e umido), 0 = appese
uniform int muso = 0;               // la pelle del muso: come corrono le squame. 1 la testa del Cuore, 2 la sua mascella, 0 i pezzi piccoli
uniform float patina = 1.0;         // il rame: 0 = oro
uniform int gonfia = 0;             // il respiro muove il pezzo: 1 = il mantice (si schiaccia fra 0,62 e 2,86 metri), 2 = il polmone nel muro; 3 = appeso a una catena, dondola appena
uniform float batte = 0.0;          // 1 = la seconda materia si accende col battito del Cuore (la valvola)
uniform float rinviene = 0.0;       // 1 = il ferro vicino al calore ha preso i colori del rinvenimento (UV.x = metri dalla fessura)
uniform float brina = 0.0;          // le scaglie: quanto gelo c'è sugli orli e attorno al fiato (l'ala dei Mantici, dalla parte dei polmoni)
uniform vec3 origine = vec3(0.0);   // dove comincia la pianta nel mondo (per `lumi` = 9)
uniform vec3 freddo : source_color = vec3(0.46, 0.62, 1.0);
uniform float fondo = 0.0;          // il freddo che resta fra un lume e l'altro
uniform float sala = 0.0;           // quanto contano i lumi della sala, oltre a quello che il pezzo ha già (gengive, canalette, lastre spezzate)
uniform float riverbero = 0.0;      // muri e volte: quanto arriva fin lì, largo e debole, da tutti i lumi della sala (si conta per vertice). Senza, fra le costole il muro finiva nel nero e pareva che mancasse
uniform float fuliggine = 0.5;
uniform float bagnato = 0.0;        // la carne: quanto è umida (ci si specchiano i lumi della sala)
uniform vec4 dietro = vec4(0.0);    // un fuoco alle spalle del pezzo (metri del pezzo; w = quanto): passa fra i denti e accende di taglio quello che gli sta davanti
uniform vec3 dietro_colore : source_color = vec3(1.0, 0.44, 0.13);
uniform float filo_freddo = 0.0;    // un filo di luce fredda sul profilo di quello che sta in alto e guarda in su (corna, arcate)
uniform float grande = 0.0;         // metri: architravi e volte, che da vicino riempiono lo schermo (mi_copre_grande)

varying vec3 loc;       // metri del pezzo (la costola già allungata: per le quote com'è scolpita c'è `alta`)
varying vec3 nl;
varying vec3 mondo;
varying vec3 nw;
varying vec4 chi;
varying float seme;
varying vec3 di_lontano;
varying vec3 verso_lume;      // da che parte sta il lume che conta di più

void vertex() {
	chi = INSTANCE_CUSTOM;
	vec3 misura = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 n = NORMAL;
	if (lumi == 2 && chi.z > 0.0) {
		// la costola si allunga fino al colmo della sua sala; il piede, contro il muro, resta com'è
		// (la normale gira a poco a poco: di colpo, a cinque metri si vedeva un gradino di luce su tutte le ossa)
		float kz = (chi.z - 0.6) / 11.6, ky = (abs(chi.w) - 5.0) / 5.5;
		n.z /= mix(1.0, kz, smoothstep(0.2, 2.6, VERTEX.z)); n.y /= mix(1.0, ky, smoothstep(3.2, 7.6, VERTEX.y));
		if (VERTEX.z > 0.6) VERTEX.z = 0.6 + (VERTEX.z - 0.6) * kz;
		if (VERTEX.y > 5.0) VERTEX.y = 5.0 + (VERTEX.y - 5.0) * ky;
		n = normalize(n);
		NORMAL = n;
	}
	loc = VERTEX * misura;
	if (gonfia == 1) {
		float k = mix(0.66, 1.0, respiro(MODEL_MATRIX[3].xyz));
		if (VERTEX.y > 2.86) VERTEX.y -= 2.24 * (1.0 - k);
		else if (VERTEX.y > 0.62) { VERTEX.y = 0.62 + (VERTEX.y - 0.62) * k; VERTEX.xz *= 1.0 + 0.05 * (1.0 - k); }
	} else if (gonfia == 2 && VERTEX.z > 0.16) {
		float e = length(vec2(VERTEX.x / 1.95, (VERTEX.y - 4.75) / 3.45));
		VERTEX.z += 0.30 * (respiro((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) - 0.45) * smoothstep(1.0, 0.45, e);
	}
	else if (gonfia == 3) {
		float g = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 1.1; VERTEX.xz += vec2(sin(TIME * 0.62 + g), sin(TIME * 0.47 + g * 1.7)) * 0.022 * max(5.6 - VERTEX.y, 0.0);
	}
	nl = normalize(n / misura);
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = normalize(mat3(MODEL_MATRIX) * (n / (misura * misura)));
	seme = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917)));
	di_lontano = vec3(0.0); verso_lume = vec3(0.0, 0.0001, 0.0);
	if (riverbero > 0.0) {
		vec3 p = mondo - origine;
		for (int i = 0; i < quanti_lumi; i++) {
			vec3 a = lumi_dove[i].xyz - p; float d2 = dot(a, a);
			if (d2 < 400.0) {
				float corto = inversesqrt(max(d2, 0.0001)), f = lumi_dove[i].w * (1.0 - d2 / 400.0) / (5.0 + d2);
				di_lontano += lumi_come[i].rgb * f * max(dot(nw, a) * corto * 0.65 + 0.35, 0.0); verso_lume += a * corto * f * f;
			}
		}
		di_lontano *= riverbero; verso_lume = normalize(verso_lume);
	}
}

// Il ferro battuto dai fabbri: scuro e freddo, ammaccato, lucido sugli spigoli, arrugginito dove si ferma l'umido.
void batti(vec3 q, float pieghe, float spigolo, float vicino, out vec3 c, out float metallo, out float ruvido, out float h) {
	float nube = fbm3(q * 2.3 + 3.0), colpi = rum3(q * 9.0 + 5.0);
	float filo = smoothstep(0.35, 0.95, spigolo);
	float rug = smoothstep(0.52, 0.78, nube + 0.34 * (1.0 - pieghe) - 0.16 * filo);
	c = colore_ferro * (0.40 + 0.38 * nube + 0.20 * colpi);
	c = mix(c, colore_ferro * vec3(1.55, 1.58, 1.66), filo * 0.62);
	c = mix(c, vec3(0.150, 0.088, 0.060) * (0.55 + 0.9 * colpi), rug * 0.70);
	metallo = mix(0.55, 0.05, rug);
	ruvido = mix(mix(0.52, 0.32, filo), 0.88, rug);
	h = (colpi - 0.5) * 0.010 + (rum3(q * 31.0) - 0.5) * 0.0025 * vicino;
}

// Forellini sparsi: uno per cella, spostato a caso, di misura diversa (tanti piccoli, pochi grandi). quanti = quante celle ne hanno uno.
float buchi(vec2 p, float quanti, float s) {
	vec2 i = floor(p); float a = h21(i + s), b = h21(i * 1.31 + s + 4.7), r = mix(0.06, 0.20, b * b);
	return smoothstep(r, r * 0.40, length((fract(p) - 0.5 - (vec2(a, h21(i.yx + s + 2.3)) - 0.5) * 0.58) * vec2(1.0, 0.70 + 0.5 * a))) * step(1.0 - quanti, h21(i * 1.7 + s + 9.1));
}

// Quanto è scavato l'osso in un punto (metri, tutto in dentro). uv = metri attorno e metri per il lungo; spugna = quanto è poroso lì; colpito = quanto lì hanno picchiato i fabbri.
// Crepe sottili che corrono per il lungo quasi dritte, nascono e finiscono a punta; pori a grappoli; ammaccature di mazza; i fasci dell'osso, larghi tre dita, appena in rilievo.
// x = le crepe (0…1), y = pori e colpi, z = tutto in metri.
vec3 scavo(vec2 uv, float spugna, float colpito, float passo) {
	float aa = passo * 0.75;
	float riga = uv.x * 4.1 + 0.62 * (rum(vec2(uv.y * 0.7, 3.0)) - 0.5) + 0.11 * (rum(uv * vec2(9.0, 5.0)) - 0.5), qual = floor(riga);
	float viva = smoothstep(0.54, 0.86, rum(vec2(qual * 7.31 + 0.5, uv.y * 0.80 + qual * 3.7))), w = 0.0072 * viva;
	float crepa = smoothstep(w + aa, w * 0.20, abs(fract(riga) - 0.30 - 0.40 * h21(vec2(qual, 5.0))) / 4.1) * w / (w + aa * 0.6 + 0.0001) * step(0.001, viva);
	float storta = uv.x * 13.0 + 0.9 * (rum(uv * vec2(1.6, 1.3) + 7.0) - 0.5), qual2 = floor(storta);
	float viva2 = smoothstep(0.60, 0.86, rum(vec2(qual2 * 5.17 + 0.5, uv.y * 1.9 + qual2 * 2.3))), w2 = 0.0032 * viva2;
	float crepa2 = smoothstep(w2 + aa, w2 * 0.20, abs(fract(storta) - 0.25 - 0.50 * h21(vec2(qual2, 8.0))) / 13.0) * w2 / (w2 + aa * 0.7 + 0.0001) * step(0.001, viva2);
	float grappolo = spugna * smoothstep(0.40, 0.68, rum(uv * vec2(5.2, 3.1) + 13.0));
	float poro = grappolo > 0.01 ? max(buchi(mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * uv * 30.0, 0.62, 1.0) * smoothstep(0.012, 0.004, passo), buchi(mat2(vec2(0.35, -0.94), vec2(0.94, 0.35)) * uv * 53.0, 0.55, 3.0) * smoothstep(0.007, 0.002, passo)) * grappolo : 0.0;
	float poro2 = buchi(mat2(vec2(0.55, 0.83), vec2(-0.83, 0.55)) * uv * 11.0, 0.22, 6.0) * grappolo * smoothstep(0.026, 0.010, passo);
	float botta = colpito > 0.01 ? buchi(mat2(vec2(0.90, 0.43), vec2(-0.43, 0.90)) * uv * 5.2, 0.55, 8.0) * colpito * smoothstep(0.034, 0.014, passo) : 0.0;
	float fasci = rum(vec2(uv.x * 11.0 + 1.3 * rum(uv * vec2(2.2, 1.1)), uv.y * 0.55)) * smoothstep(0.022, 0.008, passo);
	return vec3(max(crepa, crepa2 * 0.70), max(max(poro, poro2), botta * 0.30), crepa * 0.008 + crepa2 * 0.0035 + poro * 0.0040 + poro2 * 0.009 + botta * 0.008 + fasci * 0.0042);
}

// Un rilievo letto nelle coordinate del pezzo invece che sullo schermo: niente quadretti, neanche sulle cose sottili. dh = di quanto sale per metro lungo le due uv.
vec3 inclina(vec3 n, vec3 pos, vec2 uv, vec2 dh) {
	vec3 a = cross(dFdy(pos), n), b = cross(n, dFdx(pos));
	vec2 du = vec2(dFdx(uv.x), dFdy(uv.x)), dv = vec2(dFdx(uv.y), dFdy(uv.y));
	vec3 t = a * du.x + b * du.y, w = a * dv.x + b * dv.y;
	float m = max(dot(t, t), dot(w, w));
	return m < 1e-20 ? n : normalize(n - (t * dh.x + w * dh.y) * inversesqrt(m));
}

// Osso vecchio di mille anni: avorio freddo sui dorsi (la passata finale lo scalda già), giallo bruno nelle pieghe, spugnoso alle estremità, scheggiato sugli spigoli; dal basso sale la
// fuliggine, e dove i fabbri l'hanno stretto col ferro (`cerchi`) ci sono i segni della mazza e la ruggine che cola. (Con le fibre fitte pareva legno, liscio pareva plastica.)
void ossa(vec3 tinta, vec3 q, vec2 uv, float pieghe, float spigolo, float vicino, float seme_, float alta, out vec3 c, out float ruvido, out float h, inout vec2 pende) {
	uv += vec2(seme_ * 7.3, seme_ * 13.1);
	float passo = length(fwidth(q)) * 0.7;
	float nube = fbm3(q * 0.85 + 11.0), fibra = rum(vec2(uv.x * 17.0, uv.y * 0.9 + nube * 2.0)), venata = rum(vec2(uv.x * 4.0 + nube * 3.0, uv.y * 0.36 + 4.0)), chiazza = smoothstep(0.42, 0.78, rum3(q * 1.3 + 2.0));
	// il ferro dei fabbri: sotto ogni cerchio cola la ruggine, attorno ci sono i colpi
	float ruggine = 0.0, colpito = 0.0;
	for (int i = 0; i < 4; i++) {
		float giu = cerchi[i] - alta;
		if (cerchi[i] < -5.0 || abs(giu) > 1.6) continue;
		ruggine = max(ruggine, step(0.0, giu) * exp(-giu / 0.45) * smoothstep(0.34, 0.74, rum(vec2(uv.x * 9.0 + float(i) * 7.0, giu * 0.5)) + 0.25 * exp(-giu / 0.12)));
		colpito = max(colpito, smoothstep(0.75, 0.25, abs(giu)));
	}
	// sugli spigoli mancano delle schegge: sotto l'osso è chiaro e spugnoso
	float manca = rum(uv * vec2(6.5, 3.6) + 5.0) * 0.62 + 0.38 * rum(uv * vec2(15.0, 9.0)) + 0.72 * (smoothstep(0.30, 0.90, spigolo) - 0.72), scheggia = smoothstep(0.585, 0.610, manca), orlo_s = smoothstep(0.035, 0.0, abs(manca - 0.585));
	float spugna = clamp(max(smoothstep(1.5, 0.35, alta + 0.9 * (nube - 0.5)) * porosa, max(scheggia, smoothstep(0.56, 0.74, rum3(q * 0.9 + 31.0)) * mix(0.25, 0.9, porosa))), 0.0, 1.0);
	vec3 sc = scavo(uv, spugna, colpito, passo);
	c = tinta * (0.62 + 0.50 * nube) * (0.92 + 0.14 * fibra) * (1.0 - 0.16 * chiazza);
	float bruno = smoothstep(0.26, 0.74, 0.50 * venata + 0.95 * (1.0 - pieghe) + 0.20 * chiazza);
	c = mix(c, tinta.g * vec3(1.04, 0.72, 0.38) * (0.55 + 0.45 * nube), bruno * 0.80);
	c = mix(c, tinta * vec3(1.30, 1.24, 1.12), scheggia * 0.65) * (1.0 - 0.45 * orlo_s * (1.0 - scheggia));
	c = mix(c, tinta * 1.45, smoothstep(0.45, 1.0, spigolo) * 0.38 * (1.0 - scheggia));
	// la fuliggine sale dal pavimento a lingue
	float fumo_ = smoothstep(2.5, 0.0, alta + 1.5 * (rum(vec2(uv.x * 4.2, uv.y * 0.45 + 2.0)) - 0.5)) * porosa;
	c = mix(c, c * vec3(0.20, 0.165, 0.16), fumo_ * 0.78);
	c = mix(c, vec3(0.180, 0.088, 0.044) * (0.6 + 0.8 * fibra), ruggine * 0.72);
	c *= mix(vec3(0.24, 0.165, 0.130), vec3(1.0), smoothstep(0.10, 0.85, pieghe));
	c = mix(c, c * vec3(0.60, 0.42, 0.28), smoothstep(0.0, 0.6, sc.x) * 0.5) * (1.0 - 0.74 * sc.x) * (1.0 - 0.58 * sc.y);
	ruvido = 0.44 + 0.18 * nube + 0.12 * chiazza + 0.22 * max(fumo_, spugna * 0.7) - 0.12 * smoothstep(0.5, 1.0, spigolo);
	h = (nube - 0.5) * 0.020;
	if (passo < 0.030 && dot(uv, uv) > 0.0) {
		float e = max(0.0035, passo * 0.8);
		vec2 dh = vec2(scavo(uv + vec2(e, 0.0), spugna, colpito, passo).z, scavo(uv + vec2(0.0, e), spugna, colpito, passo).z) - sc.z;
		pende -= dh / e * smoothstep(0.030, 0.012, passo);
	}
}

// Carne impietrita: rossa, umida; quasi nera in fondo alle pieghe, pallida dove è gonfia; capillari scuri sotto, e una buccia fine che si vede solo da vicino.
void gengiva(vec3 tinta, vec3 q, float pieghe, float spigolo, float vicino, float passo, out vec3 c, out float ruvido, out float h) {
	float nube = fbm3(q * 1.7), vena = abs(rum3(q * 2.6 + 0.8 * nube) - 0.5), fine_v = abs(rum3(q * 6.7 + 1.2 * nube) - 0.5), grana = rum3(q * 15.0), buccia = rum3(q * 37.0), gonfio = smoothstep(0.30, 0.95, spigolo);
	c = tinta * (0.50 + 0.62 * nube) * (0.88 + 0.20 * grana) * mix(vec3(0.150, 0.075, 0.080), vec3(1.0), smoothstep(0.05, 0.85, pieghe));
	c = mix(c, tinta * vec3(0.44, 0.22, 0.26), smoothstep(0.110, 0.0, vena) * 0.34 * smoothstep(0.35, 0.65, rum3(q * 1.1 + 40.0)) + smoothstep(0.070, 0.005, fine_v) * 0.16 * smoothstep(0.022, 0.008, passo));
	c = mix(c, tinta * vec3(1.45, 2.05, 1.95), gonfio * 0.42);
	ruvido = mix(0.42 + 0.22 * nube, 0.13 + 0.26 * smoothstep(0.35, 0.65, nube) + 0.10 * grana, bagnato > 0.0 ? 1.0 : 0.0);
	h = ((grana - 0.5) * 0.003 + (buccia - 0.5) * 0.0016) * vicino + smoothstep(0.20, 0.0, vena) * 0.014 * smoothstep(0.030, 0.010, passo);
}

// Le squame del muso seguono la bocca a file: fini sul labbro, sempre più larghe verso la fronte (la stessa formula con cui le scolpisce sale_forgia.py, `_file_squame`).
// Rende x = quanto si è dentro la squama (0 = nella fuga), y = il suo numero, z = da che parte della squama si è (0 la punta, 1 dove si infila sotto quella dopo).
vec3 squame_muso(vec3 p) {
	float ax = abs(p.x), da_labbro, a, giro;
	if (muso == 1) {
		vec2 e = vec2(ax / 7.5, (p.y - 4.2) / 4.5); da_labbro = abs(length(e) - 1.0) * 4.6 + 0.45 * max(1.4 - p.z, 0.0); a = atan(e.x, e.y); giro = 6.0;
	} else if (muso == 2) {
		da_labbro = min(abs(4.5 - 3.6 * pow(ax / 7.4, 2.2) - p.z), 4.0); a = atan(ax / 7.5, (p.y - 4.2) / 4.5); giro = 6.0;
	} else {
		// i pezzi piccoli: squame come ghiaia, in file che scendono
		float g = p.y / 0.13, fila = floor(g), v = (p.x + p.z * 0.8) / 0.15 + 0.5 * mod(fila, 2.0), u = abs(fract(v) - 0.5) * 2.0, f = g - fila;
		return vec3(clamp(1.12 - length(vec2(u * 0.95, (0.92 - f) * 0.95)), 0.0, 1.0), h21(vec2(floor(v), fila)), f);
	}
	float g = log(0.17 + 0.13 * da_labbro) / 0.13, fila = floor(g), f = g - fila, dc = (exp((fila + 0.5) * 0.13) - 0.17) / 0.13;
	float v = a / PI * max(round(PI * (giro + dc) / (1.15 * (0.17 + 0.13 * dc))), 3.0) + 0.5 * mod(fila, 2.0), u = abs(fract(v) - 0.5) * 2.0;
	return vec3(clamp(1.12 - length(vec2(u * 0.95, (0.92 - f) * 0.95)), 0.0, 1.0), h21(vec2(floor(v), fila)), f);
}

// Rame: caldo e lucido dove lo toccano, verde nelle pieghe (`patina` 0 = oro, che non rinverdisce).
void rame(vec3 tinta, vec3 q, float pieghe, float spigolo, out vec3 c, out float metallo, out float ruvido, out float h) {
	float nube = fbm3(q * 2.6 + 1.0), verde = smoothstep(0.42, 0.72, nube + 0.45 * (1.0 - pieghe) - 0.25 * spigolo) * patina;
	c = tinta * (0.55 + 0.65 * nube) * mix(0.35, 1.0, smoothstep(0.05, 0.75, pieghe)); c = mix(c, tinta * 1.7, smoothstep(0.45, 1.0, spigolo) * 0.6);
	c = mix(c, vec3(0.115, 0.290, 0.250) * (0.6 + 0.7 * nube), verde * 0.85); metallo = mix(0.62, 0.05, verde); ruvido = mix(0.34, 0.80, verde); h = (rum3(q * 8.0) - 0.5) * 0.010;
}

void mattoni(vec3 tinta, vec3 p, vec3 q, float pieghe, float spigolo, out vec3 c, out float ruvido, out float h) {
	vec2 m = abs(nl.y) > 0.72 ? p.xz : (abs(nl.x) > 0.72 ? p.zy : p.xy);
	float corso = 0.145, lato = 0.40, fila = floor(m.y / corso), x = m.x / lato + 0.5 * mod(fila, 2.0) + 0.06 * h21(vec2(fila, 3.0)), col = floor(x);
	vec2 in_ = vec2((fract(x) - 0.5) * lato, (fract(m.y / corso) - 0.5) * corso), orlo = vec2(lato, corso) * 0.5 - abs(in_);
	float caso = h21(vec2(fila, col)), fuga = smoothstep(0.016, 0.005, min(orlo.x, orlo.y) + 0.007 * (rum3(q * 17.0) - 0.5)), nube = fbm3(q * 2.7);
	c = tinta * (0.52 + 0.62 * caso) * (0.70 + 0.55 * nube);
	c = mix(c, c * vec3(0.50, 0.52, 0.74), step(0.76, h21(vec2(col, fila + 9.0))));                     // quelli cotti troppo, quasi viola
	c = mix(c, vec3(0.105, 0.092, 0.092), fuga * 0.88);
	c *= mix(0.40, 1.0, smoothstep(0.1, 0.8, pieghe));
	c = mix(c, tinta * 1.35, smoothstep(0.55, 1.0, spigolo) * 0.35);
	ruvido = 0.86;
	h = -fuga * 0.016 + (caso - 0.5) * 0.010 + (rum3(q * 13.0) - 0.5) * 0.010;
}

void fragment() {
	if (mondo.y > 0.40 && (grande > 0.0 ? mi_copre_grande(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD, grande) : mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD))) discard;          // le cose basse (la neve, la lingua) non coprono nessuno: col foro restava un tondo ritagliato attorno a chi gioca
	bool su_porta = lumi == 1 && chi.y < -0.5;
	float mezza_porta = -chi.y - 1.0;
	if (lumi == 1 && chi.w != chi.z && (loc.x < chi.z || loc.x > chi.w)) discard;
	if (su_porta && loc.y < (2.0 + 4.15 * pow(max(1.0 - pow(abs(loc.x - chi.x) / (mezza_porta * 1.107), 2.2), 0.0), 0.6)) * (mezza_porta > 3.5 ? 1.12 : 1.0)) discard;
	if (lumi == 2 && chi.w < 0.0 && loc.y < 4.9) discard;
	float pieghe = COLOR.r, spigolo = COLOR.b, g = smoothstep(0.35, 0.65, COLOR.g), a = smoothstep(0.35, 0.65, COLOR.a);
	float k1 = g * a, k2 = (1.0 - g) * a, k3 = g * (1.0 - a), k4 = (1.0 - g) * (1.0 - a);
	if (dritta > 0.5) {
		float insieme = 1.0 - smoothstep(0.12, 0.30, abs(COLOR.g - COLOR.a)), s14 = smoothstep(0.35, 0.65, 0.5 * (COLOR.g + COLOR.a));
		k1 = mix(k1, s14, insieme); k4 = mix(k4, 1.0 - s14, insieme); k2 *= 1.0 - insieme; k3 *= 1.0 - insieme;
	}
	vec3 q = loc + seme * 23.0;
	// sulle costole allungate le quote dei cerchi restano quelle scolpite: sennò la ruggine colava da un cerchio che lì non c'è, con un taglio netto a otto metri
	float alta = lumi == 2 && chi.z > 0.0 && loc.y > 5.0 ? 5.0 + (loc.y - 5.0) * 5.5 / (abs(chi.w) - 5.0) : loc.y;
	float passo = max(length(dFdx(loc)), length(dFdy(loc))), vicino = smoothstep(0.020, 0.005, passo);
	float fiato = respiro(mondo);
	vec3 c = vec3(0.0), luce = vec3(0.0);
	float metallo = 0.0, ruvido = 0.7, h = 0.0;
	float filo_sc = 0.0;              // le scaglie: quanto prende il lume l'orlo di ognuna
	vec2 pende = vec2(0.0);           // il rilievo letto nelle uv (le ossa): di quanto sale per metro
	vec3 c1; float m1 = 0.0, r1 = 0.7, h1 = 0.0;
	bool con_uv = dot(UV, UV) > 0.000001;
	int primo_qui = primo == 0 && !con_uv ? 11 : (squame > 0.5 && con_uv ? 0 : primo);          // quello che è scolpito in mezzo alle scaglie (la palpebra sopra la porta) non ha UV: è pelle
	vec3 tinta_sc = squame > 0.5 ? colore4 : colore;

	if (k1 > 0.002) {
		if (primo_qui == 0) {
			// ---- scaglie: corno e basalto, quasi nere e fredde; cresciute ad archi che seguono l'orlo, con la chiglia in mezzo; il taglio è lucido. (A doghe dritte parevano assi.)
			float numero = floor((UV.x + 2.0) * 0.25), u = UV.x - 4.0 * numero, au = min(abs(u), 1.0);
			float lunga = max(SC_ALTO + SC_PUNTA * (pow(1.0 - au, SC_TONDA) - pow(au, SC_TONDA)), 0.12), da = UV.y * lunga, sotto = (1.0 - UV.y) * lunga;
			float caso = h21(vec2(numero, floor(seme * 97.0)));
			vec2 s = vec2(u * 0.583, da) + caso * 9.0;
			float nube = fbm(s * 2.2), storto = 0.13 * (rum(s * vec2(2.4, 1.3)) - 0.5), giro = (da + storto) * (6.0 - 1.6 * caso);
			float onda = 0.5 + 0.5 * cos(giro * 6.2832), arco = onda * smoothstep(0.75, 0.15, da) * (0.35 + 0.65 * rum(vec2(floor(giro + 0.5) * 3.1, numero + caso * 7.0)));
			float doghe = rum(vec2(u * 7.0 + caso * 40.0, da * 0.7)), taglio = smoothstep(0.075, 0.012, da), lustro = smoothstep(0.62, 0.0, da), chiglia = exp(-pow(u / 0.13, 2.0));
			float macchia = smoothstep(0.42, 0.72, fbm(s * 1.4 + 6.0));
			c1 = tinta_sc * (0.50 + 0.55 * nube) * (0.88 + 0.16 * doghe) * (0.90 + 0.17 * arco) * (0.70 + 0.55 * caso) * mix(0.80, 1.12, macchia);
			c1 = mix(c1, c1 * vec3(0.70, 0.88, 1.40), smoothstep(0.35, 0.8, rum(s * 1.3 + 3.0)) * 0.55);
			c1 *= mix(0.60, 1.25, lustro);
			c1 = mix(c1, tinta_sc * vec3(1.85, 1.95, 2.15), max(max(taglio * 0.75, smoothstep(0.55, 1.0, spigolo) * 0.55), chiglia * 0.16 * lustro));
			// graffi e intacche dove passano gli attrezzi
			float graffio = smoothstep(0.86, 0.97, rum(vec2(dot(s, vec2(0.8, 0.6)) * 2.4, dot(s, vec2(-0.6, 0.8)) * 34.0))) * vicino;
			c1 = mix(c1, tinta_sc * 1.5, graffio * 0.08);
			c1 *= mix(0.16, 1.0, smoothstep(0.02, 0.34, sotto)) * mix(0.30, 1.0, smoothstep(0.05, 0.8, pieghe));
			r1 = mix(0.44 + 0.16 * nube, 0.22, max(taglio, chiglia * 0.35 * lustro)); m1 = 0.10;
			filo_sc = k1 * (2.3 * smoothstep(0.085 + passo, 0.012, da) + 1.7 * lustro * lustro + 0.8 * chiglia * lustro) * mix(0.30, 1.0, caso) * mix(0.45, 1.0, pieghe);
			h1 = (nube - 0.5) * 0.018 + (doghe - 0.5) * 0.003;
			// il respiro passa da sotto la punta di chi copre (le punte stanno ai lati, |u| = 1): mezzelune staccate, mai un filo tutt'attorno; e solo dentro una macchia, che finisce
			// a squame intere: sull'orlo una sì e una no
			vec2 qui = fiati(vec2(mondo.x + mondo.z - origine.x - origine.z, mondo.y));
			float viva = smoothstep(0.06, 0.60, qui.x - 0.36 * caso), punta_ = smoothstep(0.18, 0.92, au);
			luce += k1 * brace * filtra * viva * (1.35 * exp(-sotto / mix(0.014, 0.080, viva * punta_)) * punta_ + 0.20 * exp(-sotto / 0.30) * (0.25 + 0.75 * punta_)) * (0.12 + 1.10 * qui.y) * mix(1.0, 0.5, smoothstep(4.0, 9.0, loc.y));
			if (brina > 0.0) {
				float cristalli = rum(s * vec2(27.0, 19.0)), gelo = brina * smoothstep(0.10, 0.55, qui.x) * smoothstep(0.30, 0.02, da + 0.26 * (rum(s * vec2(8.0, 3.0) + 17.0) - 0.35));          // l'orlo soltanto, a dita: su tutta la scaglia pareva nuvole
				c1 = mix(c1, vec3(0.250, 0.345, 0.430) * (0.72 + 0.5 * cristalli), gelo * 0.62); r1 = mix(r1, 0.62, gelo); h1 += gelo * cristalli * 0.004 * vicino;
			}
		} else if (primo_qui == 1) {
			ossa(colore, q, UV, pieghe, spigolo, vicino, seme, alta, c1, r1, h1, pende);
		} else if (primo_qui == 2) {
			mattoni(colore, loc, q, pieghe, spigolo, c1, r1, h1);
		} else if (primo_qui == 3) {
			// legno affumicato: la fibra corre lungo UV.y
			float fibra = rum(vec2(UV.x * 40.0, UV.y * 1.6)), larga = rum(vec2(UV.x * 9.0, UV.y * 0.7 + 3.0));
			c1 = colore * (0.45 + 0.65 * larga) * (0.70 + 0.55 * fibra) * mix(0.4, 1.0, smoothstep(0.1, 0.8, pieghe));
			c1 = mix(c1, colore * 1.6, smoothstep(0.5, 1.0, spigolo) * 0.35); r1 = 0.82; h1 = (fibra - 0.5) * 0.012;
		} else if (primo_qui == 4) {
			// cuoio tirato e unto
			float nube = fbm3(q * 2.1), grana = rum3(q * 38.0);
			c1 = colore * (0.50 + 0.70 * nube) * (0.86 + 0.22 * grana) * mix(0.32, 1.0, smoothstep(0.1, 0.8, pieghe));
			c1 = mix(c1, colore * 1.9, smoothstep(0.45, 1.0, spigolo) * 0.40); r1 = 0.50 + 0.24 * nube; h1 = (grana - 0.5) * 0.005 * vicino + (nube - 0.5) * 0.02;
		} else if (primo_qui == 5) {
			// scoria e carbone: nero vetroso, bolle, qualche vena ancora viva
			float nube = fbm3(q * 3.0), bolle = rum3(q * 14.0);
			c1 = colore * (0.40 + 0.85 * nube) * (0.65 + 0.55 * bolle) * mix(0.35, 1.0, pieghe); r1 = mix(0.85, 0.30, smoothstep(0.55, 0.75, bolle)); h1 = (bolle - 0.5) * 0.03;
			float viva = smoothstep(0.56, 0.70, rum3(q * 1.9 + 7.0)) * smoothstep(0.55, 0.25, pieghe);
			luce += k1 * rovente(calore * viva * (0.65 + 0.35 * fiato)) * 0.9;
			// quella traboccata da una canaletta: la crosta è spaccata e sotto è ancora rossa (tutta nera, contro il metallo, era una sagoma ritagliata)
			if (lumi == 5) { float spacco = abs(rum3(q * 6.5 + 1.3 * nube) - 0.5); luce += k1 * rovente(0.70 * smoothstep(0.085, 0.010, spacco) + 0.30 * smoothstep(0.55, 0.20, pieghe)) * (0.75 + 0.25 * fiato); c1 *= 1.25; }
		} else if (primo_qui == 6) {
			// basalto e ossidiana: nero liscio, scheggiato, con un filo di viola
			float nube = fbm3(q * 1.3), grana = rum3(q * 11.0);
			c1 = colore * (0.45 + 0.70 * nube) * (0.82 + 0.30 * grana) * mix(0.30, 1.0, smoothstep(0.05, 0.8, pieghe));
			c1 = mix(c1, colore * vec3(1.9, 1.8, 2.1), smoothstep(0.50, 1.0, spigolo) * 0.55); r1 = mix(0.62, 0.30, smoothstep(0.4, 0.8, nube)); h1 = (grana - 0.5) * 0.004 * vicino + (nube - 0.5) * 0.03;
		} else if (primo_qui == 8 || primo_qui == 10) {
			// la pelle tesa fra le costole, lontana e quasi nera: le stesse scaglie, disegnate. Ogni punto è della scaglia più alta che ci arriva sopra.
			vec2 s = primo_qui == 8 ? UV * 0.80 : vec2(mondo.x + mondo.z, mondo.y) * 0.72;
			if (primo_qui == 10) { pieghe = 1.0; spigolo = 0.0; }
			float j = floor(s.y / SC_ALTO), da = 0.0, sotto = 9.0, numero = 0.0, uu = 0.0, copre = 1.0;
			for (float k = 1.0; k >= -1.0; k -= 1.0) {
				float jj = j + k, x = s.x / 1.1667 + 0.5 * mod(jj, 2.0), i = floor(x), u = (fract(x) - 0.5) * 2.0;
				float orlo = jj * SC_ALTO + SC_PUNTA * pow(abs(u), SC_TONDA) + 0.10 * (h21(vec2(i, jj)) - 0.5);
				if (s.y >= orlo) { da = s.y - orlo; numero = h21(vec2(i + 3.0, jj)); uu = u; break; }
				if (orlo - s.y < sotto) { sotto = orlo - s.y; copre = abs(u); }
			}
			float nube = fbm(s * 0.9), doghe = rum(vec2(uu * 9.0 + numero * 40.0, da * 0.9));
			c1 = colore * (0.40 + 0.50 * nube) * (0.65 + 0.60 * numero) * (0.8 + 0.3 * doghe) * mix(0.45, 1.25, smoothstep(0.75, 0.0, da)) * mix(0.20, 1.0, smoothstep(0.0, 0.26, sotto)) * mix(0.35, 1.0, pieghe);
			c1 = mix(c1, colore * 1.45, smoothstep(0.11, 0.01, da) * 0.45 * smoothstep(0.35, 0.70, rum(s * 0.45 + 3.0)));
			r1 = 0.6; h1 = -da * 0.10 + (doghe - 0.5) * 0.02;
			// un filo di chiaro freddo, che la fa leggere dietro le ossa calde; e il respiro, largo e morbido
			luce += k1 * c1 * (sotto_forza > 5.0 ? vec3(0.50, 0.40, 0.42) : vec3(0.88, 0.97, 1.22)) + k1 * di_lontano * colore * (1.9 * smoothstep(0.13 + passo, 0.02, da) + 0.9 * smoothstep(0.75, 0.0, da)) * mix(0.25, 1.0, numero) * pieghe;
			if (sotto_forza > 5.0) luce += k1 * mix(sotto_colore, vec3(1.0, 0.62, 0.30), 0.55) * colore * sotto_forza * 0.20 * (0.70 + 0.45 * fiato) * (0.80 * smoothstep(0.55, 0.0, da) + 0.35 * smoothstep(1.1, 0.0, da)) * mix(0.35, 1.0, numero) * exp(-max(mondo.y + 1.7, 0.0) / sotto_alto);          // sopra il lago l'orlo di ogni scaglia prende la lava
			float dove = smoothstep(0.60, 0.88, rum((mondo.xz - origine.xz) * vec2(0.21, 0.17) + vec2(0.0, mondo.y * 0.10)) + 0.16 * (numero - 0.5));
			luce += k1 * brace * filtra * smoothstep(0.80, 0.10, copre) * (0.60 * exp(-sotto / 0.08) + 0.16 * exp(-sotto / 0.34)) * dove * (0.10 + 0.80 * fiato);
		} else if (primo_qui == 9) {
			gengiva(colore, q, pieghe, spigolo, vicino, passo, c1, r1, h1);
		} else if (primo_qui == 11) {
			// la pelle del muso: squame in file, che seguono la forma; ognuna è chiara e lucida sulla punta e scura dove si infila sotto quella dopo. (A celle pareva terra secca.)
			vec3 sq = squame_muso(loc); float nube = fbm3(q * 0.9), grana = rum3(q * 12.0), netta = smoothstep(0.075, 0.020, passo), fuga = smoothstep(0.30, 0.06, sq.x) * netta;
			c1 = colore * (0.46 + 0.50 * nube) * (0.70 + 0.52 * sq.y) * (0.90 + 0.16 * grana) * mix(1.0, mix(1.20, 0.62, sq.z), netta) * (1.0 - 0.74 * fuga) * mix(0.22, 1.0, smoothstep(0.08, 0.85, pieghe));
			c1 = mix(c1, c1 * vec3(0.70, 1.02, 1.18), smoothstep(0.40, 0.75, rum3(q * 0.6 + 4.0)) * 0.6);
			float punta_s = smoothstep(0.24, 0.36, sq.x) * smoothstep(0.60, 0.40, sq.x) * smoothstep(0.55, 0.15, sq.z) * netta;
			c1 = mix(c1, colore * vec3(1.95, 2.0, 2.08), smoothstep(0.45, 1.0, spigolo) * 0.45 + 0.34 * punta_s); r1 = 0.46 + 0.20 * grana - 0.14 * max(smoothstep(0.5, 1.0, spigolo), punta_s);
			h1 = (smoothstep(0.02, 0.45, sq.x) * 0.030 - sq.z * 0.020) * smoothstep(0.045, 0.012, passo) + (grana - 0.5) * 0.003 * vicino;
		} else if (primo_qui == 12) {
			// guscio d'uovo impietrito: liscio, color ardesia, picchiettato; dov'è rotto si vede il gesso bianco, dal fondo sale il nero del fuoco. (Con le crepe dell'osso pareva una tinozza.)
			vec3 w = q + 0.20 * (vec3(rum3(q * 2.9 + 2.0), rum3(q * 2.9 + 11.0), rum3(q * 2.9 + 23.0)) - 0.5) + 0.07 * (vec3(rum3(q * 7.7 + 5.0), rum3(q * 7.7 + 13.0), rum3(q * 7.7 + 29.0)) - 0.5);          // storto due volte, sennò le macchie sono quadretti
			float nube = fbm3(w * 1.1), chiazze = smoothstep(0.50, 0.70, fbm3(w * 2.3 + 3.0)), punti = smoothstep(0.58, 0.72, fbm3(w * 6.1 + 9.0)), grana = fbm3(w * 15.0);
			c1 = colore * (0.74 + 0.46 * nube) * (0.88 + 0.22 * grana) * mix(0.34, 1.0, smoothstep(0.05, 0.75, pieghe));
			c1 *= mix(vec3(1.0), vec3(0.66, 0.60, 0.68), chiazze * 0.75) * mix(vec3(1.0), vec3(0.46, 0.38, 0.40), punti * 0.62);
			c1 = mix(c1, vec3(0.52, 0.50, 0.45) * (0.7 + 0.5 * grana), smoothstep(0.42, 0.82, spigolo + 0.22 * (grana - 0.5)) * 0.80);
			c1 *= mix(vec3(0.16, 0.14, 0.14), vec3(1.0), smoothstep(0.15, 1.35, loc.y + 0.9 * (nube - 0.5)));
			r1 = 0.30 + 0.22 * nube + 0.16 * chiazze; h1 = (nube - 0.5) * 0.014 + (grana - 0.5) * 0.003 * vicino;
		} else if (primo_qui == 13) {
			// la lingua, impietrita: ruvida di papille grosse come un'unghia, chiare in punta; in mezzo, dove si passa, sono consumate e la pietra è lucida; i bordi sono lisci e umidi.
			// UV in metri (x spostata di 40, così non è mai zero). Verso la punta ci si è fermato il gelo.
			vec2 s = UV - vec2(40.0, 0.0); float nube = fbm(s * 1.1 + 3.0), larga = fbm(s * vec2(2.6, 0.9) + 11.0), grana = rum(s * 23.0), consumo = exp(-pow(s.x / 1.15, 2.0)) * smoothstep(0.30, 0.62, larga + 0.12), netta = smoothstep(0.024, 0.008, passo);
			vec2 giro_s = mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83)) * s; float punti = max(buchi(giro_s * 11.0, 0.90, 2.0), buchi(giro_s.yx * 16.0 + 5.0, 0.80, 4.0) * 0.8) * netta * (1.0 - 0.75 * consumo) * smoothstep(0.95, 0.45, spigolo);
			c1 = colore * (0.62 + 0.46 * nube) * (0.80 + 0.36 * larga) * (0.90 + 0.18 * grana) * mix(vec3(0.24, 0.14, 0.13), vec3(1.0), smoothstep(0.05, 0.90, pieghe));
			c1 = mix(c1, c1 * vec3(1.12, 0.80, 0.76), smoothstep(0.42, 0.66, fbm(s * 0.75 + 17.0)) * 0.7);          // macchie più vive, dove la pietra non ha preso
			c1 = mix(c1, colore * vec3(1.45, 1.60, 1.62), 0.50 * punti + 0.42 * consumo + 0.22 * smoothstep(0.35, 0.9, spigolo)); c1 *= 1.0 - 0.34 * netta * (1.0 - punti) * (1.0 - consumo) * smoothstep(0.95, 0.45, spigolo);
			float gelo = smoothstep(0.10, -0.55, s.y - 2.6 + 2.6 * (fbm(s * 0.9 + 7.0) - 0.5)) * smoothstep(0.30, 0.70, fbm(s * 3.1));
			c1 = mix(c1, vec3(0.34, 0.41, 0.52) * (0.75 + 0.4 * grana), gelo * 0.75);
			r1 = mix(mix(0.62, 0.30, max(consumo, smoothstep(0.35, 0.8, spigolo) * 0.8)), 0.80, gelo); h1 = punti * 0.012 + (larga - 0.5) * 0.020 * smoothstep(0.06, 0.02, passo) + (grana - 0.5) * 0.003 * vicino;
		} else {
			// lamiera dipinta e rinvenuta: il colore dell'ala, bozzi, colature di ruggine
			float nube = fbm3(q * 1.5), bozzi = rum3(q * 4.5 + 2.0), riga = rum(vec2(loc.x * 7.0, loc.y * 0.6));
			c1 = colore * (0.45 + 0.60 * nube) * (0.85 + 0.25 * bozzi) * mix(0.35, 1.0, smoothstep(0.1, 0.8, pieghe));
			c1 = mix(c1, vec3(0.20, 0.10, 0.06), smoothstep(0.60, 0.82, riga * 0.6 + nube * 0.55) * 0.75);
			c1 = mix(c1, colore * 1.9, smoothstep(0.45, 1.0, spigolo) * 0.50); m1 = 0.30; r1 = 0.46 + 0.25 * nube; h1 = (bozzi - 0.5) * 0.020;
		}
		c += k1 * c1; metallo += k1 * m1; ruvido = mix(ruvido, r1, k1); h += k1 * h1;
	}
	if (k2 > 0.002 && secondo == 1 && !(lumi == 3 && !con_uv)) {          // nel varco, senza UV c'è l'occhio
		// ---- la carne di roccia, dove una scaglia manca: fasci cupi che scendono, lucidi; dove il drago respira i tendini fra l'uno e l'altro si accendono
		vec2 s = vec2(loc.x + loc.z, loc.y), qui = fiati(vec2(mondo.x + mondo.z - origine.x - origine.z, mondo.y));
		float fascio = rum(vec2(s.x * 11.0 + 1.8 * rum(s * vec2(1.3, 0.8)), s.y * 0.7)), nube = fbm3(q * 1.6), vena = abs(rum(vec2(s.x * 3.1 + 1.6 * rum(s * vec2(1.2, 1.5)), s.y * 0.9 + 4.0)) - 0.5), filo = smoothstep(0.050, 0.006, vena) * smoothstep(0.30, 0.60, rum(s * 1.7 + 9.0));
		c += k2 * vec3(0.098, 0.040, 0.043) * (0.22 + 1.05 * fascio * fascio) * (0.45 + 0.80 * nube) * mix(0.06, 1.0, pieghe * pieghe);
		luce += k2 * brace * (filo * (0.03 + 0.80 * qui.x) + 0.07 * qui.x * (1.0 - pieghe)) * (0.15 + 0.85 * qui.y) * filtra;
		ruvido = mix(ruvido, 0.44, k2); h += k2 * (fascio * 0.020 - filo * 0.012);
	} else if (k2 > 0.002 && (secondo == 2 || (secondo == 0 && cola > 0.0 && per_b > 0.5 && loc.y < 0.46))) {
		// ---- carboni: la crosta è nera, con la cenere sulle facce che guardano in su; nelle fessure sono vivi, ognuno col suo tremito
		// (sotto il crogiolo sono grossi come una testa: grana larga e meno caldo, sennò il giallo si riempiva di curve di livello)
		bool grossi = secondo == 0; float grana = rum3(q * (grossi ? 9.0 : 34.0)), nube = rum3(q * (grossi ? 4.0 : 13.0)), sbuffo = 0.80 + 0.20 * sin(TIME * (1.6 + 1.4 * nube) + nube * 19.0), t;
		if (grossi) t = 0.70 * pow(clamp(spigolo * 1.12, 0.0, 1.0), 1.7) * (0.82 + 0.18 * sin(TIME * 1.1 + loc.x * 2.0 + loc.z * 1.4));          // qui il caldo sta solo nelle fessure (lo sa la forma): col rumore dentro la rampa venivano scarabocchi gialli
		else t = calore * smoothstep(0.10, 0.95, spigolo + 0.34 * (grana - 0.5) + 0.22 * (nube - 0.5)) * sbuffo;
		c += k2 * mix(vec3(0.030, 0.028, 0.030), vec3(0.300, 0.285, 0.275), smoothstep(0.35, 0.95, nl.y) * smoothstep(0.35, 0.75, nube) * 0.55) * (0.6 + 0.7 * grana);
		vec3 r = rovente(t); luce += k2 * mix(r, brace * dot(r, vec3(0.45, 0.45, 0.10)) * 1.9, smoothstep(0.35, 0.75, brace.b)) * 1.5; ruvido = mix(ruvido, 0.85, k2); h += k2 * (grana - 0.5) * 0.004 * vicino;
	} else if (k2 > 0.002 && secondo == 3) {
		// ---- acqua di neve, quasi nera, che trema appena; dentro, il riflesso freddo di quello che sta in alto
		vec2 s = mondo.xz; float o1 = rum(s * 5.0 + TIME * 0.22), o2 = rum(s * 11.0 - TIME * 0.31), cresta = smoothstep(0.64, 0.80, 0.6 * o1 + 0.4 * o2), orlo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		c += k2 * vec3(0.014, 0.050, 0.075); luce += k2 * (vec3(0.012, 0.060, 0.092) * (0.35 + 0.65 * o1) + freddo * (0.20 * cresta * cresta + 0.07 * orlo)); ruvido = mix(ruvido, 0.08, k2); h += k2 * (o1 * 0.6 + o2 * 0.4) * 0.012;
	} else if (k2 > 0.002 && secondo == 4) {
		// ---- ferro appena uscito dal fuoco: bianco e oro in mezzo, rosso e poi grigio verso l'orlo che si raffredda, con le scaglie nere dell'ossido
		float grana = rum3(q * 17.0), colpi = rum3(q * 8.5 + 3.0), ossido = smoothstep(0.50, 0.70, rum3(q * 7.0) + 0.55 * (0.60 - spigolo)), t = calore * (0.86 * pow(spigolo, 1.7) + 0.10 * (grana - 0.5) + 0.20 * (colpi - 0.5) * smoothstep(0.15, 0.6, spigolo));
		c += k2 * vec3(0.115, 0.105, 0.110) * mix(1.0, 0.4, ossido) * pieghe; luce += k2 * rovente(t * (1.0 - 0.45 * ossido)) * 1.05; ruvido = mix(ruvido, 0.55, k2); h += k2 * (ossido * 0.004 + (colpi - 0.5) * 0.014) * vicino;
	} else if (k2 > 0.002 && secondo == 5) {
		vec3 co; float mo, ro, ho; rame(colore2, q, pieghe, spigolo, co, mo, ro, ho);
		c += k2 * co; metallo += k2 * mo; ruvido = mix(ruvido, ro, k2); h += k2 * ho;
	} else if (k2 > 0.002 && muso == 1) {
		// ---- l'occhio che dorme, socchiuso: oro vivo, più chiaro in mezzo, con la fessura nera della pupilla; ogni tanto trema
		float dx = abs(loc.x) - 4.75, in_mezzo = exp(-pow(dx / 1.25, 2.0)), pupilla = smoothstep(0.05, 0.20, abs(dx + 0.10 * sin(TIME * 0.4))), raggi = rum(vec2(dx * 9.0, loc.y * 1.3)), sogna = 0.88 + 0.12 * sin(TIME * 0.83) * sin(TIME * 0.37 + 1.0);
		luce += k2 * mix(vec3(0.95, 0.20, 0.012), vec3(1.55, 0.86, 0.16), clamp(in_mezzo * (0.55 + 0.75 * raggi), 0.0, 1.0)) * calore * 2.1 * mix(0.05, 1.0, pupilla) * sogna * mix(0.45, 1.0, pieghe); c += k2 * vec3(0.02); ruvido = mix(ruvido, 0.15, k2);
	} else if (k2 > 0.002) {
		// ---- la seconda materia scotta. Ferma: una crosta nera spaccata, che dalle crepe lascia vedere il fuoco. Se cola: vene lunghe che scendono.
		float t, scotta = (lumi == 4 ? chi.x : calore) * mix(1.0, spigolo, per_b) * (lumi == 1 ? mix(0.30, 1.05, fract(seme * 37.0)) : 1.0);
		if (nucleo.z > 0.0) scotta *= mix(nucleo.w, 1.0, smoothstep(nucleo.z, 0.0, distance(loc.xy, nucleo.xy) + 0.35 * (rum3(q * 1.7) - 0.5)));
		if (batte > 0.0) scotta *= mix(1.0, 0.62 + 0.48 * battito(), batte);
		if (lumi == 5) {
			// la canaletta: in mezzo corre, ai lati fa la crosta; zattere nere che se ne vanno con lui. A tratti è quasi tutta crosta, a tratti è vivo (tutto acceso uguale pareva un pannello)
			float via = loc.z + chi.x, di_lato = clamp(abs(loc.x) / 0.50, 0.0, 1.0); vec2 s = vec2(loc.x * 2.1, via * 1.50 - TIME * cola * 1.5 * mix(1.0, 0.55, di_lato));
			float vive = smoothstep(0.30, 0.72, rum(vec2(via * 0.17, floor(chi.x / 40.0) * 7.0 + 2.0))), zattere = fbm(s * 1.5 + 0.40 * vec2(rum(s * 2.2), rum(s * 2.2 + 7.0))) - 0.26 * di_lato * di_lato, apre = mix(0.50, 0.30, vive);
			float libero = smoothstep(apre - 0.02, apre + 0.13, zattere), orlo_z = smoothstep(0.055, 0.0, abs(zattere - apre)), fili = smoothstep(0.085, 0.010, abs(rum(s * 1.9 + 0.7 * rum(s * 3.1) + 11.0) - 0.5)) * smoothstep(0.35, 0.65, rum(s * 0.9 + 27.0)) * (1.0 - libero);
			t = scotta * (0.10 + 0.95 * libero * (0.74 + 0.50 * rum(s * vec2(1.7, 1.1) + 3.0)) + 0.45 * orlo_z + 0.34 * fili * vive); h += k2 * (1.0 - libero) * 0.030;
			c += k2 * vec3(0.050, 0.044, 0.046) * (1.0 - libero) * (0.6 + 0.8 * rum(s * 9.0));
		} else if (getto > 0.5 && con_uv) {
			// il metallo che cade: strie lunghe che corrono in giù, scaglie di crosta che se le porta via, e il chiaro solo in mezzo: ai lati si raffredda ed è rosso (acceso tutto uguale
			// era una barra gialla). UV.x = l'angolo attorno, UV.y = i metri caduti
			float giu = UV.y, corre = TIME * cola, davanti = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			float lunghe = rum(vec2(UV.x * 4.5 + 0.9 * rum(vec2(giu * 1.3, 2.0)), giu * 0.62 - corre)), fini = rum(vec2(UV.x * 11.0 + 0.8 * lunghe, giu * 1.1 - corre * 1.35)), onda = rum(vec2(UV.x * 1.3 + 5.0, giu * 1.7 - corre * 1.15));
			float crosta = smoothstep(0.64, 0.80, rum(vec2(UV.x * 2.7 + 9.0, giu * 1.35 - corre * 1.08)) + 0.22 * (fini - 0.5)) * smoothstep(0.35, 1.3, giu);
			t = scotta * mix(0.30, 0.86, pow(davanti, 1.7)) + 0.34 * (lunghe - 0.5) + 0.20 * (fini - 0.5) + 0.14 * (onda - 0.5) - 0.05 * giu - 0.40 * crosta; h += k2 * (lunghe * 0.030 + crosta * 0.016);
		} else if (cola > 0.0) {
			vec2 s = abs(nl.y) > 0.72 ? vec2(loc.x * 2.0, loc.z * 0.55 - TIME * cola * 0.5) : vec2(loc.x * 3.2 + loc.z * 2.0, loc.y * 0.75 + TIME * cola);
			float vene = fbm(vec2(s.x * 2.0, s.y)) , lente = rum(vec2(s.x * 0.9 + 4.0, s.y * 0.6));
			float fianco = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.4);
			t = scotta * (1.0 - 0.42 * fianco) + 0.62 * (vene - 0.5) + 0.34 * (lente - 0.5); h += k2 * (vene - 0.5) * 0.05;
			if (getto > 0.5 && loc.y > 3.0) t = 0.80 * scotta + 0.55 * (vene - 0.5) + 0.25 * (lente - 0.5) - 0.62 * smoothstep(4.45, 5.75, loc.y) - 0.55 * smoothstep(0.75, 0.25, pieghe);          // dentro la ferita: vivo in fondo, dove esce, rosso cupo verso l'alto e contro le labbra (tutto chiaro era un cartoncino)
		} else {
			vec2 s = abs(nl.y) > 0.72 ? loc.xz : vec2(loc.x + loc.z, loc.y);
			vec2 cr = celle(s * 2.3 + 0.45 * vec2(rum(s * 2.1), rum(s * 2.1 + 9.0)));
			float largo_ = mix(0.05, 0.34, rum(s * 0.8 + 3.0)), aperta = mix(0.25, 1.0, smoothstep(0.28, 0.55, rum(s * 1.5 + 21.0))), crepa = smoothstep(largo_, 0.0, cr.x) * aperta, alone = smoothstep(0.62, 0.0, cr.x) * aperta;
			t = scotta * (0.14 + 0.86 * crepa + 0.40 * alone) * (0.56 + 0.52 * fiato) + 0.08 * (rum(s * 6.0) - 0.5) * scotta; h += k2 * -crepa * 0.03;
		}
		c += k2 * vec3(0.035, 0.022, 0.022) * mix(0.4, 1.0, pieghe);
		// tinta dell'ala: dove il fuoco non è arancio, si sposta sul colore della brace
		vec3 r = rovente(t);
		float forte = dot(r, vec3(0.45, 0.45, 0.10));
		// nel varco l'occhio (scolpito, senza UV) ha il colore dell'ala in cui si entra
		if (lumi == 3 && !con_uv && loc.y < 6.05) {
			// un occhio di rettile, in piedi: l'iride a raggi, l'orlo scuro, la fessura nera nel mezzo
			vec2 o = vec2(loc.x / 0.135, (loc.y - 5.28) / 0.60); float raggio = length(o), apre = 0.24 + 0.08 * sin(TIME * 0.7 + seme * 20.0), fess = smoothstep(apre + 0.16, apre - 0.02, abs(o.x) / max(1.0 - o.y * o.y * 1.3, 0.05));
			float raggi = rum(vec2(atan(o.y * 0.55, abs(o.x) + 0.05) * 7.0, raggio * 2.2 + seme * 9.0));
			luce += k2 * chi.rgb * chi.rgb * chi.w * (0.30 + 0.95 * raggi) * smoothstep(1.02, 0.62, raggio) * (1.0 - 0.96 * fess) * 1.5 * (0.66 + 0.34 * fiato);
		}
		else if (lumi == 3 && !con_uv) luce += k2 * chi.rgb * chi.w * (0.20 + 1.05 * smoothstep(0.30, 0.75, fbm3(vec3(q.x * 5.0, q.y * 1.6, q.z * 3.0) + vec3(0.0, TIME * 0.05, 0.0)))) * mix(1.15, 0.30, smoothstep(0.35, 0.95, pieghe)) * (0.62 + 0.38 * fiato);
		else luce += k2 * mix(r, brace * forte * 1.9, smoothstep(0.35, 0.75, brace.b)) * (getto > 0.5 ? 0.92 : 1.35) * mix(0.5, 1.0, pieghe);
		ruvido = mix(ruvido, 0.8, k2);
	}
	if (k3 > 0.002) {
		float mf = 0.0, rf = 0.8, hf = 0.0; vec3 cf;
		if (terzo == 2) rame(colore_ferro, q, pieghe, spigolo, cf, mf, rf, hf);
		else if (terzo == 3) { gengiva(colore_ferro, q, pieghe, spigolo, vicino, passo, cf, rf, hf); }
		else if (terzo == 1 && loc.y < 0.55) { float soffio = fbm3(q * 2.3), grani = rum3(q * 26.0); cf = mix(vec3(0.26, 0.34, 0.50), vec3(0.58, 0.64, 0.74), smoothstep(0.30, 0.72, soffio)) * (0.90 + 0.18 * grani); hf = soffio * 0.03 + grani * 0.003 * vicino; }
		else batti(q, pieghe, spigolo, vicino, cf, mf, rf, hf);
		if (rinviene > 0.0 && con_uv) { 
			float via_ = UV.x + 0.05 * (fbm(mondo.xz * 3.1) - 0.5), r_ = clamp(1.0 - via_ / 0.24, 0.0, 1.0);
			cf = mix(cf, rinvenuto(cf, 0.22 + 0.36 * r_) * 0.75, smoothstep(0.0, 0.5, r_) * 0.55 * rinviene); cf *= mix(1.0, 0.55, smoothstep(0.75, 1.0, r_));
			luce += k3 * rinviene * rovente(0.52 * exp(-max(via_, 0.0) / 0.028)) * (0.45 + 0.65 * battito());
		}
		c += k3 * cf * mix(0.35, 1.0, smoothstep(0.05, 0.8, pieghe)); metallo += k3 * mf; ruvido = mix(ruvido, rf, k3); h += k3 * hf;
	}
	if (k4 > 0.002) {
		vec3 c4; float r4 = 0.7, h4 = 0.0, m4 = 0.0;
		if (quarto == 0) {
			rame(colore4, q, pieghe, spigolo, c4, m4, r4, h4);
		} else if (quarto == 1) {
			ossa(colore4, q, UV, pieghe, spigolo, vicino, seme, alta, c4, r4, h4, pende);
		} else if (quarto == 2) {
			float fibra = rum(vec2(UV.x * 40.0, UV.y * 1.6));
			c4 = colore4 * (0.45 + 0.80 * fibra) * mix(0.4, 1.0, pieghe); c4 = mix(c4, colore4 * 1.6, smoothstep(0.5, 1.0, spigolo) * 0.35); r4 = 0.82; h4 = (fibra - 0.5) * 0.012;
		} else if (quarto == 3) {
			mattoni(colore4, loc, q, pieghe, spigolo, c4, r4, h4);
		} else if (quarto == 6) {
			float nube = fbm3(q * 2.1), grana = rum3(q * 38.0);
			c4 = colore4 * (0.50 + 0.70 * nube) * (0.86 + 0.22 * grana) * mix(0.32, 1.0, smoothstep(0.1, 0.8, pieghe));
			c4 = mix(c4, colore4 * 1.9, smoothstep(0.45, 1.0, spigolo) * 0.40); r4 = 0.55 + 0.24 * nube; h4 = (grana - 0.5) * 0.005 * vicino + (nube - 0.5) * 0.02;
		} else if (quarto == 5) {
			// la membrana del polmone: viola di vino nelle pieghe, grigia e azzurra dove è tesa; le vene sono scure e in rilievo; il fiato si vede da dentro, a chiazze, dove la pelle è sottile.
			// (Tutta blu e tutta accesa pareva un palloncino.)
			float nube = fbm3(q * 1.1), maglia = fbm3(q * vec3(3.1, 2.1, 3.1) + 5.0), larga_v = abs(rum3(q * vec3(1.5, 0.9, 1.5) + 0.9 * nube) - 0.5), fine_v = abs(rum3(q * vec3(4.6, 3.0, 4.6) + 1.3 * nube) - 0.5), grana = rum3(q * 13.0);
			float vena_g = smoothstep(0.050, 0.008, larga_v), vena_f = smoothstep(0.050, 0.008, fine_v) * smoothstep(0.030, 0.012, passo), tesa = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.3), piena = smoothstep(0.30, 0.95, pieghe), sottile = smoothstep(0.40, 0.66, 0.5 * nube + 0.6 * maglia);
			c4 = mix(colore4 * vec3(0.85, 0.42, 0.58), colore4 * vec3(0.95, 1.10, 1.02), smoothstep(0.32, 0.62, 0.5 * maglia + 0.5 * nube)) * (0.42 + 0.60 * nube) * (0.86 + 0.24 * grana) * mix(0.12, 1.0, smoothstep(0.06, 0.88, pieghe));
			c4 = mix(c4, colore4 * vec3(0.52, 0.14, 0.24), max(vena_g * 0.80, vena_f * 0.50)); c4 = mix(c4, colore4 * vec3(1.5, 1.55, 1.5), smoothstep(0.55, 1.0, spigolo) * 0.30);
			r4 = 0.26 + 0.20 * maglia; h4 = (vena_g * 0.026 + vena_f * 0.008) * smoothstep(0.040, 0.012, passo) + (maglia - 0.5) * 0.030 + (grana - 0.5) * 0.002 * vicino;
			luce += k4 * brace * vec3(1.0, 1.10, 0.80) * tesa * piena * sottile * (0.03 + 0.36 * fiato) * (1.0 - 0.80 * max(vena_g, vena_f * 0.7));
		} else if (UV.x < -0.5) {
			ossa(OSSO_ROTTO, q, UV, pieghe, spigolo, vicino, seme, 9.0, c4, r4, h4, pende);
		} else if (UV.x > 0.5) {
			// di là dal fianco: la notte, e una luna enorme un poco velata. Sta lontana: spostandosi la si perde dietro l'orlo
			vec3 v = normalize(mondo - CAMERA_POSITION_WORLD), asse_x = normalize(MODEL_MATRIX[0].xyz), asse_z = normalize(MODEL_MATRIX[2].xyz);
			vec2 s = vec2(loc.x - 0.10, loc.y - 6.10) + vec2(dot(v, asse_x), v.y - 0.28) / max(-dot(v, asse_z), 0.25) * 1.7; float d = length(s - vec2(0.15, 0.10));
			float velo = fbm(s * 1.3 + vec2(TIME * 0.02, 0.0)), disco = smoothstep(0.98, 0.94, d), mari = smoothstep(0.42, 0.66, fbm(s * 2.1 + 5.0));
			c4 = vec3(0.004); luce += k4 * (mix(vec3(0.010, 0.026, 0.075), vec3(0.030, 0.075, 0.175), smoothstep(2.6, 0.6, d)) * (0.70 + 0.6 * velo) + disco * vec3(0.50, 0.62, 0.78) * (0.95 - 0.38 * mari) * (0.62 + 0.5 * velo) + vec3(0.07, 0.14, 0.27) * exp(-max(d - 0.95, 0.0) / 0.30) * (1.0 - disco) * 0.8);
		} else {
			float soffio = fbm3(q * 2.3); c4 = mix(vec3(0.24, 0.33, 0.50), vec3(0.56, 0.63, 0.74), smoothstep(0.30, 0.70, soffio)) * mix(0.35, 1.0, pieghe); r4 = 0.75; h4 = soffio * 0.02;
			luce += k4 * c4 * luna * 0.12;
		}
		c += k4 * c4; metallo += k4 * m4; ruvido = mix(ruvido, r4, k4); h += k4 * h4;
	}

	// ---- fumo: nero in alto e in terra
	float fumo = fuliggine * (smoothstep(5.0, 9.5, loc.y) * 0.55 + smoothstep(1.1, 0.0, loc.y) * 0.45) * (0.6 + 0.6 * rum3(q * 1.2 + 5.0));
	c *= 1.0 - clamp(fumo, 0.0, 0.85) * (1.0 - k2);

	NORMAL = rilievo(NORMAL, VERTEX, h, 1.0);
	if (dot(pende, pende) > 0.0) NORMAL = inclina(NORMAL, VERTEX, UV, clamp(pende, vec2(-1.4), vec2(1.4)));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// la normale con il rilievo, riportata nelle coordinate del pezzo: basta lo scarto rispetto a quella liscia
	vec3 np = normalize(nl + (n - normalize(nw)) * 0.8);

	// ---- i lumi dipinti
	vec3 l = vec3(0.0), torcia = mix(fiamma_colore, vec3(1.0, 0.88, 0.74), bianca), fuso = mix(colata_colore, vec3(1.0, 0.80, 0.58), bianca), sotto_qui = mix(sotto_colore, vec3(1.0, 0.66, 0.46), bianca * 0.8);
	float tr = tremola(seme);
	if (lumi == 1) {
		if (su_porta) {
			// sopra la porta: i due lumi ai suoi lati
			float dx = loc.x - chi.x, ds = dx < 0.0 ? -1.0 : 1.0;
			l += torcia * tr * lume(vec3(abs(dx), loc.yz), vec3(np.x * ds, np.yz), vec3(mezza_porta + 1.25, 3.05, 0.80), 5.4) * fiamma_forza;
		} else {
			float orlo_ = chi.w < 8.0 ? chi.w : chi.z;
			if (chi.x > 0.0) l += torcia * chi.x * tr * lume(loc, np, vec3(chi.z == chi.w ? chi.z : (chi.w < 8.0 ? chi.w - 1.25 : chi.z + 1.25), 3.05, 0.80), 5.4) * fiamma_forza;
			else if (chi.x < 0.0) l += luna * (lume(loc, np, vec3(0.10, 6.0, 0.95), 3.6) * 0.9 + lume(loc, np, vec3(0.10, 6.1, -0.30), 1.9) * 0.8);
			if (chi.y > 0.0) l += fuso * chi.y * (0.85 + 0.25 * fiato) * (lume_lungo(loc, np, vec3(chi.z == chi.w ? chi.z : orlo_, 0.0, 0.95), 0.7, 4.0, 6.6) * 1.35) * fiamma_forza;
		}
	} else if (lumi == 2) {
		if (chi.y > 1.5) l += fuso * (0.85 + 0.25 * fiato) * lume_lungo(loc, np, vec3(chi.x, 0.0, 0.95), 0.7, 4.0, 5.6) * 1.5 * fiamma_forza;
		else if (chi.y > 0.0) l += torcia * chi.y * tr * lume(loc, np, vec3(chi.x, 3.05, 0.80), 6.4) * 1.5 * fiamma_forza;
		else if (chi.y < 0.0) l += luna * lume(loc, np, vec3(chi.x, 5.8, 1.10), 5.4) * 1.5;
	} else if (lumi == 3) {
		// i due lumi ai lati della porta, dalle due parti del muro
		if (chi.w > 0.0) {
			vec3 di = vec3(loc.x < 0.0 ? -1.0 : 1.0, 1.0, loc.z < -0.3 ? -1.0 : 1.0);
			l += mix(chi.rgb, vec3(1.0, 0.88, 0.74), bianca) * chi.w * tr * lume(vec3(abs(loc.x), loc.y, abs(loc.z + 0.3)), np * di, vec3(4.25, 3.05, 1.25), 6.0) * (loc.z < -0.3 ? 0.9 : 1.6) * fiamma_forza;
		}
	} else if (lumi == 5) {
		l += fuso * 1.5 * lume(loc, np, vec3(0.0, -0.30, loc.z), 0.95);
	} else if (fiamma.w > 0.0) {
		l += torcia * tr * (lungo > 0.0 ? lume_lungo(loc, np, fiamma.xyz, fiamma.y, lungo, fiamma.w) : lume(loc, np, fiamma.xyz, fiamma.w)) * fiamma_forza;
	}
	if (lumi == 9 || sala > 0.0) {
		vec3 lustro_, vista = normalize(CAMERA_POSITION_WORLD - mondo);
		l += lumi_sala(mondo - origine, n, n, vista, clamp(ruvido, 0.0, 1.0), lustro_) * (lumi == 9 ? 1.6 : sala);
		luce += lustro_ * (0.05 + 0.35 * metallo + bagnato * (lumi == 1 ? mix(1.0, 0.30, smoothstep(5.3, 6.6, loc.y)) : 1.0) * (k1 + (terzo == 3 ? k3 : 0.0))) * (1.0 - 0.7 * ruvido) * mix(vec3(1.0), c * 4.0, metallo) * pieghe;
	}
	if (riverbero > 0.0) l += di_lontano * (0.75 + 1.1 * max(dot(np, nl), 0.0));
	// l'orlo di ogni scaglia, come un labbro lucido, prende il lume più vicino: più forte dalla parte di lui
	if (filo_sc > 0.0 && riverbero > 0.0) luce += filo_sc * di_lontano * tinta_sc * (0.30 + 1.10 * pow(clamp(dot(n, verso_lume) * 0.5 + 0.5, 0.0, 1.0), 1.6));
	if (fondo > 0.0) l += freddo * fondo * pow(max(dot(n, vec3(-0.46, 0.80, -0.38)) * 0.50 + 0.50, 0.0), 1.4);          // gira attorno: con meno, due pareti su quattro restavano nere
	// il chiarore della lava prende da sotto quello che guarda in giù, e respira
	if (sotto_forza > 0.0) l += sotto_qui * sotto_forza * (0.70 + 0.45 * fiato) * pow(clamp(0.5 - 0.5 * n.y, 0.0, 1.0), 1.6) * exp(-max(mondo.y + 1.7, 0.0) / sotto_alto);
	if (chiaro.w > 0.0) l += luna * chiaro.w * pow(clamp(dot(n, normalize(chiaro.xyz)), 0.0, 1.0), 1.6);
	luce += c * l * mix(0.30, 1.0, pieghe);
	if (dietro.w > 0.0) {
		vec3 al_fuoco = dietro.xyz - loc; float lontano = length(al_fuoco), di_taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4), preso = clamp(dot(np, al_fuoco / max(lontano, 0.01)) * 0.65 + 0.42, 0.0, 1.0);
		luce += dietro_colore * dietro.w * (c * (0.9 * preso * preso + 3.2 * di_taglio * preso) + k4 * vec3(0.10, 0.045, 0.012) * (0.35 + 1.4 * di_taglio) * preso) * (0.80 + 0.30 * fiato) / (1.0 + 0.030 * lontano * lontano);
	}
	if (filo_freddo > 0.0) luce += freddo * filo_freddo * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * smoothstep(-0.25, 0.55, n.y) * smoothstep(5.5, 9.5, loc.y) * mix(0.3, 1.0, pieghe) * (k1 + k4);

	ALBEDO = c;
	METALLIC = clamp(metallo, 0.0, 1.0);
	ROUGHNESS = clamp(ruvido, 0.05, 1.0);
	SPECULAR = 0.45;
	AO = mix(0.35, 1.0, pieghe);
	EMISSION = luce;
}

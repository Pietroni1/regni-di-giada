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
uniform vec3 altro_luce : source_color = vec3(0.0);               // se fa luce (di notte tutta, di giorno un terzo)
uniform float forza_luce = 0.0;
uniform float muschio = 0.5;
uniform vec3 verde : source_color = vec3(0.17, 0.27, 0.10);
uniform float colature = 0.6;       // le righe scure che lascia la pioggia
uniform float crepe = 0.5;
uniform float metallo = 0.0;        // 1 = bronzo: patina verde nelle pieghe, lucido sugli spigoli
uniform float verderame = 1.0;      // quanta patina: poca dove il fuoco e le mani lo tengono pulito
uniform float lucida = 0.0;         // giada, pietra levigata
uniform vec4 fiamma = vec4(0.0);    // una fiamma che la rischiara da vicino, senza una luce vera: dove sta (metri della statua) e fin dove arriva (0 = nessuna)
uniform vec3 fiamma_colore : source_color = vec3(0.4, 0.8, 1.0);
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

void vertex() {
	ps = mat3(MODEL_MATRIX) * VERTEX;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	alla_fiamma = fiamma.xyz - VERTEX;
	normale_sua = NORMAL;
	suo = VERTEX;
	seme = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917))) * 40.0;
}

// Una riga d'acqua che scende: fitta di traverso, lunghissima in giù, e solo a tratti.
float cola(vec2 p) {
	return smoothstep(0.55, 0.80, rum(vec2(p.x * 5.5, p.y * 0.45))) * smoothstep(0.35, 0.65, rum(vec2(p.x * 1.3 + 3.0, p.y * 0.3 + 5.0)));
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec3 q = ps + seme;
	float pieghe = COLOR.r, pietra_qui = COLOR.g, spigolo = COLOR.b, sotto = 1.0 - COLOR.a;
	vec3 n = normalize(nm);
	float grande = fbm3(q * 0.9);
	float media = fbm3(q * 3.1 + 4.0);
	float fine = rum3(q * 23.0);
	// pennellate larghe: la stessa pietra, più calda e più fredda
	vec3 c = mix(colore, rupe, sotto) * (0.70 + 0.46 * grande) * (0.86 + 0.26 * media);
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
	// crepe sottili, mai meno di un pixel e mezzo. Il pixel si misura sui metri, non sulle celle, la cui derivata salta sul filo e dove cambia il piano (lì niente crepa); e nascono e
	// si spengono con un rumore continuo: accese cella per cella ne restava spesso mezza, e il gradino in mezzo disegnava un tratteggio a scacchi
	vec2 v = celle(piano(q, n) * 0.85 + media * 0.5);
	float largo = max(0.012, passo * 1.6);
	float crepa = smoothstep(largo, 0.0, v.x) * smoothstep(0.43, 0.57, rum3(q * 1.25 + 31.0)) * (0.012 / largo) * crepe * step(fwidth(v.x), passo * 8.0);
	c *= 1.0 - 0.72 * crepa;
	float ruvida = mix(0.92, 0.32, giada), met = 0.0;
	if (metallo > 0.0) {
		float patina = clamp(smoothstep(0.40, 0.72, media) * 0.8 * verderame + smoothstep(0.75, 0.25, pieghe) * (0.4 + 0.6 * verderame) * smoothstep(0.0, 0.10, verderame), 0.0, 1.0);
		c = mix(c * 1.15, vec3(0.16, 0.40, 0.34) * (0.7 + 0.5 * grande), patina * 0.75);
		met = metallo * mix(0.85, 0.05, patina);
		ruvida = mix(0.36, 0.85, patina);
	}
	// il secondo materiale
	float al = 1.0 - pietra_qui;
	vec3 ca = altro * (0.75 + 0.4 * media) * mix(0.45, 1.0, pieghe);
	c = mix(c, ca, al);
	met = mix(met, altro_metallo, al);
	ruvida = mix(ruvida, 0.38, al);
	// il muschio: dove la pietra guarda in su e nelle pieghe in basso, a chiazze
	float su = smoothstep(0.35, 0.80, n.y + 0.28 * (media - 0.5));
	float basso = smoothstep(1.6, 0.0, ps.y) * smoothstep(0.75, 0.35, pieghe);
	float chiazza = smoothstep(0.38, 0.60, fbm3(q * 1.6 + 21.0));
	float mu = clamp(su * chiazza + basso * 0.8 * chiazza, 0.0, 1.0) * muschio * pietra_qui;
	c = mix(c, verde * (0.65 + 0.75 * fine) * (0.8 + 0.4 * grande), mu);
	ALBEDO = c;
	ROUGHNESS = mix(ruvida, 0.96, mu);
	METALLIC = met * (1.0 - mu);
	SPECULAR = 0.28;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * storta, 0.0)).xyz);
	NORMAL = rilievo(NORMAL, VERTEX, media * 0.55 + fine * 0.20 - crepa * 0.8 * smoothstep(0.0055, 0.0025, passo) + mu * 0.5 * fine + (alto_pelle - 0.5) * 1.5 - fuga * 0.9, 0.028);
	// di notte un filo di luna sui bordi stacca la figura dal buio
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	EMISSION = vec3(0.30, 0.40, 0.85) * bordo * notte * 0.13 * (0.3 + 0.7 * pieghe) * (0.5 + 0.5 * clamp(n.y + 0.4, 0.0, 1.0))
		+ altro_luce * forza_luce * al * mix(0.33, 1.0, notte) * (0.8 + 0.2 * sin(TIME * 1.7 + seme));
	if (fiamma.w > 0.0) {
		float lontana = length(alla_fiamma);
		float verso_lei = dot(alla_fiamma / max(lontana, 0.001), normalize(normale_sua));
		float arriva = pow(clamp(1.0 - lontana / fiamma.w, 0.0, 1.0), 1.8) * (0.12 + 0.88 * clamp(verso_lei * 0.85 + 0.15, 0.0, 1.0) + velo * clamp(0.35 - verso_lei, 0.0, 1.0) * (0.45 + 0.75 * pieghe));
		EMISSION += (c + 0.02) * fiamma_colore * arriva * mix(0.7, 4.2, notte) * (0.86 + 0.09 * sin(TIME * 9.0 + seme) + 0.05 * sin(TIME * 23.0 + seme * 3.0));
	}
}

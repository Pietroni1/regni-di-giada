shader_type spatial;
// La pietra degli obelischi (tools/effetti/obelischi.py). Dai colori dei vertici: R = quanta luce arriva nelle pieghe; G = 0 dove è il bavaglio (fune, catena, stoffa); B = quanto è spigolo;
// A = 0 sulla roccia di sotto, e dove anche G è 0 sulle ciotole. UV2.x = il pezzo; UV2.y = metri dalla rottura più vicina, o sotto zero sulle facce rotte; UV = (luce del nucleo già con le sue
// ombre, quale rottura) sulla pietra, (trefolo, metri) sulle funi. La luce esce solo da lì: dalla gola e dalle crepe, mai da una cosa trasparente appoggiata sopra.
// Sul bavaglio UV.x sotto zero dice che cos'è: -1 … -1,4 stoffa (e quanto si è di traverso), -2,t sabbia che cola (smette alla rottura t), -3 specchietti e campanelle, -4 la fetta che non c'è.
// I petali del boccio dicono dove si è: UV.y = 10 + di traverso (-1 … 1), UV2.y = 20 + dalla radice alla punta (0 … 1). Sui cerchi scritti UV = (metri lungo il cerchio, di traverso -1 … 1).
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/obelisco_volo.gdshaderinc"

uniform vec3 voce : source_color = vec3(0.54, 0.23, 0.75);           // il colore di chi sta dentro
uniform vec3 pietra : source_color = vec3(0.455, 0.425, 0.375);       // grigia calda: il freddo di notte ce lo mette già la luna
uniform vec3 rotta : source_color = vec3(0.60, 0.57, 0.52);          // com'è dentro, appena spaccata
uniform vec3 rupe : source_color = vec3(0.27, 0.235, 0.195);
uniform vec3 altro : source_color = vec3(0.50, 0.455, 0.375);        // il bavaglio
uniform float altro_metallo = 0.0;
uniform float altro_ruvido = 0.9;
uniform bool fune = true;                                             // il bavaglio è una fune: fibre lungo i trefoli
uniform float ruggine = 0.0;
uniform vec3 stoffa : source_color = vec3(0.35, 0.31, 0.22);          // gli stracci e i teli
uniform vec3 stoffa2 : source_color = vec3(0.36, 0.14, 0.09);
uniform float righe = 0.0;                                            // quante righe di `stoffa2` ha la tela, di traverso; meno di zero: solo una fascia sull'orlo
uniform vec3 lucido : source_color = vec3(0.42, 0.40, 0.37);          // specchietti, campanelle
uniform float lucido_ruvido = 0.10;
uniform vec3 coccio : source_color = vec3(0.41, 0.27, 0.195);         // terracotta, funghi, cera
uniform float coccio_ruvido = 0.72;
uniform vec3 verde : source_color = vec3(0.215, 0.215, 0.095);
uniform float muschio = 1.0;
uniform float licheni = 0.8;
uniform float colature = 0.6;
uniform float lucida = 0.0;                                           // giada, alabastro
uniform float traluce = 0.0;                                          // quanta luce del nucleo passa attraverso la pietra
uniform float venata = 0.0;                                           // giada: `pietra` è il fondo scuro, `pietra2` le nuvole chiare
uniform vec3 pietra2 : source_color = vec3(0.50, 0.66, 0.42);
uniform vec3 nucleo = vec3(0.0, 2.0, 0.0);
uniform vec4 cima : source_color = vec4(1.0, 1.0, 1.0, 0.0);          // salendo la pietra cambia tinta; a: a quanti metri ha finito
uniform float vetro = 0.0;                                            // sabbia fusa: `pietra` è l'ambra, `vetro2` il verde bottiglia
uniform vec3 vetro2 : source_color = vec3(0.05, 0.20, 0.10);
uniform float specchio = 0.0;                                         // facce che rispecchiano il cielo
uniform float bagnata = 0.0;                                          // la roccia di sotto è fradicia
uniform vec4 morsi[8];                                                // la giada marcia: dove il marcio l'ha mangiata, e quanto è larga la macchia (nei suoi tre mezzi)
uniform vec4 morsi_m[8];
uniform int quanti_morsi = 0;
uniform vec3 marcia : source_color = vec3(0.155, 0.105, 0.055);
uniform vec4 tavola_c[16];                                            // le tavole scritte: centro e mezza larghezza, asse largo e mezza altezza, asse alto e mezzo spessore
uniform vec4 tavola_x[16];
uniform vec4 tavola_y[16];
uniform int quante_tavole = 0;
uniform bool petali = false;                                          // nervature scolpite, dalla radice alla punta
uniform float scritte = 0.0;                                          // il bavaglio è un cerchio d'argento con le parole incise attorno
uniform float strati = 0.0;                                           // arenaria: fasce di colore
uniform float fibre = 0.0;                                            // legno di pietra: venature che corrono in su
uniform vec4 canne[10];                                               // il flauto: dove passa ogni canna (x, z al piede, e di quanto si sposta per ogni metro in su)
uniform float canne_r[10];
uniform int quante_canne = 0;
uniform sampler2D pelle : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float forza_pelle = 0.7;
global uniform float notte;

varying vec3 suo;                    // metri della pietra intera: i disegni restano attaccati ai pezzi che volano
varying vec3 nm;
varying flat float via;

// rum3 con la sua pendenza (come in scolpita.gdshader): xyz = quanto cresce lungo i tre assi, w = il valore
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

// Il flauto suona da solo: una nota alla volta, che sale per la sua canna e si spegne. La prima canna è la gola, e lì la voce c'è sempre.
float nota(vec3 p) {
	if (quante_canne == 0) return 1.0;
	int mia = 0;
	float meno = 1e3;
	for (int k = 0; k < quante_canne; k++) {
		float d = length(p.xz - canne[k].xy - canne[k].zw * p.y) - canne_r[k];
		if (d < meno) {
			meno = d;
			mia = k;
		}
	}
	if (mia == 0) return 1.0;
	float t = TIME * 1.35, somma = 0.22;
	for (int j = 0; j < 3; j++) {
		float n = floor(t) - float(j), da = fract(t) + float(j);
		int quale = 1 + int(h21(vec2(n, 3.0)) * float(quante_canne - 1));
		if (quale == mia) somma += 1.5 * smoothstep(0.0, 0.12, da) * exp(-1.5 * da) * smoothstep(0.0, 1.6, da * 11.0 - p.y + 1.0);
	}
	return somma + 1.2 * exp(-abs(vita.y - 0.4) * 2.2);
}

// Un cielo per le cose che rispecchiano: chiaro in basso, nuvole lente, una fila di monti all'orizzonte.
vec3 cielo_finto(vec3 d) {
	float h = max(d.y, 0.0);
	vec3 c = mix(mix(vec3(0.58, 0.70, 0.82), vec3(0.13, 0.30, 0.60), smoothstep(0.0, 0.8, h)), mix(vec3(0.10, 0.14, 0.34), vec3(0.012, 0.018, 0.075), smoothstep(0.0, 0.7, h)), notte);
	float nubi = smoothstep(0.46, 0.70, fbm(d.xz / (h + 0.22) * 0.9 + TIME * 0.008));
	c = mix(c, mix(vec3(0.92, 0.92, 0.90), vec3(0.22, 0.26, 0.50), notte), nubi * smoothstep(0.02, 0.20, h) * 0.75);
	float monti = 0.03 + 0.13 * rum(d.xz * 2.6 + 9.0);
	return mix(mix(vec3(0.16, 0.20, 0.14), vec3(0.014, 0.020, 0.045), notte) * (0.7 + 0.6 * smoothstep(-0.6, 0.0, d.y)), c, smoothstep(monti - 0.012, monti + 0.012, d.y));
}

// Un segno inventato, cinque tratti dentro una casella da 0 a 1: quanto si è lontani dal tratto più vicino.
float segno(vec2 g, float quale) {
	float lontano = 9.0;
	for (int j = 0; j < 5; j++) {
		vec3 a = vec3(h21(vec2(quale, float(j))), h21(vec2(quale + 7.0, float(j) + 3.0)), h21(vec2(quale + 3.0, float(j) + 9.0)));
		vec2 da = vec2(mix(0.06, 0.34, a.x), mix(0.10, 0.90, a.y)), fino = j < 3 ? vec2(mix(0.66, 0.94, a.z), da.y + 0.08 * (a.x - 0.5)) : vec2(da.x + 0.5 * a.z + 0.10 * (a.x - 0.5), mix(0.70, 0.98, a.z));
		if (j > 2) da = vec2(fino.x + 0.06 * (a.y - 0.5), mix(0.04, 0.30, a.y));
		vec2 w = fino - da;
		lontano = min(lontano, length(g - da - w * clamp(dot(g - da, w) / dot(w, w), 0.0, 1.0)) - 0.055);
	}
	return lontano;
}

// Le parole sulle tavole: colonne di segni inventati, incisi; una riga su tre è stata raschiata via. x: quanto si è dentro un segno, y: quanto si è in una raschiatura.
vec2 parole(vec3 p, vec3 n) {
	for (int k = 0; k < quante_tavole; k++) {
		vec3 o = p - tavola_c[k].xyz, z = cross(tavola_x[k].xyz, tavola_y[k].xyz);
		float d = dot(o, z), u = dot(o, tavola_x[k].xyz) * sign(d), v = dot(o, tavola_y[k].xyz);
		if (abs(abs(d) - tavola_y[k].w) > 0.05 || abs(dot(n, z)) < 0.7 || abs(u) > tavola_c[k].w - 0.10 || abs(v) > tavola_x[k].w - 0.10) continue;
		float largo = (tavola_c[k].w - 0.10) * 2.0, colonne = max(1.0, floor(largo / 0.21)), passo_c = largo / colonne;
		vec2 q = vec2((u + largo * 0.5) / passo_c, (tavola_x[k].w - 0.10 - v) / 0.17);
		vec2 casella = floor(q), g = vec2((fract(q.x) - 0.5) / 0.72 + 0.5, (fract(q.y) - 0.5) / 0.86 + 0.5);
		float quale = casella.x * 17.0 + casella.y * 3.0 + float(k) * 101.0 + (d > 0.0 ? 0.0 : 53.0), raschiata = step(0.66, h21(vec2(casella.x + float(k) * 9.0, floor(casella.y / 3.0) + (d > 0.0 ? 0.0 : 5.0))));
		if (raschiata > 0.5) return vec2(0.0, smoothstep(0.52, 0.66, rum(vec2(u * 5.0 + v * 31.0, v * 7.0 - u * 26.0))));
		if (h21(vec2(quale, 9.0)) < 0.08) return vec2(0.0);
		return vec2(smoothstep(0.04, -0.03, segno(g, quale)), 0.0);
	}
	return vec2(0.0);
}

float cola(vec2 p) {
	return smoothstep(0.55, 0.80, rum(vec2(p.x * 5.5, p.y * 0.45))) * smoothstep(0.35, 0.65, rum(vec2(p.x * 1.3 + 3.0, p.y * 0.3 + 5.0)));
}

void vertex() {
	suo = VERTEX;
	nm = NORMAL;
	via = obe_vola(int(UV2.x + 0.5), VERTEX, NORMAL);
	VERTEX.y -= (1.0 - COLOR.g) * COLOR.a * UV2.y * smoothstep(0.6, 1.0, via);          // la fune, caduta, si adagia su quello che ha sotto
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	int tipo = COLOR.g > 0.5 || UV.x > -0.5 ? 0 : UV.x > -1.7 ? 1 : UV.x > -2.8 ? 2 : UV.x > -3.5 ? 3 : 4;
	if (tipo == 2) {                                                                                // la sabbia che cola: fili che scendono, e finiscono quando il foro si rompe
		float t = rotture[clamp(int(floor((-UV.x - 2.0) * 10.0 + 0.5)) - 1, 0, 3)];
		if ((t > 0.0 && UV.y < t * 6.0) || vita.x > 0.7 || fbm(vec2(atan(suo.x * 7.0 - floor(suo.x * 2.0), suo.z) * 3.0 + suo.x * 26.0, UV.y * 1.1 - TIME * 2.6)) < 0.40 + 0.10 * smoothstep(0.5, 3.0, UV.y)) discard;
	} else if (tipo == 4) {                                                                         // la fetta che manca: ogni tanto, per un attimo, c'è
		float scatto = floor(TIME * 9.0), sta = step(0.80, h21(vec2(floor(TIME * 0.7), 5.0))) + 0.6 * step(vita.y, 1.6);
		if (vita.x > 0.0 || h21(vec2(floor(suo.y * 15.0), scatto)) > 0.62 * sta) discard;
	}
	vec3 n = normalize(nm), q = suo + 13.0;
	float pieghe = COLOR.r, e_pietra = COLOR.g, spigolo = COLOR.b, sotto = (1.0 - COLOR.a) * e_pietra, e_coccio = (1.0 - COLOR.a) * (1.0 - e_pietra);
	float dentro = step(UV2.y, -0.001) * e_pietra;                                                  // una faccia rotta
	float passo = 0.85 * max(length(dFdx(suo)), length(dFdy(suo)));
	mat3 gira = mat3(vec3(0.36, 0.48, -0.80), vec3(-0.80, 0.60, 0.0), vec3(0.48, 0.64, 0.60));
	vec3 qg = gira * q;
	float grande = fbm3(q * 0.9);
	vec4 media_p = rum3p(q * 3.1 + 4.0) * 0.6 + rum3p(q * 7.3 + 9.0) * vec4(vec3(0.94), 0.4), fine_p = rum3p(q * 23.0);
	float media = media_p.w, fine = fine_p.w;

	// la pietra vecchia: pennellate larghe, calde e fredde
	vec3 c = mix(pietra, rupe, sotto) * (0.70 + 0.46 * grande) * (0.86 + 0.26 * media);
	c = mix(c, c * vec3(1.12, 1.02, 0.86), smoothstep(0.45, 0.70, rum3(q * 1.7 + 9.0)));
	c = mix(c, c * vec3(0.86, 0.94, 1.12), smoothstep(0.55, 0.30, media));
	if (strati > 0.0) {
		float h = q.y + 0.10 * (grande - 0.5) + 0.05 * media + 0.06 * q.x;
		float s1 = rum(vec2(h * 5.0, 1.0)), s2 = rum(vec2(h * 17.0, 7.0));
		c *= mix(vec3(1.0), mix(vec3(0.66, 0.52, 0.42), vec3(1.22, 1.12, 0.98), s1 * 0.7 + s2 * 0.3), strati * (1.0 - sotto));
	}
	c *= 0.93 + 0.12 * fine;
	if (venata > 0.0) {                                                                             // nuvole chiare e scure che si sciolgono una nell'altra, fili di latte, ogni tanto una vena nera
		float nube = fbm3(q * vec3(0.85, 0.46, 0.85) + 0.9 * vec3(grande, media, grande)), dove = smoothstep(0.38, 0.62, rum3(q * 0.8 + 60.0));
		float latte = smoothstep(0.050, 0.0, abs(rum3(q * vec3(1.5, 0.75, 1.5) + 1.5 * grande + 40.0) - 0.5)) * dove, nera = smoothstep(0.024, 0.0, abs(rum3(q * vec3(2.2, 1.1, 2.2) + 1.8 * media + 70.0) - 0.5)) * (1.0 - dove);
		vec3 g = mix(pietra * 0.62, pietra2, smoothstep(0.34, 0.66, nube)) * (0.86 + 0.26 * media);
		c = mix(c, mix(g, vec3(0.64, 0.71, 0.56), latte * 0.55) * (1.0 - 0.55 * nera), venata * (1.0 - sotto));
	}
	if (cima.a > 0.0) c *= mix(vec3(1.0), cima.rgb, smoothstep(0.12, 1.0, suo.y / cima.a + 0.10 * (media - 0.5)) * (1.0 - sotto));
	if (fibre > 0.0) {
		float v1 = rum3(q * vec3(19.0, 0.9, 19.0)), v2 = rum3(q * vec3(47.0, 2.1, 47.0) + 5.0);
		c *= 1.0 + fibre * (0.55 * (v1 - 0.5) + 0.35 * (v2 - 0.5) * smoothstep(0.020, 0.008, passo)) * (1.0 - sotto) * (1.0 - 0.4 * dentro);
	}
	vec3 pesi = pow(abs(n), vec3(7.0));
	pesi /= pesi.x + pesi.y + pesi.z;
	vec3 w = q / 2.9, wx = dFdx(w) * 2.8, wy = dFdy(w) * 2.8;                                 // un poco sfocata: i segni fitti di scalpello, tutti uguali, da lontano sembrano impronte di dita
	// (i segni di scalpello corrono in su: di traverso, da lontano, sembrano le righe di uno schermo)
	vec4 t = textureGrad(pelle, w.yz, wx.yz, wy.yz) * pesi.x + textureGrad(pelle, w.xz, wx.xz, wy.xz) * pesi.y + textureGrad(pelle, w.yx, wx.yx, wy.yx) * pesi.z;
	vec3 segni = mix(vec3(dot(t.rgb, vec3(0.34))), t.rgb, 0.55) * vec3(1.05, 1.0, 0.90);
	c *= mix(vec3(1.0), segni * 4.3, forza_pelle * (1.0 - 0.5 * sotto) * (1.0 - 0.75 * dentro));
	// appena spaccata: chiara, a grana viva, senza muschio né sporco
	vec3 viva = rotta * (0.70 + 0.35 * media + 0.25 * fine) * mix(0.85, 1.10, smoothstep(0.4, 0.6, rum3(qg * 9.0)));
	c = mix(c, viva, dentro);
	float vicino = smoothstep(0.0095, 0.0035, passo);
	vec4 gr = rum3p(qg * 62.0);
	c *= 1.0 + 0.30 * (gr.w - 0.5) * vicino * e_pietra;
	// spigoli consumati, pieghe sporche
	c = mix(c, c * 1.45 + 0.035, smoothstep(0.30, 0.85, spigolo) * (0.35 + 0.65 * media));
	c *= mix(vec3(0.26, 0.26, 0.34), vec3(1.0), smoothstep(0.10, 0.78, pieghe));
	float giada = lucida * (1.0 - sotto) * (1.0 - 0.7 * dentro);
	c = mix(c, c * mix(vec3(0.34, 0.50, 0.56), vec3(1.10, 1.14, 1.0), smoothstep(0.55, 1.0, pieghe) * 0.45 + smoothstep(0.30, 0.75, spigolo) * 0.55), giada);
	float marcio = 0.0;
	for (int k = 0; k < quanti_morsi; k++) {                                                        // attorno a ogni morso, e più in giù dove cola
		vec3 o = (suo - morsi[k].xyz) / morsi_m[k].xyz;
		o.y *= o.y < 0.0 ? 0.55 : 1.0;
		marcio = max(marcio, 1.0 - smoothstep(0.95, 1.50, length(o) + 0.75 * (media - 0.5) + 0.35 * (grande - 0.5)));
	}
	marcio *= (1.0 - sotto) * e_pietra;
	if (marcio > 0.0) {
		vec3 b = mix(marcia, vec3(0.30, 0.29, 0.10), smoothstep(0.45, 0.70, rum3(q * 5.0 + 2.0))) * (0.55 + 0.9 * fine) * mix(0.35, 1.0, smoothstep(0.2, 0.8, pieghe));
		c = mix(c, b, smoothstep(0.15, 0.75, marcio) * (1.0 - 0.6 * dentro));
		c = mix(c, vec3(0.36, 0.42, 0.13) * (0.6 + 0.6 * fine), smoothstep(0.02, 0.16, marcio) * smoothstep(0.40, 0.20, marcio) * 0.7);          // l'orlo giallo della macchia
		giada *= 1.0 - smoothstep(0.1, 0.6, marcio);
	}
	vec2 scritto = vec2(0.0);
	if (quante_tavole > 0 && sotto < 0.5 && dentro < 0.5 && e_pietra > 0.5) {
		scritto = parole(suo, n) * smoothstep(0.022, 0.010, passo);
		c *= 1.0 - 0.62 * scritto.x;
		c = mix(c, c * 1.35 + 0.02, scritto.y * 0.7);
	}
	// i petali: coste larghe che vanno dalla radice alla punta, coi solchi in mezzo; l'orlo è un cordone
	float solco = 0.0;
	if (petali && e_pietra > 0.5 && UV2.y > 19.5) {
		vec2 pt = vec2(UV.y - 10.0, UV2.y - 20.0);
		float coste = pt.x * 5.5 + 0.22 * (media - 0.5) * pt.y, vedo = smoothstep(0.045, 0.018, passo);
		solco = pow(abs(fract(coste) - 0.5) * 2.0, 5.0) * smoothstep(0.98, 0.80, pt.y) * smoothstep(0.02, 0.16, pt.y) * step(abs(pt.x), 0.92) + 0.8 * smoothstep(0.045, 0.012, abs(abs(pt.x) - 0.90));
		solco = min(solco, 1.0) * vedo * (0.55 + 0.45 * smoothstep(0.3, 0.6, rum3(q * 1.6 + 3.0)));                     // consumate qua e là
		c *= mix(vec3(1.0), vec3(0.50, 0.38, 0.42), solco * 0.85);
	}
	vec2 verso = pow(abs(n.zx), vec2(3.0)) + 1e-4;
	float riga = dot(verso / (verso.x + verso.y), vec2(cola(q.xy), cola(q.zy)));
	c = mix(c, c * vec3(0.44, 0.45, 0.50), riga * (1.0 - abs(n.y)) * colature * (1.0 - dentro));
	float li_qui = licheni * (1.0 - dentro) * (1.0 - 0.6 * sotto) * smoothstep(0.050, 0.028, passo);
	if (li_qui > 0.0) {
		float crosta = fbm3(qg * 6.8 + 31.0) + 0.22 * (fine - 0.5) + 0.10 * (gr.w - 0.5) * vicino;
		float li = smoothstep(0.55, 0.66, crosta) * smoothstep(0.42, 0.60, fbm3(qg * 1.25 + 41.0)) * smoothstep(0.35, 0.80, pieghe) * li_qui;
		c = mix(c, mix(vec3(0.30, 0.33, 0.25), vec3(0.30, 0.20, 0.075), smoothstep(0.60, 0.70, rum3(qg * 2.3 + 5.0))) * (0.70 + 0.45 * fine), li * 0.72);
	}
	// il muschio: dove la pietra guarda in su, e in basso nelle pieghe
	// il muschio: solo dove l'acqua si ferma, cioè sui ripiani (non sugli spigoli, che scolano) e nelle pieghe in basso; a cuscinetti rotti, con la pietra che si vede in mezzo
	float ripiano = smoothstep(0.55, 0.90, n.y + 0.22 * (media - 0.5)) * smoothstep(0.75, 0.30, spigolo), umido = smoothstep(1.9, 0.1, suo.y) * smoothstep(0.78, 0.35, pieghe);
	float cuscini = fbm3(q * 4.2 + 21.0) + 0.30 * (fine - 0.5) + 0.35 * (grande - 0.5), mu = smoothstep(0.52, 0.64, cuscini * (0.35 + 0.85 * max(ripiano, umido))) * muschio * (1.0 - dentro);
	c = mix(c, verde * (0.42 + 0.85 * fine) * mix(vec3(0.72, 0.80, 0.70), vec3(1.25, 1.12, 0.85), smoothstep(0.50, 0.78, cuscini)), mu * 0.92);
	float ruvida = mix(mix(0.92, 0.34, giada), 0.96, mu), met = 0.0, lustro = 0.28;
	vec3 vw = normalize(mondo - CAMERA_POSITION_WORLD), nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), specchiato = vec3(0.0);
	float faccia = clamp(-dot(nw, vw), 0.0, 1.0), puro = e_pietra * (1.0 - sotto) * (1.0 - mu);
	if (bagnata > 0.0) {                                                                            // l'acqua ci corre sopra: scura, e lustra dove si ferma
		float acqua = bagnata * sotto * (1.0 - mu) * smoothstep(0.42, 0.72, fbm3(q * vec3(2.4, 0.7, 2.4) + vec3(0.0, -TIME * 0.05, 0.0)));
		c *= 1.0 - 0.30 * acqua;
		ruvida = mix(ruvida, 0.30, acqua);
		lustro = mix(lustro, 0.5, acqua);
		specchiato += cielo_finto(reflect(vw, nw)) * acqua * (0.04 + 0.45 * pow(1.0 - faccia, 4.0));
	}
	if (vetro > 0.0 && puro > 0.01) {                                                               // si guarda dentro: quello che c'è dietro, storto e colorato, le vene, le bolle
		vec3 tinta = mix(pietra, vetro2, smoothstep(0.44, 0.60, fbm3(q * vec3(1.5, 0.7, 1.5) + 17.0))), dietro = refract(vw, nw, 0.70);
		float vena = smoothstep(0.05, 0.0, abs(rum3((suo + dietro * 0.10) * vec3(6.0, 2.4, 6.0)) - 0.5)), bolla = smoothstep(0.80, 0.90, rum3((suo + dietro * 0.06) * 24.0));
		vec3 v = tinta * (0.16 + 0.18 * media) + tinta * tinta * 0.10;
		c = mix(c, v * mix(0.45, 1.0, pieghe), vetro * puro * (1.0 - 0.45 * dentro));
		specchiato += mix(0.22, 0.50, notte) * vetro * puro * (tinta * cielo_finto(dietro) * (0.75 + 0.8 * vena + 0.9 * bolla) * mix(0.5, 1.0, pieghe) + cielo_finto(reflect(vw, nw)) * (0.05 + 0.75 * pow(1.0 - faccia, 4.0)) + tinta * mix(1.0, 0.25, notte) * smoothstep(0.35, 0.9, spigolo) * 0.55);
		ruvida = mix(ruvida, 0.07 + 0.25 * dentro, vetro * puro);
		lustro = mix(lustro, 0.75, vetro * puro);
	}
	if (specchio > 0.0 && puro > 0.01) {
		float appanna = smoothstep(0.50, 0.75, fbm3(q * vec3(1.3, 0.5, 1.3) + 27.0)) * 0.55 + 0.8 * dentro;                     // qua e là il fiato l'ha appannato
		c = mix(c, c * mix(0.16, 0.8, appanna), specchio * puro);
		vec3 d = reflect(vw, normalize(nw + 0.012 * (media_p.xyz - 0.5)));                          // guarda in giù, e ci si vede il cielo: è la pietra del lago dove il cielo sta di sotto
		d.y = abs(d.y);
		vec3 stelle = fract(d * 34.0) - 0.5;
		vec3 ci = cielo_finto(d) + vec3(0.75, 0.85, 1.0) * notte * step(0.955, h31(floor(d * 34.0))) * smoothstep(0.20, 0.02, length(stelle)) * smoothstep(0.10, 0.30, d.y);
		specchiato += specchio * puro * (1.0 - 0.75 * appanna) * mix(0.35, 1.0, smoothstep(0.2, 0.8, pieghe)) * ci * mix(vec3(0.045, 0.050, 0.058), vec3(0.26, 0.25, 0.24), pow(1.0 - faccia, 3.0));          // ossidiana: nera, e il cielo ci si vede appena (chiara com'era sembrava ghiaccio)
		specchiato += specchio * puro * mix(vec3(0.045, 0.043, 0.040), vec3(0.03, 0.04, 0.07), notte) * smoothstep(0.35, 0.9, spigolo);
		ruvida = mix(ruvida, mix(0.05, 0.5, appanna), specchio * puro);
		lustro = mix(lustro, 0.8, specchio * puro);
	}

	// il bavaglio e le ciotole
	float al = 1.0 - e_pietra, inciso = 0.0, brunito = 0.0;
	if (al > 0.5) {
		vec3 b = altro * (0.80 + 0.35 * media);
		if (fune) {
			// canapa vecchia: fibre lungo i trefoli, chiazze dove ha preso acqua, terra e fango in basso
			float fibra = rum(vec2(UV.x * 9.0, UV.y * 9.0 + UV.x * 3.0)), pelo = rum(vec2(UV.x * 27.0, UV.y * 5.0)), vedo = smoothstep(0.030, 0.010, passo);
			b *= mix(0.92, 0.46 + 0.62 * fibra + 0.34 * pelo, vedo);
			b = mix(b, b * vec3(0.66, 0.68, 0.66), smoothstep(0.48, 0.72, rum(vec2(UV.y * 1.7, 3.0))) * 0.8);
			b = mix(b, rupe * (0.7 + 0.6 * fibra), smoothstep(2.9, 1.2, suo.y + 0.7 * (media - 0.5)) * 0.75 + 0.35 * smoothstep(0.55, 0.75, rum3(q * 2.2 + 3.0)));
		}
		if (scritte > 0.0 && tipo == 0) {                                                               // argento annerito: nero nei segni e a chiazze, vivo dove è stato toccato
			float nero = smoothstep(0.40, 0.66, fbm3(q * 3.4 + 5.0)) * 0.75;
			if (UV.y < 1.5) {
				vec2 g = vec2(UV.x / 0.170, UV.y * 0.5 + 0.5);
				inciso = scritte * smoothstep(0.05, -0.02, segno(vec2((fract(g.x) - 0.5) / 0.74 + 0.5, (g.y - 0.5) / 0.80 + 0.5), floor(g.x) * 13.0 + 5.0)) * smoothstep(0.030, 0.014, passo);
				nero = max(nero, 0.45);
			}
			b = mix(b, vec3(0.115, 0.105, 0.115) * (0.7 + 0.6 * fine), max(nero * smoothstep(0.75, 0.25, spigolo), inciso));
			brunito = max(nero, inciso);
		}
		if (ruggine > 0.0 && tipo == 0) b = mix(b, vec3(0.23, 0.085, 0.030) * (0.6 + 0.8 * fine), smoothstep(0.42, 0.62, fbm3(q * 5.0 + 3.0)) * ruggine);
		if (tipo == 1) {                                                            // tela grossa, macchiata
			vec2 tr = piano(q, n) * 46.0;
			float di_la = clamp((-UV.x - 1.0) / 0.4, 0.0, 1.0), riga = righe > 0.0 ? smoothstep(0.30, 0.42, abs(fract(di_la * righe) - 0.5)) : righe < 0.0 ? smoothstep(0.86, 0.88, di_la) * smoothstep(0.985, 0.965, di_la) : 0.0;
			b = mix(stoffa, stoffa2, riga * (0.55 + 0.45 * media)) * (0.70 + 0.50 * media) * (0.86 + 0.22 * (sin(tr.x * 6.28) * sin(tr.y * 6.28)) * smoothstep(0.006, 0.003, passo));
			b = mix(b, rupe * 0.9, smoothstep(0.46, 0.66, fbm3(q * 3.3 + 7.0)) * (righe < 0.0 ? 0.35 : 0.7));
		} else if (tipo == 2) {
			b = rupe * (1.05 + 0.5 * fine);
		} else if (tipo == 3) {
			b = lucido * (0.85 + 0.2 * media);
			specchiato += lucido * cielo_finto(reflect(vw, nw)) * (1.0 - smoothstep(0.1, 0.4, lucido_ruvido)) * 0.35;
		} else if (tipo == 4) {
			b = pietra;
		}
		b = mix(b, mix(coccio * (0.75 + 0.4 * media) * (0.9 + 0.2 * fine), rupe * 0.8, smoothstep(0.40, 0.66, fbm3(q * 2.7 + 11.0) + 0.30 * (0.6 - pieghe)) * 0.62), e_coccio);          // terra e fuliggine
		c = b * mix(vec3(0.28, 0.24, 0.24), vec3(1.0), smoothstep(0.05, 0.85, pieghe)) * (1.0 + 0.25 * spigolo);
		met = tipo == 0 ? altro_metallo * (1.0 - e_coccio) : tipo == 3 ? 0.85 : 0.0;
		ruvida = tipo == 0 ? mix(altro_ruvido + 0.45 * brunito, coccio_ruvido, e_coccio) : tipo == 3 ? lucido_ruvido : 0.92;
		c = metallo_vecchio(c, met, spigolo, media, fine, n.y);
	}
	c = tetto_chiaro(c, 0.075);

	// ---- la voce
	float forza = posto.w * obe_spenta(suo.y), onda = obe_onda(suo.y) * step(vita.x, 0.0), lampo = exp(-posto.z * 7.0) * step(vita.x, 0.0), ferita = vita.z;
	float qui = 1.0 - smoothstep(0.02, 0.6, via);                                                   // chi è volato via non la vede più
	float arriva = al > 0.5 ? 0.0 : UV.x / (1.0 + 0.45 * UV.x) * qui * nota(suo);                    // (vicinissimo al nucleo non si brucia: sennò le facce rotte diventano carta)
	vec3 luce = voce * arriva * (c * 1.1 + 0.04) * forza * (mix(1.3, 3.0, notte) + 4.0 * onda + 1.6 * lampo);
	if (tipo == 4) luce = voce * (0.25 + 1.6 * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0)) * forza;
	if (traluce > 0.0 && al < 0.5) luce += voce * mix(pietra, vec3(1.0), 0.12) * traluce * exp(-length(suo - nucleo) / 0.62) * (0.10 + 0.55 * spigolo + 0.55 * smoothstep(0.45, 0.75, media)) * (1.0 - sotto) * (1.0 - 0.8 * marcio) * (1.0 + 1.1 * solco) * forza * (mix(0.45, 1.3, notte) + 3.0 * onda + 1.5 * lampo) * qui;
	luce += voce * inciso * forza * (mix(0.05, 0.55, notte) + 3.2 * onda) * qui;                    // le parole dei cerchi
	luce += voce * scritto.x * forza * (0.10 * exp(-length(suo - nucleo) / 1.2) * mix(0.6, 3.0, notte) + 3.2 * onda + 1.2 * lampo * ferita) * qui;                // quando canta, le parole si accendono dal basso
	float crepa = 0.0, brace = 0.0;
	if (e_pietra > 0.5 && dentro < 0.5) {
		// le linee dove si spaccherà: prima un capello, poi una ferita piena di luce. Mai un contorno: il tratto si gonfia, si assottiglia, si perde e riprende più in là; e quando il pezzo
		// se n'è andato, sull'orlo che resta la luce si spegne
		float ora = UV.y, apre = smoothstep(0.2 * ora - 0.24, 0.2 * ora - 0.02, ferita) * step(0.5, ora) * step(ora, 4.5), partito = smoothstep(0.0, 0.8, rotture[clamp(int(ora + 0.5) - 1, 0, 3)]);
		float tratto = smoothstep(mix(0.56, 0.42, apre), mix(0.78, 0.66, apre), rum3(q * 2.2 + ora * 17.0) + 0.22 * (rum3(q * 7.0 + 3.0) - 0.5));
		float largo = (0.002 + 0.030 * apre * tratto * tratto + 0.012 * lampo * apre * tratto) * (0.30 + 1.3 * rum3(q * 6.3 + 1.0)), sfoca = max(passo * 1.4, 0.004);
		crepa = smoothstep(largo + sfoca, largo, abs(UV2.y) + 0.022 * (media - 0.5)) * smoothstep(0.0, 0.25, apre) * min(1.0, (largo + 0.003) / sfoca) * smoothstep(0.02, 0.35, tratto) * (1.0 - 0.92 * partito) * qui;
		float alone = exp(-max(UV2.y, 0.0) / 0.10) * apre * (0.25 + 0.75 * tratto) * (1.0 - 0.6 * partito) * qui;
		// e una ragnatela di crepe che si allarga coi colpi: anche queste a tratti, che non chiudono mai una maglia
		vec2 v = celle(piano(q, n) * 1.15 + media * 0.45);
		float resta = smoothstep(0.47, 0.66, rum3(q * 1.9 + 11.0) + 0.18 * (fine - 0.5));
		float fin = (0.002 + 0.020 * ferita * resta) * (0.25 + 1.2 * rum3(q * 5.1 + 5.0)), dove = smoothstep(1.02 - 1.0 * ferita, 1.20 - 1.0 * ferita, rum3(q * 0.9 + 3.0) + 0.25 * exp(-max(UV2.y, 0.0) / 0.4));
		float rete = smoothstep(fin + passo * 1.6, fin, v.x) * dove * resta * min(1.0, (fin + 0.003) / max(passo * 1.6, 0.004)) * step(fwidth(v.x), passo * 8.0) * (1.0 - sotto) * qui;
		c *= 1.0 - 0.75 * max(crepa, rete);
		luce += voce * (crepa * (mix(1.4, 3.0, notte) + 5.0 * onda + 4.0 * lampo) + rete * (mix(0.7, 1.5, notte) + 4.0 * onda + 4.5 * lampo) + alone * (c + 0.02) * (0.30 + 1.6 * onda + 1.6 * lampo)) * forza;
	} else if (dentro > 0.5) {
		// la faccia rotta: brace nelle vene, che si raffredda a terra
		float da = max(rotture[clamp(int(UV.y + 0.5) - 1, 0, 3)], 0.0), calda = exp(-da * mix(0.05, 0.45, clamp(via, 0.0, 1.0))) + 0.8 * exp(-da * 1.6);
		float vena = smoothstep(0.045, 0.0, abs(rum3(q * 3.3 + 2.0) - 0.5) - 0.012 * media);
		brace = vena * calda * (0.35 + 0.65 * smoothstep(0.0, 0.12, -UV2.y));
		luce += voce * brace * (mix(1.0, 2.2, notte) + 3.0 * onda + 2.0 * lampo) * mix(forza, 0.6 * step(vita.x, 0.0) + 0.5 * exp(-max(vita.x, 0.0) * 0.5), clamp(via, 0.0, 1.0));
	}

	ALBEDO = c;
	ROUGHNESS = ruvida;
	METALLIC = met;
	SPECULAR = lustro;
	NORMAL = rilievo(NORMAL, VERTEX, (t.a - 0.5) * 1.3 * forza_pelle * e_pietra * (1.0 - 0.7 * dentro) - crepa * 0.8 * smoothstep(0.0055, 0.0025, passo) - 0.35 * scritto.x - 0.75 * solco - 0.55 * inciso, 0.028);
	vec3 pende = media_p.xyz * (3.1 * 0.55) * smoothstep(0.035, 0.015, passo) + fine_p.xyz * (23.0 * (0.20 + 0.5 * mu + 0.25 * dentro)) * smoothstep(0.016, 0.007, passo) + gr.xyz * gira * (62.0 * 0.06 * vicino);
	pende *= mix(1.0, 0.12, max(max(vetro, specchio), 0.6 * max(giada, traluce)) * puro);                            // vetro, specchio e alabastro sono lisci
	vec3 pv = (VIEW_MATRIX * MODEL_MATRIX * vec4(pende * e_pietra, 0.0)).xyz;
	NORMAL = normalize(NORMAL - 0.028 * (pv - NORMAL * dot(NORMAL, pv)));
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	// di notte: il chiaro di luna corre sugli spigoli alti e su quello che guarda il cielo; il resto resta al buio, che la voce si veda
	float alto = clamp(nw.y * 0.70 + 0.40, 0.0, 1.0), cresta = smoothstep(0.40, 0.85, spigolo + 0.30 * (media - 0.5)) * alto * (0.35 + 0.65 * smoothstep(0.8, 3.6, suo.y));
	EMISSION = vec3(0.30, 0.42, 0.85) * notte * (0.3 + 0.7 * pieghe) * (0.17 * bordo * (0.4 + 0.6 * alto) + 0.26 * cresta) + c * vec3(0.46, 0.60, 1.0) * notte * 0.30 * alto * pieghe + luce + specchiato;
}

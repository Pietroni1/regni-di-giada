shader_type spatial;
// Gli obelischi nello stile antico: prende il posto di obelisco_guscio.gdshader (Antico.RIFATTI) coi suoi stessi parametri e gli stessi dati nei vertici (sono spiegati là). La pelle è quella dipinta delle cose
// scolpite (pelli_antiche.gdshaderinc): pietra a scalpello, marmo, osso, legno di pietra; il bavaglio è ferro, bronzo vecchio, canapa, tela. La voce non è più un neon: è brace che passa nelle crepe, e dove
// era verde o celeste è il lume del legno marcio. Passata per il traduttore era gesso liscio, con la giada mimetica e il boccio di plastica rosa.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/obelisco_volo.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"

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
uniform float forza_pelle = 0.7;
global uniform float notte;

uniform int trama = 0;                                                  // quale pelle dipinta ha la pietra (i numeri di pelli_antiche.gdshaderinc)
global uniform float bagnato;

varying vec3 suo;                    // metri della pietra intera: i disegni restano attaccati ai pezzi che volano
varying vec3 nl;
varying vec3 nm;
varying vec3 pm;
varying flat float via;
varying flat float misura;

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

vec3 brace_di(vec3 c) { return mix(lume_antico(c), c * vec3(0.62, 0.50, 0.44), 0.18); }

void vertex() {
	suo = VERTEX;
	nl = NORMAL;
	misura = length(MODEL_MATRIX[0].xyz);
	via = obe_vola(int(UV2.x + 0.5), VERTEX, NORMAL);
	VERTEX.y -= (1.0 - COLOR.g) * COLOR.a * UV2.y * smoothstep(0.6, 1.0, via);          // la fune, caduta, si adagia su quello che ha sotto
	nm = mat3(MODEL_MATRIX) * NORMAL;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (mi_copre(pm, CAMERA_POSITION_WORLD)) discard;
	int tipo = COLOR.g > 0.5 || UV.x > -0.5 ? 0 : UV.x > -1.7 ? 1 : UV.x > -2.8 ? 2 : UV.x > -3.5 ? 3 : 4;
	// da che lato si guarda la pelle; tutto si legge al centro del pixel dipinto, luce compresa
	vec3 n0 = normalize(nl), an = abs(n0), p = vec3(suo.x, -suo.y, suo.z) * misura, px = dFdx(p), py = dFdy(p);
	bool piatto = an.y > 0.74, di_lato = an.x > an.z;
	vec2 m = piatto ? p.xz : (di_lato ? p.zy : p.xy), gx = piatto ? px.xz : (di_lato ? px.zy : px.xy), gy = piatto ? py.xz : (di_lato ? py.zy : py.xy);
	vec2 t = m * AL_METRO, manca = (floor(t) + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.035 / max(length(dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y + normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz) * 0.07;
	vec4 vc = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	vec2 u1 = UV + dFdx(UV) * s.x + dFdy(UV) * s.y, u2 = UV2 + dFdx(UV2) * s.x + dFdy(UV2) * s.y, mc = m + manca;
	vec3 q = suo + dFdx(suo) * s.x + dFdy(suo) * s.y, n = normalize(normalize(nm) + dFdx(nm) * s.x + dFdy(nm) * s.y);

	if (tipo == 2) {                                                                                // la sabbia che cola: fili che scendono, e finiscono quando il foro si rompe
		float ferma = rotture[clamp(int(floor((-UV.x - 2.0) * 10.0 + 0.5)) - 1, 0, 3)];
		if ((ferma > 0.0 && UV.y < ferma * 6.0) || vita.x > 0.7 || rum(vec2(mc.x * 26.0, u1.y * 1.1 - TIME * 2.6)) < 0.40 + 0.10 * smoothstep(0.5, 3.0, UV.y)) discard;
	} else if (tipo == 4) {                                                                         // la fetta che manca: ogni tanto, per un attimo, c'è
		float sta = step(0.80, h21(vec2(floor(TIME * 0.7), 5.0))) + 0.6 * step(vita.y, 1.6);
		if (vita.x > 0.0 || h21(vec2(floor(suo.y * 15.0), floor(TIME * 9.0))) > 0.62 * sta) discard;
	}

	float pieghe = vc.r, e_pietra = step(0.5, COLOR.g), al = 1.0 - e_pietra, spigolo = vc.b, sotto = (1.0 - vc.a) * e_pietra, e_coccio = (1.0 - vc.a) * al;
	float dentro = step(UV2.y, -0.001) * e_pietra, passo = max(length(gx), length(gy));
	bool terra = sotto > 0.5;
	float macchie = textureGrad(scolpite, vec3(mc / 11.0 + 0.3, 1.0), gx / 11.0, gy / 11.0).a;          // chiazze larghe, in metri

	// ---- di che cosa è fatto qui
	int quale = terra || dentro > 0.5 ? PIETRA : trama;
	vec3 tinta = antica(terra ? rupe : dentro > 0.5 ? rotta : pietra, 0.45) * (dentro > 0.5 ? 0.78 : 1.0), macchia = vec3(0.066, 0.061, 0.032);
	float quanta = 0.30 + 0.50 * licheni, solco = 0.0, inciso = 0.0, marcio = 0.0, vitreo = 0.0;
	if (al < 0.5) {
		if (!terra && dentro < 0.5) {
			if (strati > 0.0) {                                                                         // arenaria: un banco chiaro, uno bruciato
				float h = q.y + 0.16 * (macchie - 0.5) + 0.06 * q.x, banco = rum(vec2(h * 5.0, 1.0)) * 0.65 + rum(vec2(h * 15.0, 7.0)) * 0.35;
				tinta *= mix(vec3(0.58, 0.46, 0.38), vec3(1.16, 1.06, 0.92), smoothstep(0.30, 0.70, banco));
			}
			if (venata > 0.0) {                                                                         // giada: nera di bosco, con nuvole torbide che si sciolgono; non un verde di smalto
				float nube = fbm3(q * vec3(0.85, 0.46, 0.85) + 0.8 * macchie);
				tinta = mix(vec3(0.0145, 0.0270, 0.0165), vec3(0.0560, 0.0720, 0.0390), smoothstep(0.36, 0.66, nube + 0.10 * (macchie - 0.5)));
				macchia = vec3(0.098, 0.102, 0.066);
				quanta = 0.55;
			}
			if (cima.a > 0.0) {                                                                         // il boccio: osso in basso, e salendo sangue secco
				float su = smoothstep(0.10, 1.0, q.y / cima.a + 0.22 * (macchie - 0.5));
				tinta = mix(vec3(0.066, 0.053, 0.038), vec3(0.050, 0.0125, 0.0095), su);
				macchia = mix(vec3(0.040, 0.023, 0.013), tinta * 0.45, su);
				quanta = 0.9;
			}
			for (int k = 0; k < quanti_morsi; k++) {                                                    // attorno a ogni morso, e più in giù dove cola
				vec3 o = (q - morsi[k].xyz) / morsi_m[k].xyz;
				o.y *= o.y < 0.0 ? 0.55 : 1.0;
				marcio = max(marcio, 1.0 - smoothstep(0.95, 1.50, length(o) + 1.1 * (macchie - 0.5)));
			}
			if (marcio > 0.35) {
				quale = MUSCHIO;
				tinta = mix(vec3(0.066, 0.058, 0.019), vec3(0.030, 0.018, 0.010), smoothstep(0.40, 0.75, marcio));
				macchia = tinta * 0.6;
			}
			vitreo = max(vetro, specchio);
			if (vetro > 0.0) tinta = mix(vec3(0.060, 0.030, 0.010), vec3(0.014, 0.021, 0.012), smoothstep(0.42, 0.58, fbm3(q * vec3(1.5, 0.7, 1.5) + 17.0)));          // vetro di fulmine: fumo e ambra, sporco
			else if (specchio > 0.0) tinta = vec3(0.0165, 0.0170, 0.0185);                                                                                          // ossidiana
			if (vitreo > 0.0) quanta = 0.0;
			if (petali && UV2.y > 19.5) {                                                               // le coste dei petali, dalla radice alla punta; l'orlo è un cordone
				vec2 pt = vec2(u1.y - 10.0, u2.y - 20.0);
				solco = pow(abs(fract(pt.x * 5.5 + 0.25 * (macchie - 0.5) * pt.y) - 0.5) * 2.0, 4.0) * smoothstep(0.98, 0.80, pt.y) * smoothstep(0.02, 0.16, pt.y) * step(abs(pt.x), 0.92);
				solco = max(solco, smoothstep(0.050, 0.014, abs(abs(pt.x) - 0.90))) * smoothstep(0.045, 0.018, passo);
			}
		}
	} else if (tipo == 1) {                                                                         // stracci e teli
		float di_la = clamp((-u1.x - 1.0) / 0.4, 0.0, 1.0), riga = righe > 0.0 ? step(0.36, abs(fract(di_la * righe) - 0.5)) : righe < 0.0 ? step(0.86, di_la) * step(di_la, 0.97) : 0.0;
		quale = TELA;
		tinta = antica(mix(stoffa, stoffa2, riga), 0.55) * 0.85;
		macchia = tinta * vec3(0.55, 0.50, 0.44);
		quanta = 0.9;
	} else if (e_coccio > 0.5) { quale = MARMO; tinta = antica(coccio, 0.55) * 0.80; macchia = tinta * 0.45; quanta = 0.8; }
	else if (tipo == 0 && altro_metallo > 0.25) {
		quale = ruggine > 0.0 || scritte > 0.0 ? FERRO : BRONZO;
		tinta = quale == FERRO ? vec3(0.036, 0.034, 0.033) : vec3(0.078, 0.049, 0.021);
		macchia = quale == FERRO ? vec3(0.078, 0.033, 0.013) : vec3(0.030, 0.047, 0.035);
		quanta = quale == FERRO ? 0.5 + 0.4 * ruggine : 0.6;
	} else if (tipo == 3) { quale = BRONZO; tinta = vec3(0.088, 0.060, 0.028); macchia = vec3(0.030, 0.040, 0.030); quanta = 0.4; }
	else if (tipo == 2) { tinta = antica(rupe, 0.55) * 1.1; quanta = 0.0; }
	else { quale = LEGNO; tinta = antica(altro, 0.55) * 0.85; macchia = tinta * 0.5; quanta = 0.5; }          // canapa

	vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(quale)), gx / LATO, gy / LATO);
	if (tipo == 1) k.r = mix(k.r, textureLod(scolpite, vec3(mc / LATO, float(TELA)), 3.0).r, 0.80) + 0.05 * (a_caso(floor(mc * AL_METRO * vec2(1.0, 0.25))) - 0.5);          // la trama grossa della tela qui erano mattoni
	if (al > 0.5 && tipo == 0 && e_coccio < 0.5 && altro_metallo < 0.25) k.r = 0.16 + 0.42 * rum(vec2(u1.x * 9.0, u1.y * 9.0 + u1.x * 3.0)) + 0.18 * rum(vec2(u1.x * 27.0, u1.y * 5.0));          // le fibre, lungo il trefolo

	// ---- il tono: dipinto, più scuro nelle pieghe, più chiaro sugli spigoli consumati
	float chiaro = k.r + 0.22 * clamp(spigolo * 1.25 - 0.15, 0.0, 1.0) * (0.5 + k.b) + 0.16 * (macchie - 0.5);
	chiaro += 0.07 * dentro;                                                                        // appena spaccata è chiara, a grana viva
	chiaro *= mix(0.26, 1.04, smoothstep(0.06, 0.88, pieghe)) * (1.0 - 0.55 * solco);
	vec3 c = rampa(mix(tinta, macchia, clamp(k.g * quanta, 0.0, 1.0)), clamp(chiaro, 0.0, 1.0));
	c = mix(c, c * vec3(0.80, 0.66, 0.50), smoothstep(0.75, 0.25, pieghe) * 0.8);
	vec2 parla = vec2(0.0);
	if (quante_tavole > 0 && al < 0.5 && !terra && dentro < 0.5) {
		parla = parole(q, n0) * smoothstep(0.030, 0.014, passo);
		c *= 1.0 - 0.72 * parla.x;
		c *= 1.0 + 0.35 * parla.y;
	}
	if (scritte > 0.0 && al > 0.5 && tipo == 0 && UV.y < 1.5) {
		vec2 g = vec2(u1.x / 0.170, u1.y * 0.5 + 0.5);
		inciso = smoothstep(0.06, 0.0, segno(vec2((fract(g.x) - 0.5) / 0.74 + 0.5, (g.y - 0.5) / 0.80 + 0.5), floor(g.x) * 13.0 + 5.0)) * smoothstep(0.045, 0.020, passo) * smoothstep(0.16, 0.08, length(fwidth(UV)));          // (dove l'anello si chiude le UV saltano)
		float suo_segno = a_caso(vec2(floor(g.x), 3.0));          // ogni segno respira per conto suo, e qualcuno è spento da un pezzo
		c *= 1.0 - 0.60 * inciso;
		inciso *= suo_segno < 0.30 ? 0.06 : (0.30 + 0.70 * (0.5 + 0.5 * sin(TIME * (0.35 + 0.5 * suo_segno) + suo_segno * 40.0))) * (0.45 + 1.1 * k.r);
	}
	// le colature, e il muschio sui ripiani e nelle pieghe vicino a terra
	float a_picco = smoothstep(0.75, 0.35, abs(n.y));
	float cola = smoothstep(0.50, 0.78, textureLod(scolpite, vec3((di_lato ? q.z : q.x) / 2.6, -q.y / 46.0, 0.0), clamp(log2(length(gx) * AL_METRO * 1.6), 0.0, 6.0)).a);
	c *= 1.0 - 0.50 * cola * a_picco * colature * e_pietra * (1.0 - dentro);
	float lana = min(muschio, 1.0) * e_pietra * (1.0 - dentro) * (1.0 - 0.8 * vitreo * (terra ? 0.0 : 1.0));
	if (lana > 0.02) {
		float su = n.y * 0.95 + smoothstep(1.3, 0.0, q.y) * 0.30 + smoothstep(0.8, 0.3, pieghe) * 0.18 + (macchie - 0.5) * 1.15 + (k.b - 0.5) * 0.10, limite = mix(1.45, 0.86, lana);
		if (su > limite) {
			vec4 w = textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO);
			c = rampa(mix(vec3(0.0250, 0.0275, 0.0095), vec3(0.0460, 0.0370, 0.0130), w.g), clamp(w.r + 0.25 * (smoothstep(limite, limite + 0.25, su) - 0.6), 0.0, 1.0)) * mix(0.45, 1.0, pieghe);
		} else c *= mix(0.55, 1.0, smoothstep(limite, limite - 0.11, su));
	}
	c *= 1.0 - 0.30 * max(bagnata * sotto, 0.8 * bagnato);

	// ---- il vetro e l'ossidiana: neri, e il cielo ci si vede a falde, una tinta per faccia; il chiaro sta solo sugli spigoli scheggiati
	vec3 luce = vec3(0.0);
	if (vitreo > 0.0 && al < 0.5 && !terra) {
		vec3 vw = normalize(pm - CAMERA_POSITION_WORLD), riflesso = reflect(vw, n);
		float falda = floor((0.5 + 0.5 * riflesso.y + 0.30 * (k.r - 0.45) + 0.20 * (macchie - 0.5)) * 6.0) / 6.0, radente = pow(1.0 - clamp(-dot(n, vw), 0.0, 1.0), 2.5);
		vec3 cielo_ = mix(vec3(0.150, 0.128, 0.104), vec3(0.030, 0.029, 0.036), notte);
		luce += cielo_ * (smoothstep(0.45, 0.95, falda) * 0.34 + 0.75 * radente * smoothstep(0.2, 0.7, falda)) * (1.0 - 0.6 * dentro) * mix(0.4, 1.0, pieghe);
		c = mix(c, vec3(0.135, 0.124, 0.104), smoothstep(0.62, 0.95, spigolo) * smoothstep(0.35, 0.62, k.r) * 0.75);
	}

	// ---- la voce
	vec3 v = brace_di(voce);
	float forza = posto.w * obe_spenta(q.y), onda = obe_onda(q.y) * step(vita.x, 0.0), lampo = exp(-posto.z * 7.0) * step(vita.x, 0.0), ferita = vita.z, qui = 1.0 - smoothstep(0.02, 0.6, via);
	float arriva = al > 0.5 ? 0.0 : max(u1.x, 0.0) / (1.0 + 0.45 * max(u1.x, 0.0)) * qui * nota(q);
	arriva = floor(arriva * 9.0 + 0.5) / 9.0;                                                       // a gradini, come le altre luci
	luce += v * arriva * (c * 2.6 + 0.008) * forza * (mix(0.85, 2.3, notte) + 3.4 * onda + 1.4 * lampo);
	if (tipo == 4) { c *= 0.15; luce = pn_brace(v, 0.25 + 0.55 * k.r) * 0.6 * forza; }
	if (traluce > 0.0 && al < 0.5 && !terra) luce += v * c * traluce * exp(-length(q - nucleo) / 0.62) * (2.0 + 9.0 * solco) * (1.0 - 0.8 * marcio) * forza * (mix(0.35, 0.62, notte) + 3.0 * onda + 1.5 * lampo) * qui;
	luce += v * inciso * forza * (mix(0.05, 0.42, notte) + 2.4 * onda) * qui;
	luce += v * parla.x * forza * (0.10 * exp(-length(q - nucleo) / 1.2) * mix(0.6, 3.0, notte) + 2.4 * onda + 1.2 * lampo * ferita) * qui;
	if (al < 0.5 && dentro < 0.5) {
		// dove si spaccherà: prima un capello, poi una ferita con la brace in fondo. Il tratto si gonfia, si perde e riprende; quando il pezzo se n'è andato, sull'orlo che resta si spegne
		float ora = UV.y, apre = smoothstep(0.2 * ora - 0.24, 0.2 * ora - 0.02, ferita) * step(0.5, ora) * step(ora, 4.5), partito = smoothstep(0.0, 0.8, rotture[clamp(int(ora + 0.5) - 1, 0, 3)]);
		float media = rum3(q * 7.0 + 3.0), tratto = smoothstep(mix(0.56, 0.42, apre), mix(0.78, 0.66, apre), rum3(q * 2.2 + ora * 17.0) + 0.22 * (media - 0.5));
		float largo = (0.004 + 0.042 * apre * tratto * tratto + 0.014 * lampo * apre * tratto) * (0.30 + 1.3 * rum3(q * 6.3 + 1.0)), sfoca = max(passo * 1.2, 0.006), d = abs(u2.y) + 0.030 * (media - 0.5);
		float crepa = smoothstep(largo + sfoca, largo, d) * smoothstep(0.0, 0.25, apre) * smoothstep(0.02, 0.35, tratto) * (1.0 - 0.92 * partito) * qui;
		// e una ragnatela che si allarga coi colpi, a tratti
		vec2 ce = celle(mc * 1.05 + 0.55 * vec2(rum3(q * 2.6 + 5.0), rum3(q * 2.6 + 23.0)) + 0.14 * vec2(rum3(q * 9.0 + 41.0), rum3(q * 9.0 + 57.0)));          // storte: dritte erano un circuito stampato
		float resta = smoothstep(0.47, 0.66, rum3(q * 1.9 + 11.0) + 0.18 * (k.r - 0.5)), fin = (0.003 + 0.028 * ferita * resta) * (0.25 + 1.2 * media);
		float dove = smoothstep(1.02 - 1.0 * ferita, 1.20 - 1.0 * ferita, rum3(q * 0.9 + 3.0) + 0.25 * exp(-max(u2.y, 0.0) / 0.4)), rete = smoothstep(fin + sfoca, fin, ce.x) * dove * resta * (terra ? 0.0 : 1.0) * qui;
		float rotto = max(crepa, rete), fondo_ = max(smoothstep(0.55, 1.0, crepa), 0.8 * smoothstep(0.60, 1.0, rete));          // l'orlo è nero, la brace sta in mezzo
		c *= 1.0 - 0.88 * rotto;
		luce += pn_brace(v, fondo_ * (0.45 + 0.35 * notte + 0.25 * media) + 0.35 * onda + 0.25 * lampo) * fondo_ * forza * (mix(0.9, 1.3, notte) + 1.6 * onda + 1.4 * lampo);
		luce += v * c * 3.0 * exp(-max(u2.y, 0.0) / 0.12) * apre * (0.25 + 0.75 * tratto) * (1.0 - 0.6 * partito) * qui * forza * (0.5 + 1.6 * onda + 1.6 * lampo);
	} else if (dentro > 0.5) {
		// la faccia rotta: brace nelle vene, che si raffredda a terra
		float da = max(rotture[clamp(int(UV.y + 0.5) - 1, 0, 3)], 0.0), calda = exp(-da * mix(0.05, 0.45, clamp(via, 0.0, 1.0))) + 0.8 * exp(-da * 1.6);
		float vena = smoothstep(0.075, 0.015, abs(rum3(q * 3.3 + 2.0) - 0.5)), arde = vena * calda * smoothstep(0.0, 0.12, -u2.y);
		c *= 1.0 - 0.7 * vena;
		luce += pn_brace(v, 0.20 + 0.60 * arde) * smoothstep(0.1, 0.5, arde) * (1.0 + 2.0 * onda + 1.5 * lampo) * mix(forza, 0.6 * step(vita.x, 0.0) + 0.5 * exp(-max(vita.x, 0.0) * 0.5), clamp(via, 0.0, 1.0));
	}

	ALBEDO = c;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// di notte un velo di luna su quello che guarda in su: il resto resta al buio, che la voce si veda
	EMISSION = luce + c * vec3(0.74, 0.69, 0.64) * notte * 0.28 * clamp(n.y * 0.70 + 0.40, 0.0, 1.0) * pieghe;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

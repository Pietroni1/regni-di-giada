shader_type spatial;
// I luoghi fatti a mano (bivacco, ponte dei salici, giardino, santuario, fuochi lungo la strada, fantoccio, spauracchio) nello stile antico: prende il posto di borgo.gdshader (Antico.RIFATTI) coi suoi stessi
// parametri e gli stessi movimenti. Le materie stanno scritte nei punti (COLOR.a, sedicesimi, l'ordine di tools/effetti/borgo.py); la pelle di ognuna è dipinta (tools/antico/scolpite.py), la tinta è quella della
// ricetta portata fra i colori di terra. Passati per il traduttore le tende erano mimetiche, i salici verniciati e il selciato a scacchi col filo nero.
// Nei punti: R = luce nelle pieghe, G = `a`, il numero della materia, B = spigoli. UV = la venatura in metri, UV2.x = i lumi di casa (calcolati allo scalpello), UV2.y = un numero a caso del pezzo.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform vec3 legno : source_color = vec3(0.43, 0.295, 0.205);
uniform vec3 legno_grigio : source_color = vec3(0.640, 0.515, 0.385);
uniform vec3 arso : source_color = vec3(0.215, 0.178, 0.165);
uniform vec3 tavola : source_color = vec3(0.64, 0.475, 0.315);
uniform vec3 tavola_vecchia : source_color = vec3(0.30, 0.205, 0.155);
uniform vec3 testa_segata : source_color = vec3(0.665, 0.480, 0.315);
uniform vec3 testa_vecchia : source_color = vec3(0.455, 0.325, 0.235);
uniform vec3 lacca : source_color = vec3(0.405, 0.075, 0.072);
uniform vec3 argilla : source_color = vec3(0.745, 0.505, 0.370);
uniform vec3 argilla_cotta : source_color = vec3(0.50, 0.265, 0.19);
uniform vec3 pietra : source_color = vec3(0.665, 0.540, 0.440);
uniform vec3 pietra_scura : source_color = vec3(0.440, 0.275, 0.230);
uniform vec3 selce_0 : source_color = vec3(0.665, 0.650, 0.590);
uniform vec3 selce_1 : source_color = vec3(0.560, 0.572, 0.575);
uniform vec3 selce_2 : source_color = vec3(0.610, 0.470, 0.390);
uniform vec3 selce_3 : source_color = vec3(0.345, 0.315, 0.310);
uniform vec3 selce_4 : source_color = vec3(0.465, 0.150, 0.145);
uniform vec3 giunto : source_color = vec3(0.330, 0.300, 0.245);
uniform float brace_selciato = 1.0;
instance uniform float tinta = 0.0;
instance uniform float desto = 0.0;
instance uniform float gira = 0.0;
instance uniform float cade = 0.0;
instance uniform float dondola = 0.0;
instance uniform float cenere = 0.0;
instance uniform float rotolo = 0.0;
uniform float strada_lunga = 7.4;
uniform float muschio = 1.0;
uniform vec3 stoffa_0 : source_color = vec3(0.735, 0.130, 0.090);
uniform vec3 stoffa_1 : source_color = vec3(0.920, 0.500, 0.150);
uniform vec3 stoffa_2 : source_color = vec3(0.900, 0.815, 0.660);
uniform vec3 stoffa_3 : source_color = vec3(0.150, 0.420, 0.440);
uniform vec3 stoffa_4 : source_color = vec3(0.235, 0.215, 0.440);
uniform vec3 paglia : source_color = vec3(0.780, 0.615, 0.345);
uniform vec3 paglia_scura : source_color = vec3(0.440, 0.310, 0.175);
uniform vec3 foglia : source_color = vec3(0.255, 0.430, 0.145);
uniform vec3 foglia_chiara : source_color = vec3(0.600, 0.660, 0.220);
uniform vec3 carbone : source_color = vec3(0.130, 0.115, 0.120);
uniform vec3 brace : source_color = vec3(1.0, 0.230, 0.040);
uniform vec3 fiamma : source_color = vec3(1.0, 0.700, 0.300);
uniform float forza_luce = 1.05;
uniform vec3 lume_colore : source_color = vec3(1.0, 0.700, 0.400);
uniform float lume_forza = 3.4;
uniform float lume_giorno = 0.10;
uniform float neve = 0.0;
global uniform float notte;
global uniform float bagnato;

vec2 venatura(vec2 uv) { return uv * 64.0 - 12.0; }          // sedici bit nel file, qui torna in metri

varying vec3 ps;          // metri dal piede della forma, con gli assi del mondo
varying vec3 nm;
varying vec3 pm;
varying flat vec2 storta;

void vertex() {
	if (int(COLOR.a * 15.0 + 0.5) == 11) {
		float onda = sin(TIME * 1.3 + VERTEX.x * 1.9 + VERTEX.y * 1.1) + 0.6 * sin(TIME * 2.9 + VERTEX.x * 5.0 + UV2.y * 6.3);      // le foglie si muovono piano
		VERTEX += vec3(0.5, 0.15, 0.4) * onda * 0.011 * COLOR.b;
	}
	if (int(COLOR.a * 15.0 + 0.5) == 6 || int(COLOR.a * 15.0 + 0.5) == 4) {
		// la stoffa appesa libera (nastri, bandierine, panni) e i ricami d'oro che ci stanno cuciti sopra: la venatura parte da trenta, e quel che avanza è quanto è lontana da dove è legata
		float d = venatura(UV).y - 30.0;
		if (d > 0.0) {
			float w = TIME * 1.35 + UV2.y * 40.0 + MODEL_MATRIX[3].x, soffia = 0.55 + 0.45 * sin(TIME * 0.31 + UV2.y * 4.0 + MODEL_MATRIX[3].z * 0.2);
			VERTEX += vec3(0.17 * sin(w - d * 2.4), 0.10 * d * soffia, 0.20 * sin(w * 0.81 + 1.7 - d * 2.0)) * d * soffia;
		}
	}
	// chi sta in una MultiMesh porta con sé quattro numeri (`Villaggio.sciame`): x = luce dei lumi in più, y = quanto sta in alto il filo a cui è appeso (nelle sue misure)
	UV2.x = clamp(UV2.x + INSTANCE_CUSTOM.x, 0.0, 1.0);
	if (dondola > 0.0) {
		// il filo e i lumi appesi sono forme diverse: vanno insieme perché contano il tempo dal posto nel mondo, di traverso e per il lungo del filo
		vec3 lungo_ = normalize(MODEL_MATRIX[0].xyz), traverso = normalize(MODEL_MATRIX[2].xyz); float perno = INSTANCE_CUSTOM.y, dove = dot(MODEL_MATRIX[3].xyz, lungo_) + (perno > 0.0 ? 0.0 : VERTEX.x * length(MODEL_MATRIX[0].xyz));
		float w = dondola * (0.085 * sin(TIME * 0.83 + dot(MODEL_MATRIX[3].xyz, traverso)) + 0.045 * sin(TIME * 1.6 + dove * 0.8)), cw = cos(w), sw = sin(w), y = VERTEX.y - perno;
		VERTEX.yz = vec2(cw * y - sw * VERTEX.z + perno, sw * y + cw * VERTEX.z); NORMAL.yz = vec2(cw * NORMAL.y - sw * NORMAL.z, sw * NORMAL.y + cw * NORMAL.z);
	}
	if (rotolo > 0.0) {
		// quel che sta oltre `dove` si avvolge su sé stesso come un tappeto, a strati di 7,5 cm attorno a un'anima vuota: più ce n'è, più il rotolo è grosso (lo stesso conto di `arrotola` in luogo_bivacco.py)
		float dove = strada_lunga - rotolo;
		if (VERTEX.z > dove) {
			float q = 0.075 / PI, grande = sqrt(0.01 + rotolo * q), qui = sqrt(0.01 + max(strada_lunga - VERTEX.z, 0.0) * q), w = (grande - qui) * 2.0 / q, cw = cos(w), sw = sin(w), h = qui - VERTEX.y;
			VERTEX.yz = vec2(grande - h * cw, dove + h * sw); NORMAL.yz = vec2(cw * NORMAL.y + sw * NORMAL.z, cw * NORMAL.z - sw * NORMAL.y);
		}
	}
	if (gira > 0.0) {
		float w = gira * (0.72 * sin(TIME * 0.17) + 0.32 * sin(TIME * 0.43 + 1.3) + 0.05 * sin(TIME * 1.9));
		mat3 r = mat3(vec3(cos(w), 0.0, -sin(w)), vec3(0.0, 1.0, 0.0), vec3(sin(w), 0.0, cos(w)));
		VERTEX = r * VERTEX; NORMAL = r * NORMAL;
	}
	if (cade > 0.0) {
		// ogni ventitré secondi una: scende dondolando come una foglia, sta un momento per terra, si consuma e non c'è più
		float f = fract(TIME / 23.0 + fract(dot(MODEL_MATRIX[3].xz, vec2(0.137, 0.291)))), u = min(f / 0.62, 1.0), w = u * 23.0, vola = 1.0 - smoothstep(0.90, 1.0, u);
		float rolla = -0.85 * cos(w) * vola, volta = w * 0.27;
		mat3 r1 = mat3(vec3(cos(rolla), sin(rolla), 0.0), vec3(-sin(rolla), cos(rolla), 0.0), vec3(0.0, 0.0, 1.0)), r2 = mat3(vec3(cos(volta), 0.0, -sin(volta)), vec3(0.0, 1.0, 0.0), vec3(sin(volta), 0.0, cos(volta)));
		VERTEX = r2 * (r1 * VERTEX * 0.34 * (1.0 - smoothstep(0.80, 0.90, f)) + vec3(1.35 * sin(w) * vola, cade * (1.0 - u) + 0.22 * vola * (1.0 - abs(sin(w))) + 0.035, 0.0)); NORMAL = r2 * (r1 * NORMAL);
	}
	ps = mat3(MODEL_MATRIX) * VERTEX;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = dot(floor(MODEL_MATRIX[3].xz * 4.0), vec2(0.1371, 0.2917));
	storta = floor(fract(vec2(s, s * 1.73 + 0.3)) * 256.0) / AL_METRO;
}

void fragment() {
	if (mi_copre(pm, CAMERA_POSITION_WORLD)) discard;
	int m = int(COLOR.a * 15.0 + 0.5), quale = PIETRA;
	vec2 g = venatura(UV), gu = dFdx(UV) * 64.0, gv = dFdy(UV) * 64.0;
	float caso = UV2.y, dado = fract(caso * 7.0), dado2 = fract(caso * 17.3);
	bool testa = m == 1 && g.y > 40.0, nappa = m == 6 && g.y > 21.5 && g.y < 25.0, lume_carta = m == 7 && g.y > 18.0, selce = m == 5 && g.y > 26.0, terra = m == 8 && g.y > 26.0;
	// la pelle corre lungo la venatura dove una venatura c'è (legno, stoffa, paglia, foglie); altrove sta sulla cosa, guardata dal suo lato
	bool lungo = m == 0 || m == 1 || (m == 6 && !nappa) || m == 9 || m == 11 || m == 13;
	vec3 n0 = normalize(nm), an = abs(n0), p = vec3(ps.x, -ps.y, ps.z), px = dFdx(p), py = dFdy(p);
	bool piano = an.y > 0.74, di_lato = an.x > an.z;
	vec2 b = piano ? p.xz : (di_lato ? p.zy : p.xy), gx = piano ? px.xz : (di_lato ? px.zy : px.xy), gy = piano ? py.xz : (di_lato ? py.zy : py.xy);
	if (lungo) { b = g; gx = gu; gy = gv; }
	// tutto si legge al centro del pixel dipinto, luce compresa
	vec2 t = b * AL_METRO, id = floor(t), manca = (id + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy);
	vec3 vx = dFdx(VERTEX), vy = dFdy(VERTEX);
	s *= min(1.0, 0.035 / max(length(vx * s.x + vy * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + vx * s.x + vy * s.y + NORMAL * 0.05;
	vec4 v = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	vec3 n = normalize(nm + dFdx(nm) * s.x + dFdy(nm) * s.y), q = ps + dFdx(ps) * s.x + dFdy(ps) * s.y;
	vec2 gc = lungo ? b + manca : g, mc = b + manca + storta + floor(vec2(caso, dado2) * 256.0) / AL_METRO;
	float pieghe = v.r, a = v.g, spigolo = v.b, macchie = textureGrad(scolpite, vec3(mc / 9.0 + 0.3, 1.0), gx / 9.0, gy / 9.0).a;

	// di che cosa è fatto qui: la pelle, la tinta, che cosa viene fuori dove la pelle manca
	vec3 tin = vec3(0.05), macchia = tin, luce = vec3(0.0);
	float quanta = 0.5, su_tono = 0.0, lana = 0.0, tono = 0.80 + 0.40 * dado, caldo = 0.0;
	if (m == 0) {          // tronchi e pali: scorza che si sfoglia, o legno grigio da cent'anni; dove è passato il fuoco, carbone
		bool grigio = caso > 0.62;
		quale = LEGNO; tin = antica(grigio ? legno_grigio : legno, 0.55) * 0.62; macchia = antica(legno_grigio, 0.55) * 0.66; quanta = grigio ? 0.35 : 0.80; lana = muschio;
		if (a + 0.30 * (macchie - 0.5) > 0.46) { tin = antica(arso, 0.55) * 0.30; macchia = tin * 1.8; lana *= 0.3; }
	} else if (testa) {          // la testa segata: gli anelli, il cuore scuro, uno spacco
		vec2 c0 = gc - vec2(0.0, 44.0);
		float r = length(c0), an_ = atan(c0.y, c0.x), anello = fract(r * 21.0 + 0.35 * sin(an_ * 2.0 + caso * 20.0) + dado);
		quale = MARMO; tin = antica(mix(testa_segata, testa_vecchia, clamp(a * 0.8 + macchie - 0.4, 0.0, 1.0)), 0.55) * 0.74; macchia = tin; tono = 1.0;
		su_tono = (anello > 0.62 ? -0.16 : 0.04) - 0.22 * step(r, 0.022) - 0.30 * step(abs(sin(an_ * 0.5 + dado2 * 3.1416)) * r, 0.007) * step(r, 0.05 + 0.25 * dado);
	} else if (m == 1) {          // assi
		quale = LEGNO; tin = antica(mix(tavola, tavola_vecchia, a), 0.55) * 0.72; macchia = antica(legno_grigio, 0.55) * 0.60; quanta = 0.45; lana = muschio * 0.35;
	} else if (m == 2) {
		quale = MARMO; tin = antica(mix(argilla, argilla_cotta, a), 0.30) * 0.78; macchia = tin * 0.55; lana = muschio * 0.5;
	} else if (m == 4 || m == 10) {          // ottone e rame: vecchi tutti e due
		quale = BRONZO; tin = vec3(0.066, 0.041, 0.019); macchia = vec3(0.030, 0.047, 0.035); quanta = m == 10 ? 0.45 + 0.55 * a : 0.40; tono = 1.0;
	} else if (selce) {          // il selciato: ogni pietra il suo tono e il suo pezzo di pelle
		int k = int(a * 5.0);
		quale = dado2 > 0.45 ? MARMO : PIETRA;
		tin = antica(k == 0 ? selce_0 : (k == 1 ? selce_1 : (k == 2 ? selce_2 : (k == 3 ? selce_3 : selce_4))), 0.75) * 0.84; macchia = vec3(0.050, 0.050, 0.026); quanta = 0.55; tono = 0.74 + 0.46 * dado;
		lana = muschio * 0.62; caldo = clamp((a * 5.0 - float(k) - 0.1) / 0.8, 0.0, 1.0) * smoothstep(0.80, 0.35, pieghe);
	} else if (m == 5) {
		tin = antica(mix(pietra, pietra_scura, clamp(a + 0.5 * (caso - 0.5), 0.0, 1.0)), 0.75) * 0.90; macchia = vec3(0.060, 0.056, 0.030); quanta = 0.55; lana = muschio * 0.9;
	} else if (m == 6) {          // stoffe: stinte a chiazze larghe, pieghe per il lungo, lo sporco che sale dal fondo
		int k = int(a * 4.0 + 0.5);
		quale = TELA; tin = antica(k == 0 ? stoffa_0 : (k == 1 ? stoffa_1 : (k == 2 ? stoffa_2 : (k == 3 ? stoffa_3 : stoffa_4))), 0.60) * 0.84; macchia = mix(tin, vec3(luma(tin)) * vec3(1.20, 1.0, 0.80), 0.55) * 0.92; quanta = 0.80; tono = 0.90 + 0.20 * dado;
		if (!nappa) su_tono = 0.30 * (textureGrad(scolpite, vec3(mc * vec2(0.62, 0.055) + 0.17, 1.0), gx * vec2(0.62, 0.055), gy * vec2(0.62, 0.055)).a - 0.5);
		if (nappa) {          // `g.x` conta i fili, `g.y` va da ventidue (il nodo) a ventitré (i capi)
			float filo = fract(sin(floor(g.x) * 12.9898 + floor(caso * 97.0)) * 43758.5453), giu = g.y - 22.0, st = abs(fract(g.x) - 0.5);
			if (giu > 0.80 + 0.32 * filo || (st > mix(0.52, 0.30, smoothstep(0.25, 0.95, giu)) && fwidth(g.x) < 0.9)) discard;
			su_tono = 0.20 * (filo - 0.5);
		}
	} else if (m == 7) {
		float vivo = 0.84 + 0.16 * sin(TIME * 2.3 + caso * 30.0 + q.y * 5.0);
		quale = TELA; tin = mix(vec3(0.110, 0.032, 0.012), vec3(0.120, 0.066, 0.026), a); macchia = tin; tono = 1.0;
		luce = mix(vec3(0.95, 0.27, 0.055), vec3(0.95, 0.52, 0.17), a) * min(forza_luce, 1.0) * vivo * (0.35 + 0.65 * pieghe);
		if (lume_carta) {          // un lume di carta: le stecche di canna, la colla che fa scuro, e la carta che rischiara dove si guarda dritto verso la fiamma
			float st = abs(fract(g.x + 0.5) - 0.5), canna = step(st, max(0.045, fwidth(g.x) * 0.6)), faccia = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
			luce *= mix(0.35, 1.0, faccia * faccia) * (1.0 - 0.85 * canna); tin *= 1.0 - 0.6 * canna;
		}
	} else if (terra) {          // la terra nei giunti del selciato
		quale = MUSCHIO; tin = antica(giunto, 0.75) * 0.42; macchia = vec3(0.046, 0.037, 0.013); quanta = 0.5; tono = 1.0; lana = muschio * (1.0 - a) * 0.8; caldo = a;
	} else if (m == 8) {          // carbone: sotto, dove `a` sale, c'è ancora brace
		tin = antica(carbone, 0.75) * 0.34; macchia = tin * 1.7;
	} else if (m == 9) {          // paglia, corda, canne: ogni filo il suo tono
		quale = LEGNO; tin = antica(mix(paglia, paglia_scura, clamp(a + 0.4 * (dado - 0.5), 0.0, 1.0)), 0.55) * 0.74; macchia = tin * 0.62; quanta = 0.7;
		su_tono = 0.26 * (a_caso(vec2(id.x, floor(id.y / 9.0 + 7.0 * a_caso(vec2(id.x, 3.0))) + floor(caso * 91.0))) - 0.5);
	} else if (m == 11) {          // foglie: qualcuna già secca, la costa chiara, l'orlo bruciato
		float secca = step(0.72, a_caso(vec2(floor(caso * 251.0), 5.0)) + 0.35 * (macchie - 0.5)), costa = step(abs(gc.x), 0.5 / AL_METRO + fwidth(g.x) * 0.3);
		quale = MARMO; tin = mix(antica(mix(foglia, foglia_chiara, clamp(a * 1.4 + 0.4 * (caso - 0.5), 0.0, 1.0)), 0.25) * vec3(0.84, 0.80, 0.62), vec3(0.070, 0.041, 0.018), secca * 0.85); macchia = tin * 0.6; tono = 0.72 + 0.46 * dado;
		su_tono = 0.12 * costa - 0.10 * step(0.40, fract(abs(gc.x) * 22.0 + gc.y * 15.0));
	} else if (m == 13) {          // lacca: viene via a scaglie, sotto c'è il legno
		quale = LEGNO; tin = antica(lacca, 0.0) * 0.86; macchia = antica(tavola_vecchia, 0.55) * 0.62; quanta = 1.0;
		if (a > 0.55) { quale = BRONZO; tin = vec3(0.066, 0.041, 0.019); macchia = vec3(0.030, 0.047, 0.035); quanta = 0.3; }
		else if (a > 0.36) { tin *= 0.35; macchia *= 0.5; }
	} else { quale = FERRO; tin = vec3(0.036, 0.034, 0.033); macchia = vec3(0.078, 0.033, 0.013); quanta = 0.55 + 0.45 * clamp(a * 2.0, 0.0, 1.0); tono = 1.0; }

	vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(quale)), gx / LATO, gy / LATO);
	if (m == 6) {          // i fili della pelle «tela» sono larghi cinque centimetri: su un panno guardato da vicino erano mattoni. Se ne tiene un'ombra, e sopra un filo per quadretto, che corre in giù
		vec4 liscia = textureLod(scolpite, vec3(mc / LATO, float(quale)), 3.0);
		k = mix(k, liscia, 0.80); k.r += 0.13 * (a_caso(vec2(id.x, floor(id.y / 13.0 + 5.0 * a_caso(vec2(id.x, 7.0))) + floor(caso * 91.0))) - 0.5);
	}
	float chiaro = k.r + su_tono + 0.20 * clamp(spigolo * 1.25 - 0.15, 0.0, 1.0) * (0.5 + k.b) + 0.16 * (macchie - 0.5);
	chiaro *= mix(0.30, 1.04, smoothstep(0.06, 0.88, pieghe));
	vec3 c = rampa(mix(tin, macchia, clamp(k.g * quanta, 0.0, 1.0)), clamp(chiaro, 0.0, 1.0)) * tono;
	c = mix(c, c * vec3(0.80, 0.66, 0.50), smoothstep(0.75, 0.25, pieghe) * 0.8);
	if (m == 6) c = mix(c, c * vec3(0.62, 0.50, 0.38), smoothstep(0.55, 0.05, q.y + 0.30 * (k.a - 0.5)) * 0.75);          // dove tocca terra, il fango
	if (cenere > 0.0 && (selce || terra)) {          // attorno al fuoco le pietre sono nere, e la cenere riempie i giunti
		float nera = smoothstep(1.02, 0.50, length(q.xz) / cenere + 0.70 * (macchie - 0.5) + 0.20 * (k.b - 0.5));
		c = mix(c, terra ? vec3(0.050, 0.046, 0.042) * (0.5 + k.r) : vec3(luma(c)) * vec3(0.22, 0.18, 0.16), nera * 0.9);
	}
	// il muschio: al piede e sui ripiani, a cuscini, con la sua ombra sotto
	if (lana > 0.02) {
		float su = n.y * 0.80 + smoothstep(1.3, 0.0, q.y) * 0.42 + smoothstep(0.8, 0.3, pieghe) * 0.18 + (macchie - 0.5) * 1.20 + (k.b - 0.5) * 0.12, limite = mix(1.50, 0.98, clamp(lana, 0.0, 1.0));
		if (su > limite) {
			vec4 w = textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO);
			c = rampa(mix(vec3(0.0250, 0.0275, 0.0095), vec3(0.0460, 0.0370, 0.0130), w.g), clamp(w.r + 0.25 * (smoothstep(limite, limite + 0.25, su) - 0.6), 0.0, 1.0)) * mix(0.45, 1.0, pieghe);
		} else c *= mix(0.55, 1.0, smoothstep(limite, limite - 0.11, su));
	}
	if (neve > 0.0 && m != 7) {
		float su = n.y + (k.b - 0.5) * 0.35 + (macchie - 0.5) * 0.5;
		if (su > 0.60 && pieghe > 0.25) c = vec3(0.300, 0.305, 0.300) * (0.72 + 0.50 * textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO).r);
		else c *= mix(0.60, 1.0, smoothstep(0.60, 0.48, su));
	}
	// la brace: nelle crepe del carbone, e a tratti nei giunti
	if (m == 8 && !terra) luce += vec3(0.95, 0.24, 0.045) * a * smoothstep(0.52, 0.28, k.b) * (0.45 + 0.55 * sin(TIME * 0.9 + macchie * 30.0)) * 0.9;
	if (caldo > 0.0 && brace_selciato > 0.0) luce += vec3(0.95, 0.24, 0.045) * brace_selciato * smoothstep(0.35, 0.65, caldo + macchie - 0.5) * smoothstep(0.55, 0.30, k.b) * (0.5 + 0.5 * sin(TIME * 0.8 + macchie * 25.0)) * mix(0.15, 0.8, notte);
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	// i lumi di casa: stanno scritti nei punti, di notte si accendono; si fermano a gradini come le altre luci
	float arriva = clamp(UV2.x + dFdx(UV2.x) * s.x + dFdy(UV2.x) * s.y, 0.0, 1.0);
	arriva = floor((arriva * arriva * 0.55 + arriva * 0.45) * TONI * 1.5 + 0.5) / (TONI * 1.5) * mix(lume_giorno, 0.94 + 0.06 * sin(TIME * 2.3 + storta.x * 9.0), notte);
	EMISSION = (m == 7 ? 0.1 : 1.0) * (c + 0.004) * lume_antico(lume_colore) * arriva * lume_forza * 1.5 + luce * mix(0.55, 1.0, notte) * mix(0.45, 1.0, clamp(k.r * 1.6, 0.0, 1.0));
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

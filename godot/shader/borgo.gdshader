shader_type spatial;
// I villaggi scolpiti (tools/effetti/borgo.py e villaggio_*.py): tutte le materie di un villaggio in uno shader solo, così una casa intera è un disegno. Chi è che cosa sta scritto nei
// punti: COLOR.a = la materia (sedicesimi, l'ordine è quello di borgo.py), COLOR.g = `a`, il numero di quella materia, COLOR.r = quanta luce arriva nelle pieghe, COLOR.b = quanto è
// spigolo; UV = la venatura, in metri (di traverso, per il lungo; dai dieci metri in su è un'asse, sotto è una penna); UV2.x = la luce dei lumi di casa, calcolata allo scalpello con le
// sue ombre: di notte si accende, e non è una luce vera; UV2.y = un numero a caso del pezzo: ogni tegola e ogni tronco hanno il loro tono.
// Ogni regno dà i suoi colori (la ricetta sta in godot/script/villaggio_*.gd).
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

group_uniforms legno;
uniform vec3 legno : source_color = vec3(0.43, 0.295, 0.205);            // 0: i tronchi del nido
uniform vec3 legno_grigio : source_color = vec3(0.640, 0.515, 0.385);    //    quelli che stanno all'aria da cent'anni (numero a caso alto: mura e porta)
uniform vec3 arso : source_color = vec3(0.215, 0.178, 0.165);            //    dove il fuoco li ha morsi
uniform vec3 tavola : source_color = vec3(0.64, 0.475, 0.315);           // 1: assi, mobili, capi segati
uniform vec3 tavola_vecchia : source_color = vec3(0.30, 0.205, 0.155);
uniform vec3 testa_segata : source_color = vec3(0.665, 0.480, 0.315);     //    la testa segata dei tronchi: il legno fresco…
uniform vec3 testa_vecchia : source_color = vec3(0.455, 0.325, 0.235);    //    …e quello che ha preso acqua e fumo
uniform vec3 lacca : source_color = vec3(0.405, 0.075, 0.072);           // 13: legno laccato, dipinto cento volte: il vino di sopra…
uniform vec3 lacca_viva : source_color = vec3(0.740, 0.190, 0.095);      //     …il vermiglio che c'è sotto, e dove batte la luce…
uniform vec3 lacca_fondo : source_color = vec3(0.560, 0.390, 0.265);     //     …la prima mano, e poi il legno
uniform vec3 lacca_orlo : source_color = vec3(0.86, 0.60, 0.25);         //     il filo d'oro sull'orlo, consumato
group_uniforms terra;
uniform vec3 argilla : source_color = vec3(0.745, 0.505, 0.370);           // 2
uniform vec3 argilla_cotta : source_color = vec3(0.50, 0.265, 0.19);
uniform vec3 pietra : source_color = vec3(0.665, 0.540, 0.440);           // 5
uniform vec3 pietra_scura : source_color = vec3(0.440, 0.275, 0.230);
uniform vec3 selce_0 : source_color = vec3(0.665, 0.650, 0.590);           //    il selciato (`tono` in borgo.py): le stesse pietre di quello dipinto sul terreno, chiara…
uniform vec3 selce_1 : source_color = vec3(0.560, 0.572, 0.575);           //    …azzurra…
uniform vec3 selce_2 : source_color = vec3(0.610, 0.470, 0.390);           //    …bruna…
uniform vec3 selce_3 : source_color = vec3(0.345, 0.315, 0.310);           //    …scura, per i filetti…
uniform vec3 selce_4 : source_color = vec3(0.465, 0.150, 0.145);           //    …e quella del regno, per pochi segni
uniform vec3 giunto : source_color = vec3(0.330, 0.300, 0.245);
uniform float brace_selciato = 1.0;        // quanta brace corre nei giunti di notte (0 per chi non ha il fuoco sotto)
group_uniforms coccio;
uniform vec3 coccio_alto : source_color = vec3(0.375, 0.095, 0.100);     // 3: le tegole a penna, dal colmo (vino)…
uniform vec3 coccio_mezzo : source_color = vec3(0.650, 0.195, 0.095);    //    …al rosso della brace…
uniform vec3 coccio_orlo : source_color = vec3(0.905, 0.620, 0.255);     //    …alle punte, d'oro
uniform vec3 coccio1_alto : source_color = vec3(0.155, 0.125, 0.145);    //    secondo smalto: carbone, con le punte rosse
uniform vec3 coccio1_mezzo : source_color = vec3(0.285, 0.140, 0.135);
uniform vec3 coccio1_orlo : source_color = vec3(0.860, 0.200, 0.085);
uniform vec3 coccio2_alto : source_color = vec3(0.150, 0.330, 0.300);    //    terzo: verde del rame, con le punte ramate
uniform vec3 coccio2_mezzo : source_color = vec3(0.285, 0.505, 0.415);
uniform vec3 coccio2_orlo : source_color = vec3(0.900, 0.585, 0.290);
instance uniform float tinta = 0.0;     // quale dei tre (0, 1, 2): lo dice ogni casa
instance uniform float desto = 0.0;     // l'uovo delle lanterne: 0 dorme, 1 si è svegliato (script/uova.gd)
instance uniform float gira = 0.0;      // il ventaglio sulla pagoda: quanto lo volta il vento (1 = di una sessantina di gradi per parte)
instance uniform float cade = 0.0;      // una piuma che cade: da quanti metri (il nodo sta dove tocca terra)
instance uniform float dondola = 0.0;   // un filo teso: dondola attorno alla retta fra i due capi (l'asse x della forma)
instance uniform float cenere = 0.0;    // il selciato attorno a un fuoco: fin dove (metri dal nodo) le pietre sono annerite e la cenere riempie i giunti
instance uniform float rotolo = 0.0;    // la strada del Bivacco: quanti metri sono ancora arrotolati (luogo_bivacco.gd)
uniform float strada_lunga = 7.4;       //    quanto è lunga in tutto, lungo z (LUNGA in luogo_bivacco.py)
uniform float barbe = 1.0;              // quanto si leggono le barbe incise
uniform float fitte = 26.0;             // quante a metro
uniform float muschio = 1.0;            // sulle tegole, dalla parte di nord
uniform vec3 verde : source_color = vec3(0.250, 0.330, 0.130);
uniform float filo_brace = 1.6;         // di notte l'orlo delle punte è ancora caldo
group_uniforms metalli;
uniform vec3 oro : source_color = vec3(0.93, 0.665, 0.270);              // 4
uniform vec3 oro_scuro : source_color = vec3(0.42, 0.265, 0.120);
uniform vec3 rame : source_color = vec3(0.86, 0.455, 0.260);             // 10
uniform vec3 verderame : source_color = vec3(0.30, 0.56, 0.47);
uniform vec3 ferro : source_color = vec3(0.265, 0.255, 0.270);           // 15
group_uniforms stoffe;
uniform vec3 stoffa_0 : source_color = vec3(0.735, 0.130, 0.090);        // 6: cinque stoffe, `a` a quarti
uniform vec3 stoffa_1 : source_color = vec3(0.920, 0.500, 0.150);
uniform vec3 stoffa_2 : source_color = vec3(0.900, 0.815, 0.660);
uniform vec3 stoffa_3 : source_color = vec3(0.150, 0.420, 0.440);
uniform vec3 stoffa_4 : source_color = vec3(0.235, 0.215, 0.440);
uniform vec3 paglia : source_color = vec3(0.780, 0.615, 0.345);          // 9
uniform vec3 paglia_scura : source_color = vec3(0.440, 0.310, 0.175);
group_uniforms vive;
uniform vec3 foglia : source_color = vec3(0.255, 0.430, 0.145);          // 11
uniform vec3 foglia_chiara : source_color = vec3(0.600, 0.660, 0.220);
uniform vec3 foglia_accesa : source_color = vec3(0.800, 0.245, 0.090);     //    le punte dei rampicanti, dove arrivano al sole
uniform vec3 uovo : source_color = vec3(0.760, 0.185, 0.110);            // 12
uniform vec3 uovo_chiaro : source_color = vec3(0.960, 0.780, 0.590);
uniform float alto_uovo = 1.62;         //     nelle lanterne: a che altezza sta il mezzo dell'uovo
uniform vec3 carbone : source_color = vec3(0.130, 0.115, 0.120);         // 8
group_uniforms luci;
uniform vec3 brace : source_color = vec3(1.0, 0.230, 0.040);             // 7 e 8: la brace…
uniform vec3 fiamma : source_color = vec3(1.0, 0.700, 0.300);            //        …e la fiamma
uniform vec3 carta : source_color = vec3(1.0, 0.800, 0.520);             // 14: la carta delle finestre
uniform float forza_luce = 1.05;           // oltre, la passata finale sbianca tutto: un lume deve restare arancio
uniform float luce_giorno = 0.60;
uniform vec3 lume_colore : source_color = vec3(1.0, 0.700, 0.400);       // la luce dei lumi di casa sulle cose
uniform float lume_forza = 3.4;
uniform float lume_giorno = 0.10;
group_uniforms;
uniform float neve = 0.0;
global uniform float notte;
global uniform float bagnato;

// La venatura nel file sta in sedici bit (borgo.py, VENA): qui torna in metri
vec2 venatura(vec2 uv) { return uv * 64.0 - 12.0; }

// Di notte il terreno è ridipinto di blu e viola (terreno.gdshader): quel che ci sta dentro lo segue
vec3 di_notte(vec3 c) { return mix(dot(c, vec3(0.34, 0.48, 0.18)) * vec3(0.98, 0.98, 1.84), c * vec3(0.90, 0.98, 1.95), 0.32); }

// Il muschio, in basso e sul dorso delle cose (legno, argilla): sale da terra a chiazze
float in_basso(float su, float dorso, float macchie) { return smoothstep(0.66, 0.90, macchie + 0.30 * dorso + 0.28 * smoothstep(0.7, 0.0, su) - 0.34 * smoothstep(0.5, 2.2, su)); }

varying vec3 ps;          // metri dal piede della forma, con gli assi del mondo
varying vec3 nm;
varying float seme;

void vertex() {
	if (desto > 0.0 && int(COLOR.a * 15.0 + 0.5) == 12 && COLOR.g > 0.95) {
		// ogni pezzo di guscio ha scritto nella venatura da che parte sta (giro e altezza): quando l'uovo si sveglia si scosta di un dito, e trema
		vec2 dove = venatura(UV); vec3 via = vec3(sin(dove.x) * cos(dove.y), sin(dove.y), cos(dove.x) * cos(dove.y));
		VERTEX += via * desto * (0.020 + 0.006 * sin(TIME * 9.0 + dove.x * 7.0));
	}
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
	seme = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917))) * 40.0;
}

// Che cosa si vede dietro la carta: sul davanzale c'è sempre qualcosa (un vaso con un ramo, il gatto, una teiera, una gabbietta), e ogni tanto passa chi abita la casa: una testa e
// due spalle, sfocate, che attraversano la finestra e in mezzo si fermano un momento.
float cerchio(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float stecca(vec2 p, vec2 a, vec2 b, float r) { vec2 v = b - a; return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0)) - r; }
float sul_davanzale(vec2 p, float chi) {
	float quale = floor(fract(chi * 13.7) * 4.0), x = (fract(chi * 5.3) - 0.5) * 0.42;
	p -= vec2(x, -0.56);
	if (quale < 1.0) {                                                                                                 // il vaso col ramo
		float d = min(cerchio(p, vec2(0.0, 0.13), vec2(0.105, 0.135)), stecca(p, vec2(0.0, 0.22), vec2(0.0, 0.31), 0.045));
		d = min(d, min(stecca(p, vec2(0.0, 0.30), vec2(0.11, 0.62), 0.011), stecca(p, vec2(0.035, 0.42), vec2(-0.10, 0.68), 0.009)));
		return min(d, min(min(cerchio(p, vec2(0.12, 0.64), vec2(0.05)), cerchio(p, vec2(-0.11, 0.70), vec2(0.045))), min(cerchio(p, vec2(0.075, 0.51), vec2(0.036)), cerchio(p, vec2(-0.04, 0.56), vec2(0.036)))));
	}
	if (quale < 2.0) {                                                                                                 // il gatto, che muove la coda
		float d = min(cerchio(p, vec2(0.0, 0.15), vec2(0.125, 0.18)), cerchio(p, vec2(0.02, 0.385), vec2(0.088, 0.078)));
		d = min(d, min(stecca(p, vec2(-0.040, 0.43), vec2(-0.055, 0.495), 0.016), stecca(p, vec2(0.080, 0.43), vec2(0.095, 0.495), 0.016)));
		float s = 0.07 * sin(TIME * 0.9 + chi * 40.0);
		return min(d, min(stecca(p, vec2(-0.09, 0.04), vec2(-0.24, 0.06), 0.028), stecca(p, vec2(-0.24, 0.06), vec2(-0.30 + s, 0.20), 0.022)));
	}
	if (quale < 3.0) {                                                                                                 // la teiera e due tazze
		float d = min(cerchio(p, vec2(0.0, 0.10), vec2(0.13, 0.10)), min(cerchio(p, vec2(0.0, 0.21), vec2(0.035, 0.03)), stecca(p, vec2(0.10, 0.10), vec2(0.20, 0.17), 0.018)));
		return min(d, min(abs(cerchio(p, vec2(0.0, 0.24), vec2(0.11, 0.11))) - 0.009, min(cerchio(p, vec2(-0.27, 0.035), vec2(0.045, 0.045)), cerchio(p, vec2(0.31, 0.035), vec2(0.045, 0.045)))));
	}
	float d = max(abs(cerchio(p, vec2(0.0, 0.36), vec2(0.15, 0.20))) - 0.008, -(p.y - 0.16));                              // la gabbietta appesa
	d = min(d, min(stecca(p, vec2(-0.15, 0.17), vec2(0.15, 0.17), 0.012), stecca(p, vec2(0.0, 0.56), vec2(0.0, 1.10), 0.006)));
	d = min(d, min(stecca(p, vec2(-0.05, 0.17), vec2(-0.05, 0.54), 0.005), stecca(p, vec2(0.05, 0.17), vec2(0.05, 0.54), 0.005)));
	return min(d, min(cerchio(p, vec2(0.0, 0.27), vec2(0.045, 0.036)), cerchio(p, vec2(0.035, 0.31), vec2(0.022))));
}
float sagoma(vec2 u, float chi) {
	float ferma = smoothstep(0.022, -0.012, sul_davanzale(u, chi)) * 0.92;
	float giro = 17.0 + 11.0 * chi, t = TIME / giro + chi * 7.3, k = floor(t), f = fract(t), dado = h21(vec2(k, chi * 91.0));
	if (dado < 0.34) return ferma;                                                                  // stavolta non passa nessuno
	float va = smoothstep(0.0, 0.36, f) * 0.5 + smoothstep(0.58, 1.0, f) * 0.5, muove = 1.0 - smoothstep(0.33, 0.37, f) * smoothstep(0.62, 0.58, f);
	vec2 p = (u - vec2(mix(-1.9, 1.9, dado > 0.67 ? va : 1.0 - va), -0.46 + 0.016 * sin(TIME * 5.2) * muove)) / (0.84 + 0.34 * fract(dado * 17.0));
	float d = min(cerchio(p, vec2(0.0, 0.50), vec2(0.125, 0.145)), cerchio(p, vec2(-0.03, 0.675), vec2(0.055)));                   // la testa e la crocchia
	d = min(d, min(stecca(p, vec2(0.0, 0.25), vec2(0.0, 0.42), 0.052), max(cerchio(p, vec2(0.0, -0.10), vec2(0.30, 0.40)), -p.y - 0.9)));
	return max(ferma, smoothstep(0.075, -0.045, d) * 0.80);
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	int m = int(COLOR.a * 15.0 + 0.5);
	float pieghe = COLOR.r, a = COLOR.g, spigolo = COLOR.b, caso = UV2.y;
	vec3 q = m == 2 ? mondo * 0.98 : ps + seme, n = normalize(nm);           // (l'argilla prende le macchie dal posto dove sta: fra due tratti di mura non si vede il taglio)
	vec2 g = venatura(UV);
	float dist = -VERTEX.z, vicino = 1.0 - smoothstep(9.0, 34.0, dist);
	float grande = fbm3(q * 0.75), media = rum3(q * 3.4 + 5.0), fine = rum3(q * vec3(19.0, 23.0, 21.0) + 3.0);
	float px = max(fwidth(g.x), 1e-5), py = max(fwidth(g.y), 1e-5);
	// una fibra più fitta dei punti dello schermo non si disegna
	vec4 nitida = 1.0 - smoothstep(vec4(0.30, 0.30, 0.30, 0.14), vec4(0.85, 0.85, 0.85, 0.45), px * vec4(131.0, 58.0, 27.0, 23.0));
	float storta = rum(vec2(g.x * 3.0 + caso * 31.0, g.y * 1.4)) - 0.5;
	float fibra = 0.5 + ((rum(vec2(g.x * 58.0 + storta * 9.0, g.y * 2.6)) - 0.5) * 0.62 * nitida.y + (rum(vec2(g.x * 131.0, g.y * 6.0)) - 0.5) * 0.38 * nitida.x) * vicino;
	vec3 c = vec3(0.5), luce_sua = vec3(0.0);
	float ruvida = 0.92, met = 0.0, alta = fibra * 0.5 + media * 0.3, forza_rilievo = 0.013, segno_spigolo = 1.0, lucido = 0.25;
	vec3 fondo = vec3(0.36, 0.33, 0.40);            // che colore prendono le pieghe
	bool penna = g.y < 9.0;

	if (m == 0) {
		// i tronchi: scorza a costole lunghe, e dove è passato il fuoco carbone a scaglie col riflesso azzurro
		vec2 w = vec2(g.x * 13.0 + storta * 3.2, g.y * 1.5 + storta * 0.5 + caso * 9.0);
		float s1 = mix(0.36, abs(rum(w) - 0.5) * 2.0, 1.0 - smoothstep(0.22, 0.75, px * 13.0)), s2 = mix(0.36, abs(rum(w * vec2(2.1, 2.7) + 7.3) - 0.5) * 2.0, nitida.z);
		float solco = clamp((1.0 - smoothstep(0.0, 0.30, s1)) * (0.45 + 0.75 * grande) + (1.0 - smoothstep(0.0, 0.24, s2)) * 0.50 * media * vicino * nitida.w, 0.0, 1.0);
		// la vena: righe lunghe, chiare e scure, che girano attorno ai nodi; e le fessure del secco. Il legno grigio non ha più scorza, solo vena
		float grigio = smoothstep(0.58, 0.66, caso);
		vec2 kn = vec2(g.x * 2.7 + caso * 5.0, g.y * 0.85 + caso * 3.0), ik = floor(kn), fk = (fract(kn) - 0.5 - 0.44 * (vec2(h21(ik + 1.3), h21(ik + 2.7)) - 0.5)) / vec2(2.7, 0.85); float nk = length(fk * vec2(1.0, 0.48)), nodo = step(0.58, h21(ik + 5.1)) * nitida.w, attorno = nodo * exp(-nk * nk * 260.0);
		float storto = (g.x + 0.030 * sign(fk.x) * attorno) * 25.0 + storta * 2.6 + 1.5 * (rum(vec2(g.x * 2.2 + caso * 7.0, g.y * 0.75)) - 0.5);
		float vena = 0.5 + (smoothstep(0.20, 0.80, rum(vec2(storto, g.y * 0.42 + caso * 11.0))) - 0.5) * 0.44 * nitida.z + (smoothstep(0.22, 0.78, rum(vec2(storto * 2.7 + 5.0, g.y * 0.7))) - 0.5) * 0.44 * nitida.y + (rum(vec2(storto * 5.6 + 9.0, g.y * 1.5)) - 0.5) * 0.34 * nitida.x * vicino;
		vena = mix(vena, 0.5 + 0.5 * sin(nk * 230.0 + caso * 9.0), smoothstep(0.085, 0.045, nk) * nodo * 0.75);                   // il nodo: anelli stretti, e il cuore scuro
		float fz = rum(vec2(g.x * 9.0 + storta * 2.2 + caso * 5.0, g.y * 0.40 + 7.0)), fl_ = max(0.036, px * 14.0), fende = smoothstep(fl_, fl_ * 0.25, abs(fz - 0.5)) * smoothstep(0.40, 0.58, rum(vec2(g.x * 3.0 + caso * 13.0, g.y * 0.8 + 2.0)) + 0.20 * grigio) * (0.036 / fl_) * (0.35 + 0.65 * grigio);
		fende = max(fende, nodo * smoothstep(0.024, 0.012, nk) * 0.9);
		c = mix(legno * mix(vec3(0.80, 0.84, 0.90), vec3(1.26, 1.08, 0.88), fract(caso * 5.0)), legno_grigio * mix(vec3(0.84, 0.88, 0.94), vec3(1.10, 1.00, 0.88), fract(caso * 9.0)), grigio);
		c *= (0.72 + 0.44 * grande) * (0.86 + 0.28 * media) * mix((0.80 + 0.34 * s1 + 0.12 * s2) * (0.80 + 0.40 * vena), 0.46 + 0.98 * vena, grigio) * (0.72 + 0.56 * fibra);
		solco = max(solco * (1.0 - 0.85 * grigio), fende);
		c *= mix(vec3(1.0), vec3(0.36, 0.31, 0.32), solco * 0.84);
		c *= mix(vec3(0.44, 0.38, 0.42), vec3(1.16, 1.12, 1.04), smoothstep(-0.95, 0.80, n.y + 0.16 * (vena - 0.5)));            // il tondo, dipinto: all'ombra la luce viene da ogni parte e un tronco pare un'asse
		float verdi = in_basso(ps.y, n.y, media * 0.6 + grande * 0.5 - 0.05) * muschio;
		c = mix(c, verde * vec3(1.18, 1.0, 0.95) * (0.70 + 0.85 * fine) * (0.80 + 0.40 * grande), verdi * 0.68);
		float bruciato = smoothstep(0.34, 0.66, a + 0.34 * (media - 0.5) + 0.22 * (fibra - 0.5));
		// il carbone: mattoncini lunghi, coi solchi lungo la fibra e i tagli di traverso mai alla stessa altezza; nero caldo, appena lucido, e la cenere solo sul dorso
		float cx = g.x * 15.0 + storta * 2.6 + 1.3 * (rum(vec2(g.x * 4.0, g.y * 1.1) + caso * 9.0) - 0.5), ix = floor(cx), fx = abs(fract(cx) - 0.5) * 2.0;
		float cy = g.y * (4.2 + 3.4 * h21(vec2(ix, caso * 7.0))) + h21(vec2(ix, 3.7)) * 9.0 + 0.9 * (rum(vec2(cx * 1.7, g.y * 3.0)) - 0.5), fy = abs(fract(cy) - 0.5) * 2.0, dado = h21(vec2(ix, floor(cy)) + caso);
		float nitido = 1.0 - smoothstep(0.25, 0.80, px * 15.0), spacco = max(smoothstep(0.66, 0.98, fx), 0.85 * smoothstep(0.80, 0.99, fy)) * nitido;
		vec3 nero = arso * (0.52 + 0.62 * media) * (0.78 + 0.44 * mix(0.5, dado, nitido)) * (0.86 + 0.28 * fibra) * (1.0 - 0.66 * spacco);
		nero = mix(nero, nero * 1.35 + vec3(0.020, 0.018, 0.017), smoothstep(0.35, 0.95, n.y) * media);
		bruciato *= 1.0 - 0.6 * verdi; c = mix(c, nero, bruciato);
		ruvida = mix(0.95, 0.80, bruciato);
		alta = mix(1.15 - 1.30 * solco + s1 * 0.4 * (1.0 - grigio) + 0.85 * vena + fibra * 0.45 + verdi * fine, 0.8 + 0.4 * dado * nitido - spacco * 1.3 + fibra * 0.4, bruciato); forza_rilievo = mix(0.013, 0.017, bruciato);
	} else if (m == 1 && g.y > 40.0) {
		// la testa segata di un tronco (la venatura è il piano della sezione, col midollo a (0, 44)): anelli che non sono cerchi, il cuore più scuro, gli spacchi del secco che partono dal
		// midollo e si allargano verso la scorza, i segni della sega, e l'orlo annerito dal fuoco
		vec2 p = vec2(g.x, g.y - 44.0); float r = length(p) + 1e-4, an = atan(p.y, p.x), rs = r * (1.0 + 0.09 * sin(an * 2.0 + caso * 20.0) + 0.05 * sin(an * 5.0 + caso * 50.0)) + 0.014 * (rum(p * 14.0 + caso * 9.0) - 0.5), passo_a = fwidth(rs);
		float an_ = rs * (34.0 + 14.0 * caso) + 1.1 * rum(vec2(rs * 17.0, caso * 9.0)), un_ = fract(an_), quale = h21(vec2(floor(an_), caso * 7.0)), si_vede = 1.0 - smoothstep(0.22, 0.62, fwidth(an_)), stretti = mix(0.5, rum(vec2(rs * 150.0, caso * 9.0)), 1.0 - smoothstep(0.20, 0.70, passo_a * 150.0)), larghi = mix(0.62, 1.0 - smoothstep(0.30, 0.90, un_) * (1.0 - smoothstep(0.93, 1.0, un_)) * (0.45 + 0.55 * quale), si_vede), sega = rum(vec2(dot(p, vec2(cos(caso * 9.0), sin(caso * 9.0))) * 42.0, caso * 3.0));
		c = mix(testa_segata, testa_vecchia, clamp(a * 0.8 + 0.25 * (grande - 0.4), 0.0, 1.0)) * mix(vec3(0.50, 0.40, 0.36), vec3(1.16, 1.14, 1.08), larghi) * (0.86 + 0.28 * stretti) * (0.88 + 0.22 * sega);
		c *= mix(vec3(0.62, 0.50, 0.46), vec3(1.0), smoothstep(0.015, 0.075, rs));
		float spacchi = 0.0, quanti = 3.0 + floor(caso * 2.99);
		for (int k = 0; k < 5; k++) {
			float fk = float(k); if (fk >= quanti) break;
			float ak = 6.2832 * (fk + 0.7 * h21(vec2(fk + 1.0, caso * 31.0))) / quanti + 0.5 * (rum(vec2(r * 16.0, fk + caso * 13.0)) - 0.5), da = abs(mod(an - ak + 3.1416, 6.2832) - 3.1416) * r, w = (0.003 + 0.045 * r * h21(vec2(fk, caso * 17.0 + 2.0))) * step(r, 0.05 + 0.5 * h21(vec2(fk + 4.0, caso * 23.0)));
			spacchi = max(spacchi, smoothstep(w + passo_a * 0.6, w * 0.4, da) * step(0.0005, w));
		}
		c *= 1.0 - 0.80 * spacchi;
		float orlo_nero = smoothstep(0.10, 0.36, spigolo + 0.30 * (media - 0.5) + 0.18 * (rum(vec2(an * 5.0, caso * 7.0)) - 0.5)); c = mix(c, arso * (0.45 + 0.55 * media), orlo_nero * 0.88);
		segno_spigolo = 0.0; ruvida = 0.93; alta = 0.45 * larghi + 0.35 * stretti + 0.2 * sega - 1.5 * spacchi; forza_rilievo = 0.012;
	} else if (m == 1) {
		// assi e tavole: righe lunghe, qualche nodo, le fessure del secco
		float riga = mix(0.5, rum(vec2(g.x * 27.0 + storta * 5.0, g.y * 0.85 + 3.0)), nitida.z);
		vec2 qn = vec2(g.x * 3.1 + caso * 5.0, g.y * 0.62 + caso * 3.0); vec2 in_nodo = fract(qn) - 0.5; float nodo = length(in_nodo * vec2(0.42, 1.35) / vec2(1.0)) , c_e = step(0.70, h21(floor(qn) + 3.0));
		float anelli = c_e * smoothstep(0.17, 0.02, nodo) * nitida.z;
		c = mix(tavola, tavola_vecchia, a) * mix(vec3(0.84, 0.86, 0.90), vec3(1.16, 1.05, 0.92), caso) * (0.74 + 0.36 * grande) * (0.66 + 0.42 * riga + 0.30 * fibra);
		c *= 1.0 - 0.46 * anelli * (0.6 + 0.4 * sin(nodo * 130.0));
		float fessura = smoothstep(0.80, 0.90, rum(vec2(g.x * 19.0 + storta * 4.0, g.y * 0.62 + 11.0))) * vicino * nitida.w;
		c *= 1.0 - 0.62 * fessura;
		ruvida = 0.86; alta = fibra * 0.6 + riga * 0.4 - fessura * 0.9;
	} else if (m == 2) {
		// l'argilla impastata con le mani: strisciate di dita, crepe sottili dove si è asciugata, il fumo dove `a` sale
		float dita = rum(vec2(dot(q.xz, vec2(0.9, 0.7)) * 2.2 + media, q.y * 17.0 + 1.6 * sin(dot(q.xz, vec2(1.3, 1.1)) * 1.4)));
		float mani = rum3(q * vec3(5.0, 8.0, 5.0) + 11.0);
		c = mix(argilla, argilla_cotta, clamp(a * 1.1 + 0.35 * (grande - 0.45), 0.0, 1.0)) * (0.76 + 0.40 * grande) * (0.88 + 0.22 * mani) * (0.93 + 0.14 * mix(0.5, dita, vicino)) * (0.95 + 0.10 * fine);
		c = mix(c, c * vec3(1.10, 1.00, 0.86), smoothstep(0.45, 0.75, rum3(q * 1.3 + 9.0)));
		vec2 cr = celle(piano(q, n) * 3.1 + media * 0.7), cr2 = celle(piano(q, n) * 8.3 + media * 1.1);
		float larga = max(0.055, length(dFdx(ps)) * 5.0), dove = smoothstep(0.38, 0.62, rum3(q * 0.9 + 31.0));
		float crepa = smoothstep(larga, 0.0, cr.x) * (0.16 + 0.84 * dove) * (0.055 / larga);
		crepa = max(crepa, 0.55 * smoothstep(0.075, 0.0, cr2.x) * dove * vicino);
		c *= (0.95 + 0.10 * cr.y) * (1.0 - 0.52 * crepa);
		// le ditate: tre o quattro solchi vicini, dove una mano l'ha spinta fra i tronchi
		vec2 pm = piano(q, n) * vec2(2.6, 3.4) + media * 0.3; vec2 im = floor(pm), fm = fract(pm) - 0.5; float gm = (h21(im + 3.0) - 0.5) * 1.6; vec2 rm = vec2(fm.x * cos(gm) + fm.y * sin(gm), fm.y * cos(gm) - fm.x * sin(gm));
		rm.y += 0.55 * rm.x * rm.x; float ditata = step(0.66, h21(im + 9.0)) * smoothstep(0.42, 0.10, abs(rm.x + 0.05)) * smoothstep(0.20, 0.10, abs(rm.y)) * (0.35 + 0.65 * smoothstep(0.25, 0.85, 0.5 + 0.5 * cos(rm.y * 40.0))) * vicino;
		// la paglia dell'impasto: fili corti e chiari, in ogni verso
		vec2 pp = piano(q, n) * 5.2; float pg = 0.0;
		for (int k = 0; k < 3; k++) {
			vec2 ip = floor(pp), fp = fract(pp) - 0.5; float gp = (h21(ip + float(k) * 5.0) - 0.5) * 2.4; vec2 rp = vec2(fp.x * cos(gp) + fp.y * sin(gp), fp.y * cos(gp) - fp.x * sin(gp));
			pg = max(pg, step(0.50, h21(ip + 7.0 + float(k))) * smoothstep(0.022 + px * 2.0, 0.008, abs(rp.y + 0.05 * rp.x * rp.x)) * smoothstep(0.40, 0.33, abs(rp.x)) * (0.6 + 0.4 * h21(ip + 1.7))); pp = pp * 1.47 + 3.7;
		}
		pg *= vicino; c = mix(c, paglia * (0.80 + 0.45 * fine), pg * 0.80);
		// le colature: la pioggia porta giù la fuliggine dei tronchi
		float cola = smoothstep(0.50, 0.78, rum(vec2(dot(q.xz, vec2(1.0, 0.83)) * 6.5 + 0.35 * media, q.y * 0.50))) * smoothstep(0.30, 0.70, rum3(q * vec3(0.9, 0.5, 0.9) + 41.0)) * (1.0 - abs(n.y));
		c *= mix(vec3(1.0), vec3(0.50, 0.46, 0.50), cola * 0.85); c *= 1.0 - 0.22 * ditata;
		alta = mani * 0.8 + dita * 0.35 * vicino + fine * 0.15 - crepa * 1.1 + 0.3 * cr.y - ditata * 0.8 + pg * 0.12; forza_rilievo = 0.026;
		float verdi = in_basso(ps.y, n.y, media * 0.6 + grande * 0.5 - 0.06) * muschio * smoothstep(0.35, 0.65, pieghe); c = mix(c, verde * vec3(1.18, 1.0, 0.95) * (0.70 + 0.85 * fine) * (0.80 + 0.40 * grande), verdi * 0.55);
		fondo = vec3(0.42, 0.30, 0.33); ruvida = 0.94;
	} else if (m == 3 || m == 13) {
		// le penne: di coccio smaltato (3) o di legno laccato (13). Le barbe partono dalla costa e scendono verso la punta; ognuna ha il suo tono. Oltre i tre metri di `u` è lo spessore
		bool vera = m == 3 && !penna, orlo = penna && g.x > 4.0;
		if (vera) g.y -= 10.0;
		float u = abs(g.x), b = (g.y - u * 1.15) * fitte + caso * 50.0 + step(0.0, g.x) * 0.5, id = floor(b), f = fract(b);
		float sulla = ((penna && !orlo) || vera) ? 1.0 : 0.0, sfuma = (1.0 - smoothstep(0.10, 0.34, fwidth(g.y - u * 1.15) * fitte)) * sulla;
		float barba = h21(vec2(id, floor(caso * 97.0) + step(0.0, g.x))) - 0.5, riga = smoothstep(0.20, 0.0, min(f, 1.0 - f) + 0.02);
		float larghe = rum(vec2((g.y - u * 1.15) * 5.0 + caso * 40.0, caso * 7.0 + step(0.0, g.x) * 3.0));             // ciocche di barbe: si leggono anche da lontano
		float costa = smoothstep(0.022 + px, 0.010, u) * sulla;
		if (m == 3) {
			vec3 terra = argilla_cotta * vec3(1.18, 1.10, 1.02) * (0.66 + 0.44 * media) * (0.86 + 0.28 * fine);
			vec3 s0 = tinta < 0.5 ? coccio_alto : (tinta < 1.5 ? coccio1_alto : coccio2_alto), s1 = tinta < 0.5 ? coccio_mezzo : (tinta < 1.5 ? coccio1_mezzo : coccio2_mezzo), s2 = tinta < 0.5 ? coccio_orlo : (tinta < 1.5 ? coccio1_orlo : coccio2_orlo);
			vec3 smalto = a < 0.5 ? mix(s0, s1, smoothstep(0.0, 1.0, a * 2.0)) : mix(s1, s2, smoothstep(0.0, 1.0, a * 2.0 - 1.0));
			// lo smalto cola: denso e scuro nei solchi e verso il basso, sottile sulle coste, mai uguale da una tegola all'altra
			float denso = rum(vec2(g.x * 9.0 + caso * 20.0, g.y * 2.6)), tono = fract(caso * 7.0);
			smalto *= mix(vec3(0.66, 0.58, 0.68), vec3(1.26, 1.22, 1.05), tono) * (0.76 + 0.40 * grande) * (0.74 + 0.44 * denso);
			smalto = mix(smalto, smalto * vec3(0.70, 0.62, 0.72), smoothstep(0.55, 0.85, rum(vec2(g.x * 4.0 + caso * 9.0, g.y * 5.5 + 3.0))) * 0.75);
			vec2 cv = celle(g * 21.0 + caso * 17.0);                                                                      // la cavillatura
			smalto *= 1.0 - 0.24 * smoothstep(max(0.05, px * 40.0), 0.0, cv.x) * (1.0 - smoothstep(0.10, 0.35, px * 21.0));
			// dov'è saltato si vede la terra: agli orli, e a scaglie
			float saltato = smoothstep(0.735, 0.775, 0.42 * spigolo + 0.44 * rum(g * vec2(13.0, 9.0) + caso * 31.0) + 0.26 * rum(g * vec2(39.0, 31.0) + caso * 11.0) + 0.20 * (media - 0.5) - 0.10 * tono) * (vera ? 0.0 : 1.0);
			float vecchia = smoothstep(0.84, 0.99, caso);                                                              // quelle annerite dal fumo del camino
			c = mix(smalto, terra, orlo ? 1.0 : saltato);
			c = mix(c, c * vec3(0.27, 0.25, 0.29) + vec3(0.010, 0.009, 0.012), vecchia * (0.62 + 0.38 * media));
			float mu_n = smoothstep(0.15, -0.55, n.z) * smoothstep(0.52, 0.66, fbm3(q * 1.7 + 21.0) + 0.16 * (1.0 - pieghe)) * (0.5 + 0.5 * smoothstep(0.1, 0.5, n.y)) * muschio;  // il muschio sta a nord
			c = mix(c, verde * (0.60 + 0.70 * fine) * (0.8 + 0.4 * grande), mu_n * 0.80);
			ruvida = mix(mix(0.34, 0.60, denso), 0.90, max(max(vecchia * 0.8, saltato), max(mu_n, orlo ? 1.0 : 0.0))); lucido = 0.45;
			// di notte in punta resta un filo di brace
			float tizzone = smoothstep(0.78, 1.0, a) * (orlo ? 1.0 : 0.30 * smoothstep(0.88, 1.0, a) * smoothstep(0.35, 0.60, spigolo)) * (1.0 - vecchia) * (1.0 - mu_n);
			luce_sua = mix(brace, fiamma, 0.10) * tizzone * filo_brace * (0.50 + 0.50 * sin(TIME * 0.6 + caso * 40.0)) * smoothstep(0.30, 0.70, notte) * (0.35 + 0.65 * tono);
			if (vera) { c = mix(c * (0.62 + 0.55 * larghe) * (1.0 - 0.50 * riga * sfuma), vec3(0.62, 0.36, 0.13), 0.75 * costa); ruvida = 0.90; luce_sua = (1.0 - 0.45 * riga * sfuma) * (1.0 - 0.35 * costa) * mix(brace, fiamma, 0.15 + 0.5 * a) * (0.10 + 0.55 * a) * (0.55 + 0.45 * larghe) * (0.85 + 0.15 * sin(TIME * 0.9 + caso * 30.0)) * 1.5; }
			alta = 0.55 * denso + (0.5 - 0.42 * riga * sfuma * barbe + 0.12 * barba * sfuma) * sulla - saltato * 0.8 + 0.3 * fine * (orlo ? 1.0 : saltato) + mu_n * 0.6 * fine;
		} else {
			// `a`: 0 vecchia · 0,25 nuova e lucida · 0,42 annerita dal fuoco · oltre 0,55 d'oro. Ogni penna ha il suo tono: vino, vino scuro, vino e vermiglio, bruno
			float tono = fract(caso * 7.0), nuova = smoothstep(0.16, 0.20, a) * smoothstep(0.34, 0.30, a), annerita = smoothstep(0.34, 0.38, a) * smoothstep(0.52, 0.48, a), oro_qui = smoothstep(0.55, 0.80, a);
			vec3 base = tono < 0.25 ? lacca * vec3(0.62, 0.52, 0.66) : (tono < 0.55 ? lacca : (tono < 0.80 ? mix(lacca, lacca_viva, 0.34) : mix(lacca, vec3(0.330, 0.105, 0.060), 0.62)));
			// le barbe incise a spina di pesce: solchi larghi una spanna, che si leggono da lontano; quelli fini li fa la riga di sempre
			float bl = (g.y - u * 1.15) * 5.2 + caso * 31.0 + step(0.0, g.x) * 0.5 + 0.85 * (rum(vec2((g.y - u * 1.15) * 2.3 + caso * 17.0, step(0.0, g.x) * 5.0)) - 0.5) + 0.30 * (rum(vec2(u * 7.0, g.y * 3.0) + caso * 5.0) - 0.5), fl = fract(bl), sl = (1.0 - smoothstep(0.12, 0.42, fwidth((g.y - u * 1.15) * 5.2))) * (1.0 - 0.62 * smoothstep(4.5, 13.0, dist)) * sulla;
			float solco = smoothstep(0.10, 0.01, min(fl, 1.0 - fl)) * sl * (0.55 + 0.45 * media), dorso = smoothstep(0.10, 0.45, min(fl, 1.0 - fl)) * sl, sua = h21(vec2(floor(bl), floor(caso * 61.0) + step(0.0, g.x))) - 0.5;
			c = base * (0.80 + 0.36 * grande) * (0.84 + 0.30 * fibra) * (1.0 + 0.34 * sua * sl);
			c = mix(c, lacca_viva, clamp(0.30 * dorso * (0.2 + 0.8 * media) + 0.45 * smoothstep(0.25, 0.95, n.y) + 0.30 * smoothstep(0.55, 0.80, grande), 0.0, 1.0) * (0.30 + 0.30 * tono) * (1.0 - annerita));
			// le mani di vernice che si sfogliano: prima torna il vermiglio, poi la prima mano, poi il legno. Di più in alto, dove batte il vento, e sulle creste
			float sfoglia = 0.44 * rum3(q * vec3(5.0, 3.4, 5.0) + 17.0) + 0.24 * rum3(q * vec3(15.0, 11.0, 15.0)) + 0.16 * rum(vec2(g.x * 41.0, g.y * 7.0) + caso * 9.0) + 0.16 * spigolo + 0.07 * smoothstep(4.0, 10.5, ps.y) - 0.7 * nuova;
			float uno = smoothstep(0.585, 0.600, sfoglia), due = smoothstep(0.650, 0.672, sfoglia), tre = smoothstep(0.678, 0.700, sfoglia);
			c = mix(c, mix(lacca, lacca_viva, 0.62) * (0.72 + 0.4 * media), uno * 0.80);
			c = mix(c, lacca_fondo * (0.55 + 0.5 * media), due * 0.75);
			c = mix(c, tavola_vecchia * vec3(1.25, 1.22, 1.20) * (0.70 + 0.80 * fibra), tre);
			c *= 1.0 - 0.50 * solco;
			c = mix(c, vec3(0.040, 0.034, 0.036) * (0.7 + 1.0 * media) + c * 0.13, annerita * smoothstep(0.22, 0.52, media + 0.35 * grande));
			// il filo d'oro: sul taglio e per un dito sull'orlo; dove il vento l'ha mangiato, legno nudo
			float filo = max(orlo ? 1.0 : 0.0, smoothstep(0.505, 0.535, spigolo) * step(0.10, u) * sulla) * (1.0 - oro_qui), resta = smoothstep(0.52, 0.42, 0.55 * rum(vec2(g.y * 1.6 + caso * 23.0, floor(caso * 41.0))) + 0.25 * media + 0.20 * fine - 0.30 * nuova) * (1.0 - 0.9 * annerita);
			vec3 taglio = tavola_vecchia * vec3(1.35, 1.15, 1.0) * (0.55 + 0.75 * rum(vec2(g.x * 160.0, g.y * 2.2)));      // il taglio dell'asse: si vede la fibra
			c = mix(c, taglio, (orlo ? 1.0 : 0.0) * (1.0 - resta));
			vec3 dorato = mix(lacca_orlo, lacca_orlo * vec3(0.55, 0.42, 0.32), smoothstep(0.45, 0.75, media + 0.3 * (1.0 - pieghe))) * (0.80 + 0.40 * media);
			oro_qui = max(oro_qui, filo * resta); c = mix(c, dorato, oro_qui);
			met = 0.35 * oro_qui; ruvida = mix(mix(mix(0.50, 0.20, nuova), 0.92, max(due, annerita)), 0.42, oro_qui); lucido = 0.42;
			alta = 0.30 * dorso - 0.85 * solco + (0.30 - 0.30 * riga * sfuma * barbe) * sulla + 0.20 * media + 0.45 * fibra - 0.20 * uno - 0.20 * due - 0.20 * tre;
		}
		c *= 1.0 + (0.30 * barba * sfuma + 0.26 * (larghe - 0.5) * sulla) * barbe;
		c *= 1.0 - (m == 3 ? 0.34 : 0.24) * riga * sfuma * barbe * (1.0 - costa);
		c = mix(c, c * 1.16 + 0.006, costa * 0.7);
		forza_rilievo = 0.014; fondo = vec3(0.38, 0.24, 0.33);
	} else if (m == 4) {
		float patina = clamp(a * 0.9 + smoothstep(0.75, 0.30, pieghe) * 0.8 + 0.5 * (media - 0.5), 0.0, 1.0);
		c = mix(oro, oro_scuro, patina * 0.85) * (0.80 + 0.30 * grande) * (0.90 + 0.20 * fine);
		met = 0.35; ruvida = mix(0.34, 0.62, patina); alta = media * 0.3 + fine * 0.2; fondo = vec3(0.45, 0.30, 0.26); lucido = 0.5;
	} else if (m == 5) {
		// la pietra liscia: colpi di scalpello larghi, granelli, e il rosso della terra di qui
		float grani = rum3(q * vec3(61.0, 57.0, 63.0));
		c = mix(pietra, pietra_scura, clamp(a + 0.5 * (caso - 0.5) + 0.4 * (grande - 0.5), 0.0, 1.0)) * mix(vec3(0.92, 0.96, 1.05), vec3(1.12, 1.00, 0.88), fract(caso * 5.0));
		c *= (0.82 + 0.34 * media) * (0.94 + 0.12 * fine) * (1.0 + 0.22 * (grani - 0.5) * vicino);
		vec2 cr = celle(piano(q, n) * 1.7 + media * 0.6);
		c *= 1.0 - 0.40 * smoothstep(max(0.022, length(dFdx(ps)) * 3.0), 0.0, cr.x) * smoothstep(0.56, 0.70, rum3(q * 1.3 + 31.0)) * vicino;
		alta = media * 0.6 + fine * 0.3 + grani * 0.15 * vicino; forza_rilievo = 0.020; ruvida = 0.86; fondo = vec3(0.36, 0.31, 0.38);
		if (g.y > 26.0) {
			// il selciato: cinque pietre (`tono`, borgo.py), di giorno e di notte dello stesso colore di quello dipinto lì attorno. `a` dice quale pietra, e quanta brace ha nei giunti
			int k = int(a * 5.0); float caldo = clamp((a * 5.0 - float(k) - 0.1) / 0.8, 0.0, 1.0), chiazza = rum3(q * vec3(9.0, 9.0, 8.0) + caso * 7.0);
			c = (k == 0 ? selce_0 : (k == 1 ? selce_1 : (k == 2 ? selce_2 : (k == 3 ? selce_3 : selce_4)))) * mix(vec3(0.76, 0.78, 0.82), vec3(1.16, 1.12, 1.04), fract(caso * 5.0)) * (0.80 + 0.30 * media + 0.14 * chiazza) * (0.95 + 0.10 * fine);
			c *= 1.0 - 0.45 * smoothstep(max(0.020, length(dFdx(ps)) * 3.0), 0.0, cr.x) * smoothstep(0.54, 0.66, rum3(q * 1.3 + 31.0)) * vicino;
			if (cenere > 0.0) { float nera = smoothstep(1.02, 0.34, length(ps.xz) / cenere + 0.66 * (rum3(q * 0.85 + 4.0) - 0.5) + 0.34 * (media - 0.5)); c = mix(c, vec3(dot(c, vec3(0.34, 0.50, 0.16))) * vec3(0.115, 0.088, 0.086) + 0.004, nera * (0.80 + 0.18 * chiazza)); }
			c = mix(c, di_notte(c), notte * (1.0 - smoothstep(0.04, 0.35, UV2.x)));             // il terreno di notte è ridipinto di blu; dove arriva il fuoco resta del suo colore
			float fianco = smoothstep(0.80, 0.35, pieghe);
			luce_sua = brace * brace_selciato * caldo * fianco * (0.55 + 0.45 * sin(TIME * 0.7 + ps.x * 1.7 + ps.z * 1.3)) * mix(0.25, 1.9, notte);
			fondo = vec3(0.30, 0.27, 0.25); forza_rilievo = 0.012; ruvida = 0.90; alta = media * 0.5 + chiazza * 0.4 + fine * 0.2;
		}
	} else if (m == 6) {
		int s = int(a * 4.0 + 0.5);
		c = s == 0 ? stoffa_0 : (s == 1 ? stoffa_1 : (s == 2 ? stoffa_2 : (s == 3 ? stoffa_3 : stoffa_4)));
		float trama = 0.5 + 0.5 * sin(g.x * 420.0) * sin(g.y * 420.0) * (1.0 - smoothstep(0.2, 0.7, max(px, py) * 134.0));
		c *= (0.80 + 0.30 * grande) * (0.86 + 0.24 * media) * (0.94 + 0.12 * trama) * (0.9 + 0.2 * caso);
		float falda = rum(vec2(g.x * 8.0 + caso * 9.0 + 0.5 * sin(g.y * 1.7), g.y * 0.55 + caso * 3.0)), logora = smoothstep(0.50, 0.75, rum(g * vec2(5.0, 3.0) + caso * 21.0));
		c *= mix(vec3(0.58, 0.50, 0.60), vec3(1.16, 1.12, 1.04), smoothstep(0.18, 0.82, falda)); c = mix(c, c * 0.80 + vec3(0.050, 0.040, 0.030), logora * 0.40); c = mix(c, c * 1.22 + 0.012, smoothstep(0.35, 0.9, spigolo) * 0.6);
		alta = trama * 0.25 + media * 0.3 + falda * 1.1; forza_rilievo = 0.018; ruvida = 0.95; fondo = vec3(0.45, 0.34, 0.42);
		if (g.y > 21.5 && g.y < 25.0) {
			// una nappa: `g.x` conta i fili, `g.y` va da ventidue (il nodo) a ventitré (i capi). Ogni filo finisce dove vuole, e verso il basso si vede in mezzo
			float quale = floor(g.x), caso_ = fract(sin(quale * 12.9898 + floor(caso * 97.0)) * 43758.5453), giu = g.y - 22.0, st = abs(fract(g.x) - 0.5), rado = min(1.0, 0.55 / px);
			if (giu > 0.80 + 0.32 * caso_ || (st > mix(0.52, 0.30, smoothstep(0.25, 0.95, giu)) && px < 0.9)) discard;
			c *= mix(1.0, mix(0.42, 1.18, smoothstep(0.46, 0.10, st)), rado) * (0.80 + 0.36 * caso_); alta = 0.0;
		}
	} else if (m == 7) {
		float vive = 0.80 + 0.20 * rum3(vec3(q.xz * 7.0, TIME * 1.3 + q.y * 3.0));
		c = mix(brace, fiamma, a) * mix(0.55, 0.10, smoothstep(0.2, 0.7, notte)); luce_sua = mix(brace * 1.25, fiamma, a) * forza_luce * vive * (0.45 + 0.55 * pieghe); segno_spigolo = 0.0; fondo = vec3(0.8);
		if (g.y > 18.0) {
			// un lume di carta (`lume_carta`): `g.x` conta gli spicchi. Le stecche di canna stanno sulle righe intere, seguono la curva dell'uovo e quando sono più sottili di un punto dello schermo
			// sbiadiscono invece di sgranare. La carta è più scura dove è incollata, ha le sue fibre, e fa più luce dove si guarda dritto verso la fiamma: così l'uovo è tondo
			float st = abs(fract(g.x + 0.5) - 0.5), lar = max(0.036, px * 0.70), canna = (1.0 - smoothstep(max(0.0, lar - px * 0.70), lar + px * 0.70, st)) * min(1.0, 0.036 / lar);
			float colla = smoothstep(0.20, 0.03, st), cerchi_ = abs(fract(g.y * 1.5) - 0.5), lar2 = max(0.030, py * 1.05), cerchio_ = (1.0 - smoothstep(max(0.0, lar2 - py * 1.05), lar2 + py * 1.05, cerchi_)) * min(1.0, 0.030 / lar2);
			float faccia = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), trama = 0.90 + 0.20 * rum(vec2(g.x * 9.0 + caso * 40.0, g.y * 26.0)) * vicino, passa = mix(0.52, 1.06, faccia * faccia) * (1.0 - 0.22 * colla) * trama;
			c = mix(c * vec3(1.0, 0.92, 0.80), arso, max(canna, cerchio_ * 0.45)); luce_sua *= passa * (1.0 - 0.90 * canna) * (1.0 - 0.30 * cerchio_); ruvida = 0.95;
		}
	} else if (m == 8) {
		// carbone; dove `a` sale, sotto c'è ancora brace: rossa in fondo alle crepe, e respira
		vec2 cr = celle(piano(q, n) * 9.0 + media);
		float apre = smoothstep(0.14, 0.0, cr.x), respira = 0.55 + 0.45 * sin(TIME * 0.7 + cr.y * 6.28 + seme);
		c = carbone * (0.70 + 0.65 * media) * (0.80 + 0.5 * cr.y);
		luce_sua = brace * a * (0.25 + 1.6 * apre) * respira * 1.1 * (0.30 + 0.90 * smoothstep(0.34, 0.66, rum3(q * 2.3 + 3.0))) * mix(0.62, 1.0, smoothstep(0.2, 0.7, notte)); ruvida = 0.70; alta = cr.y * 0.6 - apre * 0.6; segno_spigolo = 0.6;
		if (g.y > 26.0) {
			// la terra nei giunti del selciato, con un po' di muschio; vicino al fuoco, di notte, un filo di brace che corre e si interrompe
			float corre = smoothstep(0.30, 0.62, a * 1.15 + 0.85 * (rum3(q * 1.9 + 7.0) - 0.5) + 0.25 * (fine - 0.5));
			c = giunto * (0.62 + 0.60 * media) * (0.80 + 0.40 * fine); c = mix(c, verde * (0.60 + 0.60 * fine), smoothstep(0.56, 0.68, rum3(q * 0.8 + 19.0) + 0.2 * (media - 0.5)) * (1.0 - a) * 0.75);
			if (cenere > 0.0) c = mix(c, vec3(0.118, 0.101, 0.094) * (0.45 + 0.95 * fine), smoothstep(1.10, 0.45, length(ps.xz) / cenere + 0.50 * (media - 0.5)) * 0.88);
			c = mix(c, di_notte(c), notte * (1.0 - smoothstep(0.04, 0.35, UV2.x)));
			luce_sua = brace * brace_selciato * corre * (0.50 + 0.50 * sin(TIME * 0.8 + grande * 25.0)) * mix(0.25, 1.9, notte); ruvida = 0.95; alta = fine * 0.5; segno_spigolo = 0.0;
		}
	} else if (m == 9) {
		float filo = rum(vec2(g.x * 95.0 + storta * 5.0, g.y * 5.0 + caso * 9.0)), fascio = rum(vec2(g.x * 27.0, g.y * 2.2 + caso * 7.0));
		c = mix(paglia, paglia_scura, clamp(a + 0.5 * (fascio - 0.5), 0.0, 1.0)) * (0.62 + 0.62 * mix(0.5, filo, nitida.y)) * (0.80 + 0.35 * grande) * (0.9 + 0.2 * caso);
		alta = filo + fascio * 0.5; ruvida = 0.95; fondo = vec3(0.42, 0.32, 0.30);
	} else if (m == 10) {
		float u = abs(g.x), b = (g.y - u * 1.15) * fitte * 0.7 + caso * 50.0, f = fract(b), sfuma = (1.0 - smoothstep(0.20, 0.62, fwidth(g.y - u * 1.15) * fitte * 0.7)) * (penna ? 1.0 : 0.0);
		float ossido = clamp(a + 0.9 * (media - 0.62) + smoothstep(0.7, 0.3, pieghe) * 0.5, 0.0, 1.0);
		c = mix(rame * (0.78 + 0.34 * grande), verderame * (0.7 + 0.5 * media), ossido * 0.75) * (1.0 - 0.38 * smoothstep(0.16, 0.0, min(f, 1.0 - f)) * sfuma);
		met = 0.40 * (1.0 - ossido); ruvida = mix(0.32, 0.80, ossido); lucido = 0.5; fondo = vec3(0.40, 0.26, 0.28);
	} else if (m == 11) {
		c = mix(mix(foglia, foglia_chiara, clamp(a * 1.6 + 0.4 * (caso - 0.5), 0.0, 1.0)), foglia_accesa * (0.7 + 0.6 * caso), smoothstep(0.48, 0.78, a + 0.35 * (caso - 0.5))) * (0.72 + 0.40 * media) * (0.85 + 0.30 * grande); c = mix(c, c * 1.25, smoothstep(0.012 + px, 0.004, abs(g.x)) * 0.5); ruvida = 0.72; fondo = vec3(0.30, 0.42, 0.38);
	} else if (m == 12) {
		// il guscio: macchie come sulle uova vere, fitte verso il fondo
		vec2 ma = celle(piano(q, n) * 14.0 + media * 1.2); float macchia = step(0.52, ma.y) * smoothstep(0.10, 0.24, ma.x);
		bool guscio = a > 0.95, tuorlo = a > 0.86 && !guscio;                 // l'uovo delle lanterne: il guscio a pezzi, e quel che c'è dentro
		c = mix(uovo, uovo_chiaro, guscio ? 0.05 + 0.25 * spigolo : a) * (0.84 + 0.24 * grande) * (0.94 + 0.12 * fine); c = mix(c, c * vec3(0.42, 0.30, 0.32), macchia * 0.72);
		ruvida = 0.48; lucido = 0.4; alta = fine * 0.3; fondo = vec3(0.50, 0.30, 0.34);
		if (a > 0.66 && a < 0.80) { c = mix(vec3(0.60, 0.30, 0.095), vec3(0.86, 0.66, 0.38), smoothstep(0.725, 0.695, a)) * (0.70 + 0.55 * media) * (0.85 + 0.35 * grande) * mix(0.72, 1.0, smoothstep(-0.2, 0.5, n.y)); ruvida = 0.62; fondo = vec3(0.42, 0.25, 0.20); }
		if (guscio || tuorlo) {
			// l'ombra del pulcino, vista da ogni parte: dorme col capo sotto l'ala e respira; se si sveglia alza il capo, si volta di qua e di là e batte col becco
			vec3 verso_chi = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; vec2 destra = normalize(vec2(verso_chi.z, -verso_chi.x) + 1e-4);
			float su = ps.y - alto_uovo, giro = sin(TIME * 1.1 + seme) * smoothstep(0.2, 0.9, desto), lato = giro >= 0.0 ? 1.0 : -1.0;
			vec2 p = vec2(dot(ps.xz, destra), su); float batte = desto * max(0.0, sin(TIME * 11.0)) * step(0.55, sin(TIME * 1.7 + seme));
			vec2 capo = mix(vec2(0.075, -0.02 + 0.006 * sin(TIME * 1.4)), vec2(0.055 * giro + 0.030 * batte * lato, 0.115), smoothstep(0.1, 0.7, desto));
			float d = min(cerchio(p, vec2(0.0, -0.075), vec2(0.135, 0.150 + 0.004 * sin(TIME * 1.4))), cerchio(p, capo, vec2(0.072, 0.068)));
			d = min(d, stecca(p, capo + vec2(0.05 * lato, 0.0), capo + vec2((0.115 + 0.012 * batte) * lato, -0.012), 0.012 + 0.010 * (1.0 - smoothstep(0.05, 0.11, abs(p.x - capo.x)))));
			float ombra = smoothstep(0.020, -0.030, d), vivo = 0.86 + 0.14 * sin(TIME * (1.6 + 7.0 * desto) + seme) * sin(TIME * 2.9 + seme * 2.0);
			if (tuorlo) { c = mix(brace, fiamma, 0.7) * 0.6; luce_sua = mix(brace, fiamma, 0.62) * forza_luce * vivo * (1.35 + 0.9 * desto) * (1.0 - 0.72 * ombra); segno_spigolo = 0.0; }
			else luce_sua = mix(brace, uovo_chiaro * vec3(1.0, 0.62, 0.34), 0.35) * (0.40 + 0.30 * desto) * vivo * (1.0 - 0.80 * ombra) * (1.0 - 0.6 * macchia);
		}
	} else if (m == 14) {
		// la carta delle finestre: fibre lunghe, più chiara dov'è vicino il lume; di notte ci passa dietro qualcuno
		float fili = rum(vec2(g.x * 16.0 + 3.0 * rum(g * 3.0), g.y * 5.0)), alone = exp(-dot(g - vec2(0.0, -0.10), g - vec2(0.0, -0.10)) * 1.1);
		c = carta * (0.78 + 0.18 * fili) * (0.86 + 0.20 * media) * 0.92;
		float n_ = smoothstep(0.2, 0.7, notte), chi = n_ > 0.01 ? sagoma(g, caso) : 0.0; c *= mix(1.0, 0.16, n_);
		// nelle copie leggere la grata è dipinta: `a` dice quanto è larga la finestra
		float grata = a > 0.05 ? smoothstep(0.018 + 0.6 * max(px, py), max(0.0, 0.018 - 0.6 * max(px, py)), min(abs(abs(g.x) - a / 3.0), abs(abs(g.y) - a / 3.0))) * min(1.0, 0.045 / max(px, py)) : 0.0;
		c = mix(c, arso * 0.7, grata * 0.9);
		luce_sua = carta * vec3(1.0, 0.66, 0.36) * (0.34 + 0.62 * alone + 0.16 * (fili - 0.5)) * (0.94 + 0.06 * sin(TIME * 3.1 + caso * 30.0) * sin(TIME * 7.3 + caso * 11.0)) * forza_luce * 0.70 * (1.0 - 0.92 * chi) * (1.0 - 0.88 * grata); segno_spigolo = 0.0; ruvida = 0.95; fondo = vec3(0.7, 0.6, 0.5);
	} else {
		float rug = smoothstep(0.50, 0.78, media + 0.45 * (1.0 - pieghe) + a * 0.5 + 0.25 * (fine - 0.5) - 0.20 * spigolo);
		c = mix(ferro * (0.80 + 0.45 * grande), vec3(0.135, 0.060, 0.034) * (0.7 + 0.7 * fine), rug * 0.85); met = 0.45 * (1.0 - rug); ruvida = mix(0.42, 0.92, rug); lucido = 0.45; alta = fine * 0.4 + media * 0.2;
	}

	// spigoli consumati, pieghe piene di sporco (mai nere: di notte la casa diventava una sagoma)
	c = mix(c, c * 1.36 + 0.028, smoothstep(0.40, 0.95, spigolo) * (0.35 + 0.65 * media) * segno_spigolo);
	c *= mix(fondo, vec3(1.0), smoothstep(0.08, 0.80, pieghe));
	float fiocca = 0.0;
	if (neve > 0.0 && m != 7 && m != 14) {
		fiocca = smoothstep(0.30, 0.58, n.y + 0.34 * (media - 0.5)) * neve * smoothstep(0.35, 0.7, pieghe);
		c = mix(c, vec3(0.80, 0.86, 0.95) * (0.90 + 0.12 * media), fiocca);
	}
	float acqua = bagnato * (1.0 - fiocca) * smoothstep(0.35, 0.8, pieghe);
	ALBEDO = c * (1.0 - 0.28 * acqua);
	ROUGHNESS = mix(ruvida, min(ruvida, 0.40), acqua * 0.7);
	METALLIC = met * (1.0 - fiocca);
	SPECULAR = lucido;
	NORMAL = rilievo(NORMAL, VERTEX, alta, forza_rilievo * (0.25 + 0.75 * vicino));
	// la luce dei lumi di casa: sta scritta nei punti, di notte si accende e respira appena
	float n_ = smoothstep(0.2, 0.7, notte), trema = 0.94 + 0.06 * sin(TIME * 2.3 + seme) * sin(TIME * 5.1 + seme * 2.0);
	vec3 toccata = mix(c, vec3(dot(c, vec3(0.34, 0.48, 0.18))) * vec3(1.16, 1.0, 0.84), 0.38) + 0.014;
	vec3 lume = ((m == 7 || m == 14) ? 0.10 : 1.0) * toccata * lume_colore * (UV2.x * UV2.x * 0.55 + UV2.x * 0.45) * lume_forza * mix(lume_giorno, trema, n_);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	vec3 cielo_su_scuro = vec3(0.030, 0.042, 0.085) * notte * (0.25 + 0.75 * pieghe) * (0.55 + 0.45 * n.y) * (0.6 + 0.8 * alta) * ((m == 0 || m == 8 || m == 15) ? 1.0 : 0.35);
	EMISSION = lume + cielo_su_scuro + luce_sua * mix(luce_giorno, 1.0, n_) + vec3(0.30, 0.40, 0.85) * bordo * notte * 0.14 * (0.3 + 0.7 * pieghe) * (0.45 + 0.55 * clamp(n.y + 0.5, 0.0, 1.0));
}

shader_type spatial;
// L'Approdo delle Nebbie (tools/effetti/villaggio_drago.py): tutte le materie del villaggio in uno shader solo, così il corpo del drago con quel che gli è cresciuto addosso, o una casa intera,
// è un disegno. Gli attrezzi e il modo di scrivere nei punti sono quelli dei villaggi scolpiti (borgo.gdshader): COLOR.a = la materia (sedicesimi), COLOR.g = `a`, il numero di quella materia,
// COLOR.r = quanta luce arriva nelle pieghe, COLOR.b = quanto è spigolo; UV = la venatura, in metri; UV2.x = la luce dei lumi, calcolata allo scalpello con le sue ombre; UV2.y = un numero a caso
// del pezzo. Di suo ha la giada (scaglie, pelle, pancia, corna e spine), le tegole a scaglia, il gesso bianco delle onde, le perle, e il respiro del drago.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

group_uniforms giada;
uniform vec3 giada : source_color = vec3(0.205, 0.545, 0.435);           // 13: la giada delle scaglie…
uniform vec3 giada_fonda : source_color = vec3(0.120, 0.395, 0.345);     //     …quella fonda, quasi blu…
uniform vec3 giada_mare : source_color = vec3(0.175, 0.500, 0.485);      //     …quella color d'acqua…
uniform vec3 giada_chiara : source_color = vec3(0.500, 0.765, 0.610);    //     …e le nuvole chiare che ci corrono dentro
uniform vec3 giada_orlo : source_color = vec3(0.700, 0.875, 0.710);      //     gli orli, consumati dal vento
uniform vec3 ventre : source_color = vec3(0.800, 0.815, 0.640);          //     la pancia
uniform vec3 ventre_scuro : source_color = vec3(0.335, 0.510, 0.430);
uniform vec3 avorio : source_color = vec3(0.825, 0.745, 0.545);          //     corna, artigli, denti: le punte…
uniform vec3 avorio_scuro : source_color = vec3(0.330, 0.300, 0.245);    //     …e le radici
uniform vec3 spuma : source_color = vec3(0.880, 0.915, 0.840);           //     la criniera: spuma di mare diventata pietra…
uniform vec3 spuma_scura : source_color = vec3(0.260, 0.560, 0.520);     //     …e il suo fondo
uniform vec3 muschio_1 : source_color = vec3(0.235, 0.330, 0.095);
uniform vec3 muschio_2 : source_color = vec3(0.470, 0.525, 0.170);
uniform float muschio = 1.0;
uniform vec2 centro = vec2(0.0);         // il mezzo del villaggio nel mondo (x, z): il respiro gli gira attorno
uniform float respiro = 1.0;             // quanto si sollevano le scaglie (uno = sei centimetri)
uniform vec3 filo_luce : source_color = vec3(0.350, 1.000, 0.780);       // la luce che di notte filtra da sotto le scaglie, e segue il respiro
uniform float filo_forza = 1.0;
uniform float giada_notte = 0.55;         // quanta luce del cielo tiene la giada nel lato in ombra (sennò di notte è una sagoma nera)
group_uniforms legno;
uniform vec3 legno : source_color = vec3(0.475, 0.350, 0.235);           // 0: pali, travi, remi
uniform vec3 legno_grigio : source_color = vec3(0.640, 0.590, 0.500);    //    il legno che è stato in acqua (numero a caso alto)
uniform vec3 arso : source_color = vec3(0.190, 0.170, 0.165);
uniform vec3 tavola : source_color = vec3(0.755, 0.605, 0.410);          // 1: fasciame, assi, mobili
uniform vec3 tavola_vecchia : source_color = vec3(0.385, 0.315, 0.250);
uniform vec3 testa_segata : source_color = vec3(0.690, 0.545, 0.375);
uniform vec3 testa_vecchia : source_color = vec3(0.455, 0.370, 0.285);
group_uniforms terra;
uniform vec3 gesso : source_color = vec3(0.885, 0.900, 0.850);           // 2: il gesso bianco: la spuma delle onde sui tetti (`a` = quanto è in fondo all'onda)
uniform vec3 gesso_acqua : source_color = vec3(0.420, 0.680, 0.650);
uniform vec3 pietra : source_color = vec3(0.560, 0.600, 0.585);          // 5: la pietra del molo
uniform vec3 pietra_scura : source_color = vec3(0.285, 0.350, 0.360);
uniform vec3 selce_0 : source_color = vec3(0.780, 0.800, 0.755);         //    il selciato: ciottoli di fiume (`tono` in borgo.py): bianchi, per le ricciole delle onde…
uniform vec3 selce_1 : source_color = vec3(0.372, 0.500, 0.468);         //    …e poi i colori di quelli dipinti (approdo_terra.gdshaderinc): la scia dell'onda…
uniform vec3 selce_2 : source_color = vec3(0.250, 0.392, 0.396);         //    …il fianco…
uniform vec3 selce_3 : source_color = vec3(0.165, 0.268, 0.298);         //    …la conca…
uniform vec3 selce_4 : source_color = vec3(0.480, 0.400, 0.325);         //    …e quelli di un altro fiume
uniform vec3 strada : source_color = vec3(0.585, 0.505, 0.385);          //    la terra della strada, che sale sulle ultime pietre
uniform vec3 giunto : source_color = vec3(0.270, 0.285, 0.235);
group_uniforms coccio;
uniform vec3 coccio_alto : source_color = vec3(0.060, 0.265, 0.290);     // 3: le tegole a scaglia: dal colmo (petrolio)…
uniform vec3 coccio_mezzo : source_color = vec3(0.125, 0.495, 0.465);    //    …al verde acqua…
uniform vec3 coccio_orlo : source_color = vec3(0.660, 0.865, 0.770);     //    …alla spuma
uniform vec3 coccio1_alto : source_color = vec3(0.070, 0.215, 0.330);    //    secondo smalto: il blu del fiume
uniform vec3 coccio1_mezzo : source_color = vec3(0.130, 0.410, 0.540);
uniform vec3 coccio1_orlo : source_color = vec3(0.650, 0.840, 0.860);
uniform vec3 coccio2_alto : source_color = vec3(0.115, 0.290, 0.215);    //    terzo: il verde delle canne
uniform vec3 coccio2_mezzo : source_color = vec3(0.260, 0.520, 0.360);
uniform vec3 coccio2_orlo : source_color = vec3(0.780, 0.870, 0.640);
instance uniform float tinta = 0.0;     // quale dei tre (0, 1, 2): lo dice ogni casa
instance uniform float dondola = 0.0;   // un filo teso: dondola attorno alla retta fra i due capi (l'asse x della forma)
instance uniform float perla_da = 1000.0;   // da che altezza in su (metri dal piede) i lumi scritti nei punti sono di perla e non di fiamma: la cima del faro
instance uniform float desta = 0.0;     // l'occhio del drago: 0 dorme, 1 guarda (script/drago_dorme.gd)…
instance uniform vec2 guarda = vec2(0.0);   // …e dove (raggi d'occhio)
uniform vec3 verde : source_color = vec3(0.250, 0.330, 0.130);
group_uniforms metalli;
uniform vec3 oro : source_color = vec3(0.720, 0.515, 0.250);             // 4: bronzo lucido, dove le mani lo toccano
uniform vec3 oro_scuro : source_color = vec3(0.270, 0.260, 0.180);
uniform vec3 rame : source_color = vec3(0.640, 0.420, 0.220);            // 10: il bronzo dei baffi e delle campane
uniform vec3 verderame : source_color = vec3(0.270, 0.560, 0.490);
uniform vec3 ferro : source_color = vec3(0.235, 0.250, 0.265);           // 15
group_uniforms stoffe;
uniform vec3 stoffa_0 : source_color = vec3(0.885, 0.850, 0.735);        // 6: cinque stoffe, `a` a quarti: la tela delle vele…
uniform vec3 stoffa_1 : source_color = vec3(0.300, 0.680, 0.620);        //    …acquamarina…
uniform vec3 stoffa_2 : source_color = vec3(0.120, 0.330, 0.440);        //    …petrolio…
uniform vec3 stoffa_3 : source_color = vec3(0.850, 0.420, 0.300);        //    …corallo, poco…
uniform vec3 stoffa_4 : source_color = vec3(0.560, 0.600, 0.560);        //    …lino grigio
uniform vec3 paglia : source_color = vec3(0.690, 0.580, 0.385);          // 9: gomene, reti, stuoie
uniform vec3 paglia_scura : source_color = vec3(0.355, 0.290, 0.195);
group_uniforms vive;
uniform vec3 foglia : source_color = vec3(0.185, 0.380, 0.130);          // 11: felci, muschio, ninfee, salice
uniform vec3 foglia_chiara : source_color = vec3(0.530, 0.660, 0.230);
uniform vec3 alga_1 : source_color = vec3(0.150, 0.180, 0.110);           //     le alghe appese alla casa della maga: la costa…
uniform vec3 alga_2 : source_color = vec3(0.395, 0.425, 0.190);           //     …gli orli…
uniform vec3 alga_secca : source_color = vec3(0.330, 0.225, 0.130);       //     …e il fondo che si è già seccato
uniform vec3 perla : source_color = vec3(0.900, 0.925, 0.900);           // 12
uniform vec3 perla_acqua : source_color = vec3(0.520, 0.870, 0.840);
uniform vec3 perla_rosa : source_color = vec3(0.950, 0.780, 0.820);
uniform vec3 carbone : source_color = vec3(0.120, 0.120, 0.128);         // 8
group_uniforms luci;
uniform vec3 brace : source_color = vec3(1.0, 0.380, 0.110);             // 7 e 8: la fiamma nei lumi di carta…
uniform vec3 fiamma : source_color = vec3(1.0, 0.790, 0.450);
uniform vec3 carta : source_color = vec3(1.0, 0.840, 0.580);             // 14: la carta degli oblò
uniform float forza_luce = 1.05;           // oltre, la passata finale sbianca tutto
uniform float luce_giorno = 0.55;
uniform vec3 lume_colore : source_color = vec3(1.0, 0.740, 0.460);       // la luce dei lumi di casa sulle cose
uniform vec3 lume_perla : source_color = vec3(0.620, 0.960, 0.900);        //    …e quella delle perle
uniform float lume_forza = 3.0;
uniform float lume_giorno = 0.08;
group_uniforms;
uniform float neve = 0.0;
global uniform float notte;
global uniform float bagnato;

// La venatura nel file sta in sedici bit (borgo.py, VENA): qui torna in metri
vec2 venatura(vec2 uv) { return uv * 64.0 - 12.0; }

// Di notte il terreno è ridipinto di blu e viola (terreno.gdshader): quel che ci sta dentro lo segue
vec3 di_notte(vec3 c) { return mix(dot(c, vec3(0.34, 0.48, 0.18)) * vec3(0.98, 0.98, 1.84), c * vec3(0.90, 0.98, 1.95), 0.32); }

// Il muschio, in basso e sul dorso delle cose (legno, gesso): sale da terra a chiazze
float in_basso(float su, float dorso, float macchie) { return smoothstep(0.66, 0.90, macchie + 0.30 * dorso + 0.28 * smoothstep(0.7, 0.0, su) - 0.34 * smoothstep(0.5, 2.2, su)); }

// Il respiro: due onde opposte girano attorno al villaggio, un giro in venti secondi. 1 dove le scaglie sono sollevate
float onda_respiro(vec2 dove) {
	float g = atan(dove.x - centro.x, dove.y - centro.y) / 6.28318 + TIME / 20.0;
	return smoothstep(0.62, 1.0, abs(fract(g * 2.0) - 0.5) * 2.0);
}

varying vec3 ps;          // metri dal piede della forma, con gli assi del mondo
varying vec3 nm;
varying float seme;
varying float gonfio;     // quanto è sollevato qui il fianco del drago

void vertex() {
	int m = int(COLOR.a * 15.0 + 0.5); vec2 v = venatura(UV); vec3 mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gonfio = 0.0;
	if (m == 13) {
		gonfio = onda_respiro(mondo.xz);
		if (v.y < 7.0) {
			// ogni scaglia gira sulla sua radice: la punta si scosta di qualche dito, dalla parte in cui guarda (`a`: da che parte del corpo sta, in giri; mezzo = la schiena)
			float an = (COLOR.g - 0.5) * 6.28318; vec2 dentro = normalize(centro - mondo.xz + 1e-4); vec3 via = vec3(sin(an) * dentro.x, cos(an), sin(an) * dentro.y);
			VERTEX += (via * mat3(MODEL_MATRIX)) * (0.060 * respiro * gonfio * clamp(v.y, 0.0, 1.0));
		}
	}
	if (m == 11) {
		float onda = sin(TIME * 1.3 + VERTEX.x * 1.9 + VERTEX.y * 1.1) + 0.6 * sin(TIME * 2.9 + VERTEX.x * 5.0 + UV2.y * 6.3);      // le foglie si muovono piano
		VERTEX += vec3(0.5, 0.15, 0.4) * onda * 0.011 * COLOR.b;
	}
	if (m == 6 || m == 4 || m == 11) {
		// la stoffa appesa libera (nastri, bandierine, vele): la venatura parte da trenta, e quel che avanza è quanto è lontana da dove è legata
		float d = v.y - 30.0;
		if (d > 0.0) {
			float w = TIME * 1.35 + UV2.y * 40.0 + MODEL_MATRIX[3].x, soffia = 0.55 + 0.45 * sin(TIME * 0.31 + UV2.y * 4.0 + MODEL_MATRIX[3].z * 0.2);
			VERTEX += vec3(0.17 * sin(w - d * 2.4), 0.10 * d * soffia, 0.20 * sin(w * 0.81 + 1.7 - d * 2.0)) * d * soffia;
		}
	}
	if (m == 14 && v.y > 9.0) {
		// i pesci di carta nuotano nell'aria: un colpo di coda che nasce dal muso e cresce (la forma è distesa lungo x)
		float s = v.y - 10.0, fa = TIME * 2.3 + fract(dot(MODEL_MATRIX[3].xz, vec2(0.371, 0.517))) * 40.0, d = 0.030 + 0.30 * s * s, w = fa - s * 5.2;
		VERTEX.z += d * sin(w); float pend = 0.60 * s * sin(w) - d * 5.2 * cos(w); NORMAL = normalize(vec3(NORMAL.x + NORMAL.z * pend, NORMAL.y, NORMAL.z));
	}
	// chi sta in una MultiMesh porta con sé quattro numeri (`Villaggio.sciame`): x = luce dei lumi in più, y = quanto sta in alto il filo a cui è appeso (nelle sue misure)
	UV2.x = clamp(UV2.x + INSTANCE_CUSTOM.x, 0.0, 1.0);
	if (dondola > 0.0) {
		// il filo e i lumi appesi sono forme diverse: vanno insieme perché contano il tempo dal posto nel mondo, di traverso e per il lungo del filo
		vec3 lungo_ = normalize(MODEL_MATRIX[0].xyz), traverso = normalize(MODEL_MATRIX[2].xyz); float perno = INSTANCE_CUSTOM.y, dove = dot(MODEL_MATRIX[3].xyz, lungo_) + (perno > 0.0 ? 0.0 : VERTEX.x * length(MODEL_MATRIX[0].xyz));
		float w = dondola * (0.085 * sin(TIME * 0.83 + dot(MODEL_MATRIX[3].xyz, traverso)) + 0.045 * sin(TIME * 1.6 + dove * 0.8)), cw = cos(w), sw = sin(w), y = VERTEX.y - perno;
		VERTEX.yz = vec2(cw * y - sw * VERTEX.z + perno, sw * y + cw * VERTEX.z); NORMAL.yz = vec2(cw * NORMAL.y - sw * NORMAL.z, sw * NORMAL.y + cw * NORMAL.z);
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
// Le scagliette della pelle: file sfalsate, ognuna copre la radice di quella dopo (verso la coda, y che cresce). x = quanto è alta lì, y = un numero a caso, z = quanto è orlo
vec3 squamette(vec2 p) {
	for (int k = 2; k >= 0; k--) {
		float fila = floor(p.y) - float(k), x = p.x - 0.5 * mod(fila, 2.0), cx = floor(x) + 0.5; vec2 d = vec2((x - cx) * 1.02, (p.y - fila - 0.62) * 0.60); float r = length(d);
		if (r < 0.60) return vec3((1.0 - smoothstep(0.30, 0.60, r)) * 0.6 + 0.4 * (p.y - fila) * 0.5, h21(vec2(cx, fila) + 0.37), smoothstep(0.44, 0.58, r));
	}
	return vec3(0.0, 0.5, 1.0);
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
	} else if (m == 2 && g.y > 40.0) {
		// acqua ferma in una conchiglia: scura, liscia, appena mossa; di notte ci si vede dentro la perla
		vec3 su_ = normalize(vec3(0.050 * (rum(g * 9.0 + TIME * 0.35) - 0.5), 1.0, 0.050 * (rum(g.yx * 8.0 - TIME * 0.30) - 0.5))), da_ = normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz - ps), rf = reflect(-da_, su_), verso_ = mat3(MODEL_MATRIX) * vec3(0.0, 0.785, -0.080) - ps; float l_ = max(dot(verso_, rf), 0.0), d_ = length(verso_ - rf * l_);
		c = mix(vec3(0.035, 0.120, 0.115), vec3(0.110, 0.270, 0.240), smoothstep(0.55, 0.95, pieghe) * (0.7 + 0.6 * media)); luce_sua = lume_perla * (smoothstep(0.175, 0.140, d_) * 0.85 + 0.20 * exp(-d_ * 6.0)) * forza_luce * smoothstep(0.2, 0.7, notte);
		alta = rum(g * 9.0 + TIME * 0.35) + 0.5 * rum(g.yx * 21.0 - TIME * 0.5); forza_rilievo = 0.004; ruvida = 0.05; lucido = 0.75; segno_spigolo = 0.0; fondo = vec3(0.75);
	} else if (m == 2) {
		// il gesso: spuma di mare spalmata a mano, bianca sulle creste e color d'acqua in fondo alle onde; le strisciate seguono la venatura
		float mani = rum3(q * vec3(5.0, 8.0, 5.0) + 11.0), dita = rum(vec2(g.x * 26.0 + 2.0 * storta, g.y * 2.2 + caso * 7.0));
		c = mix(gesso, gesso_acqua, clamp(a * 1.05 + 0.55 * smoothstep(0.80, 0.35, pieghe) + 0.25 * (grande - 0.5), 0.0, 1.0)) * (0.84 + 0.22 * mani) * (0.90 + 0.20 * mix(0.5, dita, vicino)) * (0.95 + 0.10 * fine);
		vec2 cr = celle(piano(q, n) * 3.1 + media * 0.7); float larga = max(0.055, length(dFdx(ps)) * 5.0), dove = smoothstep(0.46, 0.66, rum3(q * 0.9 + 31.0)), crepa = smoothstep(larga, 0.0, cr.x) * dove * (0.055 / larga);
		c *= 1.0 - 0.42 * crepa;
		float cola = smoothstep(0.52, 0.80, rum(vec2(dot(q.xz, vec2(1.0, 0.83)) * 6.5 + 0.35 * media, q.y * 0.50))) * smoothstep(0.30, 0.70, rum3(q * vec3(0.9, 0.5, 0.9) + 41.0)) * (1.0 - abs(n.y));
		c *= mix(vec3(1.0), vec3(0.62, 0.72, 0.66), cola * 0.75);
		float verdi = in_basso(ps.y, n.y, media * 0.6 + grande * 0.5 - 0.06) * muschio; c = mix(c, muschio_1 * (0.70 + 0.85 * fine) * (0.80 + 0.40 * grande), verdi * 0.55);
		alta = mani * 0.7 + dita * 0.5 * vicino + fine * 0.15 - crepa * 1.1; forza_rilievo = 0.020; fondo = vec3(0.34, 0.50, 0.52); ruvida = 0.90;
	} else if (m == 3) {
		// le tegole a scaglia, smaltate: di traverso da -1 a 1, per il lungo da 0 (sotto la tegola di sopra) a 1; oltre i due metri di `x` è lo spessore. `a`: dal colmo (0) alla spuma della gronda (1)
		bool taglio = g.x > 2.0; float t = clamp(g.y, 0.0, 1.0), x = clamp(g.x, -1.0, 1.0), tono = fract(caso * 7.0);
		vec3 s0 = tinta < 0.5 ? coccio_alto : (tinta < 1.5 ? coccio1_alto : coccio2_alto), s1 = tinta < 0.5 ? coccio_mezzo : (tinta < 1.5 ? coccio1_mezzo : coccio2_mezzo), s2 = tinta < 0.5 ? coccio_orlo : (tinta < 1.5 ? coccio1_orlo : coccio2_orlo);
		vec3 smalto = a < 0.5 ? mix(s0, s1, smoothstep(0.0, 1.0, a * 2.0)) : mix(s1, s2, smoothstep(0.0, 1.0, a * 2.0 - 1.0)), cruda = vec3(0.310, 0.232, 0.178) * (0.66 + 0.44 * media) * (0.86 + 0.28 * fine);
		// lo smalto cola: denso e scuro in alto, sottile e chiaro sulla costa e all'orlo; mai uguale da una tegola all'altra
		float denso = rum(vec2(x * 5.0 + caso * 20.0, t * 1.6 + caso * 3.0)), gocce = smoothstep(0.62, 0.80, t + 0.24 * (rum(vec2(x * 7.0 + caso * 30.0, 3.0)) - 0.5));
		smalto *= mix(vec3(0.62, 0.70, 0.78), vec3(1.26, 1.20, 1.08), tono) * (0.78 + 0.36 * grande) * (0.76 + 0.44 * denso);
		smalto = mix(smalto, mix(smalto, s2, 0.55) * 1.02, gocce * 0.55 + 0.35 * smoothstep(0.22, 0.0, abs(x)) * (1.0 - t));
		vec2 cv = celle(vec2(x * 2.6, t * 5.0) + caso * 17.0); smalto *= 1.0 - 0.20 * smoothstep(max(0.05, px * 6.0), 0.0, cv.x) * (1.0 - smoothstep(0.10, 0.35, px * 2.6));
		float saltato = smoothstep(0.800, 0.835, 0.42 * spigolo + 0.44 * rum(vec2(x * 3.4, t * 4.0) + caso * 31.0) + 0.26 * rum(vec2(x * 11.0, t * 13.0) + caso * 11.0) + 0.20 * (media - 0.5) - 0.10 * tono);
		c = mix(smalto, cruda, taglio ? 0.65 : saltato);
		float mu_n = smoothstep(0.54, 0.70, fbm3(q * 1.7 + 21.0) + 0.16 * (1.0 - pieghe) + 0.12 * smoothstep(0.55, 0.15, t)) * smoothstep(0.1, 0.5, n.y) * muschio;
		c = mix(c, mix(muschio_1, muschio_2, fine) * (0.8 + 0.4 * grande), mu_n * 0.80);
		ruvida = mix(mix(0.26, 0.48, denso), 0.90, max(max(taglio ? 0.7 : 0.0, saltato), mu_n)); lucido = 0.5; alta = 0.55 * denso - saltato * 0.8 + mu_n * 0.8 * fine; forza_rilievo = 0.012; fondo = vec3(0.24, 0.36, 0.46);
	} else if (m == 13) {
		vec3 q0 = mondo;                                                             // (nuvole e muschio prendono il posto nel mondo: fra due spire non si vede il taglio)
		float nube = fbm3(q0 * vec3(0.55, 0.8, 0.55) + 3.0), chiazza = fbm3(q0 * 1.45 + 21.0), tono = fract(caso * 7.0), mu = 0.0;
		vec3 verde_qui = mix(muschio_1, muschio_2, smoothstep(0.25, 0.85, fine * 0.6 + 0.5 * media)) * (0.72 + 0.50 * grande);
		if (g.y < 7.0) {
			// una scaglia: x di traverso (-1…1), t dalla radice alla punta. Gli anelli della crescita, i raggi, la costa; l'orlo consumato chiaro
			float x = g.x, t = clamp(g.y, 0.0, 1.0), r = length(vec2(x, (t - 0.22) * 1.30)), gg = atan(x, t + 0.12);
			c = mix(tono < 0.36 ? giada_fonda : (tono < 0.72 ? giada : giada_mare), giada, 0.25) * (0.78 + 0.44 * fract(caso * 23.0));
			c = mix(c, giada_chiara * (0.75 + 0.35 * media), smoothstep(0.50, 0.74, nube + 0.16 * (media - 0.5) + 0.10 * (fract(caso * 31.0) - 0.5)) * 0.62);
			float fitti = r * 11.0 + 0.9 * (rum(vec2(gg * 3.0, r * 3.0) + caso * 9.0) - 0.5) + caso * 5.0, fa = fwidth(fitti), an_ = abs(fract(fitti) - 0.5) * 2.0, leggi = 1.0 - smoothstep(0.35, 0.9, fa), anello = smoothstep(0.55, 1.0, an_) * leggi;
			float raggi = rum(vec2(gg * 15.0 + caso * 21.0, r * 1.7)), costa = smoothstep(0.16, 0.0, abs(x)) * smoothstep(1.05, 0.55, t);
			c *= (1.0 - 0.17 * anello) * (0.86 + 0.28 * raggi) * (0.90 + 0.20 * media) * (0.95 + 0.10 * fine); c = mix(c, c * 1.22 + 0.010, costa * 0.7);
			float orlo = smoothstep(0.30, 0.95, spigolo + 0.34 * (rum(vec2(gg * 9.0, caso * 40.0)) - 0.5) + 0.14 * (fine - 0.5));
			c = mix(c, giada_orlo * (0.72 + 0.36 * media), orlo * 0.60);
			// una scheggiatura qua e là: dentro la giada è chiara e opaca
			float scheggia = smoothstep(0.70, 0.74, 0.50 * spigolo + 0.42 * rum(vec2(gg * 6.0 + caso * 17.0, r * 4.0)) + 0.18 * fine); c = mix(c, giada_orlo * vec3(0.92, 0.96, 0.90) * (0.55 + 0.45 * fine), scheggia * 0.8);
			float copre = 0.08 + 0.34 * pow(min(abs(x) / 0.86, 1.0), 1.6), sotto = exp(-max(t - copre, 0.0) * 19.0);                         // dove finisce la scaglia di sopra
			mu = smoothstep(0.50, 0.66, chiazza + 0.34 * n.y - 0.16 + 0.16 * sotto + 0.10 * (fine - 0.5) - 0.12 * orlo) * smoothstep(-0.25, 0.30, n.y + 0.55 * smoothstep(1.3, 0.1, ps.y));
			alta = 0.50 * raggi - 0.55 * anello + 0.45 * costa - 0.9 * scheggia + 0.25 * media + 0.12 * fine; forza_rilievo = 0.014; ruvida = mix(0.42 + 0.24 * media, 0.72, max(orlo * 0.5, scheggia)); lucido = 0.45;
			luce_sua = filo_luce * filo_forza * sotto * (0.05 + 0.46 * gonfio) * smoothstep(0.35, 0.75, notte) * (1.0 - 0.75 * mu);
		} else if (g.y < 23.5) {
			// la pelle della testa: scagliette fitte dove `a` sale, liscia sulle labbra, le palpebre e il naso
			vec2 p = vec2(g.x, g.y - 15.0) * vec2(8.5, 9.5) + 0.35 * vec2(media - 0.5, grande - 0.5); float fp = max(fwidth(p.x), fwidth(p.y)), leggi = 1.0 - smoothstep(0.35, 1.1, fp); vec3 sq = squamette(p);
			c = mix(giada, giada_fonda, 0.16 + 0.40 * (sq.y - 0.5) * a) * (0.84 + 0.30 * media) * (0.94 + 0.12 * fine); c = mix(c, giada_mare, 0.40 * smoothstep(0.45, 0.70, rum3(q0 * 0.9 + 7.0)));
			c = mix(c, giada_chiara * (0.80 + 0.3 * media), clamp(smoothstep(0.46, 0.76, nube) * 0.55 + 0.46 * (1.0 - a) * (0.55 + 0.9 * (grande - 0.25)), 0.0, 0.80));
			c *= 1.0 - (0.50 * sq.z - 0.16 * sq.x) * a * leggi; c = mix(c, c * 1.30 + 0.012, (sq.x - 0.4) * a * leggi);
			c = mix(c, giada_fonda * vec3(0.30, 0.40, 0.52), smoothstep(0.78, 0.26, pieghe) * 0.72);                                      // le orbite, sotto lo zigomo, l'attacco delle labbra: petrolio (`_trucco`, allo scalpello)
			float orlo = smoothstep(0.42, 0.98, spigolo + 0.30 * (media - 0.5) + 0.12 * (fine - 0.5)); c = mix(c, giada_orlo * (0.72 + 0.34 * media), orlo * 0.62);
			vec2 cr = celle(piano(q0, n) * 1.1 + media * 0.5); float crepa = smoothstep(max(0.018, length(dFdx(ps)) * 2.0), 0.0, cr.x) * smoothstep(0.58, 0.72, rum3(q0 * 0.8 + 31.0)); c *= 1.0 - 0.55 * crepa;
			mu = smoothstep(0.56, 0.70, chiazza + 0.36 * n.y - 0.22 + 0.14 * (1.0 - pieghe) + 0.10 * (fine - 0.5) - 0.10 * orlo) * smoothstep(0.05, 0.55, n.y);
			alta = (sq.x * 1.1 - sq.z * 0.5) * a * leggi + 0.35 * media + 0.18 * fine - 1.0 * crepa; forza_rilievo = 0.016; ruvida = mix(0.52 + 0.20 * media, 0.70, orlo * 0.6); lucido = 0.38;
		} else if (g.y < 35.5) {
			// la pancia: piastre chiare, striate di traverso, con l'acqua e il verde che salgono dal basso
			float v = clamp(g.y - 29.0, 0.0, 1.0), strie = rum(vec2(v * 17.0 + 1.6 * storta, g.x * 1.1 + caso * 9.0)), larghe_ = rum(vec2(v * 4.0 + caso * 11.0, g.x * 0.8)), bagna = smoothstep(1.35, 0.10, ps.y + 0.9 * (nube - 0.5) + 0.5 * (media - 0.5));
			c = mix(ventre, ventre_scuro, clamp(0.12 + 0.62 * smoothstep(0.55, 0.0, v) + 0.35 * (larghe_ - 0.5) + 0.30 * bagna, 0.0, 1.0)) * (0.84 + 0.26 * strie) * (0.88 + 0.22 * grande) * (0.92 + 0.16 * fract(caso * 9.0));
			c = mix(c, c * vec3(1.10, 1.02, 0.86), smoothstep(0.45, 0.75, rum3(q0 * 0.9 + 9.0)) * 0.7); c = mix(c, vec3(1.0, 1.0, 0.88) * dot(ventre, vec3(0.38)), smoothstep(0.55, 0.95, spigolo + 0.25 * (media - 0.5)) * 0.45);
			mu = smoothstep(0.60, 0.76, chiazza + 0.38 * smoothstep(1.2, 0.0, ps.y) - 0.06 + 0.12 * (fine - 0.5)) * smoothstep(1.7, 0.6, ps.y);
			alta = strie * 0.5 + media * 0.3 + fine * 0.15; forza_rilievo = 0.014; ruvida = 0.62; lucido = 0.35; fondo = vec3(0.24, 0.42, 0.38);
			luce_sua = filo_luce * filo_forza * exp(-v * 24.0) * (0.02 + 0.20 * gonfio) * smoothstep(0.35, 0.75, notte) * (1.0 - 0.7 * mu);
		} else {
			// corna, artigli e denti d'avorio (a = 0), le spine di giada (0,5), la criniera di spuma (1): fibre per il lungo, anelli sulle corna
			float l = g.y - 36.0, vene = rum(vec2(g.x * 9.0 + caso * 21.0, l * 0.9)), fini = rum(vec2(g.x * 27.0 + caso * 5.0, l * 2.3)), punta = smoothstep(0.15, 0.95, spigolo);
			if (a < 0.25) {
				float an_ = abs(fract(l * 6.5 + 0.35 * (vene - 0.5)) - 0.5) * 2.0, leggi = 1.0 - smoothstep(0.25, 0.8, fwidth(l) * 6.5); c = mix(avorio_scuro, avorio, clamp(punta * 0.85 + 0.30 * (vene - 0.5) + 0.12, 0.0, 1.0)) * (0.84 + 0.30 * fini) * (1.0 - 0.24 * smoothstep(0.55, 1.0, an_) * leggi * (1.0 - punta)); ruvida = 0.48; alta = vene * 0.6 + fini * 0.4 - an_ * 0.5 * leggi * (1.0 - punta);
			} else if (a < 0.75) {
				c = mix(mix(giada_fonda, giada, 0.4 + 0.5 * tono), giada_orlo, punta * 0.70) * (0.78 + 0.40 * vene) * (0.88 + 0.24 * fini); c = mix(c, giada_chiara, smoothstep(0.52, 0.74, nube) * 0.4); ruvida = 0.46; alta = vene * 0.9 + fini * 0.4;
			} else {
				float ciocche = rum(vec2(g.x * 4.6 + caso * 17.0, l * 0.75)); c = mix(spuma_scura, spuma, clamp(0.10 + 0.55 * ciocche + 0.62 * punta - 0.75 * smoothstep(0.75, 0.30, pieghe), 0.0, 1.0)) * (0.82 + 0.26 * vene) * (0.90 + 0.20 * fini); ruvida = 0.66; alta = ciocche * 1.2 + vene * 0.7 + fini * 0.4;
			}
			mu = smoothstep(0.62, 0.78, chiazza + 0.32 * n.y - 0.20 + 0.10 * (fine - 0.5) - 0.20 * punta) * smoothstep(0.05, 0.55, n.y); forza_rilievo = 0.016; lucido = 0.42;
		}
		mu *= muschio; c = mix(c, verde_qui, mu * 0.90); luce_sua += c * vec3(0.34, 0.50, 0.66) * giada_notte * smoothstep(0.25, 0.75, notte) * (0.35 + 0.65 * pieghe) * (0.75 + 0.25 * n.y); ruvida = mix(ruvida, 0.95, mu); lucido = mix(lucido, 0.15, mu); alta = mix(alta, 0.6 + 0.9 * fine + 0.5 * media, mu);
		if (g.y < 23.5 || g.y > 35.5) fondo = vec3(0.16, 0.30, 0.34);
		segno_spigolo = 0.0;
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
			// il selciato: cinque pietre (`tono`, borgo.py), di giorno e di notte dello stesso colore di quello dipinto lì attorno. `a` dice quale pietra
			int k = int(a * 5.0); float chiazza = rum3(q * vec3(9.0, 9.0, 8.0) + caso * 7.0);
			c = (k == 0 ? selce_0 : (k == 1 ? selce_1 : (k == 2 ? selce_2 : (k == 3 ? selce_3 : selce_4)))) * mix(vec3(0.76, 0.78, 0.82), vec3(1.16, 1.12, 1.04), fract(caso * 5.0)) * (0.80 + 0.30 * media + 0.14 * chiazza) * (0.95 + 0.10 * fine);
			c *= 1.0 - 0.45 * smoothstep(max(0.020, length(dFdx(ps)) * 3.0), 0.0, cr.x) * smoothstep(0.54, 0.66, rum3(q * 1.3 + 31.0)) * vicino;
			if (g.y > 36.0) {
				// le ultime pietre, in mezzo alla strada: la terra ci sale dagli orli e resta nelle conche; negli angoli, dove non si mette il piede, il muschio
				float sale = 1.05 * (1.0 - pieghe) + 0.62 * (rum3(q * 5.3 + 3.0) - 0.5) + 0.40 * (media - 0.5) + 0.30 * (fine - 0.5);
				c = mix(c, strada * (0.70 + 0.28 * media + 0.26 * fine), smoothstep(0.10, 0.52, sale) * 0.92);
				c = mix(c, mix(muschio_1, muschio_2, fine) * (0.62 + 0.5 * media), smoothstep(0.60, 0.74, rum3(q * 2.3 + 9.0) + 0.30 * (1.0 - pieghe) + 0.2 * (fine - 0.5)) * 0.85);
			}
			c = mix(c, di_notte(c), notte * (1.0 - smoothstep(0.04, 0.35, UV2.x)));             // il terreno di notte è ridipinto di blu; dove arriva il fuoco resta del suo colore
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
			// la terra nei giunti del selciato, con un po' di muschio
			c = giunto * (0.62 + 0.60 * media) * (0.80 + 0.40 * fine); c = mix(c, verde * (0.60 + 0.60 * fine), smoothstep(0.56, 0.68, rum3(q * 0.8 + 19.0) + 0.2 * (media - 0.5)) * (1.0 - a) * 0.75);
			c = mix(c, di_notte(c), notte * (1.0 - smoothstep(0.04, 0.35, UV2.x)));
			luce_sua = vec3(0.0); ruvida = 0.95; alta = fine * 0.5; segno_spigolo = 0.0;
		}
	} else if (m == 9) {
		float filo = rum(vec2(g.x * 95.0 + storta * 5.0, g.y * 5.0 + caso * 9.0)), fascio = rum(vec2(g.x * 27.0, g.y * 2.2 + caso * 7.0));
		c = mix(paglia, paglia_scura, clamp(a + 0.5 * (fascio - 0.5), 0.0, 1.0)) * (0.62 + 0.62 * mix(0.5, filo, nitida.y)) * (0.80 + 0.35 * grande) * (0.9 + 0.2 * caso);
		alta = filo + fascio * 0.5; ruvida = 0.95; fondo = vec3(0.42, 0.32, 0.30);
	} else if (m == 10) {
		float u = abs(g.x), b = (g.y - u * 1.15) * 18.0 + caso * 50.0, f = fract(b), sfuma = (1.0 - smoothstep(0.20, 0.62, fwidth(g.y - u * 1.15) * 18.0)) * (penna ? 1.0 : 0.0);
		float ossido = clamp(a + 0.9 * (media - 0.62) + smoothstep(0.7, 0.3, pieghe) * 0.5, 0.0, 1.0);
		c = mix(rame * (0.78 + 0.34 * grande), verderame * (0.7 + 0.5 * media), ossido * 0.75) * (1.0 - 0.38 * smoothstep(0.16, 0.0, min(f, 1.0 - f)) * sfuma);
		met = 0.40 * (1.0 - ossido); ruvida = mix(0.32, 0.80, ossido); lucido = 0.5; fondo = vec3(0.40, 0.26, 0.28);
	} else if (m == 11) {
		c = mix(foglia, foglia_chiara, clamp(a * 1.25 + 0.4 * (caso - 0.5), 0.0, 1.0)) * (0.72 + 0.40 * media) * (0.85 + 0.30 * grande); c = mix(c, c * 1.25, smoothstep(0.012 + px, 0.004, abs(g.x)) * 0.5); ruvida = 0.72; fondo = vec3(0.30, 0.42, 0.38);
		if (a > 0.97) {
			// le alghe a seccare: la costa bruna, gli orli sottili e chiari (`spigolo`), il fondo già secco
			float giu = g.y - 30.0, orlo = smoothstep(0.10, 0.95, spigolo + 0.30 * (media - 0.5));
			c = mix(alga_1, alga_2, clamp(0.06 + 0.72 * orlo + 0.35 * (caso - 0.5), 0.0, 1.0)); c = mix(c, alga_secca, smoothstep(0.45, 1.15, giu + 0.5 * (media - 0.5)) * (0.35 + 0.5 * caso));
			c *= (0.74 + 0.36 * media) * (0.86 + 0.28 * fine); ruvida = 0.50; alta = media * 0.6 + fine * 0.4; forza_rilievo = 0.010; fondo = vec3(0.40, 0.42, 0.34); segno_spigolo = 0.0;
		}
	} else if (m == 12 && g.y > 18.0) {
		// l'occhio del drago (la venatura ha il mezzo a (0, 22), in raggi d'occhio): l'iride di giada accesa, a raggi, la pupilla stretta e dritta, attorno il bianco che bianco non è
		vec2 p = vec2(g.x, g.y - 22.0) - guarda; float r = length(p), an = atan(p.y, p.x), raggi = rum(vec2(an * 7.0, r * 3.0)) * 0.6 + 0.4 * rum(vec2(an * 21.0, r * 6.0));
		float iride = smoothstep(0.66, 0.62, r), pupilla = smoothstep(0.020, -0.020, abs(p.x) - 0.105 * sqrt(max(0.0, 1.0 - p.y * p.y / 0.33)));
		vec3 dentro_ = mix(vec3(0.02, 0.30, 0.20), vec3(0.42, 1.0, 0.52), smoothstep(0.66, 0.28, r + 0.22 * (raggi - 0.5))); dentro_ = mix(dentro_, vec3(1.0, 0.86, 0.34), smoothstep(0.36, 0.14, r + 0.16 * (raggi - 0.5)));
		c = mix(vec3(0.050, 0.115, 0.100) * (0.7 + 0.6 * media), dentro_ * 0.35, iride) * (1.0 - 0.95 * pupilla); c *= 1.0 - 0.75 * iride * smoothstep(0.56, 0.64, r);
		luce_sua = dentro_ * iride * (1.0 - pupilla) * (1.0 - 0.7 * smoothstep(0.54, 0.64, r)) * (0.45 + 0.75 * raggi) * smoothstep(0.05, 0.6, desta) * 0.85; ruvida = 0.08; lucido = 0.7; alta = 0.0; segno_spigolo = 0.0; fondo = vec3(1.0);
	} else if (m == 12) {
		// la perla: latte, e sotto un velo d'acqua e uno di rosa che girano con chi guarda. Di notte fa luce da sé: dentro ci passa della nebbia, piano. `a`: quanta luce fa
		float di_faccia = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), nebbia_ = fbm3(vec3(ps.x * 5.0 + TIME * 0.10, ps.y * 5.0 - TIME * 0.14, ps.z * 5.0) + seme), gira_ = sin(5.0 * di_faccia + 2.6 * nebbia_ + caso * 6.0);
		c = mix(perla * 0.70, mix(perla_acqua * 0.58, perla_rosa * 0.72, 0.5 + 0.5 * gira_), clamp(0.85 * (1.0 - di_faccia) + 0.26 + 0.20 * (nebbia_ - 0.5), 0.0, 1.0)) * (0.92 + 0.12 * media) * (0.80 + 0.20 * smoothstep(-0.7, 0.5, n.y)); ruvida = 0.16; lucido = 0.6; alta = 0.0; segno_spigolo = 0.0; fondo = vec3(0.55, 0.75, 0.75);
		float vive = 0.94 + 0.06 * sin(TIME * 0.9 + seme + caso * 20.0); vec3 dentro_ = mix(vec3(0.10, 0.86, 0.74), vec3(0.90, 1.0, 0.95), smoothstep(0.42, 0.98, di_faccia * 0.80 + 0.42 * (nebbia_ - 0.35)));
		luce_sua = dentro_ * a * vive * (0.62 + 0.66 * di_faccia * di_faccia) * (0.76 + 0.50 * nebbia_) * forza_luce; c *= mix(1.0, mix(0.38, 0.25, a), smoothstep(0.2, 0.7, notte));      // (la madreperla, `a` bassa, di notte aspetta la luce degli altri)
	} else if (m == 14 && g.y > 9.0) {
		// un pesce di carta: la venatura fa il giro (0 la schiena, ±1 la pancia) e corre dal muso (10) alla coda. Carta tinta a mano, le scaglie a pennello, i cerchietti di canna che si vedono contro luce
		float s_ = g.y - 10.0, x = abs(g.x), quale = fract(seme * 0.731 + 0.17); vec3 t0 = quale < 0.38 ? vec3(0.900, 0.330, 0.185) : (quale < 0.64 ? vec3(0.225, 0.640, 0.585) : (quale < 0.88 ? vec3(0.920, 0.660, 0.300) : vec3(0.150, 0.360, 0.560)));
		vec3 chiara = mix(t0, vec3(0.930, 0.880, 0.760), 0.72); float macchia = smoothstep(0.46, 0.60, rum(vec2(g.x * 2.1 + seme, s_ * 4.5)));
		vec2 f = vec2(g.x * 7.0, s_ * 21.0); float fila = floor(f.y); f.x += 0.5 * mod(fila, 2.0); vec2 e = fract(f) - vec2(0.5, 0.0); float giro_ = length(e * vec2(1.0, 0.92)), riga = smoothstep(0.13, 0.02, abs(giro_ - 0.60)) * smoothstep(0.16, 0.20, s_) * smoothstep(0.72, 0.62, s_) * smoothstep(0.62, 0.40, x) * (1.0 - smoothstep(0.4, 1.0, px * 7.0));
		c = mix(chiara, t0, clamp(smoothstep(0.62, 0.25, x) * (0.45 + 0.55 * macchia) + smoothstep(0.60, 0.80, s_), 0.0, 1.0)); c *= 1.0 - 0.55 * riga; c = mix(c, t0 * 0.35, smoothstep(0.018, 0.006, abs(s_ - 0.150 - 0.05 * (0.4 - x))) * step(0.12, x) * 0.8);
		float canna = smoothstep(0.012, 0.004, min(min(abs(s_ - 0.012), abs(s_ - 0.30)), min(abs(s_ - 0.50), abs(s_ - 0.70)))); float raggi_ = smoothstep(0.35, 0.10, abs(fract(g.x * 9.0) - 0.5)) * step(0.72, s_);
		vec2 oc = vec2((x - 0.40) * 0.50, s_ - 0.085); float occhio_ = length(oc); c = mix(c, vec3(0.95, 0.92, 0.80), smoothstep(0.034, 0.030, occhio_)); c = mix(c, vec3(0.03, 0.03, 0.04), smoothstep(0.018, 0.014, occhio_));
		luce_sua = c * mix(vec3(1.0, 0.86, 0.62), vec3(0.80, 1.0, 0.92), step(0.38, quale) * step(quale, 0.64)) * (0.42 + 0.95 * exp(-pow((s_ - 0.32) / 0.30, 2.0))) * (1.0 - 0.75 * canna) * (1.0 - 0.35 * raggi_) * (0.90 + 0.10 * sin(TIME * 2.1 + seme)) * forza_luce;
		c *= (1.0 - 0.5 * canna) * mix(1.0, 0.30, notte) * (0.88 + 0.20 * media); segno_spigolo = 0.0; ruvida = 0.95; fondo = vec3(0.7, 0.6, 0.5);
	} else if (m == 14) {
		// la carta delle finestre: fibre lunghe, più chiara dov'è vicino il lume; di notte ci passa dietro qualcuno
		float fili = rum(vec2(g.x * 16.0 + 3.0 * rum(g * 3.0), g.y * 5.0)), alone = exp(-dot(g - vec2(0.0, -0.10), g - vec2(0.0, -0.10)) * 1.1);
		c = carta * (0.78 + 0.18 * fili) * (0.86 + 0.20 * media) * 0.92;
		float n_ = smoothstep(0.2, 0.7, notte), chi = n_ > 0.01 ? sagoma(g, caso) : 0.0; c *= mix(1.0, 0.16, n_);
		// nelle copie leggere la grata è dipinta: `a` dice quanto è larga la finestra
		float grata = a > 0.05 ? smoothstep(0.018 + 0.6 * max(px, py), max(0.0, 0.018 - 0.6 * max(px, py)), min(abs(abs(g.x) - a / 3.0), abs(abs(g.y) - a / 3.0))) * min(1.0, 0.045 / max(px, py)) : 0.0;
		c = mix(c, arso * 0.7, grata * 0.9);
		luce_sua = carta * vec3(1.0, 0.66, 0.36) * (0.34 + 0.62 * alone + 0.16 * (fili - 0.5)) * (0.94 + 0.06 * sin(TIME * 3.1 + caso * 30.0) * sin(TIME * 7.3 + caso * 11.0)) * forza_luce * 1.10 * (1.0 - 0.92 * chi) * (1.0 - 0.88 * grata); segno_spigolo = 0.0; ruvida = 0.95; fondo = vec3(0.7, 0.6, 0.5);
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
	// di notte la spuma dei tetti, le assi e le vele si spengono un poco: sennò accanto a un lume si bruciano, e le finestre non sono più la cosa più chiara della casa
	c *= mix(vec3(1.0), m == 2 ? vec3(0.36, 0.44, 0.54) : (m == 1 ? vec3(0.74, 0.62, 0.50) : (m == 6 ? vec3(0.62, 0.62, 0.66) : vec3(1.0))), smoothstep(0.2, 0.7, notte));
	ALBEDO = c * (1.0 - 0.28 * acqua);
	ROUGHNESS = mix(ruvida, min(ruvida, 0.40), acqua * 0.7);
	METALLIC = met * (1.0 - fiocca);
	SPECULAR = lucido;
	NORMAL = rilievo(NORMAL, VERTEX, alta, forza_rilievo * (0.25 + 0.75 * vicino));
	// la luce dei lumi di casa: sta scritta nei punti, di notte si accende e respira appena
	float n_ = smoothstep(0.2, 0.7, notte), trema = 0.94 + 0.06 * sin(TIME * 2.3 + seme) * sin(TIME * 5.1 + seme * 2.0);
	vec3 toccata = mix(c, vec3(dot(c, vec3(0.34, 0.48, 0.18))) * vec3(1.16, 1.0, 0.84), 0.38) + 0.014;
	vec3 lume = ((m == 7 || m == 14) ? 0.10 : 1.0) * toccata * mix(lume_colore, lume_perla, smoothstep(perla_da, perla_da + 1.2, ps.y)) * (UV2.x * UV2.x * 0.55 + UV2.x * 0.45) * lume_forza * mix(lume_giorno, trema, n_);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	vec3 cielo_su_scuro = vec3(0.030, 0.042, 0.085) * notte * (0.25 + 0.75 * pieghe) * (0.55 + 0.45 * n.y) * (0.6 + 0.8 * alta) * ((m == 0 || m == 8 || m == 15) ? 1.0 : (m == 1 ? 0.62 : 0.35));
	EMISSION = lume + cielo_su_scuro + luce_sua * mix(luce_giorno, 1.0, n_) + vec3(0.26, 0.56, 0.72) * bordo * notte * 0.15 * (0.3 + 0.7 * pieghe) * (0.45 + 0.55 * clamp(n.y + 0.5, 0.0, 1.0));
}

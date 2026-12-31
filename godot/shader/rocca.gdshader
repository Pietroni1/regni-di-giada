shader_type spatial;
// La Rocca dei Bambù (regno della Tigre Bianca, tools/effetti/villaggio_tigre.py): canne, calce, ardesia, ferro, e gli occhi. I punti si leggono come in borgo.gdshader: COLOR.a = la materia
// (sedicesimi), COLOR.g = `a`, il numero di quella materia, COLOR.r = la luce nelle pieghe, COLOR.b = quanto è spigolo; UV = la venatura in metri; UV2.x = la luce dei lumi scritta allo
// scalpello; UV2.y = un numero a caso del pezzo. Le strisce della tigre non sono una texture: `a` dice quanto un punto è dentro una pennellata, e l'orlo colle setole nasce qui, nitido a ogni distanza.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

group_uniforms canne;
uniform vec3 inchiostro : source_color = vec3(0.125, 0.122, 0.142);      // il nero delle strisce (mai nero vero: di notte sparirebbe)
uniform vec3 viva : source_color = vec3(0.380, 0.520, 0.225);            // 0: la canna che cresce ancora…
uniform vec3 viva_chiara : source_color = vec3(0.560, 0.640, 0.330);
uniform vec3 gialla : source_color = vec3(0.690, 0.655, 0.375);          //    …quella che sta ingiallendo…
uniform vec3 secca : source_color = vec3(0.800, 0.750, 0.620);           //    …la canna secca, chiara come un pelo bianco…
uniform vec3 grigia : source_color = vec3(0.560, 0.555, 0.545);          //    …e quella che sta lì da vent'anni
uniform vec3 polpa : source_color = vec3(0.840, 0.760, 0.560);           //    il taglio
uniform vec3 tavola : source_color = vec3(0.560, 0.430, 0.305);          // 1: assi e mobili
uniform vec3 tavola_vecchia : source_color = vec3(0.285, 0.235, 0.215);
group_uniforms muri;
uniform vec3 calce : source_color = vec3(0.835, 0.825, 0.800);           // 2
uniform vec3 calce_fredda : source_color = vec3(0.720, 0.745, 0.780);    //    dove la pioggia l'ha lavata
uniform vec3 canniccio : source_color = vec3(0.640, 0.530, 0.375);       //    le stecche che si vedono dove è caduta
uniform vec3 ardesia : source_color = vec3(0.430, 0.510, 0.600);         // 3
uniform vec3 ardesia_scura : source_color = vec3(0.180, 0.195, 0.240);
uniform vec3 pietra : source_color = vec3(0.840, 0.825, 0.785);          // 5: zanne e zampe…
uniform vec3 pietra_scura : source_color = vec3(0.360, 0.385, 0.435);    //    …e massi
uniform vec3 gengiva : source_color = vec3(0.300, 0.225, 0.230);
uniform vec3 selce_0 : source_color = vec3(0.600, 0.610, 0.620);         //    il selciato (`tono` in borgo.py): la lastra grigia, la chiara, la bruna, la lavica delle strisce, la bianca
uniform vec3 selce_1 : source_color = vec3(0.700, 0.700, 0.685);
uniform vec3 selce_2 : source_color = vec3(0.500, 0.480, 0.450);
uniform vec3 selce_3 : source_color = vec3(0.150, 0.152, 0.172);
uniform vec3 selce_4 : source_color = vec3(0.800, 0.790, 0.760);
uniform vec3 giunto : source_color = vec3(0.265, 0.275, 0.225);
uniform vec3 verde : source_color = vec3(0.250, 0.345, 0.150);
uniform float muschio = 1.0;
group_uniforms metalli;
uniform vec3 bronzo : source_color = vec3(0.640, 0.490, 0.280);          // 4
uniform vec3 rame : source_color = vec3(0.560, 0.320, 0.205);            // 10: rame scuro
uniform vec3 rame_lustro : source_color = vec3(0.930, 0.560, 0.330);     //     (lucidato: dentro le orecchie della pagoda)
uniform vec3 verderame : source_color = vec3(0.270, 0.440, 0.390);
uniform vec3 ferro : source_color = vec3(0.285, 0.290, 0.325);           // 15: brunito
uniform vec3 ruggine : source_color = vec3(0.330, 0.190, 0.130);
group_uniforms stoffe;
uniform vec3 stoffa_0 : source_color = vec3(0.850, 0.835, 0.790);        // 6: bianco…
uniform vec3 stoffa_1 : source_color = vec3(0.155, 0.155, 0.180);        //    …nero…
uniform vec3 stoffa_2 : source_color = vec3(0.830, 0.540, 0.170);        //    …ambra…
uniform vec3 stoffa_3 : source_color = vec3(0.300, 0.440, 0.225);        //    …verde…
uniform vec3 stoffa_4 : source_color = vec3(0.360, 0.450, 0.560);        //    …azzurro d'ardesia
uniform vec3 paglia : source_color = vec3(0.720, 0.620, 0.410);          // 9
uniform vec3 paglia_scura : source_color = vec3(0.360, 0.300, 0.215);
uniform vec3 cuoio : source_color = vec3(0.440, 0.290, 0.190);           // 13
uniform vec3 cuoio_scuro : source_color = vec3(0.165, 0.140, 0.135);
uniform vec3 foglia : source_color = vec3(0.250, 0.440, 0.170);          // 11
uniform vec3 foglia_secca : source_color = vec3(0.690, 0.600, 0.340);
uniform vec3 carbone : source_color = vec3(0.140, 0.132, 0.142);         // 8
group_uniforms luci;
uniform vec3 brace : source_color = vec3(1.0, 0.280, 0.050);
uniform vec3 fiamma : source_color = vec3(1.0, 0.720, 0.320);            // 7
uniform vec3 ambra : source_color = vec3(1.0, 0.640, 0.130);             // 12: l'iride…
uniform vec3 ambra_scura : source_color = vec3(0.780, 0.300, 0.030);     //     …e il suo orlo
uniform vec3 carta : source_color = vec3(1.0, 0.760, 0.380);             // 14: la carta delle finestre
uniform float forza_luce = 1.05;
uniform float luce_giorno = 0.55;
uniform vec3 lume_colore : source_color = vec3(1.0, 0.720, 0.420);
uniform float lume_forza = 3.4;
uniform float lume_giorno = 0.10;
group_uniforms;
instance uniform float tinta = 0.0;     // la mano di calce di quella casa: 0 bianca, 1 più calda, 2 più fredda
instance uniform float desto = 0.0;     // gli occhi: 0 socchiusi, 1 spalancati (script/occhi.gd)
instance uniform float guarda = 0.0;    // di quanti radianti l'occhio appeso si è girato verso chi passa
instance uniform float dondola = 0.0;   // un filo teso: dondola attorno alla retta fra i due capi (l'asse x della forma)
uniform float neve = 0.0;
global uniform float notte;
global uniform float bagnato;

vec2 venatura(vec2 uv) { return uv * 64.0 - 12.0; }
vec3 di_notte(vec3 c) { return mix(dot(c, vec3(0.34, 0.48, 0.18)) * vec3(0.98, 0.98, 1.84), c * vec3(0.90, 0.98, 1.95), 0.32); }      // come il terreno di notte
float in_basso(float su, float dorso, float macchie) { return smoothstep(0.66, 0.90, macchie + 0.30 * dorso + 0.28 * smoothstep(0.7, 0.0, su) - 0.34 * smoothstep(0.5, 2.2, su)); }

varying vec3 ps;          // metri dal piede della forma, con gli assi del mondo
varying vec3 nm;
varying vec3 po;          // …e senza girarla: per le maschere, che hanno un sopra e un davanti
varying float seme;
varying vec2 sguardo;     // dov'è chi gioca, visto da questi occhi (di lato e in altezza, da -1 a 1)

void vertex() {
	int m = int(COLOR.a * 15.0 + 0.5);
	if (m == 12) {
		// l'occhio appeso si volta verso chi passa, e le due palpebre di ferro scorrono come gusci attorno al globo
		float w = guarda + (COLOR.g < 0.3 ? -0.46 : (COLOR.g < 0.5 ? 0.46 : 0.0)) * desto, cw = cos(w), sw = sin(w);
		VERTEX.xz = vec2(cw * VERTEX.x + sw * VERTEX.z, -sw * VERTEX.x + cw * VERTEX.z); NORMAL.xz = vec2(cw * NORMAL.x + sw * NORMAL.z, -sw * NORMAL.x + cw * NORMAL.z);
	}
	if (m == 11) {
		float onda = sin(TIME * 1.3 + VERTEX.x * 1.9 + VERTEX.y * 1.1) + 0.6 * sin(TIME * 2.9 + VERTEX.x * 5.0 + UV2.y * 6.3);
		VERTEX += vec3(0.5, 0.15, 0.4) * onda * 0.012 * COLOR.b;
	}
	if (m == 6) {
		float d = venatura(UV).y - 30.0;          // la stoffa appesa: quel che avanza dai trenta è quanto è lontana da dove è legata
		if (d > 0.0) {
			float w = TIME * 1.35 + UV2.y * 40.0 + MODEL_MATRIX[3].x, soffia = 0.55 + 0.45 * sin(TIME * 0.31 + UV2.y * 4.0 + MODEL_MATRIX[3].z * 0.2);
			VERTEX += vec3(0.15 * sin(w - d * 2.2), 0.05 * d * soffia, 0.17 * sin(w * 0.81 + 1.7 - d * 1.8)) * d * soffia;
		}
	}
	UV2.x = clamp(UV2.x + INSTANCE_CUSTOM.x, 0.0, 1.0);
	if (dondola > 0.0) {
		vec3 lungo_ = normalize(MODEL_MATRIX[0].xyz), traverso = normalize(MODEL_MATRIX[2].xyz); float perno = INSTANCE_CUSTOM.y, dove = dot(MODEL_MATRIX[3].xyz, lungo_) + (perno > 0.0 ? 0.0 : VERTEX.x * length(MODEL_MATRIX[0].xyz));
		float w = dondola * (0.085 * sin(TIME * 0.83 + dot(MODEL_MATRIX[3].xyz, traverso)) + 0.045 * sin(TIME * 1.6 + dove * 0.8)), cw = cos(w), sw = sin(w), y = VERTEX.y - perno;
		VERTEX.yz = vec2(cw * y - sw * VERTEX.z + perno, sw * y + cw * VERTEX.z); NORMAL.yz = vec2(cw * NORMAL.y - sw * NORMAL.z, sw * NORMAL.y + cw * NORMAL.z);
	}
	ps = mat3(MODEL_MATRIX) * VERTEX; po = VERTEX;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	seme = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917))) * 40.0;
	if (m == 12) {
		vec3 d = chi_gioca.xyz - (MODEL_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0)).xyz; float quanto = length(d); d = transpose(mat3(MODEL_MATRIX)) * d; float g = atan(d.x, d.z) - guarda;
		sguardo = chi_gioca.w > 0.0 ? vec2(cos(g) > 0.0 ? sin(g) : sign(sin(g)), d.y / max(quanto, 0.1)) * smoothstep(90.0, 45.0, quanto) : vec2(0.35 * sin(TIME * 0.23 + seme), 0.0);
	}
}

// Quanto inchiostro c'è: `d` = metri dentro la pennellata, `setole` = un rumore steso per il verso del pennello. L'orlo è sfrangiato, e in punta il pennello è asciutto: fra una setola e l'altra resta il bianco.
float inchiostrata(float d, float setole, float grosse, float largo) {
	float s = d + largo * (0.052 * (setole - 0.5) + 0.034 * (grosse - 0.5)), w = max(fwidth(s) * 0.75, 0.0035);
	float asciutto = smoothstep(0.085, 0.0, s) * smoothstep(0.62, 0.80, setole) * largo;
	return smoothstep(-w, w, s) * (1.0 - 0.80 * asciutto);
}

// Le strisce grandi delle maschere: l'orlo è storto di una spanna, il pennello era largo e a tratti asciutto.
float pennellone(float d, float setole, float grosse, float fini) {
	float s = d + 0.150 * (grosse - 0.5) + 0.080 * (setole - 0.5) + 0.020 * (fini - 0.5), w = max(fwidth(s) * 0.75, 0.005);
	return smoothstep(-w, w, s) * (1.0 - clamp(smoothstep(0.60, 0.78, setole) * smoothstep(0.17, 0.02, s) + 0.60 * smoothstep(0.74, 0.88, setole), 0.0, 0.88));
}

// Che cosa si vede dietro la carta delle finestre: chi abita la casa. Sta in piedi in mezzo, un po' di lato, ed è lui la pupilla; ogni tanto passa, e l'occhio si gira.
float cerchio(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
float stecca(vec2 p, vec2 a, vec2 b, float r) { vec2 v = b - a; return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0)) - r; }
float sagoma(vec2 u, float chi) {
	float t = TIME / (19.0 + 11.0 * chi) + chi * 7.3, k = floor(t), f = fract(t), qui = mix(-0.62, 0.62, h21(vec2(k, chi * 91.0))), poi = mix(-0.62, 0.62, h21(vec2(k + 1.0, chi * 91.0)));
	float x = mix(qui, poi, smoothstep(0.55, 0.98, f)), va = smoothstep(0.55, 0.62, f) * smoothstep(0.98, 0.90, f); vec2 p = u - vec2(x, -0.62 + 0.016 * sin(TIME * 5.2) * va);
	float d = min(cerchio(p, vec2(0.0, 0.60), vec2(0.115, 0.140)), min(cerchio(p, vec2(-0.03, 0.765), vec2(0.050)), min(stecca(p, vec2(0.0, 0.32), vec2(0.0, 0.52), 0.050), cerchio(p, vec2(0.0, 0.0), vec2(0.27, 0.40)))));
	return smoothstep(0.070, -0.040, d) * 0.88;
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	int m = int(COLOR.a * 15.0 + 0.5);
	float pieghe = COLOR.r, a = COLOR.g, spigolo = COLOR.b, caso = UV2.y;
	vec3 q = ps + seme, n = normalize(nm);
	vec2 g = venatura(UV);
	float dist = -VERTEX.z, vicino = 1.0 - smoothstep(9.0, 34.0, dist);
	float grande = fbm3(q * 0.75), media = rum3(q * 3.4 + 5.0), fine = rum3(q * vec3(19.0, 23.0, 21.0) + 3.0);
	float px = max(fwidth(g.x), 1e-5), py = max(fwidth(g.y), 1e-5);
	vec3 c = vec3(0.5), luce_sua = vec3(0.0);
	float ruvida = 0.92, met = 0.0, alta = media * 0.3, forza_rilievo = 0.013, segno_spigolo = 1.0, lucido = 0.25, dentro = (a - 0.5) * 0.5;
	vec3 fondo = vec3(0.38, 0.37, 0.42);            // che colore prendono le pieghe

	if (m == 0) {
		float f = fract(g.y), nodo = min(f, 1.0 - f) * 0.46, chi = caso; vec3 cv;
		float lun = mix(0.5, rum(vec2(g.x * 46.0 + chi * 31.0, g.y * 0.9)), 1.0 - smoothstep(0.35, 0.9, px * 46.0)), sot = mix(0.5, rum(vec2(g.x * 150.0, g.y * 2.6 + chi * 9.0)), (1.0 - smoothstep(0.35, 0.9, px * 150.0)) * vicino);
		bool e_viva = chi < 0.24;
		if (e_viva) cv = mix(viva, viva_chiara, clamp(0.55 * fract(chi * 37.0) + 0.6 * (grande - 0.35), 0.0, 1.0));
		else if (chi < 0.36) cv = mix(gialla, secca, 0.5 * fract(chi * 37.0) + 0.5 * smoothstep(0.35, 0.65, media));
		else if (chi < 0.865) cv = secca * mix(vec3(0.86, 0.87, 0.90), vec3(1.10, 1.05, 0.96), fract(chi * 23.0));
		else cv = grigia * mix(0.85, 1.12, fract(chi * 23.0));
		if (g.y > 38.0) {
			// il taglio: la polpa coi puntini delle fibre, l'orlo più scuro, e dentro è vuota
			vec2 p = vec2(g.x, g.y - 44.0); float punti = rum(p * 150.0 + chi * 90.0) * vicino; c = mix(polpa, cv, e_viva ? 0.22 : 0.10) * (0.80 + 0.30 * media) * (1.0 - 0.35 * smoothstep(0.60, 0.80, punti)); c = mix(c, tavola_vecchia, smoothstep(0.45, 0.75, grande + 0.3 * media) * 0.45);
			alta = 0.0; ruvida = 0.9;
		} else {
			c = cv * (0.84 + 0.30 * grande) * (0.86 + 0.26 * lun) * (0.90 + 0.20 * sot);
			// l'anello: sotto c'è la polvere bianca delle canne giovani, sul nodo la cicatrice scura
			float sotto = smoothstep(0.84, 0.985, f); c = mix(c, mix(cv, vec3(0.80, 0.84, 0.78), 0.55), sotto * (e_viva ? 0.65 : 0.12));
			c *= 1.0 - 0.52 * smoothstep(0.022 + py * 0.23, 0.006, nodo); c *= 1.0 - 0.16 * smoothstep(0.10, 0.02, nodo);
			// la canna secca: macchie, qualche fessura lunga
			float macchie = smoothstep(0.60, 0.78, rum(vec2(g.x * 13.0 + chi * 7.0, g.y * 3.1 + chi * 50.0)) + 0.16 * (sot - 0.5)); c = mix(c, c * vec3(0.70, 0.61, 0.52), macchie * (e_viva ? 0.18 : 0.42));
			float fx = g.x + 0.010 * (rum(vec2(g.y * 3.0, chi * 41.0)) - 0.5), posto = (h21(vec2(floor(g.y), chi * 77.0)) - 0.5) * 0.9, lar = max(0.0035, px * 0.9), fende = e_viva ? 0.0 : smoothstep(lar, lar * 0.2, abs(fx - posto)) * step(0.45, h21(vec2(floor(g.y) + 3.0, chi * 53.0))) * smoothstep(0.02, 0.10, nodo) * (0.0035 / lar) * vicino; c *= 1.0 - 0.60 * fende;
			// la pennellata: bruciata e dipinta, col lucido della canna sotto
			float setole = rum(vec2(g.x * 62.0 + chi * 11.0, g.y * 1.7 + chi * 23.0)), nero = inchiostrata(dentro, setole, rum(vec2(g.x * 9.0 + chi * 17.0, g.y * 3.0 + chi * 5.0)), 1.0);
			c = mix(c, inchiostro * (0.72 + 0.55 * media) * (0.85 + 0.30 * lun), nero * 0.97);
			float verdi = in_basso(ps.y, n.y, media * 0.6 + grande * 0.5 - 0.02) * muschio; c = mix(c, verde * (0.65 + 0.75 * fine), verdi * 0.70);
			c *= mix(vec3(0.60, 0.60, 0.66), vec3(1.10, 1.08, 1.04), smoothstep(-0.95, 0.70, n.y));
			alta = lun * 0.35 + sot * 0.2 - fende * 1.0 + nero * 0.15; forza_rilievo = 0.006; ruvida = mix(e_viva ? 0.46 : 0.60, 0.72, nero * 0.7 + verdi); lucido = 0.42; fondo = vec3(0.40, 0.40, 0.42);
		}
	} else if (m == 1) {
		float lun = mix(0.5, rum(vec2(g.x * 27.0 + caso * 13.0 + 2.0 * rum(vec2(g.x * 3.0, g.y * 1.1 + caso * 9.0)), g.y * 0.85 + 3.0)), 1.0 - smoothstep(0.35, 0.9, px * 27.0)), sot = mix(0.5, rum(vec2(g.x * 120.0, g.y * 3.1)), (1.0 - smoothstep(0.35, 0.9, px * 120.0)) * vicino);
		c = mix(tavola, tavola_vecchia, a) * mix(vec3(0.84, 0.88, 0.94), vec3(1.14, 1.05, 0.94), caso) * (0.76 + 0.34 * grande) * (0.66 + 0.42 * lun + 0.28 * sot);
		float fessura = smoothstep(0.80, 0.90, rum(vec2(g.x * 19.0 + caso * 4.0, g.y * 0.62 + 11.0))) * vicino; c *= 1.0 - 0.62 * fessura; ruvida = 0.88; alta = sot * 0.5 + lun * 0.5 - fessura * 0.9;
	} else if (m == 2 && g.x > 26.0) {
		// una maschera (la porta, la pagoda, chi dorme): calce data su tavole e canne legate, che stanno fuori da cent'anni. `rovina` in villaggio_tigre.py dice dove è caduta (u) e dove la pioggia cola (v)
		vec3 no = normalize(transpose(mat3(MODEL_MATRIX)) * n); vec2 pm = abs(no.x) > 0.78 ? vec2(po.z, po.y) : vec2(po.x, po.y); float vic = 1.0 - smoothstep(26.0, 80.0, dist), pm_ = max(length(dFdx(pm)), length(dFdy(pm)));
		int liv = int(floor((g.y + 2.0) / 12.0)); float fs = liv == 0 ? 1.0 : (liv == 1 ? 0.42 : 0.13), cola = clamp((g.y - 12.0 * float(liv)) * 0.125, 0.0, 1.0), grossa = liv == 2 ? 0.0 : 1.0;          // quanto è grande la maschera, cioè il pennello
		float corre = rum(vec2(dentro * (liv == 0 ? 34.0 : (liv == 1 ? 15.5 : 8.5)) / fs + 2.6 * media, grande * 7.0 + 3.0)), setole = mix(corre, rum(vec2(pm.x * 13.0 + pm.y * 5.0, pm.y * 1.3 - pm.x * 0.5)), 0.45), nero = pennellone(dentro * (liv == 0 ? 1.0 : (liv == 1 ? 0.4545 : 0.25)) / fs, setole, rum3(q * 1.5 / fs + 4.0), fine);
		vec3 cal = mix(calce, calce_fredda, clamp(1.1 * (grande - 0.35), 0.0, 1.0)) * (0.86 + 0.20 * media) * (0.94 + 0.12 * rum(vec2(pm.x * 3.0 + pm.y * 9.0, pm.y * 2.0 - pm.x * 1.2)));
		// le canne sotto si sentono appena, come costole; i giunti fra una tavola e l'altra si sono aperti
		float st = fract(pm.x / 0.19) * 2.0 - 1.0, tondo = sqrt(max(1.0 - st * st, 0.0)), k_ = floor(pm.x / 0.19); vec2 r_ = vec2(pm.x / 2.05 + 0.5 * mod(floor(pm.y / 1.18), 2.0), pm.y / 1.18), fr = (0.5 - abs(fract(r_) - 0.5)) * vec2(2.05, 1.18);
		float gi = min(fr.x, fr.y) + 0.030 * (media - 0.5) + 0.012 * (fine - 0.5), lg = max(0.013, pm_ * 0.8), aperto = smoothstep(lg * 1.7, lg * 0.5, gi) * smoothstep(0.30, 0.52, rum3(q * 0.9 + 7.0)) * (0.013 / lg) * vic * grossa;
		vec2 cr = celle(pm * 0.85 + media * 0.5); float lc = max(0.014, pm_ * 0.9), crepa = smoothstep(lc, lc * 0.2, cr.x) * smoothstep(0.42, 0.58, rum3(q * 0.7 + 31.0)) * (0.014 / lc) * vic;
		cal *= 1.0 + 0.07 * smoothstep(0.13, 0.03, gi) - 0.05 * smoothstep(0.30, 0.13, gi); c = mix(cal, inchiostro * (0.80 + 0.50 * media) * (0.80 + 0.45 * setole), nero * 0.96); c *= (1.0 - 0.62 * aperto) * (1.0 - 0.55 * crepa);
		float righe = 0.60 * rum(vec2(pm.x * 5.5 + 0.6 * media, pm.y * 0.30 + 3.0)) + 0.40 * rum(vec2(pm.x * 17.0, pm.y * 0.55)); c = mix(c, c * vec3(0.44, 0.43, 0.40) + 0.012 * nero, smoothstep(0.28, 0.62, righe + 0.34 * cola - 0.12) * min(cola * 1.25, 1.0) * 0.86);
		float toppa = max((g.x - 34.0) * 0.0625 + 0.22 * (fbm3(q * 1.35 + 3.0) - 0.48), 0.55 * (fbm3(q * 0.62 + 11.0) - 0.705) - 0.30 * smoothstep(29.8, 28.6, g.x)) + 0.040 * (media - 0.5) + 0.016 * (fine - 0.5), wt = max(fwidth(toppa) * 0.7, 0.004), manca = smoothstep(-wt, wt, toppa) * vic * grossa, orlo_ = smoothstep(-0.055, -0.008, toppa) * (1.0 - manca) * vic * grossa;
		alta = 0.30 * media + 0.16 * tondo * grossa + 0.40 * nero * setole - 0.9 * crepa - 1.0 * aperto + 0.35 * orlo_; c *= 1.0 + 0.10 * orlo_;
		if (manca > 0.01) {
			float nodo = abs(fract(pm.y / 0.66 + h21(vec2(k_, 3.0))) - 0.5) * 0.66, lega = abs(fr.y - 0.09), filo = 0.55 + 0.45 * sin((pm.y * 1.0 + abs(st) * 0.05) * 210.0); vec3 cc = mix(secca, gialla, 0.7 * h21(vec2(k_, 9.0))) * (0.30 + 0.62 * tondo) * (0.72 + 0.50 * rum(vec2(pm.x * 42.0, pm.y * 1.4)));
			cc *= 1.0 - 0.45 * smoothstep(0.022, 0.008, nodo); cc = mix(cc, paglia_scura * (0.55 + 0.75 * filo) * (0.6 + 0.6 * tondo), smoothstep(0.050, 0.042, lega)); cc *= mix(0.42, 1.0, smoothstep(0.0, 0.085, toppa)); c = mix(c, cc, manca); alta = mix(alta, tondo * 1.5 - 2.3, manca);
		}
		ruvida = mix(0.94, 0.80, nero); forza_rilievo = 0.026; fondo = vec3(0.36, 0.36, 0.44); segno_spigolo = 0.6;
	} else if (m == 2) {
		// la calce: data a mano, a strati; le pennellate stanno sopra, un filo in rilievo; qualche crepa, e dove è caduta si vedono le stecche di canna
		vec2 p = piano(q, n), t = vec2(p.x * 0.93 + p.y * 0.36, p.y * 0.93 - p.x * 0.36); float muro = 1.0 - step(19.0, g.x);          // (le cose piccole di calce, con la venatura a 22, non hanno né crepe né fango né pezzi caduti)
		float mano = rum(t * vec2(26.0, 2.2) + 3.0) * vicino + 0.5 * (1.0 - vicino), setole = rum(t * vec2(54.0, 3.0) + caso * 31.0), nero = inchiostrata(dentro, setole, rum(t * vec2(8.0, 2.6)), 1.0);
		vec3 cal = mix(calce, calce_fredda, clamp(0.9 * (grande - 0.35) + (tinta > 1.5 ? 0.45 : 0.0), 0.0, 1.0)) * (tinta > 0.5 && tinta < 1.5 ? vec3(1.03, 0.985, 0.915) : vec3(1.0));
		cal *= (0.90 + 0.14 * media) * (0.95 + 0.10 * mano); cal = mix(cal, vec3(0.47, 0.43, 0.36), 0.62 * muro * smoothstep(0.85, 0.05, ps.y) * smoothstep(0.30, 0.62, media * 0.6 + grande * 0.6));            // in basso il fango degli schizzi
		vec2 cr = celle(p * 0.95 + media * 0.5); float lc = max(0.012, length(dFdx(ps)) * 1.4), crepa = smoothstep(lc, lc * 0.2, cr.x) * smoothstep(0.54, 0.68, rum3(q * 0.9 + 31.0)) * (0.012 / lc) * vicino * muro;
		c = mix(cal, inchiostro * (0.78 + 0.45 * media) * (0.90 + 0.20 * mano), nero * 0.96); c *= 1.0 - 0.55 * crepa;
		float cade = fbm3(q * 0.62 + 11.0) + 0.10 * (fine - 0.5) + 0.05 * (media - 0.5), manca = smoothstep(0.735, 0.745, cade) * vicino * muro; float orlo_ = smoothstep(0.715, 0.737, cade) * (1.0 - manca) * vicino * muro;
		if (manca > 0.01) { float st = fract(p.y * 21.0), stec = smoothstep(0.02, 0.16, st) * smoothstep(0.98, 0.84, st); c = mix(c, canniccio * (0.35 + 0.75 * stec) * (0.70 + 0.5 * rum(vec2(p.x * 9.0, floor(p.y * 21.0)))), manca); alta = stec * 0.6 - 1.2; }
		else alta = 0.35 * mano + 0.35 * media + 0.45 * nero - 0.9 * crepa + 0.3 * orlo_;
		c *= 1.0 + 0.10 * orlo_; ruvida = mix(0.93, 0.80, nero); forza_rilievo = 0.011; fondo = vec3(0.42, 0.42, 0.50);
	} else if (m == 3) {
		// l'ardesia: si apre a fogli, le vene corrono per il lungo; qualche lichene
		float fogli = rum(vec2(g.x * 11.0 + caso * 20.0 + media, g.y * 3.0 + caso * 9.0)), sot = rum(vec2(g.x * 60.0 + caso * 9.0, g.y * 9.0)) * vicino + 0.5 * (1.0 - vicino);
		c = mix(ardesia, ardesia_scura, clamp(a + 0.16 * (fogli - 0.5), 0.0, 1.0)) * mix(vec3(0.80, 0.82, 0.86), vec3(1.14, 1.10, 1.06), fract(caso * 7.0)) * (0.82 + 0.28 * fogli) * (0.90 + 0.18 * sot) * (0.86 + 0.24 * grande);
		float lic = smoothstep(0.70, 0.80, rum3(q * 4.6 + 9.0) + 0.25 * (grande - 0.5)) * smoothstep(0.1, 0.6, n.y) * vicino; c = mix(c, vec3(0.42, 0.46, 0.33) * (0.7 + 0.6 * fine), lic * 0.55);
		c = mix(c, verde * (0.6 + 0.8 * fine), smoothstep(0.66, 0.84, media * 0.6 + (1.0 - pieghe) * 0.55 + 0.1 * grande) * 0.55 * muschio * smoothstep(0.0, 0.5, n.y));
		alta = fogli * 0.8 + sot * 0.25; forza_rilievo = 0.010; ruvida = 0.58; lucido = 0.42; fondo = vec3(0.30, 0.32, 0.42);
	} else if (m == 4) {
		float patina = clamp(a * 0.9 + smoothstep(0.75, 0.30, pieghe) * 0.8 + 0.5 * (media - 0.5), 0.0, 1.0); c = mix(bronzo, bronzo * vec3(0.42, 0.46, 0.46), patina * 0.85) * (0.80 + 0.30 * grande) * (0.90 + 0.20 * fine);
		met = 0.35; ruvida = mix(0.36, 0.64, patina); alta = media * 0.3 + fine * 0.2; fondo = vec3(0.40, 0.33, 0.30); lucido = 0.5;
	} else if (m == 5) {
		float grani = rum3(q * vec3(61.0, 57.0, 63.0)), bianca = smoothstep(0.42, 0.18, a);
		vec2 cr = celle(piano(q, n) * 1.5 + media * 0.7); float lc = max(0.016, length(dFdx(ps)) * 1.6), crepa = smoothstep(lc, lc * 0.2, cr.x) * smoothstep(0.55, 0.68, rum3(q * 1.1 + 31.0)) * (0.016 / lc) * vicino;
		if (g.y > 26.0) {
			// il selciato: cinque pietre (`tono`): `a` dice quale
			int k = int(a * 5.0); float chiazza = rum3(q * vec3(9.0, 9.0, 8.0) + caso * 7.0), vena = rum(vec2(g.x * 5.0 + caso * 40.0 + 2.0 * media, g.y * 1.3 + caso * 11.0));
			c = (k == 0 ? selce_0 : (k == 1 ? selce_1 : (k == 2 ? selce_2 : (k == 3 ? selce_3 : selce_4)))) * mix(vec3(0.82, 0.84, 0.88), vec3(1.12, 1.09, 1.04), fract(caso * 5.0)) * (0.80 + 0.26 * media + 0.18 * chiazza) * (0.93 + 0.14 * vena);
			c *= 1.0 - 0.45 * crepa; c = mix(c, c * 1.25, (k == 3 ? 1.0 : 0.0) * smoothstep(0.55, 0.85, fine) * 0.4); c = mix(c, di_notte(c), notte * (1.0 - smoothstep(0.04, 0.35, UV2.x)));
			fondo = vec3(0.32, 0.33, 0.34); forza_rilievo = 0.012; ruvida = k == 3 ? 0.62 : 0.88; alta = media * 0.5 + chiazza * 0.4 + fine * 0.2;
		} else {
			// da bianca (zanne, zampe: vene lunghe, ingiallita verso la radice) ad azzurra scura (massi: chiazze, vene chiare, licheni e muschio)
			float solchi = rum(vec2(g.x * 7.0 + 0.4 * sin(g.y * 0.8), g.y * 0.35)), vena = smoothstep(0.045, 0.012, abs(rum(piano(q, n) * vec2(1.1, 2.3) + media) - 0.5));
			vec3 osso = pietra * mix(vec3(1.0), vec3(0.93, 0.86, 0.72), smoothstep(0.35, 0.75, solchi * 0.6 + grande * 0.6)) * (0.88 + 0.18 * media) * (0.90 + 0.16 * solchi) * (1.0 - 0.10 * smoothstep(0.6, 0.8, fine));
			vec3 sasso = mix(pietra, pietra_scura, clamp(a + 0.35 * (caso - 0.5) + 0.35 * (grande - 0.5), 0.0, 1.0)) * mix(vec3(0.90, 0.95, 1.06), vec3(1.08, 1.02, 0.94), fract(caso * 5.0)) * (0.80 + 0.36 * media) * (0.94 + 0.12 * fine); sasso = mix(sasso, pietra * 0.85, vena * 0.30 * vicino);
			c = mix(sasso, osso, bianca); if (bianca > 0.5) c = mix(c, gengiva * (0.7 + 0.5 * media), smoothstep(0.20, 0.42, a)); c *= 1.0 + 0.22 * (grani - 0.5) * vicino; c *= 1.0 - 0.46 * crepa;
			float verdi = in_basso(ps.y, n.y, media * 0.6 + grande * 0.5 + 0.04) * muschio; c = mix(c, verde * (0.65 + 0.80 * fine) * (0.8 + 0.4 * grande), verdi * 0.78);
			alta = media * 0.55 + fine * 0.3 + grani * 0.15 * vicino + 0.35 * solchi * bianca - 0.7 * crepa; forza_rilievo = 0.018; ruvida = mix(0.86, 0.66, bianca * (1.0 - verdi)); lucido = mix(0.25, 0.40, bianca); fondo = mix(vec3(0.36, 0.36, 0.44), vec3(0.50, 0.44, 0.44), bianca);
		}
	} else if (m == 6) {
		int s = int(a * 4.0 + 0.5); bool dipinta = g.x > 15.0;
		c = dipinta ? stoffa_0 : (s == 0 ? stoffa_0 : (s == 1 ? stoffa_1 : (s == 2 ? stoffa_2 : (s == 3 ? stoffa_3 : stoffa_4))));
		float trama = 0.5 + 0.5 * sin(g.x * 420.0) * sin(g.y * 420.0) * (1.0 - smoothstep(0.2, 0.7, max(px, py) * 134.0)), falda = rum(vec2(g.x * 8.0 + caso * 9.0 + 0.5 * sin(g.y * 1.7), g.y * 0.55 + caso * 3.0)), logora = smoothstep(0.50, 0.75, rum(g * vec2(5.0, 3.0) + caso * 21.0));
		c *= (0.84 + 0.24 * grande) * (0.88 + 0.20 * media) * (0.94 + 0.12 * trama); c *= mix(vec3(0.66, 0.66, 0.74), vec3(1.12, 1.10, 1.05), smoothstep(0.18, 0.82, falda)); c = mix(c, c * 0.84 + vec3(0.040, 0.036, 0.030), logora * 0.35);
		if (dipinta) { float setole = rum(vec2(g.x * 70.0 + g.y * 26.0, g.y * 4.0 - g.x * 1.6) + caso * 9.0); c = mix(c, inchiostro * (0.80 + 0.40 * media), inchiostrata(dentro, setole, rum(g * vec2(9.0, 5.0) + caso * 7.0), 0.42) * 0.95); }
		alta = trama * 0.25 + media * 0.3 + falda * 1.1; forza_rilievo = 0.018; ruvida = 0.95; fondo = vec3(0.46, 0.44, 0.52);
	} else if (m == 7) {
		float vive = 0.80 + 0.20 * rum3(vec3(q.xz * 7.0, TIME * 1.3 + q.y * 3.0)); c = mix(brace, fiamma, a) * mix(0.55, 0.10, smoothstep(0.2, 0.7, notte)); luce_sua = mix(brace * 1.25, fiamma, a) * forza_luce * vive * (0.45 + 0.55 * pieghe); segno_spigolo = 0.0; fondo = vec3(0.8);
	} else if (m == 8) {
		vec2 cr = celle(piano(q, n) * 9.0 + media); float apre = smoothstep(0.14, 0.0, cr.x), respira = 0.55 + 0.45 * sin(TIME * 0.7 + cr.y * 6.28 + seme);
		c = carbone * (0.70 + 0.65 * media) * (0.80 + 0.5 * cr.y); luce_sua = brace * a * (0.25 + 1.6 * apre) * respira * 1.1 * (0.30 + 0.90 * smoothstep(0.34, 0.66, rum3(q * 2.3 + 3.0))) * mix(0.62, 1.0, smoothstep(0.2, 0.7, notte)); ruvida = 0.70; alta = cr.y * 0.6 - apre * 0.6; segno_spigolo = 0.6;
		if (g.y > 26.0) {
			// la terra nei giunti del selciato, col muschio
			c = giunto * (0.62 + 0.60 * media) * (0.80 + 0.40 * fine); c = mix(c, verde * (0.62 + 0.70 * fine), smoothstep(0.46, 0.62, rum3(q * 0.8 + 19.0) + 0.2 * (media - 0.5)) * 0.85); c = mix(c, di_notte(c), notte * (1.0 - smoothstep(0.04, 0.35, UV2.x))); luce_sua = vec3(0.0); ruvida = 0.96; alta = fine * 0.5; segno_spigolo = 0.0;
		}
	} else if (m == 9) {
		float filo = mix(0.5, rum(vec2(g.x * 95.0 + caso * 5.0, g.y * 5.0 + caso * 9.0)), 1.0 - smoothstep(0.35, 0.9, px * 95.0)), fascio = rum(vec2(g.x * 27.0, g.y * 2.2 + caso * 7.0));
		c = mix(paglia, paglia_scura, clamp(a + 0.5 * (fascio - 0.5), 0.0, 1.0)) * (0.62 + 0.62 * filo) * (0.80 + 0.35 * grande) * (0.85 + 0.30 * caso); alta = filo + fascio * 0.5; ruvida = 0.95; fondo = vec3(0.40, 0.35, 0.34);
	} else if (m == 10) {
		float ossido = clamp(a + 0.9 * (media - 0.62) + smoothstep(0.7, 0.3, pieghe) * 0.5, 0.0, 1.0), colpi = celle(piano(q, n) * 9.0).x;
		c = mix(rame * (0.74 + 0.36 * grande), verderame * (0.7 + 0.5 * media), ossido * 0.70) * (0.88 + 0.24 * smoothstep(0.0, 0.35, colpi)); met = 0.38 * (1.0 - ossido); ruvida = mix(0.36, 0.80, ossido); lucido = 0.5; alta = smoothstep(0.0, 0.4, colpi) * 0.5 + fine * 0.2; fondo = vec3(0.34, 0.26, 0.28); { float lustro = smoothstep(0.14, 0.04, a); c = mix(c, rame_lustro * (0.80 + 0.22 * grande) * (0.86 + 0.26 * smoothstep(0.0, 0.35, colpi)), lustro); ruvida = mix(ruvida, 0.34, lustro); met = mix(met, 0.14, lustro); luce_sua = c * (0.24 * lustro * (1.0 - notte) / max(luce_giorno, 0.05)); }          // (lucidato, di giorno raccoglie il cielo anche all'ombra: sennò pare terracotta)
	} else if (m == 11) {
		c = mix(foglia, foglia_secca, clamp(a * 1.3 - 0.15 + 0.3 * (caso - 0.5), 0.0, 1.0)) * (0.72 + 0.40 * media) * (0.85 + 0.30 * grande); c = mix(c, c * 1.25, smoothstep(0.012 + px, 0.004, abs(g.x)) * 0.5); ruvida = 0.70; fondo = vec3(0.32, 0.42, 0.38);
	} else if (m == 12) {
		if (a > 0.8) {
			// il globo: l'iride d'ambra a raggi, l'orlo scuro, la pupilla a fessura che si sposta verso chi passa e si allarga quando è vicino
			vec2 p = g, o = p - vec2(sguardo.x * 0.42, clamp(sguardo.y, -0.6, 0.6) * 0.20); float r = length(vec2(p.x * 0.80, p.y)), an = atan(o.y, o.x), raggi = 0.55 * rum(vec2(an * 9.0 + 4.0, r * 3.0)) + 0.45 * rum(vec2(an * 23.0, r * 5.0 + 7.0));
			float respiro = 0.5 + 0.5 * sin(TIME * 0.55 + seme), larga = mix(0.060, 0.300, desto) + 0.018 * respiro, alta_ = 0.80, taglia = abs(o.x) - larga * sqrt(max(1.0 - o.y * o.y / (alta_ * alta_), 0.0)), nitido = max(fwidth(o.x), 0.004) + 0.010; float pupilla = smoothstep(nitido, -nitido, taglia) * step(abs(o.y), alta_);
			c = mix(ambra, ambra_scura, smoothstep(0.42, 1.05, r + 0.22 * (raggi - 0.5))) * (0.72 + 0.55 * raggi); c = mix(c, vec3(1.0, 0.86, 0.42), smoothstep(0.30, 0.02, max(taglia, 0.0)) * 0.45); c = mix(c, vec3(0.018, 0.014, 0.020), pupilla);
			luce_sua = c * forza_luce * (0.95 + 0.35 * desto) * (0.92 + 0.08 * sin(TIME * 2.3 + seme)); c *= mix(0.85, 0.12, smoothstep(0.2, 0.7, notte)); segno_spigolo = 0.0; ruvida = 0.16; lucido = 0.6; alta = 0.0; fondo = vec3(0.85, 0.75, 0.70);
		} else {
			float rug = smoothstep(0.56, 0.84, media + 0.45 * (1.0 - pieghe) - 0.25 * spigolo + 0.25 * (fine - 0.5)); c = mix(ferro * (0.72 + 0.40 * grande), ruggine * (0.7 + 0.6 * fine), rug * 0.75); met = 0.45 * (1.0 - rug); ruvida = mix(0.36, 0.9, rug); lucido = 0.5; alta = fine * 0.25 + media * 0.35;
			luce_sua = ambra * smoothstep(0.55, 1.0, spigolo) * (a < 0.58 ? 0.55 : 0.0) * (0.35 + 0.65 * notte);            // l'orlo delle palpebre, preso dalla luce di dentro
		}
	} else if (m == 13) {
		float grana = rum(g * vec2(48.0, 44.0) + caso * 9.0) * vicino + 0.5 * (1.0 - vicino); c = mix(cuoio, cuoio_scuro, clamp(a + 0.3 * (media - 0.5), 0.0, 1.0)) * (0.80 + 0.30 * grande) * (0.86 + 0.28 * grana); c = mix(c, cuoio * 1.25, smoothstep(0.55, 0.8, spigolo * 0.8 + 0.3 * media) * 0.40);
		ruvida = 0.72; lucido = 0.35; alta = grana * 0.6 + media * 0.4; fondo = vec3(0.36, 0.30, 0.32);
	} else if (m == 14) {
		// la carta delle finestre-occhio: chiara in mezzo, d'ambra verso gli angoli; di notte chi ci sta dietro è la pupilla
		float fili = rum(vec2(g.x * 16.0 + 3.0 * rum(g * 3.0), g.y * 5.0)), alone = exp(-dot(g, g) * 0.85), n_ = smoothstep(0.2, 0.7, notte), chi = n_ > 0.01 ? sagoma(g, caso) : 0.0;
		c = carta * (0.78 + 0.18 * fili) * (0.86 + 0.20 * media) * 0.90 * mix(1.0, 0.16, n_); float grata = a > 0.05 ? smoothstep(0.018 + 0.6 * px, max(0.0, 0.018 - 0.6 * px), abs(abs(g.x) - a / 3.0)) * min(1.0, 0.045 / px) : 0.0; c = mix(c, tavola_vecchia * 0.7, grata * 0.9);
		luce_sua = mix(ambra_scura, carta, 0.35 + 0.65 * alone) * (0.42 + 0.60 * alone + 0.16 * (fili - 0.5)) * (0.94 + 0.06 * sin(TIME * 3.1 + caso * 30.0) * sin(TIME * 7.3 + caso * 11.0)) * forza_luce * 0.85 * (1.0 - 0.93 * chi) * (1.0 - 0.88 * grata); segno_spigolo = 0.0; ruvida = 0.95; fondo = vec3(0.7, 0.6, 0.5);
	} else {
		float rug = smoothstep(0.52, 0.80, media + 0.45 * (1.0 - pieghe) + a * 0.45 + 0.25 * (fine - 0.5) - 0.20 * spigolo - 0.06), colpi = celle(piano(q, n) * 6.0).x;
		c = mix(ferro * (0.76 + 0.45 * grande) * (0.86 + 0.28 * smoothstep(0.0, 0.35, colpi)), ruggine * (0.7 + 0.7 * fine), rug * 0.80); met = 0.45 * (1.0 - rug); ruvida = mix(0.40, 0.92, rug); lucido = 0.48; alta = fine * 0.3 + media * 0.2 + smoothstep(0.0, 0.4, colpi) * 0.5;
	}

	// spigoli consumati, pieghe piene di sporco (mai nere: di notte la casa diventava una sagoma)
	c = mix(c, c * 1.34 + 0.026, smoothstep(0.40, 0.95, spigolo) * (0.35 + 0.65 * media) * segno_spigolo);
	c *= mix(fondo, vec3(1.0), smoothstep(0.08, 0.80, pieghe));
	float fiocca = 0.0;
	if (neve > 0.0 && m != 7 && m != 14 && m != 12) {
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
	vec3 toccata = mix(c, vec3(dot(c, vec3(0.34, 0.48, 0.18))) * vec3(1.12, 1.0, 0.86), 0.38) + 0.014;
	vec3 lume = ((m == 7 || m == 14 || (m == 12 && a > 0.8)) ? 0.10 : 1.0) * toccata * lume_colore * (UV2.x * UV2.x * 0.55 + UV2.x * 0.45) * lume_forza * mix(lume_giorno, trema, n_);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	// di notte: un filo di cielo su tutto, sennò quel che sta sotto le gronde e dietro le case è nero
	vec3 cielo_su_scuro = (vec3(0.026, 0.036, 0.074) * (0.25 + 0.75 * pieghe) * (0.62 + 0.38 * n.y) + c * vec3(0.030, 0.042, 0.090) * (0.35 + 0.65 * pieghe)) * notte;
	EMISSION = lume + cielo_su_scuro + luce_sua * mix(luce_giorno, 1.0, n_) + vec3(0.30, 0.40, 0.85) * bordo * notte * 0.12 * (0.3 + 0.7 * pieghe) * (0.45 + 0.55 * clamp(n.y + 0.5, 0.0, 1.0));
}

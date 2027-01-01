shader_type spatial;
// Il pavimento della Forgia: si cammina sul ventre del drago. Piastre larghe che si coprono una con l'altra, consumate in mezzo dal passaggio, rattoppate con lastre di ferro battuto;
// ogni ala ha il suo (`motivo`): 0 il ventre nudo, 4 lamiere azzurre e rame (i mantici), 5 il ventre coperto di scorie (la fonderia), 6 ossidiana (il ponte e l'isola).
// Nella prima sala, che è la bocca, in mezzo corre la lingua. Niente disegni di luce: dove prima ce n'era uno adesso c'è una cosa vera, e il pavimento ha il buco: il pozzo sotto
// la grata (`buco`), le canalette lungo i lati (`canali`). La luce fra una piastra e l'altra c'è solo vicino al fuoco: larga lì, un filo più in là, poi niente.
// Dalla mesh (Cripta._mesh_pavimento): UV = metri dal centro della stanza, UV2 = mezze misure, COLOR.r = tipo (0 corridoio, 0.2 sala, 0.4 bivio, 0.6 boss, 0.8 ponte, 1 tesoro).
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/forgia.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.25, 0.24, 0.27);
uniform vec3 brace : source_color = vec3(1.0, 0.36, 0.08);
uniform vec4 altra_brace = vec4(0.0);  // le pareti a x minore di w (metri della pianta) hanno questa: i Mantici dalla parte del lago (lineare; tutto 0 = non c'è)
uniform vec3 colore_ferro : source_color = vec3(0.285, 0.265, 0.240);
uniform vec3 colore_rame : source_color = vec3(0.43, 0.26, 0.14);
uniform vec3 carne : source_color = vec3(0.42, 0.15, 0.17);
uniform int motivo = 0;
uniform float canali = 0.0;         // 1 = lungo i lati lunghi delle sale corre una canaletta (la forma è `canale`, in sale_forgia.py: larga 1,09)
uniform vec3 origine = vec3(0.0);
uniform vec4 buco = vec4(0.0);      // il pozzo: x, z, raggio
uniform vec4 lingua = vec4(0.0);    // la sala della bocca: centro x, da z, a z, mezza sala (0 = non c'è)
uniform vec4 fuoco = vec4(0.0);     // un fuoco che rischiara il pavimento (il focolare, il pozzo): x, z, fin dove, quanto
uniform vec3 freddo : source_color = vec3(0.46, 0.62, 1.0);        // l'aria fra un fuoco e l'altro
uniform float fondo = 0.30;         // quanta ce n'è
uniform float specchio = 0.30;      // quanto si specchiano i lumi e le pareti
uniform float gelo = 0.0;           // la brina che arriva dai polmoni, dalla parte di +x (i Mantici)

varying vec3 mondo;
varying float tipo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tipo = COLOR.r;
}

// Le piastre del ventre: larghe `lx`, una ogni `ly`; la punta guarda verso il cuore. Ogni punto è della piastra che gli sta sopra.
// da = metri dal suo orlo, sotto = metri dall'orlo di quella che la copre, u = di lato (-1…1), id = il suo numero
void piastre(vec2 s, float lx, float ly, float scende, out float da, out float sotto, out float u, out float id) {
	float j = floor(s.y / ly);
	da = 0.0; sotto = 9.0; u = 0.0; id = 0.0;
	for (float k = 1.0; k >= -1.0; k -= 1.0) {
		float jj = j + k, x = s.x / lx + 0.5 * mod(jj, 2.0), i = floor(x), uu = (fract(x) - 0.5) * 2.0;
		float orlo = jj * ly + scende * uu * uu + 0.16 * (h21(vec2(i, jj)) - 0.5) + 0.05 * (rum(vec2(s.x * 1.9, jj * 7.0)) - 0.5);
		if (s.y >= orlo) { da = s.y - orlo; id = h21(vec2(i + 3.0, jj)); u = uu; break; }
		sotto = min(sotto, orlo - s.y);
	}
}

// Lamiere chiodate: orlo.x = metri dal bordo, orlo.y = chiodo (0…1); id per lamiera
vec2 lamiere(vec2 s, vec2 misura, out float id, out vec2 dentro) {
	float j = floor(s.y / misura.y), x = s.x / misura.x + 0.5 * mod(j, 2.0) + 0.13 * h21(vec2(j, 1.0)), i = floor(x);
	id = h21(vec2(i, j + 5.0));
	dentro = vec2((fract(x) - 0.5) * misura.x, (fract(s.y / misura.y) - 0.5) * misura.y);
	vec2 o = misura * 0.5 - abs(dentro);
	vec2 passo = vec2(misura.x / floor(misura.x / 0.48), misura.y / floor(misura.y / 0.48));
	vec2 fila = abs(fract(o / passo + 0.5) - 0.5) * passo;
	float c1 = length(vec2(o.x - 0.10, fila.y)), c2 = length(vec2(fila.x, o.y - 0.10));
	return vec2(min(o.x, o.y), smoothstep(0.042, 0.028, min(c1, c2)));
}

void fragment() {
	vec2 s = mondo.xz - origine.xz;
	if (buco.z > 0.0 && distance(s, buco.xy) < buco.z) discard;
	bool in_bocca = lingua.w > 0.0 && abs(s.x - lingua.x) < lingua.w + 0.1 && s.y > lingua.y - 0.1 && s.y < lingua.z + 0.1;
	// quanto si è lontani dalla canaletta più vicina (e il buco dove sta lei)
	float dal_fuoco = 99.0;
	if (canali > 0.0 && tipo > 0.1 && tipo < 0.7 && !in_bocca) {
		bool lungo_z = UV2.y >= UV2.x;
		vec2 e = lungo_z ? UV : UV.yx, mezze = lungo_z ? UV2 : UV2.yx;
		vec2 d = vec2(abs(abs(e.x) - (mezze.x - 2.6)) - 0.56, abs(e.y) - (mezze.y - 3.5));
		if (max(d.x, d.y) < 0.0) discard;
		dal_fuoco = length(max(d, 0.0));
	}
	// `passo` = quanti metri di pavimento copre un punto dello schermo: le righe sottili si allargano e si spengono con lui, sennò di lontano diventano tratteggi che sfarfallano
	float passo = max(length(dFdx(mondo.xz)), length(dFdy(mondo.xz))), vicino = smoothstep(0.022, 0.006, passo), medio = smoothstep(0.055, 0.016, passo);
	float fiato = respiro(mondo), nube = fbm(s * 0.55), grana = rum(s * 7.0), fine = rum(s * 11.0);
	vec3 c = vec3(0.0), luce = vec3(0.0);
	float ruvido = 0.6, metallo = 0.0, h = 0.0;
	vec2 lato = UV2 - abs(UV);                                    // metri dai bordi della stanza
	float bordo = min(lato.x, lato.y);
	// dove passa la gente è liscio e chiaro; lungo i muri si ferma la fuliggine
	float passaggio = smoothstep(0.6, 4.5, bordo) * (0.55 + 0.45 * nube);

	if (motivo == 6) {
		// ---- ossidiana: lastre di vetro nero spezzate, una più chiara e una più scura, coi cerchi del colpo che le ha staccate; le fughe sono sottili e buie, scheggiate. Solo contro
		// l'orlo, dove sotto c'è il lago, un filo è rosso. (Con le crepe accese dappertutto non si capiva dove finiva il pavimento e cominciava la lava.)
		vec2 sg = s + 0.6 * vec2(rum(s * 0.6), rum(s * 0.6 + 5.0)) + 0.10 * vec2(rum(s * 2.7), rum(s * 2.7 + 9.0)), cr = celle(sg * 0.44); float dal_bordo = cr.x * 1.13;          // metri dalla fuga
		float fuga = smoothstep(0.050 + passo * 0.5, 0.022, dal_bordo) * 0.050 / (0.050 + passo * 0.5), scheggia = smoothstep(0.115, 0.095, dal_bordo + 0.11 * rum(s * 5.3) + 0.03 * rum(s * 17.0)) * (1.0 - fuga);
		float da_un_angolo = length(fract(s * 0.31 + cr.y) - 0.5), onda = sin(da_un_angolo * (30.0 + 16.0 * cr.y) + cr.y * 20.0) * smoothstep(0.62, 0.10, da_un_angolo), velo = smoothstep(0.35, 0.75, fbm(s * 0.8 + 3.0));
		c = colore * (0.50 + 0.52 * cr.y + 0.26 * (nube - 0.5)) * (0.94 + 0.07 * onda * medio) * (0.92 + 0.12 * fine * vicino);
		c = mix(c, c * vec3(0.72, 0.62, 0.56), velo * 0.6); c = mix(c, colore * vec3(2.1, 1.80, 1.45), scheggia * 0.42);
		c *= 1.0 - 0.86 * fuga;
		float caldo_ = smoothstep(2.3, 0.2, bordo + 1.8 * (rum(s * 0.55 + 21.0) - 0.45)), filo = mix(0.006, 0.026, caldo_);
		ruvido = 0.24 + 0.20 * nube + 0.16 * cr.y + 0.2 * scheggia; h = (-fuga * 0.030 - scheggia * 0.012 + (cr.y - 0.5) * 0.016 * (1.0 - fuga) + onda * 0.0025) * medio;
		luce += brace * exp(-dal_bordo / (filo + passo * 0.4)) * filo / (filo + passo * 0.4) * caldo_ * (0.20 + 0.80 * fiato);
	} else if (motivo == 4) {
		// ---- la Galleria dei Mantici: lastre di ghisa chiodate, liste di rame fra una e l'altra. (Azzurre anche loro, la sala era una tinta sola.)
		float id; vec2 in_; vec2 o = lamiere(s, vec2(2.6, 1.7), id, in_);
		float lista = smoothstep(0.052 + passo, 0.040, o.x) * 0.05 / (0.05 + passo * 0.8), botte = rum(in_ * 1.9 + id * 30.0), colpi = rum(s * 6.1), riga = rum(vec2(in_.x * 3.0 + id * 9.0, in_.y * 46.0));
		c = colore * (0.66 + 0.30 * (id - 0.5) + 0.16 * (botte - 0.5) + 0.20 * passaggio) * (0.90 + 0.10 * colpi * medio + 0.10 * grana * vicino);
		c = mix(c, c * vec3(1.25, 0.95, 0.70), step(0.70, id) * 0.8); c *= 0.72 + 0.56 * smoothstep(0.36, 0.64, nube);
		c = mix(c, colore * 1.7, smoothstep(0.62, 0.78, riga) * vicino * 0.10 * passaggio);
		c = mix(c, vec3(0.105, 0.046, 0.021) * (0.6 + 0.8 * grana), smoothstep(0.34, 0.04, o.x) * smoothstep(0.42, 0.72, rum(s * 3.3 + id * 7.0)) * 0.55);
		vec3 rame = colore_rame * (0.42 + 0.42 * grana); rame = mix(rame, vec3(0.045, 0.092, 0.066), smoothstep(0.40, 0.66, rum(s * 1.7)) * 0.8);
		float c_e = smoothstep(0.40, 0.46, rum(vec2(dot(s, vec2(0.75, 0.61)) * 0.9, 4.0 + id * 0.001)) + 0.05 * (grana - 0.5)); rame = mix(colore * 0.20, rame, c_e);          // dove la lista è saltata resta la fuga
		o.y *= medio; c = mix(c, rame, lista); c = mix(c, colore * 1.7, o.y * 0.6);
		metallo = 0.35; ruvido = mix(0.52 - 0.18 * passaggio, 0.38, lista) + 0.16 * botte; h = (botte - 0.5) * 0.022 + (lista * 0.012 + o.y * 0.018) * medio;
	} else {
		// ---- il ventre: piastre larghe quasi quattro metri
		float da, sotto, u, id;
		piastre(s, 3.8, 1.32, 0.62, da, sotto, u, id);
		// ferro e corno: scure verso dove si infilano, chiare e lisce sull'orlo di mezzo, dove passa la gente; colpi, graffi, tre o quattro archi di crescita appena segnati e una
		// chiglia bassa in mezzo. (A nuvole pareva marmo viola; a righe fitte un'impronta digitale.)
		float macchia = rum(s * 1.1 + id * 5.0), colpi = rum(s * 5.3 + id * 9.0), storto = 0.30 * (rum(s * vec2(0.8, 1.1)) - 0.5), giro = (da + storto) * (2.3 + 0.8 * id), onda = 0.5 + 0.5 * cos(giro * 6.2832);
		float arco = smoothstep(0.55, 0.85, onda) * step(0.40, h21(vec2(floor(giro + 0.5), id * 31.0))) * smoothstep(0.075, 0.025, passo), consumo = smoothstep(1.05, 0.05, da + 0.35 * (macchia - 0.5)) * (1.0 - 0.60 * u * u) * (0.45 + 0.55 * passaggio);
		float taglio = smoothstep(0.075 + passo, 0.040, da + 0.07 * (rum(s * vec2(5.0, 2.2)) - 0.35)) * 0.07 / (0.07 + passo * 0.9), ombra = smoothstep(0.02, 0.24 + passo, sotto), chiglia = exp(-pow(u / 0.06, 2.0)) * smoothstep(1.2, 0.1, da);
		c = colore * (0.46 + 0.48 * consumo + 0.34 * (id - 0.5)) * (1.0 - 0.26 * arco) * (0.72 + 0.46 * macchia) * (0.78 + 0.34 * colpi * medio + 0.14 * grana * vicino);
		c = mix(c, vec3(0.085, 0.036, 0.016) * (0.45 + 0.9 * grana), smoothstep(0.54, 0.64, fbm(s * 0.8 + id * 9.0)) * 0.55);          // ruggine, a chiazze
		c = mix(c, c * vec3(1.16, 0.94, 0.74), step(0.66, id) * 0.7);
		c = mix(c, colore * vec3(2.05, 1.80, 1.42), max(taglio * (0.40 + 0.45 * passaggio), chiglia * 0.14 * passaggio));
		c *= mix(0.22, 1.0, mix(ombra, 0.86, smoothstep(0.05, 0.16, passo)));
		// l'orlo di sopra finisce smussato: il gradino sta in quattro dita, non in un punto solo
		ruvido = mix(0.60, 0.34, max(taglio, consumo * 0.9)) + 0.12 * colpi; h = (-min(da, 1.4) * 0.045 * smoothstep(0.0, 0.05 + passo, sotto) + arco * 0.003 + (colpi - 0.5) * 0.005) * medio;
		// la luce nelle fughe: vicino alla canaletta (o al focolare) larga, poi un filo, poi niente
		float vivo = max(exp(-dal_fuoco / 1.5), smoothstep(0.66, 0.92, rum(s * 0.13 + 7.0) + 0.08 * (id - 0.5)) * 0.7);
		if (fuoco.w > 0.0) vivo = max(vivo, smoothstep(1.0, 0.35, distance(s, fuoco.xy) / fuoco.z) * 0.9);
		vivo *= smoothstep(0.20, 0.55, rum(vec2(u * 2.3 + id * 17.0, id * 40.0)));                  // un orlo sì, uno no
		float filo = mix(0.010, 0.060, vivo); luce += brace * exp(-sotto / (filo + passo * 0.5)) * filo / (filo + passo * 0.4) * vivo * (0.25 + 0.75 * fiato);
		// ogni tanto una lastra dei fabbri, di ferro battuto: ammaccata a martellate, storta, bruciata; i chiodi, grossi, solo lungo l'orlo, e qualcuno manca; a una su due manca un angolo,
		// alle altre si è alzato. (Coi bottoni in fila pareva la lamiera antiscivolo di un'officina.)
		float idl; vec2 in_; lamiere(s + vec2(0.7, 0.4), vec2(2.5, 1.7), idl, in_);
		if (idl > (motivo == 5 ? 0.87 : 0.93) && !in_bocca) {
			float a1 = h21(vec2(idl * 91.0, 3.0)), a2 = h21(vec2(idl * 57.0, 8.0)), gira = (a1 - 0.5) * 0.22;
			vec2 mezza = vec2(1.13 - 0.34 * a2, 0.74 - 0.20 * a1), pl = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * in_, ol = mezza - abs(pl), verso = vec2(a1 > 0.5 ? 1.0 : -1.0, a2 > 0.5 ? 1.0 : -1.0);
			float orlo = min(ol.x, ol.y) - 0.034 * rum(s * 4.1 + idl * 11.0) - 0.014 * rum(s * 13.0), al_angolo = dot(mezza - pl * verso, vec2(0.7071)), alzato = 0.0;
			if (fract(a1 * 7.0) < 0.5) orlo = min(orlo, al_angolo - 0.20 - 0.16 * rum(s * 5.3 + idl * 3.0) - 0.05 * rum(s * 17.0));
			else alzato = smoothstep(0.62, 0.04, al_angolo);
			// l'ombra che fa sulla pietra: larga dove l'angolo si è alzato
			c *= mix(0.34, 1.0, smoothstep(0.0, 0.055 + 0.10 * alzato + passo, -orlo));
			float qui = smoothstep(-passo * 0.4, passo * 0.4 + 0.001, orlo);
			if (qui > 0.0) {
				float conca = rum(pl * 3.0 + idl * 13.0 + 0.5 * rum(pl * 2.0)), botte = rum(pl * 6.4 + idl * 5.0), nube_l = fbm(pl * 1.7 + idl * 20.0), bruciato = smoothstep(0.50, 0.68, rum(pl * 1.5 + idl * 31.0)), alone = smoothstep(0.36, 0.52, rum(pl * 1.5 + idl * 31.0)) * (1.0 - bruciato);
				// ammaccata: conche larghe un palmo e mezzo, senza orlo (a celle, coi bordi netti, pareva un selciato)
				vec3 f = colore_ferro * (0.44 + 0.46 * nube_l) * (1.0 + (0.26 * (conca - 0.5) + 0.12 * (botte - 0.5)) * medio);
				f = mix(f, f * vec3(1.15, 0.86, 0.74), alone * 0.7); f = mix(f, vec3(0.034, 0.031, 0.034) * (0.7 + 0.6 * grana), bruciato * 0.75);
				f = mix(f, vec3(0.105, 0.046, 0.021) * (0.6 + 0.8 * grana), smoothstep(0.26, 0.03, orlo) * smoothstep(0.42, 0.66, rum(s * 3.1)) * 0.55);
				// i chiodi: uno ogni mezzo metro, a mano
				vec2 dentro_ = mezza - 0.115, quanti = max(round(2.0 * dentro_ / 0.52), vec2(1.0)), pas = 2.0 * dentro_ / quanti, num = clamp(round((pl + dentro_) / pas), vec2(0.0), quanti);
				vec2 su_x = vec2(-dentro_.x + num.x * pas.x, sign(pl.y) * dentro_.y), su_y = vec2(sign(pl.x) * dentro_.x, -dentro_.y + num.y * pas.y), quale = distance(pl, su_x) < distance(pl, su_y) ? su_x : su_y;
				float caso_c = h21(quale * 3.7 + idl), dc = distance(pl, quale + 0.024 * (vec2(caso_c, fract(caso_c * 9.0)) - 0.5)), rc = 0.040 + 0.012 * fract(caso_c * 5.0), chiodo = smoothstep(rc, rc * 0.62, dc) * medio, c_e = step(0.20, caso_c);
				f = mix(f, mix(vec3(0.020), colore_ferro * 1.10, c_e), chiodo * 0.85); f *= 1.0 - 0.45 * smoothstep(rc * 1.9, rc, dc) * (1.0 - chiodo) * medio;
				f = mix(f, colore_ferro * 1.70, smoothstep(0.034 + passo, 0.004, orlo) * 0.45);
				c = mix(c, f, qui); luce *= 1.0 - qui; metallo = 0.42 * qui * (1.0 - bruciato); ruvido = mix(ruvido, 0.40 + 0.22 * nube_l + 0.25 * bruciato, qui);
				h = mix(h, (0.022 + alzato * 0.050 + ((conca - 0.5) * 0.020 + (botte - 0.5) * 0.007) * medio + chiodo * mix(-0.016, 0.020, c_e)) * smoothstep(0.10, 0.03, passo), qui);
			}
		}
		if (motivo == 5) {
			// la fonderia: scorie sparse, e gli schizzi di metallo che si sono freddati per terra
			float grumi = fbm(s * 3.1 + 2.0), bolle = rum(s * 10.0), scoria = smoothstep(0.50, 0.80, fbm(s * 0.9 + 4.0) + 0.22 * (grumi - 0.5));
			c = mix(c, vec3(0.062, 0.055, 0.057) * (0.55 + 0.75 * grumi + 0.30 * bolle * medio), scoria * 0.72); h += scoria * (0.020 * grumi + 0.007 * bolle) * medio; ruvido = mix(ruvido, 0.46 + 0.30 * bolle, scoria);
			vec2 gc = floor(s * 1.35), gf = fract(s * 1.35) - 0.5; float gi = h21(gc + 7.0); vec2 gp = vec2(h21(gc + 1.0), h21(gc + 2.0)) * 0.5 - 0.25;
			float r_ = length((gf - gp) * vec2(1.0, 1.0 + gi)) + 0.07 * (rum(s * 7.0) - 0.5), goccia = smoothstep(0.17, 0.13, r_ + 0.12 * gi) * step(0.87, gi);
			c = mix(c, vec3(0.30, 0.17, 0.050) * (0.55 + 0.6 * grana), goccia); metallo = mix(metallo, 0.75, goccia); ruvido = mix(ruvido, 0.30, goccia); h += goccia * 0.020 * medio;
			luce += goccia * step(0.965, gi) * rovente(0.55 + 0.15 * fiato) * 0.9;
		}
	}
	if (in_bocca) {
		// ---- il pavimento della bocca: carne impietrita, a pieghe grosse che corrono ai lati della lingua (lei è scolpita, `lingua` in sale_forgia.py) e le girano attorno; in fondo a
		// qualcuna si è fermata l'acqua. La neve soffiata da fuori finisce due metri dopo la soglia, con un orlo vero.
		float x = s.x - lingua.x, da_soglia = s.y - lingua.y, q = clamp((da_soglia - 1.25) / 14.75, 0.0, 1.0), punta = clamp(q / 0.17, 0.0, 1.0);
		float larga = (1.95 + 0.42 * q) * sqrt(max(1.0 - (1.0 - punta) * (1.0 - punta), 0.0)), lontano = da_soglia > 1.25 ? abs(x) - larga : length(vec2(x, 1.25 - da_soglia));
		// le pieghe: grosse un passo e mezzo, morbide, che si perdono e si riprendono (strette, scure e tutte uguali erano strisce di tigre)
		float mossa = fbm(s * 0.34 + 5.0), giro = lontano * 0.62 + 2.3 * (mossa - 0.5) + 0.30 * (rum(vec2(da_soglia * 0.7, sign(x) * 4.0 + 9.0)) - 0.5), si = sin(giro * PI), onda = sqrt(si * si + 0.012), tiene = smoothstep(0.30, 0.62, fbm(s * vec2(0.5, 0.28) + 31.0));
		float gonfio = mix(0.82, pow(onda, 0.75), tiene), valle = (1.0 - smoothstep(0.0, 0.60, onda)) * tiene;
		float n3 = fbm(s * 1.5), larga_n = fbm(s * 0.55 + 13.0), grinze = rum(vec2(giro * 6.0 + 1.2 * n3, da_soglia * 1.3 + 3.0)), vena = smoothstep(0.110, 0.0, abs(rum(s * 1.9 + 0.8 * n3) - 0.5)) * smoothstep(0.40, 0.65, rum(s * 0.8 + 40.0)), bozze = fbm(s * 3.4 + 0.8 * n3);
		c = carne * (0.52 + 0.50 * n3 + 0.40 * larga_n) * (0.88 + 0.18 * grinze) * (0.90 + 0.18 * grana) * mix(vec3(0.30, 0.17, 0.17), vec3(1.0), smoothstep(0.05, 0.80, gonfio)) * (0.86 + 0.28 * bozze);
		c = mix(c, carne.r * vec3(1.15, 0.62, 0.34), smoothstep(0.80, 1.0, gonfio) * smoothstep(0.42, 0.56, larga_n) * 0.42); c = mix(c, carne * vec3(0.26, 0.11, 0.17), vena * 0.62);
		c *= mix(0.22, 1.0, smoothstep(-0.05, 0.55, lontano));                                             // l'ombra al piede della lingua
		float pozza = smoothstep(0.25, 0.70, valle + 0.35 * (fbm(s * 1.3 + 2.0) - 0.4)) * smoothstep(0.50, 0.64, fbm(s * 0.5 + 21.0)) * smoothstep(2.6, 4.0, da_soglia);
		c *= 1.0 - 0.28 * pozza; ruvido = mix(0.30 + 0.24 * n3, 0.07, pozza); luce = vec3(0.0); metallo = 0.0;
		h = (gonfio * 0.120 + (bozze - 0.5) * 0.060 + (grinze - 0.5) * 0.018 + vena * 0.005) * (1.0 - pozza) * smoothstep(0.11, 0.03, passo);
		float falda = da_soglia - 1.55 - 1.9 * (fbm(s * vec2(0.55, 0.75) + 9.0) - 0.42) - 0.35 * (rum(s * 2.1 + 3.0) - 0.5) + 0.10 * x * x * 0.4, neve = smoothstep(0.05 + passo, -0.05, falda), alta_n = clamp(-falda * 0.9, 0.0, 1.0);
		float soffio = fbm(s * vec2(1.2, 2.1) + 4.0); c = mix(c * mix(0.45, 1.0, smoothstep(0.0, 0.35, falda)), mix(vec3(0.165, 0.175, 0.195), vec3(0.38, 0.39, 0.39), smoothstep(0.30, 0.72, soffio)) * (0.72 + 0.28 * alta_n) * (0.92 + 0.14 * grana), neve);
		ruvido = mix(ruvido, 0.80, neve); h = mix(h, 0.055 * sqrt(alta_n) + 0.030 * soffio, neve * smoothstep(0.11, 0.03, passo));
	}
	// il chiarore della canaletta e del focolare sulla pietra
	luce += c * (altra_brace.w > 0.0 && s.x < altra_brace.w ? altra_brace.rgb : brace) * (1.5 * exp(-dal_fuoco / 0.75) + 0.80 * exp(-dal_fuoco / 3.4)) * (0.75 + 0.35 * fiato);
	if (fuoco.w > 0.0) { float d = distance(s, fuoco.xy) / fuoco.z; luce += c * brace * fuoco.w * pow(max(1.0 - d, 0.0), 2.0) * (0.80 + 0.30 * fiato); }
	// fuliggine contro i muri, polvere a chiazze
	c *= mix(0.50, 1.0, smoothstep(0.0, 1.3, bordo + 0.8 * (nube - 0.5)));
	c = mix(c, vec3(0.085, 0.070, 0.066), smoothstep(0.55, 0.85, rum(s * 0.8 + 11.0) * 0.6 + 0.4 * fine) * 0.35 * (1.0 - passaggio) * (in_bocca ? 0.0 : 1.0));

	if (gelo > 0.0 && tipo > 0.1 && tipo < 0.3) {
		// la brina che scende dai polmoni e si allarga a lingue sul ferro
		float g_ = gelo * smoothstep(5.2, 0.4, UV2.x - UV.x + 3.6 * (fbm(s * 0.7) - 0.5) + 1.2 * (rum(s * 2.6) - 0.5));
		// a felci, e più rada dove si cammina: stesa dappertutto pareva una fila di mattonelle bianche
		float felci = fbm(s * vec2(2.3, 1.1) + 1.7 * rum(s * 1.3)); g_ *= 0.40 + 0.60 * smoothstep(0.38, 0.62, felci);
		c = mix(c, vec3(0.215, 0.240, 0.235) * (0.50 + 0.90 * felci) * (0.80 + 0.36 * grana), g_ * 0.56); ruvido = mix(ruvido, 0.70, g_); metallo *= 1.0 - g_;
	}
	NORMAL = rilievo(NORMAL, VERTEX, h, 1.0);
	// ---- la luce delle sale, dipinta: i lumi, il freddo che resta fra l'uno e l'altro, i muri che si specchiano nella pietra lucidata dai passi
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - mondo);
	vec3 ne = normalize(vec3(n.x * 3.5, n.y, n.z * 3.5));          // i gradini fra le piastre sono bassi: per la luce di striscio contano di più
	vec3 lucido, chiaro = lumi_sala(vec3(s.x, mondo.y, s.y), ne, normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.3)), v, clamp(ruvido, 0.0, 1.0), lucido);
	vec2 al_muro = lato.x < lato.y ? vec2(sign(UV.x) * lato.x, 0.0) : vec2(0.0, sign(UV.y) * lato.y);          // la parete più vicina: il suo respiro arriva fin qui
	vec3 piede = mondo + vec3(al_muro.x, 0.0, al_muro.y);
	vec3 brace_piede = altra_brace.w > 0.0 && piede.x - origine.x < altra_brace.w ? altra_brace.rgb : brace;
	vec2 al_piede = fiati(vec2(piede.x + piede.z - origine.x - origine.z, 1.6));
	chiaro += brace_piede * al_piede.x * (0.20 + 0.80 * al_piede.y) * (0.95 * exp(-bordo / 1.2) + 0.40 * exp(-bordo / 4.2));
	float scaldato = clamp(dot(chiaro, vec3(1.0)), 0.0, 1.0);
	chiaro += freddo * fondo * pow(max(dot(ne, vec3(-0.46, 0.80, -0.38)), 0.0), 1.4) * 1.35 * (1.0 - 0.7 * scaldato);
	// dove il raggio che rimbalza tocca la parete, la brace fra le scaglie c'è se c'è lì (la stessa formula del muro)
	vec3 r = reflect(-v, normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.5)));
	vec2 fin = (sign(r.xz) * UV2 - UV) / (sign(r.xz) * max(abs(r.xz), vec2(0.001)));
	float t = clamp(min(fin.x, fin.y), 0.0, 60.0), su_ = t * max(r.y, 0.0);
	vec3 la = mondo + r * t;
	vec3 brace_la = altra_brace.w > 0.0 && la.x - origine.x < altra_brace.w ? altra_brace.rgb : brace;
	vec2 di_la = fiati(vec2(la.x + la.z - origine.x - origine.z, su_));
	float radente = 0.05 + 0.95 * pow(1.0 - clamp(v.y, 0.0, 1.0), 4.0), liscio = 1.0 - 0.75 * clamp(ruvido, 0.0, 1.0);
	luce += c * chiaro + (lucido * (0.12 + 0.88 * radente) * 0.9 + brace_la * di_la.x * (0.20 + 0.80 * di_la.y) * radente * 1.2) * liscio * specchio * mix(vec3(1.0), c * 4.0, 0.5);
	ALBEDO = c;
	METALLIC = metallo;
	ROUGHNESS = clamp(ruvido, 0.08, 1.0);
	SPECULAR = 0.5;
	EMISSION = luce;
}

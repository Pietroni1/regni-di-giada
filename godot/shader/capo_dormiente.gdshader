shader_type spatial;
// Il Dormiente del Lago (tools/effetti/gigante_dormiente.py): dormiva sul fianco, mezzo dentro e mezzo fuori dall'acqua. La sua sinistra (x > 0) l'ha levigata il lago: marmo chiaro
// con le vene, la veste ancora dipinta di turchese e d'oro, le righe lasciate dall'acqua anno dopo anno. La destra è un'isola: roccia mangiata dalla pioggia, licheni, muschio, un pino,
// una cappella. Dentro non c'è pietra ma il cielo capovolto: lo si vede nelle crepe, nelle giunture e, alla fine, negli occhi. Sta fermo lontano, come un cielo vero, comunque lui si muova.
// mat: 0 pietra nuda, 1 muschio, 2 legno, 3 capelli di pietra, 4 oro, 5 felci, 6 aghi di pino, 7 la lanterna, 9 madreperla, 10 tegole, 11 la veste, 12 lacca rossa, 13 corda.
render_mode diffuse_burley, cull_disabled;

#include "res://shader/cotto_comune.gdshaderinc"

uniform float taglia = 2.35;                                        // quanto è ingrandito nel mondo: i rilievi sono in metri
uniform vec3 marmo : source_color = vec3(0.56, 0.57, 0.50);
uniform vec3 roccia : source_color = vec3(0.42, 0.38, 0.33);
uniform vec3 turchese : source_color = vec3(0.05, 0.23, 0.25);
uniform vec3 muschio : source_color = vec3(0.19, 0.265, 0.08);
uniform vec3 lacca : source_color = vec3(0.50, 0.10, 0.06);

// il capo, come in gigante_dormiente.py: dove sta, com'è girato, quanto è ingrandito rispetto a una persona
const vec3 CAPO = vec3(0.010, 2.618, 0.078);
const mat3 INCLINA = mat3(vec3(0.98583, -0.14386, -0.08631), vec3(0.15491, 0.97808, 0.13917), vec3(0.06439, -0.15057, 0.98650));
const float GRANDE = 1.86;

// Il cielo che ha dentro. `d`: da che parte si guarda (nel mondo).
vec3 cielo_dentro(vec3 d, Punto o) {
	float su = d.y * 0.5 + 0.5, nube = fbm3(d * vec3(2.6, 4.2, 2.6) + vec3(TIME * 0.020, 3.0, TIME * 0.013));
	vec3 c = mix(vec3(0.012, 0.030, 0.150), vec3(0.010, 0.170, 0.260), su);
	c = mix(c, vec3(0.060, 0.360, 0.470), smoothstep(0.48, 0.80, nube) * 0.75);
	c += vec3(0.150, 0.035, 0.240) * smoothstep(0.52, 0.78, fbm3(d * 3.1 + 19.0)) * 0.55;
	for (int i = 0; i < 2; i++) {
		vec3 g = d * (26.0 + 19.0 * float(i)) + 7.0 * float(i), casa = floor(g), f = fract(g) - 0.5 - 0.6 * (vec3(h31(casa), h31(casa + 3.0), h31(casa + 8.0)) - 0.5);
		float chi = h31(casa + 21.0), lume = step(0.62, chi) * smoothstep(0.17, 0.02, length(f)) * (0.55 + 0.45 * sin(TIME * (1.1 + 2.0 * chi) + chi * 40.0));
		c += mix(vec3(0.75, 0.92, 1.0), vec3(1.0, 0.86, 0.62), step(0.90, chi)) * lume * 0.95;
	}
	return c + vec3(0.050, 0.240, 0.300) * smoothstep(0.35, 1.0, o.pieghe) * 0.60;                         // sull'orlo la luce esce
}

// Quanto si è lontani dall'orlo ricamato della veste: x = lungo l'orlo (in disegni), y = di traverso (0…1 dentro alla fascia), z = 1 dentro.
vec3 fascia(vec3 p) {
	float f = 0.766 * (p.x - 0.105 - 0.05 * smoothstep(0.0, -0.2, p.z)) - 0.642 * (p.y - 2.420) - 0.035 * sin((p.y - 1.75) * 5.0);      // il lembo che attraversa il petto (_orlo_veste)
	if (p.y > 1.68 && abs(p.x) < 0.45) return vec3((0.642 * p.x + 0.766 * p.y + p.z) * 11.0, (f - 0.002) / 0.048, step(0.002, f) * step(f, 0.050));
	vec3 q = vec3(abs(p.x), p.y, p.z);
	if (q.x > 0.40 && p.y > 1.60) {                                                                       // l'orlo della manica
		vec3 a = vec3(0.4478, 2.3008, -0.008), v = vec3(0.7386, 1.7982, -0.0213) - a;
		float u = dot(q - a, v) / dot(v, v);
		return vec3(atan(q.z - a.z - v.z * u, dot(q - a - v * u, vec3(0.866, 0.5, 0.0))) * 3.2, (u - 0.835) / 0.070, step(0.835, u) * step(u, 0.905));
	}
	if (p.y < 0.60 && q.x > 0.05) {                                                                       // e quelli dei calzoni
		vec3 a = vec3(0.3329, 0.8538, 0.0301), v = vec3(0.3929, 0.1622, 0.0088) - a;
		float u = dot(q - a, v) / dot(v, v), an = atan(q.x - a.x - v.x * u, q.z - a.z - v.z * u), qui = 0.775 + 0.018 * cos(an * 8.0 + 1.0) - 0.030;
		return vec3(an * 3.5, (u - qui + 0.033) / 0.066, step(abs(u - qui), 0.033));
	}
	return vec3(0.0);
}

void pelle_dormiente(Punto o, inout Pelle s, bool davanti, vec3 sguardo) {
	if (!davanti || o.dentro > 0.5) {
		s.luce = cielo_dentro(sguardo, o) * (davanti ? mix(1.9, 2.6, notte) : 1.4);
		s.c = vec3(0.075, 0.110, 0.120) * (0.55 + 0.80 * o.media) * (1.0 - 0.85 * clamp(fuoco, 0.0, 1.0));       // quando il cielo se ne va resta la pietra bagnata
		s.crepe = 0.0;
		s.polvere = 0.0;
		s.nuda = 0.0;
		return;
	}
	vec3 c = s.c, q = o.q, p = o.p;
	float h = 0.0, passo = o.passo, vicino = o.vicino;
	float riva = p.x + 0.050 * (o.grande - 0.5) + 0.018 * (o.media - 0.5);                               // da che parte del pelo dell'acqua stava: sopra lo zero era sotto
	float sotto = smoothstep(-0.015, 0.035, riva);
	float cola = smoothstep(0.50, 0.66, fbm3(p * vec3(8.0, 0.9, 8.0) + vec3(0.0, TIME * 0.05, 3.0)));
	float bagnato = max(smoothstep(0.55, 0.12, p.y + 0.14 * (o.grande - 0.5)), cola * mix(0.35, 0.85, sotto));              // si è appena alzato: gocciola, e dove l'acqua corre la pietra è lustra
	s.polvere = 0.0;
	s.nuda = 0.10;
	s.met = 0.0;
	if (o.mat == 0 || o.mat == 3 || o.mat == 11) {
		// ---------------------------------------- la pietra. Quella dell'acqua: marmo lisciato, con le vene; quella dell'aria: grana grossa, colature, licheni
		float vena = smoothstep(0.050 + passo * 2.0, 0.0, abs(fbm3(q * vec3(2.1, 1.5, 2.1) + 0.9 * o.media) - 0.50)), vena2 = smoothstep(0.022 + passo * 3.0, 0.0, abs(fbm3(q * 4.6 + 31.0) - 0.47));
		vec3 liscia = marmo * (0.84 + 0.26 * o.grande) * (0.94 + 0.12 * o.media);
		liscia = mix(liscia, vec3(0.20, 0.34, 0.33), 0.50 * vena * (0.4 + 0.6 * o.media));
		liscia = mix(liscia, vec3(0.62, 0.47, 0.22), 0.35 * vena2);
		liscia *= mix(vec3(1.0), vec3(0.74, 0.90, 0.93), smoothstep(0.10, 0.60, p.x));                    // più giù, più il lago l'ha tinta
		float grana = fbm3(q * 24.0 + 5.0), riga = fbm3(p * vec3(12.0, 1.3, 12.0) + 7.0), macchia = smoothstep(0.600, 0.640, fbm3(q * 12.0 + 40.0) + 0.05 * (o.fine - 0.5)), macchia2 = smoothstep(0.625, 0.665, fbm3(q * 17.0 + 71.0) + 0.05 * (o.fine - 0.5) + 0.05 * (o.grande - 0.5));
		vec3 ruvida = roccia * (0.56 + 0.62 * grana) * (0.80 + 0.36 * o.grande);
		ruvida = mix(ruvida, ruvida * vec3(0.46, 0.45, 0.44), smoothstep(0.50, 0.68, riga) * 0.75);
		ruvida = mix(ruvida, vec3(0.37, 0.43, 0.31) * (0.8 + 0.4 * o.fine), macchia * 0.62);
		ruvida = mix(ruvida, vec3(0.50, 0.255, 0.045) * (0.7 + 0.5 * o.fine), macchia2 * (1.0 - macchia) * 0.62);
		c = mix(ruvida, liscia, sotto);
		h = mix(0.0045 * grana + 0.0014 * o.fine * vicino, 0.0006 * o.media, sotto);
		s.ruvida = mix(0.92, 0.44, sotto);
		s.lucido = mix(0.22, 0.42, sotto);
		if (o.mat == 11) {
			// la veste: turchese, consumata sugli spigoli; dalla parte dell'aria ne resta un'ombra. Gli orli erano d'oro, a onde
			float tiene = fbm3(q * 9.0 + 3.0) * 0.72 + 0.28 * rum3(q * 34.0) + 0.30 * (1.0 - o.pieghe) - 0.42 * smoothstep(0.30, 0.90, o.spigolo), soglia = mix(0.74, 0.235, sotto), orlo = 0.014 + passo * 1.5;
			float su = smoothstep(soglia - orlo, soglia + orlo, tiene);
			vec3 tinta = turchese * (0.58 + 0.72 * o.media) * (0.72 + 0.50 * o.pieghe) * mix(vec3(0.75, 0.66, 1.05), vec3(1.05, 1.04, 0.92), smoothstep(0.30, 0.66, o.grande + 0.25 * (p.y - 1.2)));
			// i cerchi della pioggia sul lago, ricamati: sono sfere attorno a punti sparsi, tagliate dal panno
			vec3 g = p * 3.6 + 5.0, casa = floor(g), sc = g - casa - 0.5 - 0.42 * (vec3(h31(casa), h31(casa + 5.0), h31(casa + 9.0)) - 0.5);
			float chi = h31(casa + 17.0), rg = length(sc), quanti = 0.20 + 0.20 * chi, anelli = smoothstep(0.30 + passo * 60.0, 0.10, abs(fract(rg * 11.0) - 0.5) * 1.6) * step(rg, quanti) * smoothstep(0.050, 0.075, rg);
			anelli = max(anelli, smoothstep(0.034, 0.026, rg)) * step(0.42, chi) * (1.0 - smoothstep(0.005, 0.014, passo)) * smoothstep(0.40, 0.62, 0.5 * o.media + 0.5 * o.pieghe);
			tinta = mix(tinta, vec3(0.30, 0.60, 0.56) * (0.7 + 0.5 * o.media), anelli * 0.60);
			s.ruvida = mix(s.ruvida, 0.58, su);
			s.lucido = mix(s.lucido, 0.34, su);
			h += 0.0008 * anelli * su * vicino;
			c = mix(c, tinta, su * mix(0.62, 0.94, sotto));
			vec3 f = fascia(p);
			if (f.z > 0.5) {
				float onda = abs(fract(f.x * 0.5) - 0.5) * 2.0, creste = sin(f.y * 9.0 + 5.0 * abs(sin(f.x * 3.14159)) - 1.0), bordo = smoothstep(0.17, 0.12, min(f.y, 1.0 - f.y));
				float disegno = max(bordo, smoothstep(0.0, 0.35, creste) * (1.0 - smoothstep(0.004, 0.012, passo)) + 0.45 * smoothstep(0.004, 0.012, passo));
				float resta = smoothstep(0.30, 0.42, tiene + 0.10 * sotto + 0.02 * onda) * mix(0.45, 1.0, sotto);
				c = mix(c, borchie * (0.70 + 0.55 * o.media), disegno * resta);
				s.met = 0.55 * disegno * resta;
				s.ruvida = mix(s.ruvida, 0.36, disegno * resta);
				h += 0.0016 * disegno * vicino;
			}
		} else if (o.mat == 3) {
			// i capelli: acqua di fiume diventata pietra
			vec3 w = (p - CAPO) * INCLINA / GRANDE;
			float an = atan(w.x, w.y - 0.02), ciocca = sin(an * 58.0 + 6.0 * sin((0.055 - w.z) * 26.0) + 3.0 * sin(an * 5.0)), si_legge = 1.0 - smoothstep(0.0016, 0.0060, passo);
			c = mix(c, vec3(0.10, 0.30, 0.38) * (0.65 + 0.7 * o.media), mix(0.30, 0.72, sotto) * (0.55 + 0.45 * (1.0 - o.spigolo)));
			c *= 1.0 + 0.24 * ciocca * si_legge;
			h += 0.0012 * ciocca * si_legge;
		} else {
			// il volto: la riga delle ciglia, un'ombra di colore sulle labbra. E gli occhi, quando si aprono
			vec3 w = (p - CAPO) * INCLINA / GRANDE;
			if (w.z > 0.055 && abs(w.x) < 0.075 && abs(w.y) < 0.10) {
				float ax = abs(w.x), u = (ax - 0.0345) / 0.0215, ciglia = smoothstep(0.0021, 0.0008, abs(w.y + 0.0088 - 0.0095 * u * u)) * smoothstep(1.12, 0.92, abs(u));
				float labbra = smoothstep(0.0275, 0.0200, length(vec2(w.x, (w.y + 0.0648) * 2.3))) * step(0.080, w.z), ciglio = smoothstep(0.0062, 0.0030, abs(w.y - 0.0262 + 9.5 * (ax - 0.034) * (ax - 0.034))) * smoothstep(0.066, 0.055, ax) * smoothstep(0.008, 0.016, ax);
				c = mix(c, vec3(0.52, 0.17, 0.14), labbra * 0.42);
				c = mix(c, vec3(0.05, 0.16, 0.19), max(ciglia * 0.88, ciglio * 0.34));
				float apre = smoothstep(0.845, 0.905, ferite);                                              // sotto il quindicesimo di vita, nell'ultima fase, è sveglio
				if (apre > 0.001 && w.z > 0.062) {
					vec2 e = vec2(ax - 0.0342, (w.y - 0.0006 - 0.136 * (ax - 0.0342)) / max(apre, 0.05));
					float mandorla = max(length(e + vec2(0.0, 0.0150)), length(e - vec2(0.0, 0.0170))) - 0.0262, dentro = smoothstep(0.0006, -0.0006, mandorla), r = length(vec2(e.x, e.y * apre) + vec2(-0.0015, 0.0008));
					vec3 cielo = cielo_dentro(sguardo, o) * 1.5 + vec3(0.10, 0.62, 0.80) * smoothstep(0.0125, 0.0085, r) + vec3(1.0, 0.94, 0.74) * (smoothstep(0.0066, 0.0054, r) - 0.75 * smoothstep(0.0062, 0.0050, length(vec2(e.x, e.y * apre) + vec2(-0.0040, -0.0014)))) * 1.5;
					c = mix(c, vec3(0.01, 0.02, 0.04), dentro);
					c = mix(c, vec3(0.04, 0.12, 0.15), smoothstep(0.0032, 0.0008, abs(mandorla)) * apre);
					s.luce += (cielo * dentro + vec3(0.05, 0.32, 0.42) * exp(-max(mandorla, 0.0) * 150.0) * (1.0 - dentro)) * apre * mix(1.1, 1.7, notte);
					s.ruvida = mix(s.ruvida, 0.08, dentro);
				}
			}
			s.lucido = mix(s.lucido, 0.55, sotto);
		}
		// le righe di livello: calcare chiaro e alga scura, fitte alla riva di sempre e più rade giù, dove il lago è sceso solo negli anni di secca
		float lv = riva * 34.0 / (1.0 + 3.2 * max(riva, 0.0)), quale = floor(lv), tra = abs(fract(lv) - 0.5), riga_l = smoothstep(0.30 + passo * 20.0, 0.10, tra) * smoothstep(-0.012, 0.004, riva) * smoothstep(0.52, 0.14, riva) * step(0.22, h21(vec2(quale, 3.0)));
		c = mix(c, h21(vec2(quale, 8.0)) > 0.52 ? vec3(0.74, 0.72, 0.62) * (0.8 + 0.3 * o.media) : vec3(0.10, 0.17, 0.10), riga_l * 0.62 * (0.45 + 0.55 * o.media));
		h += 0.0012 * riga_l * vicino;
		// l'alga che sale dai piedi, e la pietra bagnata: più scura e lustra
		float alga = smoothstep(0.55, 0.05, p.y + 0.30 * (o.grande - 0.5)) * smoothstep(0.40, 0.62, o.media + 0.15);
		c = mix(c, vec3(0.055, 0.135, 0.060) * (0.7 + 0.7 * o.media), alga * 0.60);
		c *= mix(1.0, 0.80, bagnato);
		s.ruvida = mix(s.ruvida, 0.20, bagnato * 0.75);
		s.lucido = mix(s.lucido, 0.55, bagnato);
	} else if (o.mat == 1) {
		// ---------------------------------------- il muschio: cuscini di un verde acceso, giallo in cima e quasi blu in fondo; da vicino gli steli e i fiori piccoli
		float punte = rum3(q * 150.0), zolla = fbm3(q * 9.0 + 14.0), luce_su = clamp(0.30 + 0.45 * o.n.y + 0.35 * o.spigolo + 0.5 * (zolla - 0.5), 0.0, 1.0);
		c = mix(muschio * vec3(0.30, 0.42, 0.62), muschio * vec3(1.25, 1.06, 0.55), luce_su) * (0.62 + 0.55 * o.pieghe) * mix(0.82, 1.22, punte * vicino + 0.5 * (1.0 - vicino));
		c = mix(c, vec3(0.030, 0.120, 0.075) * (0.7 + 0.6 * punte), smoothstep(0.47, 0.62, fbm3(q * 4.3 + 55.0)) * 0.72);
		c = mix(c, vec3(0.360, 0.330, 0.050) * (0.6 + 0.7 * punte), smoothstep(0.54, 0.68, fbm3(q * 6.1 + 23.0)) * luce_su * 0.62);
		c = mix(c, vec3(0.215, 0.120, 0.045), smoothstep(0.60, 0.72, fbm3(q * 13.0 + 91.0)) * 0.45);
		vec3 g = q * 19.0, casa = floor(g), d = fract(g) - 0.5 - 0.5 * (vec3(h31(casa), h31(casa + 5.0), h31(casa + 9.0)) - 0.5);
		float fiore = step(0.86, h31(casa + 31.0)) * smoothstep(0.40, 0.55, o.pieghe) * smoothstep(0.170 + passo * 9.0, 0.110, length(d)) * (1.0 - smoothstep(0.004, 0.014, passo));
		c = mix(c, h31(casa + 77.0) > 0.45 ? vec3(0.86, 0.84, 0.74) : vec3(0.42, 0.26, 0.72), fiore);
		h = 0.0070 * fbm3(q * 34.0) + 0.0022 * punte * vicino + 0.0030 * fiore;
		s.ruvida = 0.95;
		s.lucido = 0.12;
		s.crepe = 0.0;
		s.nuda = 0.0;
		s.luce += muschio * vec3(0.30, 0.62, 0.30) * 0.035 * notte * (0.4 + luce_su);
	} else if (o.mat == 2) {
		// ---------------------------------------- il legno: la corteccia rossa del pino, a scaglie; le assi argentate dalla pioggia
		if (p.y > 2.24) {
			vec2 v = celle3(p * vec3(26.0, 13.0, 26.0) + 1.2 * o.media);
			float solco = smoothstep(0.16, 0.02, v.x);
			c = mix(vec3(0.250, 0.115, 0.055), vec3(0.155, 0.090, 0.060), v.y) * (0.72 + 0.56 * o.media);
			c = mix(c, vec3(0.045, 0.024, 0.018), solco * 0.85);
			c = mix(c, vec3(0.30, 0.36, 0.25), smoothstep(0.60, 0.68, fbm3(q * 8.0 + 11.0)) * 0.6);
			h = 0.0070 * (1.0 - solco) + 0.0016 * o.fine * vicino;
		} else {
			float vena = fbm3(p * vec3(70.0, 70.0, 9.0) + vec3(4.0, 0.0, 2.0 * o.grande)) * 0.5 + 0.5 * fbm3(p * vec3(9.0, 70.0, 70.0) + 3.0);
			c = mix(vec3(0.200, 0.135, 0.085), vec3(0.400, 0.330, 0.250), smoothstep(0.32, 0.66, vena)) * (0.78 + 0.40 * o.grande);
			c = mix(c, vec3(0.075, 0.130, 0.055), smoothstep(0.52, 0.66, o.media) * smoothstep(0.9, 0.2, o.pieghe) * 0.7);
			h = 0.0034 * vena;
		}
		s.ruvida = 0.84;
		s.crepe = 0.0;
	} else if (o.mat == 5) {
		// ---------------------------------------- le felci: chiare in punta, la nervatura che si vede
		c = mix(vec3(0.030, 0.145, 0.040), vec3(0.200, 0.440, 0.090), clamp(0.35 + 0.40 * o.n.y + 0.45 * (o.media - 0.5) + 0.35 * o.spigolo, 0.0, 1.0)) * (0.60 + 0.50 * o.pieghe);
		h = 0.0010 * o.media;
		s.ruvida = 0.62;
		s.crepe = 0.0;
		s.nuda = 0.0;
		s.luce += c * 0.05 * notte;
	} else if (o.mat == 6) {
		// ---------------------------------------- gli aghi: ciuffi scuri con le punte chiare, pettinati dal vento
		float ago = rum3(p * vec3(95.0, 26.0, 95.0) + 2.0 * o.media), ciuffo = fbm3(q * 15.0 + 3.0), alto = clamp(0.32 + 0.55 * o.n.y + 0.55 * (ciuffo - 0.5) + 0.30 * o.spigolo, 0.0, 1.0);
		c = mix(vec3(0.010, 0.060, 0.052), vec3(0.060, 0.270, 0.110), alto) * mix(0.68, 1.35, ago) * (0.66 + 0.40 * o.pieghe);
		c = mix(c, vec3(0.210, 0.400, 0.120), smoothstep(0.70, 0.95, ago) * alto * 0.55);
		h = 0.0110 * ciuffo + 0.0034 * ago * vicino;
		s.ruvida = 0.86;
		s.lucido = 0.18;
		s.crepe = 0.0;
		s.nuda = 0.0;
	} else if (o.mat == 4) {
		c = borchie * (0.72 + 0.50 * o.media);
		float ossido = smoothstep(0.50, 0.68, fbm3(q * 13.0)) * 0.6;
		c = mix(c, vec3(0.13, 0.38, 0.34), ossido);
		s.met = mix(0.72, 0.05, ossido);
		s.ruvida = mix(0.30, 0.80, ossido);
		s.crepe = 0.0;
	} else if (o.mat == 7) {
		// ---------------------------------------- la lanterna della cappella: qualcuno viene ancora ad accenderla
		float trema = 0.86 + 0.14 * sin(TIME * 7.0) * sin(TIME * 3.1 + 1.0);
		c = vec3(0.60, 0.34, 0.14);
		s.luce += vec3(1.0, 0.50, 0.15) * (0.55 + 0.75 * o.pieghe) * trema * mix(0.9, 2.1, notte);
		s.crepe = 0.0;
		s.nuda = 0.0;
	} else if (o.mat == 9) {
		// ---------------------------------------- la madreperla: rosa, verdeacqua e oro, a seconda di come si guarda
		float gira = dot(o.n, sguardo) * 2.2 + 3.0 * fbm3(q * 12.0);
		c = mix(vec3(0.72, 0.66, 0.53), 0.5 + 0.5 * cos(6.28318 * (gira * 0.30 + vec3(0.05, 0.30, 0.52))), 0.24) * (0.66 + 0.42 * o.media);
		c = mix(c, vec3(0.16, 0.15, 0.11), smoothstep(0.62, 0.30, o.pieghe) * 0.85);
		c = mix(c, vec3(0.20, 0.27, 0.13), smoothstep(0.55, 0.68, o.media) * 0.5);
		s.ruvida = 0.26;
		s.lucido = 0.60;
		s.crepe = 0.0;
	} else if (o.mat == 10) {
		c = vec3(0.060, 0.105, 0.155) * (0.75 + 0.60 * o.media) * (0.55 + 0.55 * o.pieghe);
		c = mix(c, muschio * 0.55, smoothstep(0.52, 0.66, fbm3(q * 11.0 + 5.0)) * smoothstep(0.2, 0.7, o.n.y) * 0.85);
		s.ruvida = 0.42;
		s.lucido = 0.45;
		s.crepe = 0.0;
	} else if (o.mat == 12) {
		float via = smoothstep(0.46, 0.62, fbm3(q * 14.0 + 8.0) + 0.30 * smoothstep(0.4, 1.0, o.spigolo));
		c = mix(lacca * (0.78 + 0.45 * o.media), vec3(0.23, 0.16, 0.11), via);
		h = -0.0010 * via;
		s.ruvida = mix(0.34, 0.85, via);
		s.lucido = 0.45;
		s.crepe = 0.0;
	} else {
		float torta = sin((p.x + p.z) * 190.0 + p.y * 260.0);
		c = vec3(0.40, 0.32, 0.20) * (0.74 + 0.40 * o.media) * (1.0 + 0.20 * torta * vicino);
		h = 0.0016 * torta * vicino;
		s.ruvida = 0.92;
		s.crepe = 0.0;
	}
	s.c = c;
	s.h = h * taglia;
}

// `dentro` è la variabile di cotto_corpo: si azzera perché qui anche il vuoto è disegnato dalla pelle (vedi capo_colosso.gdshader).
#define PELLE(o, s) pelle_dormiente(o, s, FRONT_FACING, -(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); dentro = 0.0
#include "res://shader/cotto_corpo.gdshaderinc"

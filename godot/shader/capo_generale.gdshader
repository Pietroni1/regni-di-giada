shader_type spatial;
// Il Generale Senza Volto (tools/effetti/capo_generale.py): argilla come i suoi soldati, ma dipinta di fresco ogni notte. Lamelle di cinabro coi lacci d'avorio, la veste
// di malachite a losanghe, le brache di porpora, lacca nera con le nuvole d'oro. Al posto della faccia, porcellana: screpolata, sporca dei volti che ci ha dipinto e poi
// cancellato, bucata sul fuoco. Lo specchio che ha sul petto non riflette chi guarda: una faccia affiora, e non è di nessuno. `parte` 9: la lama e gli stendardi.
render_mode diffuse_burley;

#include "res://shader/cotto_comune.gdshaderinc"

uniform vec3 cinabro : source_color = vec3(0.76, 0.125, 0.060);
uniform vec3 malachite : source_color = vec3(0.070, 0.44, 0.33);
uniform vec3 porpora : source_color = vec3(0.31, 0.155, 0.50);
uniform vec3 avorio : source_color = vec3(0.86, 0.78, 0.62);
uniform vec3 nero : source_color = vec3(0.125, 0.095, 0.120);
uniform vec3 smalto : source_color = vec3(0.90, 0.905, 0.88);
uniform vec3 crine : source_color = vec3(0.66, 0.050, 0.045);
uniform vec3 cordone : source_color = vec3(0.80, 0.53, 0.18);        // la seta dei cordoni
uniform vec3 pietra : source_color = vec3(0.86, 0.10, 0.07);        // le gemme dell'elmo

const vec3 CRANIO = vec3(0.0, 2.212, -0.012);                       // il mezzo della testa e la sua misura: come in cavi_forme.py

float tratto(float d, float mezzo, float passo) {
	float w = max(mezzo, passo * 0.6);
	return smoothstep(w + passo * 0.6, w - passo * 0.6, abs(d)) * mezzo / w;
}

// Le lamelle: dove cade il punto dentro la sua (0…1, la y verso l'orlo), quale è, i suoi lati in metri. Le file sono quelle scolpite.
vec2 lamella(int parte, vec3 p, out vec2 quale, out vec2 lati) {
	if (parte == 8) {
		vec3 w = (p - CRANIO) / 1.30;
		vec2 u = vec2(atan(w.x, w.z + 0.014) * 0.1591549 * 34.0, (-0.018 - w.y) / 0.040);
		lati = vec2(0.038, 0.052);
		quale = floor(u);
		return u - quale;
	}
	return piastra(parte, p, quale, lati);
}

// La stoffa distesa sul piano, in metri.
vec2 distesa(int parte, vec3 p) {
	if (parte == 1 || parte == 4) return vec2(atan(p.z + 0.088, p.y - 1.892) * 0.105, abs(p.x));
	if (parte == 2) return vec2(atan(p.x, p.z + 0.040) * 0.300, p.y);
	return vec2(atan(p.x, p.z + 0.030) * 0.200, p.y);
}

// Una nuvola a tre lobi col ricciolo, larga circa sei centimetri: distanza dal bordo.
float nuvola(vec2 p) {
	float d = min(length(p - vec2(0.0, 0.0095)) - 0.0150, length(vec2(abs(p.x) - 0.0170, p.y + 0.0035)) - 0.0112);
	return max(d, -p.y - 0.0125 - 0.10 * abs(p.x));
}

// Le nuvole d'oro sulla lacca: file sfalsate, qualcuna manca.
float nuvole(vec2 m, float passo) {
	vec2 t = m / vec2(0.092, 0.058);
	t.x += 0.5 * mod(floor(t.y), 2.0);
	vec2 quale = floor(t), f = (t - quale - 0.5) * vec2(0.092, 0.058);
	f.x *= h21(quale + 3.0) > 0.5 ? 1.0 : -1.0;
	float d = nuvola(f);
	float s = max(tratto(d, 0.0011, passo), max(tratto(d + 0.0050, 0.0008, passo), tratto(max(abs(f.y + 0.0170 + 0.0035 * sin(f.x * 150.0)) , abs(f.x + 0.008) - 0.030), 0.0009, passo)));
	return s * step(0.18, h21(quale)) * (1.0 - smoothstep(0.0026, 0.0062, passo));
}

// Il bollo che ogni faccia ha dietro, impresso prima di cuocerla: il segno di chi la portava e il suo numero, a tacche. Quanto si è lontani dai tratti, in metri.
float bollo(vec2 b, float id) {
	vec2 q = (b - vec2(0.0, 0.010)) / 0.024;
	float quale = floor(id * 5.0), d = abs(max(abs(b.x), abs(b.y)) - 0.052), s;
	if (quale < 1.0) s = abs(length(q) - 0.66);
	else if (quale < 2.0) s = abs(abs(q.x) * 1.2 + abs(q.y) - 0.90) * 0.66;
	else if (quale < 3.0) s = abs(max(length(q) - 0.88, 0.74 - length(q - vec2(0.42, 0.15))));
	else if (quale < 4.0) s = abs(q.y - 0.45 * sin(q.x * 3.2)) * 0.6 + max(abs(q.x) - 0.95, 0.0);
	else s = min(abs(q.x) + max(abs(q.y) - 0.90, 0.0), abs(abs(q.y) - 0.38) + max(abs(q.x) - 0.66, 0.0));
	float n = 2.0 + floor(fract(id * 7.0) * 5.0), t = b.x / 0.0135 + n * 0.5;
	if (t > 0.0 && t < n) d = min(d, abs(fract(t) - 0.5) * 0.0135 + max(abs(b.y + 0.033) - 0.009, 0.0));
	return min(d, s * 0.024);
}

void pelle_generale(Punto o, inout Pelle s) {
	vec3 c, q = o.q;
	float passo = o.passo, h = 0.0;
	bool lancia = o.parte == 9;
	s.met = 0.0;
	s.polvere = 0.07;
	s.nuda = 0.30;
	s.crepe = 0.85;
	if (o.mat == 0) {
		// ---------------------------------------- l'argilla: le mani, il collo, e le facce dei suoi, coi resti del colore che avevano
		pelle_cotta(o, s);
		c = s.c;
		h = s.h;
		s.ruvida = 0.88;
		s.met = 0.0;
		s.polvere = lancia ? 0.30 : 0.10;
		s.crepe = 1.0;
		if (lancia) {
			// sono le facce dei soldati: la loro argilla, più chiara e più smunta, con la calce su cui era steso il colore ancora attaccata a chiazze
			c = c * vec3(1.14, 1.20, 1.26) + 0.025;
			c = mix(c, vec3(0.76, 0.70, 0.61) * (0.78 + 0.34 * o.media), 0.72 * smoothstep(0.44, 0.58, fbm3(q * 8.0 + 2.0)));
			vec2 f = (o.p.xy - vec2(0.0, 0.98)) / 0.335;                                        // le guance e la bocca erano dipinte
			float rosa = smoothstep(0.15, 0.04, length(vec2(abs(f.x) - 0.215, f.y + 0.06))) * 0.30 + smoothstep(0.13, 0.08, length(vec2(f.x * 0.75, f.y + 0.25))) * 0.55;
			c = mix(c, vec3(0.62, 0.13, 0.09) * (0.7 + 0.5 * o.media), rosa * smoothstep(0.38, 0.56, fbm3(q * 19.0 + 5.0)));
			c = mix(c, vec3(0.13, 0.08, 0.07), smoothstep(0.036, 0.016, abs(f.y - 0.225 - 0.10 * sin(abs(f.x) * 9.0))) * step(0.05, abs(f.x)) * step(abs(f.x), 0.29) * 0.55 * smoothstep(0.36, 0.50, fbm3(q * 23.0)));
			if (o.n.z < -0.45 && o.p.z < -0.03) {
				vec2 dove = o.p.xy - vec2(0.0, 0.985);
				float d = bollo(dove, suo), conca = smoothstep(0.0560, 0.0515, max(abs(dove.x), abs(dove.y)));
				c = mix(c * mix(1.0, 0.84, conca), vec3(0.085, 0.045, 0.045), tratto(d, 0.0026, passo) * 0.88);
				h -= 0.0012 * conca + 0.0020 * smoothstep(0.0040, 0.0012, d);
			}
		}
	} else if (o.mat == 1) {
		// ---------------------------------------- la stoffa, dipinta sull'argilla
		vec3 tinta = malachite;
		float ricamo = 1.0, corda = 0.0;
		if (lancia) { tinta = avorio * 0.86; ricamo = 0.0; corda = 1.0; }
		else if (o.parte == 0) { tinta = avorio; ricamo = 0.0; corda = step(o.p.y, 1.945); }
		else if (o.parte == 2) {
			if (length(vec2(abs(o.p.x) - 0.150, o.p.z + 0.047)) < 0.134) { tinta = porpora; ricamo = 0.45; }          // le brache
		}
		else if (o.parte == 3) { if (o.p.y > 1.292) { tinta = avorio; ricamo = 0.0; corda = 1.0; } }
		else if (o.parte == 4) { if (abs(o.p.x) < 0.706) { tinta = avorio; ricamo = 0.0; } }
		else if (o.parte == 6) { tinta = porpora; ricamo = 0.45; }
		else if (o.parte == 7) {
			vec3 giu = normalize(vec3(0.0, -0.589, -0.066));
			float u = dot(vec3(0.0, o.p.y - 0.713, o.p.z + 0.047), giu);
			if (o.p.y < 0.112) { tinta = avorio; ricamo = 0.0; }
			else if (min(abs(u - 0.215), abs(u - 0.440)) < 0.0135) { tinta = avorio; ricamo = 0.0; corda = 1.0; }
			else { tinta = porpora; ricamo = 0.45; }
		}
		c = mix(tinta * vec3(0.42, 0.40, 0.52), tinta * vec3(1.10, 1.08, 1.04), smoothstep(0.15, 0.85, o.pieghe));
		c *= 0.84 + 0.26 * o.media + 0.07 * o.fine;
		if (ricamo > 0.0) {
			// losanghe doppie col fiore a quattro petali, dipinte a pennello
			vec2 t = distesa(o.parte, o.p) / 0.066, u = vec2(t.x + t.y, t.x - t.y), quale = floor(u), f = u - quale - 0.5;
			const float M = 0.0467;                                                             // il lato di una losanga, in metri
			float si_legge = 1.0 - smoothstep(0.0024, 0.0060, passo), carica = 0.75 + 0.5 * o.media;
			float orlo = min(0.5 - abs(f.x), 0.5 - abs(f.y)) * M;
			float riga = max(tratto(orlo, 0.0013 * carica, passo), tratto(orlo - 0.0052, 0.0007 * carica, passo));
			float r = length(f) * M, a = atan(f.y, f.x), petalo = 0.0088 + 0.0040 * cos(a * 4.0);
			float fiore = smoothstep(passo * 0.7, -passo * 0.7, r - petalo), cuore = smoothstep(passo * 0.7, -passo * 0.7, r - 0.0034);
			vec3 chiara = mix(tinta * 1.9 + vec3(0.03, 0.05, 0.03), borchie, 0.35);
			c = mix(c, chiara * (0.8 + 0.3 * o.media), riga * si_legge * 0.80 * ricamo);
			c = mix(c, avorio * (0.80 + 0.25 * o.media), fiore * si_legge * 0.90 * ricamo);
			c = mix(c, cinabro, cuore * si_legge * ricamo);
			c = mix(c, c * 1.12 + 0.012, (1.0 - si_legge) * 0.8);
			h += 0.0006 * max(riga, fiore) * si_legge;
			if (o.parte == 2 && ricamo > 0.9) {                                                 // l'orlo della veste: una fascia chiara con l'onda
				float y = o.p.y - 0.676, fascia = smoothstep(0.050 + passo, 0.050 - passo, y), onda = tratto(y - 0.030 - 0.0065 * sin(atan(o.p.x, o.p.z + 0.040) * 62.0), 0.0022, passo) * si_legge;
				c = mix(c, avorio * (0.70 + 0.35 * o.media) * mix(0.62, 1.0, o.pieghe), fascia * 0.92);
				c = mix(c, cinabro * 0.85, max(onda, tratto(y - 0.050, 0.0030, passo)) * step(y, 0.056));
			}
		}
		if (corda > 0.5) {
			if (!lancia) c = cordone * mix(vec3(0.40, 0.30, 0.32), vec3(1.05, 1.08, 1.10), smoothstep(0.15, 0.85, o.pieghe)) * (0.84 + 0.26 * o.media);
			c *= 0.80 + 0.20 * o.fine;
			c = mix(c, c * vec3(0.62, 0.50, 0.42), smoothstep(0.55, 0.30, o.pieghe) * 0.6);
		}
		s.ruvida = 0.80;
		s.lucido = 0.22;
		h += 0.0008 * o.media;
	} else if (o.mat == 2 && lancia) {
		// ---------------------------------------- la lama: acciaio a strati, ripiegato cento volte; alla radice è ancora calda del grido
		float strati = fbm3(o.p * vec3(26.0, 5.5, 26.0) + 1.7 * fbm3(o.p * 9.0)), venature = 0.5 + 0.5 * sin(strati * 74.0);
		float si_legge = 1.0 - smoothstep(0.0014, 0.0038, passo);
		c = mix(vec3(0.33, 0.36, 0.42), vec3(0.60, 0.64, 0.70), mix(0.5, venature, si_legge * 0.75));
		c = mix(c, vec3(0.80, 0.84, 0.90), smoothstep(0.35, 0.85, o.spigolo));
		s.ruvida = 0.30 + 0.12 * o.media;
		s.met = 0.72;
		s.lucido = 0.6;
		float calda = exp(-max(o.p.y - 1.200, 0.0) * 13.0);
		c = mix(c, vec3(0.30, 0.15, 0.12), calda * 0.6);
		s.luce = brace * (0.85 * calda * (0.55 + 0.45 * strati));
		h += 0.0004 * venature * si_legge;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else if (o.mat == 2) {
		// ---------------------------------------- le lamelle di cinabro
		vec2 quale, lati;
		vec2 f = lamella(o.parte, o.p, quale, lati);
		float caso = fract(sin(dot(quale + float(o.parte) * 7.0 + (o.p.x < 0.0 ? 31.0 : 0.0), vec2(127.1, 311.7))) * 43758.5453);
		float si_legge = 1.0 - smoothstep(0.0030, 0.0070, passo);
		vec2 orlo = min(f, 1.0 - f) * lati;
		float fuga = smoothstep(0.0024 + passo * 0.6, 0.0, orlo.x) * 0.0042 / (0.0042 + passo), botte = 1.0 - pow(abs(f.x * 2.0 - 1.0), 4.0);
		c = cinabro * (0.72 + 0.34 * o.media + 0.20 * (caso - 0.5));
		c = mix(c, cinabro * vec3(1.30, 1.75, 1.5) + vec3(0.02, 0.015, 0.0), smoothstep(0.45, 0.95, f.y) * 0.42);                       // dove la lacca ha preso luce
		c = mix(c, nero, smoothstep(0.63, 0.78, fbm3(q * 10.0 + 3.0) + 0.20 * o.spigolo) * 0.70);                                      // il nero di sotto, dov'è consumata
		c *= mix(0.42, 1.0, smoothstep(0.0, 0.26, f.y)) * (1.0 - 0.55 * fuga);
		h += (0.0034 * botte + 0.0020 * (caso - 0.5) - 0.0040 * fuga) * o.vicino;
		// i lacci: due punti di seta d'oro per lamella (d'avorio erano una pioggia di trattini bianchi); in basso il chiodo e l'orlo dorato
		vec2 m = vec2((abs(f.x - 0.5) - 0.23) * lati.x, (f.y - 0.44) * lati.y);
		float nodo = smoothstep(passo * 0.8, -passo * 0.8, length(vec2(m.x, max(abs(m.y) - 0.0080, 0.0))) - 0.0027) * si_legge * 0.85;
		float chiodo = smoothstep(passo * 0.8, -passo * 0.8, length(vec2((f.x - 0.5) * lati.x, (f.y - 0.74) * lati.y)) - 0.0048) * si_legge;
		float filo = smoothstep(0.0052 + passo * 0.5, 0.0052 - passo * 0.5, (1.0 - f.y) * lati.y) * (1.0 - fuga);
		c = mix(c, cordone * (0.72 + 0.4 * o.media), nodo);
		c = mix(c, borchie * (0.8 + 0.4 * o.media), max(chiodo, filo * 0.85));
		h += 0.0026 * max(nodo, chiodo) * o.vicino;
		s.met = 0.55 * max(chiodo, filo * 0.85);
		s.ruvida = mix(0.27 + 0.16 * o.media, 0.75, nodo);
		s.lucido = 0.58;
	} else if (o.mat == 3) {
		// ---------------------------------------- lacca nera e ferro; le aste sono di lacca rossa
		float usura = smoothstep(0.50, 0.88, o.spigolo + 0.40 * (o.media - 0.5));
		bool asta = lancia && (dot(o.p.xz, o.p.xz) < 0.00062 || abs(o.p.y - 0.760) < 0.019 && o.p.z > 0.004);
		c = (asta ? cinabro * vec3(0.62, 0.55, 0.60) : nero) * (0.78 + 0.45 * o.media);
		c = mix(c, asta ? nero : vec3(0.34, 0.27, 0.24), usura * 0.65);
		vec2 m = vec2(9.0);
		vec3 w = (o.p - CRANIO) / 1.30;
		if (o.parte == 0) m = vec2(atan(o.p.x, o.p.z + 0.024) * 0.30, o.p.y);
		else if (o.parte == 7 && o.p.y > 0.20) m = vec2(atan(abs(o.p.x) - 0.148, o.p.z + 0.075) * 0.112, o.p.y);
		else if (o.parte == 8 && w.y > 0.05) m = vec2(atan(w.x, w.z + 0.012) * 0.140, o.p.y * 1.10);
		float oro = m.x < 8.0 ? nuvole(m, passo) * smoothstep(0.90, 0.55, usura) * (0.75 + 0.4 * o.media) : 0.0;
		c = mix(c, borchie * (0.8 + 0.4 * o.media), oro * 0.90);
		h += 0.0006 * oro;
		s.met = 0.55 * oro;
		s.ruvida = mix(0.24 + 0.16 * o.media, 0.58, usura);
		s.lucido = 0.62;
	} else if (o.mat == 5) {
		// ---------------------------------------- la porcellana
		float si_legge = 1.0 - smoothstep(0.0012, 0.0034, passo);
		vec2 v = celle3(o.p * 46.0 + 0.7 * vec3(o.media, o.grande, o.media));
		float rete = smoothstep(0.075 + passo * 26.0, 0.0, v.x) * si_legge * smoothstep(0.30, 0.55, o.media + 0.12);
		c = smalto * (0.90 + 0.12 * o.media) * mix(vec3(0.70, 0.76, 0.86), vec3(1.0), smoothstep(0.10, 0.75, o.pieghe));
		c = mix(c, vec3(0.42, 0.37, 0.35), rete * 0.42);
		s.ruvida = 0.15 + 0.10 * o.media;
		s.lucido = 0.62;
		s.nuda = 0.0;
		s.polvere = 0.02;
		s.crepe = 0.55;
		if (o.parte == 8) {
			vec3 w = (o.p - CRANIO) / 1.30;
			// la faccia che si è dipinto stanotte, e che ha cancellato col pollice: restano un occhio strusciato e il rosso della bocca tirato di lato
			vec2 m = w.xy + vec2(0.0, 0.0030 * sin(w.x * 60.0));
			float striscia = smoothstep(0.30, 0.62, rum3(vec3(w.x * 16.0, w.y * 260.0, 3.0)));
			vec2 e = m - vec2(-0.0350, 0.0000);
			float arco = abs(e.y - 0.0095 + 11.0 * e.x * e.x) + max(abs(e.x) - 0.0200, 0.0), ciglio = abs(e.y - 0.0270 + 7.0 * e.x * e.x) + max(abs(e.x + 0.002) - 0.0230, 0.0);
			float china = max(smoothstep(0.0036, 0.0010, arco), 0.8 * smoothstep(0.0046, 0.0012, ciglio)) * mix(1.0, striscia, smoothstep(-0.030, 0.010, e.x));
			china = max(china, 0.55 * striscia * smoothstep(0.0150, 0.0040, abs(e.y - 0.0080)) * smoothstep(0.062, 0.010, e.x) * smoothstep(-0.004, 0.012, e.x));
			vec2 b = m - vec2(-0.0040, -0.0640);
			float rosso = smoothstep(0.0088, 0.0052, length(vec2(max(abs(b.x) - 0.0130, 0.0), b.y + 14.0 * b.x * b.x - 0.0020)));
			rosso = max(rosso * mix(1.0, 0.45, striscia), 0.70 * striscia * smoothstep(0.0115, 0.0050, abs(b.y - 0.10 * b.x)) * smoothstep(0.075, 0.012, b.x) * smoothstep(0.0, 0.016, b.x));
			c = mix(c, vec3(0.10, 0.08, 0.13), china * 0.90 * step(0.0, w.z));
			c = mix(c, cinabro * 0.85, rosso * 0.95 * step(0.0, w.z));
			// il buco, e le crepe che ne escono a raggi
			vec2 g = w.xy - vec2(0.040, 0.014);
			float r = length(g), a = atan(g.y, g.x) * 0.1591549 * 8.0 + 0.55 * (rum3(o.p * 34.0) - 0.5) + 0.35 * (rum3(o.p * 90.0) - 0.5) + 40.0;
			float raggio = floor(a), lungo = mix(0.040, 0.118, h21(vec2(raggio - 8.0 * floor(raggio / 8.0), 5.0)));
			float da = abs(a - raggio - 0.5) * 6.2831853 / 8.0 * r, grossa = 0.0030 * smoothstep(lungo, 0.020, r) + 0.0002;
			float crepa = smoothstep(grossa + passo * 0.6, grossa * 0.3, da) * smoothstep(lungo, lungo * 0.85, r) * step(0.0, w.z);
			c *= 1.0 - 0.85 * crepa;
			h -= 0.0016 * crepa;
			s.luce = brace * (crepa * 1.7 + 0.55 * exp(-max(r - 0.022, 0.0) * 120.0) * step(0.0, w.z) + 0.10 * exp(-r * 22.0) * step(0.0, w.z));
		}
	} else if (o.mat == 6) {
		if (o.parte == 0) {
			// ---------------------------------------- lo specchio: argento annerito agli orli, e sotto una faccia che viene a galla
			vec2 m = (o.p.xy - vec2(0.0, 1.660)) / 0.100;
			m += 0.030 * vec2(sin(m.y * 7.0 + TIME * 0.9), cos(m.x * 6.0 - TIME * 0.7));                                     // come sott'acqua
			float su = smoothstep(-0.35, 0.75, sin(TIME * 0.55 + suo * 30.0)), r = length(m);
			float viso = smoothstep(0.78, 0.40, length(m * vec2(1.42, 1.02) + vec2(0.0, 0.03)));
			float occhi = smoothstep(0.155, 0.070, length(vec2(abs(m.x) - 0.215, (m.y - 0.120) * 1.55))), bocca = smoothstep(0.165, 0.080, length((m + vec2(0.0, 0.330)) * vec2(1.35, 0.95)));
			float naso = smoothstep(0.060, 0.0, abs(m.x)) * smoothstep(-0.16, 0.10, m.y) * smoothstep(0.20, 0.02, m.y) * 0.25;
			float faccia = clamp(viso * (1.0 - max(occhi, bocca)) + naso * viso, 0.0, 1.0) * su;
			c = mix(vec3(0.62, 0.67, 0.72), vec3(0.20, 0.17, 0.18), smoothstep(0.62, 1.02, r + 0.35 * (o.media - 0.5)));
			c = mix(c, vec3(0.03, 0.04, 0.07), smoothstep(0.95, 0.55, r) * mix(0.35, 0.80, su));
			s.luce = vec3(0.50, 0.74, 0.92) * (faccia * 0.62 + 0.035 * smoothstep(1.0, 0.2, r));
			s.ruvida = 0.10 + 0.25 * smoothstep(0.7, 1.0, r);
			s.met = 0.85;
			s.lucido = 0.7;
		} else {
			// ---------------------------------------- le gemme
			c = pietra * (0.55 + 0.5 * o.media);
			s.luce = pietra * mix(0.30, 0.80, notte);
			s.ruvida = 0.10;
			s.lucido = 0.75;
		}
		s.polvere = 0.0;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else if (o.mat == 7) {
		// ---------------------------------------- il crine; e le punte dei pennelli, ognuna col suo colore
		vec3 tinta = crine;
		if (o.parte == 3 && o.p.x > 0.0) tinta = o.p.z < 0.004 ? cinabro : (o.p.z < 0.048 ? malachite : avorio);
		float a = atan(o.p.x, 0.10 + abs(o.p.z + 0.16)), ciocca = 0.55 * rum3(vec3(a * 26.0, o.p.y * 5.0, o.p.z * 5.0)) + 0.45 * rum3(vec3(a * 90.0, o.p.y * 9.0, o.p.z * 9.0));
		c = mix(tinta * vec3(0.30, 0.24, 0.32), tinta * vec3(1.20, 1.35, 1.25), smoothstep(0.22, 0.80, ciocca)) * mix(0.45, 1.0, smoothstep(0.05, 0.70, o.pieghe));
		h += 0.0030 * ciocca * o.vicino;
		s.ruvida = 0.52;
		s.lucido = 0.36;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else {
		// ---------------------------------------- l'oro
		s.c = borchie;
		pelle_cotta(o, s);
		c = mix(s.c, borchie, 0.55) * (0.82 + 0.32 * o.media);
		c = mix(c, c * vec3(0.46, 0.34, 0.30), smoothstep(0.55, 0.15, o.pieghe) * 0.7);
		h = s.h;
		s.ruvida = min(s.ruvida, 0.36);
		s.met = max(s.met, 0.55);
		s.polvere = 0.06;
		s.nuda = 0.0;
		s.crepe = 0.35;
	}
	s.c = c;
	s.h = h;
	if (o.parte == 8) {
		// dietro la porcellana c'è una fornace: si vede dal buco, che sale
		float fiamma = fbm3(o.p * vec3(24.0, 13.0, 24.0) + vec3(0.0, -TIME * 0.85, 0.0));
		s.fuoco = mix(brace * vec3(0.75, 0.42, 0.40), vec3(1.0, 0.72, 0.30), smoothstep(0.34, 0.66, fiamma)) * mix(0.75, 1.05, smoothstep(0.30, 0.70, fiamma));
	}
}
#define PELLE pelle_generale
#include "res://shader/cotto_corpo.gdshaderinc"

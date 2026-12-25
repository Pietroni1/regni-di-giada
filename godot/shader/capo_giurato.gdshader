shader_type spatial;
// Il Giurato Senza Riposo e la sua spada (tools/effetti/capo_giurato.py): la stessa pietra della statua del tempio (scolpita.gdshader), un poco più chiara. La pioggia gli batteva
// sempre dallo stesso lato: lì muschio, licheni e righe nere, dall'altro la pietra è lavata. In più: l'ardesia col giuramento inciso, che arde freddo e che lui rilegge senza fine
// (le righe si spengono una a una man mano che lo si ferisce); il ferro delle catene, che ha colato ruggine su tutto quello che c'è sotto; l'azzurro rimasto nelle pieghe del
// mantello; la fiamma che ha al posto della testa, che rischiara le spalle e il davanti della lastra.
// Materiali: 0 pietra, 1 mantello e panno, 2 ardesia, 3 ferro, 4 inciso acceso, 6 pietra rotta di fresco (nel nido: le uova), 7 i rami del nido. Parti: 0 busto, 1 braccio
// e lame basse dello spallaccio, 2 coscia, 3 fianchi, 4 avambraccio, 5 collo, 6 mani, 7 stinco, 9 la spada, 10 piede, 11 la lastra, 12 il mantello, 13 ventre, 14 spallaccio,
// 15 catene, 16 nido.
render_mode diffuse_burley;
#include "res://shader/cotto_comune.gdshaderinc"

uniform vec3 ardesia : source_color = vec3(0.25, 0.335, 0.37);
uniform vec3 ferro : source_color = vec3(0.16, 0.14, 0.14);
uniform vec3 ruggine : source_color = vec3(0.36, 0.17, 0.09);          // spenta e rossa: più arancio e più chiara, la catena pareva di plastica
uniform vec3 muschio : source_color = vec3(0.285, 0.310, 0.125);
uniform vec3 azzurrite : source_color = vec3(0.15, 0.32, 0.54);
uniform vec3 fredda : source_color = vec3(0.30, 0.98, 0.80);

// gli stessi numeri di capo_giurato.py
const vec3 PIOGGIA = vec3(0.6217, 0.5014, -0.6017);
const vec3 LASTRA = vec3(0.0, 1.835, -0.352);
const vec3 LX = vec3(0.992546, 0.121869, 0.0), LY = vec3(-0.121572, 0.990128, -0.069756), LZ = vec3(-0.008501, 0.069237, 0.997564);
const vec3 SPALLACCIO = vec3(0.390, 1.985, -0.078);
const vec3 GINOCCHIO = vec3(0.148, 0.721, 0.003);
const vec3 FIAMMA = vec3(0.0, 2.40, 0.0);

// Quanto copre un segno (d: metri dal suo orlo), senza scalini: più è sottile di un punto dello schermo, più sbiadisce.
float segno(float d, float passo) { return smoothstep(passo * 0.75, -passo * 0.75, d); }
float riga(float d, float mezza, float passo) { return smoothstep(mezza + passo * 0.8, mezza - passo * 0.8, abs(d)) * min(1.0, 2.0 * mezza / passo); }
float tratto(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }

// Una riga d'acqua che scende: fitta di traverso, lunghissima in giù, e solo a tratti (quella della statua, in piccolo).
float cola(vec2 p) { return smoothstep(0.46, 0.78, rum(vec2(p.x * 25.0, p.y * 2.0))) * smoothstep(0.28, 0.60, rum(vec2(p.x * 6.0 + 3.0, p.y * 1.4 + 5.0))); }

// L'acqua che si stacca da un orlo (le spalle, la cintura, il ginocchio) e riga di nero la pietra sotto. u: metri di traverso; giu: metri sotto all'orlo; lunga: fin dove
// arriva la riga più lunga.
float strie(float u, float giu, float lunga) {
	float s = u + 0.007 * (rum(vec2(u * 20.0, giu * 9.0)) - 0.5), a = rum(vec2(s * 58.0, 11.0)), b = rum(vec2(s * 145.0, 3.0)), via = giu / (lunga * mix(0.22, 1.0, rum(vec2(s * 29.0 + 5.0, 2.0))));
	return smoothstep(0.47 + 0.22 * via, 0.60 + 0.22 * via, 0.62 * a + 0.38 * b) * smoothstep(1.0, 0.40, via) * smoothstep(-0.002, 0.006, giu) * mix(1.0, 0.60, rum(vec2(s * 70.0, giu * 16.0)));
}

// Un numero a caso per ogni casella, e i buchini tondi della pietra: uno per casella, di misure diverse. (Il rumore a soglia faceva trattini in fila coi suoi quadri, soprattutto
// sulla lama, che è piatta e dritta: per questo tutta la grana si calcola su assi storti.)
const mat3 STORTO = mat3(vec3(0.36, 0.48, -0.80), vec3(-0.80, 0.60, 0.0), vec3(0.48, 0.64, 0.60));
vec3 dadi(vec3 i) { return fract(sin(vec3(dot(i, vec3(12.9898, 78.233, 37.719)), dot(i, vec3(39.346, 11.135, 83.155)), dot(i, vec3(73.156, 52.235, 9.151)))) * 43758.5453); }
float buchi(vec3 w, float quanti) {
	vec3 i = floor(w), dado = dadi(i);
	float r = mix(0.12, 0.40, dado.x * dado.x), d = length(w - i - 0.5 - (dado.yzx - 0.5) * (1.0 - 2.0 * r));
	return smoothstep(r, r * 0.40, d) * step(1.0 - quanti, dado.z);
}
// La grana della pietra: x quanto schiarisce o scurisce, y i pori, z il rilievo in metri. Tre misure che si danno il cambio, la più fine solo da vicino: senza, da un metro pareva gesso.
vec3 grana(Punto o) {
	vec3 w = STORTO * o.q;
	float v2 = smoothstep(0.0036, 0.0015, o.passo), v3 = smoothstep(0.0017, 0.0007, o.passo), a = rum3(w * 66.0 + 2.0) - 0.5, b = rum3(w * 150.0 + 5.0) - 0.5, c = rum3(w * 320.0 + 9.0) - 0.5;
	float pori = max(buchi(w * 52.0, 0.42 * smoothstep(0.36, 0.62, o.media)) * o.vicino, buchi(w * 118.0 + 3.0, mix(0.10, 0.64, smoothstep(0.38, 0.64, rum3(o.q * 7.0 + 40.0)))) * v2 * 0.80);
	return vec3((1.0 + 0.36 * a * o.vicino + 0.40 * b * v2 + 0.38 * c * v3) * (1.0 - 0.40 * pori), pori, 0.0011 * a * o.vicino + 0.0009 * b * v2 + 0.0005 * c * v3 - 0.0019 * pori);
}

// Le braccia sono scolpite tese, ma mille anni le ha tenute giù: acqua, muschio e fregi si contano com'erano allora.
void in_giu(int parte, inout vec3 p, inout vec3 n) {
	if (parte == 9) { n.y = -n.y; return; }                     // la spada stava piantata a punta in giù
	if (parte != 1 && parte != 4 && parte != 6) return;
	float l = p.x < 0.0 ? -1.0 : 1.0;
	vec2 w = vec2(abs(p.x) - 0.274, p.y - 1.892), m = vec2(n.x * l, n.y);
	p = vec3(l * (0.274 + w.x * 0.309017 + w.y * 0.951057), 1.892 - w.x * 0.951057 + w.y * 0.309017, p.z);
	n = vec3(l * (m.x * 0.309017 + m.y * 0.951057), -m.x * 0.951057 + m.y * 0.309017, n.z);
}

// Il fregio della statua: la losanga del sigillo, in fila, col punto in mezzo, fra due fili. x: quante se ne sono già contate; w: quanto è larga una; y: dalla mezzeria; a: mezza altezza.
float fregio(float x, float w, float y, float a, float passo) {
	float u = (fract(x) - 0.5) * w, mx = 0.43 * w, my = 0.66 * a, k = mx * my / sqrt(mx * mx + my * my), d = (abs(u) / mx + abs(y) / my - 1.0) * k;
	return max(max(riga(d, 0.0019, passo), segno(d + 0.62 * k, passo)), riga(abs(y) - a, 0.0017, passo));
}

// Il sigillo: due anelli che passano uno dentro all'altro, chi giura e chi riceve il giuramento. m: metri dal centro; r: mezza losanga.
float sigillo(vec2 m, float r, float passo) {
	float a = abs(length(m + vec2(0.30 * r, 0.0)) - 0.44 * r), b = abs(length(m - vec2(0.30 * r, 0.0)) - 0.44 * r), filo = 0.062 * r, largo = 0.150 * r;
	float ga = segno(a - filo, passo) * (m.y < 0.0 ? 1.0 - segno(b - largo, passo) : 1.0), gb = segno(b - filo, passo) * (m.y > 0.0 ? 1.0 - segno(a - largo, passo) : 1.0);
	float l = (abs(m.x) + abs(m.y)) * 0.7071;
	return max(max(ga, gb), max(riga(l - 0.88 * r, 0.030 * r, passo), segno(min(length(m - vec2(0.0, 0.80 * r)), length(m + vec2(0.0, 0.80 * r))) - 0.070 * r, passo)));
}

// Un colpo di scalpello: largo dove ha cominciato (a), sottile dove finisce (b). Rende la distanza dal suo orlo.
float cuneo(vec2 p, vec2 a, vec2 b, float la, float lb) { vec2 d = b - a; float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * t) - mix(la, lb, t); }

// Un segno della scrittura inventata: un fusto coi rami dalle due parti, o un fusto col suo tetto e sotto un fusto corto o due punti, o un arco col punto (attenti alle F e alle H).
// u: da -0,5 a 0,5 nella sua casella, in altezze di riga.
float lettera(vec2 u, float caso) {
	float a = fract(caso * 7.13), b = fract(caso * 17.71), c = fract(caso * 39.37), d = fract(caso * 71.93), l = a > 0.5 ? -1.0 : 1.0, x0 = -0.15 * l, s;
	if (b < 0.60) {
		float v = mix(-0.06, 0.34, fract(caso * 97.3));
		s = cuneo(u, vec2(x0, 0.43), vec2(x0 + (c - 0.5) * 0.12, -0.46), 0.112, 0.040);
		s = min(s, cuneo(u, vec2(x0 + l * 0.04, v), vec2(x0 + l * 0.42, v + mix(-0.24, 0.16, c)), 0.088, 0.030));
		if (c > 0.42) s = min(s, cuneo(u, vec2(x0 - l * 0.02, v - 0.24), vec2(x0 - l * 0.25, v - 0.24 + mix(0.20, -0.20, step(0.5, d))), 0.080, 0.030));
		else if (d > 0.50) s = min(s, length(u - vec2(x0 + l * 0.30, -0.33)) - 0.075);
	} else if (b < 0.84) {
		s = min(cuneo(u, vec2(-0.13 * l, 0.43), vec2(-0.09 * l, -0.46), 0.108, 0.038), cuneo(u, vec2(-0.12 * l, 0.40), vec2(0.33 * l, 0.25), 0.084, 0.032));
		s = min(s, c > 0.45 ? min(length(u - vec2(0.20 * l, -0.03)) - 0.088, length(u - vec2(0.17 * l, -0.33)) - 0.062) : cuneo(u, vec2(0.20 * l, 0.00 + 0.10 * d), vec2(0.15 * l, -0.44), 0.092, 0.034));
		if (d > 0.55) s = min(s, cuneo(u, vec2(-0.14 * l, 0.02), vec2(-0.40 * l, -0.16), 0.078, 0.028));
	} else {
		float g = atan(u.x * l, u.y + 0.06);
		s = max(abs(length(u + vec2(0.0, 0.06)) - 0.31) - mix(0.092, 0.030, clamp(g * 0.22 + 0.5, 0.0, 1.0)), 0.16 - length(u - vec2(l * 0.05, -0.38)));
		s = min(s, length(u + vec2(0.0, 0.04)) - 0.082);
	}
	return s;
}

// Dove la lastra si è spezzata (ROTTURA) e il suo orlo di sopra (SOPRA), in capo_giurato.py.
float rottura(float u) {
	float v = mix(-0.062, 0.028, clamp((u + 0.350) / 0.125, 0.0, 1.0));
	v = mix(v, 0.000, clamp((u + 0.225) / 0.105, 0.0, 1.0));
	v = mix(v, 0.090, clamp((u + 0.120) / 0.100, 0.0, 1.0));
	v = mix(v, 0.072, clamp((u + 0.020) / 0.105, 0.0, 1.0));
	v = mix(v, 0.150, clamp((u - 0.085) / 0.105, 0.0, 1.0));
	return mix(v, 0.128, clamp((u - 0.190) / 0.162, 0.0, 1.0));
}
float orlo_alto(vec2 g) {
	float d = tratto(g, vec2(0.345, 0.330), vec2(0.236, 0.372));
	d = min(d, tratto(g, vec2(0.236, 0.372), vec2(0.196, 0.486)));
	d = min(d, tratto(g, vec2(0.196, 0.486), vec2(0.060, 0.512)));
	d = min(d, tratto(g, vec2(0.060, 0.512), vec2(-0.010, 0.622)));
	return min(d, tratto(g, vec2(-0.010, 0.622), vec2(-0.180, 0.655)) + 0.012);
}

// Metri sotto alla catena più vicina, sul davanti (w: distanza dalla mezzeria, altezza): lì è colata la ruggine.
float sotto_catena(vec2 w) {
	float basso = w.x < 0.120 ? mix(1.540, 1.500, w.x / 0.120) : mix(1.500, 1.462, (w.x - 0.120) / 0.142), alto = w.x < 0.112 ? mix(1.556, 1.652, w.x / 0.112) : mix(1.652, 1.760, (w.x - 0.112) / 0.076);
	float giu = basso > w.y ? basso - w.y : 9.0;
	return w.x < 0.186 && alto > w.y ? min(giu, alto - w.y) : giu;
}

// Il tappeto di muschio: sui ripiani, nelle conche, e dal lato da cui veniva la pioggia. Finisce a niente, con l'orlo sfrangiato, e cola in giù a lembi.
float tappeto(Punto o, vec3 p, vec3 n, float in_piu) {
	float lato = clamp(dot(p.xz + vec2(0.0, 0.03), vec2(0.74, -0.67)) * 1.7, -0.6, 0.6), lembi = cola(p.xz * 0.7 + vec2(0.0, p.y * 1.6));
	float quanto = 0.46 * smoothstep(0.10, 0.95, n.y) + 0.34 * clamp(dot(n, PIOGGIA), -0.6, 1.0) + 0.38 * lato + 0.26 * (1.0 - o.pieghe) + 0.10 * lembi + in_piu;
	return quanto + 0.95 * (fbm3(o.q * 6.5 + 21.0) - 0.5) + 0.16 * (rum3(o.q * 58.0) - 0.5) + 0.10 * (o.fine - 0.5) - 0.66;
}
void verde(Punto o, vec3 n, inout Pelle s, float campo) {
	float mu = smoothstep(-0.02, 0.05 + o.passo * 6.0, campo), folto = smoothstep(0.0, 0.30, campo), ciuffi = rum3(o.q * 130.0), grumi = rum3(o.q * 42.0 + 3.0);
	vec3 c = mix(muschio * vec3(0.20, 0.32, 0.22), muschio * vec3(0.95, 1.0, 0.80), clamp(0.10 + 0.55 * grumi + 0.40 * ciuffi + 0.30 * (n.y - 0.4), 0.0, 1.0));
	c = mix(c, muschio * vec3(1.35, 1.10, 0.70), smoothstep(0.58, 0.88, rum3(o.q * 15.0 + 60.0)) * 0.40);          // chiazze secche, dove ha preso sole
	s.c = mix(s.c, c * mix(0.62, 1.0, folto), mu);
	s.h += mu * (0.0022 + 0.0050 * folto + 0.0030 * grumi + 0.0016 * ciuffi * o.vicino);
	s.ruvida = mix(s.ruvida, 1.0, mu);
	s.lucido = mix(s.lucido, 0.10, mu);
	s.nuda *= 1.0 - mu;
	s.crepe *= 1.0 - mu;
}

// La pietra: pennellate calde e fredde, le righe della pioggia, i licheni, i colpi della gradina. `lavata` = 0…1 dal lato asciutto.
void pietra(Punto o, vec3 p, vec3 n, inout Pelle s) {
	vec3 q = o.q;
	float bagnato = clamp(0.5 + 0.55 * dot(n, PIOGGIA) + 0.9 * dot(p.xz, vec2(0.74, -0.67)), 0.0, 1.0);
	vec3 c = nudo * (0.74 + 0.46 * o.grande) * (0.84 + 0.30 * o.media);
	c = mix(c, c * vec3(1.12, 1.02, 0.87), smoothstep(0.42, 0.72, rum3(q * 5.5 + 9.0)) * mix(1.0, 0.6, bagnato));
	c = mix(c, c * vec3(0.90, 0.97, 1.03), smoothstep(0.56, 0.32, o.media));          // (poco: l'azzurro lo mette già la luce, e la pietra diventava lilla)
	c *= mix(1.12, 0.88, bagnato) * (0.92 + 0.15 * o.fine);
	c = mix(c, c * vec3(0.50, 0.46, 0.38), smoothstep(0.90, 0.50, o.pieghe + 0.20 * (o.media - 0.5)) * 0.65);          // lo sporco in fondo alle pieghe
	vec3 g = grana(o);
	c *= g.x;
	// gli spigoli sbeccati: scaglie nette e chiare qua e là (lo schiarito sfumato di tutti gli spigoli, che fa cotto_corpo, qui si dimezza)
	float scheggia = smoothstep(0.88, 0.95, o.spigolo + 0.80 * (rum3(STORTO * q * 23.0 + 31.0) - 0.5) + 0.40 * (rum3(STORTO * q * 61.0 + 13.0) - 0.5)) * o.vicino;
	c *= 1.0 - 0.18 * smoothstep(0.42, 0.95, o.spigolo) * (0.25 + 0.60 * o.media);
	c = mix(c, nudo * vec3(1.26, 1.21, 1.09) * g.x, scheggia * 0.72);
	// le righe nere della pioggia, dove la pietra è a picco
	vec2 verso = pow(abs(n.zx), vec2(3.0)) + 1e-4;
	float righe = dot(verso / (verso.x + verso.y), vec2(cola(p.xy + suo), cola(p.zy + suo))) * (1.0 - abs(n.y));
	c = mix(c, c * vec3(0.40, 0.39, 0.40), righe * mix(0.45, 0.90, bagnato));
	// i licheni: tondi, piccoli, grigi e gialli, a colonie, dove la pietra guarda in alto
	vec3 k = q * 24.0 + 0.5 * vec3(rum3(q * 9.0), rum3(q * 9.0 + 5.0), rum3(q * 9.0 + 9.0)), i = floor(k), f = fract(k);
	vec3 dado = dadi(i);
	float r = mix(0.12, 0.36, dado.x), d = length(f - 0.5 - (fract(dado * 7.31) - 0.5) * (1.0 - 2.0 * r)) + 0.10 * (rum3(q * 130.0) - 0.5), orlo = 0.02 + o.passo * 14.0;
	float quanti = 0.86 * smoothstep(-0.10, 0.62, n.y + 0.30 * (bagnato - 0.5)) * smoothstep(0.36, 0.56, fbm3(q * 3.6 + 90.0));
	float licheni = smoothstep(r + orlo, r - orlo, d) * step(1.0 - quanti, dado.z) * (o.parte == 9 ? 0.0 : 1.0);
	vec3 lc = dado.y > 0.82 ? vec3(0.42, 0.235, 0.055) : (dado.y > 0.36 ? vec3(0.40, 0.365, 0.165) : vec3(0.43, 0.445, 0.355));
	c = mix(c, lc * mix(0.74, 1.08, smoothstep(0.25 * r, 0.95 * r, d)) * g.x, licheni * 0.80);
	// la gradina: righe lasciate dallo scalpello, a colpi spezzati, un verso per ogni colpo; si vedono solo da vicino (lunghe e fonde parevano impronte digitali)
	float colpi = sin(dot(q, normalize(dado - 0.5) * 430.0) + 5.0 * rum3(q * 19.0)) * smoothstep(0.50, 0.75, rum3(q * 6.0 + 70.0)) * smoothstep(0.45, 0.70, rum3(q * 44.0 + 8.0)) * smoothstep(0.0026, 0.0010, o.passo);
	s.c = c;
	s.h += 0.0024 * o.media + 0.0020 * rum3(q * 36.0) + g.z - 0.0020 * scheggia + 0.0003 * colpi + 0.0009 * licheni;
	s.ruvida = 0.90;
	s.lucido = 0.24;
	s.met = 0.0;
	s.nuda = 0.35 * (1.0 - notte);
	s.crepe = 1.0;
}

// Un solco: scuro, e affonda.
void solco(inout Pelle s, float quanto, float fondo) { s.c *= 1.0 - 0.56 * quanto; s.h -= fondo * quanto; }

void pelle_giurato(Punto o, inout Pelle s) {
	int mat = o.mat, parte = o.parte;
	vec3 p = o.p, n = o.n;
	in_giu(parte, p, n);
	float passo = o.passo, muschio_ = -1.0;
	s.polvere = 0.0;
	s.lucido = 0.24;
	if (mat == 0 || mat == 1) {
		// ------------------------------------------------ la pietra della statua
		pietra(o, p, n, s);
		vec3 m = vec3(abs(p.x), p.yz);
		float in_piu = 0.0;
		// l'acqua che cola dagli orli: x di traverso, y quanto sotto, z fin dove
		vec3 g_ = vec3(0.0, -1.0, 0.1);
		if (parte == 0) g_ = vec3(atan(p.x, p.z + 0.03) * 0.21, 1.930 - p.y, 0.30);                                              // dal collare
		else if (parte == 13) g_ = vec3(atan(p.x, p.z + 0.03) * 0.21, 1.585 - p.y, 0.17);                                        // dall'orlo della corazza
		else if (parte == 3) g_ = vec3(atan(p.x, p.z + 0.034) * 0.24, 1.294 - p.y, 0.32);                                        // dalla cintura
		else if (parte == 2) g_ = vec3(atan(m.x - 0.10, p.z + 0.04) * 0.17 * sign(p.x), 1.225 - p.y, 0.30);
		else if (parte == 14) g_ = vec3(atan(m.x - SPALLACCIO.x, p.z - SPALLACCIO.z) * 0.19 * sign(p.x), 0.168 - m.y + SPALLACCIO.y, 0.21);          // dalla cresta
		else if (parte == 1) g_ = vec3(atan(m.x - 0.36, p.z + 0.088) * 0.12 * sign(p.x), (p.y > 1.772 ? 1.852 : 1.765) - p.y, 0.18);          // da una lama all'altra
		else if (parte == 4) { float x = abs(o.p.x); g_ = vec3(atan(o.p.z + 0.09, o.p.y - 1.892) * 0.09 * sign(p.x), x - (x > 0.870 ? 0.870 : x > 0.766 ? 0.766 : 0.680), 0.085); }
		else if (parte == 7) g_ = vec3(atan(m.x - 0.148, p.z + 0.03) * 0.12 * sign(p.x), 0.555 - p.y, 0.36);                     // dal ginocchio
		else if (parte == 12) g_ = vec3(atan(p.x, -p.z) * 0.35, 1.285 - p.y, 0.55);                                              // da sotto alla lastra
		else if (parte == 9) g_ = vec3(p.x + 0.7 * p.z, p.y - 0.455, 0.80);                                                      // dall'elsa: stava a punta in giù
		s.c *= mix(vec3(1.0), vec3(0.33, 0.32, 0.30), strie(g_.x, g_.y, g_.z) * 0.92);
		if (parte == 14) {
			// lo spallaccio: la raggiera della cresta, il fregio sopra all'orlo
			vec3 w = m - SPALLACCIO;
			float a = atan(w.x, w.z);
			if (abs(w.z) < 0.0235 && length(w * vec3(1.0, 1.12, 1.0)) > 0.2115) solco(s, smoothstep(0.35, 0.85, sin(atan(w.y, w.x) * 44.0)) * smoothstep(0.2100, 0.2200, length(w.xy * vec2(1.0, 1.06))) * (1.0 - smoothstep(0.004, 0.010, passo)), 0.0040);
			else if (abs(w.y + 0.002) < 0.024) solco(s, fregio(a * 22.0 * 0.1591549, 0.0588, w.y + 0.002, 0.0185, passo), 0.0020);
			if (p.x > 0.0) in_piu = 0.50 * smoothstep(0.35, 0.90, dot(normalize(w), vec3(-0.16, 0.72, -0.68)));          // sulla spalla scheggiata si è fatto casa
			else in_piu = -0.10;
		} else if (parte == 1) {
			// le due lame basse: lo stesso fregio, più piccolo
			vec3 w1 = m - vec3(0.408, 1.899, -0.076), w2 = m - vec3(0.424, 1.817, -0.074);
			if (abs(w1.y) < 0.026 && length(w1.xz) > 0.14) solco(s, fregio(atan(w1.x, w1.z) * 20.0 * 0.1591549, 0.0572, w1.y, 0.0175, passo), 0.0020);
			else if (abs(w2.y) < 0.026 && length(w2.xz) > 0.12) solco(s, fregio(atan(w2.x, w2.z) * 18.0 * 0.1591549, 0.0552, w2.y, 0.0165, passo), 0.0020);
			if (length(w2.xz) < 0.125 && m.y < 1.80) in_piu = -0.35;          // sotto alle lame non ci pioveva
		} else if (parte == 3 && mat == 0) {
			float a = atan(p.x, p.z + 0.034);
			if (abs(m.y - 1.345) < 0.030 && (m.x > 0.078 || p.z < 0.0)) solco(s, fregio(a * 26.0 * 0.1591549, 0.0640, m.y - 1.345, 0.0200, passo), 0.0022);
		} else if (parte == 4) {
			float a = atan(o.p.z + 0.090, o.p.y - 1.892), x = abs(o.p.x);
			if (abs(x - 0.705) < 0.026) solco(s, fregio(a * 10.0 * 0.1591549, 0.0580, x - 0.705, 0.0180, passo), 0.0020);
			if (x > 0.765 && x < 0.835) solco(s, riga(abs(fract(a * 8.0 * 0.1591549) - 0.5) * 0.066 - 0.012, 0.0020, passo), 0.0022);          // scanalature
		} else if (parte == 7) {
			vec3 w = m - GINOCCHIO;
			if (abs(w.x) < 0.021 && w.z > 0.02 && length(w.yz / vec2(0.142, 0.106)) > 1.02 && length(w.yz) < 0.215) solco(s, smoothstep(0.35, 0.85, sin(atan(w.y, w.z) * 30.0)) * (1.0 - smoothstep(0.004, 0.010, passo)), 0.0036);
		} else if (parte == 0 && mat == 0 && p.z > -0.02) {
			// due fili che seguono la costola e il sigillo
			float l = (m.x + abs(m.y - 1.752)) * 0.7071;
			if (l > 0.112 && m.y < 1.945) solco(s, riga(l - 0.122, 0.0020, passo) * smoothstep(0.170, 0.150, m.x), 0.0020);
			in_piu = -0.12;
		} else if (parte == 5) in_piu = -0.6;                         // il collo: la fiamma l'ha tenuto pulito
		else if (parte == 12) in_piu = 0.06;
		else if (parte == 9) {
			// la spada: fin qui stava piantata nel basamento, e la pietra è rimasta chiara; dove usciva, una riga di terra e di muschio
			float su = 1.545 + 0.070 * (rum3(o.q * 11.0) - 0.5) + 0.030 * (rum3(o.q * 34.0) - 0.5) + 0.10 * p.x, filo = p.y - su;
			s.c = mix(s.c, nudo * (0.95 + 0.28 * o.media) * vec3(1.06, 1.02, 0.95), smoothstep(-0.010, 0.026, filo) * 0.85);
			s.c *= mix(vec3(1.0), vec3(0.52, 0.44, 0.34), exp(-pow((filo + 0.016) / 0.026, 2.0)) * (0.45 + 0.55 * o.media));
			in_piu = -0.42 + 0.62 * exp(-pow((filo + 0.040) / 0.045, 2.0)) - step(0.0, filo) - 0.8 * step(p.y, 0.30);
			if (p.y < 0.34 && p.y > -0.90) { s.c *= mix(0.62, 1.0, o.spigolo); s.ruvida = 0.62; }          // l'impugnatura è consumata dalle mani
			s.c += fredda * exp(-max(abs(p.x) - 0.024, 0.0) * 46.0) * step(abs(p.y - 1.07), 0.57) * 0.035;
		}
		if (mat == 1) {
			// l'azzurro del mantello: ce n'è ancora in fondo alle pieghe, dove l'acqua non arrivava
			float resta = smoothstep(0.50, 0.64, fbm3(o.q * vec3(9.0, 4.0, 9.0) + 40.0) + 0.55 * (0.72 - o.pieghe) - 0.30 * smoothstep(0.3, 0.8, o.spigolo) - 0.16 * clamp(dot(n, PIOGGIA), 0.0, 1.0) + (parte == 3 ? 0.14 : 0.06));
			s.c = mix(s.c, azzurrite * (0.55 + 0.75 * o.media) * (0.80 + 0.30 * o.fine), resta * 0.84);
			s.h += 0.0008 * resta;
		}
		// la ruggine colata dalle catene
		if ((parte == 0 || parte == 13 || parte == 3) && p.z > -0.06) {
			float giu = sotto_catena(m.xy), a = atan(p.x, p.z + 0.03);
			float fili = 0.55 * rum(vec2(a * 13.0 + 0.8 * o.media, p.y * 1.6)) + 0.45 * rum(vec2(a * 47.0 + 1.2 * o.media, p.y * 3.0 + 7.0));
			float colata = (0.50 * exp(-giu * 24.0) + exp(-giu * 6.0) * smoothstep(0.42, 0.78, fili)) * (parte == 3 ? 0.55 : 1.0);
			float via = max(abs(m.x - mix(0.182, 0.198, clamp((p.y - 1.740) / 0.090, 0.0, 1.0))) - 0.034, 0.0);          // e accanto ai due tratti che scendono dritti sul petto
			colata = max(colata, smoothstep(1.700, 1.745, p.y) * smoothstep(1.965, 1.930, p.y) * exp(-via * 44.0) * (0.30 + 0.70 * smoothstep(0.40, 0.62, rum(vec2(m.x * 74.0, p.y * 6.0 + 3.0)))));
			s.c *= mix(vec3(1.0), vec3(0.74, 0.37, 0.20), clamp(colata, 0.0, 1.0) * 0.86);
			in_piu -= 0.25 * colata;
		}
		muschio_ = tappeto(o, p, n, in_piu);
	} else if (mat == 6 && parte == 16) {
		// ------------------------------------------------ le uova del corvo: azzurre, macchiate
		s.c = mix(vec3(0.32, 0.62, 0.66), vec3(0.17, 0.13, 0.09), smoothstep(0.60, 0.72, rum3(p * 170.0)) * 0.8);
		s.ruvida = 0.55; s.crepe = 0.0; s.nuda = 0.0;
	} else if (mat == 6) {
		// ------------------------------------------------ la pietra rotta: più chiara, a grana di zucchero, coi suoi strati di sbieco e lo sporco negli angoli
		float letti = rum(vec2(dot(o.q, vec3(0.25, 0.93, 0.27)) * 82.0 + 2.8 * o.media, 4.0));
		vec3 g = grana(o), c = nudo * vec3(1.17, 1.13, 1.03) * (0.60 + 0.56 * o.media) * g.x * (0.72 + 0.46 * letti);
		c = mix(c, c * vec3(0.50, 0.46, 0.38), smoothstep(0.98, 0.62, o.pieghe + 0.24 * (o.media - 0.5)) * 0.80);
		s.h += 0.0030 * o.media + 1.3 * g.z + 0.0022 * letti;
		if (parte == 7) {                                           // il ginocchio: mille anni sullo stesso scalino l'hanno piallato, e si vedono gli strati
			float strati = rum(vec2(length((abs(p) - GINOCCHIO).xy * vec2(1.0, 0.72)) * 120.0 + 9.0 * o.media + 6.0 * o.grande, 1.5));
			c = nudo * vec3(1.30, 1.24, 1.12) * mix(0.80, 1.08, strati) * (0.90 + 0.18 * o.fine);
			s.ruvida = 0.50; s.lucido = 0.40; s.h += 0.0006 * strati;
		} else if (parte == 10) {                                   // il basamento: i conci, con la malta scura
			vec2 g = vec2(o.p.x, o.p.z);
			float giunto = min(abs(g.x - 0.196 - 0.004 * o.media), max(abs(g.y + 0.028), 0.196 - g.x));
			c *= 0.86 + 0.20 * step(g.x, 0.196) + 0.10 * step(g.y, -0.028);
			c *= 1.0 - 0.60 * riga(giunto, 0.0050, passo); s.h -= 0.0050 * riga(giunto, 0.0050, passo);
			muschio_ = tappeto(o, p, n, 0.20 * step(giunto, 0.016) - 0.10 + 0.30 * smoothstep(0.23, 0.31, g.x));
		} else muschio_ = tappeto(o, p, n, -0.18);
		s.c = c; s.nuda = 0.0; s.crepe = 0.5;
	} else if (mat == 2) {
		// ------------------------------------------------ la lastra d'ardesia
		vec3 w = p - LASTRA, l = vec3(dot(w, LX), dot(w, LY), -dot(w, LZ));
		vec2 a = l.xy + vec2(0.33, 0.055), su = vec2(a.x * 0.99844 + a.y * 0.05582 - 0.340, -a.x * 0.05582 + a.y * 0.99844 - 0.067);          // il pezzo di sopra è scivolato, e con lui le righe
		bool sopra = su.y > rottura(su.x);
		vec2 g = sopra ? su : l.xy;
		float faccia = smoothstep(0.60, 0.85, abs(dot(n, LZ))), taglio = abs(g.y - rottura(g.x)), orlo = orlo_alto(g);
		float falde = fbm3(vec3(g * vec2(2.2, 5.0), 2.0) + 7.0) * 2.6, falda = floor(falde) + smoothstep(0.0, 0.10, fract(falde)), strati = rum(vec2(l.z * 420.0 + 2.0 * o.media, 3.0 + 9.0 * o.grande));
		vec3 c = ardesia * (0.58 + 0.50 * o.grande) * (0.82 + 0.34 * o.media) * mix(vec3(0.86, 1.06, 1.0), vec3(1.08, 0.95, 1.05), smoothstep(0.30, 0.70, rum(g * vec2(3.0, 6.0) + 20.0)));
		c *= 0.94 + 0.10 * fract(falde) * faccia;                                            // si sfoglia: gradini bassi, più chiari verso l'orlo
		c = mix(c, c * mix(0.55, 1.60, strati), 1.0 - faccia);
		c = mix(c, vec3(0.42, 0.50, 0.52), riga(rum(g * vec2(7.0, 52.0) + 4.0) - 0.5, 0.012, passo * 20.0) * 0.16 * faccia * smoothstep(0.52, 0.72, rum(g * vec2(6.0, 9.0) + 40.0)));          // graffi chiari
		s.c = c;
		s.h += (0.0016 * falda + 0.0006 * o.media) * faccia + 0.0030 * strati * (1.0 - faccia);
		s.ruvida = mix(0.80, 0.52, faccia); s.lucido = 0.40; s.nuda = 0.0; s.crepe = 0.35;
		vec3 luce = vec3(0.0);
		// la luce che passa dalla spaccatura
		luce += fredda * (0.90 * exp(-max(taglio - 0.013, 0.0) * 60.0) * (1.0 - faccia * 0.45));
		if (l.z > 0.030 && faccia > 0.2) {
			// dietro: il giuramento, quattordici righe fra due fili di cornice. Una è stata scalpellata via
			float cornice = max(abs(g.x) - 0.318, max(g.y - 0.628, -0.535 - g.y)), fila = floor((0.606 - g.y) / 0.0815), casella = floor((0.300 - g.x) / 0.0600);
			solco(s, max(riga(cornice, 0.0030, passo), riga(cornice - 0.012, 0.0016, passo)), 0.0030);
			vec2 u = vec2(0.300 - g.x - (casella + 0.5) * 0.0600, 0.606 - g.y - (fila + 0.5) * 0.0815);
			float caso = h21(vec2(casella * 3.1 + 5.0, fila * 7.7 + 1.0)), fine_riga = 6.0 + floor(4.99 * h21(vec2(fila, 31.0)));
			if (fila >= 0.0 && fila < 14.0 && casella >= 0.0 && casella < fine_riga && taglio > 0.020) {
				if (fila == 5.0) {                                           // il nome di chi non ha mantenuto
					float gradina = smoothstep(0.30, 0.70, rum(vec2(g.x * 150.0 + 20.0 * g.y, g.y * 26.0))) * smoothstep(0.036, 0.026, abs(u.y));
					s.c = mix(s.c, ardesia * (1.35 + 0.8 * o.fine), gradina * 0.70); s.h -= 0.0040 * gradina;
				} else {
					float d = lettera(vec2(u.x, -u.y) / 0.0590, caso) * 0.0590, inciso = segno(d, passo) * min(1.0, 0.0085 / passo);
					// si spengono dall'alto in basso man mano che lo si ferisce; qualcuna era già spenta; e una luce le percorre, una dopo l'altra: le rilegge senza riposo
					float spenta = smoothstep(-0.02, 0.02, ferite * 1.06 - (fila + 0.25 + 0.75 * caso) / 14.0), quale = fila * 10.0 + casella, legge = fract(TIME * 0.045 + suo) * 150.0 - quale;
					float arde = (1.0 - spenta) * step(0.13, fract(caso * 53.7)) * (0.62 + 0.16 * sin(TIME * 1.3 + caso * 40.0) + 1.1 * exp(-abs(legge) * 0.55) * step(-3.0, legge));
					solco(s, inciso, 0.0045);
					luce += fredda * inciso * arde * 1.35 + fredda * arde * 0.16 * exp(-max(d, 0.0) * 95.0) * mix(0.35, 1.0, notte);
				}
			}
		} else if (l.z < -0.030 && faccia > 0.2) {
			// davanti, dietro al collo mozzo: il sigillo del tempio, grande, dentro a un giro di tacche. Gli manca il pezzo che è caduto
			vec2 m = g - vec2(-0.030, 0.375);
			float r = length(m), an = atan(m.y, m.x), giro = max(max(riga(r - 0.205, 0.0040, passo), riga(r - 0.158, 0.0026, passo)), segno(max(abs(r - 0.1815) - 0.012, abs(fract(an * 24.0 * 0.1591549) - 0.5) * 0.0475 - 0.0065), passo));
			giro = max(giro, sigillo(m, 0.150, passo) * step(r, 0.156));
			solco(s, giro, 0.0045);
			luce += fredda * giro * (0.55 + 0.20 * sin(TIME * 1.1 + r * 20.0)) * (1.0 - smoothstep(0.75, 1.0, ferite));
		}
		// la ruggine che cola sotto alle due catene
		float giu = min(l.y < -0.262 ? -0.262 - l.y : 9.0, l.y < 0.268 ? 0.268 - l.y : 9.0), colata = (0.55 * exp(-giu * 30.0) + exp(-giu * 6.5) * smoothstep(0.45, 0.72, rum(vec2(l.x * 60.0 + 0.8 * o.media, l.y * 2.4)))) * faccia * step(0.0, l.z);
		s.c = s.c * mix(vec3(1.0), vec3(1.15, 0.54, 0.26), clamp(colata, 0.0, 1.0) * 0.90) + ruggine * 0.10 * clamp(colata, 0.0, 1.0);
		s.luce = luce * mix(0.70, 1.0, notte);
		muschio_ = tappeto(o, p, n, -0.30 + 1.05 * exp(-orlo * 17.0) * smoothstep(-0.10, 0.10, g.x) + 0.20 * exp(-orlo * 6.0) * cola(g * 1.4));
	} else if (mat == 3) {
		// ------------------------------------------------ il ferro: bruno scuro, con la ruggine a chiazze (qualche punto è nuovo), lustro dove le maglie si sfregano
		// la ruggine prende dove l'acqua resta, nelle conche e fra una maglia e l'altra, e lascia nudo il dorso: a macchie sparse la catena pareva lava
		vec3 w = STORTO * o.q;
		float fitta = rum3(w * 54.0 + 20.0), fina = rum3(w * 150.0), chiazze = smoothstep(0.36, 0.66, fbm3(w * 9.0 + 3.0) + 0.55 * (0.82 - o.pieghe) - 0.16 * smoothstep(0.35, 0.90, o.spigolo) + 0.22 * (fitta - 0.5));
		vec3 c = mix(ferro * vec3(1.55, 1.35, 1.25) * (0.66 + 0.68 * fina), ruggine * (0.52 + 0.80 * fitta) * (0.82 + 0.36 * fina), chiazze);
		c = mix(c, ruggine * vec3(1.75, 1.60, 1.25), smoothstep(0.64, 0.84, rum3(w * 84.0 + 11.0)) * smoothstep(0.4, 0.9, chiazze) * 0.40);
		c *= mix(0.40, 1.0, smoothstep(0.25, 0.85, o.pieghe));
		float lustro = smoothstep(0.62, 0.95, o.spigolo + 0.40 * (fitta - 0.5)) * smoothstep(0.60, 0.92, o.pieghe) * (1.0 - 0.80 * chiazze);
		s.c = mix(c, vec3(0.110, 0.098, 0.090), lustro * 0.55);
		s.met = 0.30 * (1.0 - chiazze); s.ruvida = mix(mix(0.66, 0.46, lustro), 0.95, chiazze); s.lucido = 0.30; s.h += 0.0018 * chiazze + 0.0012 * fina; s.nuda = 0.0; s.crepe = 0.0;
	} else if (mat == 4 || (parte == 9 && abs(p.z) > 0.050 && length((p.xy - vec2(0.0, 0.378)) / vec2(0.034, 0.040)) < 1.14)) {
		// ------------------------------------------------ quello che è inciso e fa luce
		s.c = fredda * vec3(0.05, 0.10, 0.12); s.ruvida = 0.30; s.lucido = 0.6; s.nuda = 0.0; s.crepe = 0.0;
		if (parte == 9) {
			vec2 g = (p.xy - vec2(0.0, 0.378)) / vec2(0.034, 0.040);
			float r = length(g);
			if (r < 2.0) {                                          // la gemma: tonda qualunque triangolo ci sia sotto, nel suo castone; dentro si muove la stessa fiamma
				float viva = fbm(g * 1.7 + vec2(0.0, -TIME * 0.45));
				s.luce = (fredda * (0.10 + 1.05 * smoothstep(1.05, 0.05, length(g - vec2(0.12, -0.26))) * (0.55 + 0.75 * viva)) + vec3(0.42, 0.46, 0.44) * smoothstep(0.24, 0.06, length(g - vec2(-0.34, 0.38)))) * smoothstep(1.0, 0.90, r);
				s.c = mix(s.c, nudo * 0.16, smoothstep(0.92, 1.0, r)); s.ruvida = mix(0.12, 0.8, smoothstep(0.92, 1.0, r));
				s.h -= 0.0040 * smoothstep(0.92, 1.0, r);
			} else {
				float corre = 0.5 + 0.5 * sin(p.y * 15.0 - TIME * 2.6 + 2.0 * rum(vec2(p.y * 6.0, TIME * 0.5))), mezzo = smoothstep(0.026, 0.004, abs(p.x));
				s.luce = fredda * (0.34 + 0.55 * corre * mezzo + 0.30 * mezzo) + vec3(0.45, 0.30, 0.38) * pow(corre, 6.0) * mezzo;
			}
		} else {
			vec2 m = vec2(p.x, p.y - 1.752);
			float sotto_ = fbm(m * 26.0 + vec2(0.0, -TIME * 0.22)), segni = sigillo(m, 0.0890, passo);
			s.luce = fredda * vec3(0.30, 0.42, 0.44) * (0.25 + 1.10 * sotto_) * (0.45 + 0.55 * o.pieghe) + (fredda * 0.95 + vec3(0.25, 0.10, 0.14)) * segni;
			s.h += 0.0020 * segni;
		}
	} else if (mat == 7) {
		// ------------------------------------------------ i rami del nido
		vec3 w = p - vec3(0.238, 2.258, -0.385);                    // il centro del nido: gli stecchi fini gli girano attorno, incrociati
		float a = atan(w.x, w.z), u = w.y * 62.0 + 0.8 * sin(a * 2.0 + 1.0) + 1.4 * rum(vec2(a * 3.0, w.y * 40.0)), v = w.y * 48.0 - 1.1 * sin(a * 3.0) + length(w.xz) * 40.0;
		float primo = 1.0 - abs(fract(u) * 2.0 - 1.0), sotto_ = 1.0 - abs(fract(v) * 2.0 - 1.0), sopra = smoothstep(0.30, 0.55, primo), vena = max(primo * sopra, sotto_ * 0.72);
		vec3 legno = mix(vec3(0.150, 0.088, 0.045), vec3(0.330, 0.245, 0.150), h21(vec2(floor(mix(v, u, sopra)), floor(a * 1.6 + mix(3.0, 0.0, sopra)))));
		s.c = legno * mix(0.22, 1.15, vena) * mix(0.40, 1.0, o.pieghe); s.h += 0.0045 * vena; s.ruvida = 0.92; s.nuda = 0.0; s.crepe = 0.0;
	}
	// di notte la passata finale dà a tutti i grigi la tinta viola del cielo: con un po' meno rosso la pietra resta azzurra, sennò diventava lilla
	if (mat < 2 || (mat == 6 && parte != 16)) s.c *= mix(vec3(1.0), vec3(0.80, 1.0, 0.92), notte);
	if (muschio_ > -0.04) verde(o, n, s, muschio_);
	// la fiamma fredda che ha dentro: verde fondo nelle pieghe, quasi bianca dove arde
	float vivo = clamp(0.30 + 0.70 * (1.0 - o.pieghe) + 0.90 * (fbm3(o.p * 14.0 + vec3(0.0, -TIME * 0.30, suo * 9.0)) - 0.5), 0.0, 1.0);
	s.fuoco = mix(vec3(0.002, 0.035, 0.034), mix(fredda * 0.40, vec3(0.13, 0.60, 0.49), smoothstep(0.60, 1.0, vivo)), smoothstep(0.12, 0.80, vivo)) * mix(1.0, 0.70, notte);          // di notte la passata finale lo farebbe bianco
	// di notte la pietra tiene un filo di luce sua, sennò le gambe si perdono nel buio
	s.luce += s.c * vec3(0.15, 0.24, 0.29) * notte * (0.35 + 0.65 * o.pieghe);
	// e quella che gli esce dal collo rischiara le spalle, la lastra, il nido
	if (parte == 0 || parte == 1 || parte == 5 || parte == 11 || parte == 14 || parte == 15 || parte == 16) {
		vec3 verso = FIAMMA - p;
		float l = length(verso), trema = 0.86 + 0.09 * sin(TIME * 9.0 + suo * 7.0) + 0.05 * sin(TIME * 23.0);
		s.luce += (s.c + 0.015) * fredda * exp(-l * 4.6) * clamp(dot(verso / l, n) * 0.75 + 0.25, 0.0, 1.0) * mix(0.7, 4.2, notte) * trema;
	}
}
#define PELLE pelle_giurato
#include "res://shader/cotto_corpo.gdshaderinc"

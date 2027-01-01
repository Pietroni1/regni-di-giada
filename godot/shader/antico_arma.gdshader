shader_type spatial;
// Le armi nello stile antico: prende il posto di arma.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Ferro vecchio dipinto a tre millimetri il pixel: chi gioca ha l'arma davanti tutto il tempo, e a
// tre centimetri era una scacchiera. Il piatto è nero di forgia, la tempra corre chiara lungo il filo con le sue onde, la mola ha lasciato i suoi colpi di traverso, nel taglio ci sono tacche vere (lì il ferro
// non c'è), alla guardia la ruggine. I segni sono solchi larghi: di giorno scuri, di notte con la brace in fondo. Il potenziamento arde nelle crepe e sul filo, mai su tutto il ferro: quello resta nero.
//   parte: 0 pezzi di metallo · 1 lama · 2 asta o flettente · 3 fasciatura a giri stretti · 4 elsa fasciata a rombi, con la pelle di razza sotto · 5 un tizzone (occhi, gemme) · 6 legno, paglia e lacca senza venatura propria
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

global uniform float notte;

uniform vec3 tinta : source_color = vec3(0.8, 0.82, 0.86);
uniform float metallo = 0.5;
uniform float ruvido = 0.3;
uniform int parte = 0;
uniform int motivo = 0;
uniform float segni = 0.0;
uniform vec3 scuro : source_color = vec3(0.05, 0.07, 0.16);
uniform vec3 lume : source_color = vec3(0.6, 0.8, 1.0);
uniform vec2 tratto = vec2(0.1, 1.4);
uniform float largo = 0.12;
uniform vec3 brace : source_color = vec3(0.0);
uniform float brace_forza = 0.0;

const float FITTA = 304.0;          // pixel dipinti in un metro d'arma: le pelli (80 al metro) 3,8 volte più fitte

varying vec3 pos;
varying vec3 nor;
varying float lustro;               // quanto la luce ci striscia sopra (il ferro molato sì, la ruggine e il legno no)

void vertex() {
	pos = VERTEX;
	nor = NORMAL;
}

vec4 pelle(int quale, vec2 m, vec2 fitta, vec2 gx, vec2 gy) { return textureGrad(scolpite, vec3(m * fitta / LATO, float(quale)), gx * fitta / LATO, gy * fitta / LATO); }

// Una riga larga 2w che da lontano non sparisce a puntini: si allarga fino al punto dello schermo e intanto si spegne.
float riga(float d, float w, float punto) {
	float l = max(w, punto * 0.8);
	return smoothstep(l, l * 0.3, abs(d)) * min(1.0, 1.25 * w / l);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// Gli stessi segni inventati di arma.gdshader (niente che somigli a una scrittura vera), ma tirati col pennello: il tratto si gonfia e si strozza.
float glifo(vec2 q, float id) {
	float a = h21(vec2(id * 1.37 + 0.21, 2.3)), b = h21(vec2(id * 2.11 + 5.7, 7.9)), c = h21(vec2(id * 0.73 + 9.4, 13.1)), d;
	if (h21(vec2(id * 3.3, 4.4)) > 0.5) q.x = -q.x;
	if (a < 0.2) d = min(abs(length(q) - 0.46), length(q) - 0.08);
	else if (a < 0.4) d = abs(max(length(q) - 0.52, 0.447 - length(q - vec2(0.26, 0.094))));
	else if (a < 0.6) d = abs((abs(q.x) * 1.25 + abs(q.y)) - 0.60) * 0.66;
	else if (a < 0.8) d = abs(q.x - 0.34 * sin(q.y * 4.2)) * 0.62 + max(abs(q.y) - 0.62, 0.0);
	else d = min(seg(q, vec2(0.0, -0.58), vec2(0.0, 0.58)), abs(length(q - vec2(0.42, 0.0)) - 0.2));
	vec2 t = q - vec2(0.0, 0.80), f = q + vec2(0.0, 0.80);
	if (b < 0.25) d = min(d, seg(t, vec2(-0.55, 0.0), vec2(0.55, 0.0)));
	else if (b < 0.5) d = min(d, min(seg(t, vec2(-0.5, -0.16), vec2(0.0, 0.16)), seg(t, vec2(0.0, 0.16), vec2(0.5, -0.16))));
	else if (b < 0.75) d = min(d, min(length(t - vec2(-0.3, 0.0)), length(t - vec2(0.3, 0.0))) - 0.06);
	if (c < 0.3) d = min(d, seg(f, vec2(0.0, 0.30), vec2(0.0, -0.16)));
	else if (c < 0.6) d = min(d, seg(f, vec2(-0.5, 0.08), vec2(0.5, -0.1)));
	else if (c < 0.85) d = min(d, abs(length(f) - 0.16));
	return d - 0.07 * (pn_rr(q * 2.6 + id * 7.0) - 0.35);
}

// Falci di luna, una di qua e una di là, e una spina fra l'una e l'altra.
float lune(vec2 q, float id, float passo) {
	float v = mod(id, 2.0) * 2.0 - 1.0, d = max(length(q) - 0.95, 0.80 - length(q - vec2(v * 0.52, 0.1)));
	return min(d, seg(q, vec2(0.0, passo * 0.5 - 0.40), vec2(0.0, passo * 0.5 + 0.4)) - 0.10);
}

void fragment() {
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), su = vec3(0.0);
	vec2 m0, gx, gy, m, s;
	float l = luma(tinta), caldo = smoothstep(0.30, 0.60, (tinta.r - tinta.b) / max(tinta.r, 0.001));
	vec3 base = antica(tinta, 0.55);
	float t = 0.40, lungo = 0.0, solco = 0.0, lembo = 0.0, arde = 0.0, resta = 1.0, seg_caldo = 0.0;
	lustro = 0.0;
	// la superficie in metri, secondo il pezzo
	if (parte == 1) m0 = vec2(UV.x * largo, UV.y);
	else if (parte == 2) m0 = vec2(UV.x * max(UV2.x, 0.02), UV.y);
	else if (parte == 3 || parte == 4) m0 = vec2(atan(pos.x, pos.z) * 0.027, UV2.x > 0.0 ? UV.y : pos.y);
	else { vec3 a = abs(nor); m0 = a.y > max(a.x, a.z) ? pos.xz : (a.x > a.z ? pos.zy : pos.xy); }
	gx = dFdx(m0);
	gy = dFdy(m0);
	if (length(gx) + length(gy) > 0.2) { gx = vec2(0.002, 0.0); gy = vec2(0.0, 0.002); }          // dove le coordinate saltano (il giro che si chiude)
	vec2 tt = m0 * FITTA, manca = (floor(tt) + 0.5 - tt) / FITTA;
	s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.012 / max(length(px * s.x + py * s.y), 1e-5));
	m = m0 + manca;
	float punto = max(length(gx), length(gy)), fino = clamp(1.6 - punto * 90.0, 0.0, 1.0);          // un punto dello schermo in metri; da lontano i graffi si sciolgono nella tinta

	if (parte == 1) {                                                  // ------------------------------------- la lama
		// le tacche di chi l'ha usata prima: mancano pezzi di filo, per davvero
		float cella = floor(UV.y / 0.115), dado = pn_h(cella * 3.7 + largo * 91.0), fonda = step(0.40, dado) * mix(0.0040, 0.0125, pn_h(cella * 9.1 + 4.0));
		float dove = (cella + 0.25 + 0.5 * pn_h(cella * 5.3 + 2.0)) * 0.115;
		float dal_filo = m0.x + 0.0016 * (pn_rr(vec2(UV.y * 260.0, cella)) - 0.5) - fonda * max(1.0 - abs(UV.y - dove) / (0.75 * fonda + 0.004), 0.0);
		if (dal_filo < 0.0) discard;
		float u = clamp(m.x / largo, 0.0, 1.0), y = m.y, e = max(dal_filo + manca.x, 0.0);
		vec4 k = pelle(FERRO, m + vec2(l * 3.1, 0.0), vec2(3.8), gx, gy);
		base = mix(base, luma(base) * vec3(0.76, 1.0, 1.36), 0.85 * (1.0 - caldo)) * 0.80;          // (la passata finale scalda tutto: un grigio neutro diventava legno)
		float macchie = pelle(MARMO, m + vec2(0.37, l * 2.0), vec2(4.0), gx, gy).a;
		float mola = pn_rr(vec2((y + m.x * 0.45) * 170.0, m.x * 14.0));
		float onda = largo * (0.24 + 0.045 * sin(y * 43.0 + 3.0 * pn_r(y * 9.0)) + 0.13 * (pn_r(y * 27.0) - 0.5)), tempra = smoothstep(onda + 0.004, onda - 0.003, m.x);
		bool smusso = u < 0.36, piatto = !smusso && u < 0.64;
		t = smusso ? 0.42 : (piatto ? 0.30 : 0.36);
		t += (k.r - 0.40) * (k.r < 0.40 ? 0.34 : 0.95) * mix(1.0, 0.45, tempra) + 0.16 * (macchie - 0.5);
		t += 0.16 * tempra + 0.14 * riga(m.x - onda, 0.0055, punto) * (0.3 + 1.2 * pn_r(y * 60.0)) + 0.17 * (mola - 0.5) * fino * (smusso ? 1.0 : 0.45);
		// gli spigoli del piatto: consumati dalla parte della luce, sporchi dall'altra
		t += 0.16 * riga(m.x - 0.36 * largo + 0.0025, 0.0045, punto) - 0.13 * riga(m.x - 0.36 * largo - 0.0045, 0.0055, punto);
		t += 0.12 * riga(m.x - 0.64 * largo - 0.0025, 0.0045, punto) - 0.12 * riga(m.x - 0.64 * largo + 0.0045, 0.0055, punto);
		t -= 0.10 * smoothstep(0.80, 0.97, u) - 0.20 * riga(m.x - largo + 0.003, 0.0045, punto) * (0.4 + k.b);
		if (segni <= 0.0) {                                             // lo sguscio: un canale lungo il piatto, buio da una parte e chiaro dall'altra
			float g = (m.x - 0.5 * largo) / (0.085 * largo), c_e = smoothstep(1.2, 0.85, abs(g)) * smoothstep(tratto.y, tratto.y - 0.035, y + 0.02 * g * g);
			t += c_e * (g < -0.1 ? -0.17 : 0.09);
		}
		float filo = smoothstep(max(0.0085, punto * 1.1), 0.0015, e);
		t += 0.36 * filo * (0.55 + 0.6 * pn_r(y * 38.0));
		// la ruggine (sul bronzo, il verderame) dove la lama non si asciuga mai: alla guardia e a chiazze sul piatto
		float rug = smoothstep(0.52, 0.68, macchie * 0.72 + 0.26 * k.a + 0.30 * smoothstep(0.24, 0.0, y - tratto.x + 0.18) + 0.14 * k.g - 0.30 * tempra);
		base = mix(base, mix(vec3(0.100, 0.044, 0.017), vec3(0.036, 0.060, 0.040), caldo), 0.78 * rug);
		if (motivo == 2 || motivo == 6) {                               // le lame di chi miete e di chi sgozza: sangue secco che cola dal filo
			float sa = smoothstep(0.56, 0.63, 0.66 * pn_rr(vec2(y * 12.0 + 5.0, m.x * 7.0)) + 0.34 * pn_rr(vec2(y * 48.0, m.x * 10.0)) + 0.16 * (1.0 - u) - 0.04) * (1.0 - 0.6 * filo);
			base = mix(base, vec3(0.046, 0.0060, 0.0036), 0.80 * sa);
			t = mix(t, 0.30 + 0.5 * (t - 0.30), 0.5 * sa);
		}
		lungo = clamp((y - tratto.x) / (tratto.y - tratto.x), 0.0, 1.0);
		if (segni > 0.0 && y > tratto.x && y < tratto.y) {
			if (motivo == 6) {                                           // crepe che dal dorso scendono verso il filo e si perdono prima
				vec2 q = vec2(y * 8.5 + u * 1.1, u * 1.9 + 0.3 * pn_r(y * 21.0));
				vec2 ce = celle(q);
				float piena = smoothstep(0.16, 0.42, u) * smoothstep(0.30, 0.55, pn_rr(q * 1.3 + 9.0) + 0.25 * (u - 0.5));
				solco = riga(ce.x * 0.075, 0.0042, punto) * piena;
				lembo = riga(ce.x * 0.075 - 0.0075, 0.0040, punto) * piena;
			} else {
				float mi = largo * 0.27, passo = mi * (motivo == 1 ? 2.6 : 2.8), c_y = (m0.y - tratto.x) / passo, id = floor(c_y) + 3.0;
				vec2 q = vec2(m0.x - 0.5 * largo, (fract(c_y) - 0.5) * passo) / mi, via = vec2(0.20, -0.16);
				float d = motivo == 1 ? glifo(q, id) : lune(q, id, passo / mi), d2 = motivo == 1 ? glifo(q - via, id) : lune(q - via, id, passo / mi), w = motivo == 1 ? 0.125 : 0.02, sf = max(punto / mi * 0.9, 0.06);
				solco = smoothstep(w + sf, w - 0.02, d) * clamp(2.2 - punto * 110.0, 0.35, 1.0);
				lembo = smoothstep(w + sf, w, d2) * (1.0 - solco) * fino;
			}
		}
		lustro = (0.35 + 0.65 * max(tempra, filo)) * (1.0 - 0.8 * rug);
		if (brace_forza > 0.0) {
			// a chiazze d'un palmo che salgono verso la punta; fra l'una e l'altra il ferro è freddo
			float chiazza = pn_rr(vec2(u * 1.6 + 0.35 * sin(y * 9.0), y * 5.5 - TIME * 0.8)), viva = smoothstep(0.40, 0.80, chiazza);
			float larga = textureGrad(scolpite, vec3((m + vec2(l * 3.1, 0.0)) * 3.8 / LATO, float(FERRO)), max(abs(gx), vec2(0.022, 0.0)), max(abs(gy), vec2(0.0, 0.022))).r;
			float crepa = smoothstep(0.31, 0.15, k.r) * (0.22 + 0.80 * viva), attorno = smoothstep(0.385, 0.30, larga) * (0.14 + 0.30 * viva);
			float orlo = smoothstep(0.006 + 0.016 * pn_r(y * 26.0 - TIME * 1.4), 0.0, e) * (0.10 + 0.86 * smoothstep(0.38, 0.72, pn_r(y * 11.0 - TIME * 0.9)));
			arde = max(max(crepa, orlo), max(attorno, viva * (0.06 + 0.52 * k.r)));
		}
	} else if (parte == 2) {                                           // ------------------------- aste e flettenti
		bool osso = l > 0.16;
		vec4 k = osso ? pelle(OSSO, m, vec2(4.2, 2.6), gx, gy) : pelle(LEGNO, m + vec2(l * 5.0, 0.0), vec2(5.2, 2.6), gx, gy);
		float macchie = pelle(MARMO, m + 0.21, vec2(5.0), gx, gy).a, y = m.y, giro = max(UV2.x, 0.02);
		t = 0.40 + (k.r - 0.40) * 1.25 + 0.20 * (macchie - 0.5);
		base = mix(base, osso ? vec3(0.070, 0.046, 0.022) : base * vec3(0.55, 0.50, 0.48), (osso ? 0.55 : 0.6) * smoothstep(0.50, 0.74, k.g * 0.5 + macchie * 0.5));
		lungo = clamp((y - tratto.x) / (tratto.y - tratto.x), 0.0, 1.0);
		if (motivo == 3) {                                              // l'arco: legature di tendine che tengono insieme il flettente, più fitte verso la punta
			float c_y = pow(clamp(y / 1.1, 0.0, 1.0), 0.8) * 7.0, f = (fract(c_y) - 0.5) * 0.155, fascia = smoothstep(0.0150, 0.0115, abs(f)) * step(0.5, c_y);
			float filo = fract(y / 0.0072 + UV.x * 1.0);
			base = mix(base, antica(vec3(0.19, 0.125, 0.065), 0.0), fascia);
			t = mix(t, 0.40 + 0.26 * (0.5 - abs(filo - 0.5)) * 2.0 * fino - 0.13 * fino + 0.10 * (macchie - 0.5), fascia);
			t -= 0.20 * riga(abs(f) - 0.0165, 0.0035, punto);
		} else if (segni > 0.0 && y > tratto.x && y < tratto.y) {       // il conto: quattro tacche e una di traverso. Ognuna è qualcuno
			float passo = 0.108, c_y = (y - tratto.x) / passo, id = floor(c_y), largo_t = min(0.030, giro * 0.24);
			vec2 q = vec2((fract(UV.x - id * 0.237 - 0.2 * pn_h(id + 2.0) + 0.5) - 0.5) * giro, (fract(c_y) - 0.5) * passo);
			float quale = clamp(floor(q.y / 0.0155) + 0.5, -1.5, 1.5), corta = largo_t * (0.72 + 0.28 * pn_h(quale * 3.1 + id * 7.0));
			float d = abs(q.y - quale * 0.0155 - 0.10 * q.x) + max(abs(q.x) - corta, 0.0) * 2.0;
			if (pn_h(id * 5.1) > 0.22) d = min(d, seg(q, vec2(-largo_t * 1.05, -0.027), vec2(largo_t * 1.05, 0.027)));
			solco = riga(d, 0.0042, punto);
			lembo = riga(d - 0.0058, 0.0032, punto) * step(0.0, q.y - quale * 0.0155) * fino;
		}
		if (brace_forza > 0.0) {
			float chiazza = pn_rr(vec2(UV.x * 3.0, y * 5.0 - TIME * 0.7)), viva = smoothstep(0.42, 0.80, chiazza);
			arde = smoothstep(0.30, 0.13, k.r) * (0.30 + 0.70 * viva) * (motivo == 3 ? 1.0 : 0.6) + 0.34 * viva * smoothstep(0.30, 0.5, k.b) * step(float(motivo), 3.5);
		}
	} else if (parte == 3) {                                           // ------------------------- fasciature a giri stretti
		float y = m.y / 0.0115 + 0.35 * sin(atan(pos.x, pos.z)), f = abs(fract(y) - 0.5) * 2.0, giro = pn_h(floor(y) * 1.7 + l * 40.0), vede = clamp(2.0 - punto * 260.0, 0.0, 1.0);
		vec4 k = pelle(TELA, m, vec2(3.2), gx, gy);
		t = 0.40 + (0.20 - 0.40 * f * f) * vede + 0.14 * (giro - 0.5) * vede + (k.r - 0.40) * 0.55 * fino + 0.24 * (k.a - 0.5);
		base = mix(base, base * vec3(0.52, 0.46, 0.42), smoothstep(0.48, 0.70, k.a));          // unto e fango delle mani
	} else if (parte == 4) {                                           // ------------------------- l'elsa fasciata: nastro incrociato, e nei rombi la pelle di razza
		float an = atan(pos.x, pos.z) / TAU, v = m.y / 0.050, a = abs(fract(an * 2.0 + 0.5) * 2.0 - 1.0), b = abs(fract(v) * 2.0 - 1.0), d = a * 1.05 + b, vede = clamp(2.0 - punto * 110.0, 0.0, 1.0);
		vec4 k = pelle(TELA, m, vec2(3.2), gx, gy);
		float rombo = smoothstep(0.66, 0.60, d);
		vec2 gr = fract(vec2(m.x, m.y) / 0.0068) - 0.5;
		float nastro = 0.44 + 0.17 * cos((d - 1.15) * 5.2) + (k.r - 0.40) * 0.5 * fino - 0.20 * riga(a - 0.94, 0.07, 0.0) * step(0.5, b) + 0.14 * (k.a - 0.5);
		float razza = 0.34 + 0.34 * smoothstep(0.42, 0.10, length(gr)) * fino + 0.10 * (k.a - 0.5) - 0.30 * smoothstep(0.34, 0.62, d);
		base = mix(base, antica(vec3(0.40, 0.33, 0.22), 0.0), rombo * vede);
		t = mix(0.40, mix(nastro - 0.16 * smoothstep(0.84, 0.66, d), razza, rombo), vede);
		base = mix(base, base * vec3(0.50, 0.44, 0.40), 0.7 * smoothstep(0.50, 0.72, k.a));
	} else if (parte == 5) {                                           // ------------------------- un tizzone: crosta nera, e sotto arde
		vec3 q = pos * 46.0;
		float n = rum3(q + vec3(0.0, -TIME * 0.5, 0.0)) * 0.6 + rum3(q * 2.3 - vec3(0.0, TIME * 0.9, 0.0)) * 0.4, fronte = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		arde = clamp(0.28 + 0.95 * smoothstep(0.25, 0.75, n) * (0.35 + 0.75 * fronte), 0.0, 1.0);
		t = 0.10;
		solco = 1.0;
	} else if (parte == 6) {                                           // ------------------------- legno, paglia e lacca, stesi dai tre lati
		vec3 a = abs(nor);
		vec2 lu = a.y > max(a.x, a.z) ? m : vec2(atan(pos.x, pos.z) * 0.027, m.y);
		vec4 k = pelle(LEGNO, lu + vec2(l * 5.0, 0.0), vec2(5.2, 2.6), gx, gy);
		float macchie = pelle(MARMO, m + 0.21, vec2(5.0), gx, gy).a;
		t = 0.40 + (k.r - 0.40) * 1.25 + 0.22 * (macchie - 0.5);
		base = mix(base, base * vec3(0.52, 0.46, 0.42), 0.6 * smoothstep(0.50, 0.74, k.g * 0.5 + macchie * 0.5));
	} else {                                                           // ------------------------- guardie, puntali, spunzoni
		bool osso = l > 0.22 && caldo < 0.9;
		vec4 k = pelle(osso ? OSSO : (caldo > 0.5 ? BRONZO : FERRO), m + vec2(l * 3.0, 0.0), vec2(3.8), gx, gy);
		float macchie = pelle(MARMO, m + 0.11, vec2(6.0), gx, gy).a, curva = length(fwidth(nor)) / max(length(fwidth(pos)), 1e-5);          // le punte sottili si consumano per prime
		t = 0.40 + (k.r - 0.40) * 1.15 + 0.20 * (macchie - 0.5) + 0.24 * smoothstep(45.0, 190.0, curva) * (0.4 + k.b);
		float rug = smoothstep(0.48, 0.70, 0.55 * macchie + 0.45 * k.g);
		if (!osso) base = mix(base, luma(base) * vec3(0.88, 1.0, 1.16), 0.6 * (1.0 - caldo));
		base = mix(base, caldo > 0.5 ? vec3(0.034, 0.056, 0.038) : vec3(0.062, 0.031, 0.015), (osso ? 0.2 : 0.42) * rug);
		lustro = osso ? 0.0 : 0.55 * (1.0 - rug);
		if (segni > 0.0) solco = smoothstep(0.24, 0.10, pelle(FERRO, m + vec2(l * 9.0, 0.3), vec2(1.5), gx, gy).r) * 0.60 * smoothstep(0.42, 0.58, macchie);          // poche crepe lunghe (quelle fitte erano puntini accesi)
	}

	// di giorno i segni sono solo incisi; col buio la brace si sveglia in ordine, dall'impugnatura alla punta, e il ferro attorno si fa più nero
	float desto = segni > 0.0 ? smoothstep(lungo * 0.6, lungo * 0.6 + 0.4, notte) : 0.0;
	vec3 al_buio = scuro / max(luma(scuro), 1e-4) * luma(base);
	base = mix(base, mix(base, al_buio, 0.34) * 0.74, desto * (parte == 0 ? 0.4 : 0.9));          // (di più, e una lama verde di notte diventava viola)
	vec3 luce = vec3(0.0);
	if (parte == 5) {
		luce = pn_brace(brace_forza > 0.0 ? brace : lume, arde) * 1.15;
		base *= 0.25;
	} else {
		float corre = pow(0.5 + 0.5 * sin(TAU * (m.y * 0.8 - TIME * 0.20)), 9.0), sveglio = max(desto, segni > 0.95 ? 0.30 : 0.0) * min(segni, 1.0);
		t = mix(t, 0.10 + 0.25 * t, solco * 0.9) + 0.20 * lembo;
		float cova = solco * sveglio;
		if (cova > 0.01) {
			vec3 sua = brace_forza > 0.0 ? mix(brace, lume, 0.35) : lume;
			luce = pn_brace(sua, (0.46 + 0.34 * corre + 0.34 * (pn_rr(m * 70.0) - 0.4)) * (0.45 + 0.55 * sveglio)) * smoothstep(0.10, 0.55, cova);
		}
		if (brace_forza > 0.0) {
			arde *= clamp(0.62 + 0.26 * brace_forza, 0.0, 1.12) * (1.0 - 0.5 * solco);
			float brucia = smoothstep(0.17, 0.34, arde);
			luce = max(luce, pn_brace(brace, arde) * brucia);
			base *= 1.0 - 0.72 * brucia;
			base = mix(base, luma(base) * vec3(1.10, 0.98, 0.88), 0.5 * min(brace_forza, 1.0) * (1.0 - brucia));
			lustro *= 1.0 - brucia;
		}
	}
	ALBEDO = rampa(base, clamp(t, 0.0, 1.0));
	EMISSION = luce;
	ROUGHNESS = 1.0;
	LIGHT_VERTEX = VERTEX + px * s.x + py * s.y + NORMAL * 0.012;
}

void light() {
	float a = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, a, ATTENUATION, LIGHT_IS_DIRECTIONAL);
	// il colpo di luce sul ferro molato, a tre pennellate: è quello che fa vedere una lama che gira
	if (lustro > 0.02) SPECULAR_LIGHT += LIGHT_COLOR / PI * (floor(pow(max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0), 26.0) * lustro * 3.0 + 0.5) / 3.0) * ATTENUATION * step(0.0, a) * 0.11;
}

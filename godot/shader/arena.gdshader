shader_type spatial;
// Il pavimento dell'Arena del Loto Cremisi: il cuore del fiore. In mezzo, un loto intarsiato a tre giri di petali di porfido coi filetti d'oro attorno a
// un bottone di bronzo; poi lastre a corsi sfalsati, consumate e segnate dai colpi, coi quattro viali che vanno alle porte (un loto a ogni passo); al
// bordo un giro di grandi petali mezzo coperti di sabbia. Lo stesso disegno continua nei passaggi e nelle nicchie dietro le porte.
// Tutto in metri dal `centro`; la pietra è texture/pietra_loto.png, letta lastra per lastra. Di notte i filetti tengono un filo di luce, e basta.
render_mode diffuse_burley;
#include "res://shader/pietra_loto.gdshaderinc"

uniform vec3 centro = vec3(0.0);
uniform vec3 chiara : source_color = vec3(0.545, 0.475, 0.425);
uniform vec3 grigia : source_color = vec3(0.455, 0.405, 0.400);
uniform vec3 scura : source_color = vec3(0.325, 0.28, 0.315);
uniform vec3 porfido : source_color = vec3(0.400, 0.185, 0.175);
uniform vec3 cremisi : source_color = vec3(0.475, 0.165, 0.155);
uniform vec3 vino : source_color = vec3(0.285, 0.115, 0.140);
uniform vec3 oro : source_color = vec3(0.86, 0.62, 0.25);
uniform vec3 sabbia : source_color = vec3(0.50, 0.415, 0.345);
uniform vec3 verde : source_color = vec3(0.17, 0.23, 0.10);
uniform vec3 linfa : source_color = vec3(1.0, 0.30, 0.16);      // il filo di luce dei filetti, di notte
uniform float colpo = -1.0;       // secondi da quando qualcuno è caduto (ArenaLoto.onda): la luce corre nei filetti dal cuore al bordo
global uniform float notte;
global uniform float bagnato;

varying vec2 l;

const float GIRO = 6.2831853;
const float LOTO = 13.7;          // fin dove arrivano i petali del loto in mezzo
const float CORSI = 15.7;         // da qui le lastre
const float PETALI = 49.5;        // da qui il giro di petali del bordo
const float ORLO = 57.3;          // da qui la fascia sotto il parapetto
const float VIALE = 2.62;         // mezza larghezza dei viali
const float NICCHIA = 67.0;       // dove sta il mezzo delle nicchie

void vertex() { l = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - centro.xz; }

vec3 dado(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// Una lastra: tre numeri a caso, dove si è rispetto al suo mezzo (metri, lungo ax e ay), quanto manca al giunto e da che parte sta.
struct Lastra { vec3 id; vec2 loc; vec2 ax; vec2 ay; float bordo; vec2 verso; };

Lastra lastra(vec3 id, vec2 loc, vec2 misura, vec2 ax, vec2 ay) {
	vec2 d = misura * 0.5 - abs(loc);
	if (d.x < d.y) return Lastra(id, loc, ax, ay, d.x, ax * sign(loc.x));
	return Lastra(id, loc, ax, ay, d.y, ay * sign(loc.y));
}

Lastra corsi(float r, float a, vec2 er, vec2 et, float r0, float largo, float lunga, float seme) {
	float q = (r - r0) / largo, riga = floor(q);
	float conci = max(5.0, floor(GIRO * (r0 + (riga + 0.5) * largo) / lunga + 0.5));
	float u = a / GIRO * conci + 0.5 * mod(riga, 2.0) + dado(vec2(riga + seme, 7.0)).x * 0.3;
	float passo = GIRO * r / conci;
	return lastra(dado(vec2(riga + seme, mod(floor(u), conci))), vec2((fract(u) - 0.5) * passo, (fract(q) - 0.5) * largo), vec2(passo, largo), et, er);
}

// Un giro di petali: x = metri dall'orlo (dentro è > 0; dove due petali dello stesso giro si toccano l'orlo è a mezza via), y = quanto si è lungo il petalo (0 piede, 1 punta), z = di lato (-1 … 1), w = quale.
vec4 petali(float r, float a, float quanti, float sfasa, float r0, float lungo, float mezzo) {
	float g = GIRO / quanti, k = floor(a / g + 0.5 + sfasa), as = a - (k - sfasa) * g;
	float t = (r * cos(as) - r0) / lungo, y = r * sin(as), w = mezzo * sagoma(t);
	float d = t < 0.0 ? t * lungo : (t > 1.0 ? -max(abs(y), (t - 1.0) * lungo) : (w - abs(y)) * mix(0.97, 0.72, smoothstep(0.55, 1.0, t)));
	return vec4(min(d, r * sin(g * 0.5 - abs(as))), t, y / max(w, 0.02), mod(k, quanti));
}

// Quanti metri si è di lato rispetto al mezzo del petalo (la trama va stesa coi metri: con `z`, che fuori dal petalo corre via, diventava un tratteggio).
float di_lato(vec4 p, float mezzo) { return p.z * max(mezzo * sagoma(p.y), 0.02); }

// Quanti metri d'orlo copre un pixel, contati dalla parte in cui l'orlo del petalo si allontana: visto di taglio, un filetto che corre verso chi guarda resta
// sottile e netto (con una misura sola per tutte le direzioni si sfocava). `p` è quello che ha reso `petali`.
float di_taglio(vec4 p, float a, float quanti, float sfasa, float lungo, float mezzo, vec2 gx, vec2 gy, float px) {
	float g = GIRO / quanti, asse = (floor(a / g + 0.5 + sfasa) - sfasa) * g;
	float sale = mezzo * (sagoma(p.y + 0.02) - sagoma(p.y - 0.02)) / (0.04 * lungo);
	vec2 v = vec2(sin(asse), cos(asse)) * sale - vec2(cos(asse), -sin(asse)) * sign(p.z);
	return min(px, abs(dot(gx, v)) + abs(dot(gy, v)));
}

// Una riga larga 2 * mezza a distanza d: mai più sottile di un pixel, da lontano sbiadisce.
float riga(float d, float mezza, float px) {
	return smoothstep(mezza + px, max(mezza - px, 0.0), abs(d)) * min(1.0, 2.0 * mezza / max(px, 0.0001));
}

// I tagli delle lame: a caso, uno sì e uno no per casella, qualcuno doppio. x = quanto è fondo, yz = da che parte pende.
vec3 taglio(vec2 p, float cella, float seme, float px) {
	vec2 c = p / cella, i = floor(c);
	vec3 h = dado(i + seme), h2 = dado(i + seme + 31.0);
	if (h.x > 0.46) return vec3(0.0);
	vec2 f = (fract(c) - 0.5 - (h.yz - 0.5) * 0.34) * cella;
	float an = h2.x * GIRO;
	vec2 d = vec2(cos(an), sin(an)), dn = vec2(-d.y, d.x);
	float mezzo = cella * (0.15 + 0.17 * h2.y), x = dot(f, d) / mezzo;
	float viva = 1.0 - x * x;
	if (viva <= 0.0) return vec3(0.0);
	float y = dot(f, dn) + 0.05 * mezzo * x * x * (h2.z * 4.0 - 2.0);
	if (h2.z > 0.62) y = abs(y) - 0.07;
	float w = (0.007 + 0.013 * h2.y) * viva, m = max(w, px * 0.7);
	float k = exp(-y * y / (m * m)) * w / m;
	return vec3(k, dn * clamp(y / m, -1.0, 1.0) * k);
}

void fragment() {
	float r = length(l), a = atan(l.x, l.y);
	vec2 er = l / max(r, 0.001), et = vec2(er.y, -er.x);
	vec2 gx = dFdx(l), gy = dFdy(l);
	float px_t = abs(dot(gx, et)) + abs(dot(gy, et)), px_r = abs(dot(gx, er)) + abs(dot(gy, er));      // metri per pixel, di traverso e verso fuori
	float px = min(max(px_t, px_r), 3.0 * min(px_t, px_r) + 0.002);
	float dist = length(VERTEX), lontano = smoothstep(18.0, 55.0, length(VERTEX));
	vec2 larga = vec2(texture(trama, l / 21.0).r, texture(trama, l.yx / 13.0 + 0.37).r) - 0.5;          // chiazze larghe
	// il viale più vicino
	float ca = mod(floor(a / (GIRO * 0.25) + 0.5), 4.0) * GIRO * 0.25;      // (mod: dove l'angolo salta da π a -π il viale resta lo stesso, sennò le lastre in mezzo erano di due toni)
	vec2 dir = vec2(sin(ca), cos(ca)), lat = vec2(dir.y, -dir.x);
	float lungo = dot(l, dir), lato = dot(l, lat);
	vec2 nl = l - dir * NICCHIA;
	float rn = length(nl);
	bool viale = r > CORSI && abs(lato) < VIALE + 0.10 && (r < ORLO + 1.4 || lungo < 60.6);

	Lastra s;
	vec3 base;
	float filo = 0.0, filo_vivo = 1.0, solco = 0.0, liscia = 0.0, bronzo = 0.0;
	vec2 pende = vec2(0.0);

	if (r > ORLO + 1.4 && lungo > 60.6) {
		// --- le nicchie: corsi attorno al loro mezzo, con un fiore
		float an = atan(nl.x, nl.y);
		vec2 en = nl / max(rn, 0.001), tn = vec2(en.y, -en.x);
		s = corsi(rn, an, en, tn, 2.15, 1.55, 1.75, 40.0);
		base = mix(grigia, chiara, s.id.x);
		vec4 p = petali(rn, an, 12.0, 0.0, 0.42, 1.55, 0.42);
		if (rn < 2.15) { s = lastra(dado(vec2(p.w, 71.0)), vec2(di_lato(p, 0.42), (p.y - 0.5) * 1.6), vec2(0.86, 1.7), tn, en); base = p.x > 0.0 ? porfido : scura; s.bordo = max(p.x, 0.06); }
		float px_n = min(px, abs(dot(gx, en)) + abs(dot(gy, en)));
		filo = max(riga(p.x - 0.04, 0.026, di_taglio(p, an, 12.0, 0.0, 1.55, 0.42, gx, gy, px)) * step(rn, 2.1), max(riga(rn - 2.12, 0.045, px_n), riga(rn - 6.42, 0.05, px_n)));
	} else if (viale || (r > ORLO + 1.4)) {
		// --- i viali: tre lastre per riga, scure, lisciate dai passi, con un loto ogni sei metri
		float q = lungo / 1.62, fila = floor(q);
		float u = lato / 1.747 + 0.5 * mod(fila, 2.0) + 0.5;
		s = lastra(dado(vec2(fila + 17.0 * ca, floor(u) + 53.0)), vec2((fract(u) - 0.5) * 1.747, (fract(q) - 0.5) * 1.62), vec2(1.747, 1.62), lat, dir);
		base = mix(scura, grigia, s.id.x * 0.65);
		liscia = 0.7 * smoothstep(VIALE, 0.3, abs(lato));
		float ql = (lungo - CORSI - 2.4) / 6.2;
		vec2 f = vec2(lato, (fract(ql) - 0.5) * 6.2);
		float rf = length(f), af = atan(f.x, f.y);
		if (rf < 1.34 && r < ORLO - 1.0 && lungo > CORSI + 0.8) {
			vec4 p = petali(rf, af, 8.0, 0.0, 0.16, 0.98, 0.30), p2 = petali(rf, af, 8.0, 0.5, 0.16, 1.02, 0.30);
			vec2 ef = (f.x * lat + f.y * dir) / max(rf, 0.001);
			bool sopra = p.x > 0.0;
			vec4 pp = sopra ? p : p2;
			s = lastra(dado(vec2(pp.w, floor(ql) + 5.0)), vec2(di_lato(pp, 0.30), (pp.y - 0.5) * 0.98), vec2(0.7, 1.1), vec2(ef.y, -ef.x), ef);
			s.bordo = max(abs(pp.x) * 0.5, 0.05);
			base = sopra ? cremisi : (p2.x > 0.0 ? vino * 1.2 : scura * 0.8);
			vec2 fx = vec2(dot(gx, lat), dot(gx, dir)), fy = vec2(dot(gy, lat), dot(gy, dir)), vf = f / max(rf, 0.001);
			filo = max(riga(p.x - 0.022, 0.018, di_taglio(p, af, 8.0, 0.0, 0.98, 0.30, fx, fy, px)), riga(p2.x - 0.022, 0.014, di_taglio(p2, af, 8.0, 0.5, 1.02, 0.30, fx, fy, px)) * step(p.x, 0.0));
			filo = max(filo, riga(rf - 1.24, 0.030, min(px, abs(dot(fx, vf)) + abs(dot(fy, vf)))));
			filo = max(filo, smoothstep(0.17 + px, 0.17 - px, rf));
		}
		if (r < ORLO + 1.4) filo = max(filo, riga(abs(lato) - VIALE, 0.050, px_t));
		solco = max(solco, riga(abs(abs(lato) - VIALE) - 0.085, 0.022, px_t) * step(r, ORLO + 1.4));
	} else if (r > ORLO) {
		s = corsi(r, a, er, et, ORLO, 1.6, 2.2, 90.0);
		base = mix(scura, grigia, 0.35 * s.id.x);
		filo = riga(r - ORLO - 0.03, 0.045, px_r);
	} else if (r > PETALI) {
		// --- il giro di petali del bordo: porfido, ognuno di tre pezzi, punta in fuori
		vec4 p = petali(r, a, 64.0, 0.0, PETALI + 0.10, ORLO - PETALI - 0.35, 2.52), p2 = petali(r, a, 64.0, 0.5, PETALI + 0.10, ORLO - PETALI - 0.10, 2.55);
		bool sopra = p.x > 0.0;
		vec4 pp = sopra ? p : p2;
		float pezzo = floor(pp.y * 3.0 + 0.25 * pp.z * pp.z);
		float lp = fract(pp.y * 3.0 + 0.25 * pp.z * pp.z) - 0.5;
		s = lastra(dado(vec2(pp.w, pezzo + (sopra ? 60.0 : 80.0))), vec2(di_lato(pp, 2.52), lp * 2.5), vec2(5.4, 2.5), et, er);
		if (abs(pp.x) < s.bordo) { s.bordo = abs(pp.x); s.verso = et * sign(pp.z); }
		base = sopra ? mix(porfido, vino * 1.35, s.id.x * 0.65) * mix(0.80, 1.12, pp.y) : mix(scura, vino * 1.2, 0.35);
		filo = max(riga(p.x - 0.075, 0.040, px_t), riga(p2.x - 0.075, 0.026, px_t) * step(p.x, 0.0));
		filo = max(filo, riga(r - PETALI, 0.055, px_r));
		for (int i = 0; i < 3; i++) solco = max(solco, riga((abs(pp.z) - 0.33 * float(i)) * 2.5 * sagoma(pp.y), 0.016, px_t) * 0.8 * smoothstep(0.93 - 0.2 * float(i), 0.70 - 0.2 * float(i), pp.y) * step(0.0, pp.x));
		filo_vivo = 0.8;
	} else if (r > CORSI) {
		// --- le lastre
		s = corsi(r, a, er, et, CORSI, (PETALI - CORSI) / 18.0, 2.35, 0.0);
		base = mix(mix(scura, grigia, smoothstep(0.0, 0.22, s.id.x)), chiara, smoothstep(0.40, 0.95, s.id.x));
		base = mix(base, porfido * 1.1, step(0.975, s.id.z) * 0.75);                                      // qualcuna rifatta con la pietra dei petali
		base = mix(base, mix(grigia, chiara, 0.42), 0.50 * lontano);                                      // viste di taglio, tutte diverse, facevano strisce
	} else {
		// --- il loto
		vec4 p1 = petali(r, a, 8.0, 0.0, 1.65, 6.6, 2.35), p2 = petali(r, a, 8.0, 0.5, 1.65, 9.4, 3.05), p3 = petali(r, a, 16.0, 0.5, 2.0, LOTO - 2.0, 2.25);
		vec4 pp = p1;
		float mezzo = 2.35, lp = 6.6, giro = 1.0;
		vec3 fuori = cremisi, dentro = vino;
		if (p1.x <= 0.0) { pp = p2; mezzo = 3.05; lp = 9.4; giro = 2.0; fuori = porfido * 1.05; dentro = vino * 0.85; }
		if (p1.x <= 0.0 && p2.x <= 0.0) { pp = p3; mezzo = 2.25; lp = LOTO - 2.0; giro = 3.0; fuori = vino * 1.5; dentro = vino * 0.8; }
		if (pp.x > 0.0) {
			// ogni petalo è di tre o quattro pezzi
			float q = pp.y * lp / 2.6 + 0.22 * pp.z * pp.z, pezzo = floor(q);
			s = lastra(dado(vec2(pp.w + giro * 20.0, pezzo + 110.0)), vec2(di_lato(pp, mezzo), (fract(q) - 0.5) * 2.6), vec2(mezzo * 2.4, 2.6), et, er);
			if (pp.x < s.bordo) { s.bordo = pp.x; s.verso = et * sign(pp.z); }
			base = mix(dentro, fuori, smoothstep(0.10, 0.90, pp.y)) * (0.86 + 0.28 * s.id.y);
			for (int i = 0; i < 4; i++) solco = max(solco, riga((abs(pp.z) - 0.25 * float(i)) * mezzo * sagoma(pp.y), 0.014 + 0.008 * float(i == 0), px_t) * smoothstep(0.92 - 0.16 * float(i), 0.62 - 0.14 * float(i), pp.y));
		} else {
			s = corsi(r, a, er, et, 8.0, 1.9, 1.6, 130.0);
			base = scura * 0.62;
		}
		filo = riga(p1.x - 0.055, 0.040, di_taglio(p1, a, 8.0, 0.0, 6.6, 2.35, gx, gy, px));
		filo = max(filo, riga(p2.x - 0.055, 0.040, di_taglio(p2, a, 8.0, 0.5, 9.4, 3.05, gx, gy, px)) * step(p1.x, 0.0));
		filo = max(filo, riga(p3.x - 0.055, 0.034, di_taglio(p3, a, 16.0, 0.5, LOTO - 2.0, 2.25, gx, gy, px)) * step(p1.x, 0.0) * step(p2.x, 0.0));
		// il fregio che lo chiude: una fila di boccioli fra due filetti
		if (r > LOTO + 0.10) {
			vec4 b = petali(r, a, 72.0, 0.0, LOTO + 0.42, 1.20, 0.42);
			float a72 = GIRO / 72.0, y72 = r * sin(a - floor(a / a72 + 0.5) * a72);
			s = lastra(dado(vec2(b.w, 151.0)), vec2(y72, r - LOTO - 1.0), vec2(1.2, 1.7), et, er);
			s.bordo = min(0.2, r * a72 * 0.5 - abs(y72));                      // ogni bocciolo sta sulla sua pietra
			s.verso = et * sign(y72);
			base = b.x > 0.0 ? porfido * 0.95 : scura * 0.62;
			filo = max(riga(b.x - 0.02, 0.020, px_t) * step(0.0, b.y), max(riga(r - LOTO - 0.24, 0.055, px_r), riga(r - CORSI + 0.10, 0.055, px_r)));
		}
		// il bottone di bronzo coi semi
		if (r < 2.05) {
			vec2 sm = l;
			float a6 = GIRO / 6.0, a12 = GIRO / 12.0;
			float g6 = a - floor(a / a6 + 0.5) * a6, g12 = a - floor(a / a12 + 0.5) * a12;
			vec2 q6 = vec2(sin(g6), cos(g6)) * r - vec2(0.0, 0.76), q12 = vec2(sin(g12), cos(g12)) * r - vec2(0.0, 1.45);
			vec2 qs = r < 0.38 ? l : (r < 1.12 ? q6 : q12);
			float rs = length(qs), seme_r = r < 0.38 ? 0.21 : 0.20;
			vec2 verso = r < 0.38 ? er : (qs.x * et + qs.y * er) / max(rs, 0.001);
			bronzo = 1.0;
			s = lastra(vec3(0.5, 0.5, 0.2), l, vec2(5.0), vec2(1.0, 0.0), vec2(0.0, 1.0));
			base = mix(vec3(0.27, 0.165, 0.085), vec3(0.66, 0.43, 0.18), smoothstep(seme_r + 0.02, seme_r - 0.06, rs));
			pende = -verso * smoothstep(seme_r + 0.015, seme_r - 0.03, rs) * rs / seme_r * 0.9 + verso * riga(rs - seme_r - 0.03, 0.03, px) * 0.8;
			solco = riga(rs - seme_r - 0.015, 0.016, px);
			filo = riga(r - 1.96, 0.075, px);
		}
	}

	// --- la pietra di quella lastra
	bool girata = s.id.z > 0.5;
	vec2 ax = girata ? s.ay : s.ax, ay = girata ? s.ax : s.ay;
	vec2 uv = (girata ? s.loc.yx : s.loc) / 3.3 + s.id.xy * 7.0;
	vec4 q = textureGrad(trama, uv, vec2(dot(gx, ax), dot(gx, ay)) / 3.3, vec2(dot(gy, ax), dot(gy, ay)) / 3.3);
	float tono = q.r - 0.5, crepa = 1.0 - q.a;
	pende -= ((q.g - 0.5) * ax + (q.b - 0.5) * ay) * mix(1.25, 0.55, liscia);
	float rossa = smoothstep(0.06, 0.16, base.r - base.b);
	vec3 c = base * mix(0.80 + 0.36 * s.id.y, 0.98, 0.5 * lontano) * clamp(1.0 + tono * 1.9, 0.35, 1.8);
	c = mix(c, c * vec3(1.13, 0.96, 0.86), smoothstep(-0.02, 0.14, larga.x));
	c = mix(c, dot(c, vec3(0.3, 0.59, 0.11)) * vec3(1.10, 1.0, 0.98) * 1.25, smoothstep(0.00, 0.20, larga.y + tono * 0.5) * mix(0.40, 0.62, rossa) * (1.0 - bronzo));      // dove si è camminato, la pietra è sbiadita
	float punti = smoothstep(0.62, 0.80, textureGrad(trama, uv * 5.3 + 0.3, vec2(dot(gx, ax), dot(gx, ay)) * 1.6, vec2(dot(gy, ax), dot(gy, ay)) * 1.6).r);
	c = mix(c, c * 1.5 + vec3(0.05, 0.035, 0.035), punti * rossa * 0.55);                       // i granelli chiari del porfido
	c *= 1.0 - 0.62 * crepa;
	// i giunti: più larghi dove lo spigolo è saltato
	float scheggia = smoothstep(0.03, 0.17, tono + larga.x * 0.5);
	float meta = 0.016 + 0.050 * scheggia * step(0.12, s.bordo + 0.12);
	float giunto = smoothstep(meta + px, max(meta - px, 0.0), s.bordo) * min(1.0, 2.2 * meta / max(px, 0.0001)) * (1.0 - bronzo);
	float smusso = smoothstep(0.13, 0.02, s.bordo) * (1.0 - giunto) * (1.0 - smoothstep(0.03, 0.12, px)) * (1.0 - bronzo);
	pende += s.verso * smusso * 0.42;
	c = mix(c, c * 1.22 + 0.012, smusso * 0.6);
	c = mix(c, c * 0.30, giunto);
	c = mix(c, c * 0.36, solco * 0.85);
	// i tagli delle lame, chiari dove la pietra è fresca, e le chiazze dove è passato il fuoco
	vec3 t1 = taglio(l + larga.xy, 2.9, 0.0, px), t2 = taglio(l.yx + 40.0, 4.7, 200.0, px);
	float tagli = clamp(t1.x + t2.x, 0.0, 1.0) * (1.0 - giunto);
	c = mix(c, c * 0.42, tagli * 0.9);
	pende += (t1.yz + t2.zy) * 1.1;
	vec2 cb = l / 9.3, ib = floor(cb);
	vec3 hb = dado(ib + 300.0);
	if (hb.x < 0.42) {
		vec2 fb = (fract(cb) - 0.5 - (hb.yz - 0.5) * 0.4) * 9.3;
		float rb = length(fb) / (0.8 + 1.5 * hb.z);
		float raggi = texture(trama, vec2(atan(fb.x, fb.y) * 0.9, rb * 0.10) + hb.xy).r - 0.5;
		float arso = smoothstep(1.0, 0.12, rb + raggi * 1.5 + larga.x) * (1.0 - bronzo);
		c = mix(c, c * vec3(0.30, 0.25, 0.27), arso * 0.75);
		c *= 1.0 - 0.5 * arso * smoothstep(0.2, 0.7, crepa);
	}
	// --- i filetti: ottone dorato incassato, consumato e qua e là perduto
	float c_e = smoothstep(-0.19, -0.05, tono + larga.y * 0.5 + 0.04 * liscia) * (1.0 - giunto * 0.6);
	c = mix(c, vec3(0.10, 0.07, 0.06), filo * 0.8);
	c = mix(c, oro * clamp(0.82 + tono * 1.4, 0.4, 1.25), filo * c_e);
	float metallo = max(filo * c_e * 0.80, bronzo * 0.70 * (1.0 - solco));
	// --- la sabbia: si raccoglie sotto il parapetto e nelle fughe; il muschio dove non passa nessuno
	float riparo = r > 60.0 ? smoothstep(4.6, 7.4, rn + larga.x * 7.0) * 0.55 : smoothstep(48.0, 59.0, r + larga.x * 22.0) * 0.85;
	float quanta = riparo + smoothstep(0.07, 0.20, larga.y) * 0.34 + 0.10;
	quanta *= mix(1.0, 0.45, liscia) * (1.0 - bronzo * 0.8);
	float alta = 0.32 + 0.30 * smoothstep(0.0, 0.10, s.bordo - meta) + tono * 0.6 + (s.id.y - 0.5) * 0.22 - 0.25 * solco - 0.3 * tagli;
	float sab = smoothstep(-0.10, 0.30, quanta - alta + (texture(trama, l / 0.83).r - 0.5) * 0.5);
	float onde = sin(dot(l, vec2(2.1, 5.3)) * 2.3 + larga.x * 34.0 + larga.y * 21.0);
	vec4 gr = texture(trama, l / 1.9);
	vec3 cs = mix(sabbia, chiara, 0.25) * (0.92 + 0.60 * (gr.r - 0.5) + 0.05 * onde + 0.35 * larga.y);
	c = mix(c, cs, sab * 0.90);
	pende = mix(pende, vec2(0.39, 0.92) * cos(dot(l, vec2(2.1, 5.3)) * 2.3 + larga.x * 34.0 + larga.y * 21.0) * 0.10 * (1.0 - smoothstep(0.02, 0.10, px)) - (gr.gb - 0.5) * 0.35, sab);
	float mu = smoothstep(0.05, 0.16, -larga.x) * (giunto * 0.9 + smoothstep(0.15, 0.0, s.bordo) * 0.5 + smoothstep(55.5, 58.3, r + larga.y * 8.0) * 0.6) * (1.0 - sab * 0.6) * smoothstep(20.0, 34.0, r) * (1.0 - liscia);
	c = mix(c, verde * (0.8 + 1.5 * (gr.r - 0.3)), clamp(mu, 0.0, 1.0) * 0.85);
	metallo *= 1.0 - sab;
	// --- l'acqua: la pietra scurisce, e nelle lastre che hanno ceduto restano pozze
	float pozza = bagnato * smoothstep(0.02, 0.13, -larga.y + (0.5 - s.id.y) * 0.16) * (1.0 - sab * 0.5);
	ALBEDO = clamp(c, 0.0, 1.0) * (1.0 - 0.30 * bagnato - 0.12 * pozza);
	METALLIC = metallo;
	ROUGHNESS = mix(mix(mix(0.86, 0.62, liscia), 0.36, max(filo * c_e, bronzo)), 0.95, sab) * (1.0 - 0.40 * bagnato) * (1.0 - 0.75 * pozza);
	SPECULAR = 0.30 + 0.2 * pozza;
	// ogni lastra è posata appena storta
	pende += (s.id.xz - 0.5) * 0.050 * (1.0 - sab) * (1.0 - bronzo);
	pende *= (1.0 - 0.55 * smoothstep(20.0, 90.0, dist)) * (1.0 - 0.85 * pozza);
	vec3 nn = normalize(vec3(pende.x, 1.0, pende.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	// --- la notte: un respiro lento che va dal cuore ai petali
	float respiro = 0.72 + 0.28 * sin(r * 0.20 - TIME * 0.55);
	float corsa = colpo < 0.0 ? 0.0 : exp(-pow((r - colpo * 42.0) / (3.0 + 2.0 * colpo), 2.0)) * smoothstep(0.0, 0.12, colpo);
	// l'onda corre nei filetti e, dove non ce ne sono, filtra da sotto fra una lastra e l'altra come brace: a tratti, mai tutta uguale (sennò è una griglia al neon).
	// Da lontano la fuga è più stretta del pixel: si allarga e si smorza, ma non del tutto, sennò a metà campo l'onda si perde
	float fuga = max(0.045, px * 0.7), brace = smoothstep(-0.05, 0.13, tono + larga.x * 0.9 + (s.id.y - 0.5) * 0.10);
	float sotto = exp(-max(s.bordo, 0.0) / fuga) * 0.045 / fuga * (1.0 + 1.1 * smoothstep(0.04, 0.30, px)) * (0.10 + 1.30 * brace) * (1.0 - bronzo) * (1.0 - liscia * 0.6);
	EMISSION = linfa * max(filo * c_e * (1.0 - sab * 0.7), sotto * (1.0 - sab * 0.8)) * corsa * mix(0.55, 1.15, notte) + mix(linfa, oro, 0.35) * filo * c_e * (1.0 - sab) * notte * 0.115 * respiro * filo_vivo * (1.0 - bronzo * 0.5)
		+ oro_vivo(mix(c, oro, filo * c_e * (1.0 - bronzo * 0.6)), nn, normalize(CAMERA_POSITION_WORLD - vec3(l.x, 0.0, l.y) - centro), notte) * metallo * 0.75;
}

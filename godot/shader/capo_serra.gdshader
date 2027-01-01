shader_type spatial;
// Il Custode della Serra e il suo svettatoio (tools/effetti/capo_serra.py): porcellana bianca dipinta a cobalto, rotta tante volte e saldata con l'oro. Le saldature
// seguono la rete delle crepe piccole di cotto_corpo: accanto ai tagli delle ferite si riapre dov'era l'oro. In più: stoffa indaco impunturata, i vetri accesi della serra che
// porta sulla schiena, legno e radici, foglie, glicine, e il fiore che fa luce dentro alla campana.
// Materiali: 0 porcellana, 1 stoffa (nell'arma: bambù), 2 vetri, 3 legno e radici, 4 oro, 5 foglie, 6 glicine, 7 il fiore. Parti: 0 busto, 1 braccio, 2 coscia,
// 3 fianchi, 4 avambraccio, 5 testa, 6 mani, 7 stinco, 9 l'arma, 10 piede, 11 la serra, 12 il ramo, 13 vita e collo.
render_mode diffuse_burley;
#include "res://shader/cotto_comune.gdshaderinc"

uniform vec3 cobalto : source_color = vec3(0.08, 0.15, 0.40);
uniform vec3 foglia : source_color = vec3(0.17, 0.30, 0.12);
uniform vec3 glicine : source_color = vec3(0.33, 0.23, 0.48);
uniform vec3 petalo : source_color = vec3(0.62, 0.15, 0.12);
uniform vec3 vetro : source_color = vec3(0.30, 0.50, 0.50);
uniform vec3 bambu : source_color = vec3(0.42, 0.38, 0.19);

const vec3 FIORE = vec3(0.0, 2.326, 0.008);          // dove sta il fiore, e di quanto è chino (gli stessi numeri di capo_serra.py)
const float PIEGA = 0.66323;
const float GZ = -0.412;                              // il centro della serra

float liscia(float da, float a, float x) { float t = clamp((x - da) / (a - da), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }          // (smoothstep coi limiti anche al contrario)

// Un giro di fascia attorno ai fianchi, un po' di sbieco: quanto si è fuori dal suo ovale (x), e quanto sopra o sotto alla sua mezzeria (y).
vec2 fascia(vec3 p, float alto, float gradi, vec2 raggi) {
	float c = cos(radians(gradi)), s = sin(radians(gradi));
	vec3 w = p - vec3(0.0, alto, -0.036);
	return vec2((length(vec2(w.x * c + w.y * s, w.z) / raggi) - 1.0) * raggi.y, w.y * c - w.x * s);
}

// La stessa rete di crepe di cotto_corpo (celle3), e in più dove sta il centro del coccio (visto da qui, in celle): serve a inclinarlo senza scalini.
vec2 coccio3(vec3 p, out vec3 centro) {
	vec3 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0, id = 0.0;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 g = vec3(float(x), float(y), float(z)), k = i + g;
		vec3 o = fract(sin(vec3(dot(k, vec3(12.9898, 78.233, 37.719)), dot(k, vec3(39.346, 11.135, 83.155)), dot(k, vec3(73.156, 52.235, 9.151)))) * 43758.5453);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = o.x; centro = g + o - f; } else if (d < d2) d2 = d;
	}
	return vec2(d2 - d1, id);
}

// Una pennellata da a a b: sottile alle punte, piena in mezzo.
float pennello(vec2 p, vec2 a, vec2 b, float r) {
	vec2 d = b - a;
	float k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * k) - r * sqrt(sin(3.14159 * clamp(k * 0.92 + 0.05, 0.0, 1.0)));
}
// Un ricciolo di nuvola: la spirale di un giro e mezzo.
float ricciolo(vec2 p, float r) {
	float l = length(p), k = l / r * 1.65 - atan(p.y, p.x) * 0.1591549;
	return max(abs(fract(k) - 0.5) * r / 1.65 - r * 0.125, l - r);
}
// Nuvole: file sfalsate di riccioli con la coda, uno di qua e uno di là.
float nuvole(vec2 u, float w) {
	vec2 g = u / w;
	float r = floor(g.y);
	g.x += 0.5 * mod(r, 2.0);
	vec2 i = floor(g), f = (fract(g) - 0.5) * w;
	f.x *= mod(i.x + r, 2.0) * 2.0 - 1.0;
	return min(ricciolo(f - vec2(-0.08, 0.04) * w, w * 0.36), pennello(f, vec2(-0.05, -0.36) * w, vec2(0.52, -0.26) * w, w * 0.060));
}
// Onde a squame: gli archi di una fila coprono quella dietro. Rende la distanza dal centro della squama (0…0,5).
float squame(vec2 g) {
	float da = ceil((g.y - 0.5) * 4.0);
	for (int k = 0; k < 4; k++) {
		float riga = da + float(k), l = length(vec2(fract(g.x + 0.5 * mod(riga, 2.0)) - 0.5, g.y - riga * 0.25));
		if (l < 0.5) return l;
	}
	return 0.5;
}
// Una rondine vista dall'alto, larga due: le ali a falce, il corpo a goccia, la coda a forbice.
float rondine(vec2 p) {
	float x = abs(p.x), k = clamp((-0.26 - p.y) / 0.74, 0.0, 1.0);
	float ali = max((abs(p.y - 0.17 - 0.38 * sin(x * 2.5) + 0.66 * x * x) - 0.175 * sqrt(max(0.0, 1.0 - x))) * 0.74, x - 1.0);
	float corpo = (length(vec2(p.x / 0.150, (p.y - 0.04) / 0.52)) - 1.0) * 0.150;
	float coda = max(abs(x - 0.035 - 0.27 * k * k) - 0.075 * (1.0 - 0.85 * k), max(p.y + 0.20, -1.0 - p.y));
	return min(ali, min(corpo, coda));
}
// Quanto copre un segno (d: metri dal suo orlo), senza scalini: più è sottile di un punto dello schermo, più sbiadisce.
float segno(float d, float passo) { return smoothstep(passo * 0.75, -passo * 0.75, d); }
float riga(float d, float mezza, float passo) { return smoothstep(mezza + passo * 0.8, mezza - passo * 0.8, abs(d)) * min(1.0, 2.0 * mezza / passo); }

// Una fascia di foglie lunghe che si alzano da un anello (u: metri attorno, v: 0 alla base … 1 alle punte, w: larghezza): blu piene con la costola bianca.
float lame(float u, float v, float w, float alto, float passo) {
	float x = (fract(u / w) - 0.5) * w, mezza = w * 0.44 * sqrt(max(0.0, 1.0 - v)) * smoothstep(-0.04, 0.10, v);
	return segno(abs(x) - mezza, passo) * (1.0 - 0.85 * riga(x, 0.0022, passo) * step(v, 0.86)) * (1.0 - 0.75 * riga(abs(x) - mezza * 0.62, 0.0014, passo));
}

// La pittura: quanto blu c'è in questo punto della porcellana (x), quanto è carico (y), e se è la luna dipinta sul petto (z), che di notte fa chiaro.
vec3 pittura_blu(Punto o, int parte) {
	vec3 p = vec3(abs(o.p.x), o.p.yz);
	float passo = o.passo, d = 0.0, carico = 0.55;
	if (parte == 0) {
		float a = atan(o.p.x, o.p.z + 0.024);
		vec2 u = vec2(a * 0.275, o.p.y);
		float orlo = 1.884 - 0.066 * pow(abs(cos(2.0 * a)), 0.55);
		if (o.p.y > orlo) {                                                      // il bavero: la notte, blu piena, coi riccioli lasciati bianchi e un filo attorno
			vec2 g = vec2(a * 0.225, (o.p.y - 1.806) * 1.25);
			d = 1.0 - segno(nuvole(g, 0.0785), passo * 1.2) * 0.92;
			d *= 1.0 - riga(o.p.y - orlo - 0.017, 0.0022, passo);
			// la luna, davanti fra le cinghie (m.y corre lungo il pendio della spalla): il ramo e le rondini le passano davanti, blu sul bianco e bianchi sul blu
			vec2 m = vec2(o.p.x, (o.p.y < 1.880 ? (o.p.y - 1.820) * 1.09 : 0.0654 + (o.p.y - 1.880) * 1.42) - 0.0800);
			if (o.p.z > 0.0 && abs(m.x) < 0.122) {
				float l = length(m), luna = segno(l - 0.0620, passo);
				float ramo = min(pennello(m, vec2(-0.125, -0.046), vec2(-0.036, -0.036), 0.0092), pennello(m, vec2(-0.052, -0.039), vec2(0.046, -0.016), 0.0066));
				for (int i = 0; i < 6; i++) {
					float f = float(i), s = mod(f, 2.0) * 2.0 - 1.0;
					vec2 q = mix(vec2(-0.090, -0.044), vec2(0.046, -0.016), f / 5.0);
					ramo = min(ramo, pennello(m, q, q + vec2(0.017 + 0.007 * s, s * 0.021 + 0.006), 0.0082));
				}
				float volo = min(rondine(mat2(vec2(0.88, -0.48), vec2(0.48, 0.88)) * (m - vec2(0.006, 0.020)) / 0.035) * 0.035, rondine(mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * (m - vec2(0.090, 0.030)) / 0.024) * 0.024);
				float sopra = segno(min(ramo, volo), passo), cielo_ = segno(l - 0.0800, passo);
				float blu = mix(d, 1.0, max(cielo_, segno(min(ramo, volo) - 0.0050, passo))) * (1.0 - luna);
				return vec3(mix(blu, 1.0 - blu, sopra), 0.86, luna * (1.0 - sopra));
			}
			return vec3(d, 0.86, 0.0);
		}
		if (o.p.y < 1.592) {                                                     // il mare
			float l = squame(vec2(a * 0.225, o.p.y) / 0.0520);
			return vec3(max(riga(fract(l * 6.0 + 0.5) - 0.5, 0.17, passo * 6.0 / 0.0520), riga(o.p.y - 1.592, 0.0030, passo)) * smoothstep(1.597, 1.590, o.p.y), 0.62, 0.0);
		}
		if (o.p.z > 0.0 && abs(u.x) < 0.135) {                                   // lo stormo che scende verso il mare
			d = min(rondine((u - vec2(-0.050, 1.768)) / 0.036) * 0.036, rondine(mat2(vec2(0.90, 0.44), vec2(-0.44, 0.90)) * (u - vec2(0.040, 1.738)) / 0.044) * 0.044);
			d = min(d, min(rondine(mat2(vec2(0.97, -0.24), vec2(0.24, 0.97)) * (u - vec2(-0.066, 1.686)) / 0.047) * 0.047, rondine((u - vec2(0.004, 1.640)) / 0.026) * 0.026));
			return vec3(segno(d, passo), 0.90, 0.0);
		}
		return vec3(segno(nuvole(u + vec2(0.02, 0.0), 0.088), passo) * smoothstep(0.128, 0.150, abs(u.x)) * 0.85, 0.45, 0.0);          // sui fianchi, nuvole leggere
	}
	if (parte == 1) {
		vec3 k = vec3(p.x - 0.270, p.y - 1.888, p.z + 0.088);
		vec2 f = vec2(dot(k.xy, vec2(0.80, 0.60)), dot(k.xy, vec2(-0.60, 0.80)));
		float ro = length(vec2(p.y - 1.892, k.z)), rb = p.x < 0.40 ? mix(0.074, 0.099, smoothstep(0.24, 0.40, p.x)) : mix(0.099, 0.066, smoothstep(0.40, 0.58, p.x));
		float hs = f.y / 0.178, rs = 0.178 * (hs < 0.20 ? 0.98 - 0.26 * hs - 0.05 * min(hs, 0.0) : (hs < 0.66 ? mix(0.93, 0.62, (hs - 0.20) * (hs - 0.20) * 1.6 + (hs - 0.20) * 1.44) : mix(0.62, 0.32, (hs - 0.66) / 0.20)));
		if (abs(length(vec2(f.x, k.z)) - rs) < abs(ro - rb) || hs > 0.70) {                 // la scodella: petali attorno al piedino, fiori in mezzo, il mare all'orlo
			float an = atan(k.z, f.x), h = f.y / 0.178, rr = length(vec2(f.x, k.z));
			float orlo = -0.034 - f.y - 0.052 * liscia(0.2, 1.0, cos(an)) + 0.062 * liscia(0.3, 1.0, -cos(an));          // metri oltre l'orlo
			if (h > 0.40) return vec3(lame(an * 0.110, (0.86 - h) / 0.40, 0.0575, 0.07, passo) * step(h, 0.76), 0.70, 0.0);
			if (orlo > -0.074) {
				float l = squame(vec2(an * 0.183, -orlo) / 0.0560);
				return vec3(max(riga(fract(l * 6.0 + 0.5) - 0.5, 0.17, passo * 6.0 / 0.0560), riga(orlo + 0.074, 0.0032, passo)), 0.68, 0.0);
			}
			vec2 g = vec2(an * 0.180 / 0.1130, (h - 0.12) * 0.178 / 0.1130);
			float cella = floor(g.x);
			g.x = (fract(g.x) - 0.5);
			float fiore = 1.0, r5 = length(g), a5 = atan(g.y, g.x);
			fiore = r5 - 0.170 - 0.075 * abs(cos(a5 * 2.5 + cella));                                              // un fiore a cinque petali per spicchio, e due foglie
			float foglie = min(pennello(g, vec2(0.20, -0.10), vec2(0.47, 0.13), 0.070), pennello(g, vec2(-0.20, 0.10), vec2(-0.47, -0.13), 0.070));
			d = max(riga(fiore, 0.028, passo / 0.113), segno(foglie, passo / 0.113));
			d = max(d, segno(r5 - 0.060, passo / 0.113));
			return vec3(d, 0.60, 0.0);
		}
		float v = (0.548 - p.x) / 0.100, a1 = atan(p.z + 0.088, p.y - 1.892);
		if (p.x < 0.436) return vec3(max(segno(nuvole(vec2(a1 * 0.099, p.x), 0.0778), passo), riga(p.x - 0.436, 0.0030, passo)), 0.55, 0.0);
		return vec3(max(lame(a1 * 0.085, v, 0.0534, 0.10, passo) * step(p.x, 0.545), riga(p.x - 0.572, 0.0045, passo)), 0.62, 0.0);
	}
	if (parte == 2) {
		if (o.pieghe > 0.0 && p.y > 0.90) {                                        // i petali: orlo bianco, dentro blu pieno con un ricciolo bianco
			float a = atan(p.x, p.z + 0.040), meglio = 9.0;
			vec2 q = vec2(9.0);
			float ha = 0.0, lungo = 1.0;
			for (int i = 0; i < 3; i++) {
				float b = (i == 0 ? 0.5934 : (i == 1 ? 1.6406 : 2.6878)), largo = i == 1 ? 0.092 : 0.076, basso = i == 1 ? 0.925 : 0.955;
				vec2 w = p.xz - vec2(sin(b) * 0.250, -0.040 + cos(b) * 0.206);
				float t = dot(w, vec2(cos(b), -sin(b))), n = dot(w, vec2(sin(b), cos(b)));
				if (n > 0.020 && abs(t) < largo + 0.01 && abs(t) / largo < meglio) { meglio = abs(t) / largo; q = vec2(t, (1.240 - p.y) / (1.240 - basso)); ha = largo; lungo = 1.240 - basso; }
			}
			if (ha > 0.0) {
				float mezza = ha * (q.y < 0.22 ? mix(0.60, 0.88, q.y / 0.22) : (q.y < 0.58 ? mix(0.88, 1.0, (q.y - 0.22) / 0.36) : (q.y < 0.84 ? mix(1.0, 0.66, (q.y - 0.58) / 0.26) : mix(0.66, 0.0, (q.y - 0.84) / 0.19))));
				float dentro_ = abs(q.x) - mezza + 0.0235;
				d = segno(dentro_, passo) * step(0.06, q.y);
				float cuore = min(ricciolo((vec2(abs(q.x), (0.56 - q.y) * lungo) - vec2(0.021, 0.0)), 0.0230), pennello(vec2(q.x, (0.56 - q.y) * lungo), vec2(0.0, -0.066), vec2(0.0, 0.080), 0.0052));
				d *= 1.0 - segno(cuore, passo);
				return vec3(max(d, riga(abs(q.x) - mezza + 0.0165, 0.0014, passo)), 0.84, 0.0);
			}
		}
		float a = atan(p.x - 0.150, p.z + 0.047);                                  // la coscia a spicchi: un filo per ogni spicchio, e onde sopra al ginocchio
		if (p.y < 0.846) { float l = squame(vec2(a * 0.095, p.y) / 0.0498); return vec3(max(riga(fract(l * 5.0 + 0.5) - 0.5, 0.17, passo * 5.0 / 0.0498), riga(p.y - 0.846, 0.0028, passo)), 0.60, 0.0); }
		return vec3(riga(sin(a * 5.0) * 0.024, 0.0030, passo) * 0.8, 0.45, 0.0);
	}
	if (parte == 3) {
		float a = atan(o.p.x, o.p.z + 0.036), l = squame(vec2(a * 0.205, o.p.y) / 0.0560);
		return vec3(riga(fract(l * 6.0 + 0.5) - 0.5, 0.17, passo * 6.0 / 0.0560) * step(o.p.y, 1.30), 0.62, 0.0);
	}
	if (parte == 4) {
		float a = atan(p.z + 0.090, p.y - 1.892), v = (p.x - 0.588) / 0.098;
		d = lame(a * 0.092, v, 0.0578, 0.10, passo) * step(p.x, 0.692);
		d = max(d, max(riga(p.x - 0.716, 0.0024, passo), riga(p.x - 0.726, 0.0014, passo)));
		return vec3(max(d, segno(nuvole(vec2(a * 0.066, p.x - 0.742), 0.0592), passo) * step(0.736, p.x) * step(p.x, 0.808)), 0.70, 0.0);
	}
	if (parte == 7) {
		vec3 w = p - vec3(0.148, 0.713, -0.047);
		float u = dot(w, vec3(0.0, -0.9937, -0.1118)), a = atan(p.x - 0.148, p.z + 0.047 + 0.1118 * u);
		if (w.z > 0.052 && length(vec2(w.x, w.y + 0.004)) < 0.092) {                // la scodellina del ginocchio
			float r = length(vec2(w.x, w.y + 0.004)), an = atan(w.x, w.y + 0.004);
			return vec3(max(lame(an * 0.055, (r - 0.034) / 0.040, 0.0432, 0.04, passo) * step(0.034, r), 0.0), 0.72, 0.0);
		}
		if (u < 0.105) return vec3(max(segno(nuvole(vec2(a * 0.100, u), 0.0628), passo) * step(0.012, u), riga(u - 0.105, 0.0028, passo)) * step(u, 0.108), 0.55, 0.0);
		if (u < 0.312) return vec3(lame(a * 0.098, (0.306 - u) / 0.176, 0.0770, 0.17, passo), 0.74, 0.0);
		if (u > 0.426) { float l = squame(vec2(a * 0.070, -u) / 0.0550); return vec3(max(riga(fract(l * 6.0 + 0.5) - 0.5, 0.17, passo * 6.0 / 0.0550), riga(u - 0.426, 0.0030, passo)), 0.66, 0.0); }
		return vec3(riga(u - 0.342, 0.0050, passo) + riga(u - 0.408, 0.0024, passo), 0.70, 0.0);
	}
	if (parte == 6) return vec3(0.0, 0.5, 0.0);
	if (parte == 9) {
		float a = atan(o.p.x, o.p.z);
		return vec3(max(segno(nuvole(vec2(a * 0.0315, o.p.y), 0.0495), passo), riga(abs(o.p.y) - 0.128, 0.0040, passo)), 0.78, 0.0);
	}
	return vec3(riga(fract(o.p.y * 46.0) - 0.5, 0.15, passo * 46.0), 0.65, 0.0);          // i vasetti: due o tre giri di blu
}

void oro(Punto o, inout Pelle s, float quanto) {
	s.c = mix(s.c, borchie * (0.72 + 0.50 * o.media), quanto);
	s.met = mix(s.met, 0.72, quanto);
	s.ruvida = mix(s.ruvida, 0.24 + 0.16 * o.fine, quanto);
	s.lucido = mix(s.lucido, 0.5, quanto);
	s.luce += borchie * 0.030 * quanto * mix(0.4, 1.0, notte);          // un filo di luce sua: di notte il metallo riflette solo buio
}

void pelle_serra(Punto o, inout Pelle s) {
	int mat = o.mat, parte = o.parte;
	vec3 p = o.p;
	s.polvere = 0.05;
	s.crepe = 0.0;
	s.nuda = 0.0;
	s.lucido = 0.35;
	if (parte == 0 && mat < 2) {                                   // le cinghie: l'orlo lo decide il disegno, non i triangoli
		float xs = 0.146 + 0.150 * pow(liscia(1.90, 1.50, p.y), 1.3);
		mat = abs(abs(p.x) - xs) < 0.0225 && p.y > 1.548 && p.y < 1.974 ? 1 : 0;
	}
	// nella serra i regoli sporgono dai vetri: di quanto si esce dalla casetta liscia dice se è legno (gli stessi numeri di `gerla_serra`)
	float falda = (p.y - 2.246 + 1.0977 * abs(p.x)) / 1.4849, casa = max(max(abs(p.x) - 0.215, abs(p.z - GZ) - 0.098), falda);
	if (mat == 2 && parte == 11 && casa > 0.0034) mat = 3;
	if (parte == 11 && (mat == 3 || mat == 4) && abs(p.y - 1.440) < 0.028) mat = abs(p.y - 1.440) < 0.0098 && max(abs(p.x) - 0.259, abs(p.z - GZ + 0.040) - 0.155) > 0.0 ? 4 : 3;
	if (parte == 11 && (mat == 1 || mat == 4) && p.y < 1.412) mat = abs(abs(p.x) - 0.140) < 0.0135 ? 4 : 1;
	if (parte == 5 && (mat == 3 || mat == 4) && p.y < 2.112) {      // il piatto della campana: i due orli d'oro, e in mezzo e sotto il legno
		float ro = length(p.xz - vec2(0.0, -0.012));
		mat = min(length(vec2(ro - 0.211, p.y - 2.084)) - 0.0145, length(vec2(ro - 0.192, p.y - 2.107)) - 0.0135) < 0.0024 ? 4 : 3;
	}
	if (parte == 3 && (mat < 2 || mat == 4) && p.y > 1.225) {      // la fascia ai fianchi: due giri di stoffa, uno di sbieco sull'altro, e il cordone
		vec2 su = fascia(p, 1.334, 3.5, vec2(0.256, 0.210)), giu = fascia(p, 1.292, -4.0, vec2(0.256, 0.210));
		if (length(fascia(p, 1.338, 3.5, vec2(0.271, 0.225))) < 0.0150) mat = 4;
		else if (su.x < 0.0215) mat = min(abs(su.y) - 0.0395, abs(giu.y) - 0.0315) < 0.0 ? 1 : 0;
		else if (mat == 4) mat = 1;
	}
	if (mat == 0) {
		// ------------------------------------------------ la porcellana: bianca, fredda nelle pieghe dove lo smalto è colato spesso
		vec3 c = nudo * (0.93 + 0.10 * o.grande) * mix(vec3(0.80, 0.91, 1.06), vec3(1.0), smoothstep(0.35, 0.95, o.pieghe));
		vec3 blu = pittura_blu(o, parte);
		float carico = clamp(blu.y + 0.55 * (o.media - 0.5) + 0.35 * (o.grande - 0.5), 0.0, 1.0);
		vec3 tinta = mix(mix(cobalto, vec3(1.0), 0.26) * 1.02, cobalto * vec3(0.60, 0.64, 0.80), smoothstep(0.15, 0.95, carico));          // il cobalto: slavato, pieno, quasi nero dov'è ripassato
		// il craquelé: la rete sottile dello smalto, che si vede solo da vicino
		if (o.passo < 0.0021) {
			float rete = celle3(o.q * 52.0 + 0.9 * o.media).x, largo = 0.045 + o.passo * 30.0;
			c *= 1.0 - vec3(0.34, 0.25, 0.14) * smoothstep(largo, largo * 0.2, rete) * smoothstep(0.0021, 0.0009, o.passo) * smoothstep(0.36, 0.60, fbm3(o.q * 3.4 + 60.0));
		}
		c = mix(c, tinta, blu.x * (0.90 + 0.10 * o.fine));
		// le saldature d'oro: la stessa rete delle crepe (cotto_corpo), e ogni coccio appena storto rispetto ai vicini
		vec3 q = o.q, centro = vec3(0.0);
		vec2 v = coccio3(q * 5.2 + 0.55 * vec3(rum3(q * 9.0), rum3(q * 9.0 + 5.0), rum3(q * 9.0 + 11.0)), centro);
		float dove = smoothstep(0.43, 0.50, fbm3(q * 2.6 + 21.0)) * (parte == 11 ? 0.0 : 1.0);
		float larga = 0.043 * mix(0.60, 1.40, rum3(q * 7.0 + 40.0)) * dove, salda = smoothstep(larga + o.passo * 8.0, larga - o.passo * 5.0, v.x) * step(0.02, dove) * min(1.0, larga * 1.6 / (o.passo * 9.0 + 0.001));
		s.h += dot(centro, fract(vec3(v.y * 17.3, v.y * 41.7, v.y * 73.1)) - 0.5) * 0.021 * smoothstep(0.0, 0.22, v.x) * dove;
		s.h += 0.0022 * salda * smoothstep(larga, larga * 0.3, v.x) * smoothstep(0.0021, 0.0010, o.passo);
		s.c = c;
		s.ruvida = 0.11 + 0.10 * o.media;
		s.lucido = 0.55;
		s.met = 0.0;
		s.crepe = 1.0;
		s.luce = c * vec3(0.55, 0.70, 1.0) * 0.045 * notte + vec3(0.62, 0.78, 1.0) * blu.z * 0.42 * notte;          // di notte la porcellana tiene un chiarore di luna, e la luna dipinta di più
		oro(o, s, salda * (1.0 - 0.7 * smoothstep(0.3, 0.9, ferite)));
	} else if (mat == 1 && parte == 9) {
		// ------------------------------------------------ il bambù
		float nodo = abs(fract((p.y + 1.02) / 0.232) - 0.5) * 0.232, vene = rum(vec2(atan(p.x, p.z) * 9.0, p.y * 5.0));
		vec3 c = bambu * (0.72 + 0.45 * vene) * mix(vec3(1.0), vec3(0.72, 0.95, 0.62), smoothstep(0.45, 0.75, rum(vec2(p.y * 3.1, 2.0))));
		c = mix(c, vec3(0.30, 0.22, 0.10), smoothstep(0.014, 0.003, abs(nodo - 0.116)) * 0.75);
		s.c = c; s.ruvida = 0.42; s.h += 0.0008 * vene; s.crepe = 0.0;
	} else if (mat == 1) {
		// ------------------------------------------------ la stoffa: indaco, impunturata di bianco a cerchi che s'intrecciano
		vec3 c = stoffa * (0.66 + 0.62 * o.media) * mix(0.72, 1.12, smoothstep(0.35, 0.80, rum3(o.q * vec3(3.0, 1.5, 3.0) + 4.0)));
		float trama = rum(p.xy * vec2(620.0, 90.0)) * o.vicino;
		vec2 g = (parte == 0 ? vec2(p.x, p.y) : (parte == 4 ? vec2(p.x, atan(p.z + 0.09, p.y - 1.892) * 0.075) : vec2(abs(o.n.x) > 0.72 ? p.z : p.x, p.y))) / 0.0760;
		float e1 = abs(length(fract(g) - 0.5) - 0.5), e2 = abs(length(fract(g + 0.5) - 0.5) - 0.5), cerchi = min(e1, e2) * 0.0760;
		vec2 gg = e1 < e2 ? fract(g) - 0.5 : fract(g + 0.5) - 0.5;
		float punti = smoothstep(-0.35, 0.10, sin(atan(gg.y, gg.x) * 22.0));
		float filo = riga(cerchi, 0.0019, o.passo) * punti * (parte == 3 && p.y < 1.27 ? 1.0 : 0.0);
		if (parte == 0) {                                          // le cinghie: due file di punti lungo gli orli
			float xs = 0.146 + 0.150 * pow(liscia(1.90, 1.50, p.y), 1.3), l = abs(abs(abs(p.x) - xs) - 0.0150);
			filo = riga(l, 0.0014, o.passo) * step(0.42, fract(p.y / 0.0125));
		}
		c = mix(c, vec3(0.80, 0.85, 0.95), filo * 0.80);
		s.c = c * (0.93 + 0.14 * trama); s.ruvida = 0.92; s.h += 0.0010 * filo + 0.0004 * trama; s.lucido = 0.15;
	} else if (mat == 2 && parte == 9) {
		// ------------------------------------------------ le lame: vetri della serra tagliati e legati con l'oro, il filo che brilla
		vec3 centro = vec3(0.0);
		vec2 cv = coccio3(vec3(p.xy * vec2(5.2, 4.2) + 0.3 * rum(p.xy * 9.0), 0.5), centro);
		float sottile = smoothstep(0.012, 0.002, abs(p.z)), dentro_ = rum3(p * vec3(16.0, 9.0, 40.0) + cv.y * 9.0);
		vec3 c = mix(vetro * vec3(0.10, 0.34, 0.42), vetro * vec3(0.42, 0.80, 0.86), 0.55 * sottile + 0.40 * dentro_ + 0.35 * (cv.y - 0.5));
		float piombo = smoothstep(0.050 + o.passo * 6.0, 0.030, cv.x);
		s.c = c; s.ruvida = 0.07; s.lucido = 0.8; s.met = 0.0;
		s.h += dot(centro.xy, fract(vec2(cv.y * 13.1, cv.y * 37.7)) - 0.5) * 0.030 * smoothstep(0.0, 0.20, cv.x);
		s.luce = vetro * (0.05 + 0.75 * pow(sottile, 3.0) + 0.16 * smoothstep(0.55, 0.85, dentro_)) * mix(0.35, 1.05, notte);
		oro(o, s, piombo);
		s.luce *= 1.0 - 0.8 * piombo;
	} else if (mat == 2) {
		// ------------------------------------------------ i vetri della serra: scuri e lucidi di giorno, coi riflessi di sbieco; di notte accesi dal lume di dentro. Le piante in controluce
		float zz = p.z - GZ, ax = abs(p.x), lungo = (ax - (p.y - 2.246) * 1.0977) / 1.4849;
		bool tetto = casa - falda < 0.0004, fianco = !tetto && ax - 0.215 > abs(zz) - 0.098;
		vec2 f = tetto ? vec2(zz, lungo) : vec2(fianco ? zz : p.x, p.y);
		vec4 lato = tetto ? vec4(step(0.0, zz), f.y < 0.105 ? 0.0 : (f.y < 0.215 ? 1.0 : 2.0), 0.0, 0.0) : vec4(fianco ? step(0.0, zz) : floor((p.x + 0.072) / 0.144), f.y < 1.640 ? 0.0 : (f.y < 1.825 ? 1.0 : (f.y < 2.010 ? 2.0 : 3.0)), fianco ? 5.0 : 9.0, sign(p.x + zz));
		float caso = h21(lato.xy + lato.zw * 3.7), alto = tetto ? 0.30 : p.y - 1.460, pianta = 0.0;
		for (int i = 0; i < 2; i++) {                             // due file di steli a punta, quella dietro più chiara
			float w = i == 0 ? 0.030 : 0.021, x0 = (fianco ? zz * 1.7 + 3.0 : p.x) / w + float(i) * 0.37, col = floor(x0), suo_ = h21(vec2(col, 3.0 + float(i) * 7.0));
			float cima = mix(0.10, i == 0 ? 0.36 : 0.52, suo_), k = clamp(alto / cima, 0.0, 1.0), x = (fract(x0) - 0.5) * w + 0.010 * sin(alto * 14.0 + suo_ * 30.0);
			pianta = max(pianta, segno(abs(x) - w * 0.42 * sqrt(1.0 - k) * (0.35 + 0.65 * abs(sin(alto * 60.0 + suo_ * 9.0))), o.passo) * step(alto, cima) * (i == 0 ? 1.0 : 0.55) * (tetto ? 0.0 : 1.0));
		}
		float lume_ = exp(-pow(length(vec2((fianco ? zz : p.x) * 1.1, alto - 0.30)) / 0.30, 2.0)), sporco = fbm(f * 9.0);
		float sbieco = f.x * 0.80 + f.y * 0.60 + caso * 0.11, fascia = smoothstep(o.passo, -o.passo, abs(fract(sbieco / 0.110) - 0.5) * 0.110 - 0.0165) + 0.75 * smoothstep(o.passo, -o.passo, abs(fract(sbieco / 0.110 + 0.29) - 0.5) * 0.110 - 0.0050);
		vec3 dentro_ = mix(vec3(0.020, 0.075, 0.075), vec3(0.055, 0.170, 0.175), clamp(alto * 1.4, 0.0, 1.0)) * (0.75 + 0.7 * caso);
		dentro_ = mix(dentro_, foglia * (0.55 + 0.6 * lume_), pianta * 0.85) + vec3(0.30, 0.16, 0.05) * lume_ * 0.55 * (1.0 - pianta);
		s.c = mix(dentro_, vec3(0.62, 0.84, 0.90), clamp(fascia, 0.0, 1.0) * mix(0.62, 0.34, sporco) * mix(1.0, 0.30, notte));
		s.luce = mix(petalo * vec3(1.0, 0.95, 0.70), vec3(1.0, 0.66, 0.26), lume_) * (0.14 + 0.80 * lume_) * (0.80 + 0.30 * sporco) * (0.75 + 0.5 * caso) * mix(1.0, 0.05, pianta) * mix(0.10, 1.0, notte);
		s.h += dot(f, vec2(caso, fract(caso * 7.3)) - 0.5) * 0.045;          // ogni vetro un filo storto: i riflessi non corrono dritti da uno all'altro
		s.ruvida = 0.05; s.lucido = 0.85;
	} else if (mat == 3) {
		// ------------------------------------------------ legno di rosa intagliato (serra, sgabelli) e corteccia (radici, rami)
		bool vivo = parte == 12 || parte == 13;
		float vena = vivo ? fbm3(o.q * vec3(30.0, 9.0, 30.0)) : rum3(p * (parte == 11 ? vec3(90.0, 7.0, 90.0) : vec3(24.0, 60.0, 12.0)) + 3.0 * o.media);
		vec3 c = mix(cuoio * vec3(0.62, 0.55, 0.55), cuoio * vec3(1.45, 1.25, 1.10), vena);
		if (vivo) c = mix(mix(vec3(0.030, 0.024, 0.017), vec3(0.150, 0.118, 0.078), vena), foglia * 0.62, smoothstep(0.52, 0.72, fbm3(o.q * 7.0 + 5.0)) * 0.60);          // la corteccia: grigia e bruna, col muschio
		s.c = c; s.ruvida = vivo ? 0.88 : 0.38; s.lucido = vivo ? 0.2 : 0.42; s.h += (vivo ? 0.0045 : 0.0009) * vena;
	} else if (mat == 4) {
		s.c = borchie; s.met = 0.0; s.luce = vec3(0.0);
		oro(o, s, 1.0);
		s.c = mix(s.c, s.c * vec3(0.42, 0.32, 0.26), smoothstep(0.75, 0.25, o.pieghe));          // l'oro vecchio è bruno nelle pieghe
		s.h += 0.0005 * o.fine;
	} else if (mat == 5) {
		// ------------------------------------------------ foglie (e il muschio nella campana)
		float vene = rum3(o.q * 26.0);
		vec3 c = foglia * mix(vec3(0.55, 0.70, 0.62), vec3(1.35, 1.28, 0.80), smoothstep(0.25, 0.85, 0.45 * o.media + 0.35 * o.pieghe + 0.30 * o.n.y + 0.15 * vene));
		c = mix(c, vec3(0.78, 0.66, 0.24), smoothstep(0.62, 0.80, rum3(o.q * 5.5 + 13.0)) * 0.45);
		s.c = c; s.ruvida = 0.55; s.lucido = 0.35; s.h += 0.0016 * vene;
		s.luce = c * 0.05 * notte;
	} else if (mat == 6) {
		// ------------------------------------------------ il glicine: lilla chiaro sui fiorellini che sporgono, viola fondo in mezzo
		vec3 centro = vec3(0.0);
		vec2 v = coccio3(p * 33.0, centro);
		float fuori = smoothstep(0.25, 0.95, o.pieghe), petali = 0.5 + 0.5 * cos(atan(centro.y, centro.x) * 4.0 + v.y * 6.0), vista = smoothstep(0.0060, 0.0022, o.passo);
		float fiorellino = mix(0.72, smoothstep(0.0, 0.42, v.x) * (0.84 + 0.16 * petali), vista);
		vec3 chiaro = mix(glicine, vec3(0.90, 0.80, 1.0), 0.30 + 0.34 * v.y), scuro = glicine * vec3(0.46, 0.34, 0.70);
		vec3 c = mix(scuro, chiaro, clamp((0.25 + 0.75 * fiorellino) * (0.25 + 0.75 * fuori) + 0.14 * o.spigolo, 0.0, 1.0));
		s.h += 0.0022 * smoothstep(0.0, 0.42, v.x) * vista;
		s.c = c; s.ruvida = 0.70; s.lucido = 0.25;
		s.luce = glicine * c * 0.26 * mix(0.25, 1.0, notte);
	} else if (mat == 7) {
		// ------------------------------------------------ il fiore: corallo acceso in fondo, più chiaro sugli orli, le venature dal cuore in fuori
		vec3 w = p - FIORE;
		w = vec3(w.x, w.y * cos(PIEGA) + w.z * sin(PIEGA), -w.y * sin(PIEGA) + w.z * cos(PIEGA));
		float r = length(w), vene = 0.5 + 0.5 * sin(atan(w.x, w.z) * 64.0 + 5.0 * rum3(p * 30.0)), cima = smoothstep(-0.050, 0.085, w.y) * smoothstep(0.02, 0.14, r);
		vec3 c = mix(petalo * vec3(0.72, 0.20, 0.22), mix(petalo, vec3(1.0, 0.52, 0.32), 0.34), cima * (0.55 + 0.45 * o.pieghe));
		c *= 0.84 + 0.16 * vene;
		s.c = c; s.ruvida = 0.60; s.lucido = 0.2; s.h += 0.0006 * vene;
		s.luce = mix(petalo * vec3(0.80, 0.45, 0.40), mix(petalo, vec3(1.0, 0.50, 0.30), 0.30), cima) * (0.45 + 0.55 * o.pieghe) * mix(0.16, 0.62, notte);
	}
	s.fuoco = mix(vec3(0.17, 0.060, 0.045), mix(petalo, vec3(1.0, 0.62, 0.28), 0.55) * 0.85, smoothstep(0.05, 0.75, 1.0 - o.pieghe + 0.35 * (o.media - 0.5)));
	// dentro alla campana tutto prende luce dal fiore
	if (parte == 5 && mat != 7) {
		vec3 verso = FIORE - p;
		float l = length(verso);
		s.luce += (s.c + 0.02) * petalo * exp(-l * 9.0) * clamp(dot(verso / l, o.n) * 0.6 + 0.4, 0.0, 1.0) * mix(0.8, 3.4, notte);
	}
}
#define PELLE pelle_serra
#include "res://shader/cotto_corpo.gdshaderinc"

shader_type spatial;
// Colui che Sedeva (tools/effetti/capo_sedeva.py): la pietra del suo trono, che ormai è anche la sua; velluto cremisi tessuto con la sua insegna, ermellino, lacca nera, oro
// vecchio. Sulle lame dello schienale sono incisi i giuramenti di chi si è inchinato: quasi tutti cancellati a colpi di scalpello. Quelli che resistono hanno ancora luce, e più
// lui è ferito più se ne riaccendono. Dentro la corona non c'è una testa: c'è il cielo che vedeva da seduto.
render_mode diffuse_burley;

#include "res://shader/cotto_comune.gdshaderinc"

uniform vec3 pietra : source_color = vec3(0.475, 0.462, 0.482);
uniform vec3 velluto : source_color = vec3(0.50, 0.035, 0.075);
uniform vec3 pelo : source_color = vec3(0.84, 0.81, 0.765);
uniform vec3 barba : source_color = vec3(0.66, 0.65, 0.675);
uniform vec3 lacca : source_color = vec3(0.115, 0.095, 0.125);
uniform vec3 gemma : source_color = vec3(0.80, 0.03, 0.10);

// le lame dello schienale: dove nascono (x, y), di quanti radianti si aprono, metà della loro larghezza. Sono i numeri di LAME in capo_sedeva.py.
const vec4 LAME[4] = vec4[4](vec4(0.0, 1.30, 0.0, 0.232), vec4(0.262, 1.34, 0.10472, 0.112), vec4(0.410, 1.38, 0.24435, 0.092), vec4(0.520, 1.44, 0.41888, 0.074));

float tratto(float d, float mezzo, float passo) {
	float w = max(mezzo, passo * 0.6);
	return smoothstep(w + passo * 0.6, w - passo * 0.6, abs(d)) * mezzo / w;
}

float lungo(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0));
}

// Un segno inciso (inventato, non è una scrittura vera): `g` da 0 a 1 nel suo quadrato. Rende la distanza dal solco.
float segno(vec2 g, float quale) {
	float d = 9.0;
	for (int k = 0; k < 4; k++) {
		vec3 a = vec3(h21(vec2(quale, float(k))), h21(vec2(quale + 7.0, float(k) + 3.0)), h21(vec2(quale + 3.0, float(k) + 9.0)));
		vec2 da = vec2(mix(0.08, 0.36, a.x), mix(0.12, 0.88, a.y)), al = vec2(mix(0.64, 0.92, a.z), da.y + 0.07 * (a.x - 0.5));
		if (k > 1) { al = vec2(da.x + 0.5 * a.z + 0.08 * (a.x - 0.5), mix(0.72, 0.96, a.z)); da = vec2(al.x + 0.05 * (a.y - 0.5), mix(0.05, 0.30, a.y)); }
		d = min(d, lungo(g, da, al));
	}
	return d;
}

// L'insegna del re: il suo trono visto di fronte, cinque lame su un seggio, alta r (insegna in capo_sedeva.py). Rende la distanza dal bordo.
float insegna(vec2 p, float r) {
	const vec4 L[3] = vec4[3](vec4(0.0, 0.0, 1.0, 0.135), vec4(0.295, 0.105, 0.74, 0.105), vec4(0.530, 0.244, 0.52, 0.088));
	vec2 q = vec2(abs(p.x), p.y) / r;
	float d = max(q.x - 0.70, abs(q.y + 0.115) - 0.050);
	for (int i = 0; i < 3; i++) {
		vec2 o = q - vec2(L[i].x, 0.0), g = vec2(o.x * cos(L[i].y) - o.y * sin(L[i].y), o.x * sin(L[i].y) + o.y * cos(L[i].y));
		float t = clamp((g.y / L[i].z - 0.60) / 0.40, 0.0, 1.0);
		d = min(d, max(abs(g.x) - L[i].w * sqrt(1.0 - pow(t, 1.6)), max(-g.y, g.y - L[i].z)));
	}
	return d * r;
}

// La stoffa distesa sul piano, in metri: per il disegno tessuto.
vec2 distesa(int parte, vec3 p) {
	if (parte == 0) return vec2(atan(p.x, p.z + 0.022) * 0.28, p.y);
	if (parte == 1) return vec2(atan(p.z + 0.088, p.y - 1.892) * 0.135, abs(p.x));
	if (parte == 2) return vec2(atan(p.x, p.z + 0.044) * 0.32, p.y);
	if (parte == 3) return vec2(p.x, p.y);
	return vec2(atan(p.x, p.z + 0.016) * 0.18, p.y);
}

void pelle_sedeva(Punto o, inout Pelle s) {
	vec3 c, q = o.q;
	float passo = o.passo, h = 0.0;
	if (o.mat == 0) {
		// ---------------------------------------- la pietra: ardesia grigia con macchie viola, vene chiare di quarzo, i colpi di scalpello
		float nuvole = fbm3(q * vec3(3.4, 2.0, 3.4) + 1.2 * vec3(o.media, 0.0, o.grande)), vena = smoothstep(0.030, 0.0, abs(fbm3(q * 2.7 + 7.0) - 0.5));
		c = mix(pietra * vec3(0.50, 0.49, 0.54), pietra * vec3(1.24, 1.20, 1.14), smoothstep(0.26, 0.74, nuvole));
		c = mix(c, pietra * vec3(0.80, 0.68, 0.94), smoothstep(0.55, 0.75, fbm3(q * 5.0 + 23.0)) * 0.40);
		c = mix(c, vec3(0.74, 0.72, 0.80), vena * 0.55 * smoothstep(0.35, 0.60, o.media));
		vec2 col = celle3(q * 21.0 + vec3(0.0, 0.6 * o.media, 0.0));                                    // ogni colpo ha levato una scaglia, con la sua pendenza
		h += (0.0030 * (col.y - 0.5) + 0.0016 * smoothstep(0.0, 0.20, col.x)) * o.vicino;
		c *= 0.90 + 0.20 * col.y * o.vicino + 0.08 * o.fine;
		s.ruvida = 0.62 + 0.22 * o.media - 0.18 * vena;
		s.lucido = 0.42;
		s.met = 0.0;
		s.polvere = o.parte == 8 ? 0.10 : 0.34;
		s.nuda = 0.0;
		s.crepe = 1.0;
		s.luce = vec3(0.0);
		if (o.parte == 9) {
			// i giuramenti, in colonne lungo ogni lama (sull'arma, lungo il filo)
			vec2 f = vec2(9.0);
			float mezzo = 0.0, lama = 0.0;
			if (o.p.z > -0.18) { f = vec2(o.p.x, 2.0 - o.p.y); mezzo = 0.062; lama = 5.0; }
			else {
				for (int i = 0; i < 4; i++) {
					vec4 l = LAME[i];
					vec2 r = vec2((i == 0 ? o.p.x : abs(o.p.x)) - l.x, o.p.y - l.y);
					vec2 g = vec2(r.x * cos(l.z) - r.y * sin(l.z), r.x * sin(l.z) + r.y * cos(l.z));
					if (abs(g.x) < l.w) { f = g; mezzo = l.w; lama = float(i) + (o.p.x < 0.0 ? 7.0 : 0.0); }
				}
			}
			float colonne = lama == 0.0 ? 2.0 : 1.0, largo = (mezzo - (lama == 5.0 ? 0.014 : 0.040)) / colonne, x = abs(f.x) - (lama == 5.0 ? 0.012 : 0.020);
			float lato = min(largo, 0.082), quale_c = floor(x / largo), alto = lato * 1.16;
			vec2 g = vec2((x - (quale_c + 0.5) * largo) / lato + 0.5, fract(f.y / alto));
			float quale_r = floor(f.y / alto), id = quale_r * 3.0 + quale_c * 101.0 + lama * 17.0 + (f.x < 0.0 ? 503.0 : 0.0) + (o.n.z < 0.0 ? 211.0 : 0.0);
			float dentro = step(0.0, x) * step(quale_c, colonne - 0.5) * step(0.0, g.x) * step(g.x, 1.0) * smoothstep(0.45, 0.75, abs(o.n.z)) * (1.0 - smoothstep(0.35, 0.8, o.spigolo));
			if (o.p.z < -0.18) dentro *= step(1.72, o.p.y) * step(0.165, length(o.p.xy - vec2(0.0, 2.785)));
			if (dentro > 0.0) {
				float p_ = passo / lato, caso = fract(sin(id * 12.9898) * 43758.5453), caso2 = fract(caso * 57.31);
				float d = segno(g * 1.10 - 0.05, id) - 0.050, solco = smoothstep(p_ * 0.8 + 0.012, -p_ * 0.6 - 0.018, d) * dentro * (1.0 - smoothstep(0.10, 0.28, p_) * 0.6);
				float vive = step(caso, 0.20 + 0.62 * ferite);                                                // quelli che nessuno ha cancellato, più quelli che tornano
				float sfregio = 0.0;
				if (vive < 0.5) {
					for (int k = 0; k < 4; k++) {                                                             // quattro colpi di traverso, di fretta
						float b = float(k) * 0.24 + 0.06 + 0.10 * (h21(vec2(id, float(k))) - 0.5);
						sfregio = max(sfregio, smoothstep(0.060 + p_, 0.015, lungo(g, vec2(0.04, b + 0.20), vec2(0.96, b - 0.08 + 0.10 * caso2)) + 0.030 * (rum(g * 14.0 + id) - 0.5)));
					}
					sfregio *= dentro;
				}
				h -= 0.0052 * solco * (1.0 - 0.75 * sfregio) * o.vicino + 0.0036 * sfregio * o.vicino;
				c *= 1.0 - 0.62 * solco * (1.0 - sfregio);
				c = mix(c, pietra * vec3(1.32, 1.30, 1.28), sfregio * 0.55);
				float alone = exp(-max(d, 0.0) * 9.0) * dentro * vive, battito = 0.55 + 0.45 * sin(TIME * (0.7 + caso2) + caso * 40.0);
				s.luce = brace * vive * (solco * 2.6 + alone * 0.16) * battito;
			}
		}
	} else if (o.mat == 1) {
		// ---------------------------------------- il velluto: nero nelle pieghe, acceso sui dorsi, con l'insegna del re tessuta in oro
		vec2 t = distesa(o.parte, o.p) / vec2(0.112, 0.128);
		t.x += 0.5 * mod(floor(t.y), 2.0);
		vec2 m = (fract(t) - 0.5) * vec2(0.112, 0.128);
		float si_legge = 1.0 - smoothstep(0.0030, 0.0068, passo);
		float d = smoothstep(passo * 0.6 + 0.0004, -passo * 0.6 - 0.0004, insegna(m + vec2(0.0, 0.0165), 0.0420));
		vec2 r = abs(m) / vec2(0.056, 0.064);
		d = max(d, tratto((r.x + r.y - 1.0) * 0.040, 0.0009, passo) * 0.7) * si_legge * (o.parte == 8 ? 0.0 : 1.0) * smoothstep(0.26, 0.52, o.media + 0.22);
		c = mix(velluto * vec3(0.16, 0.20, 0.34), velluto * vec3(1.06, 1.0, 1.0), smoothstep(0.16, 0.90, o.pieghe));
		c = mix(c, velluto * vec3(1.55, 2.6, 1.9) + vec3(0.03, 0.005, 0.01), smoothstep(0.25, 0.85, o.spigolo) * 0.60);
		c *= 0.82 + 0.26 * o.media + 0.10 * o.fine;
		c = mix(c, borchie * vec3(0.98, 0.86, 0.72), d * 0.82 + 0.03 * (1.0 - si_legge));
		h += 0.0009 * d + 0.0005 * o.fine * o.vicino;
		s.ruvida = mix(0.88, 0.42, d);
		s.met = 0.30 * d;
		s.lucido = 0.22;
		s.luce = vec3(0.0);
		s.polvere = 0.30;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else if (o.mat == 2) {
		// ---------------------------------------- barba e capelli: fili di pietra, d'argento in punta
		float fili = rum3(q * vec3(170.0, 11.0, 170.0)), ciocca = rum3(q * vec3(58.0, 6.0, 58.0) + 4.0), giu = smoothstep(2.22, 1.72, o.p.y);
		c = mix(barba * vec3(0.42, 0.41, 0.47), barba * vec3(1.18, 1.17, 1.15), smoothstep(0.20, 0.80, 0.55 * ciocca + 0.45 * fili + 0.24 * (giu - 0.5)));
		c = mix(c, vec3(0.93, 0.92, 0.95), smoothstep(0.62, 0.90, fili) * (0.25 + 0.45 * giu));
		h += (0.0016 * fili + 0.0030 * ciocca) * o.vicino;
		s.ruvida = 0.52;
		s.lucido = 0.45;
		s.met = 0.0;
		s.luce = brace * 0.05 * smoothstep(0.5, 0.1, o.pieghe);
		s.polvere = 0.12;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else if (o.mat == 3) {
		// ---------------------------------------- lacca nera e ferro: consumati sugli spigoli
		float usura = clamp(smoothstep(0.45, 0.85, o.spigolo + 0.45 * (o.media - 0.5)) + 0.7 * smoothstep(0.66, 0.76, fbm3(q * 9.0 + 3.0)), 0.0, 1.0);
		c = mix(lacca * (0.75 + 0.5 * o.media), vec3(0.40, 0.39, 0.46), usura * 0.75);
		s.ruvida = mix(0.26, 0.42, usura) + 0.10 * o.media;
		s.lucido = 0.6;
		s.met = 0.55 * usura;
		s.polvere = 0.20;
		s.nuda = 0.0;
		s.crepe = 0.3;
	} else if (o.mat == 5) {
		// ---------------------------------------- l'ermellino: pelo a ciocche che scende, e le code nere
		float fili = rum3(q * vec3(230.0, 34.0, 230.0)), ciocca = rum3(q * vec3(64.0, 16.0, 64.0) + 9.0);
		c = mix(pelo * vec3(0.36, 0.34, 0.42), pelo * 0.92, smoothstep(0.12, 0.92, o.pieghe * 0.66 + 0.34 * ciocca + 0.24 * (fili - 0.5)));
		c *= 0.82 + 0.24 * fili;
		vec3 g = o.p / vec3(0.080, 0.100, 0.080), i = floor(g);
		float coda = 9.0;
		for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec3 k = i + vec3(float(x), float(y), float(z));
			vec3 a = fract(sin(vec3(dot(k, vec3(12.9898, 78.233, 37.719)), dot(k, vec3(39.346, 11.135, 83.155)), dot(k, vec3(73.156, 52.235, 9.151)))) * 43758.5453);
			if (a.z > 0.55) continue;
			vec3 v = (g - k - 0.25 - 0.5 * a) * vec3(0.080, 0.100, 0.080);
			v -= o.n * dot(v, o.n) * 0.80;                                              // viste di fronte: la coda sta sul pelo, dovunque sia la sua cella
			float t = clamp((v.y + 0.022) / 0.044, 0.0, 1.0);
			coda = min(coda, length(vec3(v.x, max(abs(v.y) - 0.022, 0.0), v.z)) - mix(0.0030, 0.0125, t * (2.0 - t)));
		}
		float nera = smoothstep(0.0040 + passo, -0.0020 - passo * 0.4, coda + 0.0070 * (fili - 0.5));
		c = mix(c, vec3(0.045, 0.035, 0.050) * (0.7 + 0.9 * fili), nera * 0.96);
		h += (0.0022 * fili + 0.0050 * ciocca) * o.vicino + 0.0020 * nera;
		s.ruvida = 0.92;
		s.lucido = 0.16;
		s.met = 0.0;
		s.luce = pelo * 0.012 * (1.0 - nera) * o.pieghe;                       // il pelo bianco tiene la luce
		s.polvere = 0.10;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else if (o.mat == 6) {
		// ---------------------------------------- gemme e ceralacca
		c = gemma * (0.55 + 0.7 * o.media);
		s.ruvida = 0.14;
		s.lucido = 0.85;
		s.met = 0.0;
		s.luce = gemma * (o.parte == 8 ? 0.65 : 0.04) * (0.4 + 0.9 * o.pieghe);
		s.polvere = 0.0;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else {
		s.c = borchie;
		pelle_cotta(o, s);
		c = mix(s.c, borchie, 0.40) * (0.82 + 0.34 * o.media);
		h = s.h;
		s.ruvida = min(s.ruvida, 0.40);
		s.met = max(s.met, 0.55);
		s.polvere = 0.12;
		s.nuda = 0.0;
		s.crepe = 0.0;
	}
	s.c = c;
	s.h = h;
	// ---------------------------------------------------------------- dentro: il cielo della sala senza tetto, che gira piano
	float nube = fbm3(o.p * 5.5 + vec3(TIME * 0.02, -TIME * 0.05, 0.0));
	vec2 v = celle3(o.p * 27.0 + vec3(0.0, TIME * 0.012, 0.0));
	float stella = smoothstep(0.48, 0.82, v.x) * step(0.40, v.y) * (0.6 + 0.4 * sin(TIME * (2.0 + v.y * 4.0) + v.y * 60.0));
	s.fuoco = mix(vec3(0.030, 0.020, 0.095), brace * vec3(0.62, 0.52, 0.95), smoothstep(0.36, 0.80, nube)) + vec3(1.0, 0.95, 1.15) * 1.5 * stella;
	if (o.parte == 8) {
		// gli occhi: due pezzi di luna; la bocca: il fiato di una parola che non finisce
		float occhi = smoothstep(0.050, 0.012, abs(o.p.y - 2.2204)), bocca = smoothstep(0.055, 0.010, abs(o.p.y - 2.1200));
		float luna = smoothstep(1.30, 0.62, length(vec2(abs(o.p.x) - 0.0455, o.p.y - 2.2204) / vec2(0.0280, 0.0135)));                 // (piena in mezzo, viola agli orli)
		s.fuoco = mix(s.fuoco, mix(brace * vec3(0.34, 0.26, 0.70), brace * 0.60 + vec3(0.58, 0.56, 0.64), luna), occhi);
		s.fuoco = mix(s.fuoco, brace * (0.30 + 0.90 * smoothstep(0.35, 0.75, fbm3(o.p * 30.0 + vec3(0.0, 0.0, -TIME * 0.9)))), bocca * (1.0 - occhi));
	}
}
#define PELLE pelle_sedeva
#include "res://shader/cotto_corpo.gdshaderinc"

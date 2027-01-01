shader_type spatial;
// Il Colosso Ardente (tools/effetti/gigante_colosso.py): un carico intero dell'esercito di terracotta fuso in un corpo solo. In alto l'argilla è asciutta e porta ancora la
// pittura di ogni soldato; più si scende e più è vetrificata, lucida, coperta dallo smalto a tre colori che è colato giù (ambra, verde di rame, crema, un filo di
// cobalto). Bronzo ossidato le fasce e le armi, mattoni refrattari la bocca del forno, rossi dalla parte del fuoco. Dentro, l'ultimo soldato è rovente, e il cuore gli brucia fra le braccia.
// `materia` 0. mat: 0 argilla, 1 stoffa, 2 lamelle, 3 capelli, 4 bronzo, 5 smalto, 6 mattone, 7 l'ultimo soldato. Per 1, 2 e 3 `parte` è la riga della tabella `soldati`:
// tre righe portano il punto sulle misure di quel soldato, e così le piastrine, le vesti e le ciocche si disegnano come sugli altri; la quarta dice che parte è, che veste, quanto è grande.
// A due facce: quando va in pezzi le figure che si staccano sono gusci aperti dietro, e il rovescio è brace (`davanti` = falso).
render_mode diffuse_burley, cull_disabled;

#include "res://shader/cotto_comune.gdshaderinc"

const int RIGHE = 960;                                              // (la tabella vera è più corta: vedi godot/dati/gigante_colosso.json)
uniform vec4 soldati[RIGHE];
const vec3 VESTI[4] = { vec3(0.36, 0.050, 0.030), vec3(0.19, 0.032, 0.022), vec3(0.36, 0.150, 0.030), vec3(0.045, 0.085, 0.190) };        // cinabro, vinaccia, ocra, indaco (già lineari)
uniform float taglia = 2.214;                                       // quanto è ingrandito nel mondo: i rilievi sono in metri
uniform vec3 ambra : source_color = vec3(0.52, 0.25, 0.06);
uniform vec3 rame : source_color = vec3(0.07, 0.24, 0.19);
uniform vec3 crema : source_color = vec3(0.58, 0.47, 0.30);
uniform vec3 cobalto : source_color = vec3(0.06, 0.13, 0.28);
uniform vec3 refrattario : source_color = vec3(0.48, 0.33, 0.23);

const vec3 BOCCA = vec3(0.0, 2.035, 0.29);                          // come in gigante_colosso.py
const vec3 CRANIO = vec3(0.0, 2.212, -0.012);
const vec3 CUORE = vec3(0.004, 1.912, 0.112);

// La brace che si vede dentro: nella bocca un forno pieno, giallo in fondo; nelle giunture e nelle fessure una crosta scura coi carboni che ardono sotto.
vec3 fuoco_dentro(Punto o) {
	vec3 b = o.p - vec3(0.0, 1.99, 0.03);
	float forno = smoothstep(0.31, 0.20, length(b)), sale = fbm3(o.p * vec3(9.0, 5.0, 9.0) - vec3(0.0, TIME * 0.35, 0.0));
	float arde = clamp(0.35 + 0.55 * (1.0 - o.pieghe) + 1.1 * (sale - 0.5) - 1.6 * max(o.p.y - 2.02, 0.0), 0.0, 1.0);
	vec3 pieno = mix(brace * vec3(0.26, 0.13, 0.10), brace * vec3(0.60, 0.62, 0.55), smoothstep(0.15, 0.60, arde));
	pieno = mix(pieno, vec3(0.64, 0.35, 0.09), smoothstep(0.62, 1.0, arde));
	vec2 v = celle3(o.p * vec3(8.0, 6.0, 8.0) + 1.5 * vec3(o.media, o.grande, sale) + 0.35 * o.fine);
	float solco = smoothstep(mix(0.06, 0.42, o.media), 0.0, v.x), zolla = 0.35 + 0.65 * v.y;
	vec3 crosta = mix(brace * vec3(0.060, 0.030, 0.030) * zolla, brace * vec3(1.0, 0.85, 0.7), solco * (0.45 + 0.55 * sale + 0.5 * (1.0 - o.pieghe)));
	return mix(crosta, pieno, forno);
}

// Il colore dello smalto: verde di rame dov'è spesso, ambra dove si è assottigliato e in cima ai rivoli, un filo di crema sull'orlo. Le tinte corrono in giù, come lui.
vec3 smalti(vec3 p, float spesso, float media) {
	float filo = fbm3(p * vec3(10.0, 0.9, 10.0) + 3.0), largo = fbm3(p * vec3(3.4, 0.8, 3.4) + 17.0);
	float verde = smoothstep(0.43, 0.56, 0.55 * filo + 0.45 * largo + 0.30 * (spesso - 0.5) + 0.20 * smoothstep(1.25, 0.35, p.y));                 // in fondo si è raccolto il verde
	vec3 c = mix(ambra * mix(0.55, 1.15, filo), rame * mix(0.55, 1.20, filo), verde);
	c = mix(c, crema, smoothstep(0.62, 0.68, fbm3(p * vec3(15.0, 1.2, 15.0) + 41.0)) * 0.55 * (1.0 - spesso));
	c = mix(c, cobalto, smoothstep(0.60, 0.72, fbm3(p * vec3(13.0, 0.8, 13.0) + 77.0)) * smoothstep(0.52, 0.62, largo) * 0.7);
	return c * (0.86 + 0.28 * media) * mix(0.62, 1.0, smoothstep(0.05, 0.9, p.y));
}

// Com'è dentro l'argilla quando il fuoco è spento: rossa di cottura, affumicata. Finché arde non si vede.
vec3 cotta(Punto o) {
	return mix(vec3(0.200, 0.078, 0.040) * (0.55 + 0.75 * o.media), vec3(0.030, 0.024, 0.024), smoothstep(0.42, 0.66, o.grande + 0.25 * (o.fine - 0.5)) * 0.8) * (1.0 - 0.85 * clamp(fuoco, 0.0, 1.0));
}

void pelle_colosso(Punto o, inout Pelle s, bool davanti) {
	if (!davanti) {
		// il rovescio di un coccio: annerito, coi carboni che si spengono
		float arde = clamp(0.35 + 1.1 * (o.media - 0.5) + 0.5 * (o.fine - 0.5) + 0.4 * (1.0 - o.pieghe), 0.0, 1.0);
		s.c = cotta(o);
		s.luce = brace * mix(vec3(0.16, 0.06, 0.05), vec3(1.25, 0.95, 0.70), smoothstep(0.25, 0.85, arde));
		s.met = 0.0;
		s.ruvida = 1.0;
		s.lucido = 0.1;
		s.polvere = 0.0;
		s.crepe = 0.0;
		s.nuda = 0.0;
		return;
	}
	vec3 c = s.c, q = o.q;
	float h = 0.0, passo = o.passo;
	if (o.dentro > 0.5) {
		s.c = cotta(o);
		s.luce = fuoco_dentro(o) * mix(1.9, 2.6, notte);
		s.polvere = 0.0;
		s.crepe = 0.0;
		s.nuda = 0.0;
		return;
	}
	float vetro = smoothstep(1.75, 0.45, o.p.y + 0.35 * (o.grande - 0.5));              // quanto il fuoco ha sciolto l'argilla: in basso tutta
	vec3 alla_bocca = o.p - BOCCA;
	float caldo = exp(-max(length(alla_bocca * vec3(1.0, 0.92, 1.0)) - 0.13, 0.0) * 9.0) * smoothstep(-0.35, 0.02, alla_bocca.z);       // vicino alla bocca
	s.polvere = 0.16;
	s.nuda = 0.35;
	if (o.mat >= 1 && o.mat <= 3) {
		// ---------------------------------------- quello che resta dei soldati, sulle loro misure
		int r = o.parte * 4;
		vec4 a = soldati[r], b = soldati[r + 1], z = soldati[r + 2], di = soldati[r + 3], uno = vec4(o.p, 1.0);
		Punto w = o;
		w.p = vec3(dot(a, uno), dot(b, uno), dot(z, uno));
		w.n = normalize(vec3(dot(a.xyz, o.n), dot(b.xyz, o.n), dot(z.xyz, o.n)));
		w.q = w.p + vec3(float(o.parte) * 1.7, di.y * 3.1, 0.0);
		w.parte = int(di.x + 0.5);
		w.passo = passo / di.z;
		w.vicino = 1.0 - smoothstep(0.0045, 0.013, w.passo);
		s.c = nudo * (0.70 + 0.60 * o.grande) * (0.86 + 0.28 * o.media);
		s.h = 0.0;
		pelle_cotta(w, s);
		c = s.c;
		h = s.h * di.z;
		if (o.mat == 1) {
			// la veste di ognuno, dipinta sull'argilla: più in basso, più il fuoco se l'è mangiata
			vec3 tinta = VESTI[int(di.y + 0.5)];
			float scaglia = w.vicino > 0.02 ? celle3(w.q * 30.0 + 1.2 * o.media).y - 0.5 : 0.0;
			float squama = fbm3(w.q * 7.5 + 3.0) * 0.86 + rum3(w.q * 33.0) * 0.14 + 0.17 * scaglia * w.vicino + 0.16 * (1.0 - o.pieghe) - 0.24 * smoothstep(0.35, 0.9, o.spigolo);
			float soglia = mix(0.31, 0.50, vetro), orlo = 0.006 + w.passo * 1.5, su = smoothstep(soglia - orlo, soglia + orlo, squama), labbro = smoothstep(soglia - 0.03, soglia, squama) * (1.0 - su);
			vec3 cruda = nudo * (0.70 + 0.60 * o.grande) * (0.86 + 0.28 * o.media);
			c = mix(cruda, vec3(0.60, 0.51, 0.41) * (0.8 + 0.3 * o.media), labbro * 0.5);
			c = mix(c, tinta * (0.74 + 0.60 * o.media) * (0.90 + 0.18 * o.fine), su);
			h = (0.0011 * su + 0.0014 * o.media + 0.0006 * o.fine * w.vicino) * di.z;
			s.ruvida = mix(0.90, 0.74, su);
			s.met = 0.0;
		} else if (o.mat == 2 && di.x > 8.5) {
			// l'elmo: le file sono scolpite (testa_elmo in giganti_forme.py), qui le piastre, i lacci e i chiodi
			vec3 k = (w.p - CRANIO) / 1.30;
			vec2 u = vec2(atan(k.x, k.z + 0.012) * 0.1591549 * 22.0, (0.150 - k.y) / 0.036), quale = floor(u), f = u - quale, lati = vec2(0.038, 0.047);
			vec2 bordo = min(f, 1.0 - f) * lati;
			float fuga = smoothstep(0.0030 + w.passo * 0.7, 0.0, bordo.x) * 0.0040 / (0.0040 + w.passo), chiodo = length(vec2((abs(f.x - 0.5) - 0.24) * lati.x, (f.y - 0.72) * lati.y)) - 0.0040;
			c *= mix(0.45, 1.0, smoothstep(0.0, 0.26, f.y)) * (1.0 - 0.6 * fuga) * mix(0.85, 1.15, h21(quale + float(o.parte)));
			c = mix(c, borchie * 0.7, smoothstep(0.0010, -0.0010, chiodo) * w.vicino);
			h += (0.0035 * (1.0 - pow(abs(f.x * 2.0 - 1.0), 4.0)) - 0.0035 * fuga + 0.0026 * smoothstep(0.0016, -0.0030, chiodo)) * w.vicino * di.z;
		} else if (o.mat == 3 && di.x > 8.5) {
			// i capelli: ciocche tirate verso la crocchia
			vec3 k = (w.p - CRANIO) / 1.30;
			float an = atan(k.x, k.z + 0.014), ciocca = sin(an * 34.0 + 2.2 * sin(an * 5.0 + k.y * 26.0)), si_legge = 1.0 - smoothstep(0.0020, 0.0060, w.passo);
			c *= 1.0 + 0.30 * ciocca * si_legge;
			h += 0.0016 * ciocca * si_legge * di.z;
		}
	} else if (o.mat == 4) {
		pelle_cotta(o, s);                                                                   // il bronzo: la sua patina, e l'iride del metallo che ha preso troppo fuoco
		c = s.c;
		h = s.h;
		float iride = smoothstep(0.50, 0.68, fbm3(q * 4.0 + 60.0)) * 0.40;
		c = mix(c, c * mix(vec3(1.25, 0.66, 0.62), vec3(0.78, 0.58, 0.95), smoothstep(0.35, 0.65, fbm3(q * 9.0 + 71.0))), iride);
		s.crepe = 0.0;
	} else if (o.mat == 5) {
		// ---------------------------------------- lo smalto: vetro spesso, più scuro dove si è raccolto, bruno sugli spigoli dove è rimasto sottile
		float spesso = clamp(0.62 - 0.50 * o.n.y - 0.75 * smoothstep(0.35, 0.95, o.spigolo) + 0.30 * (o.grande - 0.5) + 0.25 * (1.0 - o.pieghe), 0.0, 1.0);
		c = smalti(o.p + suo, spesso, o.media) * mix(1.25, 0.70, spesso);
		c = mix(c, vec3(0.20, 0.070, 0.020) * (0.7 + 0.6 * o.media), smoothstep(0.60, 1.0, o.spigolo) * 0.6);
		float da_presso = 1.0 - smoothstep(0.0008, 0.0026, passo), cavillo = da_presso > 0.02 ? smoothstep(0.040 + passo * 12.0, 0.0, celle3(o.p * 46.0 + 3.0 * o.media).x) * da_presso : 0.0;        // i cavilli, solo da vicino
		c *= 1.0 - 0.26 * cavillo;
		h = 0.0022 * fbm3(o.p * vec3(9.0, 2.0, 9.0)) - 0.0005 * cavillo;
		s.ruvida = 0.15 + 0.14 * o.media;
		s.met = 0.0;
		s.lucido = 0.62;
		s.polvere = 0.03;
		s.nuda = 0.0;
		s.crepe = 0.35;
	} else if (o.mat == 6) {
		// ---------------------------------------- i refrattari: grana grossa, colate di vetro verde, neri di fumo in alto e rossi dal lato del fuoco
		float grana = fbm3(q * 26.0 + 5.0), chi = rum3(floor(o.p * vec3(13.0, 15.0, 8.0)) + 0.5);
		c = refrattario * (0.62 + 0.50 * grana) * mix(0.82, 1.14, chi);
		c = mix(c, vec3(0.50, 0.25, 0.15), 0.55 * smoothstep(0.45, 0.65, fbm3(q * 5.0 + 12.0)));
		float verde = smoothstep(0.58, 0.66, fbm3(o.p * vec3(12.0, 3.5, 12.0) + 9.0));
		c = mix(c, rame * 0.8 * (0.7 + 0.5 * o.media), verde * 0.7);
		h = 0.0042 * grana + 0.0016 * o.fine * o.vicino;
		s.ruvida = mix(0.92, 0.30, verde);
		s.met = 0.0;
		s.nuda = 0.0;
		s.polvere = 0.10;
		s.crepe = 0.6;
		s.luce += brace * vec3(1.0, 0.75, 0.55) * smoothstep(0.235, 0.150, length(alla_bocca.xy * vec2(1.0, 0.94))) * step(-0.2, alla_bocca.z) * (0.35 + 0.65 * grana) * smoothstep(1.86, 1.90, o.p.y) * 0.5;
	} else if (o.mat == 7) {
		// ---------------------------------------- l'ultimo soldato: un carbone nero contro la fornace accesa, con l'orlo rovente. Il cuore gli brucia fra le braccia, e batte più in fretta quando il
		// gigante è ferito
		float lento = fract(TIME * 0.80), svelto = fract(TIME * 1.60);
		float colpo = mix(exp(-lento * 7.0) + 0.6 * exp(-abs(lento - 0.26) * 16.0), exp(-svelto * 5.0) + 0.6 * exp(-abs(svelto - 0.34) * 11.0), smoothstep(0.35, 0.65, ferite));
		float cuore = exp(-length((o.p - CUORE) * vec3(1.0, 0.85, 1.0)) * mix(60.0, 25.0, ferite));                                       // la luce che gli esce di fra le braccia
		float fessa = smoothstep(0.10, 0.0, celle3(o.p * 26.0 + 1.2 * o.media).x) * smoothstep(0.40, 0.62, o.media);
		float t = clamp(0.02 + 0.16 * smoothstep(0.35, 1.0, o.spigolo) + 0.42 * fessa + cuore * (1.7 + 0.9 * colpo) + 0.12 * ferite, 0.0, 1.0);
		vec3 f = mix(vec3(0.012, 0.002, 0.002), vec3(0.62, 0.075, 0.010), smoothstep(0.06, 0.50, t));
		f = mix(f, vec3(1.0, 0.74, 0.34), smoothstep(0.50, 1.0, t));
		c = vec3(0.030, 0.018, 0.014) * (0.6 + 0.8 * o.media);
		s.luce += f * (0.95 + 0.45 * colpo + 0.3 * ferite) * mix(1.2, 1.35, notte);
		s.met = 0.0;
		s.ruvida = 1.0;
		s.lucido = 0.0;
		s.polvere = 0.0;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else if (o.parte == 1) {
		// ---------------------------------------- volti e mani: argilla più chiara, lisciata col dito; resta un poco dell'incarnato dipinto
		c = nudo * vec3(1.42, 1.36, 1.30) * (0.80 + 0.34 * o.grande) * (0.88 + 0.24 * o.media);
		c = mix(c, c * vec3(1.12, 0.80, 0.70), smoothstep(0.50, 0.66, fbm3(q * 8.0 + 21.0)) * 0.55);
		c = mix(c, vec3(0.62, 0.47, 0.36), smoothstep(0.56, 0.60, fbm3(q * 11.0 + 3.0) + 0.10 * (o.pieghe - 0.5)) * 0.30);
		h = 0.0010 * o.media + 0.0004 * o.fine * o.vicino;
		s.ruvida = 0.82;
	} else {
		// ---------------------------------------- la massa: argilla afflosciata, più scura dove il fuoco l'ha presa in pieno; le strisciate di quello che è colato
		float nube = smoothstep(0.42, 0.68, fbm3(q * 2.2 + 9.0)), riga = fbm3(o.p * vec3(9.0, 1.1, 9.0) + 5.0);
		c = nudo * (0.62 + 0.62 * o.grande) * (0.84 + 0.30 * o.media);
		c = mix(c, c * vec3(0.42, 0.36, 0.40), nube * 0.80);
		c = mix(c, c * vec3(1.35, 1.08, 0.86), smoothstep(0.54, 0.70, riga) * 0.55);
		c *= 0.92 + 0.15 * o.fine;
		h = 0.0030 * riga + 0.0018 * o.media + 0.0007 * o.fine * o.vicino;
		s.ruvida = 0.86 - 0.12 * nube;
	}
	if (o.mat <= 3) {
		// l'argilla che ha cominciato a farsi vetro: più scura e bruna, bagnata; gli schizzi di smalto
		float lustro = vetro * smoothstep(0.40, 0.62, fbm3(q * 4.0 + 33.0) + 0.18 * vetro);
		c = mix(c, c * vec3(0.66, 0.50, 0.44) + vec3(0.020, 0.004, 0.0), lustro * 0.8);
		s.ruvida = mix(s.ruvida, 0.30, lustro);
		s.lucido = mix(s.lucido, 0.50, lustro);
		float schizzo = smoothstep(0.775, 0.800, rum3(o.p * vec3(17.0, 9.0, 17.0) + 12.0) + 0.05 * vetro) * float(o.parte != 1);
		c = mix(c, smalti(o.p + suo, 0.5, o.media) * 0.9, schizzo * 0.9);
		s.ruvida = mix(s.ruvida, 0.20, schizzo);
		s.lucido = mix(s.lucido, 0.60, schizzo);
		h += 0.0016 * schizzo;
	}
	if (o.mat != 7) {
		// il fumo che esce dalla bocca ha annerito il petto e il mento; tutto attorno il calore si vede
		float nero = smoothstep(0.17, 0.05, abs(o.p.x) - 0.30 * max(o.p.y - 2.24, 0.0)) * smoothstep(2.20, 2.27, o.p.y) * smoothstep(2.85, 2.42, o.p.y) * smoothstep(0.02, 0.16, o.p.z) * smoothstep(0.30, 0.55, o.media + 0.25);
		c *= mix(1.0, 0.30, nero * (o.mat == 4 ? 0.4 : 0.85));
		s.luce += brace * c * caldo * mix(0.9, 1.6, notte) * (0.7 + 0.6 * o.media);
	}
	s.c = c;
	s.h = h * taglia;
}

// `dentro` è la variabile di cotto_corpo: si azzera perché qui anche il vuoto è disegnato dalla pelle. Altrimenti, a fuoco spento, i pezzi caduti mostrerebbero dischi neri.
#define PELLE(o, s) pelle_colosso(o, s, FRONT_FACING); dentro = 0.0
#include "res://shader/cotto_corpo.gdshaderinc"

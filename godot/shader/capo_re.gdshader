shader_type spatial;
// Il Re del Miraggio Rosso (tools/effetti/capo_re.py): roccia a strati, dune, intonaco, oro, il vetro del fulmine e lo specchio in cui la città è ancora intera.
// Materiali: 0 roccia rossa, 1 manto di dune, 2 intonaco della città, 3 stoffa viola, 4 oro, 5 vetro, 6 specchio, 7 sabbia che scorre, 9 cuore chiaro della roccia,
// 10 ocra, 11 crema, 12 viola, 13 mattone. Parti: 5 la testa, 10 la corona, 11 il manto, 12 le spalle, 9 lo scettro e gli anelli, 3 i fianchi, 4 gli avambracci.
render_mode diffuse_burley;
#include "res://shader/cotto_comune.gdshaderinc"

uniform vec3 rosso : source_color = vec3(0.62, 0.17, 0.09);
uniform vec3 mattone : source_color = vec3(0.38, 0.08, 0.09);
uniform vec3 ocra : source_color = vec3(0.80, 0.38, 0.12);
uniform vec3 crema : source_color = vec3(0.94, 0.70, 0.40);
uniform vec3 viola : source_color = vec3(0.36, 0.11, 0.36);
uniform vec3 cuore : source_color = vec3(0.95, 0.64, 0.36);
uniform vec3 duna_alta : source_color = vec3(0.80, 0.25, 0.12);
uniform vec3 duna_media : source_color = vec3(0.66, 0.11, 0.17);
uniform vec3 duna_bassa : source_color = vec3(0.36, 0.09, 0.30);
uniform vec3 cresta : source_color = vec3(1.0, 0.63, 0.27);
uniform vec3 sabbia : source_color = vec3(0.96, 0.68, 0.34);
uniform vec3 intonaco : source_color = vec3(0.93, 0.72, 0.48);
uniform vec3 maiolica : source_color = vec3(0.05, 0.52, 0.52);
uniform vec3 oro : source_color = vec3(0.94, 0.60, 0.19);
uniform vec3 panno : source_color = vec3(0.30, 0.10, 0.32);
uniform vec3 ambra_cupa : source_color = vec3(0.66, 0.19, 0.0);                        // il vetro dov'è nato il fulmine, in fondo e contro luce
uniform vec3 ambra_viva : source_color = vec3(1.0, 0.60, 0.09);
uniform vec3 mezzo_cupo : source_color = vec3(0.32, 0.33, 0.0);                       // a metà strada, dove si raffredda
uniform vec3 mezzo_vivo : source_color = vec3(0.86, 0.92, 0.24);
uniform vec3 bottiglia_cupa : source_color = vec3(0.0, 0.24, 0.13);                   // in punta: verde bottiglia
uniform vec3 bottiglia_viva : source_color = vec3(0.24, 0.93, 0.52);

// Linee sottili che da lontano si spengono da sole.
float riga(float d, float mezza, float passo) {
	return smoothstep(mezza + passo, mezza - passo * 0.4, abs(d)) * clamp(mezza * 2.6 / (mezza + passo), 0.0, 1.0);
}

// Una porta ad arco a punta: distanza dall'orlo.
float arco(vec2 p, float w, float h) {
	float a = clamp((p.y - (h - 1.7 * w)) / (1.7 * w), 0.0, 1.0);
	return max(abs(p.x) - w * sqrt(max(1.0 - pow(a, 1.7), 0.0)), max(-h - p.y, p.y - h));
}

// Di quanto si alza ogni strato, punto per punto: la stessa onda di `_onda` in capo_re.py, così le righe corrono lungo gli scalini scolpiti.
float onda_strati(vec2 a, bool balze) {
	float o = 0.0055 * sin(9.0 * a.x + 5.0 * a.y + 2.0) + 0.0040 * sin(17.0 * a.y - 7.0 * a.x);
	return balze ? o - 0.22 * a.x + 0.020 * (0.65 * sin(6.0 * a.x + 3.5 * a.y + 0.4) + 0.35 * sin(11.0 * a.y - 5.0 * a.x)) : o;
}

// Una torre della città vista di fronte, con la sua cupola e la guglia: in `r` mette quanto si è dentro (x), quanto è oro (y), quanto è finestra (z). f = la sfocatura.
void torre(vec2 p, float cx, float w, float alta, float cupola, float f, inout vec3 r) {
	vec2 q = vec2(p.x - cx, p.y - alta);
	float corpo = smoothstep(f, -f, max(abs(q.x) - w, max(-p.y, q.y)));
	float tondo = smoothstep(f, -f, max((length(vec2(q.x / (w * 1.15), max(q.y, 0.0) / cupola)) - 1.0) * w, -q.y));
	float su = max(tondo, smoothstep(f, -f, max(abs(q.x) - 0.011, max(-q.y, q.y - cupola * 1.6))));
	float finestra = smoothstep(f, -f, max(abs(abs(q.x) - w * 0.42) - w * 0.17, abs(p.y - alta * 0.66) - 0.050));
	r.x = max(r.x, max(corpo, su));
	r.y = mix(r.y, 0.0, corpo);
	r.y = mix(r.y, 1.0, su);
	r.z = mix(r.z, finestra, corpo);
}

// La città com'era: x da -1 a 1, y l'altezza dal suolo.
vec3 citta(vec2 p, float f) {
	vec3 r = vec3(0.0);
	torre(p, 0.64, 0.055, 0.66, 0.11, f, r);
	torre(p, -0.70, 0.060, 0.50, 0.10, f, r);
	torre(p, 0.36, 0.090, 0.42, 0.15, f, r);
	torre(p, -0.40, 0.105, 0.34, 0.17, f, r);
	torre(p, 0.0, 0.180, 0.44, 0.25, f, r);
	float mura = smoothstep(f, -f, max(p.y - 0.19 - 0.035 * step(0.5, fract(p.x * 8.0)), max(-p.y, abs(p.x) - 0.88)));
	float porta = smoothstep(f, -f, arco(p - vec2(0.0, 0.055), 0.055, 0.075));
	r = vec3(max(r.x, mura), r.y * (1.0 - mura), mix(r.z, porta, mura));
	return r;
}

// Da che parte va lo sguardo quando entra nel vetro, nella posa ferma: si piega sullo schermo, e si riporta qui guardando come cambia lo stesso punto, in posa e nella posa
// ferma, da un punto dello schermo a quello accanto.
vec3 entra(vec3 p, vec3 n, vec3 dove, vec3 n_vista, vec3 vista) {
	vec3 t1 = dFdx(dove), t2 = dFdy(dove), s1 = dFdx(p), s2 = dFdy(p), r = refract(-vista, n_vista, 0.68);
	float giu = max(-dot(r, n_vista), 0.1);
	vec3 fianco = r + n_vista * giu;
	float a = dot(t1, t1), b = dot(t1, t2), c = dot(t2, t2), k = 1.0 / max(a * c - b * b, 1e-20), x = dot(fianco, t1), y = dot(fianco, t2);
	return normalize((s1 * (x * c - y * b) + s2 * (y * a - x * b)) * k * sqrt(a / max(dot(s1, s1), 1e-14)) - n * giu);
}

// Quanto passa lontano lo sguardo (da p verso d) dalla riga per `a` in direzione `u`: lì in mezzo al vetro c'è la luce.
float passa(vec3 p, vec3 d, vec3 a, vec3 u) {
	vec3 k = cross(d, u);
	return abs(dot(p - a, k)) / max(length(k), 0.08);
}

// Gli archi dei cerchi spezzati: da che grado, quanti gradi (ARCHI_A in capo_re.py).
const vec2 ARCHI[4] = {vec2(6.0, 76.0), vec2(108.0, 58.0), vec2(190.0, 68.0), vec2(288.0, 50.0)};

void pelle_re(Punto o, inout Pelle s, vec3 n_vista, vec3 vista, vec3 dove, vec3 su_vista) {
	int m = o.mat;
	vec3 p = o.p, q = o.q, c;
	float h = 0.0, passo = o.passo, vicino = o.vicino, lontano = 1.0 - vicino;
	float taglio = clamp(dot(n_vista, vista), 0.0, 1.0);
	s.nuda = 0.0;
	s.crepe = 0.0;
	s.polvere = 0.0;
	s.lucido = 0.3;
	// la luce dentro: ogni finestra ha la sua, e trema piano
	float stanza = rum3(floor(p * 17.0) * 1.7 + 3.0);
	s.fuoco = brace * mix(vec3(1.0, 0.62, 0.34), vec3(1.0), smoothstep(0.25, 0.85, o.pieghe)) * (o.parte == 5 ? 1.9 : mix(0.62, 0.90, notte) * (0.55 + 0.75 * stanza)) * (0.90 + 0.10 * sin(TIME * (1.3 + 2.0 * stanza) + stanza * 40.0)) * (0.70 + 0.55 * o.pieghe);
	if (m == 0 || m >= 9) {
		// ------------------------------------------------ la roccia: ogni strato ha il suo colore, e dentro le sue righe sottili, inclinate a modo loro
		c = m == 0 ? rosso : (m == 13 ? mattone : (m == 10 ? ocra : (m == 11 ? crema : (m == 12 ? viola : cuore))));
		float verso = float(m) * 2.4, passi = 62.0;
		bool braccio = o.parte == 1 || o.parte == 4 || (o.parte == 6 && abs(p.x) > 0.5), balze = o.parte == 2 || o.parte == 3 || o.parte == 7;
		float t = braccio ? abs(p.x) + 0.20 * sin(verso) * p.y + 0.24 * cos(verso) * p.z : p.y - onda_strati(balze ? vec2(abs(p.x), p.z) : p.xz, balze) + 0.07 * sin(verso) * p.x + 0.09 * cos(verso) * p.z;
		if (balze) passi = 44.0;
		t += 0.016 * (o.grande - 0.5) + 0.004 * (o.media - 0.5);
		float larghe = rum(vec2(t * passi, verso)), sottili = rum(vec2(t * passi * 3.7, verso + 4.0)), w = clamp(passo * passi * 1.4, 0.035, 0.5);       // l'orlo delle righe: netto da vicino, da lontano sfuma
		float chiara = smoothstep(0.50 - w, 0.50 + w, larghe), orla = smoothstep(0.73 - w, 0.73 + w, larghe), scura = smoothstep(0.26 + w, 0.26 - w, larghe);
		c *= 0.86 + 0.20 * chiara + 0.16 * (sottili - 0.5) * vicino;
		c = mix(c, m == 10 ? crema : ocra, orla * (m == 11 || m == 9 ? 0.0 : 0.62));
		c = mix(c, mattone * 0.8, scura * (m == 13 || m == 12 ? 0.2 : 0.50));
		// la patina del deserto: colature scure che scendono dagli orli
		vec3 r = braccio ? q.xyz * vec3(2.6, 22.0, 22.0) : q.xyz * vec3(22.0, 2.0, 22.0);
		float cola = smoothstep(0.56, 0.80, rum3(r) * 0.75 + rum3(r * vec3(2.3) + 7.0) * 0.25 + 0.10 * (o.grande - 0.5));
		c = mix(c, c * vec3(0.44, 0.30, 0.40), cola * 0.70 * smoothstep(0.95, 0.40, o.spigolo));
		c *= 0.94 + 0.12 * o.fine;
		c = mix(c, mix(c, ocra, 0.50) * 1.08, smoothstep(0.45, 0.95, o.spigolo) * 0.50);
		h = (0.0022 * chiara + 0.0014 * orla - 0.0014 * scura) * (0.4 + 0.6 * vicino) + (0.0005 * sottili + 0.0006 * o.fine) * vicino + 0.0016 * o.media - 0.0010 * cola;
		if (balze) c *= mix(vec3(0.62, 0.42, 0.78), vec3(1.0), smoothstep(0.30, 1.15, p.y + 0.10 * (o.grande - 0.5)));       // la veste scende nel vino, come il manto al tramonto: sulla sabbia della Distesa si stacca
		s.ruvida = 0.88;
		s.polvere = 0.55;
		s.crepe = 0.40;
	} else if (m == 1) {
		// ------------------------------------------------ il manto: dune al tramonto, che cambiano colore piano
		float ora = p.y + 0.10 * (o.grande - 0.5) + 0.05 * sin(TIME * 0.22 + p.x * 2.0);
		c = mix(duna_bassa, duna_media, smoothstep(0.10, 0.95, ora));
		c = mix(c, duna_alta, smoothstep(1.05, 2.05, ora));
		float su = smoothstep(-0.15, 0.65, o.n.y);                                 // il dorso della duna prende luce, il lato sottovento è viola
		c = mix(c * vec3(0.62, 0.55, 0.82), c * 1.10, su);
		c = mix(c, cresta, smoothstep(0.30, 0.85, o.spigolo) * 0.70);
		c = mix(c, mix(c, cresta, 0.5), smoothstep(0.55, 0.85, fbm3(q * vec3(4.0, 9.0, 4.0))) * 0.35);
		float gira = atan(p.x, -p.z);
		// le increspature del vento: onde larghe e onde fitte, ognuna nelle sue chiazze, storte, che si biforcano e si perdono (dritte e dappertutto parevano una maglia a
		// coste). Ognuna si spegne prima che un'onda diventi più piccola di quattro punti dello schermo: da lontano non sfarfallano
		float piano = p.y + 0.030 * sin(gira * 5.0) + 0.012 * sin(gira * 17.0 + p.y * 21.0), dov1 = rum3(q * vec3(3.0, 4.5, 3.0) + 21.0), dov2 = rum3(q * vec3(4.0, 6.0, 4.0) + 11.0) + 0.25 * (o.media - 0.5);
		float larghe = 1.0 - 2.0 * pow(abs(sin(0.5 * (piano * 98.0 + 11.0 * rum3(q * vec3(3.6, 5.0, 3.6))))), 0.8), fitte = 1.0 - 2.0 * pow(abs(sin(0.5 * (piano * 250.0 + 15.0 * rum3(q * vec3(5.0, 8.0, 5.0)) + 7.0 * rum3(q * vec3(13.0, 17.0, 13.0) + 5.0)))), 0.7);
		larghe *= smoothstep(0.40, 0.66, dov1) * (1.0 - smoothstep(0.0070, 0.0150, passo));
		fitte *= smoothstep(0.42, 0.64, dov2) * (1.0 - 0.75 * smoothstep(0.40, 0.62, dov1)) * (1.0 - smoothstep(0.0024, 0.0056, passo));
		h = 0.0030 * larghe + 0.0012 * fitte + 0.0018 * o.media;
		c *= 1.0 + 0.085 * larghe + 0.055 * fitte;
		c *= 0.93 + 0.14 * o.fine;
		vec3 cella = floor(p * 330.0);
		float brilla = step(0.972, rum3(cella)) * smoothstep(0.42, 0.20, length(fract(p * 330.0) - 0.5)) * vicino * smoothstep(0.70, 1.0, sin(TIME * 1.7 + rum3(cella + 3.0) * 60.0));
		s.luce = cresta * brilla * 1.2 + c * 0.05;
		s.ruvida = 0.80;
		s.crepe = 0.0;
	} else if (m == 7) {
		// ------------------------------------------------ la sabbia che scorre
		float gira = o.parte == 7 ? atan(p.x, p.z) * 0.16 : p.x + 0.5 * p.z;
		float corre = p.y + TIME * 0.055;
		float vene = rum(vec2(gira * 46.0 + 1.6 * sin(p.y * 7.0), corre * 7.0)), fili = rum(vec2(gira * 150.0, corre * 13.0));
		c = sabbia * (0.72 + 0.34 * vene + 0.14 * fili * vicino);
		c = mix(c, duna_alta, smoothstep(0.55, 0.12, vene) * 0.42);
		c = mix(c * vec3(0.80, 0.62, 0.55), c, smoothstep(0.35, 0.80, o.pieghe));
		h = 0.0016 * vene + 0.0009 * fili * vicino;
		vec3 g = vec3(p.x, corre, p.z) * 340.0;
		float grano = step(0.965, rum3(floor(g))) * smoothstep(0.42, 0.20, length(fract(g) - 0.5)) * vicino;
		s.luce = sabbia * (0.05 + 0.6 * grano);
		s.ruvida = 0.92;
	} else if (m == 2) {
		// ------------------------------------------------ l'intonaco: mattoni di terra sotto, macchie d'umido, i pezzi di sole
		c = intonaco * (0.80 + 0.34 * o.media);
		vec2 giro_ = vec2(atan(p.x, p.z + 0.03) * 0.20, p.y);
		vec2 mat_ = vec2(giro_.x / 0.017 + 0.5 * mod(floor(giro_.y / 0.0085), 2.0), giro_.y / 0.0085), f = fract(mat_);
		float fuga = max(smoothstep(0.10, 0.0, min(f.x, 1.0 - f.x)), smoothstep(0.18, 0.0, min(f.y, 1.0 - f.y)));
		float scrosta = smoothstep(0.56, 0.62, fbm3(q * 24.0)) * (1.0 - smoothstep(0.0010, 0.0026, passo));
		c = mix(c, mix(ocra, mattone, 0.35) * (0.8 + 0.4 * rum(floor(mat_))) * (1.0 - 0.5 * fuga), scrosta * 0.8);
		h = -0.0010 * scrosta - 0.0006 * fuga * scrosta;
		c = mix(c, c * vec3(0.78, 0.60, 0.58), smoothstep(0.55, 0.85, rum3(q * vec3(40.0, 6.0, 40.0))) * 0.55);
		c = mix(c, mix(intonaco, vec3(1.0, 0.94, 0.82), 0.6), smoothstep(0.40, 0.90, o.spigolo) * 0.5);
		c = mix(c, sabbia * 0.95, smoothstep(0.35, 0.9, o.n.y) * 0.45);
		s.ruvida = 0.90;
		if (o.parte == 10) {                                                          // tre giri di piastrelle turchesi, e in basso la terra che risale il muro
			float v = min(min(abs(p.y - 2.404), abs(p.y - 2.532)), abs(p.y - 2.652)) - 0.0075;
			float su = smoothstep(passo * 0.6, -passo * 0.6, v) * smoothstep(0.30, 0.48, o.media + 0.12);
			vec2 t = abs(fract(vec2(giro_.x / 0.0150, p.y / 0.0150)) - 0.5);
			vec3 tinta = mix(maiolica * (0.75 + 0.5 * rum(floor(vec2(giro_.x / 0.0150, p.y)))), oro, smoothstep(0.16, 0.12, t.x + t.y) * vicino);
			c = mix(c, tinta, su);
			s.ruvida = mix(0.90, 0.25, su);
			h += 0.0008 * su;
			c *= mix(vec3(0.62, 0.44, 0.40), vec3(1.0), smoothstep(2.27, 2.39, p.y));
		}
		s.luce = brace * c * 0.05;
	} else if (m == 4) {
		// ------------------------------------------------ l'oro: pulito, con gli incavi scuri; dalla parte del vento la maschera è graffiata
		c = oro * (0.86 + 0.26 * o.media);
		float vento = o.parte == 5 ? smoothstep(0.010, -0.040, p.x) : 0.0, graffi = 0.0, smalto = 0.0;
		if (o.parte == 5) {
			graffi = rum3(vec3(p.x * 14.0, p.y * 420.0, p.z * 14.0)) * vento * vicino;
			h -= 0.0006 * graffi;
			// il bistro dei re: uno smalto quasi nero attorno agli occhi, con la coda verso la tempia. Sull'oro la luce degli occhi non si leggeva
			vec3 w = (p - vec3(0.0, 2.192, 0.006)) / 1.47;                                // (le misure di `testa` in capo_re.py)
			float ax = abs(w.x), coda = 0.0064 * smoothstep(0.108, 0.072, ax) * step(0.066, ax), mandorla = 0.0172 * sqrt(max(1.0 - pow((ax - 0.0405) / 0.0350, 2.0), 0.0));
			float orlo = (abs(w.y - 0.0092 - 0.05 * (ax - 0.040) - 0.28 * max(ax - 0.068, 0.0)) - max(mandorla, coda)) * 1.47;
			smalto = smoothstep(passo * 0.7, -passo * 0.7, orlo) * step(0.015, w.z) * (w.x > 0.0 ? 1.0 : 0.80 * smoothstep(0.28, 0.52, o.media + 0.12));
			c *= 1.0 + 0.30 * riga(orlo - 0.0022, 0.0018, passo) * step(0.0, w.x);
		} else if (o.parte == 4) {                                                   // il bracciale: conci e una fila d'archi
			vec2 u = vec2(atan(p.z + 0.09, p.y - 1.892) / 6.2831853 * 14.0, (abs(p.x) - 0.800) / 0.075);
			float a = arco(vec2(fract(u.x) - 0.5, u.y) * vec2(0.034, 0.075), 0.0105, 0.030);
			float inc = riga(a, 0.0014, passo);
			h -= 0.0016 * smoothstep(0.0015, -0.0015, a) * vicino;
			c = mix(c, c * vec3(0.42, 0.22, 0.20), inc * 0.8 + 0.35 * smoothstep(0.001, -0.002, a) * vicino);
		} else if (o.parte == 3) {                                                   // la cintura: onde di duna, una dietro l'altra
			float gira = atan(p.x, p.z + 0.032) * 0.21, onda = p.y - 1.334 + 0.022 * cos(atan(p.x, p.z + 0.032));
			float v = fract(gira / 0.052), d = onda + 0.010 - 0.022 * pow(v, 1.6) * step(abs(onda), 0.030);
			float inc = max(riga(d, 0.0013, passo), riga(d + 0.010, 0.0011, passo)) * step(abs(onda), 0.028) * step(0.066, abs(p.x) + step(p.z, 0.0));
			h -= 0.0012 * inc * vicino;
			c = mix(c, c * vec3(0.42, 0.20, 0.20), inc * 0.75) * 0.82;
		}
		c *= 0.94 + 0.10 * o.fine;
		c = mix(c * vec3(0.52, 0.30, 0.22), c, smoothstep(0.10, 0.62, o.pieghe));
		c = mix(c, vec3(1.0, 0.78, 0.38), smoothstep(0.40, 0.90, o.spigolo) * 0.40) * (1.0 - 0.20 * smoothstep(0.42, 0.95, o.spigolo));
		s.met = 0.62;
		s.ruvida = mix(0.44 + 0.14 * o.media, 0.58, vento) + (o.parte == 3 ? 0.10 : 0.0);
		s.lucido = 0.5;
		s.luce = oro * (0.045 + 0.10 * pow(1.0 - taglio, 2.0)) * (1.0 - smalto);
		c = mix(c, vec3(0.012, 0.005, 0.030), smalto);
		s.met *= 1.0 - smalto;
		s.ruvida = mix(s.ruvida, 0.42, smalto);
		s.lucido = mix(s.lucido, 0.22, smalto);
	} else if (m == 5) {
		// ------------------------------------------------ il vetro del fulmine: ambra dov'è nato, verde bottiglia in punta, e sfuma lungo il pezzo (mai a chiazze). Lo sguardo
		// entra, si piega, e dentro incontra le vene, le bolle e un filo di luce che ogni tanto corre dalla nascita alla punta
		vec3 d = entra(p, o.n, dove, n_vista, vista), lungo = vec3(0.0, 1.0, 0.0), trama;
		float punta = 0.92, via = p.y, luce = 0.004 + 0.022 * (1.0 - taglio);          // quanto si è lontani dalla nascita (0…1), i metri lungo il pezzo, quanto passa lontano lo sguardo dalla luce
		trama = p * 46.0;
		if (o.parte == 12) {                                                            // le schegge dello spallaccio: escono a raggi da dov'è caduto il fulmine
			vec3 e = p - vec3(0.34, 1.93, -0.07);
			via = length(e);
			lungo = e / via;
			trama = lungo * 15.0 + via * 2.0;
			punta = smoothstep(0.080, 0.300, via);
			luce = 0.20 * length(cross(e, d));
		} else if (o.parte == 1 || o.parte == 4) {                                      // il braccio: dal gomito al polso, e ogni spina dalla radice alla punta
			vec3 e = p - vec3(0.0, 1.892, -0.089);
			float fuori = length(e.yz), lato = sign(p.x);
			bool spina = o.parte == 4 && fuori > 0.083;
			lungo = spina ? vec3(-0.50 * lato, e.yz / fuori * 0.86) : vec3(lato, 0.0, 0.0);
			via = abs(p.x) + fuori;
			trama = spina ? vec3(e.yz / fuori * 7.0, (p.x * lato + 0.55 * fuori) * 46.0) : vec3(p.x * 3.6, e.yz * 52.0);
			punta = o.parte == 1 ? 0.0 : max(0.86 * smoothstep(0.56, 0.90, abs(p.x)), smoothstep(0.062, 0.150, fuori));
			luce = passa(p, d, vec3(0.0, 1.892, -0.089), vec3(1.0, 0.0, 0.0)) * 0.55;
		} else if (o.parte == 0 || o.parte == 6) {                                      // la colata sul petto: dalla spalla allo specchio
			vec3 e = p - vec3(0.30, 1.97, 0.05);
			via = length(e);
			lungo = e / via;
			trama = lungo * 14.0 + via * 5.0;
			punta = smoothstep(0.02, 0.46, via);
		} else if (o.parte == 5) {                                                      // la lacrima: nasce dalla luce dell'occhio
			punta = smoothstep(2.190, 2.075, p.y);
		} else if (o.parte == 3 && abs(p.x) < 0.045) {                                  // la porta della fibbia: c'è ancora luce, dentro
			punta = 0.0;
			luce *= 0.5;
		} else if (o.parte == 9) {
			float gira = atan(p.x, p.z), raggio = length(p.xz);
			vec2 lente = p.xy - vec2(0.0, 1.5);
			if (raggio > 0.5) {                                                         // le lame dei cerchi spezzati: ambra dove si sono rotte, verdi dove finiscono a punta
				lungo = vec3(cos(gira), 0.0, -sin(gira));
				float alto = p.y;
				for (int i = 0; i < 4; i++) {
					float h = mod(degrees(gira) - ARCHI[i].x - ARCHI[i].y * 0.5 + 540.0, 360.0) - 180.0, f = float(i);
					if (abs(h) < ARCHI[i].y * 0.5 + 1.0) {
						punta = smoothstep(0.80, -0.75, h / (ARCHI[i].y * 0.5) * (i % 2 == 1 ? 1.0 : -1.0));
						via = radians(h) * 0.78 * (i % 2 == 1 ? -1.0 : 1.0);
						alto = 0.010 * sin(f * 2.1) + 0.10 * radians(h) * 0.78 * cos(f * 2.9);
					}
				}
				trama = vec3(gira * 3.6, p.y * 52.0, raggio * 52.0);
				luce = passa(p, d, vec3(sin(gira) * 0.78, alto, cos(gira) * 0.78), lungo) * 1.2;
			} else if (dot(lente, lente) < 0.0125) {                                    // il sole in cima allo scettro
				via = length(lente);
				lungo = vec3(lente / max(via, 0.001), 0.0);
				trama = lungo * 7.0 + via * 8.0;
				punta = smoothstep(0.052, 0.106, via);
				luce = 0.22 * via;
			} else {                                                                    // il tubo: ambra sotto al sole, verde in fondo
				float libero = smoothstep(0.13, 0.30, abs(p.y));
				vec3 mezzo = vec3(0.012 * sin(p.y * 8.0 + 1.0) * libero, p.y, 0.012 * cos(p.y * 6.5 + 0.4) * libero);
				lungo = normalize(vec3(0.096 * cos(p.y * 8.0 + 1.0) * libero, 1.0, -0.078 * sin(p.y * 6.5 + 0.4) * libero));
				via = -p.y;
				trama = vec3(p.x * 52.0, p.y * 4.5, p.z * 52.0);
				punta = max(smoothstep(1.24, -0.10, p.y), 0.9 * smoothstep(0.035, 0.105, length(p.xz - mezzo.xz)) * step(p.y, 1.17));
				luce = passa(p, d, mezzo, lungo);
			}
		}
		punta = clamp(punta + 0.10 * (o.grande - 0.5), 0.0, 1.0);
		float prima_ = clamp(punta / 0.58, 0.0, 1.0), poi = clamp((punta - 0.58) / 0.42, 0.0, 1.0);
		vec3 cupo = mix(mix(ambra_cupa, mezzo_cupo, prima_), bottiglia_cupa, poi), vivo = mix(mix(ambra_viva, mezzo_vivo, prima_), bottiglia_viva, poi);
		// le vene: fili sottili che seguono il pezzo, a due profondità (muovendosi attorno scorrono una sull'altra)
		vec3 di_lato = (d - lungo * dot(d, lungo) * 0.93) * 52.0;
		trama += 0.9 * rum3(p * 13.0 + 3.0);
		float a1 = abs(rum3(trama + di_lato * 0.006) - 0.5), a2 = abs(rum3(trama * 0.77 + di_lato * 0.024 + 9.0) - 0.5), fw = passo * 75.0;
		float vene = smoothstep(0.034 + fw, 0.0, a1) * 0.07 / (0.07 + fw) * smoothstep(0.30, 0.60, rum3(trama * 0.31 + 17.0)), fondo_ = smoothstep(0.070 + fw, 0.0, a2) * 0.12 / (0.12 + fw);
		// le bolle: di ognuna si vede il giro, e un punto chiaro
		vec3 b = (p + d * 0.014) * 58.0, casa = floor(b), dado = vec3(h31(casa), h31(casa + 7.0), h31(casa + 13.0)), f = b - casa - 0.5 - 0.40 * (dado - 0.5);
		f -= d * dot(f, d);
		float r = 0.05 + 0.20 * dado.y * dado.y, ro = length(f), fb = passo * 58.0;
		float bolla = step(1.05 - 0.62 * rum3(p * 21.0 + 40.0), dado.x) * (smoothstep(0.045 + fb, 0.0, abs(ro - r)) + 0.8 * smoothstep(0.05 + fb, 0.0, length(f - r * 0.45 * normalize(vec3(-0.4, 0.8, 0.4))))) * (1.0 - smoothstep(0.0012, 0.0032, passo));
		// la luce: un filo in mezzo, il suo chiarore attorno, e un lampo che corre
		float corre = pow(0.5 + 0.5 * sin(via * 10.0 - TIME * 1.5), 12.0), stretto = max(0.0065, passo * 1.1);
		float filo = exp(-luce * luce / (stretto * stretto)) * 0.0065 / stretto, chiarore = exp(-luce * luce / 0.00022);
		// il vetro si schiarisce agli orli e dalla parte opposta alla luce; contro luce è fondo e pieno
		float orlo = pow(1.0 - taglio, 1.7), sotto = smoothstep(-0.60, 0.80, -dot(n_vista, su_vista));
		float k = clamp(0.06 + 0.46 * orlo + 0.26 * sotto + 0.42 * vene + 0.16 * fondo_ + 0.36 * bolla + 0.26 * chiarore + 0.16 * o.spigolo, 0.0, 1.0);
		vec3 v = mix(cupo, vivo, k), acceso_ = mix(vec3(1.0, 0.60, 0.16), vec3(0.30, 0.95, 0.46), smoothstep(0.1, 0.8, punta));
		// quello che ci si specchia: il cielo sopra, la sabbia sotto
		float alto_r = dot(reflect(-vista, n_vista), su_vista), specchia_ = 0.05 + 0.95 * pow(1.0 - taglio, 4.5);
		vec3 intorno = mix(vec3(0.70, 0.42, 0.25), vec3(0.78, 0.92, 1.0), smoothstep(-0.10, 0.14, alto_r)) * mix(1.0, 0.25, notte);
		c = mix(v, vivo, 0.35) * 0.62;                                                  // da metallo: quello che ci si specchia prende la sua tinta (col cielo bianco sopra pareva latte)
		s.met = 0.80;
		s.luce = v * 0.40 + acceso_ * (filo * (0.34 + 1.2 * corre) + chiarore * (0.08 + 0.34 * corre) + 0.10 * vene) + intorno * (specchia_ * 0.22 + 0.05 * smoothstep(0.50, 0.75, alto_r));
		s.ruvida = 0.09;
		s.lucido = 0.40;
	} else if (m == 6) {
		// ------------------------------------------------ lo specchio: la città com'era, capovolta, sotto un cielo di mezzogiorno; l'aria trema
		vec2 u = vec2(p.x, p.y - 1.598) / 0.093;
		float r = length(u), f = max(0.012, passo * 8.0);
		u.x += (0.014 * sin(u.y * 24.0 + TIME * 1.7) + 0.008 * sin(u.y * 43.0 - TIME * 2.6)) * (0.3 + 0.7 * smoothstep(0.6, -0.5, u.y));
		float giu = 0.60 - u.y;                                                       // il deserto sta in alto, la città pende
		vec3 vede = mix(vec3(1.0, 0.78, 0.46), mix(vec3(0.10, 0.60, 0.62), vec3(0.02, 0.20, 0.36), smoothstep(0.75, 1.55, giu)), smoothstep(0.05, 0.62, giu));
		float sole = length(u - vec2(-0.46, -0.40));
		vede += vec3(1.0, 0.72, 0.34) * (smoothstep(0.14 + f, 0.14 - f, sole) * 0.9 + 0.35 * exp(-sole * 4.5));
		vec3 k = citta(vec2(u.x, giu) / 0.98, f), ombra = citta(vec2(u.x + 0.050 + 0.014 * sin(TIME * 0.7), giu * 0.90) / 0.98, f * 3.0);
		vec3 muro = mix(vec3(1.0, 0.76, 0.48), vec3(0.72, 0.26, 0.22), smoothstep(-0.1, 0.62, giu + 0.35 * u.x));
		vede = mix(vede, mix(vede, muro, 0.5), ombra.x * 0.45);
		vede = mix(vede, mix(mix(muro, vec3(1.0, 0.70, 0.18), k.y), vec3(0.22, 0.05, 0.16), k.z * 0.9), k.x);
		vede = mix(vede, mix(vec3(0.98, 0.62, 0.30), vec3(0.74, 0.28, 0.18), smoothstep(0.0, 0.40, -giu + 0.05 * sin(u.x * 7.0))), smoothstep(f, -f, giu));
		vede *= 0.96 + 0.05 * sin(u.y * 46.0 + TIME * 1.1);
		vede += vec3(0.9, 1.0, 0.95) * 0.12 * smoothstep(0.10, 0.0, abs(dot(u, vec2(0.82, 0.57)) - 0.42)) + 0.10 * smoothstep(0.75, 1.0, r);        // il riflesso di sbieco: è uno specchio
		// le ferite lo incrinano
		float an = atan(u.y + 0.2, u.x - 0.15), raggi = abs(fract(an * 1.75 + 0.35 * rum(vec2(r * 7.0, 2.0))) - 0.5) * r;
		float incrina = riga(raggi, 0.010, passo * 8.0) * smoothstep(0.25, 0.75, ferite + 0.25 * rum(vec2(floor(an * 1.75), 5.0))) * step(0.02, ferite);
		vede = mix(vede, vec3(0.05, 0.02, 0.05), incrina);
		vede = mix(vec3(dot(vede, vec3(0.3, 0.6, 0.1))), vede, 1.25);
		c = clamp(vede, 0.0, 1.0) * 0.30;
		s.luce = max(vede, 0.0) * (0.40 + 0.12 * notte) + vec3(0.9, 1.0, 0.9) * 0.18 * pow(1.0 - taglio, 3.0);
		s.ruvida = 0.16;
		s.lucido = 0.35;
		s.met = 0.0;
	} else {
		// ------------------------------------------------ la stoffa viola: sul pannello le sette porte della città, ricamate in oro
		c = panno * (0.75 + 0.5 * o.media);
		float trama = sin(p.x * 1500.0) * sin(p.y * 1500.0);
		c *= 1.0 + 0.10 * trama * (1.0 - smoothstep(0.0006, 0.0014, passo));
		s.ruvida = 0.72;
		if (o.parte == 3 && p.z > 0.10 && p.y < 1.27) {
			float alto = (1.245 - p.y) / 0.128, i = floor(alto);
			vec2 u = vec2(p.x, (0.5 - fract(alto)) * 0.128);
			float a = arco(u + vec2(0.0, 0.006), 0.030 + 0.0025 * i, 0.044), b = arco(u + vec2(0.0, 0.006), 0.018 + 0.002 * i, 0.034);
			float d = min(abs(a), abs(b) + 0.0006);
			d = min(d, max(abs(u.y + 0.056), abs(u.x) - 0.050 - 0.004 * i));
			d = min(d, length(u - vec2(0.0, 0.052)) - 0.0035);
			float punti = 0.75 + 0.25 * sin((u.x + u.y) * 900.0) * vicino;
			float su = riga(d, 0.0032, passo) * step(i, 6.5) * smoothstep(0.10, 0.45, o.media + 0.35 - 0.05 * i) * punti;       // in basso il ricamo se ne va
			c = mix(c, oro * 0.95, su);
			h += 0.0012 * su * vicino;
			s.met = 0.45 * su;
			s.ruvida = mix(0.72, 0.40, su);
			s.luce = oro * su * 0.10 + ambra_viva * smoothstep(0.002, -0.006, b) * step(i, 6.5) * 0.10;
		}
		if (o.parte == 2) {                                                            // la fodera della veste: righe d'oro nella trama
			float su = riga((fract(p.y / 0.056) - 0.5) * 0.056, 0.0016, passo) * smoothstep(0.35, 0.60, o.media + 0.12);
			c = mix(c * 1.25, oro * 0.8, su * 0.75);
			s.met = 0.4 * su;
		}
		s.polvere = 0.25;
	}
	// di notte il gioco mette sulle figure una luce loro (`_luce_figure` in tenebra.gd): la roccia chiara e l'intonaco diventavano rosa. Si fanno più cupi, e quello che si
	// accende sono le finestre, gli occhi, lo specchio e il vetro
	if (m != 5 && m != 6) c *= mix(vec3(1.0), m == 2 || m == 7 || m == 11 || m == 9 ? vec3(0.50, 0.49, 0.52) : vec3(0.76, 0.68, 0.72), notte);
	s.c = c;
	s.h = h;
}
#define PELLE(O, S) pelle_re(O, S, NORMAL, VIEW, VERTEX, normalize(VIEW_MATRIX[1].xyz))
#include "res://shader/cotto_corpo.gdshaderinc"

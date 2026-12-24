shader_type spatial;
// La pelle di Yan, il Cuore della Fornace (tools/effetti/capo_yan.py, Mostri.CAVI): mattoni refrattari, cuoio bruciato, ferro coi colori del rinvenimento, ghisa,
// rame verde e rame vivo, legno, metallo fuso che si raffredda. Il corpo, il maglio e il mantice usano tutti questo file.
// La luce ha un ordine: prima la bocca del forno, poi gli occhi, il crogiolo e il lingotto, ultime le feritoie e le bocchette. Con le ferite si accendono le fughe fra i
// mattoni e i muri si crepano; quando gli resta un quinto della vita il drago che ha sul petto apre un occhio.
render_mode diffuse_burley;
#include "res://shader/cotto_comune.gdshaderinc"

uniform vec3 mattone : source_color = vec3(0.70, 0.31, 0.20);
uniform vec3 bruciato : source_color = vec3(0.34, 0.215, 0.145);         // il cuoio
uniform vec3 ferro : source_color = vec3(0.33, 0.335, 0.36);
uniform vec3 ghisa : source_color = vec3(0.17, 0.17, 0.185);
uniform vec3 rame : source_color = vec3(0.76, 0.42, 0.25);
uniform vec3 verderame : source_color = vec3(0.27, 0.68, 0.58);
uniform vec3 legno : source_color = vec3(0.42, 0.28, 0.19);

const float GIRO = 0.1591549;
const float CORSO = 0.0440;                                              // quanto è alto un corso di mattoni: lo stesso HB di capo_yan.py

// Il colore di una cosa rovente: 0 spenta, 0,5 arancio, 1 quasi bianca.
vec3 rovente(float t) {
	t = clamp(t, 0.0, 1.0);
	vec3 c = mix(vec3(0.10, 0.006, 0.002), vec3(0.62, 0.070, 0.008), smoothstep(0.02, 0.34, t));
	c = mix(c, vec3(1.05, 0.29, 0.026), smoothstep(0.30, 0.62, t));
	c = mix(c, vec3(1.32, 0.66, 0.135), smoothstep(0.58, 0.84, t));
	return mix(c, vec3(1.50, 1.10, 0.50), smoothstep(0.82, 1.0, t)) * smoothstep(0.0, 0.10, t);
}

// I colori che il ferro prende scaldandosi e poi tiene: grigio, paglia, porpora, viola, blu.
vec3 rinvenuto(vec3 base, float t) {
	vec3 c = mix(base, vec3(0.34, 0.235, 0.105), smoothstep(0.22, 0.40, t));
	c = mix(c, vec3(0.255, 0.085, 0.090), smoothstep(0.40, 0.54, t));
	c = mix(c, vec3(0.145, 0.070, 0.230), smoothstep(0.52, 0.66, t));
	return mix(c, vec3(0.045, 0.105, 0.300), smoothstep(0.66, 0.86, t));
}

// Il battito del cuore: due colpi e una pausa.
float battito_() {
	float t = fract(TIME * 0.52);
	return 0.82 + 0.24 * exp(-pow((t - 0.12) * 9.0, 2.0)) + 0.16 * exp(-pow((t - 0.36) * 9.0, 2.0));
}

// Mattoni: u = (posto attorno, corso). Rende i metri dalla fuga più vicina; `n` dice quale mattone è.
float corsi(vec2 u, float quanti, float lungo, out vec2 n) {
	n.y = floor(u.y);
	u.x += 0.5 * mod(n.y, 2.0);
	vec2 f = vec2(fract(u.x), u.y - n.y);
	n.x = mod(floor(u.x), quanti);
	vec2 o = min(f, 1.0 - f) * vec2(lungo, CORSO);
	return 0.012 - length(max(vec2(0.012) - o, 0.0));
}

// Il mezzo del mattone in cui cade un punto, lungo il giro (nelle unità di `corsi`).
float mezzo(float x, float corso) { float s = 0.5 * mod(corso, 2.0); return floor(x + s) + 0.5 - s; }

// Dove cade un punto su una canna: x = l'angolo attorno (giri), y = quanto in alto, z = quanto è lontano dall'asse. Gli stessi conti di `_assi`.
vec3 canna(vec3 p, vec3 da, vec3 su) {
	su = normalize(su);
	vec3 lato = normalize(cross(su, vec3(0.0, 0.0, 1.0))), av = cross(lato, su), o = p - da;
	return vec3(atan(dot(o, lato), dot(o, av)) * GIRO, dot(o, su), length(vec2(dot(o, lato), dot(o, av))));
}

// Le aperture piccole non sono scavate: un buco con pochi triangoli attorno viene a denti. Si disegnano qui, col bordo netto, lo spessore del ferro in alto e il fuoco
// che sale. Rendono i metri dal bordo, negativi dentro; `alto` = quanti metri sotto il bordo di sopra.
float feritoia(vec3 p, out float alto) {
	float f = abs(fract(atan(p.z + 0.090, p.y - 1.892) * GIRO * 7.0) - 0.5) * TAU / 7.0 * 0.1425;
	alto = p.x - 0.776;
	vec2 a = vec2(f - 0.0105, abs(p.x - 0.822) - 0.041);
	return length(max(a, 0.0)) + min(max(a.x, a.y), 0.0) - 0.005;
}
// Gli occhi e le prese d'aria della maschera; `piano` = metri dalla faccia dello sportello (che sta aperto di quindici gradi), `orlo` = metri dal suo contorno.
float sguardo(vec3 p, out float piano, out float orlo, out float alto) {
	vec2 k = vec2(p.x + 0.112, p.z - 0.100);
	float u = k.x * 0.9659258 + k.y * 0.2588190 - 0.112, w = k.y * 0.9659258 - k.x * 0.2588190, v = p.y - 2.205, au = abs(u);
	piano = w - (0.014 + 0.40 * (0.108 - au) - 0.10 * clamp(-v - 0.03, 0.0, 1.0));
	vec2 a = vec2(au / (1.0 - 0.22 * clamp(-v / 0.130, 0.0, 1.2)) - 0.046, abs(v) - 0.070);
	orlo = length(max(a, 0.0)) + min(max(a.x, a.y), 0.0) - 0.060;
	vec2 o = vec2(au - 0.049, v - 0.005);                                  // gli occhi: due mandorle storte
	o = vec2(o.x * 0.9563 + o.y * 0.2924, o.y * 0.9563 - o.x * 0.2924);
	float m = 1.0 - o.x * o.x / 0.00152, occhi = max(o.y - 0.0155 * m, -o.y - 0.0140 * m);
	float prese = 1.0;                                                     // sotto il naso cinque prese d'aria dritte, corte ai lati: una griglia, mai un sorriso
	for (int i = 0; i < 3; i++) {
		float x = float(i) * 0.0215, su = -0.0640 - 6.0 * x * x, giu = -0.1120 + 5.0 * x * x;
		prese = min(prese, length(vec2(au - x, max(max(v - su, giu - v) + 0.0044, 0.0))) - 0.0044);
	}
	alto = v > -0.040 ? 0.0155 * m - o.y : -0.0640 - 6.0 * au * au - v;
	return min(occhi, prese);
}

// Carboni ammucchiati: accesi nelle fessure (fino a +0,30), quasi tutti spenti in cima (fino a -0,42).
float carboni(vec3 p) {
	vec2 car = celle3(p + 0.85 * (vec3(rum3(p * 1.7), rum3(p * 1.7 + 7.0), rum3(p * 1.7 + 13.0)) - 0.5));
	return 0.30 * smoothstep(0.26, 0.0, car.x) - 0.42 * smoothstep(0.10, 0.62, car.y) * smoothstep(0.03, 0.26, car.x);
}

float caso(vec3 k) { return fract(sin(dot(k, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

// Una crepa nel muro: parte da una fuga e scende a fulmine, un gomito per corso, con un ramo a metà; con le ferite ne nascono altre e tutte si allungano. `u` come in `corsi`,
// `ne` = quante ce ne sono attorno. Rende i metri dentro la crepa (negativi fuori) e quanto è larga.
vec2 crepa(vec2 u, float quanti, float ne, float lungo, float seme) {
	const float ALTA = 9.0;
	float largo = quanti / ne, k = floor(u.x / largo), x = u.x - (k + 0.5) * largo;
	k = mod(k, ne) + seme;
	float v = u.y / ALTA + 0.43 * k, riga = floor(v), y = (v - riga) * ALTA, tira = smoothstep(0.0, 0.42, ferite - 0.05 - 0.50 * caso(vec3(k, riga, 1.7)));
	if (tira <= 0.0) { return vec2(-1.0, 0.0); }
	float cima = ALTA - 0.6 - 1.2 * caso(vec3(k, riga, 2.7)), giu = cima - (ALTA - 2.4) * tira, piega = (caso(vec3(k, riga, 3.7)) - 0.5) * 0.12 * largo;
	float j = floor(y), a = (caso(vec3(k, riga, 10.0 + j)) - 0.5) * 0.45 + (mod(j, 2.0) - 0.5) * 0.42, b = (caso(vec3(k, riga, 11.0 + j)) - 0.5) * 0.45 - (mod(j, 2.0) - 0.5) * 0.42;
	float grossa = 0.0020 + 0.0034 * tira * ferite, storta = (b - a + piega) * lungo / CORSO;
	float w = grossa * smoothstep(-0.2, 3.5, y - giu) * smoothstep(0.0, 0.7, cima - y) * (0.65 + 0.7 * caso(vec3(k, riga, 20.0 + j)));
	float d = abs(x - mix(a, b, y - j) - piega * (y - 4.5)) * lungo / sqrt(1.0 + storta * storta);
	// il ramo: esce da un gomito e se ne va dall'altra parte
	float g = floor(cima - 0.40 * (ALTA - 2.4) * tira), sotto = g - y, verso = mod(g, 2.0) < 0.5 ? 1.0 : -1.0;
	float da = (caso(vec3(k, riga, 10.0 + g)) - 0.5) * 0.45 + (mod(g, 2.0) - 0.5) * 0.42 + piega * (g - 4.5);
	float xr = da + verso * (0.46 * sotto + 0.13 * (abs(fract(sotto * 0.8 + 0.25) * 2.0 - 1.0) - 0.5)), dr = abs(x - xr) * lungo / 1.45;
	float wr = 0.75 * grossa * step(0.0, sotto) * smoothstep(2.7 * tira, 0.2, sotto) * step(0.35, tira);
	return wr - dr > w - d ? vec2(wr - dr, wr) : vec2(w - d, w);
}

// Scaglie: file che si coprono. x = rilievo (0…1), y = il taglio scuro fra l'una e l'altra.
vec2 scaglie(vec2 u) {
	float fila = floor(u.y);
	vec2 f = vec2(fract(u.x + 0.5 * mod(fila, 2.0)) - 0.5, u.y - fila);
	float d = length(vec2(f.x, max(0.0, 0.62 - f.y)));
	return vec2(clamp(1.0 - f.y * 0.6 - d * 0.5, 0.0, 1.0) * smoothstep(0.0, 0.16, f.y) * smoothstep(1.0, 0.86, f.y), smoothstep(0.40, 0.50, d));
}

// Una cucitura: d = metri dalla riga, l = metri lungo la riga.
float punti_cuciti(float d, float l, float passo) {
	return smoothstep(0.0032 + passo * 0.5, 0.0012, abs(d)) * smoothstep(0.18, 0.28, abs(fract(l / 0.021) - 0.5) + 0.02) * (1.0 - smoothstep(0.0022, 0.0055, passo));
}

// Il crogiolo sta sulla spalla destra: i suoi conti si fanno dall'altra parte, dov'è scolpito. x = quanto in su lungo il suo asse, y = quanto è lontano dall'asse, z = metri
// sopra il metallo.
vec3 crogiolo(vec3 p, out vec3 fuori_) {
	vec3 g = vec3(-p.x, p.yz), asse = vec3(0.5622, 0.8182, -0.1205);
	fuori_ = g - vec3(0.270, 1.968, -0.090);
	float su = dot(fuori_, asse);
	fuori_ -= asse * su;
	return vec3(su, length(fuori_), dot(g - vec3(0.533, 2.103, -0.122), vec3(0.0, 0.975, -0.222)));
}
bool nella_pozza(vec3 p) {
	vec3 r, k = crogiolo(p, r);
	return p.x < 0.0 && ((-p.x > 0.470 && p.y > 1.69) || (k.x > 0.050 && k.y < 0.116 && abs(k.z + 0.004) < 0.016));
}

void pelle_yan(Punto o, inout Pelle s) {
	vec3 p = o.p, c = vec3(0.2);
	vec3 qs = vec3(abs(p.x), p.yz);                                      // le due metà sono uguali
	int mat = o.mat, parte = o.parte;
	float h = 0.0, ruvida = 0.85, met = 0.0, consumo = smoothstep(0.40, 0.88, o.spigolo), cuore = battito_(), dietro = mix(1.9, 2.6, notte);
	vec3 luce = vec3(0.0);
	bool maglio = parte == 9;
	if (mat == 0 && parte == 6) { mat = 2; }                              // il palmo e le dita: un guanto di lame di ferro
	if (parte == 4 && qs.x > 0.86 && dot(o.n.yz, vec2(p.y - 1.892, p.z + 0.090)) < 0.0) { consumo = 0.0; }                         // dentro ai polsi il ferro non lo tocca nessuno
	// Dove due materie si toccano l'indice passa per quelli di mezzo, e fra il cuoio e il legno c'è il metallo fuso: un filo acceso. Vale solo dove cola davvero.
	if (mat == 5 && !(maglio ? p.y > 1.0 : (parte == 5 && p.y < 2.115) || (parte == 0 && p.y < 1.52) || (parte == 2 && nella_pozza(p)))) { mat = 3; }
	if (maglio && p.y > 1.1 && mat >= 3 && mat <= 5) {                    // sul lingotto il bordo col colletto si calcola, sennò viene a denti
		vec2 k = vec2(p.x, p.y - 1.280);
		k *= k;
		float quadro = sqrt(sqrt(dot(k, k)));
		if (quadro < 0.1015 || (mat != 4 && abs(p.z) > 0.2285)) { mat = 5; } else if (mat == 5) { mat = 3; }
	}
	s.nuda = 0.0;
	s.crepe = 0.0;
	s.polvere = 0.10;
	s.lucido = 0.35;
	// le aperture disegnate: `taglio` = metri dal bordo; `vale` = sono proprio lì; `alto` = quanto sotto il bordo di sopra
	float taglio = 1.0, vale = 0.0, alto = 1.0, contorno = 1.0, piano = 0.0, netto = 0.0006 + o.passo * 0.6;
	bool lamiera = false;
	if (parte == 4 && abs(qs.x - 0.822) < 0.066 && length(vec2(p.y - 1.892, p.z + 0.090)) > 0.128) {
		taglio = feritoia(qs, alto);
		vale = 1.0;
	} else if (parte == 5 && p.z > 0.05) {
		float d = sguardo(p, piano, contorno, alto);
		lamiera = contorno < 0.0 && piano > -0.034 && o.dentro < 0.5;
		if (lamiera) {
			taglio = max(d, piano - 0.007);                                     // sopra la fronte e il naso, che sporgono, il fuoco non c'è
			vale = 1.0;
			if (mat == 5) { mat = 2; }                                         // dove la barba tocca lo sportello, l'orlo lo dice il suo contorno
		} else {
			alto = 1.0;
			if (mat == 2 && contorno < 0.012 && piano > -0.040 && p.y < 2.105) { mat = 5; }
		}
	} else if (parte == 0 && p.y > 1.870 && p.y < 1.976) {                  // il collo della fornace, dentro il colletto di rame
		float d = (length(vec2(p.x / 0.136, (p.z + 0.045) / 0.112)) - 1.0) * 0.118;
		if (d < 0.018) { taglio = d - 0.004; vale = 1.0; }
	}
	float aperto = vale * smoothstep(netto, -netto, taglio);
	if (mat == 0) {
		// ------------------------------------------------ i mattoni
		vec2 n;
		vec2 u, spacca;
		float d, vicino_al_cuore = 0.0, nero = 0.0, cotto = 0.0;
		if (parte == 7) {
			float zc = mix(-0.105, -0.050, clamp((p.y - 0.124) / 0.589, 0.0, 1.0));
			u = vec2(atan(qs.x - 0.156, p.z - zc) * GIRO * 6.0, p.y / CORSO);
			d = corsi(u, 6.0, 0.128, n);
			spacca = crepa(u + vec2(1.1, 0.0), 6.0, 2.0, 0.128, p.x > 0.0 ? 3.0 : 7.0);
			vicino_al_cuore = 0.35 * smoothstep(0.24, 0.10, abs(p.y - 0.40));
			vec2 k = vec2(abs(qs.x - 0.156), p.y - 0.375), m = vec2(mezzo(u.x, n.y) / 6.0 * TAU, (n.y + 0.5) * CORSO - 0.375);     // attorno alla bocchetta sono più cotti, e il fumo li ha anneriti: di più sopra
			float s_ = length(max(vec2(k.x, k.y > 0.0 ? k.y * 0.50 : -k.y) - vec2(0.046, 0.050), 0.0)) + 0.024 * (o.media - 0.5);
			nero = 1.35 * exp(-s_ * s_ * 620.0) * step(0.0, p.z);
			s_ = length(max(vec2(abs(sin(m.x)) * 0.105, abs(m.y)) - vec2(0.046, 0.050), 0.0));
			cotto = exp(-s_ * s_ * 330.0) * step(0.0, cos(m.x));
		} else if (parte == 1) {
			vec3 a = canna(p, vec3(0.140, 1.800, -0.195), vec3(0.120, 0.906, -0.423)), b = canna(p, vec3(0.262, 1.800, -0.165), vec3(0.400, 0.850, -0.340));
			bool rotta = b.z < a.z;
			u = rotta ? vec2(b.x * 6.0, b.y / CORSO) : vec2(a.x * 7.0, a.y / CORSO);
			d = corsi(u, rotta ? 6.0 : 7.0, 0.091, n);
			spacca = crepa(u, rotta ? 6.0 : 7.0, 2.0, 0.091, rotta ? 11.0 : 15.0);
			n += rotta ? 31.0 : 11.0;
			vicino_al_cuore = rotta ? smoothstep(0.30, 0.52, b.y) : 0.0;
			cotto = rotta ? smoothstep(0.30, 0.52, (n.y - 30.5) * CORSO) : smoothstep(0.55, 0.95, (n.y - 10.5) * CORSO);
			nero = (rotta ? smoothstep(0.24, 0.50, b.y) : smoothstep(0.46, 0.98, a.y)) * 1.15;                                // e in cima ai camini
		} else {
			u = vec2(atan(p.x, p.z + 0.020) * GIRO * 16.0, (p.y - 1.40) / CORSO);
			d = corsi(u, 16.0, 0.125, n);
			spacca = crepa(u, 16.0, 5.0, 0.125, 21.0);
			vicino_al_cuore = 1.0 - smoothstep(0.0, 0.32, length(p - vec3(0.0, 1.60, 0.10)) - 0.16);
			nero = 0.75 * smoothstep(1.84, 1.97, p.y);
			float m = mezzo(u.x, n.y) / 16.0 * TAU, R = length(vec2(p.x, p.z + 0.020));
			cotto = 0.8 - 0.8 * smoothstep(0.0, 0.32, length(vec3(sin(m) * R, (n.y + 0.5) * CORSO - 0.20, cos(m) * R - 0.12)) - 0.16);
		}
		float a = fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453), b = fract(sin(dot(n, vec2(269.5, 183.3))) * 43758.5453);
		c = mattone * (0.62 + 0.52 * a) * (0.80 + 0.40 * o.media);
		c = mix(c, vec3(0.115, 0.050, 0.062), smoothstep(0.74, 0.80, b + 0.42 * cotto) * 0.82);                      // qualcuno è ferrigno, cotto troppo: tanti vicino al fuoco
		c = mix(c, vec3(0.56, 0.25, 0.115), smoothstep(0.17, 0.11, b + 0.10 * cotto) * 0.70);                         // qualcuno è più chiaro
		c *= 0.90 + 0.20 * o.fine;
		c = mix(c, c * 1.45 + 0.02, consumo * 0.7);
		float fuga = smoothstep(0.0075 + o.passo * 0.8, 0.0025, d) * 0.0085 / (0.0085 + o.passo * 0.9);
		float rifatta = smoothstep(0.52, 0.64, fbm3(o.q * 4.2 + 60.0)), vuota = smoothstep(0.52, 0.68, rum3(o.q * 9.0 + 80.0));                 // qui rifatta da poco, chiara; lì caduta, e resta il buio
		vec3 malta = mix(vec3(0.095, 0.074, 0.068), vec3(0.285, 0.220, 0.165), rifatta * (1.0 - cotto)) * (0.7 + 0.6 * o.fine) * (1.0 - 0.80 * vuota);
		c = mix(c, malta, fuga * mix(0.70, 0.95, max(rifatta, vuota)));
		h = 0.0058 * smoothstep(0.0, 0.0120, d) * mix(0.5, 1.0, o.vicino) + 0.0016 * o.media - 0.0026 * smoothstep(0.62, 0.98, rum3(o.q * 42.0)) * o.vicino - 0.0030 * vuota * fuga * o.vicino;
		ruvida = 0.88;
		nero = clamp(nero * (0.55 + 0.9 * o.media), 0.0, 0.88);
		c = mix(c, c * vec3(0.16, 0.15, 0.17), nero);
		// il fuoco che filtra dalle fughe: da sano quasi niente, sempre di più con le ferite
		float filtra = smoothstep(0.64, 0.84, fbm3(o.q * 3.4 + 5.0) + 0.15 * vicino_al_cuore + 0.17 * ferite);
		luce += rovente(0.05 * ferite + 0.30 * filtra * o.media + 0.44 * o.grande) * fuga * filtra * (0.62 + 0.16 * ferite) * cuore;
		luce += rovente(0.22) * smoothstep(0.62, 0.95, ferite + 0.3 * (a - 0.5)) * 0.30 * o.media;                       // in fondo alla vita arrossiscono anche loro
		if (ferite > 0.05) {                                                  // i colpi presi: il muro si crepa, e di là c'è il fuoco
			float q = o.passo * 0.75 + 0.0006, dentro_ = smoothstep(-q, q, spacca.x) * min(1.0, 2.2 * spacca.y / q);
			c *= 1.0 - 0.85 * smoothstep(-0.0050 - q, 0.0, spacca.x) * step(0.0001, spacca.y);
			h -= 0.0050 * dentro_ * o.vicino;
			luce += (rovente(0.42 + 0.14 * ferite + 45.0 * max(spacca.x, 0.0)) * 1.10 * dentro_ + rovente(0.30) * exp(min(spacca.x, 0.0) * 75.0) * 45.0 * spacca.y * 0.55) * cuore;
		}
		s.polvere = 0.20;
	} else if (mat == 1) {
		// ------------------------------------------------ il cuoio bruciato
		c = bruciato * (0.50 + 0.72 * o.media) * (0.88 + 0.24 * o.fine);
		float rughe = fbm3(o.q * vec3(26.0, 9.0, 26.0) + 3.0);
		c *= 0.74 + 0.48 * smoothstep(0.35, 0.65, rughe);
		c = mix(c, bruciato * vec3(1.65, 1.42, 1.18), consumo * 0.60);
		h = 0.0024 * rughe + 0.0010 * rum3(o.q * 120.0) * o.vicino;
		ruvida = 0.70;
		if (maglio && length(p.xz) < 0.044) {                                  // il cuoio girato attorno al manico
			float giro_ = fract((p.y * 150.0 + 2.0 * atan(p.x, p.z)) * GIRO);
			c *= mix(0.30, 1.15, smoothstep(0.04, 0.20, abs(giro_ - 0.5)));
		} else if (maglio && abs(p.y) < 0.27) { c *= vec3(1.75, 1.25, 1.0) * mix(0.42, 1.10, smoothstep(0.25, 0.80, o.pieghe)); }       // il cuoio del mantice: rosso, nero in fondo alle pieghe
		float bruc = 0.0;
		if (parte == 2) {                                                   // il grembiule sulle cosce: cuciture in alto, l'orlo mangiato che ancora si consuma
			bruc = smoothstep(0.98, 0.76, p.y + 0.20 * (o.media - 0.5));
			vec2 g = vec2(qs.x - 0.158, p.z + 0.046);
			float giro_ = atan(g.x, g.y) * 0.155;
			c = mix(c, vec3(0.36, 0.255, 0.145), max(punti_cuciti(p.y - 1.247, giro_, o.passo), punti_cuciti(p.y - 1.224, giro_, o.passo)) * 0.85);
		} else if (parte == 3) {
			bruc = smoothstep(1.17, 1.00, p.y + 0.14 * (o.media - 0.5));
			c = mix(c, vec3(0.36, 0.255, 0.145), punti_cuciti(abs(p.x) - 0.112 - 0.06 * (1.24 - p.y), p.y, o.passo) * step(p.y, 1.25) * 0.85);
		} else if (parte == 6) {
			float piega = abs(fract(degrees(atan(p.y - 1.262, 0.228 - p.z)) / 5.6) * 2.0 - 1.0);                        // il soffietto: nero in fondo alle pieghe
			c *= mix(0.45, 1.12, smoothstep(0.1, 0.8, piega));
			float dietro_ = smoothstep(0.34, 0.62, fbm3(p * 9.0 + vec3(0.0, -TIME * 0.14, 3.0)) + 0.10 * ferite);                 // e il cuoio, lì, è così sottile che si vede il fuoco che ha in pancia
			luce += rovente(0.16 + 0.34 * dietro_ + 0.06 * ferite) * smoothstep(0.10 + 0.30 * dietro_, 0.02, piega) * (0.40 + 0.26 * ferite) * cuore;
		}
		vec2 faville = celle3(o.q * 15.0);                                   // i buchi delle faville
		float foro = smoothstep(0.30, 0.46, faville.x) * step(0.72, faville.y);
		c = mix(c, vec3(0.022, 0.017, 0.016), max(bruc * 0.92, foro * 0.75));
		h -= 0.0020 * foro * o.vicino;
		ruvida = mix(ruvida, 0.95, bruc);
		float orlo_vivo = bruc * smoothstep(0.45, 0.80, o.spigolo) * smoothstep(0.48, 0.64, fbm3(o.q * 14.0 + vec3(0.0, -TIME * 0.10, 0.0)));
		luce += rovente(0.46) * orlo_vivo * (0.8 + 0.3 * sin(TIME * 2.3 + p.x * 40.0));
	} else if (mat == 2) {
		// ------------------------------------------------ il ferro battuto: nero, coi colori del rinvenimento soltanto dove prende calore
		float t = 0.10;
		if (parte == 4) { t = vale > 0.5 ? 0.98 - max(taglio, 0.0) / 0.040 : 0.62 - abs(qs.x - 0.585) / 0.17; }            // attorno alle feritoie, e al gomito
		else if (parte == 5) { t = vale > 0.5 ? 1.02 - max(taglio, 0.0) / 0.052 : 0.16; }                              // attorno agli occhi e alle prese d'aria
		else if (parte == 1) { t = (canna(p, vec3(-0.140, 1.800, -0.200), vec3(-0.150, 0.906, -0.423)).y - 0.24) / 0.50; }
		else if (parte == 2 && p.y > 1.7) { t = p.x < 0.0 ? 0.60 - abs(1.965 - p.y) * 5.0 : 0.12; }
		else if (parte == 2) { t = (0.86 - p.y) / 0.24; }
		else if (parte == 6) { t = 0.05 + 0.22 * smoothstep(1.090, 1.170, qs.x); }                                               // la punta delle dita, che tocca il fuoco, appena paglia
		t += 0.55 * (o.media - 0.5) + 0.40 * (o.grande - 0.5) + 0.06 * (o.fine - 0.5);
		vec2 botte = o.vicino > 0.02 ? celle3(o.q * 30.0) : vec2(0.3, 0.5);     // i colpi del martello
		c = rinvenuto(ferro * (0.62 + 0.55 * o.media), t);
		c *= 0.93 + 0.14 * botte.y * o.vicino;
		h = 0.0011 * smoothstep(0.0, 0.50, botte.x) * o.vicino + 0.0010 * o.media;
		c = mix(c, vec3(0.52, 0.52, 0.53), consumo * 0.60);
		c *= mix(0.40, 1.0, smoothstep(0.25, 0.85, o.pieghe));
		if (parte == 2 && p.y < 0.80) { c = mix(c, vec3(0.040, 0.034, 0.038), 0.85 * smoothstep(0.750, 0.736, p.y)); }                  // dentro al ginocchio è nero di fumo
		float ruggine = smoothstep(0.58, 0.72, fbm3(o.q * 7.0 + 40.0)) * (1.0 - consumo) * 0.60 * smoothstep(0.75, 0.35, t);
		c = mix(c, vec3(0.19, 0.075, 0.034), ruggine);
		if (parte == 2 && p.y > 2.15) { c = mix(c, vec3(0.62, 0.62, 0.63), 0.55 * smoothstep(0.35, 0.65, o.media)); }        // il piano dell'incudine: tirato a lucido dai colpi
		met = mix(0.55, 0.05, ruggine);
		ruvida = mix(0.42 + 0.14 * o.media + 0.16 * smoothstep(0.42, 0.60, t), 0.85, ruggine);
		s.lucido = 0.5;
		if (parte == 6) {                                                   // le lame, una sull'altra; sotto, il cuoio del palmo
			float l = fract((qs.x - 0.934) / 0.0205), dita = smoothstep(1.060, 1.085, qs.x), lontano_ = max(smoothstep(0.20, 0.60, o.passo / 0.0205), 0.55 * dita), cuoio_ = smoothstep(-0.20, -0.60, o.n.y);
			c *= mix(mix(0.24, 1.14, smoothstep(0.0, 0.40, l)), 0.84, max(lontano_, cuoio_));
			h += 0.0030 * smoothstep(0.0, 0.40, l) * smoothstep(1.0, 0.74, l) * (1.0 - cuoio_) * (1.0 - dita) * o.vicino;
			ruvida = mix(ruvida, 0.66, dita);
			met *= 1.0 - 0.5 * dita;
			c = mix(c, bruciato * (0.40 + 0.70 * o.media) * mix(0.30, 1.0, smoothstep(0.30, 0.92, o.pieghe)), cuoio_);
			met *= 1.0 - cuoio_;
			ruvida = mix(ruvida, 0.76, cuoio_);
		} else if (parte == 5 && lamiera) {                                  // l'orlo rialzato dello sportello
			float sopra_ = smoothstep(0.010, 0.004, piano), orlo_ = smoothstep(-0.0150 - netto, -0.0130, contorno) * smoothstep(0.0, -0.0040, contorno) * sopra_;
			c = mix(c, c * 1.30 + vec3(0.035), orlo_);
			c *= 1.0 - 0.60 * smoothstep(0.0030 + netto, 0.0, abs(contorno + 0.0155)) * sopra_;
			h += 0.0030 * orlo_ * o.vicino;
		}
	} else if (mat == 3) {
		// ------------------------------------------------ la ghisa: grana grossa, spigoli lustri
		c = ghisa * (0.62 + 0.66 * o.media) * (0.80 + 0.40 * o.fine);
		c = mix(c, vec3(0.30, 0.295, 0.30), consumo * 0.60);
		h = 0.0012 * rum3(o.q * 150.0) * o.vicino + 0.0016 * o.media;
		met = 0.30;
		ruvida = 0.56 + 0.16 * o.fine;
		if (parte == 0 && p.z > 0.12 && p.y > 1.44 && p.y < 1.74) {             // i denti e il labbro: scaldati da dietro, scuri davanti
			float caldo = 1.0 - smoothstep(0.010, 0.075, abs(p.y - 1.592) - 0.045);
			luce += rovente(0.32 + 0.22 * o.media) * (0.03 + 0.62 * (1.0 - o.pieghe)) * caldo * cuore * (0.8 + 0.8 * ferite);
		} else if (parte == 2 && p.x < 0.0 && p.y > 1.9) {                      // il crogiolo: arrossato vicino all'orlo
			vec3 r, k = crogiolo(p, r);
			float vampa = exp(-max(k.z, 0.0) * 16.0);
			if (dot(vec3(-o.n.x, o.n.yz), r) < 0.0 && k.y < 0.116) { luce += rovente(0.26 + 0.44 * vampa + 0.30 * (o.media - 0.5)) * (0.34 + 0.50 * vampa); }
			else { luce += rovente(0.30 + 0.16 * (o.media - 0.5)) * smoothstep(0.185, 0.268, k.x) * 0.42; }
		}
	} else if (mat == 4) {
		// ------------------------------------------------ il rame verde: scuro nelle pieghe, fiorito in luce, nudo e lucido dove si consuma
		float colata = smoothstep(0.52, 0.74, rum3(o.q * vec3(34.0, 4.5, 34.0)));
		c = mix(verderame * vec3(0.16, 0.30, 0.36), verderame * (0.62 + 0.56 * o.media), smoothstep(0.24, 0.80, o.pieghe + 0.30 * (o.media - 0.5)));
		c = mix(c, verderame * vec3(1.30, 1.10, 1.02), smoothstep(0.58, 0.82, o.media) * 0.40 + colata * 0.20);
		float bruno = smoothstep(0.565, 0.625, fbm3(o.q * 5.2 + 13.0) + 0.05 * (o.fine - 0.5)) * 0.88;                 // qui e là la patina è saltata: rame bruno (netto: mescolati fanno fango)
		c = mix(c, rame * vec3(0.44, 0.26, 0.20) * (0.75 + 0.5 * o.media), bruno);
		float vivo = clamp(smoothstep(0.34, 0.74, o.spigolo) * (0.45 + 1.0 * o.media), 0.0, 1.0);
		float minuto = 1.0 - smoothstep(0.0015, 0.0042, o.passo);                // da lontano spariscono: prima che un punto dello schermo copra un terzo di squama
		vec2 sc = vec2(0.0);
		if (maglio) {                                                         // le scaglie del drago sul maglio
			vec2 v = vec2(p.x, p.y - 1.280);
			vec3 k = (vec3(abs(p.x + 0.006), p.yz) - vec3(0.0, 1.434, 0.058)) / 1.30 - vec3(0.040, 0.020, 0.040);
			if (length(k / vec3(0.022, 0.0175, 0.028)) < 1.22) { c *= mix(0.12, 1.0, smoothstep(0.0011, 0.0026 + o.passo, abs(k.y + 0.0045 - 7.0 * k.z * k.z))); }
			else { sc = scaglie(vec2(p.z / 0.021, atan(v.x, v.y) * 0.135 / 0.019)) * smoothstep(0.172, 0.160, length(v)) * smoothstep(0.080, 0.090, length(v)); }
		} else if (parte == 0 && p.z > 0.05 && p.y < 1.93) {                   // quelle del muso sul petto
			vec3 w = abs(o.n);                                                    // disegnate dal verso in cui guarda la lamiera (davanti, da sopra, di fianco): da un verso solo, fra le corna e gli occhi si stiravano in righine
			float primo = max(w.x, max(w.y, w.z)), secondo = w.x + w.y + w.z - primo - min(w.x, min(w.y, w.z));
			vec2 sq = primo == w.z ? vec2(qs.x, -p.y) : (primo == w.y ? vec2(qs.x, p.z) : vec2(p.z, -p.y));
			sc = scaglie(sq / vec2(0.0195, 0.0165) + vec2(0.5, 0.0)) * smoothstep(0.02, 0.16, primo - secondo) * smoothstep(1.930, 1.900, p.y) * smoothstep(0.050, 0.080, p.z);
			sc *= smoothstep(0.075, 0.115, abs(p.y - 1.592)) * smoothstep(0.80, 0.55, o.spigolo);
			float occhio = length(vec2((qs.x - 0.130) / 0.066, (p.y - 1.834) / 0.046));
			sc *= smoothstep(0.95, 1.15, occhio);
			c = mix(c, c * vec3(0.62, 0.72, 0.78), smoothstep(1.35, 0.95, occhio) * 0.5);                             // la palpebra è più scura
			// l'occhio: una fessura chiusa nel sonno; il sinistro si apre quando la vita sta per finire, dell'altro si vede appena un filo
			vec2 e = vec2((qs.x - 0.130) / 0.054, (p.y - 1.826) / 0.027);
			float apre = smoothstep(0.765, 0.83, ferite) * step(0.0, p.x);
			float sotto = -0.50 + 0.50 * e.x * e.x, sopra = mix(sotto, 1.02 - 1.02 * e.x * e.x, apre);
			float bulbo = smoothstep(1.42, 1.26, length((qs - vec3(0.128, 1.836, 0.177)) / vec3(0.060, 0.041, 0.042)));             // la palpebra di sotto gli sta davanti
			float fine_ = o.passo / 0.027 + 0.05, chiuso = bulbo * smoothstep(0.16 + fine_, 0.04, abs(e.y - sotto)) * smoothstep(1.10, 0.95, abs(e.x));
			c *= 1.0 - 0.85 * chiuso;
			h -= 0.0030 * chiuso * o.vicino;
			float dentro_ = smoothstep(-fine_, fine_, e.y - sotto) * smoothstep(-fine_, fine_, sopra - e.y) * step(abs(e.x), 1.05) * step(0.01, apre) * bulbo;
			vec2 i = vec2(e.x + 0.05, (e.y - 0.20) * 0.5);
			float iride = length(i), raggi = rum(vec2(atan(i.y, i.x) * 9.0, iride * 4.0));
			vec3 oro = rovente(0.98 - 0.62 * smoothstep(0.08, 0.42, iride) + 0.30 * (raggi - 0.5)) * 1.9;
			oro = mix(oro, rovente(0.27 + 0.10 * raggi) * 0.8, smoothstep(0.40, 0.46, iride));
			oro *= smoothstep(-0.015 - 0.5 * fine_, 0.015 + 0.5 * fine_, abs(i.x) - 0.105 * (1.0 - i.y * i.y / 0.20));
			c = mix(c, vec3(0.01), dentro_);
			vivo *= 1.0 - dentro_;
			luce += oro * dentro_;
		} else if (parte == 1) {
			vec3 a = canna(p, vec3(0.140, 1.800, -0.195), vec3(0.120, 0.906, -0.423));                                  // i coppi dei tetti
			float tegole = 0.0, lato = p.x > 0.0 ? a.z : 0.0;
			float sotto_ = smoothstep(0.10, -0.30, dot(o.n, normalize(vec3(p.x > 0.0 ? 0.120 : -0.150, 0.906, -0.423))));
			if (p.x > 0.0 && a.y > 1.085) {
				vec2 v = vec2(sin(a.x * TAU), cos(a.x * TAU)) * a.z, r = vec2(v.x + v.y, v.y - v.x) * 0.7071;
				tegole = abs(fract((abs(r.x) > abs(r.y) ? r.y : r.x) / 0.0225) - 0.5) * 2.0;
			} else if (p.x < 0.0) {
				vec3 b = canna(p, vec3(-0.140, 1.800, -0.200), vec3(-0.150, 0.906, -0.423));
				tegole = mix(1.0, abs(fract(b.x * 18.0) - 0.5) * 2.0, smoothstep(2.0, 5.0, b.z * TAU / 18.0 / o.passo) * smoothstep(0.018, 0.036, b.z)) * step(0.72, b.y);     // in cima si stringono: lì sfrigolerebbero
				lato = b.z;
				sotto_ *= step(0.74, b.y);
			} else { sotto_ = 0.0; }
			c *= 1.0 - 0.62 * sotto_ * smoothstep(0.19, 0.05, lato);
			luce += rovente(0.47) * 0.42 * sotto_ * smoothstep(0.200, 0.045, lato) * (0.75 + 0.5 * o.media) * cuore;
			vivo *= (1.0 - sotto_) * 0.42;
			float si = (1.0 - smoothstep(0.0022, 0.0070, o.passo)) * step(0.001, tegole) * (1.0 - sotto_);
			h += 0.0052 * smoothstep(0.05, 0.75, tegole) * si;
			c *= 1.0 - 0.55 * smoothstep(0.34, 0.02, tegole) * si;
		}
		h += 0.0034 * sc.x * minuto * step(0.001, sc.x);
		c *= 1.0 - 0.50 * sc.y * minuto;
		c = mix(c, rame * (0.66 + 0.40 * o.media), vivo * 0.90);
		met = mix(0.10, 0.60, vivo * 0.85);
		ruvida = mix(0.70, 0.38, vivo);
		h += 0.0010 * o.media;
		s.lucido = 0.5;
	} else if (mat == 5) {
		// ------------------------------------------------ il metallo fuso: giallo dove nasce, poi arancio, poi si fa la crosta
		float t = 0.80;
		vec3 v = o.q * vec3(24.0, 9.0, 24.0) + vec3(0.0, TIME * 0.55, 0.0);     // scende
		if (parte == 5) {                                                     // la barba, a ciocche: bianca solo alla radice, poi gialla, arancio, rosso scuro in punta (ogni ciocca alla sua)
			v = o.q * vec3(62.0, 8.0, 62.0) + vec3(0.0, TIME * 0.45, 0.0);
			float giu = (2.090 - p.y) / max(0.172 - 1.25 * abs(p.x), 0.06) + 0.34 * (rum3(vec3(p.x * 95.0, p.y * 5.0, p.z * 60.0)) - 0.5);
			t = 0.94 - 0.27 * smoothstep(0.04, 0.24, giu) - 0.17 * smoothstep(0.24, 0.58, giu) - 0.42 * smoothstep(0.50, 0.98, giu) - 0.80 * (0.90 - o.pieghe);
		}
		else if (parte == 0) { t = 0.06 + 0.62 * smoothstep(1.375, 1.480, p.y); }
		else if (parte == 2) { t = 0.42 + 0.40 * smoothstep(1.790, 2.060, p.y); v = o.q * vec3(26.0, 7.0, 26.0) + vec3(0.0, TIME * 1.1, 0.0); }
		else if (maglio) {                                                    // il lingotto: rovente, con le scaglie nere che si staccano, e più freddo dove il ferro lo stringe
			v = o.q * 13.0 + vec3(0.0, TIME * 0.05, 0.0);
			vec2 f = abs(vec2(p.x, p.y - 1.280)) / 0.098;                       // le due facce che battono: calde in mezzo, già scure agli spigoli
			t = 0.60 + 0.08 * sin(TIME * 1.3) * o.media - 0.34 * smoothstep(0.050, 0.010, abs(abs(p.z) - 0.200)) - 0.30 * (1.0 - o.pieghe);
			t += smoothstep(0.236, 0.243, abs(p.z)) * (0.16 - 0.42 * smoothstep(0.25, 1.0, length(max(f - 0.25, 0.0)) / 0.80));
		}
		float flusso = fbm3(v), crosta = maglio ? smoothstep(0.47, 0.58, fbm3(o.q * 17.0 + 7.0) + 0.05 * (rum3(o.q * 70.0) - 0.5)) : smoothstep(0.46, 0.62, fbm3(v * 1.4 + 9.0)) * smoothstep(0.92, 0.40, t);
		t += 0.42 * (flusso - 0.5);
		t = mix(t, t * 0.42, crosta * 0.88);
		c = vec3(0.045, 0.034, 0.034);
		luce = rovente(t) * mix(0.85, 1.30, smoothstep(0.4, 1.0, t));
		h = 0.0040 * crosta + 0.0030 * flusso;
		ruvida = mix(0.42, 0.90, crosta);
	} else if (mat == 6) {
		// ------------------------------------------------ il rame vivo: tubi, cerchi, borchie; brunito, lucido solo dove si tocca
		c = mix(rame * vec3(0.22, 0.16, 0.18), rame * (0.30 + 0.46 * o.media), smoothstep(0.24, 0.82, o.pieghe)) * (0.86 + 0.28 * o.fine);
		c = mix(c, rame * vec3(0.34, 0.18, 0.28), smoothstep(0.50, 0.70, fbm3(o.q * 6.0 + 21.0)) * 0.65);               // macchie di calore
		float verde = smoothstep(0.66, 0.30, o.pieghe) * smoothstep(0.40, 0.60, o.media) * 0.75;
		c = mix(c, verderame * vec3(0.50, 0.64, 0.64), verde);
		c = mix(c, rame * vec3(1.20, 1.14, 1.02), consumo * (0.35 + 0.65 * o.media));
		met = mix(0.62, 0.10, verde);
		ruvida = mix(0.36 + 0.18 * o.media, 0.80, verde);
		h = 0.0010 * o.media;
		s.lucido = 0.5;
	} else if (mat == 7) {
		// ------------------------------------------------ la scoria
		float grumi = fbm3(o.q * 30.0 + 2.0);
		c = vec3(0.145, 0.120, 0.112) * (0.50 + 0.95 * grumi);
		h = 0.0070 * grumi;
		luce += rovente(0.42) * smoothstep(0.42, 0.28, grumi) * 1.1;
		ruvida = 0.9;
	} else if (mat == 9) {
		// ------------------------------------------------ il legno: vene lunghe, spigoli bruciacchiati
		float vena = rum3(o.q * vec3(70.0, 5.0, 70.0)), nodo = rum3(o.q * vec3(9.0, 2.2, 9.0) + 4.0);
		c = legno * vec3(1.35, 1.24, 1.05) * (0.66 + 0.50 * vena) * (0.74 + 0.52 * nodo);
		c = mix(c, vec3(0.030, 0.022, 0.020), consumo * smoothstep(0.42, 0.62, o.media) * 0.85);
		float asse = maglio ? abs(fract(p.x / 0.074 + 0.5) - 0.5) * 0.074 : 1.0;                                          // le assi del mantice
		c *= 1.0 - 0.7 * smoothstep(0.0040 + o.passo * 0.5, 0.0010, asse);
		h = 0.0016 * vena * o.vicino - 0.0030 * smoothstep(0.0045, 0.0010, asse) * o.vicino;
		ruvida = 0.72;
	}
	// ------------------------------------------------ quello che si vede dentro
	float sale = fbm3(p * vec3(15.0, 11.0, 15.0) + vec3(0.0, -TIME * 0.75, suo * 9.0)) - 0.5, spessore = smoothstep(0.0020, 0.0085, alto);
	vec3 fiamma;
	if (parte == 5) {                                                       // dietro lo sportello non c'è una faccia: c'è il fuoco
		float t = (vale > 0.5 ? (p.y > 2.165 ? 0.90 : 0.60) : 0.84 - 3.4 * max(p.z - 0.018, 0.0) + 0.55 * (fbm3(p * vec3(44.0, 9.0, 44.0) + vec3(0.0, -TIME * 1.2, 0.0)) - 0.5)) + 0.40 * sale + 0.05 * ferite;
		t += 0.10 * sin(TIME * 7.0 + p.y * 30.0) * sale;
		fiamma = rovente(t * mix(0.52, 1.0, spessore)) * mix(0.50, 0.95, smoothstep(0.4, 1.0, t));
	} else if (parte == 4) {                                                // le feritoie: brace in basso, il ferro arrossato in alto
		float t = vale > 0.5 ? 0.52 + 0.30 * smoothstep(0.0, 0.092, alto) + 0.50 * sale : 0.34 + 0.50 * sale + carboni(p * 30.0);
		fiamma = rovente(t * mix(0.50, 1.0, spessore) + 0.05 * ferite) * 0.72;
	} else if (parte == 0 && p.z > 0.03 && p.y > 1.470 && p.y < 1.745) {     // la bocca del forno: il cuore batte in fondo, fra i carboni
		float d = length(vec2(p.x / 0.205, (p.y - 1.592) / 0.125)), lingue = fbm3(p * vec3(34.0, 9.0, 34.0) + vec3(0.0, -TIME * 1.1, 0.0));
		float t = 0.96 - 0.40 * d * d - 0.60 * smoothstep(0.175, 0.300, p.z) + 0.34 * sale + 0.70 * (lingue - 0.5);
		t += 0.85 * carboni(p * vec3(30.0, 34.0, 30.0) + 0.35 * sale) * smoothstep(0.66, 0.48, lingue);
		fiamma = rovente(t * mix(0.88, 1.0, cuore) + 0.40 * (cuore - 0.95)) * mix(0.55, 1.05, smoothstep(0.4, 1.0, t));
	} else if (parte == 0 && p.z > 0.20) {                                  // le narici: brace in fondo, nere all'orlo
		fiamma = rovente(0.74 - 0.86 * length((qs.xy - vec2(0.068, 1.760)) / vec2(0.022, 0.020)) + 0.40 * sale) * 0.60;
	} else if (parte == 0 && (p.y < 1.47 || vale > 0.5)) {                  // il collo e il fondo: un letto di carboni
		fiamma = rovente(0.27 + 0.45 * sale + 0.80 * (o.media - 0.5) + carboni(p * 24.0) + 0.08 * ferite) * 0.62;
	} else if (parte == 0) {                                                // il posto dei mattoni che mancano
		fiamma = rovente(0.50 + 0.45 * sale + 0.10 * ferite + 0.85 * carboni(p * 27.0)) * 0.60;
	} else if (parte == 1) {                                                // le canne: chiaro in fondo, rosso scuro verso l'orlo
		float t = 0.62;
		if (p.x > 0.0) { vec3 b = canna(p, vec3(0.262, 1.800, -0.165), vec3(0.400, 0.850, -0.340)); if (b.z < 0.082) { t = 0.92 - 2.6 * (b.y - 0.330); } }
		else if (p.x < -0.42 && p.y > 2.2) { t = 0.36 - 6.0 * dot(p - vec3(-0.540, 2.340, -0.430), vec3(-0.540, 0.785, -0.300)); }
		fiamma = rovente(t + 0.70 * sale + 0.35 * (o.media - 0.5)) * 0.62;
	} else if (parte == 7 && p.y < 0.50) {                                  // le bocchette delle gambe: brace in basso, buio in alto, tre sbarre e una traversa
		float x = qs.x - 0.156, sbarra = min(abs(abs(x) - 0.026), abs(x)) - 0.0052;
		sbarra = min(sbarra, abs(p.y - 0.384) - 0.0052);
		fiamma = rovente(0.80 - 3.0 * (p.y - 0.300) + 0.60 * sale) * 0.70 * smoothstep(-0.001 - o.passo * 0.6, 0.001 + o.passo * 0.6, sbarra);
	} else {
		fiamma = rovente(0.33 + 0.55 * sale + carboni(p * 28.0) + 0.10 * ferite) * 0.58;
	}
	if (vale > 0.0) {
		c = mix(c * (parte == 0 ? 1.0 : smoothstep(0.0, 0.006, abs(taglio))), vec3(0.02), aperto);                         // il ferro attorno al buco è nero di fuliggine
		luce = mix(luce, fiamma * dietro, aperto);
		h *= 1.0 - aperto;
		met *= 1.0 - aperto;
	}
	if (o.dentro > 0.5) {
		if (vale > 0.5 && parte == 0) { fiamma *= smoothstep(0.0022 + netto, 0.0002, taglio); }                             // il buco finisce dove finisce, non dove finiscono i triangoli
		s.fuoco = fiamma;
	}
	vec2 lati = vec2(length(dFdx(o.p)), length(dFdy(o.p)));
	s.c = c;
	s.h = h * smoothstep(0.14, 0.42, min(lati.x, lati.y) / max(max(lati.x, lati.y), 0.000001));                // di taglio il rilievo si spegne: lasciava punti neri lungo i bordi
	s.ruvida = ruvida;
	s.met = met;
	s.luce = luce;
}

#define PELLE pelle_yan
#include "res://shader/cotto_corpo.gdshaderinc"

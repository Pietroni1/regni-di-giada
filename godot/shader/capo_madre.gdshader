shader_type spatial;
// La Madre delle Canne Cantanti (tools/effetti/gigante_madre.py): una tigre cava, intrecciata di bambù vivo e di canne vecchissime. Le strisce sono fessure: quello che ci si vede dentro (mat 8) non è una
// parete dipinta ma il vuoto, calcolato lungo lo sguardo: il buio, la nebbia verde che respira partendo dal nido, le lucciole, e in fondo le fessure dell'altro fianco. Girandole attorno si muove come una cosa vera.
// Seconda UV (giganti_canne.py): x = a che nodo siamo lungo la canna, o quanto si è lungo la foglia; y = il numero della canna più quanto si è girati attorno a lei.
// mat: 0 canna viva, 1 canna vecchia (parte 7: zanne e artigli), 2 radice lucidata, 3 corda, 4 bronzo, 5 foglia viva, 6 foglia secca, 7 gli occhi, 9 germoglio (1-2 guaine secche, 4-6 i cuccioli), 10 muschio,
// 11 il taglio di una canna, 12 legno votivo, 13 nastro rosso.
render_mode diffuse_burley, cull_disabled;

#include "res://shader/cotto_comune.gdshaderinc"

uniform float taglia = 2.6;                                         // quanto è ingrandita nel mondo: i rilievi sono in metri
uniform vec3 radice : source_color = vec3(0.36, 0.19, 0.11);
uniform vec3 miele : source_color = vec3(0.56, 0.35, 0.18);         // dove il tempo l'ha lucidata
uniform vec3 muschio : source_color = vec3(0.20, 0.27, 0.09);

const vec3 CUORE = vec3(0.0, 0.690, 0.700);                         // il nido
const vec3 OCCHIO = vec3(0.0829, 1.0060, 1.1339);                   // e gli occhi, come in gigante_madre._muso (specchiati)
const vec3 O_LUNGO = vec3(0.7900, 0.4588, -0.4067);
const vec3 O_ALTO = vec3(-0.4075, 0.8885, 0.2108);

float respiro(float lontano) {
	float onda = 0.5 + 0.5 * sin(TIME * 1.25 - lontano * 4.2);
	return mix(0.34, 1.0, onda * onda * (3.0 - 2.0 * onda)) * (1.0 + 0.9 * ferite + 0.35 * ferite * sin(TIME * 7.0 - lontano * 9.0));
}

// Il vuoto. `p`: dove lo sguardo entra; `v`: da che parte va (tutti e due nella posa ferma).
vec3 vuoto(vec3 p, vec3 v, float orlo) {
	vec3 verde = mix(vec3(0.030, 0.62, 0.20), vec3(0.34, 0.95, 0.24), 0.35 * ferite);
	if (p.y > 0.90 && p.z > 0.80 || p.z > 0.92) {                                                          // la testa: il lume sta dietro gli occhi, e la gola brucia piano
		vec3 a = vec3(0.0, 1.045, 1.000), b = vec3(0.0, 0.955, 1.140);
		float da = length(cross(a - p, v)), db = length(cross(b - p, v));
		return verde * (0.020 + 0.85 * exp(-da * da * 260.0) + 0.55 * exp(-db * db * 420.0)) * respiro(-0.2) + vec3(0.30, 0.36, 0.05) * exp(-da * da * 900.0) * 0.6;
	}
	// il punto più vicino fra lo sguardo e la linea che va dal nido alla coda
	vec3 da = CUORE - vec3(0.0, 0.0, 0.12), asse = vec3(0.0, 0.070, -1.0);
	float L = 1.02;
	asse = normalize(asse);
	vec3 w = p - da;
	float b = dot(v, asse), d = dot(v, w), e = dot(asse, w), den = max(1.0 - b * b, 0.02);
	float lungo = clamp((e - b * d) / den, 0.0, L), avanti = max(dot(da + asse * lungo - p, v), 0.0);
	float dista = length(p + v * avanti - da - asse * lungo), dal_nido = lungo;
	float nebbia = 0.65 + 0.7 * fbm3((p + v * avanti) * 7.0 + vec3(0.0, -TIME * 0.12, TIME * 0.09));
	float lume = exp(-dista * dista * 70.0) * mix(1.0, 0.22, smoothstep(0.05, 0.95, dal_nido)) * respiro(dal_nido) * nebbia;
	vec3 al_cuore = CUORE - p;
	float vicino_cuore = length(cross(al_cuore, v)), davanti = step(0.0, dot(al_cuore, v));
	vec3 c = vec3(0.0020, 0.0085, 0.0060) + verde * lume * lume * 0.50 + mix(verde, vec3(0.60, 0.90, 0.25), 0.55) * exp(-vicino_cuore * vicino_cuore * 90.0) * davanti * respiro(0.0) * 1.1;
	// l'altro fianco: dove lo sguardo esce dal cesto si vedono, in fondo, le sue fessure
	vec2 k = vec2(0.185, 0.235), o2 = vec2(p.x, p.y - 0.72) / k, v2 = v.xy / k;
	float aa = max(dot(v2, v2), 0.05), bb = dot(o2, v2), cc = dot(o2, o2) - 1.0, t = (-bb + sqrt(max(bb * bb - aa * cc, 0.0))) / aa;
	vec3 u = p + v * t;
	float dentro_tronco = step(abs(p.x), 0.24) * step(0.42, p.y) * step(-0.66, u.z) * step(u.z, 0.46);
	float fessura = smoothstep(0.30, 0.80, sin(u.z * 42.7 + 5.0 * u.y + 2.0 * sin(u.z * 9.0))) * smoothstep(0.95, 0.60, abs((u.y - 0.72) / 0.235)) * dentro_tronco;
	c += mix(vec3(0.30, 0.42, 0.24), vec3(0.020, 0.050, 0.095), notte) * fessura * smoothstep(0.02, 0.10, t) * 0.32;
	// le lucciole che ci vivono dentro
	for (int i = 0; i < 2; i++) {
		vec3 g = (p + v * (0.06 + 0.11 * float(i))) * 13.0 + vec3(0.0, TIME * 0.16, 7.0 * float(i)), casa = floor(g), f = fract(g) - 0.5 - 0.55 * (vec3(h31(casa), h31(casa + 3.0), h31(casa + 8.0)) - 0.5);
		float chi = h31(casa + 21.0);
		c += vec3(0.75, 1.0, 0.30) * step(0.80, chi) * smoothstep(0.11, 0.01, length(f)) * (0.5 + 0.5 * sin(TIME * (1.3 + 2.0 * chi) + chi * 40.0)) * 0.9;
	}
	return c + verde * smoothstep(0.55, 1.0, orlo) * 0.05 * respiro(0.4);
}

vec3 scegli(vec3 a, vec3 b, vec3 c, vec3 d, float x) {
	return x < 0.25 ? a : (x < 0.5 ? b : (x < 0.75 ? c : d));
}

// La pelle; rende la luce che passa attraverso (le foglie).
vec3 pelle_madre(Punto o, inout Pelle s, vec2 uv, bool davanti, vec3 sguardo) {
	vec3 c = s.c, q = o.q, p = o.p, attraverso = vec3(0.0);
	float h = 0.0, passo = o.passo, vicino = o.vicino, chi = floor(uv.y), gira = fract(uv.y), caso = fract(sin(chi * 12.9898) * 43758.5453), caso2 = fract(caso * 57.31);
	s.polvere = 0.0;
	s.nuda = 0.0;
	s.crepe = 0.0;
	s.met = 0.0;
	if (o.mat == 8 || o.dentro > 0.5) {
		s.luce = vuoto(p, sguardo, o.pieghe) * 1.5;
		s.c = vec3(0.012, 0.016, 0.012);
		s.ruvida = 1.0;
		s.lucido = 0.0;
		return attraverso;
	}
	if (o.mat == 0 || o.mat == 1) {
		float n = uv.x, dn = (fract(n + 0.5) - 0.5) * 0.12, l = passo * 1.2;                               // metri dal nodo più vicino (sopra: positivi)
		float riga = smoothstep(0.0022 + l, 0.0, abs(dn + 0.0015)) * 0.0040 / (0.0040 + l), collare = smoothstep(0.0100, 0.0040, abs(dn - 0.0045)), farina = smoothstep(0.034, 0.004, -dn) * step(dn, 0.0);
		float fibra = rum(vec2(gira * 46.0 + chi, n * 1.3)), fibra2 = rum(vec2(gira * 130.0 + chi, n * 2.0 + 9.0)), sole = clamp(0.5 + 0.5 * o.n.y, 0.0, 1.0);
		if (o.mat == 0) {
			c = scegli(vec3(0.060, 0.205, 0.026), vec3(0.115, 0.290, 0.030), vec3(0.036, 0.165, 0.052), vec3(0.200, 0.330, 0.036), caso);
			c = mix(c, vec3(0.300, 0.350, 0.050), 0.45 * sole * smoothstep(0.35, 0.75, o.grande + 0.2 * (caso2 - 0.5)));
			c *= 0.74 + 0.42 * smoothstep(0.0, 0.40, abs(fract(n) - 0.0)) * smoothstep(1.0, 0.62, fract(n)) + 0.12 * fibra;
			c = mix(c, vec3(0.42, 0.52, 0.36), farina * 0.50);                                             // la farina bianca sotto a ogni nodo
			c = mix(c, vec3(0.028, 0.040, 0.014), smoothstep(0.60, 0.72, fbm3(q * vec3(19.0) + chi)) * 0.55);          // le macchie scure
			s.ruvida = 0.40 + 0.18 * fibra + 0.25 * farina;
			s.lucido = 0.46;
		} else if (o.parte == 7) {                                                                         // zanne e artigli: canna stagionata, lucida come avorio
			c = mix(vec3(0.46, 0.27, 0.10), vec3(0.80, 0.66, 0.40), smoothstep(0.1, 1.5, n)) * (0.80 + 0.26 * fibra);
			s.ruvida = 0.34;
			s.lucido = 0.5;
			riga = 0.0; collare = 0.0;
		} else {
			c = scegli(vec3(0.520, 0.285, 0.070), vec3(0.420, 0.190, 0.045), vec3(0.560, 0.370, 0.130), vec3(0.200, 0.085, 0.032), caso);
			c *= 0.70 + 0.36 * o.media + 0.22 * fibra;
			c = mix(c, vec3(0.260, 0.235, 0.190), smoothstep(0.56, 0.72, fbm3(q * 6.0 + 13.0 + caso * 9.0)) * 0.60);     // dove la pioggia l'ha ingrigita
			c = mix(c, vec3(0.055, 0.028, 0.014), smoothstep(0.80, 0.93, fibra2) * 0.65 * vicino);                         // le crepe del secco, lungo la fibra
			s.ruvida = 0.52 + 0.22 * fibra;
			s.lucido = 0.36;
		}
		c = mix(c, c * 1.35 + 0.012, collare * 0.55);
		c *= 1.0 - 0.80 * riga;
		float muffa = smoothstep(0.60, 0.72, fbm3(q * 5.0 + 60.0) + 0.16 * (o.n.y - 0.4)) * smoothstep(0.80, 0.30, o.pieghe + 0.25 * (o.fine - 0.5));
		c = mix(c, muschio * (0.5 + 0.7 * o.fine), muffa * 0.75);
		h = 0.0032 * collare - 0.0026 * riga + 0.00035 * (fibra2 - 0.5) * vicino;
		s.crepe = 0.55;
		s.nuda = 0.0;
		if (!davanti) { c *= 0.10; s.lucido = 0.0; s.ruvida = 1.0; }
	} else if (o.mat == 2) {
		float vena = fbm3(q * vec3(34.0, 34.0, 7.0) + 0.8 * o.media), fine2 = rum3(q * vec3(120.0, 120.0, 22.0)), liscia = smoothstep(0.52, 0.96, o.pieghe + 0.16 * (o.media - 0.5));
		c = radice * (0.42 + 0.80 * vena) * (0.86 + 0.24 * fine2);
		c = mix(c, miele * (0.62 + 0.55 * vena), liscia * (0.42 + 0.35 * o.grande));                        // i dossi, lucidati dai secoli
		c = mix(c, vec3(0.030, 0.012, 0.008), smoothstep(0.66, 0.50, vena) * 0.35);
		c *= mix(vec3(0.30, 0.25, 0.26), vec3(1.0), smoothstep(0.10, 0.62, o.pieghe));
		c = mix(c, vec3(0.045, 0.034, 0.022), smoothstep(0.070, 0.0, p.y + 0.03 * (o.media - 0.5)) * 0.75);           // la terra sulle zampe
		h = 0.0016 * vena + 0.0006 * fine2 * vicino;
		s.ruvida = mix(0.66, 0.30, liscia);
		s.lucido = mix(0.30, 0.52, liscia);
		s.crepe = 0.8;
	} else if (o.mat == 3) {
		float torta = sin(uv.x * 330.0 + gira * 26.0), giri = sin(gira * 18.85);
		c = (o.parte == 1 ? vec3(0.420, 0.050, 0.028) : (o.parte == 2 ? vec3(0.160, 0.090, 0.050) : vec3(0.460, 0.270, 0.100))) * (0.66 + 0.40 * o.media) * (1.0 + 0.24 * torta * vicino) * (0.80 + 0.24 * giri);
		h = (0.0014 * torta + 0.0022 * giri) * vicino;
		s.ruvida = 0.90;
		s.lucido = 0.15;
	} else if (o.mat == 4) {
		float verderame = smoothstep(0.46, 0.66, fbm3(q * 16.0 + 5.0) + 0.35 * (1.0 - o.pieghe) - 0.25 * o.spigolo);
		c = mix(vec3(0.72, 0.44, 0.15) * (0.75 + 0.4 * o.media), vec3(0.10, 0.36, 0.28), verderame * 0.75);
		s.met = 0.85 * (1.0 - verderame);
		s.ruvida = mix(0.34, 0.85, verderame);
	} else if (o.mat == 5 || o.mat == 6) {
		float t = uv.x, m = abs(gira - 0.5) * 2.0, costa = smoothstep(0.10 + passo * 12.0, 0.0, m), nervi = sin(gira * 60.0) * vicino;
		if (o.mat == 5) {
			c = scegli(vec3(0.050, 0.205, 0.022), vec3(0.085, 0.290, 0.028), vec3(0.150, 0.340, 0.040), vec3(0.036, 0.160, 0.040), caso) * (0.72 + 0.50 * t);
			c = mix(c, vec3(0.42, 0.40, 0.08), smoothstep(0.80, 1.0, t + 0.10 * (caso2 - 0.5)) * 0.65);
			c = mix(c, vec3(0.26, 0.42, 0.12), costa * 0.6);
			attraverso = c * 0.9;
			s.ruvida = 0.48;
		} else {
			c = caso2 < 0.18 ? vec3(0.240, 0.250, 0.045) : scegli(vec3(0.600, 0.270, 0.045), vec3(0.400, 0.110, 0.022), vec3(0.660, 0.390, 0.105), vec3(0.300, 0.110, 0.035), caso);
			c *= 0.70 + 0.40 * o.media + 0.16 * sin(t * 9.0 + caso * 20.0);
			c = mix(c, vec3(0.085, 0.030, 0.012), smoothstep(0.62, 0.74, fbm3(vec3(t * 9.0, gira * 3.0, chi))) * 0.7);        // le macchie del secco
			c = mix(c, c * 0.45, smoothstep(0.78, 1.0, m) * 0.6);
			c = mix(c, c * 1.5 + 0.02, costa * 0.45);
			attraverso = c * 0.8;
			s.luce = vec3(0.10, 0.42, 0.07) * smoothstep(0.42, 0.0, t) * respiro(0.1) * smoothstep(0.35, 0.0, abs(p.x) - 0.10) * step(0.60, p.z) * 0.35;                       // alla radice le accende il nido
			s.ruvida = 0.66;
		}
		c *= 1.0 + 0.10 * nervi;
		h = 0.0008 * costa + 0.0003 * nervi + (gira - 0.5) * 0.014 * sin(TIME * (2.0 + 1.4 * caso) + chi * 1.7);          // tremano nel vento: basta la luce che ci gira sopra, il resto lo fanno le ossa (Canneto)
		s.lucido = 0.30;
		if (!davanti) c = mix(c, c * 0.8 + vec3(0.03, 0.035, 0.02), 0.6);
	} else if (o.mat == 7) {
		vec3 w = vec3(abs(p.x), p.y, p.z) - OCCHIO;
		vec2 e = vec2(dot(w, O_LUNGO), dot(w, O_ALTO)) / 0.0300;
		float r = length(e), pupilla = smoothstep(0.20, 0.13, length(vec2(e.x * 2.1, e.y * 0.82)) * 0.62), raggi = 0.75 + 0.25 * sin(atan(e.y, e.x) * 23.0 + 3.0 * o.media);
		vec3 iride = mix(vec3(1.00, 0.86, 0.22), vec3(0.24, 0.85, 0.16), smoothstep(0.15, 0.85, r)) * raggi * (1.0 - 0.75 * smoothstep(0.78, 1.0, r));
		c = vec3(0.02);
		s.luce = iride * (1.0 - pupilla) * mix(1.7, 2.7, notte) * (0.85 + 0.15 * respiro(0.0)) * (1.0 + 0.5 * ferite) + vec3(0.7, 0.8, 0.7) * smoothstep(0.17, 0.06, length(e - vec2(-0.24, 0.30))) * 0.8;
		s.ruvida = 0.08;
		s.lucido = 0.6;
	} else if (o.mat == 9) {
		if (o.parte >= 4) {                                                                                // i cuccioli: teneri, striati dalle guaine, e fanno un poco di luce
			float righe = smoothstep(0.35, 0.75, sin(atan(p.x + 0.02 * float(o.parte), p.y - 0.62) * 9.0 + p.z * 90.0 + 6.0 * o.media));
			c = mix(vec3(0.60, 0.66, 0.24), vec3(0.74, 0.70, 0.40), o.grande) * (0.80 + 0.30 * o.media);
			c = mix(c, vec3(0.16, 0.30, 0.05), righe * 0.65);
			s.luce = c * 0.55 * respiro(0.0);
			s.ruvida = 0.60;
		} else {                                                                                           // guaine: brune, a righe, con l'orlo di paglia
			float righe = rum(vec2(gira * 40.0, uv.x * 1.6 + chi)), scaglia = fract(uv.x);
			c = mix(vec3(0.240, 0.115, 0.045), vec3(0.420, 0.270, 0.105), righe) * (0.60 + 0.55 * o.media);
			c = mix(c, vec3(0.125, 0.048, 0.060), smoothstep(0.55, 0.75, fbm3(q * 14.0 + 3.0)) * 0.6);
			c = mix(c, vec3(0.170, 0.290, 0.050), smoothstep(0.65, 1.0, scaglia) * 0.55);
			c = mix(c, vec3(0.600, 0.440, 0.200), smoothstep(0.4, 1.0, o.spigolo) * 0.6);
			h = 0.0009 * righe * vicino;
			attraverso = c * 0.45;
			s.ruvida = 0.72;
		}
		s.lucido = 0.25;
	} else if (o.mat == 10) {
		float punte = rum3(q * 160.0), ciuffi = fbm3(q * 38.0);
		c = mix(muschio * 0.55, muschio * 1.35, smoothstep(0.25, 0.80, ciuffi)) * (0.70 + 0.55 * punte);
		c = mix(c, vec3(0.300, 0.300, 0.045), smoothstep(0.54, 0.70, fbm3(q * 9.0 + 23.0)) * 0.55);
		h = 0.0045 * ciuffi + 0.0016 * punte * vicino;
		s.ruvida = 0.97;
		s.lucido = 0.10;
	} else if (o.mat == 11) {
		float giu = uv.x;                                                                                  // 0 la buccia, 1 l'orlo di dentro, poi la parete, il fondo
		c = mix(vec3(0.50, 0.42, 0.20), vec3(0.78, 0.66, 0.38), smoothstep(0.0, 0.45, giu)) * (0.82 + 0.26 * rum(vec2(gira * 60.0, giu * 3.0)));
		c = mix(c, vec3(0.040, 0.030, 0.015), smoothstep(1.05, 2.0, giu));
		s.ruvida = 0.70;
		s.lucido = 0.22;
	} else if (o.mat == 12) {
		float vena = rum(vec2(p.x * 260.0 + 3.0 * o.media, p.y * 14.0));
		c = vec3(0.440, 0.215, 0.080) * (0.66 + 0.45 * vena) * (0.85 + 0.3 * o.media);
		s.ruvida = 0.74;
		h = 0.0004 * vena * vicino;
	} else {
		c = vec3(0.480, 0.024, 0.016) * (0.72 + 0.42 * o.media) * (0.90 + 0.14 * sin(p.y * 900.0) * vicino);
		s.ruvida = 0.80;
		attraverso = c * 0.6;
	}
	s.c = c;
	s.h = h * taglia;
	return attraverso;
}

// Lo sguardo portato nella posa ferma: le ossa lo piegano poco, basta l'orientamento della figura. (`dentro` è la variabile di cotto_corpo: il vuoto lo disegna la pelle, vedi capo_colosso.gdshader.)
#define PELLE(o, s) BACKLIGHT = pelle_madre(o, s, UV2, FRONT_FACING, normalize(transpose(mat3(MODEL_MATRIX)) * -(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)); dentro = 0.0
#include "res://shader/cotto_corpo.gdshaderinc"

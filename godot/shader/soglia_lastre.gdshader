shader_type spatial;
// Il pavimento della terrazza: lastre antiche in cerchi concentrici, consumate e umide di notte, e al centro l'intarsio —
// un loto di giada chiara fra le nuvole, disegnato con un filo che respira di luce. Tutto da codice, in metri dal centro
// (VERTEX.xz). Dove la pietra è bagnata riflette davvero la luna e l'anello: legge la stessa immagine capovolta del lago
// (per ciò che è lontano la direzione del riflesso è la stessa, anche se il piano sta mezzo metro più in alto).
render_mode fog_disabled;
#include "res://shader/soglia_comune.gdshaderinc"

uniform sampler2D riflesso : filter_linear, repeat_disable, hint_default_black;
uniform float specchio = 1.0;
uniform sampler2D onde : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 vivo : source_color = vec3(0.98, 0.72, 0.34);          // il filo dell'intarsio: oro, o il colore del regno
uniform float acceso = 1.0;
uniform float soffio_r = 0.0;                                        // raggio dell'onda di luce (metri; 0 = nessuna)
uniform vec3 soffio_col : source_color = vec3(1.0);
uniform vec3 lume = vec3(0.0);                                       // luce sotto chi è scelto: x, z, forza
varying vec3 pl;
varying vec3 rifl;

const float GIRI[5] = {2.42, 3.38, 4.48, 5.72, 7.2};

void vertex() { pl = VERTEX; }

// petalo a mandorla nel verso +y: centro a c, mezza lunghezza b, mezza larghezza a
float petalo(vec2 p, float c, float b, float a) {
	float r = (a * a + b * b) / (2.0 * a);
	return mandorla(p - vec2(0.0, c), r, r - a);
}

vec2 gira(vec2 p, float n, float sfasa) {
	float s = 6.2831853 / n;
	float a = atan(p.x, p.y) + sfasa;
	a = mod(a + s * 0.5, s) - s * 0.5;
	return length(p) * vec2(sin(a), cos(a));
}

void fragment() {
	vec2 p = pl.xz;
	float r = length(p), a = atan(p.x, -p.y);
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec2 radiale = p / max(r, 0.001), traverso = vec2(-radiale.y, radiale.x);
	float n1 = nb(p * 0.115 + 0.21), n2 = nb(p * 0.47 + 0.63), n3 = nb(p * 1.9 + 0.11), n4 = nb(p * 0.040 + 0.47);

	// ---------------------------------------------------------------- lastre
	float d = 9.0;            // metri dalla fuga più vicina
	vec2 verso = radiale;     // verso la fuga
	float h = 0.5, h2 = 0.5;
	vec2 dentro = vec2(0.0);  // posizione nella lastra, dal suo centro (metri)
	if (r > GIRI[0]) {
		int k = r < GIRI[1] ? 0 : (r < GIRI[2] ? 1 : (r < GIRI[3] ? 2 : 3));
		float r0 = GIRI[k], r1 = GIRI[k + 1], n = 15.0 + 6.0 * float(k);
		float x = (a / 6.2831853 + 0.5) * n + 0.37 * float(k);
		float i = floor(x);
		float ga = i + (s21(vec2(mod(i, n), float(k) + 2.0)) - 0.5) * 0.34;
		float gb = i + 1.0 + (s21(vec2(mod(i + 1.0, n), float(k) + 2.0)) - 0.5) * 0.34;
		if (x < ga) { gb = ga; i -= 1.0; ga = i + (s21(vec2(mod(i, n), float(k) + 2.0)) - 0.5) * 0.34; }
		else if (x > gb) { ga = gb; i += 1.0; gb = i + 1.0 + (s21(vec2(mod(i + 1.0, n), float(k) + 2.0)) - 0.5) * 0.34; }
		float arco = 6.2831853 * r / n;
		float da = (x - ga) * arco, db = (gb - x) * arco, dc = r - r0, dd = r1 - r;
		h = s21(vec2(mod(i, n) + 0.5, float(k) * 3.1 + 1.0));
		h2 = s21(vec2(mod(i, n) + 0.5, float(k) * 5.3 + 7.0));
		dentro = vec2((x - (ga + gb) * 0.5) * arco, r - (r0 + r1) * 0.5);
		d = min(min(da, db), min(dc, dd));
		verso = da == d ? -traverso : (db == d ? traverso : (dc == d ? -radiale : radiale));
		// angoli smangiati
		float spigolo = length(vec2(min(da, db), min(dc, dd)));
		d -= smoothstep(0.42, 0.0, spigolo) * smoothstep(0.52, 0.72, n2 * 0.6 + h2 * 0.4) * 0.14;
		d += (n3 - 0.5) * 0.012 + (n2 - 0.5) * 0.020;
	}
	float fuga = 1.0 - smoothstep(0.005, 0.013 + px * 0.5, d);
	float smusso = (1.0 - smoothstep(0.010, 0.050, d)) * (1.0 - fuga);
	// qualche lastra è spezzata
	float rotta = step(0.70, h2);
	float linea = abs(dentro.x * (h - 0.5) * 2.4 + dentro.y * 0.9 + (nb(dentro * 0.23 + h * 7.0) - 0.5) * 0.85);
	float crepa = rotta * (1.0 - smoothstep(0.003, 0.009 + px * 0.6, linea)) * step(GIRI[0], r);

	vec3 pietra = mix(vec3(0.058, 0.066, 0.098), vec3(0.138, 0.147, 0.190), h);
	pietra = mix(pietra, vec3(0.170, 0.142, 0.146), smoothstep(0.55, 0.95, h2) * 0.45);            // qualcuna più calda
	pietra *= 0.66 + 0.68 * (n2 * 0.55 + n3 * 0.45);
	pietra = mix(pietra, pietra * vec3(0.62, 0.68, 0.80), smoothstep(0.50, 0.68, n1));               // macchie d'umido
	float chiara = smoothstep(0.58, 0.80, n3 * 0.5 + n2 * 0.5);
	pietra += vec3(0.034, 0.038, 0.048) * chiara;
	pietra += vec3(0.05, 0.055, 0.07) * smusso * (0.4 + n3);                                         // spigoli consumati
	// muschio nelle fughe e lungo i bordi
	float mus = smoothstep(0.40, 0.66, n1 * 0.55 + n2 * 0.45 + 0.10 * smoothstep(5.0, 7.2, r)) * (1.0 - smoothstep(0.012, 0.085, d));
	vec3 muschio = mix(vec3(0.020, 0.048, 0.030), vec3(0.075, 0.140, 0.060), n3);
	pietra = mix(pietra, vec3(0.020, 0.022, 0.030), max(fuga, crepa) * 0.92);
	pietra = mix(pietra, muschio, mus * 0.85);

	// ---------------------------------------------------------------- intarsio
	float oro = 0.0, incavo = 0.0, liscio = 0.0;
	vec3 marmo = pietra;
	if (r < GIRI[0] + 0.02) {
		float vene = abs(nb(p * 0.33 + (vec2(n1, n2) - 0.5) * 0.35) - 0.5);
		vec3 scura = mix(vec3(0.010, 0.022, 0.040), vec3(0.024, 0.050, 0.072), n2) + vec3(0.030, 0.060, 0.070) * smoothstep(0.030, 0.0, vene);
		vec3 giada = mix(vec3(0.034, 0.128, 0.108), vec3(0.105, 0.250, 0.212), n2 * 0.6 + n3 * 0.4) - vec3(0.030, 0.045, 0.040) * smoothstep(0.035, 0.0, vene);
		vec3 luna = mix(vec3(0.150, 0.180, 0.225), vec3(0.265, 0.290, 0.325), n2) - vec3(0.05) * smoothstep(0.025, 0.0, vene);
		marmo = scura;
		liscio = 1.0;
		// loto: otto petali grandi, otto dietro, otto piccoli
		vec2 q1 = gira(p, 8.0, 0.0), q2 = gira(p, 8.0, 0.39269908), q3 = gira(p, 8.0, 0.39269908);
		float g1 = petalo(q1, 0.86, 0.52, 0.235), g2 = petalo(q2, 0.90, 0.50, 0.225), g3 = petalo(q3, 0.44, 0.28, 0.120), g4 = r - 0.185;
		float s1 = min(min(g1, g3), g4);
		marmo = mix(marmo, giada * 0.52, smoothstep(px, -px, g2));
		marmo = mix(marmo, giada * (0.82 + 0.30 * smoothstep(0.4, 1.35, r)), smoothstep(px, -px, g1));
		marmo = mix(marmo, luna, smoothstep(px, -px, g3));
		oro = max(oro, filo(g2, 0.0065, px) * step(0.0, s1));
		oro = max(oro, filo(g1, 0.0085, px) * step(0.0, min(g3, g4)));
		oro = max(oro, filo(g3, 0.0070, px) * step(0.0, g4));
		// nervature
		oro = max(oro, filo(q1.x, 0.0030, px) * smoothstep(0.76, 0.80, r) * smoothstep(1.24, 1.0, r) * 0.8 * step(0.0, g3));
		for (int i = -1; i <= 1; i += 2) {
			float ner = abs(q1.x) - 0.105 * sin(clamp((r - 0.62) / 0.62, 0.0, 1.0) * 3.14159);
			oro = max(oro, filo(ner, 0.0020, px) * step(g1, -0.02) * step(0.0, g3) * 0.55);
		}
		// cuore coi semi
		float seme = min(length(p), length(gira(p, 6.0, 0.0) - vec2(0.0, 0.105)));
		marmo = mix(marmo, vec3(0.42, 0.28, 0.10), smoothstep(px, -px, g4));
		oro = max(oro, filo(g4, 0.010, px));
		incavo = max(incavo, (1.0 - smoothstep(0.022, 0.022 + px, seme)));
		// cerchi
		oro = max(oro, max(filo(r - 1.445, 0.0090, px), filo(r - 1.405, 0.0030, px)));
		oro = max(oro, max(filo(r - 1.925, 0.0100, px), filo(r - 1.885, 0.0030, px)));
		// nuvole: dodici, con tre sbuffi e il ricciolo
		vec2 q = gira(p, 12.0, 0.2617994) - vec2(0.0, 1.655);
		float lato = sign(q.x);
		vec2 qa = vec2(abs(q.x), q.y);
		float c0 = length(q - vec2(0.0, 0.045)) - 0.105, c1 = length(qa - vec2(0.135, -0.030)) - 0.082, c2 = length(qa - vec2(0.245, -0.062)) - 0.050;
		float nuv = min(c0, min(c1, c2));
		nuv = max(nuv, -(q.y + 0.108));
		marmo = mix(marmo, luna * 0.80, smoothstep(px, -px, nuv) * step(1.46, r) * step(r, 1.88));
		oro = max(oro, filo(nuv, 0.0060, px));
		float ricciolo = abs(length(q - vec2(0.0, 0.045)) - 0.055);
		oro = max(oro, filo(ricciolo, 0.0035, px) * step(-0.06, q.y - q.x * 0.6));
		oro = max(oro, filo(abs(length(qa - vec2(0.135, -0.030)) - 0.042), 0.0030, px) * step(-0.05, q.y) * 0.9);
		// cornice: greca incisa fra 1,95 e 2,42
		if (r > 1.94) {
			marmo = pietra * 0.80;
			liscio = 0.35;
			float m = 26.0;
			vec2 g = vec2(fract((a / 6.2831853 + 0.5) * m) - 0.5, (r - 2.18) / 0.36);
			g.x *= 6.2831853 * 2.18 / m / 0.36;
			float s = min(seg(g, vec2(-0.73, -0.40), vec2(0.42, -0.40)), seg(g, vec2(0.42, -0.40), vec2(0.42, 0.26)));
			s = min(s, min(seg(g, vec2(0.42, 0.26), vec2(-0.16, 0.26)), seg(g, vec2(-0.16, 0.26), vec2(-0.16, -0.10))));
			s = min(s, min(seg(g, vec2(-0.44, -0.40), vec2(-0.44, 0.46)), seg(g, vec2(-0.44, 0.46), vec2(0.73, 0.46))));
			float gre = filo(s * 0.36, 0.011, px);
			incavo = max(incavo, gre);
			oro = max(oro, gre * 0.55);
			oro = max(oro, filo(r - 2.40, 0.0055, px));
			incavo = max(incavo, 1.0 - smoothstep(0.004, 0.010 + px, abs(r - 2.425)));
		}
		// il filo d'oro manca a tratti, la giada è graffiata: è antico
		float manca = smoothstep(0.60, 0.68, nb(p * 0.21 + 0.83) * 0.7 + n3 * 0.3);
		oro *= 1.0 - 0.85 * manca;
		marmo *= 0.80 + 0.32 * n3;
		marmo = mix(marmo, marmo * 0.55, smoothstep(0.018, 0.0, abs(nb(p * 0.72 + 0.37) - 0.52)) * 0.5);
	}
	vec3 c = marmo;
	c = mix(c, vec3(0.015, 0.018, 0.026), incavo * 0.7);
	c = mix(c, vec3(0.92, 0.66, 0.28), oro);

	// ---------------------------------------------------------------- umido e pozze
	float conca = nb(p * 0.063 + 0.37) * 0.62 + nb(p * 0.17 + 0.09) * 0.38;
	float pozza = smoothstep(0.585, 0.645, conca + (1.0 - smoothstep(0.0, 0.09, d)) * 0.035 - (h - 0.5) * 0.045 * step(GIRI[0], r));
	pozza *= 1.0 - mus * 0.8;
	float umido = clamp(0.38 + 0.62 * smoothstep(0.42, 0.56, conca), 0.0, 1.0);
	c *= mix(1.0, 0.58, umido * (1.0 - oro * 0.7)) * mix(1.0, 0.72, pozza * (1.0 - liscio));
	float ruvido = mix(mix(0.62, 0.34, umido), 0.045, pozza);
	ruvido = mix(ruvido, 0.16, liscio * (1.0 - pozza) * 0.85);
	ruvido = mix(ruvido, 0.85, max(max(fuga, mus), incavo) * (1.0 - pozza));

	// pendenza della superficie: ogni lastra è appena storta, gli orli sono tondi, la pietra è scalpellata
	vec2 g = (vec2(h, s21(vec2(h, 4.2))) - 0.5) * 0.030 * step(GIRI[0], r);
	g += verso * smusso * 0.34;
	vec2 m1 = texture(onde, p * 0.55).rg * 2.0 - 1.0, m2 = texture(onde, p * 2.1 + 0.3).rg * 2.0 - 1.0;
	g += (m1 * 0.10 + m2 * 0.13) * (1.0 - liscio * 0.86);
	g *= 1.0 - pozza * 0.965;
	g += (texture(onde, p * 0.21 + TIME * vec2(0.004, 0.003)).rg * 2.0 - 1.0) * 0.006 * pozza;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// il riflesso vero, più sfocato dove la pietra è più ruvida
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fr = 0.035 + 0.965 * pow(1.0 - nv, 5.0);
	float fuoco = 0.5 * PROJECTION_MATRIX[1][1];
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	uv += vec2(g.x * 0.55 * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, -g.y * 1.7) * fuoco;
	vec3 rf = vec3(0.0);
	if (specchio > 0.5) {
		float passo = mix(0.0015, 0.19, ruvido) * fuoco;
		// (i campioni erano sfalsati da un punto all'altro dello schermo: coi toni a gradini dello stile antico diventava una retinatura)
		float somma = 0.0;
		for (int k = -9; k <= 9; k++) {
			float fk = float(k) / 9.0;
			float peso = 1.0 - 0.8 * abs(fk);
			vec2 q = uv + vec2(sin(float(k) * 2.4) * passo * 0.16, fk * passo);
			rf += texture(riflesso, clamp(q, vec2(0.002), vec2(0.998))).rgb * peso;
			somma += peso;
		}
		rf /= somma;
	} else {
		rf = vec3(0.13, 0.20, 0.42);
	}
	float forza = mix(mix(0.05, 0.13, umido), 0.34, pozza);
	forza = mix(forza, 0.13, liscio);
	forza *= 1.0 - max(fuga, mus) * (1.0 - pozza) * 0.85;
	rifl = rf * min(fr * forza, 0.24);

	ALBEDO = c;
	ROUGHNESS = ruvido;
	SPECULAR = 0.4;
	METALLIC = oro * 0.55;
	float batte = exp(-al2((r - fract(TIME * 0.075) * 3.4) / 0.30));
	EMISSION = vivo * oro * (0.15 + 0.50 * batte) * acceso;
	// l'onda di luce quando la figura cambia
	if (soffio_r > 0.0) {
		float o = exp(-al2((r - soffio_r) / 0.34)) * (1.0 - smoothstep(1.5, 6.5, soffio_r));
		EMISSION += soffio_col * o * (0.10 + 0.9 * oro + 0.25 * liscio);
	}
	if (lume.z > 0.01) {
		float e = length(p - lume.xy);
		EMISSION += mix(vivo, vec3(1.0, 0.86, 0.66), 0.45) * lume.z * exp(-al2(e / 0.72)) * (0.05 + 0.20 * c.g + 0.30 * oro + 0.06 * n3);
	}
	AO = 1.0 - 0.6 * max(fuga, crepa);
}

void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0) * (LIGHT_IS_DIRECTIONAL ? 0.42 : 1.0);          // la luna è forte per disegnare le figure: qui meno
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	vec3 H = normalize(VIEW + LIGHT);
	float nh = max(dot(NORMAL, H), 0.0), lh = max(dot(LIGHT, H), 0.05);
	float a2 = max(pow(ROUGHNESS, 4.0), 0.0006);
	float q = nh * nh * (a2 - 1.0) + 1.0;
	float f = 0.04 + 0.96 * pow(1.0 - lh, 5.0);
	SPECULAR_LIGHT += min(a2 / (4.0 * q * q * lh * lh * (ROUGHNESS + 0.5)), 2.5) * f * nl * ATTENUATION * LIGHT_COLOR / PI * 0.5;
	// il riflesso della luna e dell'anello si spegne nell'ombra di chi gli sta davanti
	if (LIGHT_IS_DIRECTIONAL) { SPECULAR_LIGHT += rifl * mix(0.30, 1.0, ATTENUATION); }
}

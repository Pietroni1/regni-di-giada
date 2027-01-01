// Le sagome del posto dove si arriva, in fondo al velo del caricamento (velo.gdshader): monti lontani, e davanti, ai lati, ciò che
// distingue il posto. b = punto dello schermo in altezze: x dal centro, y dal basso. Le funzioni danno una distanza a occhio
// (negativa dentro). Posti: 1 villaggio, 2 bambù, 3 dune, 4 rovine, 5 portali sull'acqua, 6 pini e aurora, 7 spade, 8 arena, 9 ciliegi.

float vh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(vh(vec2(i, 1.7)), vh(vec2(i + 1.0, 1.7)), f); }
float vmonti(float x) { return vn(x) * 0.55 + vn(x * 2.3 + 5.0) * 0.27 + vn(x * 5.1 + 9.0) * 0.12 + vn(x * 11.0) * 0.06; }

float vscatola(vec2 p, vec2 c, vec2 m) { vec2 d = abs(p - c) - m; return max(d.x, d.y); }
vec2 vgira(vec2 p, float a) { float s = sin(a), k = cos(a); return vec2(k * p.x + s * p.y, -s * p.x + k * p.y); }

// falde concave e gronde all'insù; c = mezzo della gronda, m = mezza larghezza e altezza
float vtetto(vec2 p, vec2 c, vec2 m) {
	p -= c;
	float a = abs(p.x) / m.x;
	float gronda = 0.42 * m.y * a * a * a;
	return max(max(p.y - gronda - m.y * pow(max(1.0 - a, 0.0), 1.7) - m.y * 0.10, gronda - p.y), (a - 1.0) * m.x);
}

float vcasa(vec2 p, vec2 b, float s, inout float luci) {
	luci = min(luci, vscatola(p, b + vec2(-0.034, 0.034) * s, vec2(0.012, 0.011) * s));
	luci = min(luci, vscatola(p, b + vec2(0.034, 0.034) * s, vec2(0.012, 0.011) * s));
	return min(vscatola(p, b + vec2(0.0, 0.026) * s, vec2(0.074, 0.040) * s), vtetto(p, b + vec2(0.0, 0.056) * s, vec2(0.112, 0.056) * s));
}

float vpagoda(vec2 p, vec2 b, float s, inout float luci) {
	float d = vscatola(p, b + vec2(0.0, 0.43) * s, vec2(0.0035, 0.060) * s);
	for (int i = 0; i < 4; i++) {
		float k = float(i), w = s * (0.108 - 0.018 * k), y = b.y + s * 0.094 * k;
		d = min(d, min(vscatola(p, vec2(b.x, y + s * 0.036), vec2(w * 0.60, s * 0.046)), vtetto(p, vec2(b.x, y + s * 0.070), vec2(w, s * 0.036))));
		luci = min(luci, vscatola(p, vec2(b.x, y + s * 0.040), vec2(w * 0.20, s * 0.016)));
	}
	return d;
}

float vportale(vec2 p, vec2 b, float s) {
	p = (p - b) / s;
	float a = abs(p.x);
	float d = vscatola(vec2(a, p.y), vec2(0.070 - p.y * 0.05, 0.06), vec2(0.0075, 0.085));
	d = min(d, vscatola(p, vec2(0.0, 0.106), vec2(0.082, 0.0055)));
	d = min(d, vscatola(p, vec2(0.0, 0.125), vec2(0.006, 0.018)));
	return min(d, max(abs(p.y - 0.146 - 1.3 * a * a) - 0.0085, a - 0.112)) * s;
}

float vpino(vec2 p, vec2 b, float s) {
	p = (p - b) / s;
	float d = vscatola(p, vec2(0.0, 0.0), vec2(0.007, 0.035));
	for (int i = 0; i < 4; i++) {
		float k = float(i), y = p.y - 0.026 - 0.046 * k, w = 0.066 - 0.0125 * k;
		d = min(d, max(-y + 0.012 * abs(p.x) / w, (abs(p.x) / w + y / 0.078 - 1.0) * w * 0.7));
	}
	return d * s;
}

float vciliegio(vec2 p, vec2 b, float s, float seme) {
	p = (p - b) / s;
	float x = p.x - 0.020 * sin(p.y * 24.0 + seme * 5.0);
	float d = max(abs(x) - 0.0125 + 0.05 * p.y, max(-p.y - 0.04, p.y - 0.15));
	d = min(d, max(abs(x - (p.y - 0.075) * 0.75) - 0.0055, max(0.07 - p.y, p.y - 0.15)));
	d = min(d, max(abs(x + (p.y - 0.060) * 0.85) - 0.0055, max(0.055 - p.y, p.y - 0.14)));
	for (int i = 0; i < 6; i++) {                       // la chioma a nuvole
		float k = float(i);
		vec2 c = vec2((vh(vec2(k, seme)) - 0.5) * 0.19, 0.145 + 0.050 * vh(vec2(seme, k + 3.0)));
		float r = 0.036 + 0.022 * vh(vec2(k + 7.0, seme));
		float a = atan(p.y - c.y, p.x - c.x);
		d = min(d, length((p - c) * vec2(0.80, 1.15)) - r - 0.0032 * sin(a * 9.0 + k) - 0.0018 * sin(a * 17.0));
	}
	return d * s;
}

float vspada(vec2 p, vec2 b, float s, float a) {
	p = vgira(p - b, a) / s;                            // piantata di punta: l'elsa in alto
	float w = 0.0105 - 0.0035 * smoothstep(0.02, 0.16, p.y) * step(p.y, 0.16);
	float d = max(abs(p.x) - 0.0125, max(-p.y - 0.06, p.y - 0.175));
	d = min(d, max(abs(p.y - 0.178 - 0.10 * abs(p.x)) - 0.0055, abs(p.x) - 0.042));
	d = min(d, vscatola(p, vec2(0.0, 0.208), vec2(0.0052, 0.028)));
	return min(d, length(p - vec2(0.0, 0.242)) - w) * s;
}

float vcolonna(vec2 p, vec2 b, float s, float alta, float rotta) {
	p = (p - b) / s;
	float cima = alta + (rotta > 0.0 ? 0.016 * (vn(p.x * 190.0 + alta * 50.0) - 0.5) + p.x * rotta : 0.0);
	float d = max(abs(p.x) - 0.0170 + 0.018 * p.y, max(-p.y - 0.05, p.y - cima));
	d = min(d, vscatola(p, vec2(0.0, 0.004), vec2(0.0265, 0.013)));
	if (rotta <= 0.0) { d = min(d, min(vscatola(p, vec2(0.0, alta), vec2(0.0225, 0.0065)), vscatola(p, vec2(0.0, alta + 0.011), vec2(0.0275, 0.0060)))); }
	return d * s;
}

// quanto è coperto dalle sagome vicine; `luci` = distanza dalle finestre accese
float vvicine(vec2 b, int posto_, float px, inout float luci) {
	float lato = b.x < 0.0 ? 0.0 : 1.0;
	float ax = abs(b.x);
	vec2 p = vec2(ax, b.y);
	float suolo = 0.022 + 0.040 * smoothstep(0.35, 0.95, ax) + 0.010 * vn(b.x * 7.0) + 0.004 * vn(b.x * 31.0);
	float d = b.y - suolo;
	if (posto_ == 1) {
		if (lato > 0.5) {
			d = min(d, vpagoda(p, vec2(0.735, 0.050), 0.66, luci));
			d = min(d, vcasa(p, vec2(0.585, 0.040), 0.72, luci));
			d = min(d, vcasa(p, vec2(0.875, 0.050), 0.88, luci));
		} else {
			d = min(d, vcasa(p, vec2(0.800, 0.048), 1.05, luci));
			d = min(d, vcasa(p, vec2(0.640, 0.040), 0.80, luci));
			d = min(d, vportale(p, vec2(0.515, 0.036), 0.62));
		}
	} else if (posto_ == 2) {
		float cella = 0.031, i0 = floor(ax / cella);
		for (int k = -2; k <= 2; k++) {
			float i = i0 + float(k), h1 = vh(vec2(i, lato + 2.0)), h2 = vh(vec2(i, lato + 11.0)), h3 = vh(vec2(lato + 5.0, i));
			if (i * cella < 0.46 + 0.10 * h1 || h2 > 0.80) { continue; }
			float cx = (i + 0.2 + 0.6 * h1) * cella + (b.y - 0.1) * (b.y - 0.1) * (h3 - 0.62) * 0.26, alto = 0.34 + 0.42 * h2 * smoothstep(0.44, 0.85, i * cella);
			float nodo = fract(b.y / 0.062 + h3);
			float w = (0.0030 + 0.0036 * h3) * (1.0 + 0.32 * smoothstep(0.10, 0.02, abs(nodo - 0.5)));
			d = min(d, max(abs(ax - cx) - w, b.y - alto));
			for (int j = 0; j < 4; j++) {               // le foglie, a ciuffi dai nodi alti
				float q = float(j), verso = mod(q, 2.0) < 0.5 ? 1.0 : -1.0;
				vec2 f = vgira(vec2(ax - cx, b.y - alto + 0.05 + 0.055 * q), -verso * (0.45 + 0.5 * vh(vec2(i, q)))) * vec2(verso, 1.0);
				d = min(d, (length(vec2((f.x - 0.033) / 0.033, (f.y + 0.10 * f.x * f.x / 0.033) / 0.0056)) - 1.0) * 0.0050);
			}
		}
	} else if (posto_ == 3) {
		float c1 = b.x * 1.9 + 0.8, dune = 0.050 + 0.105 * pow(abs(sin(c1)), 1.7) * smoothstep(0.30, 0.85, ax) + 0.012 * sin(b.x * 9.0);
		d = min(d, (b.y - dune) * 0.8);
		vec2 q = (b - vec2(-0.680, 0.090)) / vec2(0.080, 0.150);
		float arco = max(abs(length(q) - 1.0 - 0.10 * vn(b.x * 60.0)) - 0.20 - 0.10 * step(q.x, 0.0), -q.y - 0.4) * 0.08;
		d = min(d, lato < 0.5 ? arco : max(ax - 0.770 - 0.024 * vn(b.y * 40.0), max(0.705 + 0.012 * vn(b.y * 33.0) - ax, b.y - 0.225 - 0.018 * vn(b.x * 70.0))));
	} else if (posto_ == 4) {
		if (lato > 0.5) {
			d = min(d, vcolonna(p, vec2(0.560, 0.040), 1.0, 0.130, 0.5));
			d = min(d, vcolonna(p, vec2(0.665, 0.044), 1.15, 0.235, 0.0));
			d = min(d, vcolonna(p, vec2(0.795, 0.046), 1.15, 0.235, 0.0));
			d = min(d, max(vscatola(p, vec2(0.722, 0.337), vec2(0.105, 0.013)), p.x - 0.79 - 0.03 * vn(b.y * 90.0)));
			d = min(d, vcolonna(p, vec2(0.880, 0.050), 1.25, 0.170, -0.6));
		} else {
			vec2 q = p - vec2(0.715, 0.190);
			d = min(d, vcolonna(p, vec2(0.625, 0.042), 1.1, 0.140, 0.0));
			d = min(d, vcolonna(p, vec2(0.805, 0.046), 1.1, 0.140, 0.0));
			d = min(d, max(max(abs(length(q) - 0.090) - 0.017, -q.y), (q.x - 0.028) * 0.8 + 0.022 * vn(b.y * 80.0) - 0.012));
			d = min(d, vcolonna(p, vec2(0.525, 0.038), 0.9, 0.075, 0.7));
			d = min(d, vcolonna(p, vec2(0.890, 0.050), 1.2, 0.250, 0.4));
		}
	} else if (posto_ == 5) {
		d = b.y - 0.012;
		d = min(d, vportale(p, vec2(lato > 0.5 ? 0.735 : 0.690, 0.030), 1.45));
		d = min(d, vportale(p, vec2(lato > 0.5 ? 0.560 : 0.545, 0.040), 0.62));
		d = min(d, (length((p - vec2(0.870, 0.010)) * vec2(0.42, 1.0)) - 0.052 - 0.008 * vn(b.x * 40.0)) * 0.8);
		if (lato > 0.5) { d = min(d, vciliegio(p, vec2(0.875, 0.060), 0.80, 3.0)); }
		else { d = min(d, vpagoda(p, vec2(0.862, 0.056), 0.42, luci)); }
	} else if (posto_ == 6) {
		for (int i = 0; i < 6; i++) {
			float k = float(i), h1 = vh(vec2(k, lato + 4.0));
			d = min(d, vpino(p, vec2(0.500 + 0.072 * k + 0.02 * h1, 0.036 + 0.004 * k), 0.62 + 0.24 * k * 0.5 + 0.55 * h1));
		}
		if (lato > 0.5) { d = min(d, vcasa(p, vec2(0.655, 0.046), 0.80, luci)); }
	} else if (posto_ == 7) {
		for (int i = 0; i < 5; i++) {
			float k = float(i), h1 = vh(vec2(k, lato + 8.0)), h2 = vh(vec2(lato + 1.0, k));
			d = min(d, vspada(p, vec2(0.510 + 0.088 * k + 0.02 * h2, 0.045), 0.62 + 0.75 * h1 + 0.10 * k, (h2 - 0.5) * 0.75));
		}
	} else if (posto_ == 8) {
		float muro = 0.105 + 0.030 * ax;
		d = min(d, max(b.y - muro, 0.50 - ax));
		float cella = 0.056, i = floor((ax - 0.50) / cella), cx = 0.50 + (i + 0.5) * cella;      // petali sul muro
		vec2 q = vec2(abs(ax - cx), b.y - muro + 0.004);
		if (ax > 0.50) { d = min(d, max(length(q + vec2(0.030, 0.0)) - 0.056, -q.y)); }
		for (int j = 0; j < 3; j++) {                   // stendardi a coda di rondine
			float x0 = 0.545 + 0.135 * float(j) + 0.02 * lato, onda = 0.006 * sin(b.y * 38.0 + x0 * 40.0 + TIME * 1.3) * smoothstep(0.36, 0.22, b.y);
			d = min(d, max(abs(ax - x0) - 0.0032, b.y - 0.375));
			float t = ax - x0 - 0.036 - onda;
			d = min(d, max(max(abs(t) - 0.030, b.y - 0.358), 0.208 + 0.030 * (1.0 - abs(t) / 0.030) - b.y));
		}
	} else if (posto_ == 9) {
		d = min(d, vciliegio(p, vec2(lato > 0.5 ? 0.790 : 0.760, 0.060), 1.62, 1.0 + lato * 4.0));
		d = min(d, vciliegio(p, vec2(lato > 0.5 ? 0.575 : 0.560, 0.045), 0.80, 2.0 + lato * 3.0));
		d = min(d, vciliegio(p, vec2(0.905, 0.062), 1.10, 6.0 + lato));
	}
	return d;
}

// mette le sagome sul cielo `c`; q = quanto si vedono (0-1)
vec3 sagome(vec3 c, vec2 b, int posto_, vec3 tinta_, float luna, float px, float q) {
	if (posto_ <= 0 || q <= 0.0) { return c; }
	float ax = abs(b.x);
	vec3 sotto = c;
	if (posto_ == 6) {                                   // l'aurora: cortine di luce che scendono dall'alto
		float x = b.x * 1.6 + 0.12 * sin(b.y * 5.0 + TIME * 0.11), piega = vn(x * 3.0 + TIME * 0.05) * 0.6 + vn(x * 9.0 - TIME * 0.07) * 0.4;
		float orlo = 0.46 + 0.16 * sin(b.x * 2.1 + 0.6) + 0.05 * sin(b.x * 6.0 + TIME * 0.2);
		float cortina = smoothstep(orlo - 0.02, orlo + 0.05, b.y) * exp(-max(b.y - orlo, 0.0) * 3.4) * (0.35 + 0.95 * piega * piega);
		sotto += mix(vec3(0.10, 0.46, 0.34), vec3(0.42, 0.10, 0.12), smoothstep(orlo, orlo + 0.42, b.y)) * cortina * 0.62;
	}
	float cresta = 0.085 + 0.235 * vmonti(b.x * 1.7 + float(posto_) * 3.7) * smoothstep(-0.10, 0.80, ax);
	if (posto_ == 3) { cresta = 0.10 + 0.06 * sin(b.x * 2.6 + 2.0) + 0.02 * sin(b.x * 7.0); }
	float m = smoothstep(px, -px, b.y - cresta);
	sotto += tinta_ * (0.13 + 0.10 * luna) * exp(-max(b.y - cresta, 0.0) * 7.5);             // il chiarore del posto_, dietro i monti
	vec3 lontano = mix(vec3(0.052, 0.020, 0.015), tinta_ * 0.100, 0.45) * (0.75 + 0.45 * luna);
	lontano = mix(lontano, tinta_ * 0.170 + vec3(0.050, 0.018, 0.011), smoothstep(cresta, cresta - 0.17, b.y));          // la foschia ai piedi dei monti
	sotto = mix(sotto, lontano, m * 0.94);
	float luci = 9.0;
	float d = vvicine(b, posto_, px, luci);
	vec3 vicino = mix(vec3(0.0110, 0.0065, 0.0060), tinta_ * 0.012, 0.3);
	vicino += (vec3(0.62, 0.26, 0.15) * 0.22 + tinta_ * 0.05) * smoothstep(-0.0034, -0.0002, d) * (0.35 + 0.65 * luna);      // il filo di luna sugli orli
	sotto = mix(sotto, vicino, smoothstep(px, -px, d));
	if (posto_ == 5 && b.y < 0.030) {                    // l'acqua: il chiarore della luna rotto dalle onde
		float o = vn(b.x * 22.0 + 40.0 * b.y) * vn(b.x * 61.0 - TIME * 0.5);
		sotto = mix(sotto, tinta_ * 0.08 + vec3(0.86, 0.34, 0.20) * smoothstep(0.35, 0.8, o) * 0.35 * smoothstep(0.75, 0.0, ax), smoothstep(0.030, 0.012, b.y));
	}
	sotto += vec3(1.0, 0.52, 0.16) * (smoothstep(px, -px, luci) * 0.80 + 0.11 * exp(-max(luci, 0.0) * 46.0) * step(luci, 0.5));
	return mix(c, sotto, q);
}

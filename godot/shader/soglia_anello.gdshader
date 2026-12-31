shader_type spatial;
// L'anello di luna: pietra azzurra scolpita a fasce attorno al centro (raggio interno 8,5 m). Dall'interno: cordone con un
// filo d'oro, fascia di giada a onde, fascia dei segni (le fasi della luna alternate a segni inventati che respirano di
// luce), modanatura coi chiodi. Vicino alla rottura le crepe sono saldate d'oro. La luce è calcolata qui (niente luci
// vere): così è uguale anche nel riflesso del lago.
// VERTEX è nelle coordinate dell'anello anche per i frammenti staccati: il disegno continua da un pezzo all'altro.
// COLOR: r = vicinanza alla rottura, g = 1 sulle facce spezzate.
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/soglia_comune.gdshaderinc"

uniform float respiro = 1.0;                                // quanta luce fanno i segni
uniform float varco : hint_range(0.0, 1.0) = 0.0;
uniform vec3 regno : source_color = vec3(0.4, 0.8, 1.0);
uniform float regno_forza = 0.0;
varying vec3 p;
varying vec3 np;
varying vec3 nw;
varying vec3 vw;
varying vec2 rotto;

void vertex() {
	p = VERTEX;
	np = NORMAL;
	nw = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vw = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rotto = COLOR.rg;
}

// un segno inventato: un'asta, due o tre traverse con l'uncino, un occhiello (q fra −1 e 1); torna la distanza dai tratti
float segno(vec2 q, float id) {
	float h = s21(vec2(id, 3.1)), k = s21(vec2(id, 8.7)), j = s21(vec2(id, 14.3));
	float x0 = (floor(h * 2.999) - 1.0) * 0.30;
	float d = seg(q, vec2(x0, -0.92), vec2(x0 + (j - 0.5) * 0.16, 0.90));
	float n = k > 0.45 ? 3.0 : 2.0;
	for (int i = 0; i < 3; i++) {
		if (float(i) >= n) { break; }
		float r = s21(vec2(id + float(i) * 2.7, 21.0)), g = s21(vec2(id + float(i) * 4.1, 33.0));
		float y = mix(-0.55, 0.66, (float(i) + 0.5) / n);
		vec2 a = vec2(max(x0 - 0.30 - 0.55 * r, -0.92), y - 0.05), b = vec2(min(x0 + 0.30 + 0.55 * g, 0.92), y + 0.10);
		d = min(d, seg(q, a, b));
		if (g > 0.45) { d = min(d, seg(q, b, b + vec2(-0.06, -0.34))); }
		else { d = min(d, seg(q, a, a + vec2(0.04, -0.30))); }
	}
	vec2 c = vec2(x0 > 0.0 ? -0.55 : 0.55, j > 0.5 ? -0.58 : 0.02);
	d = min(d, abs(length(q - c) - 0.20));
	return d;
}

void fragment() {
	vec3 n = normalize(np), N = normalize(nw), V = normalize(vw);
	float rho = length(p.xy) - 8.5;
	float ang = atan(p.y, p.x);
	float px = max(length(dFdx(p)), length(dFdy(p)));
	bool fronte = n.z > 0.30;
	vec2 u = fronte ? vec2(ang * 9.5, rho) : vec2(ang * 9.5, p.z + 5.0);
	float grana = nb(u * 0.43 + 0.2), macchia = nb(u * vec2(0.055, 0.12) + 0.6), fine = nb(u * 1.7);
	float bagnato = exp(-max(p.y + 7.15, 0.0) * 0.9);

	// pietra: ardesia azzurra con vene chiare e colature
	vec3 c = mix(vec3(0.135, 0.150, 0.205), vec3(0.350, 0.370, 0.440), smoothstep(0.28, 0.74, macchia * 0.55 + grana * 0.45));
	c *= 0.80 + 0.40 * fine;
	c = mix(c, vec3(0.055, 0.105, 0.085), smoothstep(0.52, 0.70, macchia + 0.16 * n.y) * 0.65);      // muschio e licheni
	float h = grana * 0.030 + fine * 0.010;
	vec3 luce = vec3(0.0);
	float ombra = 1.0, lucido = 0.12;
	vec3 vivo = mix(vec3(0.42, 0.88, 1.0), regno * 1.25 + 0.10, regno_forza * 0.80);                   // la luce dei segni

	if (fronte) {
		// solchi fra le fasce
		float solco = max(filo(rho - 0.275, 0.035, px), max(filo(rho - 0.68, 0.030, px), filo(rho - 1.655, 0.035, px)));
		ombra *= 1.0 - 0.72 * solco;
		// filo d'oro nel cordone interno
		float oro = filo(rho - 0.165, 0.022, px);
		c = mix(c, vec3(0.80, 0.52, 0.20), oro * 0.9);
		luce += vec3(1.0, 0.62, 0.24) * oro * 0.08;
		// fascia di giada: onde ad archi sovrapposti
		float g = smoothstep(0.30, 0.33, rho) * (1.0 - smoothstep(0.62, 0.65, rho));
		if (g > 0.0) {
			vec2 o = vec2(ang * 26.0, (rho - 0.31) / 0.34);
			float archi = 9.0;
			for (int k = 0; k < 2; k++) {
				vec2 w = vec2(fract(o.x + 0.5 * float(k)) - 0.5, o.y - 0.44 * float(k));
				float l = length(w * vec2(1.12, 1.0));
				if (w.y > -0.02) { archi = min(archi, min(abs(l - 0.52), min(abs(l - 0.34), abs(l - 0.16)))); }
			}
			float inciso = filo(archi * 0.34, 0.012, px);
			vec3 gc = mix(vec3(0.030, 0.185, 0.150), vec3(0.120, 0.420, 0.330), smoothstep(0.3, 0.75, macchia * 0.5 + fine * 0.5));
			c = mix(c, gc * (1.0 - 0.55 * inciso), g);
			luce += (vec3(0.004, 0.044, 0.034) + vec3(0.010, 0.080, 0.064) * inciso) * g * (0.75 + 0.5 * grana);
			lucido = mix(lucido, 0.75, g);
			h -= inciso * 0.02 * g;
		}
		// fascia dei segni
		float fs = smoothstep(0.72, 0.76, rho) * (1.0 - smoothstep(1.57, 1.61, rho));
		if (fs > 0.0) {
			float celle_n = 52.0;
			float x = (ang / 6.2831853 + 0.5) * celle_n;
			float id = floor(x);
			vec2 q = vec2((fract(x) - 0.5) * 6.2831853 / celle_n * 9.66, rho - 1.165);
			// la luce che gira: un'onda lenta lungo l'anello; attraversandolo si accendono tutti
			float onda = pow(0.5 + 0.5 * sin(TIME * 0.42 - id * 0.241), 3.0);
			float forza = respiro * (0.42 + 0.85 * onda + 0.12 * sin(TIME * 1.7 + id * 2.1)) + varco * 5.0;
			float dseg;
			float acceso = 0.0;
			if (mod(id, 2.0) < 0.5) {
				// una fase della luna: il cerchio inciso e la parte illuminata
				float fase = cos(id / celle_n * 12.5663706);
				float r = 0.285, l = length(q);
				dseg = abs(l - r);
				float dentro = 1.0 - smoothstep(r - 0.045 - px, r - 0.045, l);
				float taglio = q.x - fase * sqrt(max(r * r - q.y * q.y, 0.0));
				acceso = dentro * smoothstep(-px, px, taglio) * 0.62;
			} else {
				dseg = segno(q / vec2(0.31, 0.33), id) * 0.31;
			}
			float inciso = filo(dseg, 0.030, px);
			float vicino = exp(-max(dseg - 0.02, 0.0) * 13.0);
			c *= 1.0 - 0.45 * inciso * fs;
			h -= inciso * 0.03 * fs;
			luce += vivo * (max(inciso, acceso) * 0.46 + vicino * 0.045) * forza * fs;
			// puntini fra un segno e l'altro
			vec2 e = vec2((fract(x + 0.5) - 0.5) * 6.2831853 / celle_n * 9.66, abs(rho - 1.165) - 0.30);
			float punto = 1.0 - smoothstep(0.028, 0.028 + px, length(e));
			c = mix(c, vec3(0.70, 0.50, 0.24), punto * fs * 0.8);
		}
		// modanatura esterna: chiodi a cupola
		float m = smoothstep(1.72, 1.75, rho) * (1.0 - smoothstep(1.98, 2.01, rho));
		if (m > 0.0) {
			vec2 q = vec2((fract(ang / 6.2831853 * 168.0) - 0.5) * 6.2831853 / 168.0 * 10.35, rho - 1.86);
			float l = length(q) / 0.085;
			float cupola = sqrt(max(0.0, 1.0 - l * l));
			h += cupola * 0.05 * m;
			ombra *= 1.0 - 0.45 * m * smoothstep(1.7, 1.05, l) * step(1.0, l);
		}
	}
	// crepe saldate d'oro, sempre più fitte verso la rottura
	float crepa = abs(nb(u * 0.105 + 0.17) - 0.5) + abs(nb(u * 0.33) - 0.5) * 0.10;
	float saldo = filo(crepa * 3.2, 0.030 * rotto.r + 0.004, px * 0.6) * smoothstep(0.12, 0.65, rotto.r);
	c = mix(c, vec3(0.95, 0.62, 0.22), saldo);
	luce += vec3(1.0, 0.56, 0.18) * saldo * (0.26 + 0.14 * sin(TIME * 0.9 + u.x)) + vec3(1.0, 0.70, 0.35) * saldo * varco;
	// facce spezzate: pietra viva, con la luce che la teneva insieme che ancora filtra
	if (rotto.g > 0.5) {
		c = mix(vec3(0.20, 0.23, 0.34), vec3(0.34, 0.38, 0.50), grana);
		luce += mix(vivo, vec3(1.0, 0.6, 0.25), 0.35) * smoothstep(0.50, 0.75, fine * 0.5 + grana * 0.5) * 0.34;
	}

	vec3 NB = normalize((inverse(VIEW_MATRIX) * vec4(rilievo(normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz), VERTEX, h, 1.0), 0.0)).xyz);
	vec3 l = vec3(0.045, 0.064, 0.140) * (0.70 + 0.30 * NB.y);                                         // ambiente
	l += LUNA_COL * 1.9 * max(dot(NB, LUNA_VERSO), 0.0);
	vec3 centro = -vec3(cos(ang), sin(ang), 0.0);                                                      // spessore interno: lo sfiora la luna
	l += vec3(0.62, 0.86, 1.25) * max(dot(NB, centro), 0.0) * smoothstep(0.85, -0.55, p.z) * 0.95;
	l += vec3(0.27, 0.35, 0.60) * max(dot(NB, normalize(vec3(-0.62, 0.66, 0.42))), 0.0) * 0.62;       // cielo dal davanti
	l += vec3(0.30, 0.44, 0.80) * exp(-max(rho, 0.0) * 1.7) * 0.42;                                     // l'alone della luna gira attorno all'orlo interno
	l += vec3(1.0, 0.52, 0.20) * max(dot(NB, normalize(vec3(0.0, -0.30, 0.95))), 0.0) * exp(-(p.y + 7.15) * 0.17) * 0.34;      // i bracieri
	vec3 H = normalize(V + normalize(vec3(-0.45, 0.62, 0.64)));
	l += vec3(0.55, 0.72, 1.1) * pow(max(dot(NB, H), 0.0), 38.0) * lucido * 1.6;
	// l'acqua mossa manda sulla pietra una rete di luce
	float rete = nb(u * 0.21 + vec2(TIME * 0.010, 0.0)) + nb(u * 0.27 - vec2(0.0, TIME * 0.013));
	l += LUNA_COL * smoothstep(0.075, 0.0, abs(rete - 1.0)) * exp(-max(p.y + 7.15, 0.0) * 0.55) * 0.55;

	vec3 col = c * l * ombra * mix(1.0, 0.62, bagnato) + luce;
	col = mix(col, FOSCHIA * 1.1, 0.07 + 0.42 * exp(-max(p.y + 7.15, 0.0) * 0.62));
	ALBEDO = col;
}

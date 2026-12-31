shader_type spatial;
// Il cielo della soglia dei Regni: notte limpida con la luna enorme dentro l'anello, la via lattea, le nubi sottili
// orlate di luce e le catene di monti più lontane che affondano nella foschia. È una cupola che segue la visuale
// (soglia_luogo.gd) e la vede anche la visuale capovolta del riflesso.
// Coordinate: az = 0 verso l'anello (−Z), positivo a destra; el = altezza sull'orizzonte (radianti).
render_mode unshaded, cull_front, fog_disabled, depth_draw_never, shadows_disabled;
#include "res://shader/soglia_comune.gdshaderinc"

uniform vec3 luna_dir = vec3(0.0, 0.15, -0.9887);
uniform float luna_raggio = 0.2;
uniform float varco : hint_range(0.0, 1.0) = 0.0;         // la visuale attraversa l'anello: la luna si fa vicina
uniform vec3 regno : source_color = vec3(0.4, 0.6, 1.0);   // colore del regno scelto: vela la foschia bassa
uniform float regno_forza = 0.0;
varying vec3 dir;

void vertex() { dir = VERTEX; }

// ------------------------------------------------------------------ stelle
vec3 stelle(float az, float el, float px, float t) {
	vec3 s = vec3(0.0);
	for (int l = 0; l < 3; l++) {
		float passo = l == 0 ? 0.052 : (l == 1 ? 0.021 : 0.0108);
		vec2 g = vec2(az, el) / passo;
		vec2 i = floor(g);
		float h = s21(i + float(l) * 31.7);
		float c = step(l == 0 ? 0.72 : (l == 1 ? 0.62 : 0.55), h);
		if (c < 0.5) { continue; }
		vec2 o = vec2(s21(i + 5.1), s21(i + 9.2)) * 0.6 + 0.2;
		vec2 d = (fract(g) - o) * passo;
		d.x *= cos(el);
		float k = fract(h * 97.3);
		float r0 = (l == 0 ? 0.00125 : (l == 1 ? 0.00078 : 0.00050)) * (0.65 + 0.7 * k);
		float r = max(r0, px * 0.75);
		float e = exp(-dot(d, d) / (r * r)) * (r0 * r0) / (r * r);
		float forza = l == 0 ? 3.4 : (l == 1 ? 1.7 : 0.95);
		float trema = 0.72 + 0.28 * sin(t * (0.9 + 2.6 * k) + h * 60.0);
		if (l == 0) {
			// le più grandi hanno un alone e quattro raggi sottili
			e += exp(-length(d) / 0.0042) * 0.10;
			float raggi = exp(-abs(d.x) / max(0.00055, px * 0.6)) * exp(-abs(d.y) / 0.0050) + exp(-abs(d.y) / max(0.00055, px * 0.6)) * exp(-abs(d.x) / 0.0050);
			e += raggi * 0.22 * step(0.45, k);
		}
		vec3 tinta = 0.5 * mix(vec3(0.68, 0.82, 1.0), vec3(1.0, 0.86, 0.74), smoothstep(0.62, 0.95, fract(h * 41.7)));
		s += tinta * e * forza * trema;
	}
	return s;
}

// ------------------------------------------------------------------ luna
// crateri di una scala: altezza dell'orlo (r) e fondo (g)
vec2 crateri(vec2 p, float scala, float soglia) {
	vec2 g = p * scala, i = floor(g), f = fract(g);
	vec2 v = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 k = vec2(float(x), float(y));
		float h = s21(i + k + scala);
		if (h < soglia) { continue; }
		vec2 o = vec2(s21(i + k + 3.7), s21(i + k + 8.1)) * 0.7 + 0.15;
		float r = mix(0.10, 0.36, fract(h * 53.0) * fract(h * 53.0));
		vec2 d = k + o - f;
		float q = length(d) / r;
		float luce = dot(d / max(length(d), 0.001), vec2(0.55, -0.83));
		v.x += exp(-(q - 1.0) * (q - 1.0) * 26.0) * (0.45 + 0.55 * luce);
		v.y = max(v.y, 1.0 - smoothstep(0.72, 0.98, q));
	}
	return v;
}

// I mari: macchie tonde che si fondono, coi bordi mossi dal rumore (x, y, raggio, forza).
const vec4 MARI[10] = {vec4(-0.36, 0.40, 0.27, 1.0), vec4(0.02, 0.50, 0.15, 0.8), vec4(0.27, 0.33, 0.20, 1.0), vec4(0.50, 0.08, 0.17, 0.9),
		vec4(-0.58, 0.02, 0.25, 0.85), vec4(-0.24, -0.02, 0.18, 0.65), vec4(-0.36, -0.36, 0.19, 0.75), vec4(0.66, 0.36, 0.09, 0.9),
		vec4(0.16, -0.12, 0.13, 0.45), vec4(0.40, -0.46, 0.12, 0.45)};

vec3 luna(vec2 q, float t) {
	float r2 = dot(q, q);
	float z = sqrt(max(0.0, 1.0 - r2));
	vec2 p = q * (1.0 + 0.22 * (1.0 - z));                       // verso il bordo il disegno si stringe: è una sfera
	vec2 storto = vec2(nb(p * 0.23 + 0.31), nb(p * 0.23 + 0.77)) - 0.5;
	vec2 mosso = vec2(nb(p * 1.05 + 0.13), nb(p * 1.05 + 0.57)) - 0.5;
	vec2 pm = p + storto * 0.42 + mosso * 0.085;
	float mari = 0.0;
	for (int k = 0; k < 10; k++) {
		vec2 d = (pm - MARI[k].xy) / MARI[k].z;
		mari += MARI[k].w * exp(-dot(d, d) * 1.15);
	}
	float grana = nb(p * 0.9 + 0.2) * 0.55 + nb(p * 2.6 + 0.6) * 0.45;
	float velo = nb(p * 0.31 + 0.8);
	mari = smoothstep(0.26, 0.98, mari + (grana - 0.5) * 0.34);
	vec3 c = mix(vec3(0.74, 0.85, 1.0), vec3(1.0, 0.985, 0.94), smoothstep(0.28, 0.70, grana * 0.6 + velo * 0.4));
	c = mix(c, mix(vec3(0.17, 0.30, 0.66), vec3(0.34, 0.49, 0.84), velo), mari * 0.90);
	c *= 0.86 + 0.28 * grana;
	vec2 cr = crateri(p + storto * 0.05, 4.3, 0.62) * 0.8 + crateri(p + 2.0, 9.7, 0.55) * 0.6;
	c *= 1.0 + cr.x * 0.13 - cr.y * 0.07;
	// tre crateri giovani: un punto chiaro e una raggiera sfumata
	for (int k = 0; k < 3; k++) {
		vec2 o = k == 0 ? vec2(-0.02, -0.62) : (k == 1 ? vec2(0.70, -0.12) : vec2(-0.62, 0.42));
		float grande = k == 0 ? 1.0 : 0.5;
		vec2 d = p - o + mosso * 0.02;
		float l = length(d);
		vec2 giro = d / max(l, 0.001);
		float raggi = nb(giro * 0.34 + vec2(0.3 * float(k), 0.5)) * 0.7 + nb(giro * 0.9 + 0.2) * 0.3;
		c = mix(c, vec3(1.0, 1.0, 0.98), smoothstep(0.40, 0.74, raggi) * exp(-l * 3.4 / grande) * 0.50);
		c += vec3(1.0) * exp(-l * l / (0.0020 * grande * grande)) * 0.20;
	}
	// il volume: il bordo sfuma nell'azzurro
	c *= mix(vec3(0.36, 0.55, 0.96), vec3(1.0), smoothstep(0.0, 0.78, z));
	return c;
}

// ------------------------------------------------------------------ nubi
float nubi(vec2 u, float t) {
	vec2 st = vec2(nb(u * vec2(0.21, 0.30) + vec2(t * 0.0006, 0.2)), nb(u * vec2(0.19, 0.33) + 0.61)) - 0.5;
	float d = nb(u * vec2(0.115, 0.42) + st * 0.16 + vec2(t * 0.0011, 0.0));
	d = d * 0.68 + nb(u * vec2(0.36, 1.15) + st * 0.30 - vec2(t * 0.0016, 0.13)) * 0.32;
	return d;
}

// ------------------------------------------------------------------ monti lontani
// profilo di una catena di pinnacoli (torri di calcare coi fianchi ripidi e la cima tonda)
float torri(float az, float passo, float seme, float vuoto) {
	float x = az / passo + seme * 7.13, i = floor(x), h = 0.0;
	for (int k = -1; k <= 1; k++) {
		float c = i + float(k);
		float a = s21(vec2(c, seme)), b = s21(vec2(c, seme + 3.3)), w = mix(0.30, 0.70, s21(vec2(c, seme + 7.7)));
		float u = abs((x - c - 0.5 - (b - 0.5) * 0.7) / w);
		float torre = pow(max(0.0, 1.0 - pow(u, 2.6)), 0.55);
		float spalla = pow(max(0.0, 1.0 - pow(u * 0.62, 2.2)), 0.8) * 0.45;
		h = max(h, mix(vuoto, 1.0, a * a) * max(torre, spalla));
	}
	return h;
}

void fragment() {
	vec3 d = normalize(dir);
	float el = asin(clamp(d.y, -1.0, 1.0));
	float az = atan(d.x, -d.z);
	float px = max(length(vec2(dFdx(el), dFdy(el))), 0.0001);
	float t = TIME;
	float a = acos(clamp(dot(d, luna_dir), -1.0, 1.0));
	float grande = luna_raggio * (1.0 + 5.5 * varco * varco * varco);
	float su = max(el, 0.0);

	// il fondo: indaco in alto, azzurro e viola verso l'orizzonte
	vec3 c = mix(vec3(0.016, 0.029, 0.118), vec3(0.0052, 0.0092, 0.052), smoothstep(0.02, 0.42, su));
	c = mix(c, vec3(0.0022, 0.0032, 0.022), smoothstep(0.32, 1.05, su));
	c += vec3(0.046, 0.013, 0.074) * exp(-su * 5.0) * smoothstep(0.25, 1.0, abs(az)) * 0.75;        // viola ai lati
	c += vec3(0.012, 0.040, 0.100) * exp(-su * 7.5);                                               // chiarore basso

	// via lattea: attraversa il cielo di sbieco dietro l'anello
	vec2 via = vec2(az + 0.06, el - 0.52);
	float lungo = dot(via, vec2(0.80, 0.60)), lato = dot(via, vec2(-0.60, 0.80));
	float gr = nb(vec2(lungo * 0.42, lato * 0.75) + 0.12), gf = nb(vec2(lungo * 1.55, lato * 2.4) + 0.55);
	float fascia = exp(-al2((lato + (gr - 0.5) * 0.22) / 0.155));
	float polvere = smoothstep(0.40, 0.66, gf * 0.55 + gr * 0.45 + 0.16 * exp(-al2(lato / 0.045)));
	float lontano_luna = smoothstep(grande * 0.95, grande + 0.62, a);
	vec3 lattea = mix(vec3(0.16, 0.22, 0.58), vec3(0.52, 0.33, 0.66), smoothstep(0.35, 0.7, gr)) * fascia * (1.0 - 0.80 * polvere) * (0.35 + 0.95 * gf);
	c += lattea * 0.21 * (0.25 + 0.75 * lontano_luna) * smoothstep(0.02, 0.22, el);

	// stelle: più fitte nella via lattea, spente vicino alla luna e nella foschia
	float vis = smoothstep(0.03, 0.20, el) * lontano_luna;
	if (vis > 0.01) { c += stelle(az, el, px, t) * vis * (0.62 + 0.75 * fascia * (1.0 - polvere)); }

	// alone della luna: uno stretto e uno largo
	float fuori = max(a - grande, 0.0);
	vec3 alone = vec3(0.30, 0.52, 1.0) * (exp(-fuori * 17.0) * 0.21 + exp(-fuori * 5.2) * 0.105) + vec3(0.36, 0.20, 0.62) * exp(-fuori * 2.4) * 0.040;
	c += alone * (1.0 + 2.0 * varco);

	// la luna
	vec3 ld = luna_dir;
	vec3 de = normalize(cross(ld, vec3(0.0, 1.0, 0.0))), al = cross(de, ld);
	vec2 q = vec2(dot(d, de), dot(d, al)) / sin(min(grande, 1.45));
	float r = length(q);
	float disco = (1.0 - smoothstep(1.0 - px * 1.5 / grande, 1.0 + px * 1.0 / grande, r)) * step(0.0, dot(d, ld));
	vec3 lc = vec3(0.0);
	if (disco > 0.0) { lc = luna(q, t) * mix(0.74, 1.6, varco); }
	c = mix(c, lc, disco);

	// nubi sottili: davanti alla luna diventano veli scuri con l'orlo acceso
	vec2 u = vec2(az * 2.0, el * 4.2);
	float quota = smoothstep(0.015, 0.09, el) * (1.0 - smoothstep(0.30, 0.62, el));
	float dn = nubi(u, t);
	vec2 vl = normalize(vec2(-az, asin(ld.y) - el) + 0.0001) * vec2(2.0, 4.2) * 0.030;
	float dl = nubi(u + vl, t);
	float corpo = smoothstep(0.505, 0.70, dn) * quota;
	float orlo = clamp((dn - dl) * 5.0 + 0.12, 0.0, 1.0);
	float vicino = exp(-max(a - luna_raggio * 0.6, 0.0) * 3.2);
	vec3 nc = mix(vec3(0.014, 0.020, 0.078), vec3(0.046, 0.038, 0.128), smoothstep(0.4, 0.8, dn));
	nc += vec3(0.26, 0.31, 0.52) * orlo * (0.07 + 0.85 * vicino) + vec3(0.30, 0.13, 0.30) * vicino * 0.16;
	nc = mix(nc, vec3(0.105, 0.155, 0.345) + vec3(0.30, 0.38, 0.52) * orlo * 0.55, disco);
	c = mix(c, nc, corpo * mix(0.62, 0.44, disco) * (1.0 - 0.9 * varco));

	// tre catene di monti, una più scura dell'altra, bassi al centro perché la luna resti libera
	float lati = smoothstep(0.10, 0.62, abs(az));
	vec3 fumo = mix(FOSCHIA * 1.05, regno * 0.20, regno_forza * 0.30);
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float passo = k == 0 ? 0.085 : (k == 1 ? 0.125 : 0.19);
		float alta = k == 0 ? mix(0.050, 0.115, lati) : (k == 1 ? mix(0.030, 0.150, lati) : mix(0.010, 0.165, lati));
		float pr = torri(az, passo, 2.0 + fk * 5.0, 0.22) * alta;
		pr += (nb(vec2(az * 1.9 + fk * 0.3, 0.37)) - 0.5) * 0.022 + (nb(vec2(az * 9.0 + fk, 0.71)) - 0.5) * 0.0055;
		float m = smoothstep(-px * 0.8, px * 0.8, pr - el);
		vec3 mc = k == 0 ? vec3(0.036, 0.060, 0.165) : (k == 1 ? vec3(0.019, 0.032, 0.102) : vec3(0.0085, 0.015, 0.056));
		// orlo di luce dalla parte della luna, e venature verticali appena accennate
		float filo_luce = exp(-max(pr - el, 0.0) / 0.0055) * exp(-abs(az) * 1.6);
		mc += vec3(0.13, 0.21, 0.42) * filo_luce * (0.50 - 0.10 * fk);
		mc *= 0.88 + 0.24 * nb(vec2(az * 6.0, el * 1.6 + fk * 0.3));
		// la foschia ai piedi
		float base = smoothstep(0.0, 0.62, el / max(alta, 0.02));
		mc = mix(fumo * (1.12 - 0.16 * fk), mc, base * 0.92);
		c = mix(c, mc, m);
	}
	// banco di foschia sull'orizzonte: qui il cielo si fonde col lago
	float banco = exp(-pow(max(el, 0.0) / 0.030, 1.3));
	float sfila = 0.75 + 0.5 * nb(vec2(az * 0.8 + t * 0.0014, el * 2.2));
	c = mix(c, fumo * 1.25 + vec3(0.052, 0.082, 0.150) * exp(-abs(az) * 3.6), clamp(banco * sfila, 0.0, 0.92) * (1.0 - varco));

	// il varco: la luce della luna riempie tutto
	c = mix(c, LUCE_VARCO * 1.3, sommerge(d));
	ALBEDO = c;
}

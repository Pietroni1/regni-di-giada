shader_type spatial;
// I lunghi stendardi della terrazza: stoffa damascata che ondeggia alla brezza del lago, orlo ricamato, coda di rondine e,
// nel tondo, il segno del regno scelto: fiamma (1 Fenice), artiglio (2 Tigre), onda (3 Drago); 0 = la falce di luna.
// UV: x 0-1 in larghezza, y 0 in alto - 1 in basso. `lati` = larghezza / lunghezza.
render_mode cull_disabled, fog_disabled, diffuse_lambert_wrap;
#include "res://shader/soglia_comune.gdshaderinc"
uniform vec3 stoffa : source_color = vec3(0.060, 0.085, 0.190);
uniform vec3 filo_col : source_color = vec3(0.80, 0.62, 0.34);
uniform float segno = 0.0;
uniform float segno_forza = 1.0;        // il segno svanisce e riappare quando cambia il regno
uniform float vento = 1.0;
uniform float lati = 0.22;

void vertex() {
	float t = TIME, y = UV.y;
	float fase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.4;
	float a = y * y * vento;
	float o = sin(t * 1.7 + fase - y * 6.5) * 0.10 + sin(t * 2.9 + fase * 1.7 - y * 11.0 + UV.x * 2.0) * 0.035;
	VERTEX.z += o * (0.25 + a * 1.3);
	VERTEX.x += a * 0.22 + sin(t * 0.8 + fase - y * 3.0) * 0.05 * a;
	NORMAL = normalize(vec3(cos(t * 2.9 + fase * 1.7 - y * 11.0 + UV.x * 2.0) * 0.18 + (UV.x - 0.5) * 0.5, cos(t * 1.7 + fase - y * 6.5) * 0.45, 1.0));
}

float fiamma(vec2 p) {          // tre lingue: distanza circa
	float d = 9.0;
	for (int k = -1; k <= 1; k++) {
		float fk = float(k);
		vec2 q = p - vec2(fk * 0.19, abs(fk) * -0.10);
		q.x += sin(q.y * 4.2 + fk * 1.6) * 0.07;
		float alta = k == 0 ? 0.52 : 0.33;
		d = min(d, mandorla(q, 0.62 * alta * 1.2, 0.62 * alta * 1.2 - 0.17 * alta * 1.3));
	}
	return d;
}

float artiglio(vec2 p) {        // quattro graffi obliqui
	float d = 9.0;
	for (int k = 0; k < 4; k++) {
		float fk = float(k) - 1.5;
		vec2 q = p - vec2(fk * 0.19, -abs(fk) * 0.05);
		q = vec2(q.x - q.y * 0.28 - al2(q.y) * 0.16, q.y);
		float r = (al2(0.050) + al2(0.40)) / 0.10;
		d = min(d, mandorla(q, r, r - 0.050));
	}
	return d;
}

float onda(vec2 p) {            // la cresta che si arriccia, e due onde sotto
	float d = abs(length(p - vec2(0.05, 0.10)) - 0.27);
	d = max(d, -(p.x + p.y * 0.4 + 0.10));
	d = min(d, abs(length(p - vec2(0.00, 0.13)) - 0.13));
	for (int k = 0; k < 2; k++) {
		float y = p.y + 0.27 + 0.15 * float(k);
		d = min(d, abs(y - 0.050 * sin(p.x * 11.0 + float(k) * 2.0)));
	}
	return max(d - 0.026, abs(p.x) - 0.42);
}

// nuvola a tre sbuffi col ricciolo (distanza, unità: larghezza circa 1)
float nuvola(vec2 p) {
	vec2 a = vec2(abs(p.x), p.y);
	float d = min(length(p - vec2(0.0, 0.10)) - 0.20, min(length(a - vec2(0.25, 0.0)) - 0.15, length(a - vec2(0.44, -0.05)) - 0.09));
	return max(d, -(p.y + 0.13));
}

void fragment() {
	float mezzo = abs(UV.x - 0.5) * 2.0;
	float coda = 1.0 - 0.090 * (1.0 - mezzo);                       // la coda di rondine
	if (UV.y > coda) { discard; }
	vec2 q = vec2((UV.x - 0.5) * lati, UV.y);
	float px = max(fwidth(UV.y), 0.0005);
	float bordo = min(min((1.0 - mezzo) * 0.5 * lati, UV.y), (coda - UV.y) * 0.78);
	float trama = 0.86 + 0.14 * sin(UV.x * 420.0) * sin(UV.y * 1800.0) * clamp(1.0 - px * 900.0, 0.0, 1.0);
	float pieghe = 0.70 + 0.55 * nb(vec2(UV.x * 0.42, UV.y * 0.10));
	vec3 c = stoffa * trama * pieghe;
	// damasco: rombi con la nuvola dentro, tono su tono
	vec2 g = vec2(q.x / 0.074, UV.y / 0.074);
	g.y += mod(floor(g.x + 0.5), 2.0) * 0.5;
	vec2 gg = fract(g + vec2(0.5, 0.0)) - 0.5;
	float dam = 1.0 - smoothstep(-0.02, 0.04 + px * 12.0, nuvola(gg * 1.35));
	c *= 1.0 + 0.55 * dam;
	// orlo: una fascia piena fra due fili
	float fascia = smoothstep(px, -px, bordo - 0.0155) * smoothstep(-px, px, bordo - 0.0035);
	float ric = max(filo(bordo - 0.0030, 0.0011, px), max(filo(bordo - 0.0165, 0.0013, px), filo(bordo - 0.0225, 0.0007, px)));
	c = mix(c, stoffa * 0.42, fascia);
	// il segno nel tondo
	vec2 s = vec2(q.x, -(q.y - 0.27)) / 0.082;
	float ps = px / 0.082;
	float l = length(s);
	c = mix(c, stoffa * 0.38, smoothstep(ps, -ps, l - 0.94));
	ric += filo(l - 0.955, 0.034, ps) + filo(l - 0.855, 0.012, ps);
	float d;
	if (segno < 0.5) { d = max(l - 0.50, -(length(s - vec2(0.20, 0.12)) - 0.42)); }
	else if (segno < 1.5) { d = fiamma(s * 0.80 + vec2(0.0, 0.04)); }
	else if (segno < 2.5) { d = artiglio(s * 0.72); }
	else { d = onda(s * 0.66); }
	ric += smoothstep(ps, -ps, d) * segno_forza;
	// sopra e sotto il tondo, nuvole ricamate; in basso tre fasce
	for (int k = 0; k < 3; k++) {
		vec2 pn = vec2(q.x, -(q.y - (k == 0 ? 0.125 : (k == 1 ? 0.415 : 0.500)))) / (k == 2 ? 0.105 : 0.135);
		ric += filo(nuvola(pn), 0.016, px / 0.12) * (k == 2 ? 0.75 : 1.0);
	}
	float dentro = step(0.0225, bordo);
	ric += (filo(UV.y - 0.800, 0.0030, px) + filo(UV.y - 0.815, 0.0012, px) + filo(UV.y - 0.785, 0.0012, px)) * dentro;
	ric = clamp(ric, 0.0, 1.0);
	c = mix(c, filo_col * (0.75 + 0.4 * trama), ric);
	ALBEDO = c;
	ROUGHNESS = mix(0.85, 0.42, ric);
	METALLIC = ric * 0.35;
	SPECULAR = 0.25;
	BACKLIGHT = stoffa * 0.9;
	EMISSION = filo_col * ric * 0.050 + stoffa * 0.030;
}

shader_type spatial;
// Il pavimento del Giardino della Luna Sommersa. In mezzo lastre spezzate col muschio nelle fughe (giardino_lastre.png), lungo i muri una fascia di ciottoli di fiume con le fasi della luna
// (giardino_ciottoli.png), tenuta da un cordolo; davanti alle porte grandi la mezzaluna, un intarsio vero: pietra di luna coi suoi crateri, rotta e saldata con l'oro, in un disco d'ardesia.
// UV: metri dal centro della stanza. UV2: mezze misure della stanza. COLOR.r: che cos'è la stanza.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/giardino.gdshaderinc"

uniform sampler2D lastre : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ciottoli : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pelle_luna : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pelle_foglie : repeat_enable, filter_linear_mipmap_anisotropic;    // il trifoglio dei prati (la stessa pelle delle siepi, piccola)
uniform vec3 colore : source_color = vec3(0.40, 0.365, 0.325);
uniform vec3 muschio : source_color = vec3(0.27, 0.275, 0.14);
uniform vec3 luce : source_color = vec3(0.84, 0.86, 0.92);
uniform vec4 intarsio = vec4(0.0);                    // la mezzaluna: centro (metri della pianta), raggio del disco (0 = non c'è), quanto è girata
uniform float fascia = 1.15;                          // quanto è larga la fascia di ciottoli (0 = niente)
uniform float umido = 0.5;
uniform float erba = 0.25;                            // quanto il muschio esce dalle fughe e si mangia le lastre
uniform vec4 petali : source_color = vec4(0.62, 0.55, 0.50, 0.15);   // i petali caduti: il colore, e quanti

uniform float assi = 0.0;                             // 1 = la passerella: non pietra ma tavole, di traverso
uniform float piastre = 0.0;                          // 1 = la Serra: esagoni di porcellana, qualcuno dipinto, qualcuno rotto, qualcuno che non c'è più
uniform vec4 cratere = vec4(0.0);                      // la radura: dov'era caduto un pezzo (centro, raggio, 0 = niente); da lì il solco e le orme di chi se l'è portato via
uniform vec4 portato = vec4(0.0);                      // il solco: da (x, z) a (x, z)
uniform int quanti_sentieri = 0;                      // dove si cammina, da una porta all'altra: lì il prato non cresce e la pietra è pulita
uniform vec4 sentieri[6];                             // da (x, z) a (x, z), metri della pianta

varying vec3 mondo;
varying vec2 metri;
varying vec2 mezza;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	metri = UV;
	mezza = UV2;
}

vec2 pende(vec4 q) { return (q.xy - 0.5) * 2.8; }

// Dove passa la rottura: distanza (metri) dalla crepa più vicina, e il numero del pezzo.
vec2 pezzi(vec2 p) {
	vec2 w = p + 0.35 * vec2(rum(p * 0.9) - 0.5, rum(p * 0.9 + 7.0) - 0.5);
	vec2 q = celle(w * 0.46 + 3.3);
	return vec2(q.x / 0.46 * 0.5, q.y);
}

// Quanto si è lontani dal sentiero più vicino, metri (99 = non ce n'è).
float dal_sentiero(vec2 p) {
	float d = 99.0;
	for (int i = 0; i < quanti_sentieri; i++) {
		vec2 a = sentieri[i].xy, b = sentieri[i].zw - a;
		d = min(d, length(p - a - b * clamp(dot(p - a, b) / max(dot(b, b), 0.01), 0.0, 1.0)));
	}
	return d;
}

// Un piede nudo (metri, la punta verso +y): quanto si è dentro. Il tallone, la pianta, l'arco che non tocca, le cinque dita.
float orma(vec2 q, float destra) {
	q.x *= destra;
	float d = min(length((q - vec2(0.004, -0.088)) / vec2(0.032, 0.040)), length((q - vec2(0.004, 0.036)) / vec2(0.047, 0.045)));
	d = min(d, length((q - vec2(0.020, -0.030)) / vec2(0.020, 0.075)));
	for (int i = 0; i < 5; i++) {
		float k = float(i);
		d = min(d, length(q - vec2(-0.034 + 0.0185 * k, 0.112 - 0.0055 * k * k * 0.55)) / (0.0155 - 0.0020 * k));
	}
	return smoothstep(1.12, 0.80, d);
}

// I petali per terra: quanto (0-1), e un numero per ognuno.
vec2 caduti(vec2 p, float quanti) {
	vec2 o = vec2(0.0);
	for (float k = 0.0; k < 2.5; k += 1.0) {
		vec2 w = p * (3.1 + 0.7 * k) + k * 5.7, i = floor(w);
		float a = h21(i + k * 13.0), b = h21(i + 7.0 + k), g = a * 40.0;
		vec2 f = fract(w) - 0.5 - 0.55 * (vec2(b, h21(i + 21.0)) - 0.5);
		f = vec2(cos(g) * f.x + sin(g) * f.y, -sin(g) * f.x + cos(g) * f.y);
		float e = length(vec2(f.x / 0.20, (f.y + 0.25 * f.x * f.x) / (0.085 + 0.05 * b)));
		if (b < quanti && e < 1.0) o = vec2(smoothstep(1.0, 0.75, e), a);
	}
	return o;
}

void fragment() {
	vec2 p = mondo.xz - origine.xz;
	float passo = max(length(dFdx(p)), length(dFdy(p)));
	vec4 q = texture(lastre, p / 4.8);
	vec2 g = pende(q); g.y = -g.y;
	vec2 storto = (vec2(rum(p * 1.9), rum(p * 1.9 + 9.0)) - 0.5) * 1.5 + (vec2(rum(p * 6.1 + 3.0), rum(p * 6.1 + 15.0)) - 0.5) * 0.7 + (q.rg - 0.5) * 0.9;          // macchie e luce cambiano tono sull'orlo delle lastre: con le curve lisce, a gradini, era una mimetica
	float macchia = fbm(p * 0.17 + 21.0), via = smoothstep(0.7, 2.3, dal_sentiero(p) + 1.5 * (rum(p * 0.75) - 0.5));                    // via: 0 dove si è sempre camminato
	float invade = erba * 1.7 * smoothstep(0.62 - 0.35 * erba, 0.80 - 0.20 * erba, macchia + 0.16 * (rum(p * 3.1) - 0.5) + 0.12 * (0.5 - q.b)) * mix(0.12, 1.0, via), prato = smoothstep(0.35, 0.95, invade);
	float verde = smoothstep(0.42, 0.86, q.a + invade);
	float viva = max(prato, smoothstep(0.42, 0.58, fbm(p * 0.21 + 47.0) + 0.10 * erba) * mix(0.45, 1.0, via));                           // il muschio nelle fughe c'è a chiazze: altrove è terra
	vec3 c = colore * (0.20 + 0.98 * q.b);
	c *= (0.66 + 0.56 * rum((p + storto) * 0.31 + 5.0)) * (0.74 + 0.52 * rum(p * 2.3 + 19.0)); c = mix(c, c * vec3(0.62, 0.52, 0.42), smoothstep(0.50, 0.74, fbm((p + storto * 0.6) * 0.45 + 33.0)) * 0.8);          // terra pestata nella pietra
	vec4 tr = texture(pelle_foglie, p / 0.95 + 0.2 * rum(p * 0.7));
	float da = min(mezza.x - abs(metri.x), mezza.y - abs(metri.y)), largo = max(passo * 1.2, 0.012);
	// il prato non è una moquette: trifoglio a foglie larghe, muschio basso color d'oliva, terra dove non ci cresce niente; e lungo le siepi è in ombra
	vec4 tf = texture(pelle_foglie, p.yx / 2.1 + 0.37);
	float nt = fbm(p * 0.19 + 63.0) + 0.10 * (rum(p * 1.7) - 0.5), nm = fbm(p * 0.24 + 88.0) + 0.12 * (rum(p * 2.3 + 5.0) - 0.5);
	float trif = smoothstep(0.50, 0.56, nt), basso = smoothstep(0.52, 0.60, nm) * (1.0 - trif), nuda = smoothstep(0.60, 0.68, fbm(p * 0.29 + 12.0) + 0.10 * (rum(p * 3.7) - 0.5)) * (1.0 - trif);
	vec3 erbe = mix(muschio * 0.34, muschio * vec3(1.18, 1.10, 1.0), clamp(tr.b * 1.35 - 0.20, 0.0, 1.0)) * (0.80 + 0.40 * tr.a);
	erbe = mix(erbe, mix(muschio * vec3(0.24, 0.24, 0.20), muschio * vec3(1.06, 1.14, 0.84) + 0.006, clamp(tf.b * 1.5 - 0.28, 0.0, 1.0)) * (0.72 + 0.56 * tf.a), trif);
	erbe = mix(erbe, muschio * vec3(1.45, 0.98, 0.62) * (0.42 + 0.42 * rum(p * 9.0) + 0.25 * rum(p * 27.0)), basso);
	erbe = mix(erbe, vec3(0.105, 0.075, 0.050) * (0.55 + 0.55 * rum(p * 6.0) + 0.35 * rum(p * 19.0)), nuda * 0.85);
	float meta = min(mezza.x, mezza.y), ombra_ = mix(0.36, 1.0, smoothstep(0.1, clamp(meta * 0.60, 0.8, 6.5), da + clamp(meta * 0.30, 0.3, 4.0) * (fbm(p * 0.33 + 2.0) - 0.5)));       // in un corridoio l'ombra è stretta, sennò è tutto buio
	vec3 mu = mix(muschio * (0.62 + 0.62 * q.b + 0.30 * (rum(p * 11.0) - 0.5)), erbe * (0.62 + 0.76 * rum((p + storto * 0.8) * 0.55)) * ombra_, prato);
	mu = mix(colore * vec3(0.30, 0.27, 0.27) * (0.6 + 0.7 * q.b), mu, viva);
	c = mix(c, mu, verde); vec4 tg = mix(tr, tf, trif); g = mix(g, vec2(pende(tg).x, -pende(tg).y) * 0.8 * (1.0 - 0.75 * max(basso, nuda)), verde * prato);
	float ruvido = mix(0.70, 0.95, verde), lustro = mix(0.20, 0.02, verde);
	vec3 propria = vec3(0.0);

	// ---- il cratere, il solco, le orme: la terra smossa non prende l'erba
	if (cratere.z > 0.0) {
		vec2 o = p - cratere.xy, giu = normalize(portato.zw - portato.xy), di = p - portato.xy; float L = length(portato.zw - portato.xy), al = dot(di, giu), lat = dot(di, vec2(-giu.y, giu.x));
		float trema = 0.30 * (rum(p * 1.3) - 0.5) + 0.12 * (rum(p * 4.1) - 0.5), r = length(o) / cratere.z + trema * 0.55, buca = smoothstep(1.02, 0.90, r);
		lat += 0.22 * sin(al * 0.85) + trema * 0.35; float lungo_ = smoothstep(cratere.z * 0.55, cratere.z, al) * smoothstep(L, L - 5.0, al), solco = smoothstep(0.42, 0.26, abs(lat)) * lungo_, terra_ = max(buca, solco * 0.92);
		vec3 ct = vec3(0.118, 0.084, 0.056) * (0.40 + 0.55 * rum(p * 5.0) + 0.40 * rum(p * 17.0)) * mix(1.0, 0.50, smoothstep(0.95, 0.15, r) * buca) * mix(1.0, 0.62, solco * (1.0 - buca));
		vec2 radiale = length(o) > 0.01 ? normalize(o) : vec2(0.0);
		vec2 gt = radiale * 0.75 * smoothstep(1.0, 0.55, r) * smoothstep(0.05, 0.4, r) * buca + (vec2(rum(p * 7.0), rum(p * 7.0 + 9.0)) - 0.5) * 0.9 + vec2(-giu.y, giu.x) * sign(lat) * 0.9 * smoothstep(0.40, 0.30, abs(lat)) * smoothstep(0.16, 0.30, abs(lat)) * solco * (1.0 - buca) + vec2(-giu.y, giu.x) * 0.5 * (rum(vec2(lat * 26.0, al * 0.6)) - 0.5) * solco;
		c = mix(c, ct, terra_); g = mix(g, gt, terra_); verde = mix(verde, 0.6, terra_); ruvido = mix(ruvido, 0.95, terra_); lustro *= 1.0 - terra_;
		// le orme: accanto al solco, un piede dopo l'altro; dentro è rimasto un filo della luce che portava
		float lx = lat - 0.62, al2 = al - cratere.z * 0.75, i = floor(al2 / 0.58), destra = mod(i, 2.0) < 0.5 ? 1.0 : -1.0;
		vec2 qo = vec2(lx - destra * 0.10, fract(al2 / 0.58) * 0.58 - 0.29 + 0.05 * (h21(vec2(i, 4.0)) - 0.5));
		float piede = orma(qo, destra) * step(0.0, al2) * smoothstep(L - 1.0, L - 6.0, al) * step(passo, 0.075) * smoothstep(0.35, 0.6, h21(vec2(i, 7.0)) + 0.45);
		c = mix(c, vec3(0.070, 0.056, 0.044), piede * 0.85); propria += luce * vec3(0.8, 0.95, 1.0) * piede * (0.10 + 0.16 * smoothstep(L, 0.0, al)); g = mix(g, g * 0.2 + vec2(qo.x, qo.y) * 5.0, piede); ruvido = mix(ruvido, 0.35, piede);
	}

	// ---- la fascia di ciottoli lungo i muri, e il cordolo
	if (fascia > 0.0) {
		float dentro = smoothstep(fascia + largo, fascia - largo, da), cordolo = smoothstep(0.13 + largo, 0.13 - largo, abs(da - fascia - 0.13));
		vec4 s = texture(ciottoli, p / 1.6);
		vec2 gs = pende(s); gs.y = -gs.y;
		float terra = 1.0 - smoothstep(0.16, 0.30, abs(s.a - 0.5));
		// le lune di ciottolo bianco sono poche, a caso: le altre sono coperte di terra, e se ne sente appena il rilievo
		float bianca = smoothstep(0.55, 0.85, s.a) * step(0.90, h21(floor(p / 0.8 + 0.001) + 17.0));
		vec3 cs = mix(mix(colore * mix(0.72, 0.98, h21(floor(p * 5.0))), vec3(0.285, 0.265, 0.220), bianca), muschio * 0.7, max(terra, 0.55 * smoothstep(0.50, 0.62, rum(p * 0.9 + 40.0)))) * (0.35 + 0.85 * s.b);
		c = mix(c, cs, dentro); g = mix(g, gs * 1.1, dentro); ruvido = mix(ruvido, mix(0.45, 0.95, terra), dentro); lustro = mix(lustro, mix(0.25, 0.0, terra), dentro); verde = mix(verde, terra, dentro);
		float e = da - fascia - 0.13, taglio = fract((abs(metri.x) > abs(metri.y) - (mezza.y - mezza.x) ? metri.y : metri.x) * 0.72);
		float fuga = smoothstep(0.012 + largo, 0.0, min(taglio, 1.0 - taglio) / 0.72);
		vec3 cc = colore * 1.18 * (0.60 + 0.55 * q.b) * (1.0 - 0.6 * fuga);
		c = mix(c, cc, cordolo); g = mix(g, 0.35 * g, cordolo);
		// il bordo smussato: verso il muro da una parte, verso la stanza dall'altra
		vec2 verso = mezza.x - abs(metri.x) < mezza.y - abs(metri.y) ? vec2(-sign(metri.x), 0.0) : vec2(0.0, -sign(metri.y));
		g -= verso * cordolo * 0.9 * smoothstep(0.05, 0.13, abs(e)) * sign(e) * -1.0;
		c *= 1.0 - 0.55 * smoothstep(0.30 + largo, 0.10, da) - 0.30 * exp(-abs(abs(e) - 0.145) / 0.03) * (1.0 - smoothstep(0.02, 0.08, passo));
	}

	// ---- la mezzaluna
	if (intarsio.z > 0.0) {
		vec2 o = p - intarsio.xy;
		float R = intarsio.z, r = length(o);
		if (r < R + 0.9) {
			float cs_ = cos(intarsio.w), sn = sin(intarsio.w);
			o = vec2(cs_ * o.x + sn * o.y, -sn * o.x + cs_ * o.y);
			float disco = smoothstep(R + largo, R - largo, r), giro = atan(o.y, o.x) / 6.28318;
			// l'anello di conci
			float an = smoothstep(0.31 + largo, 0.31 - largo, abs(r - R - 0.31)), n_conci = floor(R * 5.0), u = giro * n_conci, f = min(fract(u), 1.0 - fract(u)) / n_conci * 6.28318 * r;
			float quale = h21(vec2(floor(u), 3.0)), fugac = smoothstep(0.016 + largo, 0.0, f) * (1.0 - smoothstep(0.03, 0.12, passo));
			vec4 qa = texture(lastre, p / 4.8 + quale * 3.0);
			c = mix(c, colore * vec3(1.18, 1.16, 1.12) * (0.75 + 0.35 * quale) * (0.55 + 0.55 * qa.b) * (1.0 - 0.65 * fugac), an); g = mix(g, pende(qa) * 0.35, an); verde *= 1.0 - an; ruvido = mix(ruvido, 0.55, an); lustro = mix(lustro, 0.4, an);
			c *= 1.0 - 0.5 * exp(-abs(abs(r - R - 0.31) - 0.32) / 0.03) * (1.0 - smoothstep(0.03, 0.10, passo));
			// il disco d'ardesia, a spicchi, con le stelle di ciottolo bianco
			vec4 qd = texture(lastre, p / 9.6 + 0.4);
			vec3 cd = vec3(0.038, 0.036, 0.040) * (0.65 + 0.7 * qd.b); vec2 gd = pende(qd) * 0.18;
			vec2 st = o * 1.55, si = floor(st), sf = fract(st) - 0.5 - 0.6 * (vec2(h21(si), h21(si + 9.0)) - 0.5);
			float sq = h21(si + 31.0), stella = sq > 0.62 ? smoothstep(1.0, 0.7, length(sf) / (0.040 + 0.060 * (sq - 0.62) / 0.38 + passo * 0.4)) : 0.0;
			cd = mix(cd, vec3(0.38, 0.35, 0.29), stella * (1.0 - smoothstep(0.05, 0.16, passo)));
			// la luna calante: dentro un cerchio, fuori da un altro
			float Rl = R * 0.86, dl = max(r - Rl, Rl * 0.80 - length(o - vec2(Rl * 0.46, 0.0)));
			vec2 pz = pezzi(o); bool manca = abs(pz.y - pezzi(vec2(-0.62, 0.52) * Rl).y) < 0.0001;                 // un pezzo non l'hanno mai ritrovato: ci cresce il muschio
			vec4 ql = texture(pelle_luna, o / 2.6 + pz.y * 2.0);
			float smusso = exp(-abs(dl) / 0.05), luna_ = smoothstep(largo, -largo, dl), oro = smoothstep(0.048 + largo * 0.7, 0.022, pz.x) * (1.0 - 0.6 * smoothstep(0.05, 0.22, passo));
			vec3 cl = mix(vec3(0.085, 0.078, 0.072), vec3(0.350, 0.328, 0.290), smoothstep(0.15, 0.9, ql.b)) * (0.52 + 0.34 * pz.y);
			vec2 gl = pende(ql) * 0.95; gl.y = -gl.y;
			cl = mix(cl, vec3(0.42, 0.215, 0.050), oro);
			if (manca) { cl = mix(muschio * 0.26, muschio * 1.10, clamp(tr.b * 1.45 - 0.25, 0.0, 1.0)) * (0.35 + 0.65 * smoothstep(0.02, 0.34, pz.x)) * (0.7 + 0.6 * rum(p * 1.7)); gl = vec2(pende(tr).x, -pende(tr).y) * 0.8; oro *= 0.4; }
			propria += (manca ? vec3(0.0) : mix(luce * (0.006 + 0.016 * ql.b), vec3(0.50, 0.19, 0.02) * 0.14, oro)) * luna_ * disco;
			cd = mix(cd, cl, luna_); gd = mix(gd, gl, luna_);
			cd *= 1.0 - 0.45 * smusso * (1.0 - luna_);
			c = mix(c, cd, disco); g = mix(g, gd, disco); verde *= 1.0 - disco * (manca ? 1.0 - luna_ : 1.0);
			ruvido = mix(ruvido, mix(mix(0.30, 0.42, luna_), manca ? 0.95 : 0.25, manca ? luna_ : oro * luna_), disco); lustro = mix(lustro, mix(0.22, manca ? 0.0 : 0.25 + 0.6 * oro, luna_), disco);
		}
	}
	// ---- la passerella
	if (assi > 0.5) {
		float v = p.y / 0.31, quale = floor(v), f = fract(v), a1 = h21(vec2(quale, 3.0)), a2 = h21(vec2(quale, 8.0)), orlo = min(f, 1.0 - f) * 0.31, x = p.x + a1 * 7.0;
		float fuga = smoothstep(0.020 + 0.012 * a2 + passo * 0.5, 0.006, orlo) * (1.0 - 0.6 * smoothstep(0.05, 0.20, passo)), vena = rum(vec2(x * 1.3, v * 9.0 + a1 * 40.0)) * 0.6 + rum(vec2(x * 3.1, v * 23.0)) * 0.4;
		float marcio = smoothstep(0.54, 0.74, fbm(p * 0.55 + 9.0) + 0.10 * (a2 - 0.5)), chiodo = smoothstep(0.024, 0.014, length(vec2(abs(metri.x) - mezza.x + 0.34 + 0.05 * a2, (abs(f - 0.5) - 0.28) * 0.31)));
		c = mix(vec3(0.070, 0.050, 0.036), vec3(0.245, 0.180, 0.125), vena) * (0.66 + 0.60 * a1); c = mix(c, muschio * (0.45 + 0.8 * vena), marcio * 0.75);
		c = mix(c, vec3(0.05), max(fuga * 0.95, chiodo * 0.8));
		g = vec2((vena - 0.5) * 0.10, sign(f - 0.5) * exp(-orlo / 0.022) * 0.75 + (vena - 0.5) * 0.45); g *= 1.0 - fuga;
		propria = luce * 0.04 * fuga; verde = marcio * 0.5; ruvido = mix(0.62, 0.9, marcio); lustro = 0.30 * (1.0 - fuga);
	}
	// ---- la serra
	if (piastre > 0.5) {
		const float LATO = 0.52;
		vec2 u = p / LATO, s = vec2(1.0, 1.7320508), h1 = mod(u, s) - s * 0.5, h2 = mod(u - s * 0.5, s) - s * 0.5, w = dot(h1, h1) < dot(h2, h2) ? h1 : h2, id = floor((u - w) * 2.0 + 0.5);
		float orlo = 0.5 - max(dot(abs(w), s * 0.5), abs(w.x)), a1 = h21(id + 3.1), a2 = h21(id * 1.7 + 8.7), a3 = h21(id * 2.3 + 1.9), r = length(w), giro = atan(w.y, w.x);
		float consuma = fbm(p * 0.33 + 31.0), rotta = (rum(p * 3.3) - 0.5) * 0.16 + (rum(p * 9.0) - 0.5) * 0.07, via_ = step(0.02 + 0.80 * smoothstep(0.56, 0.70, consuma), a1) * (1.0 - smoothstep(0.50, 0.62, consuma) * smoothstep(0.10, 0.07, orlo + rotta)), fuga = smoothstep(0.020 + passo * 0.9, 0.006, orlo * LATO) * (1.0 - 0.6 * smoothstep(0.05, 0.16, passo));
		float disegno = a2 > 0.52 ? max(smoothstep(0.03, 0.0, abs(orlo - 0.095) - 0.010), max(smoothstep(0.05, 0.0, r - 0.30 * (0.55 + 0.45 * abs(cos(giro * 3.0)))) * mix(0.45, 1.0, smoothstep(0.07, 0.0, abs(r - 0.29 * (0.55 + 0.45 * abs(cos(giro * 3.0)))))), smoothstep(0.02, 0.0, r - 0.055))) : (a2 < 0.10 ? 0.75 * (0.7 + 0.6 * rum(p * 7.0)) : 0.0);
		vec2 cr = celle(p * 1.1 + 0.5 * vec2(rum(p * 1.9), rum(p * 1.9 + 4.0))); float crepa = smoothstep(0.022, 0.004, cr.x) * step(0.55, a3) * (1.0 - smoothstep(0.02, 0.07, passo));
		vec3 cp = mix(vec3(0.255, 0.230, 0.180) * (0.56 + 0.62 * a3) * (0.62 + 0.62 * rum(p * 2.7)), vec3(0.040, 0.054, 0.098) * (0.7 + 0.7 * a3), disegno * 0.9); cp = mix(cp, cp * vec3(0.56, 0.48, 0.36), smoothstep(0.45, 0.80, fbm(p * 1.3 + 2.0)));
		cp *= (1.0 - 0.70 * fuga) * (1.0 - 0.75 * crepa); vec3 terra = mix(vec3(0.095, 0.069, 0.046) * (0.5 + 0.8 * rum(p * 8.0)), erbe * 0.95, smoothstep(0.36, 0.60, rum(p * 1.6 + 5.0) + 0.25 * (tr.b - 0.5)));
		c = mix(terra, cp, via_); vec2 verso = r > 0.001 ? w / r : vec2(0.0);
		g = mix(vec2(pende(tr).x, -pende(tr).y) * 0.8, (vec2(a1, a3) - 0.5) * 0.13 + verso * 0.55 * smoothstep(0.045, 0.0, orlo), via_);
		verde = 1.0 - via_; ruvido = mix(0.95, 0.22 + 0.25 * consuma, via_); lustro = mix(0.0, 0.34, via_ * (1.0 - fuga)); propria = vec3(0.0);
	}
	// i petali caduti
	if (petali.a > 0.0) {
		float quanti = petali.a * (0.10 + 2.4 * pow(smoothstep(0.42, 0.85, rum(p * 0.42 + 3.0)), 1.6)) + 0.9 * petali.a * exp(-da * 1.3), lontano = smoothstep(0.022, 0.075, passo);
		vec2 pt = caduti(p, quanti);
		c = mix(c, petali.rgb * (0.30 + 0.55 * pt.y), mix(pt.x, 0.16 * min(quanti, 1.0), lontano));
		ruvido = mix(ruvido, 0.7, pt.x); lustro *= 1.0 - pt.x; g *= 1.0 - 0.7 * pt.x;
	}
	// l'umido: a chiazze la pietra è bagnata, e ci si specchia tutto
	float pozza = umido * 0.8 * smoothstep(0.54, 0.64, fbm(p * 0.23 + 11.0) + 0.16 * (rum(p * 2.9) - 0.5) + 0.12 * (rum(p * 7.3) - 0.5) - 0.10 * (q.b - 0.5)) * (1.0 - verde);
	c *= 1.0 - 0.30 * pozza; ruvido = mix(ruvido, 0.20, pozza); g *= 1.0 - 0.65 * pozza; lustro = mix(lustro, 0.70, pozza);
	g *= 1.0 - 0.6 * smoothstep(0.02, 0.12, passo);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y) * vec3(0.62, 1.0, 0.62));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - mondo), lucido;
	vec3 l = lumi_sala(mondo - origine + vec3(storto.x, 0.0, storto.y) * 0.75, n, n, v, ruvido, lucido) * (0.72 + 0.56 * (rum(p * 3.7) * 0.5 + rum(p * 9.5) * 0.5));          // la luce sulla pietra vecchia si rompe: liscia, a gradini, disegnava chiazze da mimetica
	EMISSION = c * (l + chiaror_di_fondo(n) * mix(1.0, 1.7, verde)) + lucido * lustro * 0.55 + propria;
	ALBEDO = c;
	ROUGHNESS = ruvido;
	SPECULAR = mix(0.25, 0.6, clamp(lustro, 0.0, 1.0));
}

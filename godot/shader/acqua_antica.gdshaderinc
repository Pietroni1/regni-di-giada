// L'acqua ferma dello stile antico, la stessa per il Lago (antico_specchio) e per i laghi dei tre regni (antico_lago): scura come il tè, col fondo che traspare a riva, il cielo dipinto rovesciato
// sopra, le folate che lo rompono e una bava di schiuma sottile sull'orlo. Vuole prima comune, cielo (con NUBI_ANTICHE) e fondale.
// Niente toni a gradini e niente caso punto per punto: su una distesa così piatta ogni gradino era una fascia di puntini larga metri, un retino. Quello che cambia, cambia a chiazze.

const vec3 TORBA = vec3(0.020, 0.028, 0.022);
global uniform float bagnato;          // piove

// linee che si incrociano e si chiudono a maglie
float maglie(vec2 u) {
	float c = sin(u.x + 2.0 * u.y + 1.2 * sin(2.0 * u.x - u.y)) + sin(2.0 * u.x - u.y + 1.7 + 1.2 * sin(u.x + 2.0 * u.y + 3.4)) + sin(-u.x + 3.0 * u.y + 4.0) + sin(3.0 * u.x + u.y + 2.2);
	return abs(c) / 4.0;
}

// quadretti di tre centimetri, più larghi da lontano: il punto, dall'origine delle quote
vec2 quadretto(vec3 p, float dist) {
	float fitto = dist < 26.0 ? 32.0 : dist < 60.0 ? 16.0 : 8.0;
	return (floor((p.xz - quote_origine) * fitto) + 0.5) / fitto;
}

// le folate: chiazze larghe dove l'acqua s'increspa; fuori è uno specchio
float folate(vec2 l, float t) { return smoothstep(0.46, 0.70, macchie(l * 0.055 + vec2(t * 0.05, -t * 0.03)) * 0.65 + macchie(l * 0.21 - t * 0.06) * 0.35); }

// La bava della riva: un orlo a smerli che avanza e si ritira, grosso qui e sparito là, e dietro le maglie di bolle che si trascina. `sotto`: quanta acqua c'è in quel punto.
float bava(vec2 l, float y, float sotto, float tt) {
	vec3 a = vec3(l.x + quote_origine.x, y, l.y + quote_origine.y);
	float pende = max(0.06, length(vec2(fondale(a + vec3(0.7, 0.0, 0.0)), fondale(a + vec3(0.0, 0.0, 0.7))) - sotto) / 0.7);
	float marea = 0.055 + 0.022 * sin(tt * 0.7 + macchie(l * 0.15) * 12.0);
	float d = (sotto - marea) / pende + (macchie(l * 0.85 + 7.0) - 0.5) * 0.46 + (macchie(l * 2.7 - vec2(3.0, tt * 0.05)) - 0.5) * 0.20;          // metri dall'orlo verso il largo
	float viva = smoothstep(0.36, 0.64, macchie(l * 0.33 + vec2(tt * 0.02, 11.0)));
	float orlo = step(abs(d), (0.012 + 0.075 * macchie(l * 1.9 + 5.0) * macchie(l * 6.3 - 2.0)) * mix(0.35, 1.0, viva)) * step(0.30, macchie(l * 4.1 + 1.0));
	float dietro = clamp(1.0 - d / (0.12 + 0.85 * viva * macchie(l * 0.7 + 3.0)), 0.0, 1.0) * step(0.0, d);
	vec2 u = l * 7.5 + vec2(macchie(l * 2.3), macchie(l * 2.3 + 9.0)) * 1.6;
	return max(orlo, 0.75 * step(maglie(u), 0.17 * dietro * viva));
}

// la pioggia sull'acqua: ogni goccia apre un cerchio che si allarga e si spegne (due giri di caselle, una goccia per casella alla volta)
float cerchi(vec2 l, float tt) {
	float c = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 u = l / 0.66 + float(i) * vec2(0.41, 0.63), ce = floor(u) + float(i) * 37.0;
		float h = f21(ce), g = tt * (1.1 + 0.7 * h) + h * 13.0, n = floor(g), e = g - n;
		vec2 d = fract(u) - 0.5 - (vec2(f21(ce + n * 3.1), f21(ce.yx + n * 5.7)) - 0.5) * 0.36;
		c = max(c, smoothstep(0.050, 0.018, abs(length(d) - 0.03 - e * 0.27)) * (1.0 - e) * (1.0 - e));
	}
	return c;
}

// quanto chiarore mette la pioggia sul pelo dell'acqua (va sommato alla fine: guardandola dall'alto, lo specchio da solo non si vede)
vec3 piove(vec2 l, float tt, float dist) {
	if (bagnato < 0.02 || dist > 34.0) return vec3(0.0);
	return (basso * 0.16 + alto * 0.06 + vec3(0.006)) * cerchi(l, tt) * bagnato * smoothstep(34.0, 12.0, dist);
}

// Le onde corte che una folata solleva: file di traverso al vento, e in ogni fila tratti che nascono, si gonfiano e muoiono, col dorso netto davanti e il cavo scuro dietro.
// (Prima erano linee chiuse a maglie: una rete da pesca chiara stesa sull'acqua.) x = dorso, y = cavo.
vec2 onde_corte(vec2 l, float tt, float fitte, float giro, float corre) {
	vec2 v = vec2(cos(giro), sin(giro)), q = vec2(dot(l, vec2(-v.y, v.x)), dot(l, v));
	float fila = q.y * fitte + (macchie(l * 0.10 * fitte + giro) - 0.5) * 2.2 + (macchie(vec2(q.x * 0.55, q.y * 0.5) * fitte) - 0.5) * 0.7 - tt * corre;
	float n = floor(fila), s = fila - n;
	float lungo = macchie(vec2(q.x * 0.62 * fitte + n * 7.3, n * 3.1 + tt * 0.11)), grossa = smoothstep(0.46, 0.80, lungo);
	return vec2(step(s, 0.30 * grossa), step(s, 0.30 * grossa + 0.42 * smoothstep(0.34, 0.70, lungo)) * step(0.30 * grossa, s));
}

// quello che si specchia, rotto dalle folate: i dorsi raccolgono il chiaro del cielo, nei cavi si vede il nero dell'acqua. Sotto la pioggia niente onde: cerchi.
vec3 increspa(vec3 su, vec2 l, float folata, float tt, float dist) {
	float viva = folata * (1.0 - bagnato);
	vec2 vicine = onde_corte(l, tt, 2.3, 0.59, 0.55) * viva * (1.0 - smoothstep(14.0, 34.0, dist));
	vec2 larghe = onde_corte(l + 31.0, tt, 0.80, 0.83, 0.30) * viva * (1.0 - smoothstep(40.0, 85.0, dist));
	vec2 o = max(vicine, larghe * 0.8);
	return su * (1.0 - 0.62 * o.y) + mix(basso, alto, 0.3) * 0.15 * o.x;
}

vec3 torba(vec2 l) { return TORBA * (0.75 + 0.5 * macchie(l * 0.33 + 3.0)); }
vec3 colore_bava(float n) { return vec3(0.135, 0.132, 0.108) * mix(1.0, 0.60, n); }

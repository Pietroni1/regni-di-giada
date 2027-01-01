// L'acqua ferma dello stile antico, la stessa per il Lago (antico_specchio) e per i laghi dei tre regni (antico_lago): scura come il tè, col fondo che traspare a riva, il cielo dipinto rovesciato
// sopra, le folate che lo rompono e una bava di schiuma sottile sull'orlo. Vuole prima comune, cielo (con NUBI_ANTICHE) e fondale.
// Niente toni a gradini e niente caso punto per punto: su una distesa così piatta ogni gradino era una fascia di puntini larga metri, un retino. Quello che cambia, cambia a chiazze.

const vec3 TORBA = vec3(0.020, 0.028, 0.022);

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

// quello che si specchia, rotto dalle folate: il cielo si raccoglie in fili chiari, e fra l'uno e l'altro si vede il nero dell'acqua
vec3 increspa(vec3 su, vec2 l, float folata, float tt, float dist) {
	float filo = maglie(l * 1.15 + vec2(sin(l.y * 0.7 + tt * 0.9), sin(l.x * 0.6 + tt * 1.1)) * 0.35);
	float creste = folata * (1.0 - smoothstep(30.0, 75.0, dist));
	return su * (1.0 - 0.45 * creste * smoothstep(0.10, 0.34, filo)) + mix(basso, alto, 0.3) * 0.16 * creste * step(filo, 0.075);
}

vec3 torba(vec2 l) { return TORBA * (0.75 + 0.5 * macchie(l * 0.33 + 3.0)); }
vec3 colore_bava(float n) { return vec3(0.135, 0.132, 0.108) * mix(1.0, 0.60, n); }

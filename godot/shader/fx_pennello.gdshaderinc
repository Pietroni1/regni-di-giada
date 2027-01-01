// Gli effetti come li farebbe un pennello carico d'inchiostro passato sulla brace (stile antico): il corpo copre ed è scuro, il colore sta nelle setole, il chiaro solo sul filo.
// Prima ogni colpo era una sfumatura liscia di luce sommata: di giorno, bianca e lucida come plastica. I nomi cominciano con pn_: chi lo include ha già i suoi rumori.
// Si include PRIMA delle uniform: qui ci sono parametri che si chiamano `fase` e `seme`, e dopo una uniform con lo stesso nome lo shader non si compila più (la figura sparisce e basta).

float pn_h(float n) { return fract(sin(n * 127.1 + 11.7) * 43758.5453); }
float pn_hh(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float pn_r(float x) { float i = floor(x), f = fract(x); return mix(pn_h(i), pn_h(i + 1.0), f * f * (3.0 - 2.0 * f)); }

float pn_rr(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(pn_hh(i), pn_hh(i + vec2(1.0, 0.0)), f.x), mix(pn_hh(i + vec2(0.0, 1.0)), pn_hh(i + vec2(1.0, 1.0)), f.x), f.y);
}

// lo stesso, che si richiude dopo `giro` caselle: per quello che gira in tondo
float pn_giro(vec2 p, float giro) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, giro), b = mod(i.x + 1.0, giro);
	return mix(mix(pn_hh(vec2(a, i.y)), pn_hh(vec2(b, i.y)), f.x), mix(pn_hh(vec2(a, i.y + 1.0)), pn_hh(vec2(b, i.y + 1.0)), f.x), f.y);
}

// Le setole, di traverso al tratto (`x` in setole): ognuna porta la sua parte d'inchiostro, 0 asciutta … 1 gonfia.
float pn_setole(float x) { return pn_r(x) * 0.58 + pn_r(x * 2.7 + 5.0) * 0.42; }
// Quante setole per unità si vedono davvero: più fitte di due quadretti si impastano, e da lontano il colpo tornava un nastro liscio di plastica. `passo`: fwidth della coordinata
// (nello stile antico `Antico` la misura già larga quanto un quadretto). A raddoppi: la mano cambia a scatti, le setole non scorrono.
float pn_fitte(float quante, float passo) { return min(quante, exp2(floor(log2(0.55 / max(passo, 0.00001))))); }

// Un colpo di pennello. `s` la carica della sua setola (la stessa dall'inizio alla fine del colpo: è quello che fa le righe), `secca` un rumore lungo il tratto, `pressa` quanto si calca (0-1 e oltre),
// `viva` da quanto è passato (1 adesso). Torna quanto inchiostro c'è e, in `calore`, quanto scotta: le setole asciutte restano nere accanto a quelle che ardono.
float pn_tratto(float s, float secca, float pressa, float viva, out float calore) {
	calore = 0.04 + 0.78 * smoothstep(0.30, 0.80, s) * (0.35 + 0.65 * viva) * (0.25 + 0.90 * smoothstep(0.28, 0.66, secca));          // lungo la setola il colore si rompe: tirato uguale da capo a fondo era un cerchio di plastica coi solchi
	return smoothstep(-0.02, 0.05, pressa - 0.55 * (1.0 - s) - 0.50 * (secca - 0.35) * (1.0 - 0.5 * viva));
}

// Quanto scotta → colore: 0 inchiostro, 0,35 tizzone, 0,7 il suo colore, 1 il filo rovente. A gradini: si deve vedere la mano, non la sfumatura.
// Le tinte pastello tornano colore e quelle bianche acciaio: il chiaro pieno resta solo in cima.
vec3 pn_brace(vec3 c, float t) {
	float lu = dot(c, vec3(0.30, 0.59, 0.11));
	vec3 s = max(mix(vec3(lu), c, 1.12), vec3(0.0));
	s *= min(min(1.0, 0.27 / max(dot(s, vec3(0.30, 0.59, 0.11)), 0.001)), 0.62 / max(max(s.r, max(s.g, s.b)), 0.001));          // (a 0,36 il verde del Negromante era ancora al neon)
	float sangue = smoothstep(0.30, 0.12, s.g / max(s.r, 0.001)) * smoothstep(0.05, 0.30, s.r - s.b);
	s = mix(s, vec3(0.285, 0.018, 0.006), 0.90 * sangue);          // il rosso puro, di giorno, era plastica: è sangue di ieri
	s = mix(s, vec3(0.165, 0.088, 0.225), 0.70 * smoothstep(0.05, 0.25, s.b - s.g) * smoothstep(-0.02, 0.10, s.r - s.g));          // e il viola è inchiostro di prugna, non un evidenziatore
	float morto = smoothstep(0.03, 0.20, s.g - s.r) * smoothstep(0.05, 0.22, s.g - s.b);
	s = mix(s, vec3(0.205, 0.232, 0.020), 0.85 * morto);          // il verde, quello delle ossa vecchie
	t = floor(clamp(t, 0.0, 1.0) * 7.0 + 0.5) / 7.0;
	vec3 nero = s * 0.05 + vec3(0.009, 0.007, 0.006), tizzone = s * 0.30, apice = mix(vec3(1.0, 0.89, 0.68), vec3(1.0, 0.62, 0.27), smoothstep(0.05, 0.30, s.r - s.b)), filo = mix(s * 1.6, apice, 0.62) * 1.40;
	filo = mix(filo, vec3(0.90, 0.34, 0.075), sangue);          // il sangue arroventa in arancio: più chiaro, a schermo era rosa
	filo = mix(filo, vec3(0.86, 0.84, 0.30), 0.8 * morto);
	return t < 0.35 ? mix(nero, tizzone, t / 0.35) : t < 0.7 ? mix(tizzone, s, (t - 0.35) / 0.35) : mix(s, filo, (t - 0.7) / 0.3);
}

// Una lingua di fuoco: `p.x` da -1 a 1, `p.y` 0 al piede e 1 in cima; `seme` la fa diversa dalle altre, `fase` 0-1 la sua vita. Torna quanto c'è (0-1) e quanto scotta, per pn_brace.
// Tre punte che crescono e calano ognuna per conto suo, il piede strappato e non tondo, le setole che salgono. (Una punta sola col fondo tondo era una goccia, e rossa un peperoncino di plastica.)
float pn_fiamma(vec2 p, float seme_, float t, float spenta_, out float calore) {
	float n = pn_rr(vec2(p.x * 1.7 + seme_ * 7.0, p.y * 2.2 - t * 3.0 + seme_ * 3.0)) * 0.62 + pn_rr(vec2(p.x * 4.3 - seme_ * 5.0, p.y * 5.5 - t * 5.4)) * 0.38;
	float x = p.x + (n - 0.5) * 1.10 * p.y + sin(t * 4.6 + seme_ * 9.0 + p.y * 4.2) * 0.12 * p.y, d = -9.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i), cx = k < 0.5 ? -0.40 : (k < 1.5 ? 0.06 : 0.44), alta_ = k < 0.5 ? 0.60 : (k < 1.5 ? 1.0 : 0.74), larga_ = k < 0.5 ? 0.36 : (k < 1.5 ? 0.44 : 0.32);
		alta_ = min(1.0, alta_ * (0.80 + 0.34 * pn_r(t * 2.2 + k * 5.4 + seme_ * 4.0)));
		cx = cx * (1.0 - 0.35 * p.y) + 0.10 * sin(t * 3.1 + k * 2.1 + seme_ * 5.0) * p.y;
		if (p.y < alta_) d = max(d, 1.0 - abs(x - cx) / max(larga_ * pow(1.0 - p.y / alta_, 0.70), 0.001));
	}
	float resta = d + (n - 0.58) * (0.50 + 0.75 * p.y) - spenta_ * 0.55;          // quanto manca all'orlo strappato
	float setole = pn_rr(vec2(x * 6.5 + seme_ * 11.0, p.y * 1.5 - t * 3.2)) * 0.58 + pn_rr(vec2(x * 15.0 - seme_ * 4.0, p.y * 3.2 - t * 5.5)) * 0.42;
	calore = 0.10 + 0.46 * smoothstep(0.0, 0.6, resta) * (1.0 - 0.55 * p.y) + 0.62 * smoothstep(0.35, 0.95, d) * pow(max(1.0 - p.y * 1.25, 0.0), 1.3) * (1.0 - spenta_) * smoothstep(0.38, 0.72, setole);
	calore = calore * (0.62 + 0.62 * setole) - 0.22 * spenta_;
	return smoothstep(0.0, 0.10, resta) * smoothstep(0.0, 0.09, p.y - 0.10 * pn_rr(vec2(p.x * 3.1 + seme_ * 4.0, t * 1.6 + seme_)));
}

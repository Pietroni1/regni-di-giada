// Il cielo: `cielo(d)` dà il colore nella direzione `d`. Lo usano la cupola (tenebra_cielo.gdshader) e lo specchio del Lago (specchio.gdshader), che così
// riflette proprio quello che c'è sopra: luna, stelle, aurora, nubi e monti. Vuole comune.gdshaderinc prima. I valori li mescola tenebra.gd.
uniform vec3 alto : source_color = vec3(0.01, 0.02, 0.10);
uniform vec3 basso : source_color = vec3(0.08, 0.14, 0.45);
uniform vec3 nubi : source_color = vec3(0.16, 0.14, 0.45);
uniform vec3 astro : source_color = vec3(0.8, 0.88, 1.0);
uniform vec3 astro_dir = vec3(0.5, 0.42, 0.6);
uniform float astro_forza = 1.0;           // 0 di giorno, 1 di notte
uniform float tipo = 1.0;                  // 0 eclissi, 1 luna
uniform float grande = 0.2;                // raggio apparente dell'astro (radianti)
uniform vec3 sole_dir = vec3(0.5, 0.7, 0.4);
uniform vec3 sole_col : source_color = vec3(1.0, 0.95, 0.85);
uniform float sole_forza = 0.0;            // 1 di giorno, 0 di notte
uniform vec3 orizzonte : source_color = vec3(1.0, 0.5, 0.25);
uniform float orizzonte_forza = 0.0;       // alba e tramonto
uniform float coperto = 0.0;               // 0 sereno … 1 cielo chiuso
uniform float lampo = 0.0;
uniform vec3 foschia : source_color = vec3(0.6, 0.65, 0.7);
uniform float foschia_forza = 0.0;         // nebbia fitta: il cielo si vela verso l'orizzonte
uniform float stelle = 1.0;
uniform float aurora = 0.0;
uniform float galassia = 0.0;
uniform float guglie_forza = 1.0;
uniform float monti = 0.0;                 // catene lontane velate dall'aria, sopra quelle vere (0 niente … 1)
uniform float monti_forma = 0.0;           // 0 pilastri di roccia, 1 tavolati, 2 creste affilate, 3 monti innevati

// Le torri di una città lontana: x = a che altezza (seno dell'angolo) finiscono nella direzione `az`, y = una finestra ancora accesa. Fusti a gradoni, coi merli e
// la cima rotta. (Prima erano aghi neri larghi due punti: sembravano spilli piantati nell'orizzonte.)
vec2 guglie(float az, float y, float fitte, float seme) {
	float n = (az / 6.2831853 + 0.5) * fitte;
	vec2 r = vec2(0.0);
	for (int k = -1; k <= 1; k++) {
		float id = mod(floor(n) + float(k) + fitte, fitte);
		float a = h21(vec2(id, seme)), b = h21(vec2(id, seme + 3.0)), c = h21(vec2(id, seme + 9.0));
		if (c < 0.42) continue;
		float x = fract(n) - float(k) - 0.25 - 0.5 * a, q = abs(x), largo = mix(0.045, 0.085, b);
		if (q > largo) continue;
		float alta = 0.045 + 0.075 * (c - 0.42) / 0.58;
		float su = q < largo * 0.50 ? 1.0 : (q < largo * 0.76 ? 0.74 - 0.10 * step(0.0, x) : 0.42 + 0.12 * step(0.0, x));
		float dente = floor(x / largo * 7.0);
		su -= 0.07 * mod(dente, 2.0) + 0.16 * h21(vec2(dente, id)) * step(0.5, b) * step(q, largo * 0.50);
		r.x = max(r.x, alta * su);
		vec2 f = vec2((x - largo * 0.12) * 6.2831853 / fitte, y - alta * (0.36 + 0.25 * a));
		r.y = max(r.y, step(0.66, a) * smoothstep(0.0024, 0.0010, max(abs(f.x) * 1.5, abs(f.y) * 0.8)));
	}
	return r;
}

// Il profilo di una catena lontana: a che altezza (seno dell'angolo) finisce nella direzione `az`. `g` è la stessa direzione sul cerchio: i rumori letti
// lì si richiudono da soli, senza taglio dietro le spalle. `fitte`: quante cime tutto intorno.
float catena(float az, vec2 g, float fitte, float seme, float alta) {
	float p;
	if (monti_forma < 0.5) {
		// pilastri tondi dai fianchi a picco, uno per casella, con dei vuoti in mezzo
		float n = (az / 6.2831853 + 0.5) * fitte, su = 0.0;
		for (int k = -1; k <= 1; k++) {
			float id = mod(floor(n) + float(k) + fitte, fitte);
			float a = h21(vec2(id, seme)), b = h21(vec2(id, seme + 3.0)), c = h21(vec2(id, seme + 9.0));
			float largo = 0.20 + 0.36 * b;
			float q = abs(fract(n) - float(k) - 0.15 - 0.7 * a) + (rum(vec2(id * 7.0 + fract(n) * 11.0, seme)) - 0.5) * 0.07;
			su = max(su, step(0.22, c) * (0.30 + 0.70 * c) * smoothstep(largo, largo * 0.60, q) * (0.88 + 0.12 * cos(q / largo * 1.6)));
		}
		// in cima un orlo mosso: gli alberi, visti da qui
		p = 0.10 + 0.14 * rum(g * fitte * 0.45 + seme) + 0.84 * su + 0.05 * su * rum(vec2(n * 23.0, seme));
	} else {
		float spigolo = monti_forma < 2.5 ? 1.0 : 0.0;
		float a = rum(g * fitte * 0.20 + seme), b = 1.0 - abs(2.0 * rum(g * fitte * 0.55 + seme + 4.0) - 1.0), c = 1.0 - abs(2.0 * rum(g * fitte * 1.5 + seme + 8.0) - 1.0);
		p = 0.14 + mix(0.52, 0.34, spigolo) * a + mix(0.30, 0.46, spigolo) * b * mix(b, 1.0, spigolo) * (0.35 + 0.65 * a) + mix(0.06, 0.12, spigolo) * c;
	}
	return p * alta;
}

// Un rumore a scalini: sta fermo e poi scatta, come la roccia che si rompe a blocchi.
float gradini(vec2 p, float n) {
	float v = rum(p) * n;
	return (floor(v) + smoothstep(0.30, 0.70, fract(v))) / n;
}

// I tavolati della Distesa: larghi e bassi o stretti e alti, a picco, con la cornice di roccia dura che sporge, a volte una spalla più bassa, e il pietrisco ai
// piedi; in mezzo, il vuoto e le colline. Come quelli scolpiti che hanno davanti: dipinti con fianchi a squadra e righe dritte parevano lastre di vetro.
// Rende: quanto c'è roccia in quel punto, a che altezza finisce, quanto è chiara.
vec3 tavolati(float az, vec2 g, float y, float fitte, float seme, float alta) {
	float celle = floor(fitte * 0.36), n = (az / 6.2831853 + 0.5) * celle;
	float cima = (0.05 + 0.13 * rum(g * fitte * 0.5 + seme) + 0.03 * rum(g * fitte * 2.1 + seme)) * alta;
	float dentro = smoothstep(-0.0006, 0.0014, cima - y), chiara = 1.0;
	for (int k = -1; k <= 1; k++) {
		float id = mod(floor(n) + float(k) + celle, celle);
		float a = h21(vec2(id, seme)), b = h21(vec2(id, seme + 3.0)), c = h21(vec2(id, seme + 9.0)), e = h21(vec2(id, seme + 5.0));
		float x = fract(n) - float(k) - 0.2 - 0.6 * a, q = abs(x), largo = mix(0.10, 0.44, b * (0.5 + 0.5 * b));
		float su = (0.10 + 0.85 * (0.44 + 0.42 * c) * (1.12 - 0.30 * b)) * alta;
		if (c < 0.16 || y > su || q > largo * 1.02 + 0.44) continue;
		su *= 1.0 - 0.060 * gradini(vec2(n * 9.0, seme + 1.0), 3.0) - 0.014 * rum(vec2(n * 46.0, seme + 4.0));            // la cima: piatta, ma rotta a blocchi
		float h = max(y, 0.0) / su, lato = x > 0.0 ? 7.0 : 0.0, w = (rum(vec2(x * 9.0, h * 3.0 + id)) - 0.5) * 0.05;
		float orlo = largo * (1.02 - 0.05 * h) - 0.045 * gradini(vec2(h * 4.2 + lato, id + seme), 2.0) - 0.008 * rum(vec2(h * 31.0 + lato, id + seme + 2.0));
		if (e > 0.38 && (fract(e * 7.0) > 0.5 ? x : -x) > 0.0) orlo *= mix(1.0, mix(0.40, 0.72, fract(e * 13.0)), smoothstep(0.58, 0.61, h + w * 0.6));
		float cornice = smoothstep(0.840, 0.856, h + w * 0.4), t = clamp(1.0 - h / 0.46, 0.0, 1.0), piede = pow(t, 1.7);
		orlo += 0.010 * cornice - 0.010 * smoothstep(0.74, 0.83, h) * (1.0 - cornice) + 0.30 * piede * (0.7 + 0.6 * b) + (rum(vec2(x * 23.0, seme + 8.0)) - 0.5) * 0.05 * t;
		float qui = smoothstep(-0.004, 0.004, orlo - q) * smoothstep(-0.0004, 0.0012, su - y);
		if (qui < 0.001) continue;
		// canaloni che scendono, strati, l'ombra sotto la cornice, il fianco verso il sole
		float canali = rum(vec2(x * 62.0 + w * 30.0, h * 1.6 + id)) * 0.65 + rum(vec2(x * 150.0, h * 3.0 + id)) * 0.35, liscio = smoothstep(0.0, 0.30, piede);
		float luce = 1.0 + ((canali - 0.5) * 0.42 * (1.0 - 0.65 * cornice) + (gradini(vec2(x * 3.0 + id * 9.0, h * 17.0 + w * 22.0), 3.0) - 0.5) * 0.13) * (1.0 - liscio);
		luce *= (1.0 - 0.20 * cornice - 0.12 * smoothstep(0.76, 0.84, h) * (1.0 - cornice)) * (1.0 + 0.05 * liscio) * (1.0 + 0.12 * clamp(x / max(orlo, 0.05), -1.0, 1.0));
		chiara = mix(chiara, luce, qui);
		cima = max(cima, su);
		dentro = max(dentro, qui);
	}
	return vec3(dentro, cima, chiara);
}

// Molte stelle fioche e poche vive, azzurre e qualcuna d'oro; le più grandi hanno il loro alone. (Tutte uguali sembravano polvere sullo schermo.)
vec3 strato_stelle(vec3 d, float fitte, float soglia) {
	vec2 g = d.xz / (abs(d.y) + 0.35) * fitte;
	vec2 id = floor(g);
	float chi = h21(id);
	if (chi < soglia) return vec3(0.0);
	float viva = pow(h21(id + 31.0), 7.0), q = length(fract(g) - vec2(h21(id + 7.0), h21(id + 13.0)) * 0.6 - 0.2);
	float luce = smoothstep(0.075 + 0.075 * viva, 0.0, q) * (0.16 + 1.9 * viva) + 0.22 * viva * smoothstep(0.45, 0.0, q) * smoothstep(0.45, 0.0, q);
	vec3 tinta = mix(vec3(0.66, 0.80, 1.0), vec3(1.0, 0.84, 0.62), step(0.80, h21(id + 3.0)));
	return tinta * luce * (0.72 + 0.28 * sin(TIME * (1.0 + chi * 3.0) + chi * 60.0));
}

// L'alone largo dell'astro. Con la sola corona stretta il cielo, a trenta gradi dalla luna, diventava nero quasi di colpo: la passata finale della notte
// (tenebra_post) porta a zero tutto ciò che sta sotto un ottavo di luce. Così invece si spegne piano, passando per il blu (o il viola, o il verde) della zona.
vec3 chiaro_di_luna(float ang) {
	vec3 della_notte = alto / max(max(alto.r, alto.g), max(alto.b, 0.001));          // e dalla parte opposta non è mai nero: il colore della della_notte di quel posto
	vec3 l = mix(basso * 1.6, astro, 0.40) * 0.20 * exp(-max(ang - grande, 0.0) * 1.05) + della_notte * 0.085 + astro * 0.010;
	return l * astro_forza * (1.0 - 0.8 * coperto);
}

#ifdef NUBI_ANTICHE
#include "res://shader/nubi_antiche.gdshaderinc"
#include "res://shader/monti_antichi.gdshaderinc"
#endif

// Il colore del cielo nella direzione `d` (di lunghezza 1).
vec3 cielo(vec3 d) {
	float y = d.y;
	float az = atan(d.z, d.x);
	vec3 col = mix(basso, alto, pow(smoothstep(-0.05, 0.75, y), 0.7));
	vec3 a = normalize(astro_dir);
	vec3 s = normalize(sole_dir);
	float ang = acos(clamp(dot(d, a), -1.0, 1.0));
	float ang_s = acos(clamp(dot(d, s), -1.0, 1.0));
	col += chiaro_di_luna(ang);
	// alba e tramonto: una fascia calda sull'orizzonte, più viva dalla parte del sole
	if (orizzonte_forza > 0.01) {
		float verso = 0.3 + 0.7 * pow(max(0.0, dot(normalize(d.xz + 1e-5), normalize(s.xz + 1e-5))) * 0.5 + 0.5, 2.0);
		col = mix(col, orizzonte, orizzonte_forza * verso * exp(-max(y, 0.0) * 4.5));
		col += orizzonte * orizzonte_forza * exp(-ang_s * 3.0) * 0.35;
	}
	// stelle
	if (stelle > 0.01) {
		vec3 st = strato_stelle(d, 40.0, 0.70) * 1.25 + strato_stelle(d, 110.0, 0.72) * 0.75;
		col += st * stelle * smoothstep(0.02, 0.3, y);
	}
	// galassia a spirale, alta nel cielo dalla parte opposta all'astro
	if (galassia > 0.01) {
		vec3 gc = normalize(vec3(-a.x * 0.7, 0.75, -a.z * 0.7));
		vec3 g1 = normalize(cross(gc, vec3(0.0, 1.0, 0.0)));
		vec3 g2 = cross(gc, g1);
		vec2 gp = vec2(dot(d, g1), dot(d, g2));
		float gr = length(gp);
		float ga = atan(gp.y, gp.x);
		float braccia = 0.5 + 0.5 * cos(ga * 2.0 - log(gr * 9.0 + 0.2) * 4.2 + TIME * 0.015);
		float polvere = fbm(gp * 7.0 + 3.0);
		float gi = exp(-gr * 3.4) * (0.2 + 0.8 * pow(braccia, 1.6)) * (0.5 + polvere) * smoothstep(0.0, 0.4, dot(d, gc));          // (tagliata di netto lasciava una riga dritta nel cielo)
		col += (nubi * 2.6 + vec3(0.25, 0.3, 0.6)) * gi * galassia;
		col += (nubi * 0.9 + basso * 0.5) * exp(-gr * 2.0) * 0.5 * galassia * smoothstep(-0.2, 0.4, dot(d, gc));          // il suo chiarore attorno
		col += vec3(1.0, 0.95, 1.0) * exp(-gr * 26.0) * galassia * step(0.0, dot(d, gc));
	}
	// aurora: cortine verticali che ondeggiano, di tutti i colori
	if (aurora > 0.01) {
		// i disegni girano su un cerchio (`giro`), non lungo l'angolo: con l'angolo, a ovest, dove da +180 si passa a -180, restava una riga dritta dall'orizzonte allo zenit
		vec2 giro = normalize(d.xz + 1e-5), lato = vec2(-giro.y, giro.x);
		float onda = fbm(giro * 1.4 + vec2(TIME * 0.02, 1.7)) * 2.0 - 1.0;
		float quota = y - 0.2 - onda * 0.13;
		float cortina = smoothstep(-0.12, 0.05, quota) * smoothstep(0.75, 0.1, quota);
		float fili = 0.45 + 0.55 * rum(giro * 26.0 + lato * onda * 3.0 + TIME * 0.12);
		float fasce = 0.35 + 0.65 * smoothstep(0.3, 0.75, fbm(giro * 2.6 + vec2(-TIME * 0.03, 4.0)));
		vec3 tono = 0.5 + 0.5 * cos(6.2832 * (az / PI + quota * 0.9 + vec3(0.0, 0.33, 0.67)));
		tono = mix(tono * tono, vec3(0.1, 0.9, 0.5), 0.25);
		col = mix(col, tono, clamp(cortina * fili * fasce * aurora * 0.85, 0.0, 0.9));
	}
	// il sole: disco e alone (le nubi gli passano davanti)
	if (sole_forza > 0.01) {
		float disco = smoothstep(0.05, 0.043, ang_s);
		col += sole_col * sole_forza * (disco * 1.6 + exp(-ang_s * 9.0) * 0.55 + exp(-ang_s * 2.6) * 0.22);
	}
	// l'astro della notte
	if (astro_forza > 0.01) {
		vec3 t1 = normalize(cross(a, vec3(0.0, 1.0, 0.0)));
		vec3 t2 = cross(a, t1);
		vec2 sul = vec2(dot(d, t1), dot(d, t2));
		vec2 giro = normalize(sul + 1e-5);
		float R = grande;
		vec3 con = col;
		if (tipo < 0.5) {
			float raggi = 0.7 + 0.6 * rum(giro * 3.0 + TIME * 0.06) + 0.3 * rum(giro * 12.0 - TIME * 0.15);
			float corona = exp(-max(ang - R, 0.0) * 7.5 / raggi);
			con = mix(con, astro * 1.5 + vec3(0.4, 0.25, 0.3) * corona, clamp(corona * 1.25, 0.0, 1.0));
			float orlo = R * (0.97 + 0.05 * rum(giro * 7.0 + 4.0));
			con = mix(con, vec3(0.02, 0.0, 0.03), smoothstep(orlo, orlo * 0.94, ang));
			con += astro * smoothstep(R * 0.16, 0.0, abs(ang - R * 1.02)) * 0.9;
		} else {
			con += astro * (exp(-max(ang - R, 0.0) * 6.5) * 0.5 + exp(-max(ang - R, 0.0) * 24.0) * 0.45);
			vec2 lp = sul / R;
			float mari = fbm(lp * 2.2 + 5.0);
			float crateri = smoothstep(0.62, 0.8, fbm(lp * 6.0 + 11.0)) * 0.22;
			vec3 luna = astro * (0.42 + 0.5 * smoothstep(0.3, 0.72, mari) - crateri) * (0.6 + 0.4 * sqrt(max(0.0, 1.0 - dot(lp, lp))));
			con = mix(con, luna, smoothstep(R, R * 0.97, ang));
		}
		col = mix(col, con, astro_forza);
	}
#ifdef NUBI_ANTICHE
	col = nubi_dipinte(d, col, ang, ang_s);
#else
	// nubi: sottili col sereno, un tetto chiuso col maltempo; il lato verso la luce è chiaro, l'altro in ombra
	vec2 uv = d.xz / (max(y, 0.0) + 0.25);
	vec2 q = uv * vec2(0.9, 2.2) + vec2(TIME * 0.01, 0.0);
	float n = fbm(q) * 0.65 + fbm(q * 2.7 + 5.0) * 0.35;
	float lo = mix(0.54, 0.2, coperto);
	float c = smoothstep(lo, lo + 0.26, n) * smoothstep(0.0, 0.22, y + 0.12 * coperto);
	vec3 verso_luce = sole_forza > astro_forza ? s : a;
	float n2 = fbm(q + verso_luce.xz * 0.35) * 0.65 + fbm((q + verso_luce.xz * 0.35) * 2.7 + 5.0) * 0.35;
	float lato = clamp(0.62 + (n - n2) * 2.4, 0.25, 1.0);
	float chiarore = exp(-ang * 2.2) * astro_forza + exp(-ang_s * 2.2) * sole_forza * 0.6;
	vec3 nube = nubi * (lato * mix(1.0, 0.62, coperto) + 1.3 * chiarore);
	nube += chiaro_di_luna(ang) * 0.7;          // davanti al cielo blu della notte, lontano dalla luna, erano strisce di fumo nero
	nube = mix(nube, orizzonte * 1.15, orizzonte_forza * 0.55 * (1.0 - coperto) * exp(-max(y, 0.0) * 2.0));
	nube += vec3(0.8, 0.86, 1.0) * lampo * (0.5 + 0.9 * n);
	col = mix(col, nube, c * mix(0.62, 0.97, coperto));
#endif
	col += vec3(0.5, 0.55, 0.7) * lampo * 0.25;
	// tre catene di monti in fondo, dalla più lontana: ognuna più bassa e più scura di quella dietro, coi piedi persi nella foschia. Prendono il colore
	// dell'aria che hanno davanti (il cielo di quel punto senza stelle né nubi): chiare dalla parte della luna e del sole, blu dall'altra
#ifdef NUBI_ANTICHE
	if ((monti > 0.01 || guglie_forza > 0.01) && y < 0.41) {
#else
	if (monti > 0.01 && y < 0.25) {
#endif          // (anche sotto l'orizzonte: guardando dall'alto, fra la terra e i monti restava una fetta di cielo)
		vec2 g = normalize(d.xz + 1e-5);
		vec3 aria = mix(basso, alto, pow(smoothstep(-0.05, 0.75, max(y, 0.0)), 0.7) * 0.5);
		aria = mix(aria, orizzonte, orizzonte_forza * 0.45 * exp(-max(y, 0.0) * 4.5));
		aria += chiaro_di_luna(ang) * 0.75 + astro * astro_forza * exp(-max(ang - grande, 0.0) * 6.5) * 0.36 + sole_col * sole_forza * exp(-ang_s * 2.6) * 0.16;
#ifdef NUBI_ANTICHE
		col = monti_dipinti(d, col, aria);
#else
		vec3 pietra = alto * 0.5;
		for (int k = 0; k < 3; k++) {
			float q = float(k), alta = (0.225 - 0.052 * q) * monti, giro = q * 1.3;
			vec2 verso = vec2(g.x * cos(giro) - g.y * sin(giro), g.x * sin(giro) + g.y * cos(giro));
			float cima, dentro, chiara = 0.92 + 0.16 * rum(vec2(az * (95.0 - 20.0 * q), y * 24.0 + q * 5.0));                 // canaloni appena accennati
			if (monti_forma > 0.5 && monti_forma < 1.5) {
				vec3 t = tavolati(az + giro, verso, y, 44.0 - 7.0 * q, 3.0 + 11.0 * q, alta);
				dentro = t.x; cima = t.y; chiara = t.z;
			} else {
				cima = catena(az + giro, verso, 44.0 - 7.0 * q, 3.0 + 11.0 * q, alta);
				dentro = smoothstep(-0.0006, 0.0018, cima - y);
			}
			if (dentro > 0.001) {
				float su = smoothstep(0.0, 0.8, y / max(cima, 0.01));
				// (di notte più chiare e coi piedi più persi: la catena vicina usciva nera, dietro a rocce vere che la nebbia fa già del colore del cielo)
				vec3 m = mix(aria, pietra, (0.30 + 0.17 * q) * (1.0 - 0.40 * astro_forza) * (0.35 + 0.65 * su));
				m *= chiara;
				if (monti_forma > 0.5 && monti_forma < 1.5) m *= vec3(1.05, 0.87, 1.00);                 // arenaria rosata, a mezza via fra i tavolati veri e il cielo: il giallo dell'aria, scurito, diventava verde oliva
				if (monti_forma > 2.5) {
					float neve = smoothstep(0.42, 0.62, y / alta + (rum(g * 70.0 + q * 9.0) - 0.5) * 0.22 + (rum(vec2(az * 130.0, y * 60.0)) - 0.5) * 0.12);
					m = mix(m, mix(aria, vec3(1.0), 0.55) * sole_forza + (aria * 1.5 + astro * 0.10) * (1.0 - sole_forza), neve * (0.5 + 0.12 * q));
				}
				col = mix(col, mix(m, foschia, (0.45 + 0.35 * astro_forza) * (1.0 - su)), dentro);
			}
		}
#endif
	}
#ifndef NUBI_ANTICHE
	// le torri di una città lontana, velate dall'aria come i monti che hanno attorno (nello stile antico le dipinge monti_antichi.gdshaderinc)
	if (guglie_forza > 0.01 && y < 0.2) {
		vec3 aria = mix(basso, alto, 0.10 + 0.5 * max(y, 0.0)) + chiaro_di_luna(ang) * 0.75 + astro * astro_forza * exp(-max(ang - grande, 0.0) * 6.5) * 0.30 + sole_col * sole_forza * exp(-ang_s * 2.6) * 0.14;
		for (int k = 0; k < 2; k++) {
			float q = float(k);
			vec2 t = guglie(az + q * 0.9, y, 23.0 - 6.0 * q, 7.0 - 5.0 * q);
			float cima = t.x * (0.75 + 0.45 * q) * guglie_forza, dentro = smoothstep(-0.0005, 0.0012, cima - y);
			vec3 m = mix(aria, alto * 0.35, (0.42 + 0.26 * q) * (0.45 + 0.55 * smoothstep(0.0, 0.05, y)));
			col = mix(col, m + astro * astro_forza * t.y * 0.9, dentro);
		}
	}
#endif
#ifdef NUBI_ANTICHE
	// la nebbia fitta vela il cielo con la stessa aria che mette davanti alla terra (con la foschia sola, di notte e col tempo brutto, i monti erano chiari sotto un cielo nero)
	col = mix(col, velo_cielo, min(foschia_forza * mix(0.97, 0.34, smoothstep(0.02, 0.62, y)), 0.985));          // (con la sabbia `foschia_forza` passa 1: si mangia anche le nubi)
#else
	col = mix(col, foschia, min(foschia_forza, 1.0) * mix(0.95, 0.45, smoothstep(0.0, 0.7, y)));
#endif
	return col;
}

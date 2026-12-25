shader_type spatial;
// Il materiale delle forme scolpite dei tre Esattori (tools/effetti/esattori.py), nello stile antico: quadretti, pochi toni, luce a gradini. Colori dei vertici: R quanta luce arriva
// nelle pieghe, G = 0 il secondo materiale (ottone), B gli spigoli, A = 0 il terzo.
// `tipo`: 0 lacca e ferro · 1 maschera di legno dipinto · 2 stoffa (UV) · 3 bronzo di campana, scritto · 4 roccia, e il vuoto dove A = 0 · 5 capelli (UV) · 6 carta di lanterna · 7 paglia · 8 legno laccato scrostato · 9 seta scolpita
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/esattori.gdshaderinc"

uniform int tipo = 0;
uniform vec3 colore : source_color = vec3(0.80, 0.78, 0.76);
uniform vec3 colore_b : source_color = vec3(0.5, 0.05, 0.05);    // il disegno: il trucco, il broccato, la patina, la ruggine
uniform vec3 oro : source_color = vec3(0.46, 0.30, 0.11);
uniform vec3 terzo : source_color = vec3(0.5, 0.02, 0.03);
uniform float terzo_luce = 0.0;
uniform vec3 acceso : source_color = vec3(1.0, 0.45, 0.12);      // quello che arde dentro: crepe, scritte, l'interno
uniform float forza = 1.0;
uniform float dentro = 0.0;                                      // quanto arde il rovescio (le maschere viste dai buchi)
uniform vec3 bordo_col : source_color = vec3(0.45, 0.50, 0.62);
uniform float bordo = 0.25;
uniform float misura = 1.0;                                      // quanti metri veri è un metro della forma
uniform vec2 broccato = vec2(26.0, 12.0);                        // quante volte si ripete il disegno, attorno e in lungo
uniform vec2 telo = vec2(20.0, 10.0);                            // quanti metri è la stoffa, attorno e in lungo
uniform float grana = 1.3;                                       // il rumore grande, a metro: i colossi lo vogliono largo, sennò da lontano frigge
uniform float chiaro = 0.035;                                    // quanto si vede da sé: i più grandi, senza, di notte sono solo una sagoma
uniform float vento = 0.0;
uniform float ritmo = 1.0;
uniform bool a_tanti = false;                                    // MultiMesh: INSTANCE_CUSTOM = (caso, maschera, chiaro, fase)

varying vec3 suo;
varying vec3 nsuo;
varying vec3 mondo;
varying vec4 mio;

void vertex() {
	mio = a_tanti ? INSTANCE_CUSTOM : vec4(0.37, 0.0, 0.5, 0.0);
	suo = VERTEX * misura;
	nsuo = NORMAL;
	if (vento > 0.0) {
		float q = pow(UV.y, 1.5) * vento, f = TIME * ritmo + mio.x * 20.0;
		VERTEX += NORMAL * q * (sin(f * 1.15 + UV.y * 7.0 + UV.x * 13.0) * 0.55 + sin(f * 0.63 - UV.y * 4.0 + UV.x * 25.0) * 0.45);
		VERTEX.x += q * 0.55 * sin(f * 0.50 + UV.y * 3.0);
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Una linea sul volto della maschera: distanza da un tratto, nel piano.
float riga(vec2 g, vec2 a, vec2 b) { vec2 v = b - a; return length(g - a - v * clamp(dot(g - a, v) / dot(v, v), 0.0, 1.0)); }

void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	vec3 sq = a_quadri(suo), p = sq + mio.x * 31.0, n = normalize(nsuo);
	vec2 uv = a_quadri_uv(UV, quadro / telo);
	float pieghe = a_scatti(COLOR.r, 9.0), al = step(COLOR.g, 0.5), spigolo = COLOR.b, tre = step(COLOR.a, 0.5);
	if (tipo == 2 || tipo == 5) tre = 0.0;
	// quanti metri copre un punto dello schermo: i disegni più fini di così si spengono
	float passo = max(length(dFdx(suo)), length(dFdy(suo)));
	float media = mix(fbm3(p * grana), 0.5, smoothstep(0.16, 0.40, passo * grana)), fine = mix(rum3(p * grana * 7.0), 0.5, smoothstep(0.045, 0.10, passo * grana)), grezzo = h31(sq * 3.7 + mio.x);
	float metallo = 0.0;
	vec3 c = colore, luce = vec3(0.0);
	if (tipo == 1) {
		// legno dipinto di bianco, vecchio di secoli: la pittura è saltata a scaglie, nelle pieghe c'è il fumo delle candele
		vec2 f = vec2(abs(sq.x), sq.y) / misura;
		float u = mio.y;
		vec3 pelle = u < 0.5 ? vec3(0.44, 0.33, 0.19) : (u < 1.5 ? vec3(0.50, 0.40, 0.26) : (u < 2.5 ? colore : (u < 3.5 ? colore_b * 1.05 : vec3(0.36, 0.38, 0.33))));
		c = (a_tanti ? pelle : colore) * (0.78 + 0.36 * media) * mix(0.22, 1.0, smoothstep(0.12, 0.80, pieghe));
		if (a_tanti) {
			float occhio = length((f - vec2(0.155, 0.060)) * vec2(1.0, 1.4)), labbra = smoothstep(0.02, 0.0, length((f - vec2(0.0, -0.250)) * vec2(0.85, 1.25)) - (u > 1.5 && u < 2.5 ? 0.075 : 0.170));
			c = mix(c, vec3(0.015, 0.010, 0.012), smoothstep(0.045, 0.0, occhio - 0.100) * 0.75);
			c = mix(c, colore_b * 0.9, labbra * (u > 2.5 && u < 3.5 ? 0.0 : 0.85));
			if (u > 0.5 && u < 1.5) c = mix(c, colore_b, smoothstep(0.030, 0.015, riga(f, vec2(0.05, 0.17), vec2(0.27, 0.30))) * 0.9);
			if (u > 1.5 && u < 2.5) c = mix(c, vec3(0.02), smoothstep(0.045, 0.025, length((f - vec2(0.155, 0.285)) * vec2(0.55, 1.4))) * 0.75 + step(0.47, f.y + 0.35 * f.x * f.x) * 0.9);        // le ciglia finte, alte sulla fronte, e l'attaccatura
			c *= 0.70 + 0.55 * mio.z;
		}
		float saltata = smoothstep(0.60, 0.66, fbm3(p * 2.1 + 5.0) + 0.10 * (1.0 - pieghe) + 0.10 * spigolo);
		c = mix(c, vec3(0.105, 0.062, 0.034) * (0.6 + 0.8 * fine), saltata * 0.9);
		// le crepe: dentro c'è la brace
		vec2 v = celle(piano(p, n) * 0.95 + media * 0.8);
		float vera = smoothstep(0.50, 0.60, rum3(p * 0.42 + 11.0)), largo = 0.030 + quadro * 0.22;
		float crepa = smoothstep(largo, largo * 0.5, v.x) * vera;
		c = mix(c, vec3(0.020, 0.012, 0.010), crepa);
		luce += acceso * smoothstep(largo * 0.55, 0.0, v.x) * vera * forza * (1.1 + 0.7 * sin(TIME * 1.3 + p.y * 0.8));
	} else if (tipo == 2) {
		// il broccato: file di onde, e una nuvola ogni tanto; in fondo la stoffa è lisa, bruciata, sporca di terra
		vec2 g = uv * broccato, i = floor(g);
		g.x += 0.5 * mod(i.y, 2.0);
		vec2 f = fract(g) - 0.5;
		float sc = length(f - vec2(0.0, -0.5)), sq_ = 0.0;
		for (int k = 0; k < 4; k++) sq_ = max(sq_, smoothstep(0.060, 0.020, abs(sc - 0.22 - 0.21 * float(k))) * (k == 3 ? 1.0 : 0.55));
		vec2 m = fract(uv * broccato * 0.25 + vec2(0.5 * mod(floor(uv.y * broccato.y * 0.25), 2.0), 0.0)) - 0.5;
		float ra = length(m), an = atan(m.x, m.y), lobi = 0.035 * abs(cos(an * 2.5)), med = smoothstep(0.02, -0.01, ra - 0.29 - lobi), dis = smoothstep(0.034, 0.008, abs(ra - 0.25 - lobi)) + smoothstep(0.036, 0.008, abs(fract(ra * 7.0 - an / 6.2831853) - 0.5) / 7.0) * smoothstep(0.20, 0.17, ra);
		float lontano = smoothstep(0.9, 0.35, max(fwidth(UV.x * broccato.x), fwidth(UV.y * broccato.y)) * 2.0);
		c = mix(colore, colore_b, (sq_ * 0.55 * (1.0 - med)) * lontano) * (0.70 + 0.55 * fbm(uv * telo * 0.55));
		c = mix(c, oro * 0.85, clamp(dis, 0.0, 1.0) * med * lontano * 0.85);
		c *= mix(0.14, 1.05, smoothstep(0.10, 0.85, pieghe)) * (0.88 + 0.24 * grezzo);
		float sporco = smoothstep(0.55, 1.0, uv.y + 0.35 * (fbm(uv * telo * 0.35 + 3.0) - 0.5));
		c = mix(c, vec3(0.030, 0.020, 0.014), sporco * 0.75);
		float liso = uv.y + 0.055 * rum(vec2(uv.x * telo.x * 1.1, 2.0)) + 0.030 * rum(vec2(uv.x * telo.x * 4.0, 7.0));
		if (liso > 1.025) discard;
		luce += acceso * forza * smoothstep(0.985, 1.025, liso) * (0.5 + 0.9 * rum(vec2(uv.x * telo.x * 2.0, TIME * 1.7)));
	} else if (tipo == 3) {
		// il bronzo: quasi nero, verde nelle pieghe, consumato sugli spigoli; nei riquadri le parole che gli hanno dato, a colonne, e ogni tanto una si accende
		float patina = clamp(smoothstep(0.42, 0.70, media) * 0.80 + smoothstep(0.80, 0.30, pieghe) * 0.6, 0.0, 1.0);
		c = mix(colore * (0.70 + 0.6 * fine), colore_b * (0.55 + 0.8 * media), patina) * mix(0.25, 1.0, smoothstep(0.05, 0.75, pieghe));
		c = mix(c, oro, smoothstep(0.45, 0.95, spigolo) * 0.5);
		metallo = 0.7 * (1.0 - patina);
		float r = length(suo.xz), ang = atan(suo.x, suo.z), alto = suo.y / misura;
		if (r > 2.0 && alto > 4.4 && alto < 7.0 && !(fract(ang / 1.5707963 + 0.5) < 0.07 || fract(ang / 1.5707963 + 0.5) > 0.93)) {
			vec2 g = vec2(ang * 28.0 / 6.2831853, (6.85 - alto) / 0.80), i = floor(g);
			float quale = i.x * 7.0 + i.y * 13.0, d = segno((floor(fract(g) * 18.0) + 0.5) / 18.0 * 1.24 - 0.12, quale), inc = step(d, 0.0);
			float onda = smoothstep(0.86, 1.0, sin(TIME * 0.55 * ritmo + i.y * 0.7 + h21(i) * 6.28 + i.x * 0.35));
			c *= 1.0 - 0.80 * inc;
			luce += acceso * inc * forza * (0.18 + 3.2 * onda);
		}
	} else if (tipo == 4) {
		float strati = rum(vec2(p.y * 0.42 + 2.5 * rum3(p * 0.08), 3.0)), grande = fbm3(p * 0.075);
		c = mix(colore, colore_b, smoothstep(0.35, 0.70, grande)) * (0.50 + 0.62 * strati) * (0.74 + 0.30 * fine + 0.22 * grezzo);
		c *= mix(0.16, 1.0, smoothstep(0.10, 0.80, pieghe));
		c = mix(c, c * 1.7 + 0.012, smoothstep(0.45, 0.95, spigolo));
		vec2 v = celle(piano(p, n) * 0.115 + grande * 2.2 + 0.25 * media);
		float vera = smoothstep(0.55, 0.68, rum3(p * 0.075 + 4.0)), largo = 0.018 + max(passo, quadro * 0.6) * 0.16;
		luce += acceso * smoothstep(largo, 0.0, v.x) * vera * forza * (0.6 + 0.45 * sin(TIME * 0.8 + p.y * 0.25));
	} else if (tipo == 5) {
		// capelli: ciocche per il lungo, sfrangiate in punta
		float ci = UV.x * 9.0 + mio.x * 40.0 + 0.6 * sin(UV.y * 9.0 + mio.x * 20.0), filo = rum(vec2(floor(ci * 4.0) * 1.7, UV.y * 5.0)), punta = 0.72 + 0.30 * h21(vec2(floor(ci), floor(mio.x * 400.0 + UV.x * 0.01)));
		if (uv.y > punta || (abs(UV.x - 0.5) > 0.42 && filo > 0.45)) discard;
		c = mix(colore, colore_b, smoothstep(0.45, 0.95, uv.y)) * (0.35 + 0.95 * filo) * (0.80 + 0.35 * grezzo);
		c *= mix(0.45, 1.0, smoothstep(0.0, 0.5, fract(ci)) * smoothstep(1.0, 0.6, fract(ci)));
		metallo = 0.25;
	} else if (tipo == 6) {
		// carta oleata su stecche, con la candela dietro; un segno grande, nero, davanti e dietro
		float alto = clamp(-suo.y / misura / 2.5, 0.0, 1.0), cuore = pow(clamp(1.0 - abs(alto - 0.62) * 1.7, 0.0, 1.0), 1.5), trema = 0.82 + 0.18 * rum(vec2(TIME * 7.0 + mio.x * 50.0, mondo.x));
		vec2 g = vec2(sq.x * sign(suo.z) / misura / 1.15 + 0.5, (-sq.y / misura - 0.80) / 1.25);
		float s = step(0.0, g.x) * step(g.x, 1.0) * step(0.0, g.y) * step(g.y, 1.0) * step(segno(g, floor(mio.x * 77.0)), 0.0);
		c = mix(vec3(0.42, 0.26, 0.11), vec3(0.010), s) * (0.65 + 0.4 * media);
		luce += acceso * forza * (0.35 + 1.9 * cuore) * trema * (1.0 - 0.94 * s) * (0.75 + 0.4 * media);
	} else if (tipo == 7) {
		float ff = rum3(p * vec3(11.0, 3.0, 11.0));
		c = mix(colore, colore_b, smoothstep(0.35, 0.8, media)) * (0.45 + 0.9 * ff) * mix(0.18, 1.0, smoothstep(0.05, 0.75, pieghe));
	} else if (tipo == 8) {
		// lacca rossa di un santuario di cui nessuno si occupa più: se ne va a scaglie, sotto il legno è grigio
		float ff = rum3(p * vec3(1.6, 0.22, 1.6)), via = smoothstep(0.46, 0.54, fbm3(p * vec3(0.24, 0.10, 0.24) + 3.0) + 0.25 * (1.0 - pieghe) - 0.05 + 0.15 * spigolo);
		c = mix(colore * (0.65 + 0.6 * media), colore_b * (0.45 + 0.9 * ff), via) * mix(0.20, 1.0, smoothstep(0.05, 0.75, pieghe)) * (0.82 + 0.3 * grezzo);
	} else if (tipo == 9) {
		// seta pesante, scolpita: liscia, con un filo di trama e il bordo di ogni veste un poco più chiaro
		c = mix(colore, colore_b, smoothstep(0.42, 0.62, media)) * mix(0.16, 1.0, smoothstep(0.05, 0.80, pieghe)) * (0.92 + 0.12 * step(0.5, fract(sq.y * 2.4 + 0.5 * floor(sq.x * 2.4))));
		c = mix(c, c * 1.7 + 0.008, smoothstep(0.45, 0.90, spigolo));
	} else {
		// lacca nera e ferro: ruggine a chiazze, il filo delle lamelle consumato
		float rug = smoothstep(0.50, 0.68, media + 0.25 * (1.0 - pieghe));
		c = mix(colore * (0.70 + 0.5 * fine), colore_b * (0.45 + 0.9 * fine), rug * 0.80) * mix(0.18, 1.0, smoothstep(0.05, 0.80, pieghe));
		c = mix(c, c * 2.0 + 0.030, smoothstep(0.35, 0.85, spigolo) * (1.0 - rug));
		metallo = 0.6 * (1.0 - rug);
	}
	// l'ottone vecchio e il terzo materiale
	vec3 co = oro * (0.60 + 0.55 * fine) * mix(0.22, 1.0, smoothstep(0.05, 0.80, pieghe)) * mix(1.0, 0.45, smoothstep(0.52, 0.70, media));
	c = mix(c, co, al);
	metallo = mix(metallo, 0.9, al);
	luce *= 1.0 - al;
	if (tre > 0.5) {
		metallo = 0.0;
		if (tipo == 4 || tipo == 3) {
			c = vec3(0.0);
			luce = tipo == 4 ? vuoto(normalize(a_quadri(mondo) - CAMERA_POSITION_WORLD), TIME) * (0.5 + 0.5 * forza) : acceso * forza * (1.0 + 0.8 * sin(TIME * 2.1 + floor(atan(suo.x, suo.z) * 1.91) * 2.4));
		} else {
			c = terzo * mix(0.25, 1.0, smoothstep(0.05, 0.8, pieghe)) * (0.75 + 0.45 * media);
			luce = terzo * terzo_luce;
		}
	}
	if (!FRONT_FACING && dentro > 0.0) {
		c *= 0.3;
		luce = acceso * dentro * (0.65 + 0.45 * fbm3(p * 2.0 + vec3(0.0, -TIME * 1.4, 0.0)));
		metallo = 0.0;
	}
	c += (c * 2.2 + 0.05) * lustro(NORMAL, VIEW) * metallo;
	float orlo = a_scatti(pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.6), 4.0);
	ALBEDO = pochi_toni(c, sq);
	ROUGHNESS = 1.0;
	EMISSION = luce + bordo_col * bordo * orlo * (0.30 + 0.70 * pieghe) * 0.55 + ALBEDO * chiaro + orlo_acceso(q);
}

void light() {
	float a = dot(NORMAL, LIGHT), l = a > 0.0 ? (0.30 + 0.70 * a) * ATTENUATION : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * 14.0 + 0.5) / 14.0;
}

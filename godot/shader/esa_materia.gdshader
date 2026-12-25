shader_type spatial;
// Il materiale delle forme scolpite dei tre Esattori (tools/effetti/esattori.py). Colori dei vertici: R quanta luce arriva nelle pieghe, G = 0 il secondo materiale (oro), B gli spigoli,
// A = 0 il terzo. `tipo`: 0 liscio · 1 porcellana, crepata e rimessa insieme con l'oro · 2 seta da teatro (UV della stoffa) · 3 bronzo di campana, scritto · 4 roccia, e il vuoto dove A = 0 · 5 piuma
render_mode diffuse_burley, cull_disabled;
#include "res://shader/esattori.gdshaderinc"

uniform int tipo = 0;
uniform vec3 colore : source_color = vec3(0.80, 0.78, 0.76);
uniform vec3 colore_b : source_color = vec3(0.5, 0.05, 0.05);    // il disegno: il trucco, il broccato, la patina
uniform vec3 oro : source_color = vec3(0.95, 0.62, 0.22);
uniform vec3 terzo : source_color = vec3(0.5, 0.02, 0.03);
uniform float terzo_luce = 0.0;
uniform vec3 acceso : source_color = vec3(1.0, 0.45, 0.12);      // quello che arde dentro: crepe, scritte, l'interno
uniform float forza = 1.0;
uniform float dentro = 0.0;                                      // quanto arde il rovescio (le maschere viste dai buchi)
uniform vec3 bordo_col : source_color = vec3(0.55, 0.65, 1.0);
uniform float bordo = 0.35;
uniform float misura = 1.0;                                      // quanti metri veri è un metro della forma
uniform vec2 broccato = vec2(26.0, 12.0);                        // quante volte si ripete il disegno, attorno e in lungo
uniform float grana = 1.3;                                       // il rumore grande, a metro: i colossi lo vogliono largo, sennò da lontano frigge
uniform float vento = 0.0;
uniform float ritmo = 1.0;
uniform bool a_tanti = false;                                    // MultiMesh: INSTANCE_CUSTOM = (caso, umore, chiaro, fase)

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

void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	vec3 p = suo + mio.x * 31.0;
	float pieghe = COLOR.r, al = 1.0 - COLOR.g, spigolo = COLOR.b, tre = 1.0 - COLOR.a;
	if (tipo == 2 || tipo == 5) tre = 0.0;
	// quanti metri copre un punto dello schermo: i disegni più fini di così si spengono
	float passo = max(length(dFdx(suo)), length(dFdy(suo)));
	float media = mix(fbm3(p * grana), 0.5, smoothstep(0.16, 0.40, passo * grana)), fine = mix(rum3(p * grana * 7.0), 0.5, smoothstep(0.045, 0.10, passo * grana)), ruvida = 0.6, met = 0.0;
	vec3 c = colore, luce = vec3(0.0);
	float alza = 0.0;
	if (tipo == 1) {
		c = colore * (0.90 + 0.16 * media) * mix(vec3(0.62, 0.60, 0.72), vec3(1.0), smoothstep(0.15, 0.75, pieghe));
		// il trucco delle maschere: ogni umore il suo. Le misure sono quelle di _faccia (alta uno)
		if (a_tanti) {
			vec2 f = vec2(abs(suo.x), suo.y) / misura;
			float u = mio.y;
			float occhio = length((f - vec2(0.155, 0.075)) * vec2(1.0, 1.35)), fronte = smoothstep(0.050, 0.030, abs(f.x - 0.035 - 0.11 * (f.y - 0.12))) * step(0.12, f.y);
			float fiamma = smoothstep(0.02, -0.02, occhio - 0.135 - 0.055 * sin(atan(f.y - 0.075, f.x - 0.155) * 7.0 + u * 2.0));
			float guancia = smoothstep(0.115, 0.095, length(f - vec2(0.225, -0.110))), bocca = smoothstep(0.02, -0.01, length((f - vec2(0.0, -0.250)) * vec2(0.80, 1.0)) - 0.190), mento = smoothstep(-0.36, -0.40, f.y);
			float dip = u < 0.5 ? max(fiamma, bocca) : (u < 1.5 ? max(guancia, bocca * 0.8) : (u < 2.5 ? max(smoothstep(0.03, 0.0, abs(f.x - 0.155) - 0.022) * step(f.y, 0.06), bocca * 0.6) : (u < 3.5 ? max(fronte, mento) : max(fiamma, max(mento, fronte)))));
			vec3 tinta = mix(colore_b, vec3(0.012, 0.010, 0.016), step(0.62, fract(mio.x * 7.3)));
			if (fract(mio.x * 3.7) > 0.80) { vec3 s = c; c = tinta * 1.1; tinta = s; }
			c = mix(c, tinta, clamp(dip, 0.0, 1.0) * (0.88 + 0.12 * fine));
			c *= 0.75 + 0.5 * mio.z;
		}
		// la cavillatura dello smalto, e le crepe grandi riempite d'oro: dentro si vede il fuoco
		vec2 v = celle(piano(p, nsuo) * 1.15 + media * 0.8);
		float vera = smoothstep(0.46, 0.56, rum3(p * 0.42 + 11.0)), largo = 0.034 + fwidth(v.x) * 0.8, filo = smoothstep(largo, largo * 0.35, v.x) * vera;
		c = mix(c, oro, filo);
		luce += acceso * smoothstep(largo * 0.45, 0.0, v.x) * vera * forza * (1.6 + 1.1 * sin(TIME * 1.3 + p.y * 0.8));
		met = filo * 0.8;
		ruvida = mix(0.20, 0.34, filo);
		alza = -filo * 0.4;
	} else if (tipo == 2) {
		// il broccato: file di scaglie, e una nuvola d'oro ogni tanto. Il filo prende luce di sbieco
		vec2 g = UV * broccato, i = floor(g);
		g.x += 0.5 * mod(i.y, 2.0);
		vec2 f = fract(g) - 0.5;
		float sc = length(f - vec2(0.0, -0.5)), sq = 0.0;
		for (int k = 0; k < 4; k++) sq = max(sq, smoothstep(0.045, 0.015, abs(sc - 0.22 - 0.21 * float(k))) * (k == 3 ? 1.0 : 0.55));
		vec2 m = fract(UV * broccato * vec2(0.25, 0.25) + vec2(0.5 * mod(floor(UV.y * broccato.y * 0.25), 2.0), 0.0)) - 0.5;
		float ra = length(m), an = atan(m.x, m.y), lobi = 0.035 * abs(cos(an * 2.5)), med = smoothstep(0.02, -0.01, ra - 0.29 - lobi), dis = smoothstep(0.026, 0.0, abs(ra - 0.25 - lobi)) + smoothstep(0.030, 0.0, abs(fract(ra * 7.0 - an / 6.2831853) - 0.5) / 7.0) * smoothstep(0.20, 0.17, ra);
		float lontano = smoothstep(0.9, 0.35, max(fwidth(UV.x * broccato.x), fwidth(UV.y * broccato.y)) * 2.0);
		c = mix(colore, colore_b, (sq * 0.55 * (1.0 - med)) * lontano + 0.10 * media);
		c = mix(c, oro * 0.75, clamp(dis, 0.0, 1.0) * med * lontano * 0.9);
		met = clamp(dis, 0.0, 1.0) * med * lontano * 0.6;
		c *= mix(vec3(0.16, 0.13, 0.20), vec3(1.05), smoothstep(0.10, 0.85, pieghe));
		ruvida = 0.52;
		luce += acceso * forza * pow(1.0 - pieghe, 2.0) * 0.5 * smoothstep(0.35, 1.0, UV.y);
	} else if (tipo == 3) {
		// il bronzo: verde nelle pieghe, lustro sugli spigoli; nei riquadri le parole che gli hanno dato, a colonne, e ogni tanto una si accende
		float patina = clamp(smoothstep(0.42, 0.70, media) * 0.75 + smoothstep(0.80, 0.30, pieghe) * 0.8, 0.0, 1.0) * (1.0 - 0.7 * smoothstep(0.4, 0.9, spigolo));
		c = mix(colore * (0.75 + 0.5 * fine), colore_b * (0.65 + 0.7 * media), patina);
		c = mix(c, oro, smoothstep(0.45, 0.95, spigolo) * 0.55);
		met = mix(0.88, 0.10, patina);
		ruvida = mix(0.32, 0.86, patina);
		float r = length(suo.xz), ang = atan(suo.x, suo.z), alto = suo.y / misura;
		if (r > 2.0 && alto > 3.9 && alto < 7.0 && !(fract(ang / 1.5707963 + 0.5) < 0.07 || fract(ang / 1.5707963 + 0.5) > 0.93)) {
			vec2 g = vec2(ang * 32.0 / 6.2831853, (6.85 - alto) / 0.62), i = floor(g);
			float quale = i.x * 7.0 + i.y * 13.0, d = segno(fract(g) * 1.24 - 0.12, quale), es = fwidth(g.x) + 0.02, inc = smoothstep(es, -es, d);
			float onda = smoothstep(0.86, 1.0, sin(TIME * 0.55 * ritmo + i.y * 0.7 + h21(i) * 6.28 + i.x * 0.35));
			c *= 1.0 - 0.75 * inc;
			alza -= inc;
			luce += acceso * inc * forza * (0.35 + 5.0 * onda);
		}
	} else if (tipo == 4) {
		float strati = rum(vec2(p.y * 0.42 + 2.5 * rum3(p * 0.08), 3.0)), grande = fbm3(p * 0.075);
		c = mix(colore, colore_b, smoothstep(0.35, 0.70, grande)) * (0.55 + 0.55 * strati) * (0.80 + 0.35 * fine);
		c *= mix(0.22, 1.0, smoothstep(0.10, 0.80, pieghe));
		c = mix(c, c * 1.7 + 0.02, smoothstep(0.45, 0.95, spigolo));
		vec2 v = celle(piano(p, nsuo) * 0.115 + grande * 2.2 + 0.25 * media);
		float vera = smoothstep(0.52, 0.66, rum3(p * 0.075 + 4.0)), largo = 0.018 + passo * 0.16;
		luce += acceso * smoothstep(largo, 0.0, v.x) * vera * forza * (0.8 + 0.6 * sin(TIME * 0.8 + p.y * 0.25));
		ruvida = 0.92;
		alza = (media - 0.5) * 0.35 * smoothstep(0.12, 0.05, passo);
	} else if (tipo == 5) {
		float lato = abs(UV.x - 0.5) * 2.0, barba = 0.5 + 0.5 * sin(UV.y * 330.0 - lato * 16.0), tacca = smoothstep(0.80, 0.95, rum(vec2(UV.y * 60.0 - lato * 3.0, step(0.5, UV.x) * 9.0)));
		if (lato > 0.84 + 0.16 * barba || (lato > 0.12 && tacca > 0.5)) discard;
		float fascia = smoothstep(0.42, 0.50, abs(fract(UV.y * 15.0 - lato * 0.45) - 0.5) * 1.6), occhio = smoothstep(0.30, 0.10, length(vec2(lato * 0.6, (UV.y - 0.93) * 9.0)));
		c = mix(mix(colore, colore_b, fascia), oro, smoothstep(0.12, 0.05, lato));
		c = mix(c, acceso, occhio);
		luce += acceso * occhio * forza * 1.5;
		ruvida = 0.45;
	} else {
		c *= (0.85 + 0.25 * media) * mix(0.35, 1.0, pieghe);
		ruvida = 0.35;
	}
	// l'oro e il terzo materiale
	vec3 co = oro * (0.80 + 0.35 * fine) * mix(0.38, 1.0, pieghe);
	c = mix(c, co, al);
	met = mix(met, 0.92, al);
	ruvida = mix(ruvida, 0.27 + 0.14 * fine, al);
	luce *= 1.0 - al;
	luce += oro * al * 0.07 * forza;
	if (tre > 0.0) {
		if (tipo == 4 || tipo == 3) {
			c = mix(c, vec3(0.0), tre);
			met *= 1.0 - tre;
			luce = mix(luce, tipo == 4 ? vuoto(normalize(mondo - CAMERA_POSITION_WORLD), TIME) * (0.6 + 0.6 * forza) : acceso * forza * (1.7 + 1.3 * sin(TIME * 2.1 + floor(atan(suo.x, suo.z) * 1.91) * 2.4)), tre);
		} else {
			c = mix(c, terzo * mix(0.4, 1.0, pieghe), tre);
			met *= 1.0 - tre;
			ruvida = mix(ruvida, 0.12, tre);
			luce += terzo * terzo_luce * tre;
		}
	}
	if (!FRONT_FACING && dentro > 0.0) {
		c *= 0.3;
		luce = acceso * dentro * (0.75 + 0.35 * fbm3(p * 2.0 + vec3(0.0, -TIME * 1.4, 0.0)));
	}
	NORMAL = rilievo(NORMAL, VERTEX, alza, 0.03 * misura);
	float orlo = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.8);
	ALBEDO = c;
	METALLIC = met;
	ROUGHNESS = ruvida;
	SPECULAR = 0.45;
	EMISSION = luce + bordo_col * bordo * orlo * (0.35 + 0.65 * pieghe) + c * 0.03 + orlo_acceso(q);
}

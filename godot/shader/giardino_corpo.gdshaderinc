// Le cose scolpite del Giardino (forme: tools/effetti/sale_giardino.py). Lo stesso corpo per giardino.gdshader (pietra, luna, legno: solo il davanti) e giardino_foglie.gdshader (chi ha
// foglie vere, che si vedono da tutt'e due le parti).
// Colori dei vertici: R pieghe, G quanto si muove, B spigolo (sulle foglie vere la tinta), A la materia / 15. UV2: x un numero a caso, y = 1 le foglie e i petali veri.
// Dati della copia: x, y, z = il cerchio della porta a luna che taglia il pezzo (di lato, raggio, quota, in metri; raggio 0 = niente porta); w = quanto è accesa la sua scheggia (0 = come le altre).
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/giardino.gdshaderinc"

uniform sampler2D pelle_foglie : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pelle_luna : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grana : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cobalto : repeat_enable, filter_linear_mipmap_anisotropic;       // la pittura dei vasi (rosso = cobalto, verde = oro)
uniform vec3 pietra : source_color = vec3(0.47, 0.43, 0.38);
uniform vec3 verde : source_color = vec3(0.36, 0.36, 0.20);        // la foglia in luce
uniform vec3 verde2 : source_color = vec3(0.13, 0.14, 0.08);       // quella di sotto
uniform vec3 argento : source_color = vec3(0.52, 0.44, 0.28);      // le foglie secche
uniform vec3 fiore : source_color = vec3(0.60, 0.53, 0.44);
uniform vec3 luce : source_color = vec3(0.84, 0.86, 0.92);          // la luna, dove si è rotta
uniform vec3 cappello : source_color = vec3(0.42, 0.25, 0.17);     // i funghi
uniform vec3 cappello2 : source_color = vec3(0.30, 0.20, 0.25);    // quelli di un altro colore (dati della copia: x, dove y è 0)
uniform float accesa = 1.0;
uniform float luna_passo = 2.4;                                    // quanti metri copre la pelle di luna (di meno sui pezzi piccoli)
uniform float grande = 0.0;                                        // metri: quello che da vicino riempie lo schermo (mi_copre_grande)
uniform float vento = 0.035;
uniform float galleggia = 0.0;                                     // i pezzi che stanno per aria: quanto salgono e scendono, girando piano su se stessi (metri)

varying vec3 loc;
varying vec3 mondo;
varying vec3 nl;
varying vec4 chi;
varying flat int che;
varying flat float caso;
varying flat float vera;

void vertex() {
	chi = INSTANCE_CUSTOM;
	vec3 misura = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	che = int(COLOR.a * 15.0 + 0.5); caso = UV2.x; vera = UV2.y;
	if (galleggia > 0.0) {
		float q = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917))), g = TIME * (0.10 + 0.14 * q) * step(0.1, galleggia) + q * 40.0, cg = cos(g), sg = sin(g);
		mat3 gira_ = mat3(vec3(cg, 0.0, -sg), vec3(0.0, 1.0, 0.0), vec3(sg, 0.0, cg));
		VERTEX = gira_ * VERTEX; NORMAL = gira_ * NORMAL;
		VERTEX.y += galleggia * sin(TIME * (0.35 + 0.3 * q) + q * 17.0) / misura.y;
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.g > 0.01) {
		float f = dot(mondo.xz, vec2(0.41, 0.33));
		vec3 w = vec3(sin(TIME * 1.1 + f), 0.45 * sin(TIME * 1.9 + f * 2.3 + caso * 6.0), sin(TIME * 0.9 + f * 1.4)) + 0.5 * vec3(sin(TIME * 3.1 + caso * 40.0), cos(TIME * 2.7 + caso * 31.0), sin(TIME * 3.7 + caso * 23.0));
		VERTEX += w * vento * COLOR.g / misura;
	}
	loc = VERTEX * misura;
	nl = normalize(NORMAL / misura);
}

void fragment() {
	if (chi.y > 0.0 && length(vec2(loc.x - chi.x, loc.y - chi.z)) < chi.y) discard;
	if (mondo.y - origine.y > 0.40 && (grande > 0.0 ? mi_copre_grande(mondo, CAMERA_POSITION_WORLD, grande) : mi_copre(mondo, CAMERA_POSITION_WORLD))) discard;
	float pieghe = COLOR.r, orlo = smoothstep(0.52, 0.90, COLOR.b), ruvido = 0.85, metallo = 0.0, lustro = 0.05, buio = 1.0;          // buio: quanto resta in vista fra un lume e l'altro
	vec3 n0 = normalize(nl), gira = vec3(0.0), conca = vec3(0.0), c, propria = vec3(0.0), dietro = vec3(0.0);
	bool foglia_vera = vera > 0.5;
	if (che == 5) {
		float t, a;
		if (foglia_vera) { t = 0.62 + 0.38 * smoothstep(0.0, 0.22, abs(UV.x - 0.5)) - 0.18 * smoothstep(0.35, 0.0, UV.y); a = caso; }
		else { vec2 q = stesa(pelle_foglie, loc, n0, 1.6, gira); t = q.x; a = q.y; }
		c = mix(verde2, verde, clamp(t * 1.25 - 0.14 + 0.34 * (a - 0.5), 0.0, 1.0)) * (0.82 + 0.36 * a);
		c = mix(c, argento, smoothstep(0.74, 0.95, a) * 0.62 * smoothstep(0.35, 0.75, t));
		c = mix(c, c * vec3(1.62, 0.96, 0.46), 0.85 * smoothstep(0.48, 0.72, rum(loc.xy * 0.9 + mondo.xz * 0.21)));                      // a chiazze le foglie che seccano
		c *= mix(0.30, 1.0, pieghe) * (0.62 + 0.62 * rum(loc.xy * 0.55 + mondo.xz * 0.37 + 3.0));
		ruvido = 0.88; lustro = 0.03 * smoothstep(0.35, 0.8, t); dietro = c * 0.75; buio = 1.9;
	} else if (che == 1) {
		vec2 q = stesa(pelle_luna, loc, n0, luna_passo, gira);
		c = mix(vec3(0.030, 0.028, 0.028), vec3(0.215, 0.200, 0.180), smoothstep(0.24, 0.90, q.x) * (0.62 + 0.55 * rum3(loc * 2.3 / luna_passo))) * mix(0.36, 1.0, pieghe);          // pietra cenere: la luce non è sua, esce dalle rotture
		c = mix(c, vec3(0.30, 0.28, 0.25), orlo * 0.5); gira *= 1.45;
		ruvido = 0.72; lustro = 0.05;
		propria = luce * accesa * (0.006 + 0.014 * (1.0 - q.y) + 0.20 * orlo * orlo) * (0.5 + 0.9 * chi.w);
	} else if (che == 2) {
		vec2 q = stesa(pelle_luna, loc * 1.7 + 3.0, n0, luna_passo, gira);
		float v = rum3(loc * 5.0 / luna_passo * 2.4);
		c = vec3(0.34, 0.33, 0.33);
		float faccia = mix(0.50, 1.0, 0.5 + 0.5 * dot(n0, vec3(0.44, -0.62, 0.65)));                                                  // ogni faccia della rottura ha la sua luce: più forte di sotto
		propria = luce * accesa * (0.05 + 0.62 * q.x * q.x + 0.34 * v * v * v) * faccia * mix(0.70, 1.0, pieghe) * respira(fract(mondo.x * 0.013 + mondo.z * 0.017)) * (1.0 + 0.55 * chi.w);
		ruvido = 0.35; lustro = 0.2;
	} else if (che == 3) {
		c = mix(vec3(0.38, 0.235, 0.085), vec3(0.10, 0.11, 0.065), 0.7 * smoothstep(0.50, 0.74, rum3(loc * 6.0))) * mix(0.30, 1.0, pieghe); metallo = 0.70; ruvido = 0.48; lustro = 0.5;
	} else if (che == 4 || che == 7) {
		vec2 w = piano(loc, n0);
		float f = rum(vec2(w.x * 26.0, loc.y * 2.6 + caso * 9.0)) * 0.6 + rum(vec2(w.x * 60.0, loc.y * 7.0)) * 0.4;
		c = mix(vec3(0.052, 0.037, 0.028), vec3(0.185, 0.132, 0.094), smoothstep(0.25, 0.85, f)) * mix(0.35, 1.0, pieghe);
		c = mix(c, vec3(0.088, 0.096, 0.038), 0.55 * smoothstep(0.50, 0.75, rum(w * 1.7)) * clamp(n0.y * 0.7 + 0.6, 0.0, 1.0));
		gira = vec3(0.35 * (f - 0.5), 0.0, 0.0); ruvido = 0.9;
	} else if (che == 6) {
		float r = UV.y;
		c = mix(vec3(0.20, 0.10, 0.17), fiore, smoothstep(0.10, 0.62, r)) * (0.85 + 0.15 * cos((UV.x - 0.5) * 42.0));
		c = mix(c, vec3(0.135, 0.075, 0.040), (0.30 + 0.65 * rum(UV * 9.0 + caso * 20.0)) * max(smoothstep(0.72, 0.98, r), smoothstep(0.26, 0.48, abs(UV.x - 0.5)) * smoothstep(0.2, 0.6, r)));          // l'orlo bruciato dal gelo: tutti chiari erano di carta
		c *= mix(0.35, 1.0, pieghe); propria = mix(luce, fiore, 0.35) * accesa * (0.10 * smoothstep(0.75, 0.0, r) + 0.02) * pieghe; dietro = c * 0.6; ruvido = 0.6; lustro = 0.08;
		if (!foglia_vera) {                                                                                                                      // il bocciolo ancora chiuso: vinaccia al piede, rosa secca in punta, scuro fra un petalo e l'altro
			float giro_ = smoothstep(0.45, 0.95, pieghe);
			c = mix(vec3(0.085, 0.035, 0.075), vec3(0.36, 0.19, 0.19), smoothstep(0.10, 0.72, r)) * mix(0.22, 1.0, giro_); propria = vec3(1.0, 0.55, 0.38) * 0.035 * giro_ * smoothstep(0.75, 0.20, r); dietro = c;
		}
	} else if (che == 15) {
		// il glicine: in cima al grappolo i fiori aperti, chiari; in punta quelli ancora chiusi
		float t = COLOR.b, r = UV.y;
		vec2 q;
		if (fuori_dal_petalo(UV, q)) discard;
		vec3 e_lato, e_lungo; versi_uv(VERTEX, UV, e_lato, e_lungo);
		conca = mat3(INV_VIEW_MATRIX) * (e_lato * q.x * 0.75 + e_lungo * (q.y * 0.55 - 0.10)) * (1.0 - smoothstep(0.10, 0.30, fwidth(UV.y)));       // l'orlo si alza tutt'attorno
		// (prugna e sangue secco, coi grappoli che marciscono a chiazze: lilla, sotto i lumi, era il glicine di una cartolina)
		c = mix(vec3(0.140, 0.058, 0.098), vec3(0.046, 0.014, 0.040), smoothstep(0.05, 0.90, t + 0.25 * (caso - 0.5)));
		c = mix(c, vec3(0.245, 0.165, 0.150), 0.65 * smoothstep(0.84, 0.99, caso) + 0.30 * smoothstep(0.45, 0.0, r) * (1.0 - t));
		c = mix(c, vec3(0.120, 0.072, 0.034) * (0.6 + 0.8 * caso), 0.90 * smoothstep(0.46, 0.66, rum(loc.xy * 0.85 + mondo.xz * 0.31) + 0.22 * (caso - 0.5)));
		c *= mix(0.62, 1.05, smoothstep(0.0, 0.8, r)) * mix(0.55, 1.0, pieghe);
		c = mix(c, vec3(0.250, 0.190, 0.095), 0.60 * smoothstep(0.42, 0.10, length(vec2(q.x * 0.9, q.y + 0.52))) * (1.0 - 0.6 * t));                       // la macchia chiara all'attacco
		c *= (0.955 + 0.045 * cos(atan(q.x, q.y + 1.15) * 34.0)) * mix(1.0, 0.80, smoothstep(0.72, 1.0, length(q)));                                  // le vene, e l'orlo più cupo
		propria = vec3(0.0); dietro = c * 0.9; ruvido = 0.85; lustro = 0.02; buio = 1.5;
	} else if (che == 11) {
		vec2 q = stesa(pelle_foglie, loc, n0, 0.95, gira);
		c = mix(verde2 * 0.8, verde * 1.05, clamp(q.x * 1.25 - 0.14, 0.0, 1.0)) * (0.80 + 0.40 * q.y) * mix(0.45, 1.0, pieghe); ruvido = 0.9; buio = 1.6;
	} else if (che == 8) {
		// il ferro: quasi nero, la ruggine a chiazze, gli orli lucidi di mano
		float r = rum(loc.xy * 3.1 + loc.z * 2.3 + caso * 5.0);
		c = mix(vec3(0.046, 0.043, 0.044), vec3(0.185, 0.082, 0.036), 0.85 * smoothstep(0.48, 0.76, r)) * mix(0.35, 1.0, pieghe); c = mix(c, vec3(0.22, 0.19, 0.155), orlo * 0.5);
		metallo = 0.55; ruvido = 0.50; lustro = 0.55; buio = 1.8;
	} else if (che == 9) {
		// porcellana: bianca; dove ha le UV vere è dipinta a cobalto, rotta e saldata con l'oro
		c = mix(vec3(0.225, 0.200, 0.155), vec3(0.440, 0.405, 0.330), clamp(0.30 + 0.35 * n0.y + 0.75 * (rum3(loc * 7.0) * 0.6 + rum3(loc * 19.0) * 0.4) - 0.10, 0.0, 1.0)) * mix(0.22, 1.0, pieghe); ruvido = 0.38; lustro = 0.28; buio = 1.35; dietro = c * 0.2;
		if (foglia_vera) {
			vec3 t = texture(cobalto, UV).rgb;
			float oro = smoothstep(0.35, 0.70, t.g);
			c = mix(c, mix(vec3(0.070, 0.092, 0.150), vec3(0.018, 0.026, 0.070), smoothstep(0.45, 0.95, t.r)) * mix(0.5, 1.0, pieghe), smoothstep(0.10, 0.50, t.r));
			c = mix(c, vec3(0.40, 0.245, 0.085) * mix(0.5, 1.0, pieghe), oro); metallo = 0.6 * oro;
		}
	} else if (che == 10) {
		// vetro soffiato: il colore sta dove il vetro è spesso (alla base e sugli orli), in mezzo quasi si vede attraverso
		vec3 t = caso < 0.2 ? vec3(0.420, 0.030, 0.022) : (caso < 0.4 ? vec3(0.150, 0.036, 0.085) : (caso < 0.6 ? vec3(0.052, 0.098, 0.070) : (caso < 0.8 ? vec3(0.420, 0.150, 0.018) : vec3(0.058, 0.090, 0.022))));
		float taglio = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0), spesso = clamp(orlo * 0.8 + (1.0 - pieghe) * 0.7 + taglio * 0.6, 0.0, 1.0);
		c = mix(t * 0.16 + 0.006, t * 0.42, spesso) * mix(0.35, 1.0, pieghe);
		float polvere = smoothstep(0.40, 0.66, rum3(loc * 11.0 + caso * 7.0) * 0.55 + rum3(loc * 31.0) * 0.45 + 0.16 * n0.y);                       // vetro di cent'anni: la polvere sta sopra e nelle pieghe (lucido e pulito era caramella)
		c = mix(c, vec3(0.105, 0.084, 0.055) * mix(0.35, 1.0, pieghe), 0.80 * polvere);
		propria = (t * (0.05 + 0.34 * spesso * spesso) + vec3(0.9, 0.8, 0.6) * 0.05 * orlo * taglio) * accesa * (1.0 - 0.85 * polvere); dietro = t * 0.16; ruvido = mix(0.24, 0.9, polvere); lustro = mix(0.40, 0.04, polvere); buio = 1.2;
	} else if (che == 12) {
		vec2 w = piano(loc, n0);
		c = mix(vec3(0.058, 0.043, 0.028), vec3(0.235, 0.190, 0.125), 0.05 + 0.95 * rum(vec2(w.x * 22.0, loc.y * 2.4 + caso * 7.0))) * mix(0.34, 1.0, pieghe);
		c = mix(c, c * vec3(0.40, 0.33, 0.26), 0.85 * smoothstep(0.44, 0.64, rum3(loc * 2.7 + caso * 4.0) * 0.65 + rum3(loc * 8.0) * 0.35));          // ammaccati e bruni: bianchi erano di gesso
		propria = luce * 0.008 * pieghe; dietro = c * 0.3; ruvido = 0.9; lustro = 0.02;
	} else if (che == 13) {
		float gonfia_ = smoothstep(0.55, 0.95, COLOR.b), raggi = rum(vec2(atan(loc.z, loc.x) * 20.0, length(loc.xz) * 1.7 + caso * 9.0)), di_taglio = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.2);
		vec3 tinta = chi.y > 0.0 ? cappello : mix(cappello, cappello2, chi.x);
		float croste = rum3(loc * 5.5) * 0.6 + rum3(loc * 15.0) * 0.4;
		c = tinta * (0.22 + 0.95 * raggi * mix(0.55, 1.15, croste)) * mix(0.30, 1.0, pieghe); c = mix(c, c * vec3(0.30, 0.27, 0.25), smoothstep(0.52, 0.70, croste) * 0.75);          // vecchi, a croste; di plastica azzurra erano un giocattolo
		c = mix(c, vec3(0.36, 0.31, 0.21) * (0.55 + 0.7 * croste), gonfia_ * 0.85);
		propria = mix(luce, tinta * 2.0, 0.45) * accesa * (0.004 + 0.035 * di_taglio + 0.02 * gonfia_) * pieghe;                            // la luce delle lamelle passa attraverso
		dietro = c * 0.5; ruvido = 0.82; lustro = 0.06; gira = vec3((raggi - 0.5) * 0.45 + (croste - 0.5) * 0.5, 0.0, (raggi - 0.5) * 0.45);
	} else if (che == 14) {
		c = vec3(0.27, 0.215, 0.125);
		propria = luce * accesa * mix(0.02, 0.62, pieghe * pieghe * pieghe) * respira(fract(mondo.x * 0.013 + mondo.z * 0.017)); ruvido = 0.6;
	} else {
		vec2 w = piano(loc, n0);
		vec4 g = texture(grana, w / 2.6 + caso), g2 = texture(grana, w / 0.9 + 0.3);
		float m = rum(w * 1.15 + 3.7) * 0.6 + rum(w * 3.3) * 0.4;
		float cola = rum(vec2(w.x * 4.6 + caso * 7.0, loc.y * 0.42)) * 0.65 + rum(vec2(w.x * 11.0, loc.y * 0.9 + 5.0)) * 0.35;
		c = pietra * (0.26 + 0.44 * g.a + 0.62 * g2.a) * mix(0.28, 1.0, pieghe) * (0.70 + 0.60 * rum(w * 0.62 + caso * 11.0));
		c *= 1.0 - 0.58 * smoothstep(0.50, 0.78, cola) * (1.0 - abs(n0.y));                                                                // dove da cent'anni cola l'acqua
		c = mix(c, c * 1.35 + 0.012, orlo * 0.75);                                                                                     // gli spigoli consumati
		c = mix(c, vec3(0.255, 0.235, 0.125) * (0.5 + 0.6 * g2.a), 0.50 * smoothstep(0.60, 0.74, m) * (1.0 - orlo));                      // il lichene
		c = mix(c, vec3(0.066, 0.072, 0.026) * (0.5 + 0.9 * g2.a), smoothstep(0.34, 0.12, m * 0.55 + pieghe * 0.55 - 0.28 * clamp(n0.y, 0.0, 1.0)));   // il muschio, nelle fughe e dove l'acqua si ferma
		gira = vec3(g.r - g.g, g2.a - 0.5, g2.r - g.a) * 0.45; ruvido = 0.90; lustro = 0.03;
	}
	vec3 np = normalize(n0 - gira * (che == 5 ? 0.85 : 0.60));
	vec3 nm = normalize(mat3(MODEL_MATRIX) * (np / vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz))));
	if (!FRONT_FACING) nm = -nm;
	nm = normalize(nm - conca);
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - mondo), lucido;
	vec3 l = lumi_sala(mondo - origine, nm, nm, v, ruvido, lucido);
	if (che == 5 || che == 6 || che == 15) {                                                                                                       // la luce passa anche attraverso
		vec3 niente, l2 = lumi_sala(mondo - origine, -nm, -nm, v, 1.0, niente);
		l = l * 0.85 + l2 * 0.35;
		BACKLIGHT = dietro;
	}
	EMISSION = c * (l + chiaror_di_fondo(nm) * buio) * mix(0.45, 1.0, pieghe) * (1.0 - 0.4 * metallo) + lucido * lustro * mix(vec3(1.0), c * 1.6, metallo) * pieghe + propria;
	ALBEDO = c;
	ROUGHNESS = ruvido;
	METALLIC = metallo;
	SPECULAR = 0.35;
	AO = mix(0.35, 1.0, pieghe);
}

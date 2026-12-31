shader_type spatial;
// Muri delle Prove del Sigillo. stile 0 = tomba (Cripta): grandi conci consumati, zoccolo umido, fregio a greca
// scolpito che trattiene un filo di luce; stile 1 = fucina (Forgia): basalto a blocchi, fasce di ferro ribattute,
// fessure incandescenti in basso. In alto il muro si perde nel buio (niente soffitto da disegnare).
// `variante` è il tema dell'ala (Cripta.ALI_TEMI): 0 = quello della Prova; 1 ossario (loculi coi teschi), 2 bronzo e
// giada (pannelli lisci, lesene borchiate, filo di giada acceso), 3 lacca rossa (tavole e grata di carta illuminata),
// 4 lamiera (piastre d'acciaio ribattute, tubi di bronzo), 5 scoria (crosta nera piena di crepe accese), 6 camera del
// tesoro (fascia di dischi d'oro), 7 ossidiana (nera, lucida, a faccette).
// stile 2 = giardino notturno all'aperto: zoccolo di pietra fino a 1,15 m e sopra una siepe fitta coi fiorellini che
// fanno luce (variante 0); 8 bosco (tronchi fitti, muschio, funghetti luminosi), 9 glicini (grappoli viola che
// pendono dalla siepe), 10 muro di pietra con l'edera e la muffa verde (cimitero), 11 serra (telai di ferro e vetri
// accesi), 12 pietra di luna col fregio delle fasi lunari (sala del boss). `siepe` = 0 lascia la pietra fino in cima
// (pilastri, architravi). Niente buio in alto: sopra c'è il cielo.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.38, 0.36, 0.45);
uniform vec3 fregio : source_color = vec3(0.35, 0.85, 0.7);
uniform float fregio_luce = 0.16;
uniform vec3 brace : source_color = vec3(1.0, 0.36, 0.08);
uniform vec3 origine = vec3(0.0);     // origine dell'istanza: il rumore resta preciso lontano dallo zero
uniform float altezza = 7.0;
uniform int stile = 0;
uniform int variante = 0;
uniform float siepe = 1.0;
varying vec3 pm;
varying vec3 nm;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Fiorellini (o funghetti) sparsi: x = quanto il punto è fiore, y = numero casuale del fiore.
vec2 fiori(vec2 p, float fitti, float soglia) {
	vec2 g = p * fitti, i = floor(g);
	vec2 o = vec2(h21(i + 1.0), h21(i + 9.0)) * 0.6 + 0.2;
	vec2 q = fract(g) - o;
	float chi = h21(i + 4.0);
	float d = length(q) * (1.0 + 0.28 * cos(5.0 * atan(q.y, q.x) + chi * 6.0));
	return vec2(smoothstep(0.17, 0.09, d) * step(soglia, chi), chi);
}

void fragment() {
	if (mi_copre(pm + origine, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec2 uv = piano(pm, nm);
	float y = pm.y;
	bool sopra = abs(nm.y) > 0.7;                    // facce orizzontali (cornici, sommità): niente corsi
	float corso = stile == 0 ? 0.85 : 1.15;
	float largo = 2.1;                               // larghezza di un concio in corsi
	bool sfalsa = true;
	if (variante == 1) { corso = 0.6; largo = 1.7; }
	else if (variante == 2) { corso = 1.7; largo = 1.3; sfalsa = false; }
	else if (variante == 3) { corso = 3.4; largo = 0.14; sfalsa = false; }       // tavole verticali
	else if (variante == 4) { corso = 1.6; largo = 1.0; sfalsa = false; }        // piastre quadrate
	vec2 g = vec2(uv.x / (corso * largo), (sopra ? uv.y : y) / corso);
	float riga = floor(g.y);
	if (sfalsa) g.x += h21(vec2(riga, 5.0));
	vec2 f = fract(g);
	float id = h21(vec2(floor(g.x), riga));
	vec2 dm = vec2(min(f.x, 1.0 - f.x) * corso * largo, min(f.y, 1.0 - f.y) * corso);   // metri dalla fuga
	float fuga = smoothstep(0.0, 0.045, min(dm.x, dm.y));
	float lontano = length(VERTEX);
	float vicino = smoothstep(45.0, 12.0, lontano);
	float grana = 0.5 + (rum(uv * 1.1) - 0.5) * 0.8 * smoothstep(70.0, 25.0, lontano) + (rum(uv * 3.6) - 0.5) * 0.5 * smoothstep(26.0, 8.0, lontano);
	vec3 col = colore * (0.68 + 0.5 * id) * (0.72 + 0.56 * grana);
	col = mix(colore * 0.2, col, fuga);
	float h = fuga + grana * 0.3 + id * 0.25;
	vec3 luce = vec3(0.0);
	float ruv = 0.92;
	float spec = 0.2;
	if (variante == 2) { col = colore * (0.86 + 0.2 * id) * (0.86 + 0.28 * grana); col = mix(colore * 0.3, col, fuga); ruv = 0.42; spec = 0.5; }
	else if (variante == 3) { col = colore * (0.7 + 0.55 * id) * (0.8 + 0.4 * rum(vec2(uv.x * 9.0, y * 0.7))); col = mix(colore * 0.25, col, fuga); ruv = 0.45; spec = 0.5; }
	else if (variante == 4) { col = colore * (0.8 + 0.3 * id) * (0.8 + 0.4 * grana); col = mix(colore * 0.3, col, fuga); ruv = 0.5; spec = 0.6; }
	else if (variante == 5) { col *= 0.55; }
	else if (variante == 7) {
		vec2 fc = celle(uv * 0.7 + 7.0);
		col = colore * (0.5 + 1.1 * fract(fc.y * 7.3)) * (0.9 + 0.2 * grana);
		h = fract(fc.y * 7.3) * 0.9;
		ruv = 0.22; spec = 0.8;
	}
	if (!sopra) {
		// zoccolo più scuro e colature dall'alto
		col *= mix(1.0, 0.55, smoothstep(1.2, 0.0, y));
		col *= 1.0 - 0.35 * smoothstep(0.55, 0.9, fbm(vec2(uv.x * 1.3, y * 0.12)));
		if (variante == 1) {
			// ossario: loculi tondi fra 1 e 3,8 m, in molti un teschio; a qualcuno brillano le orbite
			vec2 c = vec2(uv.x / 0.62, (y - 1.0) / 0.62);
			if (c.y > 0.0 && c.y < 4.5) {
				float chi = h21(floor(c) + 31.0);
				vec2 q = (fract(c) - 0.5) * 0.62;
				float d = length(q);
				if (chi > 0.3) {
					float bordo = smoothstep(0.245, 0.23, d) - smoothstep(0.2, 0.185, d);
					float buco = smoothstep(0.2, 0.185, d);
					col = mix(col, colore * 1.35, bordo);
					col = mix(col, vec3(0.018, 0.015, 0.012), buco);
					h = mix(h, 1.5, bordo) - buco * 0.8;
					if (chi > 0.5) {
						float cranio = smoothstep(0.13, 0.115, length(q * vec2(1.0, 0.9) - vec2(0.0, 0.01))) + smoothstep(0.075, 0.06, length(q - vec2(0.0, -0.09)));
						float orbite = smoothstep(0.036, 0.026, length(vec2(abs(q.x) - 0.045, q.y - 0.02)));
						vec3 osso = vec3(0.62, 0.57, 0.45) * (0.75 + 0.4 * grana);
						col = mix(col, osso, clamp(cranio, 0.0, 1.0) * buco);
						col = mix(col, vec3(0.02), orbite * buco);
						if (chi > 0.86) luce = fregio * orbite * buco * (1.2 + 0.6 * sin(TIME * 1.7 + chi * 40.0));
					}
				}
			}
		} else if (variante == 2) {
			// lesene di bronzo borchiate ogni 2,6 m e due fili di giada accesi
			float lx = (fract(uv.x / 2.6) - 0.5) * 2.6;
			if (abs(lx) < 0.17) {
				float rib = smoothstep(0.06, 0.035, length(vec2(lx, (fract(y / 0.5) - 0.5) * 0.5)));
				col = vec3(0.34, 0.23, 0.1) * (0.75 + 0.5 * grana) * (0.7 + 0.6 * smoothstep(0.17, 0.0, abs(lx))) + vec3(0.3, 0.22, 0.1) * rib;
				h = 1.2 + rib;
				ruv = 0.38; spec = 0.7;
			}
			float filo = smoothstep(0.05, 0.03, abs(y - 2.95)) + smoothstep(0.035, 0.02, abs(y - 0.95));
			float rombo = smoothstep(0.02, 0.0, abs(abs(fract(uv.x / 0.65) - 0.5) * 0.65 + abs(y - 2.95) - 0.16) - 0.022);
			float giada = clamp(filo + rombo * step(abs(y - 2.95), 0.2), 0.0, 1.0) * step(0.17, abs(lx));
			col = mix(col, fregio * 0.55, giada);
			luce = fregio * giada * fregio_luce * 3.0 * (0.7 + 0.3 * sin(TIME * 0.9 + uv.x * 0.5));
			h += giada * 0.6;
		} else if (variante == 3) {
			// grata a rombi fra 1,9 e 3,5 m con la carta illuminata dietro, incorniciata d'oro
			float qy = (y - 1.9) / 1.6;
			if (qy > 0.0 && qy < 1.0) {
				float a = abs(fract((uv.x + y) / 0.42) - 0.5) * 0.42;
				float b = abs(fract((uv.x - y) / 0.42) - 0.5) * 0.42;
				float barra = smoothstep(0.03, 0.045, min(a, b));
				float cornice = step(qy, 0.045) + step(0.955, qy);
				float montante = step(abs(fract(uv.x / 2.94) - 0.5) * 2.94, 0.09);
				float carta = barra * (1.0 - cornice) * (1.0 - montante);
				col = mix(colore * 0.35, vec3(0.86, 0.66, 0.4), carta);
				col = mix(col, vec3(0.75, 0.55, 0.18), clamp(cornice, 0.0, 1.0));
				h = (1.0 - carta) * 1.2;
				luce = brace * carta * (0.42 + 0.14 * rum(vec2(uv.x * 0.6 + TIME * 0.25, y * 0.8 + floor(uv.x / 2.94))));
				ruv = mix(0.45, 0.9, carta);
			}
		} else if (variante == 4) {
			// ribattini agli angoli delle piastre, tubi di bronzo ogni 3,2 m, un filo freddo acceso in basso
			float rib = smoothstep(0.06, 0.035, length(dm - 0.13));
			col += vec3(0.1, 0.11, 0.12) * rib;
			h += rib * 1.2;
			float tx = (fract(uv.x / 3.2) - 0.5) * 3.2;
			if (abs(tx) < 0.16 && y < 5.6) {
				float tondo = sqrt(max(0.0, 1.0 - (tx / 0.16) * (tx / 0.16)));
				float fascia = step(abs(fract(y / 1.4) - 0.5) * 1.4, 0.07);
				col = mix(vec3(0.4, 0.26, 0.11), vec3(0.16, 0.13, 0.1), fascia) * (0.35 + 0.9 * tondo) * (0.8 + 0.4 * grana);
				h = tondo * 2.0 + fascia;
				ruv = 0.35; spec = 0.8;
			}
			float neon = smoothstep(0.03, 0.012, abs(y - 0.42)) * step(0.16, abs(tx));
			col = mix(col, fregio * 0.5, neon);
			luce = fregio * neon * (0.9 + 0.3 * sin(TIME * 2.3 + uv.x * 0.8));
			// aloni di vapore: macchie chiare che salgono dai tubi
			col *= 1.0 + 0.25 * smoothstep(0.5, 0.85, fbm(vec2(uv.x * 0.5, y * 0.25 - TIME * 0.03)));
		} else if (variante == 5) {
			// scoria: crepe accese fitte fino a mezza altezza, fuliggine sopra
			vec2 cr = celle(uv * 0.8 + 3.0);
			float vena = smoothstep(0.045, 0.0, cr.x) * smoothstep(5.2, 0.2, y) * smoothstep(0.3, 0.6, fbm(uv * 0.2 + 11.0));
			luce = brace * vena * (2.6 + 1.4 * sin(TIME * 1.5 + cr.y * 20.0));
			col *= 1.0 - 0.7 * vena;
			col *= 1.0 - 0.5 * smoothstep(0.4, 0.8, fbm(uv * 0.35 + 2.0));
			h += fract(cr.y * 5.0) * 0.8;
		} else if (variante == 6) {
			// fascia di dischi d'oro fra 2,6 e 3,3 m
			float qy = y - 2.95;
			if (abs(qy) < 0.36) {
				float d = length(vec2((fract(uv.x / 0.6) - 0.5) * 0.6, qy));
				float disco = smoothstep(0.24, 0.225, d);
				float foro = smoothstep(0.06, 0.07, max(abs((fract(uv.x / 0.6) - 0.5) * 0.6), abs(qy)));
				float bordo = step(0.31, abs(qy));
				col = mix(colore * 0.3, vec3(0.85, 0.62, 0.2) * (0.7 + 0.5 * grana), clamp(disco * foro + bordo, 0.0, 1.0));
				luce = fregio * disco * foro * 0.1;
				h = disco * foro * 1.4 + bordo;
				ruv = 0.4; spec = 0.8;
			}
		} else if (variante == 7) {
			// vene sottili accese dentro il vetro nero
			vec2 cr = celle(uv * 0.35 + 9.0);
			float vena = smoothstep(0.02, 0.0, cr.x) * smoothstep(0.5, 0.75, fbm(uv * 0.15 + 4.0));
			luce = fregio * vena * (0.8 + 0.5 * sin(TIME * 0.8 + cr.y * 12.0));
		} else if (stile == 0) {
			// fregio a greca fra 2,7 e 3,3 m
			vec2 q = vec2(fract(uv.x / 1.1), (y - 2.7) / 0.6);
			if (q.y > 0.0 && q.y < 1.0) {
				float bordo = step(q.y, 0.1) + step(0.9, q.y);
				float a = step(0.1, q.x) * step(q.x, 0.9) * step(0.24, q.y) * step(q.y, 0.35);
				float b = step(0.79, q.x) * step(q.x, 0.9) * step(0.24, q.y) * step(q.y, 0.76);
				float c = step(0.3, q.x) * step(q.x, 0.9) * step(0.65, q.y) * step(q.y, 0.76);
				float d = step(0.3, q.x) * step(q.x, 0.41) * step(0.45, q.y) * step(q.y, 0.76);
				float e = step(0.3, q.x) * step(q.x, 0.62) * step(0.45, q.y) * step(q.y, 0.55);
				float m = clamp(bordo + a + b + c + d + e, 0.0, 1.0);
				col = mix(mix(colore, fregio, 0.22) * 0.34 * (0.8 + 0.4 * grana), colore * 1.2 * (0.8 + 0.4 * grana), m);
				h = m * 1.4 + grana * 0.2;
				luce = fregio * (1.0 - m) * (1.0 - bordo) * fregio_luce * (0.55 + 0.45 * rum(vec2(uv.x * 0.35 + TIME * 0.15, 3.0)));
			}
		} else {
			// due fasce di ferro con i ribattini
			for (int k = 0; k < 2; k++) {
				float yb = k == 0 ? 1.7 : 5.1;
				float dentro = step(abs(y - yb), 0.16);
				if (dentro > 0.5) {
					float rib = smoothstep(0.075, 0.04, length(vec2((fract(uv.x / 0.55) - 0.5) * 0.55, y - yb)));
					col = vec3(0.075, 0.068, 0.065) * (0.8 + 0.5 * grana) + vec3(0.09, 0.08, 0.07) * rib;
					h = 1.3 + rib * 0.9;
				}
			}
			// fessure incandescenti in basso
			vec2 cr = celle(uv * 0.55 + 3.0);
			float vena = smoothstep(0.035, 0.0, cr.x) * smoothstep(3.2, 0.3, y) * smoothstep(0.42, 0.7, fbm(uv * 0.22 + 11.0));
			luce = brace * vena * (2.2 + 1.2 * sin(TIME * 1.3 + cr.y * 20.0));
			col *= 1.0 - 0.6 * vena;
		}
	}
	if (stile == 2) {
		// --- giardino: sopra lo zoccolo di pietra la siepe, o ciò che vuole l'ala
		float q = (sopra ? step(1.3, y) : smoothstep(1.1, 1.2, y)) * siepe;
		vec2 su = vec2(uv.x, sopra ? uv.y : y);
		vec3 c2 = col; float h2 = h; vec3 l2 = vec3(0.0); float r2 = 0.95;
		if (variante == 8) {
			// bosco: tronchi fitti, corteccia rigata, muschio in basso, funghetti che brillano
			float tr = uv.x / 0.8 + 0.3 * sin(y * 0.4);
			float ft = fract(tr), idt = h21(vec2(floor(tr), 2.0));
			float tondo = sqrt(max(0.0, 1.0 - (2.0 * ft - 1.0) * (2.0 * ft - 1.0)));
			float riga = rum(vec2(uv.x * 16.0 + idt * 9.0, y * 1.3));
			c2 = colore * (0.45 + 0.5 * idt) * (0.25 + 1.0 * tondo) * (0.55 + 0.8 * riga);
			float mus = smoothstep(3.4, 0.9, y) * smoothstep(0.35, 0.65, fbm(su * 0.7 + 2.0));
			c2 = mix(c2, vec3(0.04, 0.16, 0.09) * (0.6 + 0.8 * grana), mus * 0.85);
			vec2 fu = fiori(su + vec2(0.0, idt), 1.5, 0.6);
			float basso = smoothstep(4.2, 2.6, y);
			c2 = mix(c2, fregio * 0.7, fu.x * basso);
			l2 = fregio * fu.x * basso * (1.5 + 0.7 * sin(TIME * 1.2 + fu.y * 30.0));
			h2 = tondo * 1.6 + riga * 0.4;
			if (sopra) { c2 = vec3(0.03, 0.10, 0.07) * (0.6 + 0.8 * grana); l2 = vec3(0.0); }
		} else if (variante == 10 || variante == 12) {
			// pietra fino in cima
			c2 = col;
			if (variante == 10) {
				// edera a chiazze e muffa che fa un filo di luce verde
				float ed = smoothstep(0.46, 0.62, fbm(su * 0.45 + 3.0));
				vec2 fc = celle(su * 5.0);
				vec3 foglia = mix(vec3(0.02, 0.08, 0.05), vec3(0.07, 0.22, 0.11), fract(fc.y * 9.7)) * (0.6 + 0.6 * smoothstep(0.0, 0.25, fc.x));
				c2 = mix(c2, foglia, ed);
				float muffa = smoothstep(0.035, 0.0, celle(su * 0.6 + 7.0).x) * (1.0 - ed) * smoothstep(0.4, 0.7, fbm(su * 0.25 + 9.0));
				c2 = mix(c2, fregio * 0.4, muffa);
				l2 = fregio * muffa * (0.7 + 0.3 * sin(TIME * 0.7 + su.x));
				h2 = h + ed * 0.8;
			} else if (!sopra) {
				// fregio delle fasi lunari fra 2,5 e 3,5 m: dischi incisi, la parte in luce accesa
				vec2 d = vec2((fract(uv.x / 1.5) - 0.5) * 1.5, y - 3.0);
				if (abs(d.y) < 0.5) {
					float fase = fract(floor(uv.x / 1.5) / 8.0) * 2.0 - 1.0;
					float disco = smoothstep(0.34, 0.32, length(d));
					float ombra = smoothstep(0.34, 0.32, length(d - vec2(fase * 0.7, 0.0)));
					float lume = disco * (1.0 - ombra);
					float filo = step(0.44, abs(d.y));
					c2 = mix(c2 * 0.75, colore * 0.3, disco);
					c2 = mix(c2, fregio * 0.8, clamp(lume + filo, 0.0, 1.0));
					l2 = fregio * (lume * 0.8 + filo * 0.25) * (0.8 + 0.2 * sin(TIME * 0.8 + uv.x * 0.4));
					h2 = disco * -0.8 + filo;
				}
			}
			r2 = 0.8;
		} else if (variante == 11) {
			// serra: telai di ferro e vetri accesi d'azzurro, brina negli angoli
			vec2 gp = vec2(uv.x / 1.3, (y - 1.2) / 1.75);
			vec2 fr = fract(gp);
			float telaio = clamp(step(min(fr.x, 1.0 - fr.x) * 1.3, 0.07) + step(min(fr.y, 1.0 - fr.y) * 1.75, 0.07), 0.0, 1.0);
			float traverso = step(abs(fr.x - 0.5) * 1.3, 0.025) + step(abs(fr.y - 0.5) * 1.75, 0.025);
			float brina = smoothstep(0.45, 0.8, fbm(su * 1.6 + 4.0));
			vec3 vetro = fregio * (0.16 + 0.22 * brina);
			c2 = mix(vetro, vec3(0.03, 0.035, 0.045), clamp(telaio + traverso, 0.0, 1.0));
			l2 = fregio * (0.34 + 0.3 * brina + 0.12 * sin(TIME * 0.6 + floor(gp.x) * 2.0)) * (1.0 - clamp(telaio + traverso, 0.0, 1.0));
			h2 = clamp(telaio + traverso, 0.0, 1.0) * 1.5;
			r2 = mix(0.12, 0.6, telaio);
			if (sopra) { c2 = vec3(0.03, 0.035, 0.045); l2 = vec3(0.0); }
		} else {
			// siepe: foglie a cellette, masse chiare e scure, fiorellini (variante 9: grappoli di glicine)
			vec2 fc = celle(su * 10.0);
			float foglia = fract(fc.y * 9.7);
			c2 = mix(vec3(0.03, 0.10, 0.07), vec3(0.07, 0.23, 0.13), foglia) * (0.62 + 0.5 * smoothstep(0.0, 0.3, fc.x)) * (0.75 + 0.5 * grana);
			c2 *= 0.62 + 0.75 * fbm(su * 0.42 + 1.0);
			h2 = foglia * 0.9 + fbm(su * 0.42 + 1.0) * 1.2;
			vec2 fi = fiori(su, 1.7, 0.66);
			c2 = mix(c2, fregio * 0.75, fi.x);
			l2 = fregio * fi.x * (0.75 + 0.35 * sin(TIME * 1.1 + fi.y * 40.0));
			if (variante == 9 && !sopra) {
				float cx = uv.x / 0.46;
				float idc = h21(vec2(floor(cx), 8.0));
				float lung = 0.7 + 2.6 * idc;
				float dy = altezza - 0.25 - y;                         // metri sotto la cima
				if (idc > 0.3 && dy > 0.0 && dy < lung) {
					float larg = 0.46 * (0.2 + 0.75 * (1.0 - dy / lung));
					float dentro = smoothstep(larg * 0.5, larg * 0.3, abs(fract(cx) - 0.5) * 0.46);
					float acini = 0.5 + 0.5 * rum(vec2(uv.x * 17.0, y * 11.0));
					vec3 viola = mix(fregio * 0.55, vec3(0.86, 0.74, 1.0), acini * acini * 0.6);
					c2 = mix(c2, viola * (0.55 + 0.6 * acini), dentro);
					l2 = mix(l2, fregio * (0.22 + 0.2 * acini), dentro);
					h2 += dentro * acini * 1.5;
				}
			}
			if (!sopra) c2 *= 1.0 + 0.3 * smoothstep(altezza - 1.4, altezza, y);      // la cima prende la luna
		}
		// all'aperto non c'è una volta che rimanda la luce: siepi e tronchi tengono un filo di chiarore loro (la luna
		// diffusa), così il lato in ombra non diventa nero
		// (col motore Compatibilità servivano 1,45 e 0,3; con Forward+ le siepi venivano accese come vetrate)
		if (variante != 11) { c2 *= 1.05; l2 += c2 * 0.1; }
		luce += col * 0.12 * (1.0 - q);
		col = mix(col, c2, q);
		h = mix(h, h2, q);
		luce = mix(luce, l2, q);
		ruv = mix(ruv, r2, q);
		if (variante == 11 && q > 0.5) spec = 0.7;
	} else {
		// il buio in alto
		col *= 1.0 - 0.85 * smoothstep(altezza * 0.42, altezza, y);
	}
	ALBEDO = col;
	ROUGHNESS = ruv;
	SPECULAR = spec;
	EMISSION = luce;
	NORMAL = rilievo(NORMAL, VERTEX, h, 0.035 * vicino);
}

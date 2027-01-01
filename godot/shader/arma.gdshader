shader_type spatial;
render_mode cull_disabled;
#include "comune.gdshaderinc"
// Le armi (forme_armi.gd): acciaio battuto con la tempra lungo il filo, legno laccato, ferro e oro delle guardie.
// Nei gradi alti (3 e 4) di notte l'arma si DESTA: il metallo si fa scuro come il cielo e si accendono i segni incisi,
// dall'elsa alla punta, mentre cala il sole. Di giorno gli stessi segni si vedono appena, come incisioni.
//   parte:  0 metallo (guardie, puntali, piastre: coordinate del pezzo)
//           1 lama    (UV.x: 0 filo, 0,36-0,64 piatto, 1 dorso; UV.y: metri dall'impugnatura)
//           2 asta    (bastone, flettenti dell'arco: UV.x = giro attorno all'asta, UV.y = metri, UV2.x = giro in metri)
//           3 e 4 fasciature (corda, elsa) · 5 un tizzone (occhi, gemme): qui appena accennati, vivono in antico_arma.gdshader
//   motivo: 1 spada (scrittura e una vena di fulmine) · 2 pugnali (falci di luna e spine) · 3 arco (le fasi della luna)
//           4 pugni (crepe di brace) · 5 bastone (costellazioni) · 6 falce (vene di brace)

global uniform float notte;

uniform vec3 tinta : source_color = vec3(0.8, 0.82, 0.86);
uniform float metallo = 0.5;
uniform float ruvido = 0.3;
uniform int parte = 0;
uniform int motivo = 0;
uniform float segni = 0.0;                                    // 0 nessuno (gradi 1-2) · 0,7 grado 3 · 1 grado 4
uniform vec3 scuro : source_color = vec3(0.05, 0.07, 0.16);   // il metallo al buio
uniform vec3 lume : source_color = vec3(0.6, 0.8, 1.0);       // la luce dei segni
uniform vec2 tratto = vec2(0.1, 1.4);                         // da dove a dove corrono i segni (metri)
uniform float largo = 0.12;                                   // larghezza della lama (metri)
uniform vec3 brace : source_color = vec3(0.0);                // potenziamento: l'arma arde di questo colore
uniform float brace_forza = 0.0;

varying vec3 pos;
varying vec3 nor;

void vertex() {
	pos = VERTEX;
	nor = NORMAL;
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// Un segno inventato (q fra −1 e 1), messo insieme da pochi pezzi scelti a caso: un cuore (cerchio, falce, rombo, onda o
// asta), un cappello e un piede. Niente che somigli a una scrittura vera. Torna la distanza dai tratti.
float falce(vec2 q, float r) { return abs(max(length(q) - r, (r * 0.86) - length(q - vec2(r * 0.5, r * 0.18)))); }

float glifo(vec2 q, float id) {
	float a = h21(vec2(id * 1.37 + 0.21, 2.3)), b = h21(vec2(id * 2.11 + 5.7, 7.9)), c = h21(vec2(id * 0.73 + 9.4, 13.1));
	if (h21(vec2(id * 3.3, 4.4)) > 0.5) { q.x = -q.x; }
	float d;
	if (a < 0.2) { d = min(abs(length(q) - 0.46), length(q) - 0.08); }                            // occhio
	else if (a < 0.4) { d = falce(q, 0.52); }                                                       // falce
	else if (a < 0.6) { d = abs((abs(q.x) * 1.25 + abs(q.y)) - 0.60) * 0.66; }                       // rombo
	else if (a < 0.8) { d = abs(q.x - 0.34 * sin(q.y * 4.2)) * 0.62 + max(abs(q.y) - 0.62, 0.0); }   // onda
	else { d = min(seg(q, vec2(0.0, -0.58), vec2(0.0, 0.58)), abs(length(q - vec2(0.42, 0.0)) - 0.2)); }
	// cappello
	vec2 t = q - vec2(0.0, 0.80);
	if (b < 0.25) { d = min(d, seg(t, vec2(-0.55, 0.0), vec2(0.55, 0.0))); }
	else if (b < 0.5) { d = min(d, min(seg(t, vec2(-0.5, -0.16), vec2(0.0, 0.16)), seg(t, vec2(0.0, 0.16), vec2(0.5, -0.16)))); }
	else if (b < 0.75) { d = min(d, min(length(t - vec2(-0.3, 0.0)), length(t - vec2(0.3, 0.0))) - 0.06); }
	// piede
	vec2 f = q + vec2(0.0, 0.80);
	if (c < 0.3) { d = min(d, seg(f, vec2(0.0, 0.30), vec2(0.0, -0.16))); }
	else if (c < 0.6) { d = min(d, seg(f, vec2(-0.5, 0.08), vec2(0.5, -0.1))); }
	else if (c < 0.85) { d = min(d, abs(length(f) - 0.16)); }
	return d;
}

// una linea larga 2w, col bordo di un pixel
float linea(float d, float w, float px) { return 1.0 - smoothstep(w, w + px * 1.4, d); }

void fragment() {
	vec3 c = tinta;
	float ru = ruvido, me = metallo, alt = 0.0;
	float s = 0.0;                     // quanto il punto sta su un segno
	float alone = 0.0;                 // e il chiarore attorno
	float filo = 0.0;                  // l'orlo che taglia
	float lungo = 0.5;                 // a che punto dell'arma siamo, 0 impugnatura … 1 punta
	float corre = 0.0;                 // l'onda di luce che risale l'arma

	if (parte == 1) {                                                  // ------------------------------------- la lama
		float u = UV.x, y = UV.y;
		float px = max(fwidth(y), 0.00002);
		float fino = 1.0 - smoothstep(0.0022, 0.0075, px);             // da lontano i disegni sottili si sciolgono
		float b = fbm(vec2(u * 3.0 + 1.7, y * 12.0));
		float p = fract(fbm(vec2(u * 3.2 + fbm(vec2(y * 7.0, u * 2.0)) * 1.7, y * 8.0)) * 7.0);
		float pieghe = smoothstep(0.0, 0.5, p) * (1.0 - smoothstep(0.5, 1.0, p));     // l'acciaio ripiegato
		float mola = rum(vec2(u * 26.0, y * 420.0));                   // i graffi della mola, di traverso
		float onda = 0.21 + 0.045 * sin(y * 46.0 + 3.0 * rum(vec2(y * 9.0, 2.0))) + 0.06 * (rum(vec2(y * 26.0, 5.0)) - 0.5);
		float tempra = 1.0 - smoothstep(onda - 0.02, onda + 0.025, u);
		c *= COLOR.rgb * (0.58 + 0.40 * b);
		c *= mix(1.0, 0.76 + 0.44 * pieghe, 0.8 * fino);
		c = mix(c, mix(tinta, vec3(0.95, 0.97, 1.0), 0.45), tempra * 0.9);
		c += exp(-pow((u - onda) / 0.02, 2.0)) * 0.16 * fino;
		float solchi = exp(-pow((u - 0.385) / 0.013, 2.0)) + exp(-pow((u - 0.615) / 0.013, 2.0));
		c *= 1.0 - 0.5 * solchi * fino;
		alt -= solchi * 0.0012;
		ru = ruvido + 0.18 * (mola - 0.5) * fino + 0.12 * (b - 0.5) - 0.06 * tempra;
		filo = 1.0 - smoothstep(0.0, 0.085, u);
		lungo = clamp((y - tratto.x) / (tratto.y - tratto.x), 0.0, 1.0);
		if (segni > 0.0 && y > tratto.x && y < tratto.y) {
			float m = largo * (motivo == 1 ? 0.20 : 0.22);             // mezza misura di un segno
			float passo = m * (motivo == 1 ? 3.1 : 2.9);
			float k = floor((y - tratto.x) / passo);
			vec2 q = vec2((u - 0.5) * largo, (fract((y - tratto.x) / passo) - 0.5) * passo);
			float d;
			if (motivo == 1) {
				d = glifo(q / m, k + 3.0) * m;
				s = linea(d, m * 0.085, px);
				// la vena di fulmine che zigzaga fra i segni, sul dorso
				float z = (abs(fract(y * 9.0) - 0.5) - 0.25) * 0.16 + (rum(vec2(y * 31.0, 1.0)) - 0.5) * 0.06;
				float dv = abs(u - 0.80 - z) * largo;
				s = max(s, linea(dv, 0.0009, px) * 0.8);
				d = min(d, dv);
			} else if (motivo == 6) {
				// vene di brace che vanno dal dorso al filo, storte, e si perdono prima di arrivarci
				float vv = abs(fbm(vec2(y * 7.0 + u * 2.2, u * 3.0 + 1.3)) - 0.5) * 0.30;
				d = max(vv * largo * 1.6, 0.0) + max(0.30 - u, 0.0) * 0.05;
				s = linea(d, 0.0022, px);
			} else {
				// falci di luna, una a destra e una a sinistra, e una spina fra l'una e l'altra
				float v = mod(k, 2.0) * 2.0 - 1.0;
				float d1 = length(q) - m * 0.92, d2 = length(q - vec2(v * m * 0.52, m * 0.1)) - m * 0.80;
				d = max(d1, -d2);
				d = min(d, seg(q, vec2(0.0, passo * 0.5 - m * 0.42), vec2(0.0, passo * 0.5)) - m * 0.07 * (passo * 0.5 - abs(q.y)) / m * 3.0);
				s = 1.0 - smoothstep(0.0, px * 1.4, d);
				d = max(d, 0.0);
			}
			alone = exp(-d * 170.0);
			alt -= s * 0.0016;
			corre = pow(0.5 + 0.5 * sin(TAU * (y * 0.8 - TIME * 0.20)), 9.0);
		}
	} else if (parte == 2) {                                           // ------------------------- aste e flettenti
		float y = UV.y, giro = max(UV2.x, 0.02);
		float px = max(fwidth(y), 0.00002);
		float vena = fbm(vec2(UV.x * 26.0, y * 5.0));
		float sottile = rum(vec2(UV.x * 120.0, y * 22.0));
		c *= 0.70 + 0.55 * vena + 0.14 * (sottile - 0.5);
		ru = ruvido + 0.16 * (vena - 0.5);
		alt += vena * 0.0008;
		lungo = clamp((y - tratto.x) / (tratto.y - tratto.x), 0.0, 1.0);
		if (segni > 0.0 && y > tratto.x && y < tratto.y) {
			float t = y - tratto.x;
			if (motivo == 3) {
				// le fasi della luna su tutti e due i fianchi: dalla falce sottile, vicino alla mano, alla luna piena
				float passo = (tratto.y - tratto.x) / 5.0, m = giro * 0.20;
				float k = floor(t / passo);
				vec2 q = vec2((fract(UV.x * 2.0 + 0.5) - 0.5) * 0.5 * giro, (fract(t / passo) - 0.5) * passo);
				float r = length(q);
				float met = sqrt(max(m * m - q.y * q.y, 0.0));
				float luce = smoothstep(-px, px, q.x + met * (k / 2.0 - 1.0));        // il taglio dell'ombra si sposta
				s = max(linea(abs(r - m), m * 0.10, px), luce * (1.0 - smoothstep(m - px, m + px, r)) * 0.85);
				alone = exp(-max(r - m, 0.0) * 190.0) * (0.35 + 0.65 * (k + 1.0) / 5.0);
			} else {
				// una costellazione che sale a spirale: una stella ogni tanto, un filo fra una stella e l'altra
				float passo = 0.105;
				float k = floor(t / passo), f = fract(t / passo);
				float a0 = k * 0.19 + 0.16 * h21(vec2(k, 4.0)), a1 = (k + 1.0) * 0.19 + 0.16 * h21(vec2(k + 1.0, 4.0));
				float dx = (fract(UV.x - mix(a0, a1, f) + 0.5) - 0.5) * giro;
				s = linea(abs(dx), 0.0007, px) * 0.55;
				float dn = 1.0;
				for (int i = 0; i < 2; i++) {
					float ka = k + float(i), aa = i == 0 ? a0 : a1;
					vec2 q = vec2((fract(UV.x - aa + 0.5) - 0.5) * giro, (f - float(i)) * passo);
					float grande = 0.0045 + 0.0055 * h21(vec2(ka, 9.0));
					vec2 aq = abs(q);
					float punte = sqrt(aq.x) + sqrt(aq.y);                              // stella a quattro punte
					s = max(s, 1.0 - smoothstep(sqrt(grande) * 1.05, sqrt(grande) * 1.05 + px * 9.0, punte));
					dn = min(dn, length(q));
				}
				alone = exp(-dn * 130.0);
			}
			corre = pow(0.5 + 0.5 * sin(TAU * (y * 0.7 - TIME * 0.18)), 9.0);
		}
	} else {                                                           // ------------------------------ guardie, puntali
		float b = fbm3(pos * 42.0);
		float px = max(length(fwidth(pos)), 0.00002);
		float fino = 1.0 - smoothstep(0.0022, 0.0075, px);
		c *= 0.74 + 0.46 * b;
		ru = ruvido + 0.26 * (b - 0.5);
		alt += b * 0.0010;
		if (segni > 0.0) {
			if (motivo == 4) {
				// ferro ancora caldo: crepe di brace
				vec2 ce = celle(piano(pos, nor) * 34.0);
				s = (1.0 - smoothstep(0.015, 0.085, ce.x)) * step(0.35, ce.y + 0.35 * segni);
				alone = exp(-ce.x * 9.0) * 0.5;
				corre = 0.5 + 0.5 * sin(TIME * 1.3 + ce.y * 20.0);
			} else {
				// volute incise
				float v = abs(sin(dot(pos, vec3(120.0, 190.0, 80.0)) + 1.9 * sin(dot(pos, vec3(-150.0, 70.0, 110.0)))));
				s = (1.0 - smoothstep(0.10, 0.24, v)) * 0.45 * fino;
			}
			alt -= s * 0.0010;
		}
		lungo = 0.0;
	}

	// di giorno i segni sono solo incisi; col buio si accendono in ordine, dall'impugnatura alla punta
	float desto = segni > 0.0 ? smoothstep(lungo * 0.6, lungo * 0.6 + 0.4, notte) : 0.0;
	float acceso = max(desto, segni > 0.95 ? 0.22 : 0.0);
	c *= 1.0 - 0.55 * s * (1.0 - desto);
	c = mix(c, scuro * (0.6 + 1.1 * dot(c, vec3(0.333))) + c * 0.10, desto * (parte == 0 ? 0.35 : 0.85));
	ru = mix(ru, 0.20, desto * 0.5);
	me = mix(me, 0.85, desto * (parte == 2 ? 0.0 : 0.5));

	vec3 luce = lume * (s * (1.0 + 1.8 * corre) + alone * 0.32) * segni * acceso * 1.5;
	if (parte == 1) {
		luce += lume * filo * desto * max(segni - 0.6, 0.0) * 1.6;
	}
	// il potenziamento: non una tinta piatta, ma un ardere che corre lungo l'arma, più forte sul filo
	float fiamma = parte == 1 ? rum(vec2(UV.x * 1.6 + 0.35 * sin(UV.y * 9.0), UV.y * 5.5 - TIME * 0.8)) : rum3(pos * 9.0 + vec3(0.0, -TIME * 0.7, 0.0));          // chiazze d'un palmo: a due quadretti l'una, da lontano la lama era retinata
	// (dove ci sono i segni l'ardere si fa da parte: restano leggibili, più chiari)
	// (a chiazze, col ferro nero in mezzo: steso dappertutto e spinto oltre il bianco, un pugnale rosso era rosa acceso)
	float tizzone = smoothstep(0.52, 0.74, fiamma);
	float arde = 0.03 + 0.62 * tizzone * (0.45 + 0.55 * smoothstep(0.66, 0.88, fiamma)) + 0.30 * filo * (0.35 + 0.65 * tizzone);
	// il ferro che arde è nero, non lucido: la brace sopra l'acciaio chiaro lo faceva rosa
	float cotto = min(brace_forza, 1.0);
	c *= mix(vec3(1.0), mix(vec3(0.66, 0.62, 0.60), vec3(0.26, 0.20, 0.18), clamp(arde * 1.5, 0.0, 1.0)), cotto);
	luce += brace * min(brace_forza, 1.5) * arde * (1.0 - 0.6 * min(alone + s, 1.0) * step(0.01, segni));
	luce += mix(brace, vec3(1.0, 0.66, 0.36), 0.30) * s * segni * min(brace_forza, 1.0) * 0.55;

	ALBEDO = c;
	ROUGHNESS = clamp(ru, 0.08, 1.0);
	METALLIC = me;
	SPECULAR = 0.55;
	NORMAL = rilievo(NORMAL, VERTEX, alt, 1.0);
	if (parte == 5) { ALBEDO *= 0.3; luce = (brace_forza > 0.0 ? brace : lume) * 1.2; }
	else if (parte >= 3) ALBEDO = tinta * (0.75 + 0.35 * step(0.5, fract(pos.y / 0.0115)));
	EMISSION = luce;
}

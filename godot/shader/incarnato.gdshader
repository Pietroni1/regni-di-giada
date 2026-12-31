shader_type spatial;
// Pelle dei corpi dipinti (modelli/eroi): la texture del modello più quello che chi gioca ha scelto per il suo personaggio —
// carnagione, trucco, segni del volto, ombra di barba. Parametri e tabelle in shared/aspetto.js, li passa aspetto.gd.
// Il viso occupa l'angolo in alto a sinistra della texture, disegnato di fronte: i segni si disegnano lì, in coordinate «q»
// centrate fra gli occhi (q.x = ±1 sugli occhi, q.y in giù: naso 1, bocca 1,75, mento 2,4, attaccatura dei capelli −2,2).
render_mode diffuse_burley, cull_disabled;
#include "res://shader/comune.gdshaderinc"

uniform sampler2D dipinto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rilievo_t : hint_normal, filter_linear_mipmap;
uniform sampler2D ruvido_t : hint_default_white, filter_linear_mipmap;
uniform vec4 carnagione : source_color = vec4(0.0);      // a = quanto vale (0: la pelle del modello com'è)
uniform float dettaglio = 0.85;                          // quanto restano le sfumature dipinte sulla carnagione scelta
uniform float asse = 0.186;                              // u a metà del viso
uniform float occhi_u = 0.049;                           // distanza degli occhi dall'asse
uniform float occhi_v = 0.179;
uniform int segno = 0;
uniform vec3 segno_col : source_color = vec3(0.45, 0.02, 0.01);
uniform vec4 labbra : source_color = vec4(0.0);          // a = forza
uniform vec4 palpebre : source_color = vec4(0.0);
uniform vec4 barba : source_color = vec4(0.0);           // ombra di barba: a = forza
uniform vec4 sottoveste : source_color = vec4(0.0);      // colore della biancheria dipinta (a = 1), quello della veste sopra

const vec3 PELLE = vec3(0.465, 0.254, 0.107);            // il colore medio della pelle nelle texture del pacchetto

// tratto di pennello da a a b, largo w0 all'inizio e w1 alla fine, col bordo mosso
float tratto(vec2 p, vec2 a, vec2 b, float w0, float w1, float mosso) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	float d = length(p - a - ab * t) + mosso;
	float w = mix(w0, w1, t);
	return 1.0 - smoothstep(w * 0.72, w, d);
}

// petalo: goccia di lunghezza l e mezza larghezza w che sale dall'origine
float petalo(vec2 p, float ang, float l, float w) {
	float s = sin(ang), c = cos(ang);
	p = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
	float t = -p.y / l;
	float larg = w * sqrt(max(t, 0.0)) * (1.0 - t * t) * 1.9;
	return (t > 0.0 && t < 1.0) ? 1.0 - smoothstep(larg * 0.8, larg + 0.012, abs(p.x)) : 0.0;
}

void fragment() {
	vec3 t = texture(dipinto, UV).rgb;
	float mx = max(t.r, max(t.g, t.b)), mn = min(t.r, min(t.g, t.b));
	float pelle = smoothstep(0.22, 0.45, (mx - mn) / max(mx, 0.001));       // la biancheria dipinta è grigia: resta com'è
	vec3 c = t;
	if (carnagione.a > 0.0) {
		vec3 sfuma = clamp(t / PELLE, vec3(0.0), vec3(2.6));                // le sfumature dipinte, come rapporto col colore medio
		vec3 nuova = carnagione.rgb * mix(vec3(1.0), sfuma, dettaglio);
		c = mix(t, nuova, pelle * carnagione.a);
	}
	// la biancheria dipinta sul corpo si intravede dai giromanica: prende il colore della veste che ha sopra
	c = mix(c, sottoveste.rgb * (0.5 + 3.0 * mx), (1.0 - pelle) * sottoveste.a);
	float ruvido = texture(ruvido_t, UV).g;
	float alto = 0.0;
	vec2 q = vec2(UV.x - asse, UV.y - occhi_v) / occhi_u;
	float ax = abs(q.x);
	if (UV.x < 0.36 && UV.y < 0.36) {
		float rosso = t.r / max(t.g, 0.01);
		float mosso = (rum(UV * 620.0) - 0.5) * 0.05;
		float setole = 0.72 + 0.28 * rum(vec2(q.x * 9.0 + q.y * 3.0, q.y * 34.0));      // passata di pennello, un po' asciutta
		// ombra di barba: labbro superiore, mento, mascella, basette
		if (barba.a > 0.0) {
			float giu = smoothstep(1.12, 1.42, q.y + 0.10 * ax) * (1.0 - smoothstep(2.9, 3.5, q.y));
			float lati = smoothstep(1.95, 2.35, ax) * smoothstep(-0.7, 0.2, q.y) * (1.0 - smoothstep(2.9, 3.5, q.y));
			float guancia = smoothstep(1.05, 1.75, q.y - 0.75 * smoothstep(0.55, 1.4, ax) + 1.15 * smoothstep(1.4, 2.3, ax));
			float zona = max(giu * guancia, lati) * (1.0 - smoothstep(2.7, 3.2, ax));
			zona *= 1.0 - smoothstep(2.3, 3.0, rosso) * (1.0 - smoothstep(0.75, 0.95, ax));      // non sulle labbra
			float punti = mix(0.6, smoothstep(0.35, 0.75, rum(UV * 2300.0)), clamp(1.4 - fwidth(UV.x) * 2300.0, 0.0, 1.0));
			c = mix(c, barba.rgb * 0.45 + c * 0.28, zona * barba.a * (0.42 + 0.5 * punti));
			ruvido = mix(ruvido, 0.95, zona * barba.a * 0.6);
		}
		// trucco
		if (labbra.a > 0.0) {
			float el = length(vec2(q.x / 0.80, (q.y - 1.75) / 0.40));
			float m = smoothstep(2.0, 2.7, rosso) * (1.0 - smoothstep(0.86, 1.05, el));
			float lucd = dot(t, vec3(0.3, 0.6, 0.1)) / 0.24;
			c = mix(c, labbra.rgb * (0.55 + 0.6 * lucd), m * labbra.a);
			ruvido = mix(ruvido, 0.34, m * labbra.a);
		}
		if (palpebre.a > 0.0) {
			vec2 e = vec2(ax - 1.0, q.y + 0.02);
			e.y += 0.22 * max(e.x, 0.0);                                    // la coda sale verso la tempia
			float fuori = length(e / vec2(e.x > 0.0 ? 0.98 : 0.68, e.y < 0.0 ? 0.62 : 0.40));
			float velo = 1.0 - smoothstep(0.42, 1.0, fuori);
			float riga = 1.0 - smoothstep(0.50, 0.66, length(e / vec2(e.x > 0.0 ? 1.0 : 0.72, e.y < 0.0 ? 0.62 : 0.50)));
			c = mix(c, palpebre.rgb * (0.6 + 0.6 * setole), velo * palpebre.a * 0.82);
			c = mix(c, vec3(0.012, 0.008, 0.010), riga * palpebre.a * 0.75);
		}
		// segni
		float m = 0.0;
		if (segno == 1 || segno == 2) {
			// cicatrici: solco chiaro e lucido con le labbra scure
			float d = 9.0, w = 0.05;
			if (segno == 1) {
				float x0 = 1.0 + 0.10 * q.y + 0.045 * sin(q.y * 4.3);
				float lungo = smoothstep(-1.45, -1.05, q.y) * (1.0 - smoothstep(0.95, 1.4, q.y));
				d = abs(q.x - x0) + (1.0 - lungo) * 0.4;
				w = 0.050 * (0.75 + 0.5 * rum(vec2(q.y * 5.0, 2.0)));
			} else {
				vec2 p = q + vec2(1.38, -0.96);
				p = vec2(p.x * 0.80 + p.y * 0.60, -p.x * 0.60 + p.y * 0.80);          // di sbieco sullo zigomo
				float lungo = 1.0 - smoothstep(0.62, 0.92, abs(p.x));
				d = abs(p.y - 0.07 * sin(p.x * 3.0)) + (1.0 - lungo) * 0.4;
				w = 0.056 * (0.75 + 0.5 * rum(vec2(p.x * 5.0, 7.0)));
				float punto = abs(fract(p.x * 3.4 + 0.5) - 0.5) / 3.4;                 // i punti di sutura di traverso
				d = min(d, max(max(punto - 0.012, (abs(p.y) - 0.19) * 0.8 + 0.02), abs(p.x) - 0.62) + 0.03);
			}
			float dentro = 1.0 - smoothstep(w * 0.45, w, d);
			float bordo = (1.0 - smoothstep(w, w * 3.0, d)) * (1.0 - dentro);
			c = mix(c, c * vec3(0.58, 0.32, 0.30), bordo * 0.8);
			c = mix(c, c * vec3(1.10, 0.82, 0.79) + vec3(0.055, 0.026, 0.024), dentro);
			ruvido = mix(ruvido, 0.38, dentro);
			alto = bordo * 0.6 - dentro * 0.4;
		} else if (segno == 3) {
			// tre pennellate per guancia
			for (int i = 0; i < 3; i++) {
				float fi = float(i);
				m = max(m, tratto(vec2(ax, q.y), vec2(1.02 + 0.10 * fi, 0.62 + 0.37 * fi), vec2(2.25 - 0.20 * fi, 0.36 + 0.36 * fi), 0.135, 0.035, mosso));
			}
		} else if (segno == 4) {
			// fascia sugli occhi, da tempia a tempia
			float h = 0.50 + 0.05 * sin(q.x * 2.3) - 0.07 * smoothstep(1.4, 2.6, ax);
			m = (1.0 - smoothstep(h - 0.07, h, abs(q.y - 0.04) + mosso * 1.6)) * (1.0 - smoothstep(2.35, 2.75, ax + mosso * 3.0));
		} else if (segno == 5) {
			// lacrime: una riga lunga e una corta sotto ogni occhio
			m = tratto(vec2(ax, q.y), vec2(0.98, 0.30), vec2(1.06, 2.05), 0.105, 0.018, mosso * 0.7);
			m = max(m, tratto(vec2(ax, q.y), vec2(1.36, 0.26), vec2(1.42, 1.15), 0.070, 0.014, mosso * 0.6));
			m = max(m, 1.0 - smoothstep(0.055, 0.075, length(vec2(ax - 1.07, q.y - 2.22))));
		} else if (segno == 6) {
			// falce di luna sulla fronte, con una stella
			vec2 p = (q - vec2(0.0, -1.34)) / 1.22;
			m = (1.0 - smoothstep(0.40, 0.43, length(p) + mosso * 0.4)) * smoothstep(0.35, 0.38, length(p + vec2(0.0, 0.17)));
			vec2 s = abs(p + vec2(0.0, 0.10));
			m = max(m, 1.0 - smoothstep(0.045, 0.075, s.x + s.y * 0.6 + 2.2 * sqrt(s.x * s.y)));
		} else if (segno == 7) {
			// fiamma a tre lingue sulla fronte
			vec2 p = (q - vec2(0.0, -0.90)) / 1.22;
			m = max(petalo(p, 0.0, 0.86, 0.13), max(petalo(p + vec2(0.05, 0.03), 0.52, 0.56, 0.095), petalo(p + vec2(-0.05, 0.03), -0.52, 0.56, 0.095)));
			m = max(m, 1.0 - smoothstep(0.05, 0.07, length(p - vec2(0.0, 0.11))));
		} else if (segno == 8) {
			// mezza maschera: metà viso dipinta, col bordo a onde; attorno all'occhio resta un filo di pelle
			float x0 = 0.02 + 0.10 * sin(q.y * 4.2 + 0.6) * smoothstep(-1.6, -0.4, q.y);
			float sotto = 1.12 + 0.34 * sin(q.x * 3.1 - 0.4) - 0.30 * smoothstep(1.4, 2.4, q.x);
			m = smoothstep(x0 - 0.03, x0 + 0.03, q.x + mosso) * (1.0 - smoothstep(sotto - 0.05, sotto + 0.03, q.y + mosso)) * smoothstep(-2.0, -1.75, q.y + 0.25 * sin(q.x * 2.6) + mosso);
			m *= 1.0 - smoothstep(2.3, 2.65, q.x + mosso * 2.0);
			float occhio = length((q - vec2(1.0, 0.0)) / vec2(0.78, 0.46));
			m *= smoothstep(0.045, 0.075, abs(occhio - 1.0));
		}
		if (segno >= 3) {
			c = mix(c, segno_col * (0.48 + 0.42 * setole), m * (0.95 - 0.35 * (1.0 - setole)));
			ruvido = mix(ruvido, 0.7, m * 0.6);
		}
	}
	ALBEDO = c;
	ROUGHNESS = clamp(ruvido, 0.25, 1.0);
	// con di più, sotto le luci di posa della soglia il naso sembrava bagnato; le pelli scure invece si leggono dai riflessi
	SPECULAR = mix(0.24, 0.62, 1.0 - smoothstep(0.015, 0.14, dot(c, vec3(0.2126, 0.7152, 0.0722))));
	NORMAL_MAP = texture(rilievo_t, UV).rgb;
	// un filo di rosso dove la luce passa: la pelle non è argilla
	BACKLIGHT = c * vec3(0.17, 0.06, 0.04) * pelle;
}

shader_type spatial;
// La luna d'acqua del Giardino della Fonte nello stile antico: prende il posto di fonte_luna.gdshader (Antico.RIFATTI) coi suoi stessi parametri. È acqua di stagno che sta su da sola: di giorno la luna
// sta sul fondo, spenta, e attorno si vede il mondo a testa in giù (il cielo sotto, il lastricato sopra, chi gioca nel mezzo); di notte è una luna d'osso coi suoi mari, mezza in ombra. Prima era una biglia di vetro azzurra.
render_mode cull_back, diffuse_lambert, specular_disabled;
#define NUBI_ANTICHE

#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

// (i nomi cominciano con `fonte_`: un parametro che si chiama come una variabile di cielo() le prende il posto)
uniform vec3 fonte_verso = vec3(0.0, 0.0, 1.0);          // dove sta chi guarda, dalla sfera (in locale)
uniform float fonte_gonfia : hint_range(0.0, 1.0) = 0.0;
uniform vec3 fonte_mezzo = vec3(0.0);                     // il centro della sfera e il piano del giardino, nel mondo
uniform float fonte_suolo = 0.0;
global uniform float notte;
global uniform vec4 chi_gioca;

varying vec3 pm;
varying vec3 nm;
varying vec3 su_sfera;                       // il punto della sfera ferma: ci sta disegnata la luna

// Quanto è lontana dal centro l'acqua in quella direzione: tre onde lente che si incrociano, il labbro tirato in giù dai fili che salgono, la goccia che si allunga.
float raggio(vec3 n, float t) {
	float o = sin(n.x * 3.3 + t * 1.25) * sin(n.y * 2.9 - t * 0.95) + 0.7 * sin(n.z * 4.1 + n.x * 2.2 + t * 1.6) * cos(n.y * 3.7 + t * 0.7) + 0.35 * sin(n.x * 9.0 - n.z * 7.0 + t * 2.9);
	float g = max(dot(n, fonte_verso), 0.0);
	return 1.0 + 0.030 * o + 0.10 * pow(max(-n.y, 0.0), 5.0) + fonte_gonfia * (0.42 * pow(g, 7.0) + 0.20 * pow(g, 34.0) - 0.05);
}

void vertex() {
	vec3 n = normalize(VERTEX);
	vec3 a = normalize(abs(n.y) < 0.9 ? cross(n, vec3(0.0, 1.0, 0.0)) : cross(n, vec3(1.0, 0.0, 0.0))), b = cross(n, a);
	const float e = 0.035;
	vec3 p0 = n * raggio(n, TIME), n1 = normalize(n + a * e), n2 = normalize(n + b * e);
	vec3 nn = normalize(cross(n1 * raggio(n1, TIME) - p0, n2 * raggio(n2, TIME) - p0));
	NORMAL = dot(nn, n) < 0.0 ? -nn : nn;
	VERTEX = p0 * length(VERTEX);
	su_sfera = mat3(MODEL_MATRIX) * n;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

// Che cosa si incontra andando da `p` verso `d`: il cielo, la fila nera degli alberi, le pietre ad anelli, il prato; e la figura scura di chi gioca.
vec3 attorno(vec3 p, vec3 d) {
	float az = atan(d.x, d.z), colline = 0.05 + 0.13 * rum(vec2(az * 2.3, 3.0)) + 0.05 * rum(vec2(az * 7.0, 7.0));
	vec3 c, lontano = foschia * 0.42;
	// fra il cielo e la terra c'è la foschia: con una fila d'alberi nera e a denti, la palla sembrava tagliata a metà
	if (d.y > -0.03) c = mix(mix(lontano, lontano * 0.55, smoothstep(0.0, colline, d.y)), cielo(d), smoothstep(colline - 0.012, colline + 0.05, d.y));
	else {
		vec2 q = (p + d * ((p.y - fonte_suolo) / -d.y)).xz - fonte_mezzo.xz;
		float r = length(q), anello = floor(r * 1.25), pezzo = (atan(q.x, q.y) / 6.2832 + 0.5) * (9.0 + 5.0 * anello) + 0.37 * anello;
		vec3 selci = vec3(0.150, 0.138, 0.116) * (0.55 + 0.80 * a_caso(vec2(anello, floor(pezzo)))) * mix(0.25, 1.0, step(0.13, fract(r * 1.25)) * step(0.08, fract(pezzo)));
		c = mix(selci, vec3(0.082, 0.076, 0.026) * (0.6 + 0.8 * rum(q * 1.3)), smoothstep(13.6, 14.6, r + 1.6 * rum(q * 0.7)));
		c = mix(c, vec3(0.018, 0.021, 0.015), step(r, 2.3)) * mix(1.0, 0.22, notte);
		c = mix(c, lontano, smoothstep(7.0, 46.0, r) * 0.92);
	}
	// chi gioca: un'ombra in piedi (la distanza fra il raggio e una linea dritta alta un metro e mezzo)
	vec2 o = chi_gioca.xz - p.xz, dd = d.xz;
	float l2 = dot(dd, dd);
	if (l2 > 1e-4) {
		float t = dot(o, dd) / l2, y = p.y + d.y * t - (chi_gioca.y - 1.1), lato = length(o - dd * t);
		if (t > 0.0 && lato + 0.16 * smoothstep(1.2, 1.7, y) < 0.35 && y > 0.0 && y < 1.74) c = mix(c, vec3(0.010, 0.008, 0.007), 0.88);
	}
	return c;
}

void fragment() {
	// il pixel dipinto sta sul piano di chi guarda: una palla non ha un lato da cui stendere la pelle
	vec2 b = VERTEX.xy - (VIEW_MATRIX * vec4(fonte_mezzo, 1.0)).xy, t = b * 110.0, s = al_centro((floor(t) + 0.5 - t) / 110.0, dFdx(b), dFdy(b));
	vec3 px = dFdx(pm), py = dFdy(pm);
	s *= min(1.0, 0.03 / max(length(px * s.x + py * s.y), 1e-4));
	vec3 p = pm + px * s.x + py * s.y, n = normalize(nm + dFdx(nm) * s.x + dFdy(nm) * s.y), f0 = normalize(su_sfera + dFdx(su_sfera) * s.x + dFdy(su_sfera) * s.y);
	vec3 i = normalize(p - CAMERA_POSITION_WORLD), w = f0 * 7.0;
	float tt = floor(TIME * 8.0) / 8.0;
	n = normalize(n + 0.050 * vec3(sin(w.y * 2.1 + tt * 2.3) * cos(w.z * 1.7 - tt), sin(w.z * 2.4 - tt * 1.9), cos(w.x * 2.2 + tt * 2.1) * sin(w.y * 1.3)));
	float dritto = clamp(-dot(i, n), 0.0, 1.0), f = 0.05 + 0.80 * pow(1.0 - dritto, 2.8);
	// attraverso la palla: dentro, dall'altra parte, fuori
	vec3 d1 = refract(i, n, 0.752), q = n + d1 * (-2.0 * dot(n, d1)), d2 = refract(d1, -normalize(q), 1.33);
	if (dot(d2, d2) < 0.01) d2 = reflect(d1, -normalize(q));
	vec3 sotto = attorno(fonte_mezzo + q * 1.02, normalize(d2)) * vec3(0.74, 0.74, 0.60) * (0.55 + 0.45 * dritto), sopra = attorno(p, normalize(reflect(i, n)));

	// la luna: gira pianissimo, e l'acqua la fa tremare
	float g = tt * 0.03, cg = cos(g), sg = sin(g);
	vec3 m = vec3(f0.x * cg - f0.z * sg, f0.y, f0.x * sg + f0.z * cg);
	m = normalize(m + 0.030 * vec3(sin(m.y * 9.0 + tt * 1.7), sin(m.z * 8.0 - tt * 1.3), cos(m.x * 9.0 + tt * 1.5)));
	vec3 lume = normalize((INV_VIEW_MATRIX * vec4(-0.62, 0.52, 0.58, 0.0)).xyz), lm = vec3(lume.x * cg - lume.z * sg, lume.y, lume.x * sg + lume.z * cg);
	float mari = smoothstep(0.45, 0.58, 0.62 * rum3(m * 2.1 + 3.0) + 0.38 * rum3(m * 5.3 + 9.0)), rilievo = 0.0;
	for (int k = 0; k < 9; k++) {
		float a = float(k) * 2.399, y = 0.82 - 1.6 * float(k) / 8.0, r = 0.12 + 0.16 * fract(float(k) * 0.618 + 0.2);
		vec3 c = vec3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)), fuori = m - c;
		float dist = length(fuori) / r;
		if (dist < 1.25) rilievo += dot(fuori / max(length(fuori), 1e-3), lm) * (smoothstep(0.55, 0.90, dist) * (1.0 - smoothstep(0.90, 0.98, dist)) * -0.75 + smoothstep(0.92, 1.0, dist) * (1.0 - smoothstep(1.02, 1.25, dist)) * 0.45) - 0.10 * step(dist, 0.9);
	}
	vec3 pelle = textureLod(scolpite, vec3(vec2(atan(m.x, m.z) * 0.9, m.y * 1.1), float(PIETRA)), 1.0).rgb;
	vec3 luna = mix(vec3(0.62, 0.555, 0.415), vec3(0.235, 0.205, 0.155), mari) * (0.66 + 0.80 * pelle.r) * (1.0 + rilievo) * (0.07 + 0.93 * smoothstep(-0.22, 0.72, dot(f0, lume)));
	float dentro = smoothstep(0.16, 0.52, dritto);          // sull'orlo c'è solo acqua

	vec3 col = mix(sotto, sopra, f);
	// di giorno la luna c'è lo stesso, affogata: si vede sul fondo, spenta, attraverso l'acqua scura
	col = mix(mix(col * 0.58, luna * 0.30 + col * 0.16, dentro * 0.72), mix(col * 0.60, luna, dentro * 0.94), notte);
	// una finestra di cielo, in alto da un lato: un tocco di pennello solo
	vec3 occhio = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	col += vec3(0.42, 0.40, 0.35) * mix(0.55, 0.30, notte) * step(length((occhio.xy - vec2(-0.44, 0.56)) * vec2(1.0, 1.7) + 0.05 * sin(occhio.yx * 31.0)), 0.13);
	ALBEDO = vec3(0.012, 0.013, 0.010);
	ROUGHNESS = 1.0;
	EMISSION = col;
}

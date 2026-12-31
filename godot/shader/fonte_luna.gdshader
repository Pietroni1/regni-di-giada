shader_type spatial;
// La luna d'acqua del Giardino della Fonte (luogo_giardino.gd): una sfera d'acqua che sta per aria e trema. Non è trasparente: ogni punto calcola da sé che cosa si vede attraverso una palla d'acqua, cioè il mondo a
// testa in giù. Il raggio entra, si piega, esce dall'altra parte; dove va a finire c'è il cielo vero (la stessa funzione della volta) o il giardino, coi cerchi del lastricato. Sull'orlo si specchia quello che sta davanti:
// chi gioca compreso. Quando si avvicina, la sfera si gonfia verso di lui come una goccia che sta per cadere.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"

// (i nomi cominciano con `fonte_`: `verso` è anche una variabile dentro cielo(), e Godot metteva il parametro al suo posto)
uniform vec3 fonte_verso = vec3(0.0, 0.0, 1.0);   // dove sta chi guarda, dalla sfera (in locale)
uniform float fonte_gonfia : hint_range(0.0, 1.0) = 0.0;
uniform vec3 fonte_mezzo = vec3(0.0);              // il centro della sfera e il piano del giardino, nel mondo
uniform float fonte_suolo = 0.0;
global uniform float notte;
global uniform vec4 chi_gioca;

varying vec3 pm;
varying vec3 su_sfera;                       // il punto della sfera ferma: ci stanno disegnati i crateri

// Quanto è lontana dal centro l'acqua in quella direzione: tre onde lente che si incrociano, il labbro tirato in giù dai fili che salgono, la goccia che si allunga.
float raggio(vec3 n, float t) {
	float o = sin(n.x * 3.3 + t * 1.25) * sin(n.y * 2.9 - t * 0.95) + 0.7 * sin(n.z * 4.1 + n.x * 2.2 + t * 1.6) * cos(n.y * 3.7 + t * 0.7) + 0.35 * sin(n.x * 9.0 - n.z * 7.0 + t * 2.9);
	float g = max(dot(n, fonte_verso), 0.0);
	return 1.0 + 0.030 * o + 0.10 * pow(max(-n.y, 0.0), 5.0) + fonte_gonfia * (0.42 * pow(g, 7.0) + 0.20 * pow(g, 34.0) - 0.05);
}

void vertex() {
	vec3 n = normalize(VERTEX);
	su_sfera = n;
	vec3 a = normalize(abs(n.y) < 0.9 ? cross(n, vec3(0.0, 1.0, 0.0)) : cross(n, vec3(1.0, 0.0, 0.0))), b = cross(n, a);
	const float e = 0.035;
	vec3 p0 = n * raggio(n, TIME);
	vec3 n1 = normalize(n + a * e), n2 = normalize(n + b * e);
	vec3 p1 = n1 * raggio(n1, TIME), p2 = n2 * raggio(n2, TIME);
	vec3 nn = normalize(cross(p1 - p0, p2 - p0));
	NORMAL = dot(nn, n) < 0.0 ? -nn : nn;
	VERTEX = p0 * length(VERTEX);
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Che cosa si incontra andando da `p` verso `d`: il cielo, il lastricato a cerchi, il prato; e la figura scura di chi gioca.
vec3 attorno(vec3 p, vec3 d) {
	vec3 c;
	float chiaro = mix(0.80, 0.075, notte);
	if (d.y > -0.015) {
		c = cielo(normalize(d));
		c = mix(vec3(0.10, 0.16, 0.10) * chiaro * 1.4, c, smoothstep(-0.015, 0.05, d.y - 0.05 * sin(atan(d.x, d.z) * 9.0) - 0.03 * sin(atan(d.x, d.z) * 23.0)));      // gli alberi all'orizzonte
	} else {
		vec3 q = p + d * ((p.y - fonte_suolo) / -d.y);
		float r = length(q.xz - fonte_mezzo.xz);
		float onda = 0.5 + 0.5 * cos(r * 2.6);
		vec3 selci = mix(vec3(0.30, 0.33, 0.42), vec3(0.62, 0.62, 0.64), onda);
		c = mix(selci, vec3(0.20, 0.30, 0.10), smoothstep(14.4, 15.4, r)) * chiaro;
		c = mix(c, vec3(0.30, 0.55, 1.0) * mix(0.55, 0.40, notte), smoothstep(2.6, 2.3, r));        // l'acqua della vasca, giù sotto
	}
	// chi gioca: un'ombra in piedi (la distanza fra il raggio e una linea dritta alta un metro e mezzo)
	vec2 o = chi_gioca.xz - p.xz, dd = d.xz;
	float l2 = dot(dd, dd);
	if (l2 > 1e-4) {
		float t = dot(o, dd) / l2;
		float y = p.y + d.y * t - (chi_gioca.y - 1.1), lato = length(o - dd * t);
		float dentro = step(0.0, t) * smoothstep(0.40, 0.30, lato + 0.16 * smoothstep(1.2, 1.7, y)) * smoothstep(-0.02, 0.04, y) * smoothstep(1.78, 1.70, y);
		c = mix(c, vec3(0.05, 0.045, 0.06) * mix(1.0, 0.5, notte), 0.86 * dentro);
	}
	return c;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 i = normalize(pm - CAMERA_POSITION_WORLD);
	// increspature fini
	vec3 w = su_sfera * 7.0;
	n = normalize(n + 0.045 * vec3(sin(w.y * 2.1 + TIME * 2.3) * cos(w.z * 1.7 - TIME), sin(w.z * 2.4 - TIME * 1.9), cos(w.x * 2.2 + TIME * 2.1) * sin(w.y * 1.3)));
	float f = pow(1.0 - clamp(-dot(i, n), 0.0, 1.0), 3.2);
	// attraverso la palla: dentro, dall'altra parte, fuori
	vec3 d1 = refract(i, n, 0.752);
	vec3 q = n + d1 * (-2.0 * dot(n, d1));
	vec3 d2 = refract(d1, -normalize(q), 1.33);
	if (dot(d2, d2) < 0.01) d2 = reflect(d1, -normalize(q));
	vec3 sotto = attorno(fonte_mezzo + q * 1.02, normalize(d2));
	vec3 sopra = attorno(pm, reflect(i, n));
	// i crateri: ombre tonde dentro l'acqua, che girano pianissimo
	float g = TIME * 0.035;
	vec3 s = vec3(su_sfera.x * cos(g) - su_sfera.z * sin(g), su_sfera.y, su_sfera.x * sin(g) + su_sfera.z * cos(g));
	float mari = smoothstep(0.47, 0.66, 0.65 * rum3(s * 2.3 + 3.0) + 0.35 * rum3(s * 5.1 + 9.0)) * 0.55, crat = 0.0;
	for (int k = 0; k < 7; k++) {
		float a = float(k) * 2.399, y = 0.78 - 1.5 * float(k) / 6.0;
		vec3 c = vec3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y));
		float r = 0.17 + 0.13 * fract(float(k) * 0.618), dist = distance(s, c) / r;
		crat += (smoothstep(1.0, 0.82, dist) * 0.5 - smoothstep(0.16, 0.0, abs(dist - 1.0)) * 0.75) * 0.8;
	}
	float disegno = 1.0 - clamp(mari + 0.42 * crat, -0.45, 0.62);
	vec3 col = mix(sotto * vec3(0.80, 0.93, 1.0), sopra * 1.15 + vec3(0.10, 0.14, 0.20) * mix(0.8, 0.25, notte), clamp(f * 0.85 + 0.06, 0.0, 1.0));
	// di notte la luce sta nell'acqua: bianca al centro, azzurra verso l'orlo
	float cuore = pow(clamp(-dot(i, n), 0.0, 1.0), 1.4);
	vec3 luna = mix(vec3(0.16, 0.42, 1.0), vec3(0.72, 0.88, 1.0), cuore) * disegno;
	ALBEDO = vec3(0.02, 0.03, 0.04);
	METALLIC = 0.0;
	ROUGHNESS = 0.04;
	SPECULAR = 0.8;
	EMISSION = mix(col * mix(1.0, 0.82 + 0.18 * disegno, 0.9), col * 0.34 + luna * 1.05, notte) + vec3(0.55, 0.80, 1.0) * f * mix(0.10, 0.45, notte);
}

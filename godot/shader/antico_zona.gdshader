shader_type spatial;
// Dove sta per colpire un Esattore (incursione.gd): il pavimento si crepa e arde a pixel dentro la forma, sempre più fitto, finché il colpo arriva. Un quadro solo grande quanto l'arena: la
// forma è scritta nei numeri (le stesse di shared/incursioni.js, `dentroForma`). Tutto è fermo su quadretti di sei centimetri.
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled;
#include "res://shader/mano.gdshaderinc"

uniform int forma = 0;                 // 0 cerchio o anello, 1 settore, 2 striscia, 3 salvo (tutto tranne i cerchi), 4 mano (dove.w: 1 destra, -1 sinistra; raggi.y: metri per unità)
uniform vec4 dove = vec4(0.0);         // x, z, verso, mezza apertura (settore) o mezza larghezza (striscia)
uniform vec2 raggi = vec2(0.0, 5.0);   // da, a (striscia: y = mezza lunghezza)
uniform vec4 punti[4];                 // salvo: x, z, r, 1 se c'è
uniform float quanto = 0.0;            // 0 appena annunciato … 1 il colpo arriva
uniform float lampo = 0.0;             // il momento del colpo
uniform float spento = 0.0;            // le chiazze che restano: 1 = se ne sta andando
uniform vec3 colore : source_color = vec3(1.0, 0.30, 0.06);
uniform vec3 cuore : source_color = vec3(1.0, 0.85, 0.45);
uniform vec3 fondo : source_color = vec3(0.05, 0.008, 0.004);
uniform float chiazza = 0.0;           // 1 = una chiazza che resta (inchiostro), non un annuncio
uniform vec4 arena = vec4(-30.0, -30.0, 30.0, 30.0);   // il pavimento: fuori non c'è niente da segnare
uniform float tondo = 0.0;
varying vec2 p;

float h21(vec2 q) { q = fract(q * vec2(123.34, 456.21)); q += dot(q, q + 45.32); return fract(q.x * q.y); }
float rum(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
// distanza dal bordo di una cella: le crepe
float crepe(vec2 q) {
	vec2 i = floor(q), f = fract(q); float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float d = length(g + vec2(h21(i + g), h21(i + g + 17.0)) * 0.8 + 0.1 - f); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d; }
	return d2 - d1;
}
// quanto si è dentro (metri dal bordo, positivo dentro)
float dentro(vec2 q) {
	if (forma == 3) {
		float d = 99.0;
		for (int i = 0; i < 4; i++) if (punti[i].w > 0.5) d = min(d, length(q - punti[i].xy) - punti[i].z);
		return d;
	}
	vec2 v = q - dove.xy;
	if (forma == 4) { float s = sin(dove.z), c = cos(dove.z); return -mano(vec2((v.x * c - v.y * s) * dove.w, v.x * s + v.y * c) / raggi.y) * raggi.y; }
	if (forma == 2) {
		float s = sin(dove.z), c = cos(dove.z);
		return min(raggi.y - abs(v.x * s + v.y * c), dove.w - abs(v.x * c - v.y * s));
	}
	float l = length(v), d = min(raggi.y - l, raggi.x > 0.0 ? l - raggi.x : 99.0);
	if (forma == 1) { float a = atan(v.x, v.y) - dove.z; a = atan(sin(a), cos(a)); d = min(d, (dove.w - abs(a)) * max(l, 0.5)); }
	return d;
}

void vertex() { p = VERTEX.xz; }

void fragment() {
	vec2 q = (floor(p * 16.0) + 0.5) / 16.0;
	if (q.x < arena.x || q.y < arena.y || q.x > arena.z || q.y > arena.w || (tondo > 0.0 && length(q) > tondo)) discard;
	float d = dentro(q);
	if (d < 0.0) discard;
	float batte = 0.5 + 0.5 * sin(TIME * mix(5.0, 16.0, quanto));
	float g = h21(floor(p * 16.0) + floor(TIME * 7.0));
	float n = rum(q * 0.9 + vec2(0.0, TIME * 0.25)) * 0.6 + rum(q * 2.7 - TIME * 0.4) * 0.4;
	if (chiazza > 0.5) {
		// l'inchiostro: nero, coi bordi mossi e dentro qualche segno che si accende
		float orlo = d + (rum(q * 1.7) - 0.5) * 1.6 - spento * 5.0;
		if (orlo < 0.0) discard;
		float vena = step(crepe(q * 0.55 + rum(q * 0.6) * 0.8), 0.045) * step(0.45, n);
		ALBEDO = mix(fondo, colore, vena * (0.35 + 0.35 * batte) + step(orlo, 0.12) * 0.8);
		ALPHA = 0.94;
	} else {
		float larga = mix(0.030, 0.16, quanto * quanto), c = crepe(q * 0.62 + rum(q * 0.5) * 0.6);
		float crepa = step(c, larga), brace = step(1.0 - quanto * 0.75, n + (g - 0.5) * 0.25);
		float bordo = step(d, 0.20) + step(d, 0.55) * step(0.5, h21(floor(p * 16.0) + 3.0)) * 0.6;
		vec3 col = mix(fondo, colore * 0.55, brace * 0.75);
		col = mix(col, mix(colore, cuore, step(c, larga * 0.35) * quanto), crepa);
		col = mix(col, mix(colore, cuore, 0.35 + 0.5 * batte * quanto), clamp(bordo, 0.0, 1.0));
		col = mix(col, cuore * 1.5, lampo);
		ALBEDO = col * (1.0 + 0.5 * quanto * batte);
		ALPHA = clamp(max(max(mix(0.42, 0.72, quanto), crepa * 0.95), clamp(bordo, 0.0, 1.0)), 0.0, 1.0) * (1.0 - spento);
	}
}

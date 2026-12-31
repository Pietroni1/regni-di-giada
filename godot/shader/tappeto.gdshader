shader_type spatial;
// Un tappeto annodato a mano, steso per terra (Tenda.tappeto): il medaglione in mezzo, il campo a rombi, due cornici, le frange ai capi corti. UV = metri dal centro.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"

uniform vec3 campo : source_color = vec3(0.40, 0.08, 0.06);
uniform vec3 scuro : source_color = vec3(0.08, 0.10, 0.19);
uniform vec3 filo : source_color = vec3(0.80, 0.62, 0.36);
uniform vec2 misura = vec2(2.2, 3.2);
uniform float logoro : hint_range(0.0, 1.0) = 0.45;

float rombo(vec2 p, vec2 r) { p = abs(p) / r; return (p.x + p.y - 1.0) * min(r.x, r.y); }
float dentro(float d) { float w = max(fwidth(d), 0.004); return smoothstep(w, -w, d); }
float riga(float d, float mezza) { return dentro(abs(d) - mezza); }

void fragment() {
	vec2 q = UV;
	float capo = misura.y * 0.5 - abs(q.y), lato = misura.x * 0.5 - abs(q.x);
	vec3 c = campo;
	if (capo < 0.10) {                                         // le frange
		float x = q.x * 62.0 + sin(capo * 40.0 + floor(q.x * 21.0)) * 0.5;
		if (abs(fract(x) - 0.5) > 0.33 || capo < 0.035 * rum(vec2(floor(x), 3.0)) || lato < 0.02) discard;
		c = filo * (0.62 + 0.45 * rum(vec2(floor(x), 9.0)));
	} else {
		float b = min(lato, capo - 0.10);                        // quanto si è lontani dall'orlo
		vec2 passo = vec2(0.26, 0.34);
		vec2 g = q / passo;
		g.x += 0.5 * mod(floor(g.y + 0.5), 2.0);
		vec2 r = (fract(g + 0.5) - 0.5) * passo;                 // il campo: rombi piccoli, sfalsati
		float d = rombo(r, vec2(0.062, 0.088));
		c = mix(c, filo, dentro(d));
		c = mix(c, scuro, dentro(d + 0.018));
		c = mix(c, campo * 1.5, dentro(d + 0.040));
		vec2 mm = vec2(min(misura.x * 0.30, 0.72), min(misura.y * 0.31, 1.10));
		float denti = 0.030 * (abs(fract(abs(q.y) * 7.0) - 0.5) * 2.0 - 0.5);      // il medaglione: rombi uno dentro l'altro, coi fianchi a denti
		float m = rombo(q, mm) + denti;
		c = mix(c, scuro, dentro(m));
		c = mix(c, filo, riga(m + 0.030, 0.011));
		c = mix(c, campo * 1.35, dentro(m + 0.120));
		c = mix(c, filo, riga(m + 0.135, 0.008));
		float s = q.x - 0.115 * sin(q.y * 11.0);                 // in mezzo, il serpente
		c = mix(c, filo, dentro(max(abs(s) - 0.032 * (1.0 - 0.45 * abs(q.y) / 0.42), abs(q.y) - 0.42)));
		c = mix(c, scuro, dentro(length((q - vec2(0.115 * sin(4.3), 0.39)) * vec2(1.0, 0.8)) - 0.013));
		float lungo = lato < capo - 0.10 ? q.y : q.x;
		float triangolo = abs(fract(lungo / 0.16) - 0.5) * 0.16;
		if (b < 0.27) {                                          // le cornici
			c = scuro;
			c = mix(c, filo, riga(b - 0.255, 0.008) + riga(b - 0.075, 0.008));
			c = mix(c, campo * 1.4, dentro(max(b - 0.165 + triangolo * 1.0 - 0.055, 0.095 - b)));
			c = mix(c, filo, dentro(length(vec2(triangolo - 0.08, b - 0.205)) - 0.016));
			c = mix(c, campo, dentro(b - 0.058));
		}
	}
	float nodi = 0.80 + 0.20 * rum(q * vec2(210.0, 160.0)) + 0.10 * sin(q.y * 420.0);
	float liso = smoothstep(0.52, 0.82, fbm(q * 1.7 + 3.0)) * logoro;            // consumato dove ci si siede, e la sabbia sugli orli
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.25, 1.02, 0.80) + 0.03, liso * 0.75);
	float polvere = smoothstep(0.30, 0.0, min(lato, capo)) * smoothstep(0.35, 0.75, fbm(q * 2.6 + 9.0)) * logoro;
	c = mix(c, vec3(0.42, 0.26, 0.14), polvere * 0.8);
	ALBEDO = c * nodi * COLOR.r;
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}

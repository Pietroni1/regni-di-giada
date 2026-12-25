shader_type spatial;
// Gli occhi di Shen, il Custode Insonne: spalancati, senza palpebre che si chiudano, ognuno guarda per conto suo a
// scatti. Su quadrati larghi 1,6 volte l'altezza (anche in MultiMesh: ogni istanza ha il suo sguardo).
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec3 iride : source_color = vec3(0.55, 0.22, 1.0);
uniform vec3 bianco : source_color = vec3(0.80, 0.76, 0.86);
uniform vec3 bordo : source_color = vec3(0.10, 0.08, 0.13);
uniform float forza = 1.7;

varying float seme;

void vertex() {
	seme = float(INSTANCE_ID) * 3.17 + MODEL_MATRIX[3].x * 0.7;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float apre = 0.74 * (1.0 - pow(abs(p.x) / 0.94, 1.9));             // la mandorla
	float d = abs(p.y) - apre;
	float px = max(fwidth(d), 0.001);
	float dentro = 1.0 - smoothstep(-px, px, d);
	float palpebra = (1.0 - smoothstep(0.10, 0.10 + px * 2.0, d)) * step(abs(p.x), 1.0);

	// lo sguardo salta da un punto all'altro e poi resta fermo
	float ritmo = TIME * (0.45 + 0.35 * h21(vec2(floor(seme * 7.0), 2.0))) + seme;
	float k = floor(ritmo), f = smoothstep(0.0, 0.10, fract(ritmo));
	vec2 a = vec2(h21(vec2(k, 1.0)), h21(vec2(k, 5.0))) - 0.5;
	vec2 b = vec2(h21(vec2(k + 1.0, 1.0)), h21(vec2(k + 1.0, 5.0))) - 0.5;
	vec2 q = (p - mix(a, b, f) * vec2(0.62, 0.22)) * vec2(1.6, 1.0);
	float r = length(q);
	float ang = atan(q.y, q.x);
	float raggi = 0.55 + 0.45 * rum(vec2(ang * 9.0, r * 5.0));
	float disco = 1.0 - smoothstep(0.50, 0.50 + px * 2.0, r);
	float anello = smoothstep(0.36, 0.50, r) * disco;
	float fessura = 1.0 - smoothstep(0.0, 0.03 + px, abs(q.x) - 0.10 * (1.0 - pow(min(abs(q.y) / 0.40, 1.0), 2.0)));
	fessura *= step(abs(q.y), 0.41);

	vec3 c = bianco * (0.62 + 0.38 * smoothstep(0.0, 0.5, apre - abs(p.y)));
	// capillari: troppe notti senza dormire
	float vene = 1.0 - smoothstep(0.0, 0.07, abs(fbm(p * vec2(5.0, 7.0) + seme) - 0.5));
	c = mix(c, vec3(0.62, 0.10, 0.18), vene * smoothstep(0.25, 0.95, abs(p.x)) * 0.8);
	c = mix(c, iride * (0.55 + 1.5 * raggi) * forza, disco);
	c = mix(c, iride * 0.25, anello * 0.7);
	c = mix(c, vec3(0.01, 0.0, 0.02), fessura);
	float lampo = 1.0 - smoothstep(0.05, 0.05 + px * 2.0, length(p - vec2(-0.12, 0.22)));
	c = mix(c, vec3(1.0), lampo * 0.9);
	if (palpebra < 0.5) { discard; }
	ALBEDO = mix(bordo + iride * 0.18 * smoothstep(0.10, 0.0, d), c, dentro);
}

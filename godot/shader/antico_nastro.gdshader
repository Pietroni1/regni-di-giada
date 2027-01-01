shader_type spatial;
// Nastri, bandiere e strisce al vento nello stile antico: prende il posto di nastro.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Stoffa vera (la tela di tools/antico/scolpite.py): si torce, è lisa, sfilacciata
// in fondo e ai lati, stinta; l'orlo è una cucitura, non una riga d'oro.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/pelli_antiche.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.7, 0.12, 0.1);
uniform vec3 orlo : source_color = vec3(0.9, 0.75, 0.35);
uniform float ampiezza = 0.12;
uniform float velocita = 2.2;
uniform float luce = 0.0;
uniform float stemma = 0.0;
uniform float frange = 0.0;
uniform float scritto = 0.0;
global uniform float notte;

varying flat float seme;
varying vec2 pl;           // metri: di lato dal mezzo, in giù dalla cucitura
varying float largo;

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float ph = w.x * 1.7 + w.z * 2.3;
	seme = fract(float(INSTANCE_ID) * 0.618 + 0.13 + fract(ph * 3.1));
	float t = UV.y;
	pl = vec2(VERTEX.x, -VERTEX.y) * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	largo = abs(pl.x) / max(abs(UV.x - 0.5), 0.001);
	float lungo = pl.y / max(t, 0.001), fa = TIME * velocita + ph + t * 4.0;
	// si gonfia e si torce su sé stesso
	float z = sin(fa) * ampiezza * t * t * 2.0, dz = (cos(fa) * 4.0 * t * t + sin(fa) * 2.0 * t) * ampiezza * 2.0;
	float gira = (sin(TIME * velocita * 0.43 + ph * 0.7 + t * 2.6) * 0.55 + 0.25 * sin(ph)) * smoothstep(0.0, 0.7, t);
	float x = VERTEX.x;
	VERTEX.x = x * cos(gira) + sin(TIME * velocita * 0.7 + ph * 1.3 + t * 3.0) * ampiezza * 0.5 * t * t;
	VERTEX.z += z + x * sin(gira);
	NORMAL = normalize(vec3(-sin(gira), dz / max(lungo, 0.05) * cos(gira), cos(gira)));
}

void fragment() {
	vec2 gx = dFdx(pl), gy = dFdy(pl), t = pl * AL_METRO, id = floor(t), manca = (id + 0.5 - t) / AL_METRO, c0 = pl + manca, s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.035 / max(length(dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y), 1e-4));
	float lungo = pl.y / max(UV.y, 0.001), lato = largo * 0.5 - abs(c0.x), sotto = lungo - c0.y, giu = clamp(c0.y / max(lungo, 0.01), 0.0, 1.0);
	// gli orli: ai lati manca qualche filo, in fondo si sfrangia a ciocche
	float filo = a_caso(vec2(id.x, seme * 50.0)), ciocca = a_caso(vec2(floor(id.x / 3.0), seme * 91.0));
	if (frange > 0.0 && (sotto < lungo * frange * (0.03 * filo + 0.13 * ciocca * ciocca) || lato < min(0.014, largo * 0.10) * a_caso(vec2(floor(id.y / 2.0), c0.x > 0.0 ? 3.0 : 8.0 + seme)) * (0.3 + giu))) discard;
	vec2 ms = c0 + floor(vec2(seme, fract(seme * 7.3)) * 256.0) / AL_METRO;
	vec4 k = textureGrad(scolpite, vec3(ms / LATO, float(TELA)), gx / LATO, gy / LATO);
	if (frange > 0.0 && largo > 0.2 && k.a > 0.985 - 0.10 * giu) discard;          // le tarme
	vec3 tinta = antica(colore, 0.35), cucito = antica(orlo, 0.5);
	float stretta = smoothstep(0.24, 0.12, largo);          // su una strisciolina la trama faceva i pioli di una scala: lì restano le pieghe per il lungo e le macchie
	float piega = a_caso(vec2(floor(id.x / 2.0), seme * 33.0)), chiaro = mix(k.r, 0.40 + 0.24 * (piega - 0.5) + 0.34 * (k.a - 0.5), stretta) + 0.10 * (k.a - 0.5) - 0.10 * smoothstep(0.45, 1.0, giu);
	vec3 c = rampa(mix(tinta, tinta * 0.55 + luma(tinta) * 0.60, k.g * 0.55), clamp(chiaro, 0.0, 1.0));
	c = mix(c, c * vec3(0.66, 0.52, 0.38), smoothstep(0.55, 1.0, giu + 0.35 * (k.a - 0.5)) * 0.7);          // in fondo, il fango e la pioggia
	if (largo > 0.2) {          // la cucitura: un punto sì e uno no
		float punto = step(1.0, lato * AL_METRO) * step(lato * AL_METRO, 2.0) * step(1.0, mod(id.y, 4.0));
		c = mix(c * (lato * AL_METRO < 4.0 ? 0.74 : 1.0), rampa(cucito, 0.42), punto * 0.8);
	}
	if (stemma > 0.0) {
		float d = length((UV - vec2(0.5, 0.35)) * vec2(1.0, 1.6));
		c = mix(c, rampa(cucito, k.r), clamp(stemma * (step(d, 0.23) - step(d, 0.15) * 0.6), 0.0, 1.0) * step(0.30, k.r + 0.3 * k.a));
	}
	if (scritto > 0.0) {
		// ogni segno sta in un quadrato: tre o quattro tratti presi a sorte, più grossi dove il pennello si è fermato
		vec2 u = vec2(c0.x / max(largo, 0.01) + 0.5, giu), q = vec2((u.x - 0.5) / 0.62 + 0.5, (u.y - 0.09) / (scritto * 0.74));
		float quale = floor(q.y) + floor(seme * 40.0) * 13.0, d = 9.0;
		vec2 g = vec2(q.x, fract(q.y) * 1.18 - 0.02);
		for (int j = 0; j < 5; j++) {
			vec3 a = vec3(a_caso(vec2(quale, float(j))), a_caso(vec2(quale + 7.0, float(j) + 3.0)), a_caso(vec2(quale + 3.0, float(j) + 9.0)));
			vec2 da = vec2(mix(0.06, 0.34, a.x), mix(0.10, 0.90, a.y)), al = j < 3 ? vec2(mix(0.66, 0.94, a.z), da.y + 0.08 * (a.x - 0.5)) : vec2(da.x + 0.5 * a.z + 0.10 * (a.x - 0.5), mix(0.70, 0.98, a.z));
			if (j > 2) da = vec2(al.x + 0.06 * (a.y - 0.5), mix(0.04, 0.30, a.y));
			vec2 v = al - da;
			float h = clamp(dot(g - da, v) / dot(v, v), 0.0, 1.0);
			d = min(d, length(g - da - v * h) - mix(0.060, 0.034, h));
		}
		c = mix(c, vec3(0.010, 0.007, 0.006), step(d, 0.0) * step(0.09, u.y) * step(u.y, 0.88) * step(0.0, g.y) * step(g.y, 1.0) * mix(0.90, 0.45, k.g));
	}
	ALBEDO = c;
	EMISSION = c * luce * 0.5 * notte;
	ROUGHNESS = 1.0;
	LIGHT_VERTEX = VERTEX + dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y;
	NORMAL = normalize(NORMAL + dFdx(NORMAL) * s.x + dFdy(NORMAL) * s.y);
}

void light() {          // stoffa sottile: la luce che viene da dietro ci passa per metà
	float a = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, max(a, -a * 0.55), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

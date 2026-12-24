shader_type spatial;
// Nastri, stendardi e lembi mossi dal vento: la striscia è appesa per il bordo alto (UV.y = 0) e ondeggia di più verso
// il fondo. La fase dipende dalla posizione nel mondo, così due nastri vicini non si muovono uguali. Niente parametri
// per istanza: un solo materiale per colore.
render_mode diffuse_burley, cull_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.7, 0.12, 0.1);
uniform vec3 orlo : source_color = vec3(0.9, 0.75, 0.35);
uniform float ampiezza = 0.12;
uniform float velocita = 2.2;
uniform float luce = 0.0;          // nastri spiritati che brillano
uniform float stemma = 0.0;        // disco d'oro al centro (stendardi)
uniform float frange = 0.0;        // fondo sfilacciato
uniform float scritto = 0.0;       // una colonna di segni a pennello, i nomi di qualcuno (segni inventati, non una scrittura vera): vale larghezza su altezza della striscia

varying flat float seme;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = w.x * 1.7 + w.z * 2.3;
	seme = fract(float(INSTANCE_ID) * 0.618 + 0.13);
	float t = UV.y;
	VERTEX.z += sin(TIME * velocita + ph + t * 4.0) * ampiezza * t * t * 2.0;
	VERTEX.x += sin(TIME * velocita * 0.7 + ph * 1.3 + t * 3.0) * ampiezza * 0.5 * t * t;
}

void fragment() {
	if (frange > 0.0 && UV.y > 0.9 - 0.06 * rum(vec2(UV.x * 30.0, 0.0)) * frange) {
		discard;
	}
	float bordo = max(step(UV.x, 0.08), step(0.92, UV.x));
	float trama = 0.9 + 0.1 * rum(vec2(UV.x * 40.0, UV.y * 80.0));
	vec3 c = mix(colore, orlo, bordo) * trama;
	float d = length((UV - vec2(0.5, 0.35)) * vec2(1.0, 1.6));
	float disco = stemma * (smoothstep(0.24, 0.22, d) - smoothstep(0.16, 0.14, d) * 0.6);
	c = mix(c, orlo, disco);
	if (scritto > 0.0) {
		// ogni segno sta in un quadrato: tre o quattro tratti presi a sorte, più grossi dove il pennello si è fermato
		vec2 q = vec2((UV.x - 0.5) / 0.62 + 0.5, (UV.y - 0.09) / (scritto * 0.74));
		float quale = floor(q.y) + floor(seme * 40.0) * 13.0, d = 9.0;
		vec2 g = vec2(q.x, fract(q.y) * 1.18 - 0.02);
		for (int k = 0; k < 5; k++) {
			vec3 a = vec3(h21(vec2(quale, float(k))), h21(vec2(quale + 7.0, float(k) + 3.0)), h21(vec2(quale + 3.0, float(k) + 9.0)));
			vec2 da = vec2(mix(0.06, 0.34, a.x), mix(0.10, 0.90, a.y)), al = k < 3 ? vec2(mix(0.66, 0.94, a.z), da.y + 0.08 * (a.x - 0.5)) : vec2(da.x + 0.5 * a.z + 0.10 * (a.x - 0.5), mix(0.70, 0.98, a.z));
			if (k > 2) { da = vec2(al.x + 0.06 * (a.y - 0.5), mix(0.04, 0.30, a.y)); }
			vec2 v = al - da;
			float t = clamp(dot(g - da, v) / dot(v, v), 0.0, 1.0);
			d = min(d, length(g - da - v * t) - mix(0.055, 0.030, t));
		}
		float c_e = step(0.09, UV.y) * step(UV.y, 0.88) * step(0.0, g.y) * step(g.y, 1.0);
		c = mix(c, vec3(0.10, 0.03, 0.12), smoothstep(0.02, -0.02, d) * c_e * 0.92);
	}
	ALBEDO = c;
	EMISSION = c * luce;
	ROUGHNESS = 0.85;
	SPECULAR = 0.1;
}

shader_type spatial;
// Il ciliegio di Ciliegio Ostinato (anime.gd; la forma: tools/effetti/anime.py). `cresce` 0-1: il legno sale dal piede alle punte, e i fiori si aprono appena ci arriva. COLOR.g: quando tocca a
// ogni punto; nei fiori UV.y e UV2 dicono dov'è il centro, da cui si aprono. Il piede si perde nell'aria: segue chi cammina, e non deve sembrare piantato.
render_mode cull_disabled, shadows_disabled, diffuse_burley;
#include "res://shader/comune.gdshaderinc"
uniform vec3 legno : source_color = vec3(0.20, 0.10, 0.12);
uniform vec3 colore : source_color = vec3(1.0, 0.55, 0.72);
uniform vec3 chiaro : source_color = vec3(1.0, 0.92, 0.95);
uniform float cresce = 1.0;
uniform float fase = 0.0;
uniform float luce = 0.55;
varying vec3 pm;

void vertex() {
	vec3 v = VERTEX;
	pm = v;
	float fiore = step(0.5, COLOR.b);
	float s = smoothstep(COLOR.g - 0.10, COLOR.g + 0.06, cresce * 1.08) * (1.0 - smoothstep(0.0, 0.7, fase * 1.4 - h31(floor(v * 9.0)) * 0.5));
	s = s * (1.0 + 0.35 * sin(s * 3.1416));
	v -= vec3(UV.y, UV2.x, UV2.y) * (1.0 - s) * fiore;
	v.x += (sin(TIME * 1.5 + v.y * 1.4) * 0.020 + sin(TIME * 3.7 + v.y * 5.0 + v.z * 7.0) * 0.006 * fiore) * v.y;
	VERTEX = v;
}

void fragment() {
	float fiore = step(0.5, COLOR.b);
	float g = rum3(pm * vec3(14.0, 7.0, 14.0)), c0 = rum3(pm * 22.0);
	if (fiore < 0.5 && (COLOR.g > cresce * 1.05 || c0 < 1.0 - pm.y / 0.42 || c0 < fase * 1.1)) discard;
	vec3 fi = mix(colore, chiaro, clamp(UV.x * 1.1 - 0.15, 0.0, 1.0)) * COLOR.r;
	fi = mix(vec3(0.86, 0.16, 0.32), fi, smoothstep(0.06, 0.36, UV.x));                      // il cuore scuro
	vec3 le = legno * (0.55 + 0.9 * g) * (0.6 + 0.5 * COLOR.r);
	ALBEDO = mix(le, fi, fiore);
	EMISSION = mix(le * 0.30, fi * luce, fiore) + colore * 0.9 * (1.0 - fiore) * smoothstep(0.10, 0.0, cresce * 1.05 - COLOR.g) * step(cresce, 0.999);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}

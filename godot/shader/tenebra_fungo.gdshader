shader_type spatial;
// Funghi luminosi e cespi fioriti dello stile «notte incantata» (un MultiMesh): COLOR.rgb = colore, COLOR.a = quanto fa
// luce (1 fungo acceso, 0 solo fiori). UV.y = altezza nella forma: il cappello brilla di più sull'orlo e a puntini.
#include "res://shader/comune.gdshaderinc"
global uniform float notte;                // di giorno la luce propria quasi si spegne
varying vec3 pm;
varying vec4 tinta;

void vertex() {
	pm = VERTEX;
	tinta = COLOR;
}

void fragment() {
	float punti = smoothstep(0.32, 0.12, celle(pm.xz * 9.0 + pm.y * 3.0).x);
	float su = smoothstep(0.0, 0.5, UV.y);
	vec3 base = mix(vec3(0.03, 0.06, 0.03), tinta.rgb, mix(punti * 0.9, 0.35 + 0.65 * punti, tinta.a));
	ALBEDO = base;
	ROUGHNESS = 0.8;
	EMISSION = tinta.rgb * (tinta.a * (0.5 + 1.6 * punti) * (0.6 + 0.4 * su) + (1.0 - tinta.a) * punti * 0.35) * (0.85 + 0.15 * sin(TIME * 1.2 + pm.x * 3.0)) * mix(0.1, 1.0, notte);
}

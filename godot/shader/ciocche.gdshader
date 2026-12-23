shader_type spatial;
// Capelli lunghi a ciocche (capo_capelli_chioma): fili sottili lungo la ciocca, radice e solchi più scuri, una fascia di
// luce che corre di traverso. Sotto la nuca sono sciolti e si muovono col vento della corsa (panno.gdshaderinc).
render_mode diffuse_burley, cull_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/panno.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.12, 0.08, 0.06);
uniform float scosta = 0.0;         // metri di cui i capelli dietro stanno più indietro: passano SOPRA mantello e colletto (peso: blu dei vertici)
varying vec3 pl;

void vertex() {
	pl = VERTEX;
	VERTEX.z -= scosta * smoothstep(0.0, 0.32, COLOR.b);          // già all'altezza del colletto sta fuori del tutto
	panno(VERTEX, NORMAL, COLOR.g * 1.5, NODE_POSITION_WORLD);
}

void fragment() {
	// UV della ciocca in metri: x di traverso, y lungo
	float fitto = clamp(1.0 - fwidth(UV.x) * 260.0, 0.0, 1.0);
	float fili = rum(vec2(UV.x * 620.0, UV.y * 5.0)) * 0.6 + rum(vec2(UV.x * 240.0, UV.y * 2.5 + 3.0)) * 0.4;
	fili = mix(0.5, fili, fitto);
	float ciuffo = rum(vec2(UV.x * 60.0, UV.y * 1.6 + pl.x * 4.0));
	vec3 col = colore * (0.62 + 0.5 * fili) * (0.82 + 0.3 * ciuffo);
	// lucentezza dei capelli: una fascia chiara di traverso, spezzata dai fili
	float alto = NORMAL.y * 0.5 + 0.5;
	float fascia = smoothstep(0.52, 0.66, alto) * (1.0 - smoothstep(0.7, 0.86, alto));
	col += (colore * 0.7 + 0.05) * fascia * (0.35 + 0.65 * fili);
	ALBEDO = col * mix(0.55, 1.0, clamp(COLOR.r, 0.0, 1.0));
	ROUGHNESS = 0.42 + 0.2 * fili;
	SPECULAR = 0.35;
	NORMAL = rilievo(NORMAL, VERTEX, fili, 0.002);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

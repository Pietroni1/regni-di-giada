shader_type spatial;
// Capelli lunghi a ciocche (capo_capelli_chioma): fili sottili lungo la ciocca, radice e solchi più scuri, una fascia di
// luce che corre di traverso. Sotto la nuca sono sciolti e si muovono col vento della corsa (panno.gdshaderinc).
render_mode diffuse_burley, cull_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/panno.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.12, 0.08, 0.06);
// I capelli dietro passano SOPRA mantello e colletto: metri di cui si scostano a 16 quote, una ogni `passo` metri dalla nuca in
// giù (Aspetto.scosta). La quota di riposo del punto sta in UV2.x, il peso (0 sulla testa e davanti) nel blu dei vertici.
uniform float scarti[16];
uniform float passo = 0.0587;
varying vec3 pl;

void vertex() {
	pl = VERTEX;
	float k = clamp(UV2.x / passo, 0.0, 14.99);
	int q = int(k);
	float peso = smoothstep(0.0, 0.32, COLOR.b);          // già all'altezza del colletto sta fuori del tutto
	VERTEX.z -= mix(scarti[q], scarti[q + 1], k - float(q)) * peso;
	panno(VERTEX, NORMAL, COLOR.g * 1.5, NODE_POSITION_WORLD);
	// quello che resta (la testa si china, il mantello ondeggia): viste da dietro le ciocche contano come 5 cm più vicine alla
	// visuale, lungo lo stesso raggio, così non cambia dove si vedono ma vincono sulla stoffa che le sfiora
	vec4 vista = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float lontano = length(vista.xyz);
	float verso = dot(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), -vista.xyz / max(lontano, 0.001));
	vista.xyz *= 1.0 - 0.05 * peso * smoothstep(0.05, 0.4, verso) / max(lontano, 0.3);
	POSITION = PROJECTION_MATRIX * vista;
}

// altezza dei fili nel punto x (metri di traverso), y (lungo)
float filo(float x, float y) { return rum(vec2(x * 620.0, y * 5.0)) * 0.6 + rum(vec2(x * 240.0, y * 2.5 + 3.0)) * 0.4; }

void fragment() {
	// UV della ciocca in metri: x di traverso, y lungo
	float fitto = clamp(1.0 - fwidth(UV.x) * 260.0, 0.0, 1.0);
	float fili = mix(0.5, filo(UV.x, UV.y), fitto);
	float ciuffo = rum(vec2(UV.x * 60.0, UV.y * 1.6 + pl.x * 4.0));
	vec3 col = colore * (0.62 + 0.5 * fili) * (0.82 + 0.3 * ciuffo);
	// lucentezza dei capelli: una fascia chiara di traverso, spezzata dai fili
	float alto = NORMAL.y * 0.5 + 0.5;
	float fascia = smoothstep(0.52, 0.66, alto) * (1.0 - smoothstep(0.7, 0.86, alto));
	col += (colore * 0.7 + 0.05) * fascia * (0.35 + 0.65 * fili);
	ALBEDO = col * mix(0.55, 1.0, clamp(COLOR.r, 0.0, 1.0));
	ROUGHNESS = 0.42 + 0.2 * fili;
	SPECULAR = 0.35;
	// rilievo dei fili: la pendenza si calcola lungo la x della ciocca. Dalle derivate dell'altezza (`rilievo`) veniva a
	// quadretti di due pixel, e da vicino — la creazione del personaggio — le ciocche sembravano di carta
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL), r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	if (abs(det) > 1e-14) {
		vec3 verso = (dFdx(UV.x) * r1 + dFdy(UV.x) * r2) / det;
		float pend = (filo(UV.x + 0.0004, UV.y) - filo(UV.x - 0.0004, UV.y)) / 0.0008;
		NORMAL = normalize(NORMAL - verso * clamp(pend * 0.0007 * fitto, -0.7, 0.7));
	}
}

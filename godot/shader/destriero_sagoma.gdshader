shader_type spatial;
// La sagoma che il corsiero dell'Ombra si lascia dietro, al galoppo (destrieri.gd) e nelle tecniche a cavallo (tecniche_destriero.gd): una macchia d'inchiostro a forma di cavallo, col contorno tirato a
// setole. `forza` è quanto ne resta: svanendo si consuma a chiazze, e il bordo delle chiazze arde. (Mezza trasparente, col filo viola continuo, era un cavallino di vetro lilla.)
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.45, 0.25, 0.66);
uniform float forza = 1.0;
varying vec3 pm;

void vertex() { pm = VERTEX; }

void fragment() {
	// segni e chiazze grossi abbastanza da restare macchie anche da lontano (a raddoppi: il disegno non scorre)
	vec3 q = pm / exp2(max(0.0, ceil(log2(max(-VERTEX.z, 0.01) * 110.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1])))));
	// si apre a strisce nel verso della corsa, come un pennello che resta a secco: tutta piena era un cavallo di carta viola
	float n = pn_rr(vec2(q.z * 2.4 + q.x * 2.0, q.y * 10.0)) * 0.60 + pn_rr(vec2(q.z * 6.0 + 3.0, q.y * 23.0 + q.x * 5.0)) * 0.40;
	float resta = forza * 0.66 + 0.10;
	if (n > resta) discard;
	float f = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float tratto = pn_rr(vec2(q.z * 3.1 + q.x * 2.0 + 7.0, q.y * 15.0)) * 0.65 + pn_rr(vec2(q.z * 7.0 + 3.0, q.y * 31.0)) * 0.35;
	float arde = smoothstep(resta - 0.06, resta, n) * smoothstep(0.35, 0.70, tratto);
	float filo = smoothstep(0.62, 0.92, f + (tratto - 0.5) * 0.45) * smoothstep(0.30, 0.66, tratto);
	float caldo = 0.24 * smoothstep(0.55, 0.85, tratto) + 0.58 * filo + 0.50 * arde;
	ALBEDO = pn_brace(colore, caldo) * mix(0.35, 1.0, smoothstep(0.05, 0.35, caldo));
}

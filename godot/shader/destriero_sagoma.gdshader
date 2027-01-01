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
	float n = pn_rr(vec2(q.z * 7.0 + q.x * 4.0, q.y * 7.0)) * 0.66 + pn_rr(vec2(q.z * 17.0 + 3.0, q.y * 17.0 + q.x * 6.0)) * 0.34;
	float resta = forza * 0.85 + 0.20;
	if (forza < 0.995 && n > resta) discard;
	float f = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float tratto = pn_rr(vec2((q.x + q.z) * 11.0, q.y * 2.6)) * 0.65 + pn_rr(vec2((q.x - q.z) * 23.0 + 3.0, q.y * 5.0)) * 0.35;
	float arde = forza < 0.995 ? smoothstep(resta - 0.10, resta, n) : 0.0;
	float caldo = 0.03 + 0.55 * smoothstep(0.58, 0.94, f + (tratto - 0.5) * 0.55) * smoothstep(0.30, 0.72, tratto) + 0.50 * arde;
	ALBEDO = pn_brace(colore, caldo);
}

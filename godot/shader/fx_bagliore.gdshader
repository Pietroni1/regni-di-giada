shader_type spatial;
// Il botto di un colpo (Effetti.bagliore): una macchia d'inchiostro rovente schiacciata verso chi guarda, a raggi strappati di lunghezze diverse, che si asciuga da fuori. Era un alone tondo di luce sommata, liscio
// come una lampadina. Avvicinandosi a terra si spegne: il pavimento lo tagliava di netto, e sotto ogni scoppio restava una riga dritta. (La profondità della scena non si può leggere: si sa la quota del suolo
// sotto il centro, e basta quella.) Sta in Antico.FUORI: i quadretti se li fa da sé, larghi uguale a qualunque misura.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0);
uniform float forza = 0.5;              // 0,5 appena nato … 0 spento
uniform float suolo = -1000.0;          // quota del terreno sotto il centro; molto in basso = non c'è niente da sfumare
varying float alto;
varying float morbido;
varying flat float lato;
varying flat float seme;

void vertex() {
	float largo = length(MODEL_MATRIX[0].xyz);
	vec3 centro = MODEL_MATRIX[3].xyz, qui = centro + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * largo;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * largo, INV_VIEW_MATRIX[1] * largo, INV_VIEW_MATRIX[2] * largo, vec4(centro, 1.0));
	alto = qui.y - suolo;
	morbido = clamp(centro.y - suolo, 0.05, largo * 0.32);          // il centro resta sempre pieno: uno scoppio raso terra non si spegne
	lato = largo;
	seme = fract(dot(centro, vec3(0.37, 0.71, 0.53))) * 20.0;
}

void fragment() {
	float n = clamp(lato * 30.0, 14.0, 90.0);
	vec2 q = ((floor(UV * n) + 0.5) / n - 0.5) * 2.0;
	float r = length(q), a = atan(q.y, q.x) / TAU + 0.5, vive = clamp(forza * 2.0, 0.0, 1.0);
	// raggi larghi e fili sottili, che si richiudono girando
	float raggio = pn_giro(vec2(a * 9.0, seme), 9.0) * 0.62 + pn_giro(vec2(a * 26.0, seme + 7.0), 26.0) * 0.38;
	float arriva = (0.24 + 0.86 * raggio * raggio) * mix(0.72, 1.0, vive);
	float t = 1.0 - r / max(arriva, 0.05), grana = pn_rr(q * 7.0 + seme);
	float c = smoothstep(0.0, 0.08, t + 0.16 * (grana - 0.5) - 0.85 * (1.0 - vive) * (1.0 - vive)) * smoothstep(0.0, morbido, alto);
	float scotta = clamp(0.22 + 0.72 * t + 0.34 * (grana - 0.5), 0.0, 1.0) * mix(0.45, 1.0, vive);
	ALBEDO = pn_brace(colore, scotta) * c;
	ALPHA = c * mix(0.84, 0.95, clamp(t * 1.4, 0.0, 1.0));          // (più trasparente, con le tinte fredde era una nuvola di nebbia)
}

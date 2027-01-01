shader_type spatial;
// L'alone di ciò che arde e non sta fermo (destrieri, proiettili, lune): una corona di linguette d'inchiostro rovente attorno a un mezzo vuoto, così quello che ci sta dentro si vede. Era una macchia tonda di luce
// sommata, sfocata. Il colore dice quanto è carica con l'alfa.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0, 0.6, 0.3, 0.5);
uniform float piena = 0.0;               // 1: niente vuoto in mezzo (gli occhi, una brace sola)
varying flat float seme;
varying flat float lato;

void vertex() {
	float largo = length(MODEL_MATRIX[0].xyz);
	vec3 centro = MODEL_MATRIX[3].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * largo, INV_VIEW_MATRIX[1] * largo, INV_VIEW_MATRIX[2] * largo, vec4(centro, 1.0));
	seme = fract(float(INSTANCE_ID) * 0.618 + fract(NODE_POSITION_WORLD.y * 3.7)) * 20.0;
	lato = largo * abs(VERTEX.x) * 2.0;
}

void fragment() {
	float n = clamp(lato * 110.0, 60.0, 420.0);          // (a trentaquattro il metro le linguette erano scalini)
	vec2 q = ((floor(UV * n) + 0.5) / n - 0.5) * 2.0;
	float r = length(q), a = atan(q.y, q.x) / TAU + 0.5, vive = clamp(colore.a, 0.0, 1.0);
	float lingua = pn_giro(vec2(a * 11.0, seme - TIME * 1.3), 11.0) * 0.60 + pn_giro(vec2(a * 29.0, seme + 9.0 - TIME * 2.6), 29.0) * 0.40;
	float arriva = 0.34 + (0.30 + 0.50 * vive) * lingua * lingua;
	float dentro = max(piena, smoothstep(0.10, 0.30, r + 0.16 * (lingua - 0.5))), parte = 0.16 * (1.0 - piena);
	float t = 1.0 - (r - parte) / max(arriva - parte, 0.05);
	float c = smoothstep(0.0, 0.10, t) * dentro;
	ALBEDO = pn_brace(colore.rgb, clamp(0.16 + (0.34 + 0.36 * vive) * t, 0.0, mix(0.86, 1.0, piena))) * c;
	ALPHA = c * mix(0.45, 0.85, vive);
}

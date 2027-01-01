shader_type spatial;
// La fiamma che il Giurato ha al posto della testa, nello stile antico: prende il posto di capo_giurato_fiamma.gdshader (Antico.RIFATTI), stesso quadrato. Le lingue strappate degli altri fuochi (pn_fiamma), tre
// vampe una dietro l'altra, nel lume verde e giallo del legno marcio: era un ciuffo menta al neon.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/lume_antico.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.30, 0.98, 0.80);
uniform float forza = 1.0;
const vec2 QUANTO = vec2(0.92, 1.20);          // larga e alta, in metri della scultura; il nodo sta alla base, in mezzo

void vertex() {
	float g = length(MODEL_MATRIX[1].xyz);
	vec3 su = normalize(mix(MODEL_MATRIX[1].xyz / g, vec3(0.0, 1.0, 0.0), 0.75)), lato = normalize(cross(su, INV_VIEW_MATRIX[2].xyz));
	VERTEX = MODEL_MATRIX[3].xyz + g * (lato * (UV.x - 0.5) * QUANTO.x + su * (1.0 - UV.y) * QUANTO.y);
	VERTEX += g * INV_VIEW_MATRIX[2].xyz * 0.24 * (1.0 - UV.y);          // in cima viene un poco verso chi guarda: quando corre la lastra gli si china sul collo, e tagliava la fiamma di netto
}

void fragment() {
	float m = (1.0 - UV.y) * QUANTO.y, x = (UV.x - 0.5) * QUANTO.x, t = TIME * 0.75;
	// esce stretta dal collo mozzo, si allarga dov'era l'elmo
	float largo = mix(0.115, 0.205, smoothstep(0.0, 0.26, m)), via = (pn_rr(vec2(m * 2.6 - t * 1.3, 3.0)) - 0.5) * 0.16 * smoothstep(0.1, 1.0, m);
	float c0, c1, c2;
	float a = pn_fiamma(vec2((x - via) / largo, m / 1.02), 1.3, t, 0.0, c0), b = pn_fiamma(vec2((x - via * 1.4 + 0.050) / (largo * 1.20), m / 0.80), 3.7, t * 0.86 + 3.0, 0.12, c1), d = pn_fiamma(vec2((x - via * 1.6 - 0.040) / (largo * 1.45), m / 1.12), 5.9, t * 0.72 + 7.0, 0.38, c2);
	vec3 v = lume_antico(colore);
	float fili = pn_rr(vec2((x - via) * 34.0, m * 4.4 - t * 2.6)) * 0.6 + pn_rr(vec2((x - via) * 78.0, m * 8.0 - t * 4.2)) * 0.4;
	float dietro = max(b * 0.85, d * 0.60) * (1.0 - a);
	vec3 davanti = pn_brace(v, clamp(c0 * 0.85 + 0.42 * smoothstep(0.34, 0.80, fili) * (1.0 - 0.6 * m), 0.0, 0.90)), fondo = pn_brace(v, clamp(max(c1, c2) * 0.55, 0.0, 0.50));
	// e appena un velo di chiarore attorno
	float velo = pow(clamp(1.0 - length(vec2(x / 0.46, (m - 0.36) / 0.62)), 0.0, 1.0), 2.2) * (0.5 + 0.9 * pn_rr(vec2(x * 4.0 + t * 0.2, m * 3.0 - t * 0.6)));
	ALBEDO = (davanti * a + fondo * dietro) * forza + v * 0.10 * velo * (1.0 - a);
	ALPHA = clamp(a * 0.94 + dietro * 0.80, 0.0, 1.0);
}

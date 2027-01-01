shader_type spatial;
// L'alone di una fiammella nello stile antico: prende il posto di alone_lume.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Più stretto, sporcato dalla foschia che ci passa dentro, e del colore che ha il fuoco qui (lume_antico.gdshaderinc).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/lume_antico.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"

uniform vec3 colore : source_color = vec3(1.0, 0.55, 0.22);
uniform float forza = 0.42;
uniform float nicchia = 0.0;        // 1 = il lume sta in una nicchia: si vede dalla parte aperta (+z del nodo) e si spegne prima di guardarla di taglio
global uniform float notte;
varying flat float fase;
varying flat float visto;
varying flat float metri;

void vertex() {
	float largo = length(MODEL_MATRIX[0].xyz);
	vec4 centro = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	centro.xyz -= normalize(centro.xyz) * largo * 0.25;
	MODELVIEW_MATRIX = mat4(vec4(largo, 0.0, 0.0, 0.0), vec4(0.0, largo, 0.0, 0.0), vec4(0.0, 0.0, largo, 0.0), centro);
	fase = fract(dot(MODEL_MATRIX[3].xz, vec2(0.731, 0.317))) * 6.28;
	metri = largo;
	visto = mix(1.0, smoothstep(0.35, 0.80, dot(normalize(MODEL_MATRIX[2].xyz), normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz))), nicchia);
}

void fragment() {
	// niente quadretti (da vicino erano una scacchiera larga un palmo): la luce si rompe nella foschia, a ciuffi che passano piano
	vec2 m = (UV - 0.5) * metri;
	float fumo = pn_rr(m * 2.6 + vec2(TIME * 0.11 + fase, TIME * 0.05)) * 0.6 + pn_rr(m * 7.0 + vec2(TIME * 0.19, -TIME * 0.08 + fase)) * 0.4;
	float r = length(UV - 0.5) * 2.0, a = pow(clamp(1.0 - r, 0.0, 1.0), 2.6) * mix(1.0, 0.55 + 0.90 * fumo, smoothstep(0.10, 0.50, r));
	float trema = 0.90 + 0.06 * sin(TIME * 8.3 + fase) + 0.04 * sin(TIME * 21.0 + fase * 2.0);
	ALBEDO = lume_antico(colore) * a * forza * trema * visto * mix(0.14, 0.85, notte);
	ALPHA = clamp(a, 0.0, 1.0);
}

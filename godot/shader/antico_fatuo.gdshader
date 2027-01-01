shader_type spatial;
// Un fuoco fatuo nello stile antico: prende il posto di fatuo.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Le lingue strappate degli altri fuochi (pn_fiamma), due
// vampe una dietro l'altra, e in mezzo il vuoto: dentro non brucia niente. Il lume è quello verde e giallo del legno marcio. Era una goccia di trenta quadretti per lato, bianca in mezzo: da vicino una lampadina a
// mattoncini; e liscia, una goccia di mercurio.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/lume_antico.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.26, 0.94, 0.76);
uniform float forza = 1.35;
instance uniform float fase = 0.0;

void vertex() {
	vec3 largo = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = mat4(vec4(largo.x, 0.0, 0.0, 0.0), vec4(0.0, largo.y, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0));
}

void fragment() {
	vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float t = TIME * 0.55 + fase * 5.3, su = clamp((q.y + 0.86) / 1.72, 0.0, 1.0), seme = fract(fase * 0.37) * 3.0;
	float storta = (sin(su * 3.6 - t * 1.7 + fase) * 0.12 + (pn_rr(vec2(su * 2.1 - t * 0.9, fase * 3.1)) - 0.5) * 0.36) * su * (0.4 + su);
	// due vampe, una dietro l'altra: quella dietro più larga, scura e in ritardo
	float caldo, tardi;
	float c = pn_fiamma(vec2((q.x - storta) / 0.50, su * 1.06), seme, t, 0.10, caldo), d = pn_fiamma(vec2((q.x - storta * 1.3) / 0.68, su), seme + 1.7, t * 0.8 + 4.0, 0.34, tardi);
	// in mezzo non brucia niente: un buco dall'orlo sfrangiato, che si muove
	float orlo = pn_rr(vec2(q.x * 7.0 + seme, q.y * 4.0 - t * 2.0)), buco = smoothstep(0.27, 0.13, length(vec2(q.x - 0.03 * sin(t * 2.0), (q.y + 0.38) * 0.78)) + 0.17 * (orlo - 0.5));
	vec3 lume = lume_antico(colore);
	float a = c * (1.0 - 0.86 * buco), dietro = d * 0.62 * (1.0 - 0.60 * buco) * (1.0 - a);
	float fili = pn_rr(vec2((q.x - storta) * 15.0 + seme, su * 3.0 - t * 2.4)) * 0.6 + pn_rr(vec2((q.x - storta) * 34.0, su * 6.0 - t * 4.1)) * 0.4;
	vec3 tinta = pn_brace(lume, clamp(min(caldo, 0.62) * 0.55 + 0.62 * smoothstep(0.28, 0.80, fili) * (1.0 - 0.55 * su) + 0.06, 0.0, 0.83)), fondo = lume * vec3(0.10, 0.17, 0.09) * (0.5 + tardi);
	// attorno, appena un velo di chiarore che la nebbia trattiene
	float alone = pow(clamp(1.0 - length(vec2(q.x, (q.y + 0.30) * 0.85)) / 0.98, 0.0, 1.0), 2.4) * (0.55 + 0.9 * pn_rr(q * 2.3 + vec2(t * 0.3, -t * 0.5)));
	ALBEDO = (tinta * a * 0.80 + fondo * dietro) * forza + lume * 0.085 * alone * (1.0 - a);
	ALPHA = clamp(a * 0.92 + dietro * 0.8, 0.0, 1.0);
}

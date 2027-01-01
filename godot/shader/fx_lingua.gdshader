shader_type spatial;
// Una lingua di fuoco (pn_fiamma): le particelle di Effetti.fiamme e di chi arde. Sta dritta in piedi; l'orlo è tizzone, il corpo ha il colore della particella, di rovente c'è solo qualche setola in basso;
// morendo si consuma dagli orli, non sbiadisce. L'angolo della particella fa da seme. (Prima era una sfumatura chiara sommata: il fuoco verde veniva color menta.)
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform float forza = 1.0;
varying float fase;
varying float seme;
varying vec3 tinta;                // il colore della particella: arriva com'è dipinto e qui serve lineare, sennò di giorno il fuoco è color crema

void vertex() {
	fase = INSTANCE_CUSTOM.y;
	seme = INSTANCE_CUSTOM.x * 3.7;
	tinta = pow(COLOR.rgb, vec3(2.2));
	float g = length(MODEL_MATRIX[0].xyz);             // zero finché la particella non nasce: non si vede
	vec3 dest = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 posto = MODEL_MATRIX[3].xyz + (dest * VERTEX.x + vec3(0.0, 1.0, 0.0) * (VERTEX.y * (1.0 + 0.35 * fase) + 0.18)) * g;
	VERTEX = (VIEW_MATRIX * vec4(posto, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);       // y: 0 alla base, 1 in punta
	float calore;
	float corpo = pn_fiamma(p, seme, TIME, clamp(fase + (1.0 - COLOR.a) * 0.9, 0.0, 1.0), calore);
	ALBEDO = pn_brace(tinta, calore) * corpo * forza;
	ALPHA = corpo * 0.95;
}

shader_type spatial;
// Le lingue di fuoco della corona del Negromante (elmi.gd): una copia per lingua, tirata col pennello, sempre voltata verso chi guarda. COLOR: la sua tinta.
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
#include "res://shader/fx_pennello.gdshaderinc"
instance uniform vec4 stato = vec4(0.0);          // tempo, slancio di un colpo
varying flat float chi;

void vertex() {
	chi = float(INSTANCE_ID) * 1.37 + 0.4;
	vec3 piede = MODEL_MATRIX[3].xyz, su = MODEL_MATRIX[1].xyz * (0.84 + 0.30 * pn_r(stato.x * 1.9 + chi * 3.0) + 0.35 * stato.y), lato = cross(su, CAMERA_POSITION_WORLD - piede);
	VERTEX = piede + lato / max(length(lato), 0.001) * ((UV.x - 0.5) * length(MODEL_MATRIX[0].xyz)) + su * (0.92 - UV.y);
}

void fragment() {
	float calore, v = 1.0 - UV.y, c = pn_fiamma(vec2((UV.x - 0.5) * 2.1, v), chi * 0.37, stato.x * 0.9 + chi, 0.0, calore);
	if (c < 0.5) discard;
	ALBEDO = pn_brace(pow(COLOR.rgb, vec3(2.2)), clamp(calore * 0.92 + 0.16 * stato.y, 0.0, 1.0));
}

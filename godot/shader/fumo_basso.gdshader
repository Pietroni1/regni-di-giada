shader_type spatial;
// Il fumo che striscia per terra (equip.gd, `fumo_basso`): lo stesso sbuffo di `mat_fumo`, ma si dirada prima di toccare il suolo. Un cartello che entra nel terreno si vede
// tagliato in una riga dritta, e ai piedi dell'Ombra se ne vedevano due o tre per volta.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D sbuffo : source_color, filter_linear_mipmap, repeat_disable;
uniform float alto = 0.15;                                  // a che altezza dal suolo sta il nodo delle particelle
uniform float sfuma = 0.22;                                 // in quanti metri si dirada

varying float v_su;

void vertex() {
	// come BILLBOARD_PARTICLES con la misura tenuta: verso chi guarda, girato di INSTANCE_CUSTOM.x
	float c = cos(INSTANCE_CUSTOM.x), s = sin(INSTANCE_CUSTOM.x);
	vec2 q = mat2(vec2(c, -s), vec2(s, c)) * VERTEX.xy * length(MODEL_MATRIX[1].xyz);
	vec3 qui = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	v_su = qui.y - NODE_POSITION_WORLD.y + alto;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = qui;
}

void fragment() {
	vec4 t = texture(sbuffo, UV) * COLOR;
	ALBEDO = t.rgb;
	ALPHA = t.a * smoothstep(0.0, sfuma, v_su);
}

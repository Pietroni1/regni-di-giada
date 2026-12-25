shader_type canvas_item;
// La passata finale dello stile antico. `modo` 1: immagine nitida, colori spenti e terrosi, ombre che si chiudono. `modo` 2: com'era davvero nel 1997, poche righe e i 256 colori
// della tavolozza (texture/antico/cubo.png: per ogni tono il più vicino, 32 x 32 x 32).
uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D cubo : filter_nearest, repeat_disable;
uniform float modo = 1.0;
uniform float righe = 400.0;
uniform float gamma = 0.94;
uniform float colore_antico = 0.92;

void fragment() {
	vec2 uv = SCREEN_UV;
	if (modo > 1.5) {
		vec2 g = vec2(floor(righe / SCREEN_PIXEL_SIZE.x * SCREEN_PIXEL_SIZE.y), righe);
		uv = (floor(uv * g) + 0.5) / g;
	}
	vec3 c = texture(schermo, uv).rgb;
	c = pow(max(c, vec3(0.0)), vec3(gamma));
	c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, colore_antico);
	if (modo > 1.5) {
		ivec3 i = ivec3(clamp(c, 0.0, 1.0) * 31.0 + 0.5);
		c = texelFetch(cubo, ivec2(i.r + i.b * 32, i.g), 0).rgb;
	}
	COLOR = vec4(c, 1.0);
}

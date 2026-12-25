shader_type spatial;
// L'acqua in fondo all'abisso, nello stile antico: la texture ondeggia tutta intera, a pixel, come se la si guardasse attraverso un vetro storto.
render_mode unshaded, shadows_disabled;
uniform sampler2DArray mura : source_color, filter_nearest_mipmap, repeat_enable;
uniform float strato = 26.0;
uniform float luce = 0.55;
void fragment() {
	vec2 u = UV;
	float t = floor(TIME * 12.0) / 12.0;
	u += vec2(sin(UV.y * 6.283 + t * 1.1), sin(UV.x * 6.283 + t * 1.3)) * 0.055;
	ALBEDO = texture(mura, vec3(u + vec2(t * 0.012, 0.0), strato)).rgb * luce;
}

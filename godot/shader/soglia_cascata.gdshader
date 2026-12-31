shader_type spatial;
// Una cascata sottile su un pinnacolo: fili d'acqua che scendono (UV.y = 0 in cima), sfrangiati ai lati, che in basso si
// sciolgono nella foschia.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shader/soglia_comune.gdshaderinc"
uniform float passo = 1.0;

void fragment() {
	float t = TIME;
	float x = UV.x - 0.5 + (nb(vec2(UV.y * 0.22 - t * 0.010, 0.3)) - 0.5) * 0.35 * UV.y;
	float fili = nb(vec2(x * 0.75, UV.y * 0.55 - t * 0.055 * passo)) * 0.6 + nb(vec2(x * 1.9 + 0.3, UV.y * 1.2 - t * 0.120 * passo)) * 0.4;
	float largo = mix(0.20, 0.46, sqrt(UV.y));
	float a = smoothstep(largo, largo * 0.35, abs(x)) * smoothstep(0.30, 0.62, fili + 0.10 * (1.0 - UV.y));
	a *= smoothstep(0.0, 0.03, UV.y) * (1.0 - smoothstep(0.72, 1.0, UV.y));
	ALBEDO = mix(mix(vec3(0.16, 0.23, 0.42), vec3(0.42, 0.54, 0.80), fili), LUCE_VARCO, sommerge((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz));
	ALPHA = a * 0.80;
}

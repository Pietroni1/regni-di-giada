shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// La coda di ciò che vola: un piano lungo Y (uv.y = 0 dalla parte della testa) che si assottiglia e sfuma, con un filo chiaro in mezzo e
// striature che corrono all'indietro.
uniform vec3 colore : source_color = vec3(1.0, 0.8, 0.4);
uniform vec3 cuore : source_color = vec3(1.0);
uniform float forza = 1.0;

float caso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);          // (vedi fx_scia: mai pow di un numero negativo)
	float largo = mix(1.0, 0.12, pow(v, 0.7));
	float x = abs(UV.x - 0.5) * 2.0 / largo;
	float corpo = pow(clamp(1.0 - x, 0.0, 1.0), 1.6);
	float filo = pow(clamp(1.0 - x * 3.2, 0.0, 1.0), 1.5);
	float strie = 0.55 + 0.75 * rumore(vec2((UV.x - 0.5) / largo * 9.0, v * 5.0 - TIME * 14.0));
	float via = pow(1.0 - v, 1.5) * smoothstep(0.0, 0.05, v);
	ALBEDO = (colore * corpo * strie + cuore * filo * 0.8) * via * forza;
}

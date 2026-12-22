shader_type spatial;
// Una cascata lontana: strisce d'acqua che scendono, più rade in alto e spumose in basso. UV.y = 0 in cima.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;
uniform vec3 colore : source_color = vec3(0.82, 0.93, 1.0);
global uniform float notte;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rum(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float giu = UV.y * 9.0 - TIME * 1.6;
	float fili = rum(vec2(UV.x * 40.0, giu * 0.6)) * 0.55 + rum(vec2(UV.x * 90.0, giu * 1.3 + 3.0)) * 0.45;
	// il salto si allarga scendendo e ha i bordi sfrangiati: mai un rettangolo
	float mezzo = abs(UV.x - 0.5) * 2.0;
	float largo = mix(0.35, 0.9, smoothstep(0.0, 0.8, UV.y)) + (rum(vec2(UV.y * 7.0, 2.0)) - 0.5) * 0.25;
	float lati = 1.0 - smoothstep(largo * 0.55, largo, mezzo);
	float a = smoothstep(0.25, 0.7, fili) * lati * smoothstep(0.0, 0.1, UV.y);
	a = max(a, smoothstep(0.86, 1.0, UV.y) * lati * 0.8);          // la spuma al piede
	ALBEDO = colore * mix(1.0, 0.32, notte);
	ALPHA = a * 0.7;
}

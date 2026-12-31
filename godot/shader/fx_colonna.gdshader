shader_type spatial;
// Colonna di luce che sale da terra: un cilindro che si vede come luce. Sfuma verso l'alto e sui bordi (prima si vedeva il tubo), con lingue
// morbide che salgono. Le due pareti, davanti e dietro, si sommano.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 colore : source_color = vec4(1.0);
uniform float fase = 0.0;

float caso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// rumore che si richiude attorno al cilindro: `giro` colonne in un giro
float rumore(vec2 p, float giro) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, giro), b = mod(i.x + 1.0, giro);
	return mix(mix(caso(vec2(a, i.y)), caso(vec2(b, i.y)), f.x), mix(caso(vec2(a, i.y + 1.0)), caso(vec2(b, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	float su = 1.0 - UV.y;                                   // 0 alla base, 1 in cima
	float dentro = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float bordo = smoothstep(0.0, 0.75, dentro);
	float lingue = rumore(vec2(UV.x * 24.0, su * 3.0 - TIME * 2.6), 24.0) * 0.65 + rumore(vec2(UV.x * 48.0, su * 7.0 - TIME * 4.4), 48.0) * 0.35;
	float alto = 0.72 + 0.5 * (rumore(vec2(UV.x * 12.0, TIME * 0.8), 12.0) - 0.5);        // la cima non è una linea: ogni lingua arriva dove arriva
	float a = pow(clamp(1.0 - su / alto, 0.0, 1.0), 1.35) * (0.25 + 1.05 * smoothstep(0.3, 0.8, lingue)) * bordo;
	a *= smoothstep(0.0, 0.03, su);
	float vita = smoothstep(0.0, 0.15, fase) * (1.0 - smoothstep(0.55, 1.0, fase));
	ALBEDO = colore.rgb * 1.3;
	ALPHA = clamp(a * vita, 0.0, 1.0) * colore.a * 0.6;
}

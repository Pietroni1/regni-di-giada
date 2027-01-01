shader_type spatial;
// Una falena attorno a una lanterna, al posto di falena.gdshader (Antico.RIFATTI): quattro ali polverose color corteccia coi loro occhi e l'orlo mangiato, che il lume accende quando si aprono. Passate dal
// traduttore erano tasselli bianchi: la figura sta in trenta punti di schermo, e i quadretti la riempivano. Copre: davanti alla carta accesa è una sagoma scura.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 colore : source_color = vec3(1.0, 0.88, 0.62);
varying float aperte;          // quanto sono aperte le ali: 1 distese, quasi 0 chiuse
varying float velo;
varying flat float caso;

void vertex() {
	float fase = float(INSTANCE_ID) * 2.399;
	caso = fract(fase * 0.37);
	aperte = 0.20 + 0.80 * abs(sin(TIME * (13.0 + 4.0 * caso) + fase));
	float a = fase + sin(TIME * 1.9 + fase) * 0.8;          // vola storta, girandosi piano
	mat2 giro = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = giro * VERTEX.xy * (1.0 + 0.5 * caso);
	float misura = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * misura, INV_VIEW_MATRIX[1] * misura, INV_VIEW_MATRIX[2] * misura, MODEL_MATRIX[3]);
	velo = smoothstep(0.8, 2.5, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);          // non davanti al naso di chi guarda
}

float taglio(vec2 q, vec2 a, vec2 b) { vec2 v = normalize(b - a); return v.x * (a.y - q.y) - v.y * (a.x - q.x); }          // da che parte del filo a→b sta q (positivo: dentro, girando in senso orario)
float ala(vec2 q, vec2 a, vec2 b, vec2 c, vec2 d) { return min(min(taglio(q, a, b), taglio(q, b, c)), min(taglio(q, c, d), taglio(q, d, a))); }

void fragment() {
	vec2 q = vec2(abs(UV.x - 0.5), 0.5 - UV.y) * 2.0;
	float punto = fwidth(UV.y) * 2.0, di_lato = q.x;
	q.x /= aperte;
	// davanti un'ala a punta, lunga; dietro una più corta, tirata giù. In mezzo il corpo grasso e peloso
	float sopra = ala(q, vec2(0.0, 0.30), vec2(0.98, 0.62), vec2(0.66, -0.04), vec2(0.0, -0.10)), sotto = ala(q, vec2(0.0, 0.05), vec2(0.60, 0.00), vec2(0.50, -0.66), vec2(0.0, -0.34));
	float corpo = 0.11 * sqrt(clamp(1.0 - pow(abs(q.y + 0.03) / 0.50, 2.0), 0.0, 1.0)) - di_lato, ali = max(sopra, sotto), d = max(ali, corpo);
	float c = smoothstep(-punto * 0.5, punto * 0.5, d);
	// le fasce dell'ala: scura all'attaccatura, una riga chiara di traverso, l'orlo quasi nero; l'ala davanti fa ombra a quella dietro
	float lungo = length(q - vec2(0.0, 0.10));
	float t = 0.10 + 0.30 * smoothstep(0.25, 0.62, lungo) + 0.42 * smoothstep(0.10, 0.03, abs(lungo - 0.60)) - 0.22 * smoothstep(0.09, 0.0, ali) - 0.10 * step(sopra, 0.0);
	t = mix(t, 0.02, smoothstep(0.15, 0.10, length(q - vec2(0.52, 0.22))));
	t = mix(t, 0.34 * smoothstep(-0.1, 0.5, q.y), step(0.0, corpo));
	float luce = mix(0.30, 1.0, aperte) * (0.70 + 0.45 * caso);
	ALBEDO = mix(vec3(0.016, 0.011, 0.008), colore * vec3(0.52, 0.30, 0.145), clamp(t, 0.0, 1.0)) * luce;
	ALPHA = 0.96 * c * velo;
}

shader_type spatial;
// Alone attorno a un'arma accesa: un quadrato steso lungo la lama (asse y del nodo) che gira verso la visuale solo attorno a
// quell'asse. Prima stava sempre in verticale: con la spada inclinata era una fascia di luce in aria accanto alla lama, e in
// sella finiva davanti al petto del cavaliere.
// Sulle armi lunghe è una vampa che corre verso la punta e la stringe, più fioca sopra la lama (che deve restare leggibile): la sfumatura uguale
// dappertutto era un rettangolo giallo. Su pugnali, pugni e archi (`affila` 0) resta un chiarore morbido.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 colore : source_color = vec4(1.0, 1.0, 1.0, 0.3);
uniform vec4 colore2 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float affila = 0.0;

varying float di_fianco;          // 1 = la lama si vede tutta, 0 = punta verso chi guarda (il quadrato diventava una riga di traverso)

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float rum(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 asse = normalize(MODEL_MATRIX[1].xyz);
	vec3 lato = cross(asse, normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz));
	di_fianco = smoothstep(0.3, 0.85, length(lato));
	lato = dot(lato, lato) > 1e-5 ? normalize(lato) : INV_VIEW_MATRIX[0].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lato, 0.0), MODEL_MATRIX[1], vec4(cross(lato, asse), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0, t = 1.0 - UV.y;          // t: 0 all'elsa, 1 oltre la punta
	vec2 q = vec2(abs(x), abs(t * 2.0 - 1.0));
	// tonda: sfumata per conto suo di lato e verso i capi, attorno alla testa del bastone si vedeva il quadrato
	float r = length(q);
	float morbida = exp(-r * r * 3.6) * smoothstep(1.0, 0.45, r);
	float corre = TIME * 1.5;
	float n = rum(vec2(x * 3.2, t * 6.0 - corre)) * 0.55 + rum(vec2(x * 8.0 + 3.7, t * 15.0 - corre * 2.3)) * 0.45;
	float largo = mix(0.60, 0.20, smoothstep(0.25, 0.96, t)) * smoothstep(0.03, 0.26, t);
	float d = q.x / max(largo, 0.001);
	float vampa = smoothstep(1.10, 0.05, d + (n - 0.45) * 1.0) * smoothstep(1.0, 0.90, t);
	float orlo = smoothstep(0.0, 0.45, d);               // sopra la lama è più fioca
	float v = mix(morbida, vampa * mix(0.42, 1.0, orlo) * (0.65 + 0.6 * n), affila) * colore.a * di_fianco;
	vec3 c = mix(colore.rgb, colore2.rgb, affila * smoothstep(0.45, 1.1, d) * 0.45);
	ALBEDO = c * v;
	ALPHA = v * 0.35;
}

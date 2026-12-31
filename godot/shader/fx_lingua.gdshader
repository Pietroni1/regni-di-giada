shader_type spatial;
// Una lingua di fuoco: le particelle di Effetti.fiamme (e di chi arde). Sta dritta in piedi, larga alla base e strappata in punta, col
// cuore chiaro e l'orlo del colore della particella; morendo si assottiglia e si stacca dal suolo. L'angolo della particella fa da seme.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float forza = 1.3;
varying float fase;
varying float seme;
varying vec3 tinta;                // il colore della particella: arriva com'è dipinto e qui serve lineare, sennò di giorno il fuoco è color crema

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float rum(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	fase = INSTANCE_CUSTOM.y;
	seme = INSTANCE_CUSTOM.x * 3.7;
	tinta = pow(COLOR.rgb, vec3(2.2));
	float g = length(MODEL_MATRIX[0].xyz);             // zero finché la particella non nasce: non si vede
	vec3 dest = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 posto = MODEL_MATRIX[3].xyz + (dest * VERTEX.x + vec3(0.0, 1.0, 0.0) * (VERTEX.y * (1.0 + 0.35 * fase) + 0.18)) * g;
	VERTEX = (VIEW_MATRIX * vec4(posto, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);       // y: 0 alla base, 1 in punta
	float n = rum(vec2(p.x * 1.5 + seme * 7.0, p.y * 2.0 - TIME * 3.4 + seme * 3.0)) * 0.65 + rum(vec2(p.x * 3.6 - seme * 5.0, p.y * 5.0 - TIME * 5.8)) * 0.35;
	float x = p.x + (n - 0.5) * 1.25 * p.y + sin(TIME * 5.0 + seme * 9.0 + p.y * 4.0) * 0.12 * p.y;
	float largo = 0.72 * pow(max(1.0 - p.y, 0.0), 0.75) * smoothstep(-0.12, 0.22 + 0.35 * fase, p.y) * (1.0 - 0.45 * fase);
	float d = 1.0 - abs(x) / max(largo, 0.001);
	float corpo = smoothstep(0.0, 0.42, d + (n - 0.62) * (0.5 + p.y) - fase * 0.35);
	float cuore = smoothstep(0.35, 0.95, d) * (1.0 - p.y) * (1.0 - fase);
	float vita = COLOR.a * smoothstep(0.0, 0.24, p.y);          // la base svanisce: finita a punta pareva ritagliata nella carta
	float filo = rum(vec2(x * 3.4 + seme * 11.0, p.y * 1.8 - TIME * 3.9)) * 0.6 + rum(vec2(x * 8.0 - seme * 4.0, p.y * 3.6 - TIME * 6.5)) * 0.4;      // dentro corre in fili
	// orlo scuro e saturo, corpo del suo colore, cuore più chiaro ma non bianco: il bianco lo farebbe da sola la passata finale
	vec3 orlo = tinta * tinta * vec3(0.85, 0.6, 0.6);
	vec3 dentro = tinta * 1.6 + 0.09;
	vec3 c = mix(orlo, tinta, smoothstep(0.2, 0.9, corpo));
	c = mix(c, dentro, cuore * 0.8);
	c *= 0.62 + 0.76 * filo;
	float a = corpo * vita;
	ALBEDO = c * a * forza;
	ALPHA = a * 0.72;
}

shader_type spatial;
// La campana di vetro del Custode della Serra (capi.gd, `_serra`): quasi non c'è, tranne sull'orlo, dove il vetro si guarda di taglio e brilla. I riflessi sono dipinti
// (una finestra a sinistra, una riga a destra) e stanno fermi rispetto a chi guarda; la crepa saldata d'oro sta ferma sul vetro.
// Niente profondità dello schermo: nel container vale zero, e qui non serve.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley;

uniform vec3 orlo : source_color = vec3(0.62, 0.92, 1.0);
uniform vec3 fiore : source_color = vec3(1.0, 0.39, 0.29);
uniform vec3 oro : source_color = vec3(0.98, 0.70, 0.26);
uniform vec3 asse = vec3(0.0, 2.10, -0.012);          // la base della campana, nella posa ferma
global uniform float notte;

varying vec3 pv;

void vertex() { pv = VERTEX - asse; }

float tratto(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }

void fragment() {
	vec3 n = normalize(NORMAL);
	float v = clamp(dot(n, normalize(VIEW)), 0.0, 1.0), taglio = pow(1.0 - v, 3.2), filo = smoothstep(0.42, 0.10, v);
	// i riflessi dipinti: nello spazio di chi guarda
	float finestra = smoothstep(0.05, 0.0, abs(n.x + 0.50 + 0.10 * n.y) - 0.115) * smoothstep(0.04, 0.0, abs(n.y - 0.26) - 0.30) * smoothstep(0.012, 0.030, abs(n.y - 0.24)) * smoothstep(0.010, 0.024, abs(n.x + 0.50 + 0.10 * n.y));
	float riga = smoothstep(0.035, 0.0, abs(n.x - 0.66) - 0.022) * smoothstep(0.10, 0.0, abs(n.y - 0.05) - 0.32);
	float luce = 0.34 * finestra + 0.34 * riga;
	// la crepa saldata: sale a zig zag dalla base, con un ramo
	vec2 u = vec2(atan(pv.x, pv.z) * 0.190, pv.y);
	float d = min(tratto(u, vec2(0.150, 0.0), vec2(0.118, 0.070)), tratto(u, vec2(0.118, 0.070), vec2(0.142, 0.128)));
	d = min(d, min(tratto(u, vec2(0.142, 0.128), vec2(0.100, 0.196)), tratto(u, vec2(0.100, 0.196), vec2(0.112, 0.262))));
	d = min(d, min(tratto(u, vec2(0.142, 0.128), vec2(0.196, 0.168)), tratto(u, vec2(0.196, 0.168), vec2(0.206, 0.236))));
	d = min(d, tratto(u, vec2(0.118, 0.070), vec2(0.060, 0.098)));
	float passo = max(length(dFdx(pv)), length(dFdy(pv))), salda = smoothstep(0.0046 + passo, 0.0046 - passo * 0.5, d);
	float basso = smoothstep(0.16, 0.0, pv.y);          // in basso il vetro raccoglie la luce del fiore
	ALBEDO = mix(vec3(0.80, 0.93, 1.0), oro, salda);
	METALLIC = 0.7 * salda;
	ROUGHNESS = mix(0.04, 0.28, salda);
	SPECULAR = 0.75;
	EMISSION = orlo * (0.55 * filo * taglio + 0.35 * taglio) * mix(0.45, 0.85, notte) + vec3(0.90, 0.97, 1.0) * luce * mix(0.55, 0.42, notte) + fiore * (0.20 * taglio + 0.16 * basso) * mix(0.35, 0.9, notte) + oro * salda * 0.10;
	ALPHA = clamp(0.025 + 0.85 * taglio + 0.55 * luce + 0.05 * basso + salda, 0.0, 1.0);
}

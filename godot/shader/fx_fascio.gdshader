shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Fascio di luce (Onda di Chi, Astro cadente, colonne dei Risvegli): un cilindro che si vede come luce, non come un tubo. Il cuore è chiaro,
// i bordi sfumano, venature e polvere corrono lungo l'asse. Copre in parte ciò che ha dietro (sommata e basta, sul prato di giorno spariva).
// `fase` 0-1: si apre in un attimo, resta, si assottiglia e si spegne.
uniform vec3 colore : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cuore : source_color = vec3(1.0, 0.95, 0.85);
uniform float forza = 1.0;
uniform float lungo = 8.0;       // metri: la grana resta uguale coi fasci corti e lunghi
uniform float fase = 0.0;

float caso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float apre = smoothstep(0.0, 0.12, fase) * (1.0 - 0.75 * smoothstep(0.45, 1.0, fase));
	VERTEX.xz *= apre;
}

void fragment() {
	// quanto si guarda dentro il fascio: 1 in mezzo, 0 sul bordo (l'asse lo si vede di lato, perciò conta solo la parte perpendicolare)
	float dentro = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float velo = pow(dentro, 2.2);
	float filo = pow(dentro, 9.0);
	float v = UV.y * lungo;
	float vene = rumore(vec2(UV.x * 18.0, v * 0.55 + TIME * 7.0)) * 0.6 + rumore(vec2(UV.x * 34.0 + 3.0, v * 1.3 + TIME * 11.0)) * 0.4;
	float capi = smoothstep(0.0, 0.10, UV.y) * smoothstep(0.0, 0.05, 1.0 - UV.y);
	float vita = smoothstep(0.0, 0.08, fase) * (1.0 - smoothstep(0.55, 1.0, fase));
	vec3 c = colore * velo * (0.35 + 0.85 * vene) + cuore * filo * (0.35 + 0.45 * vene);
	float copre = clamp(velo * 0.55 + filo * 0.35, 0.0, 0.9) * capi * vita * min(forza, 1.0);
	ALBEDO = c * capi * vita * forza;
	ALPHA = copre;
}

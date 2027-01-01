shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Fascio (colpi che attraversano, colonne dei Risvegli): un cilindro che si vede come un getto, non come un tubo. In mezzo corre il rovente, attorno fumo
// d'inchiostro a setole lungo l'asse. Copre in parte ciò che ha dietro (sommato e basta, sul prato di giorno spariva).
// `fase` 0-1: si apre in un attimo, resta, si assottiglia e si spegne.
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cuore : source_color = vec3(1.0, 0.95, 0.85);
uniform float forza = 1.0;
uniform float lungo = 8.0;       // metri: la grana resta uguale coi fasci corti e lunghi
uniform float fase = 0.0;

void vertex() {
	float apre = smoothstep(0.0, 0.12, fase) * (1.0 - 0.75 * smoothstep(0.45, 1.0, fase));
	VERTEX.xz *= apre;
}

void fragment() {
	// quanto si guarda dentro il fascio: 1 in mezzo, 0 sul bordo (l'asse lo si vede di lato, perciò conta solo la parte perpendicolare)
	float dentro = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float v = UV.y * lungo;
	// la carica di ogni setola è la stessa da capo a fondo; quello che corre è quanto è secca. (Con la sfumatura dal mezzo all'orlo era un tubo di plastica.)
	float setola = smoothstep(0.24, 0.76, pn_giro(vec2(UV.x * 26.0, 3.0), 26.0) * 0.6 + pn_giro(vec2(UV.x * 62.0, 7.0), 62.0) * 0.4);
	float secca = pn_giro(vec2(UV.x * 26.0, v * 0.7 + TIME * 7.0), 26.0) * 0.6 + pn_giro(vec2(UV.x * 62.0, v * 1.9 + TIME * 11.0), 62.0) * 0.4, brucia;
	float capi = smoothstep(0.0, 0.08, UV.y + (setola - 0.5) * 0.08) * smoothstep(0.0, 0.06, 1.0 - UV.y + (setola - 0.5) * 0.06);
	float vita = smoothstep(0.0, 0.08, fase) * (1.0 - smoothstep(0.62, 1.0, fase));
	float segno = pn_tratto(setola, secca, dentro * 1.30 - 0.25, 1.0, brucia);
	float caldo = clamp(max(smoothstep(0.84, 0.96, dentro) * smoothstep(0.30, 0.55, secca) * 0.92, segno * brucia), 0.0, 1.0);
	float copre = segno * capi * vita * min(forza, 1.0);
	vec3 c = pn_brace(colore, caldo);
	c = mix(c, cuore, smoothstep(0.88, 1.0, caldo) * 0.4);
	ALBEDO = c * copre * (0.8 + 0.3 * forza);
	ALPHA = copre * mix(0.86, 0.50, smoothstep(0.75, 1.0, caldo));
}

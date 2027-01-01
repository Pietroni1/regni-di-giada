shader_type spatial;
// Effetti dei destrieri al livello massimo, su quadrati in piedi rivolti a chi guarda (nessuna luce): `forma` 0 lingua di fuoco, 1 chicco di brace, 2 ciuffo di saette.
// Inchiostro rovente come nelle tecniche (fx_pennello): coprono, di chiaro c'è solo il filo. Erano fiamme, stelline e aloni di luce sommata.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shader/fx_pennello.gdshaderinc"

uniform int forma = 0;
uniform vec3 colore : source_color = vec3(1.0, 0.4, 0.07);
uniform vec3 colore2 : source_color = vec3(1.0, 0.8, 0.3);
uniform float forza = 1.2;
uniform float fase = 0.0;

void vertex() {
	// di fronte alla visuale, in piedi lungo la verticale del mondo (le ossa a cui è appeso girano)
	vec3 su = vec3(0.0, length(MODEL_MATRIX[1].xyz), 0.0);
	vec3 lato = normalize(cross(su, INV_VIEW_MATRIX[2].xyz)) * length(MODEL_MATRIX[0].xyz);
	if (forma == 1) {
		su = INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz);
		lato = INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lato, 0.0), vec4(su, 0.0), vec4(normalize(cross(lato, su)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);          // q.y = 0 alla base, 1 in cima
	float t = TIME + fase * 7.3, s = fase * 9.0, c = 0.0, calore = 0.0, piena = clamp(forza, 0.5, 1.5);
	vec3 tinta = colore;
	if (forma == 0) {
		c = pn_fiamma(q, s, t, 0.0, calore);
		tinta = mix(colore, colore2, 0.35 * smoothstep(0.35, 0.8, calore));
	} else if (forma == 1) {
		vec2 p = vec2(q.x, q.y * 2.0 - 1.0);
		float r = length(p) * (1.0 + 0.55 * (pn_rr(p * 2.4 + s + vec2(0.0, -t)) - 0.5)), grande = 0.50 + 0.08 * sin(t * 5.0);
		c = smoothstep(grande, grande * 0.82, r);
		calore = 0.24 + 0.84 * (1.0 - r / grande);
		tinta = mix(colore, colore2, 0.4);
	} else {
		// ciuffo di saette: tre rami spezzati che cambiano a scatti
		float scatto = floor(t * 12.0), vicino = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i), sx = (pn_hh(vec2(scatto, fi + s)) - 0.5) * 1.1, y = q.y * 9.0 + pn_h(scatto + fi * 7.0) * 30.0, k = floor(y);
			float piega = mix(pn_h(k), pn_h(k + 1.0), fract(y)) - 0.5;
			float x = q.x - sx * q.y - piega * 0.62 * sin(q.y * 3.1416);
			float grossa = 0.125 * (1.0 - 0.72 * q.y) * step(0.35, pn_hh(vec2(scatto + fi * 3.0, s + 1.0)));
			vicino = max(vicino, 1.0 - abs(x) / max(grossa, 0.0001));
		}
		c = smoothstep(0.0, 0.18, vicino) * smoothstep(1.0, 0.94, q.y);
		calore = 0.14 + 1.05 * vicino;
	}
	ALBEDO = pn_brace(tinta, calore * mix(0.85, 1.1, (piena - 0.5))) * c;
	ALPHA = c * 0.95;
}

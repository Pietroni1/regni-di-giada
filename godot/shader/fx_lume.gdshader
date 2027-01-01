shader_type spatial;
// Una brace lasciata da chi cade (Scoppi.brace: lumi_caduti.gd, e quella che torna nel petto di chi gioca): un carbone nero con la crosta spaccata, e la sua fiamma. Un quadro solo, ritagliato e dipinto.
// (Era una bolla di vetro dentro un alone: nascendo piccola l'alone si vedeva a quadretti, un riquadro arancione per terra.)
// `corre` = 1: vola lungo il suo +Y, il carbone davanti e la fiamma tirata indietro.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.3, 0.1);
uniform vec2 lati = vec2(0.46, 0.84);          // larga e alta, in metri
uniform float corre = 0.0;
instance uniform float di_suo = 0.0;           // il seme: due braci vicine non bruciano uguale

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz, occhio = CAMERA_POSITION_WORLD - centro;
	float g = length(MODEL_MATRIX[1].xyz);
	vec3 su = corre > 0.5 ? MODEL_MATRIX[1].xyz / max(g, 0.0001) : normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.45));
	vec3 lato = cross(su, occhio);
	lato /= max(length(lato), 0.0001);
	vec3 qui = centro + (lato * (UV.x - 0.5) * lati.x + su * ((0.5 - UV.y) * lati.y)) * g;
	VERTEX = (VIEW_MATRIX * vec4(qui, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, corre > 0.5 ? UV.y : 1.0 - UV.y);
	float s = di_suo * 17.0 + 3.0, t = TIME, calore, c = pn_fiamma(vec2(p.x * 1.10, (p.y - 0.10) / 0.90), s, t * 0.95, 0.0, calore);
	// il carbone: storto, nero, con la brace nelle crepe e sull'orlo di sotto
	vec2 m = vec2(p.x * lati.x * 0.5, (p.y - 0.195) * lati.y) / (lati.x * 0.245);
	float r = length(m * vec2(1.0, 1.10)) * (1.0 + 0.34 * (pn_rr(m * 1.7 + s) - 0.5) + 0.16 * (pn_rr(m * 4.6 - s) - 0.5));
	float crepa = abs(pn_rr(m * 2.3 + s * 2.0) * 0.62 + pn_rr(m * 5.5 - s) * 0.38 - 0.5), respira = 0.5 + 0.5 * sin(t * 2.3 + s), luce = clamp(0.5 - 0.35 * m.x + 0.45 * m.y, 0.0, 1.0);
	vec3 v;
	if (r < 1.0) {
		float cova = max(smoothstep(0.10, 0.015, crepa) * (0.62 + 0.38 * respira), smoothstep(0.72, 1.0, r) * smoothstep(0.1, -0.9, m.y) * 0.62);
		vec3 crosta = mix(vec3(0.010, 0.008, 0.008), vec3(0.085, 0.070, 0.062), luce * luce * (0.45 + 0.9 * pn_rr(m * 7.0 + s)));
		v = mix(crosta, pn_brace(colore, 0.24 + 0.72 * cova), smoothstep(0.16, 0.34, cova));
		c = 1.0;
	} else {
		v = pn_brace(colore, clamp(calore * 1.08, 0.0, 1.0)) * 1.12;
		for (int i = 0; i < 3; i++) {                                      // le faville che se ne staccano
			float k = float(i), u = fract(t * (0.55 + 0.17 * k) + k * 0.37 + di_suo);
			vec2 q = vec2(0.52 * sin(k * 2.4 + s + u * 3.0) * (0.35 + 0.65 * u), 0.30 + 0.66 * u);
			if (length((p - q) * lati * vec2(0.5, 0.55)) < 0.0085 * (1.0 - u * 0.7)) {
				c = 1.0;
				v = pn_brace(colore, 0.95 - 0.45 * u) * 1.2;
			}
		}
	}
	if (c < 0.5) discard;
	ALBEDO = v;
}

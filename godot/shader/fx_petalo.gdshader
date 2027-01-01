shader_type spatial;
// Petali, foglie, penne, scaglie e gocce portati dall'aria (Effetti.mat_petalo): cose piccole con una nervatura, l'orlo più scuro e il rovescio in ombra, che cadendo si girano. Erano macchie lisce color pastello.
// `forma` 0 foglia o petalo, 1 penna, 2 goccia (sta dritta, col riflesso da una parte); `arde` 1: brucia, e di notte non si spegne.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform int forma = 0;
uniform float arde = 0.0;
global uniform float notte;
varying float v_gira;
varying flat float v_seme;
varying vec3 v_tinta;

void vertex() {
	v_seme = fract(float(INSTANCE_ID) * 0.61803 + fract(NODE_POSITION_WORLD.x * 7.31 + NODE_POSITION_WORLD.z * 3.17));
	v_tinta = pow(COLOR.rgb, vec3(2.2));
	float eta = INSTANCE_CUSTOM.y, giro = INSTANCE_CUSTOM.x + v_seme * 6.28;
	v_gira = cos(eta * (9.0 + 7.0 * v_seme) + v_seme * 20.0);                 // da che parte è voltato: 1 di faccia, 0 di taglio, -1 il rovescio
	if (forma == 2) {
		giro = 0.0;
		v_gira = 1.0;
	}
	float c = cos(giro), s = sin(giro);
	vec2 q = vec2(VERTEX.x * (0.22 + 0.78 * abs(v_gira)), VERTEX.y);
	q = mat2(vec2(c, -s), vec2(s, c)) * q * length(MODEL_MATRIX[1].xyz);
	vec3 qui = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = qui;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);                            // y: 0 al gambo, 1 in punta
	float c, tono;
	if (forma == 1) {
		p.x += 0.34 * (p.y * p.y - 0.25);                                    // appena arcuata
		float w = 0.60 * pow(clamp(sin(3.1416 * pow(clamp(p.y, 0.0, 1.0), 0.72)), 0.0, 1.0), 0.62) * step(0.16, p.y), x = abs(p.x);
		float barba = pn_h(floor((p.y - x * 0.35) * 22.0) + v_seme * 90.0);    // le barbe, coi loro tagli
		float fusto = smoothstep(0.085, 0.045, x) * step(p.y, 0.90);
		c = max(smoothstep(0.0, 0.05, w * (1.0 - 0.42 * step(0.78, barba)) - x), fusto);
		tono = mix(0.62 + 0.36 * barba - 0.26 * x / max(w, 0.05), 1.45, fusto);
	} else if (forma == 2) {
		float w = 0.46 * sqrt(max(1.0 - pow((p.y - 0.30) / 0.28, 2.0), 0.0)) * step(p.y, 0.30) + 0.46 * pow(max(1.0 - (p.y - 0.30) / 0.62, 0.0), 1.5) * step(0.30, p.y), x = abs(p.x);
		c = smoothstep(0.0, 0.06, w - x);
		tono = 0.95 - 0.50 * x / max(w, 0.05) + 1.25 * step(length((p - vec2(-0.14, 0.30)) * vec2(1.0, 1.5)), 0.13);
	} else {
		float w = 0.80 * pow(clamp(sin(3.1416 * pow(clamp(p.y, 0.0, 1.0), 0.86)), 0.0, 1.0), 0.80), x = abs(p.x + 0.10 * sin(p.y * 4.0 + v_seme * 30.0));
		float vena = smoothstep(0.10, 0.04, x) * step(p.y, 0.86);
		c = smoothstep(0.0, 0.07, w - x - 0.10 * pn_rr(vec2(p.y * 9.0, v_seme * 40.0)));
		tono = (0.96 - 0.44 * smoothstep(0.35, 1.0, x / max(w, 0.05)) + 0.22 * (p.y - 0.4)) * (1.0 - 0.34 * vena);
	}
	tono *= v_gira < 0.0 ? 0.62 : 1.0;
	ALBEDO = v_tinta * floor(tono * 5.0 + 0.5) / 5.0 * mix(mix(1.0, 0.45, notte), 1.5, arde);
	ALPHA = c * clamp(COLOR.a * 1.4, 0.0, 1.0);
}

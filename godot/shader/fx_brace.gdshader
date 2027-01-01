shader_type spatial;
// Le particelle che fanno luce (Equip.mat_particella). `vampa` 0: chicchi di brace, storti, il mezzo che scotta e l'orlo di tizzone, che si consumano invece di sbiadire. `vampa` 1: sbuffi di fuoco, le macchie
// strappate del fumo dipinto (fumo.png) accese da dentro. Erano un pallino sfocato di luce sommata, uguale per tutti. Il colore e quanto ne resta li dice la particella.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform sampler2D foglio : filter_nearest, repeat_disable, hint_default_black;
uniform float vampa = 0.0;
uniform float vicino = 0.0;           // da quanti metri in giù si rimpicciolisce, per quelle che girano attorno a chi guarda (lucciole): a un palmo dagli occhi erano palle
varying float v_fase;
varying float v_resta;
varying flat vec3 v_disegno;          // casella del foglio, e da che parte è voltato
varying flat float v_seme;
varying vec3 v_tinta;

void vertex() {
	float caso = fract(float(INSTANCE_ID) * 0.61803 + fract(NODE_POSITION_WORLD.x * 7.31 + NODE_POSITION_WORLD.z * 3.17));
	v_disegno = vec3(step(0.5, fract(caso * 2.0)), step(0.5, caso), step(0.5, fract(caso * 7.0)) * 2.0 - 1.0);
	v_fase = INSTANCE_CUSTOM.y;
	v_resta = COLOR.a;
	v_seme = caso;
	v_tinta = pow(COLOR.rgb, vec3(2.2));
	float giro = vampa > 0.5 ? sin(INSTANCE_CUSTOM.x) * 0.45 + (fract(caso * 13.0) - 0.5) * 0.5 : INSTANCE_CUSTOM.x + caso * 6.28;
	float c = cos(giro), s = sin(giro);
	// la misura della particella: zero finché non è nata, e non si vede
	vec2 q = mat2(vec2(c, -s), vec2(s, c)) * VERTEX.xy * length(MODEL_MATRIX[1].xyz) * mix(1.0, 1.25, v_fase * vampa);
	q *= vicino > 0.0 ? smoothstep(vicino * 0.25, vicino, distance(MODEL_MATRIX[3].xyz, INV_VIEW_MATRIX[3].xyz)) : 1.0;
	vec3 qui = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = qui;
}

void fragment() {
	float c, t;
	if (vampa > 0.5) {
		vec2 u = vec2(0.5 + (UV.x - 0.5) * v_disegno.z, UV.y);
		vec2 d = textureLod(foglio, (clamp(u, 0.008, 0.992) + v_disegno.xy) * 0.5, 0.0).rg;
		float soglia = 0.16 + 0.74 * smoothstep(0.10, 1.0, v_fase) + 0.30 * (1.0 - clamp(v_resta * 1.25, 0.0, 1.0));
		c = smoothstep(soglia - 0.02, soglia + 0.04, d.g);
		t = 0.14 + (0.34 + 0.60 * d.r) * smoothstep(soglia, 0.95, d.g) * (1.0 - 0.65 * v_fase);
		ALPHA = c * 0.86;
	} else {
		vec2 p = UV * 2.0 - 1.0;
		p.x += 0.16 * sin(p.y * 5.0 + v_seme * 40.0);
		float r = mix(length(p), abs(p.x) * 0.95 + abs(p.y) * 0.72, 0.65) * (1.0 + 0.5 * (pn_rr(p * 2.6 + v_seme * 50.0) - 0.5));
		float grande = 0.46 * sqrt(clamp(v_resta, 0.0, 1.0)) * (1.0 - 0.45 * v_fase);
		c = smoothstep(grande, grande * 0.80, r);
		t = 0.30 + 0.78 * (1.0 - r / max(grande, 0.02)) * (1.0 - 0.60 * v_fase) + 0.10 * sin(TIME * 9.0 + v_seme * 60.0) * (1.0 - v_fase);
		ALPHA = c * 0.96;
	}
	ALBEDO = pn_brace(v_tinta, t) * c;
}

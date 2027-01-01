shader_type spatial;
// Il fuoco che un'arma accesa si porta addosso, a pennellate: il corpo è inchiostro, la brace sta nelle setole vicino al ferro. (Era un velo di luce colorata steso attorno alla lama: un foglio di cellophane.)
// `affila` 1, lame e falci: un fuoco pettinato lungo il ferro, che se ne va di sbieco verso la punta. La mesh è la strada della lama (Equip.nastro_vampa: VERTEX il mezzo, NORMAL dove va, UV.x il lato, UV.y i
// metri dal codolo): lo shader la apre verso chi guarda e la tiene un palmo dietro al ferro, che resta leggibile. Se la punta guarda in giù corrono al contrario: il fuoco sale.
// `affila` 0: una fiamma dritta in piedi, il piede nel fondo del quadrato (la candela, la lanterna e la testa del bastone).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"

uniform vec4 colore : source_color = vec4(1.0, 1.0, 1.0, 0.3);          // (a: quanto è grande, 0,3 al +7 e 0,7 al +15)
uniform vec4 colore2 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 brace : source_color = vec3(0.0);                          // chi si accende col potenziamento (Equip.effetti_arma) cambia colore da qui
uniform float brace_forza = 0.0;
uniform float affila = 0.0;
uniform float lunga = 1.0;                                              // i metri di lama
uniform float mezza = 0.2;                                              // mezza larghezza del nastro
uniform vec3 dritta = vec3(0.0, 1.0, 0.0);                              // dal codolo alla punta, nelle coordinate dell'arma

varying vec2 v_m;
varying float di_fianco;          // 1 la lama si vede tutta, 0 punta verso chi guarda
varying flat float v_verso;

void vertex() {
	vec3 qui, lato;
	if (affila > 0.5) {
		qui = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 occhio = normalize(INV_VIEW_MATRIX[3].xyz - qui);
		lato = cross(normalize(mat3(MODEL_MATRIX) * NORMAL), occhio);
		float l = length(lato);
		di_fianco = smoothstep(0.25, 0.80, l);
		lato = l > 0.001 ? lato / l : INV_VIEW_MATRIX[0].xyz;
		v_verso = (mat3(MODEL_MATRIX) * dritta).y < -0.05 ? -1.0 : 1.0;
		qui += lato * UV.x * mezza * length(MODEL_MATRIX[1].xyz) - occhio * 0.05;
		v_m = vec2(UV.x * mezza, UV.y);
	} else {
		vec3 centro = MODEL_MATRIX[3].xyz;
		lato = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
		qui = centro + lato * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, 1.0, 0.0) * VERTEX.y * length(MODEL_MATRIX[1].xyz);
		v_m = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
		di_fianco = 1.0;
		v_verso = 1.0;
	}
	VERTEX = (VIEW_MATRIX * vec4(qui, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float copre = 0.0, caldo = 0.0, altra = 0.0;
	if (affila > 0.5) {
		// un fuoco solo, pettinato lungo la lama: le fiamme nascono sul ferro e se ne vanno di sbieco, in fuori e verso la punta. Il rumore è stirato in quella direzione, cinque volte più lungo che largo.
		// (Una lingua alla volta, col suo contorno, erano piume di plastica.)
		float grande = clamp(0.42 + 0.75 * colore.a, 0.60, 0.95), x = abs(v_m.x), y = v_verso > 0.0 ? v_m.y : lunga - v_m.y, qui = y / lunga, parte_sua = v_m.x < 0.0 ? 17.0 : 0.0;
		// lungo il ferro vanno di sbieco; passata la punta si raddrizzano e salgono insieme (di sbieco da tutte e due le parti facevano una treccia)
		float oltre = max(y - lunga * 0.62, 0.0), dove = min(y, lunga * 0.62) + oltre - oltre * oltre / (lunga * 0.56);
		if (oltre > lunga * 0.28) dove = lunga * 0.76;
		float via = x * 0.36 * (1.0 - min(oltre / (lunga * 0.28), 1.0)) + y * 0.93 - TIME * 0.62, tra = sign(v_m.x) * ((x * 0.93 - dove * 0.36) + 0.010 * sin(via * 21.0 + parte_sua));
		float n = pn_rr(vec2(tra * 46.0, via * 8.5)) * 0.62 + pn_rr(vec2(tra * 104.0, via * 17.0)) * 0.38;
		float largo_f = mezza * grande * smoothstep(-0.04, 0.22, qui) * mix(1.0, 0.42, smoothstep(0.55, 1.0, qui)) * (0.62 + 0.62 * pn_rr(vec2(via * 4.0, parte_sua + 3.0)));
		float d = 1.0 - x / max(largo_f, 0.001), resta = d - (1.0 - n) * 1.05 + 0.20 - 1.30 * smoothstep(0.80, 1.0, qui);
		float setole = pn_rr(vec2(tra * 190.0, via * 13.0));
		copre = smoothstep(0.0, 0.09, resta) * di_fianco;
		caldo = 0.03 + 0.92 * smoothstep(0.06, 0.70, resta) * smoothstep(0.05, 0.95, d) * (0.16 + 1.0 * setole);
		altra = smoothstep(0.45, 0.75, pn_rr(vec2(tra * 20.0, via * 3.0 + 9.0)));
	} else {
		float calore;
		copre = pn_fiamma(vec2(v_m.x * 1.05, v_m.y), 0.37, TIME * 0.8, 0.0, calore);
		caldo = calore;
	}
	vec3 c = brace_forza > 0.0 ? brace : mix(colore.rgb, colore2.rgb, altra * 0.8);
	ALBEDO = pn_brace(c, clamp(caldo, 0.0, 1.0)) * copre;
	ALPHA = copre * 0.92;
}

shader_type spatial;
// La colonna di fumo di un fuoco (Fuoco._fumo): un quadro solo, in piedi e rivolto a chi guarda, piegato dal vento. Il fumo è dipinto: volute che crescono salendo, scure in pancia e chiare dove prendono
// luce, strappate sempre più finché in cima restano brandelli. Vicino al fuoco lo scalda la fiamma. (Erano ventisei dischi sfumati: da sotto, chiazze pallide staccate una dall'altra in mezzo al cielo.)
// La misura è la scala del nodo: x quanto è largo in cima, y quanto è alto, in metri. Il seme viene da dove sta: due fuochi vicini non fumano uguale.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
global uniform float notte;
uniform vec3 vento = vec3(0.34, 0.0, 0.14);          // quanto lo piega, in parti della sua altezza
varying flat vec2 misura;
varying flat float seme;
varying flat float vicino;
varying float su;

void vertex() {
	misura = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 piede = MODEL_MATRIX[3].xyz;
	seme = fract(piede.x * 0.37 + piede.z * 0.73) * 40.0;
	su = VERTEX.y;
	vec3 asse = piede + vec3(0.0, su * misura.y, 0.0) + vento * misura.y * pow(su, 1.7);
	vec3 lungo = normalize(vec3(0.0, 1.0, 0.0) + vento * 1.7 * pow(su, 0.7));
	vec3 occhio = INV_VIEW_MATRIX[3].xyz - asse;
	vec3 lato = cross(lungo, occhio);
	lato = length(lato) > 0.001 ? normalize(lato) : INV_VIEW_MATRIX[0].xyz;
	vicino = length(INV_VIEW_MATRIX[3].xyz - piede);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = asse + lato * VERTEX.x * misura.x;
}

float volute(vec2 q, out float grosso) {
	float giro = pn_rr(q * 0.9 + 3.0);
	vec2 w = q + vec2(giro - 0.5, pn_rr(q * 0.9 + 21.0) - 0.5) * 1.5;
	grosso = pn_rr(w * 1.7) * 0.62 + (1.0 - abs(2.0 * pn_rr(w * 3.6 + 7.0) - 1.0)) * 0.38;          // a cavolfiore: gobbe tonde divise da solchi
	return grosso;
}

void fragment() {
	// r: mezza larghezza a quest'altezza. Le volute si misurano in parti di r: così crescono salendo, e salgono più svelte dove sono grandi
	float stretto = 0.055, apre = 0.30, r = stretto + apre * pow(su, 0.92);
	float h = log(0.34 + su * 1.5) * 3.6 - TIME * 0.20 * clamp(9.0 / misura.y, 0.7, 1.6);
	float ondeggia = (pn_r(h * 0.55 + seme) - 0.5) * 0.9 * smoothstep(0.0, 0.5, su) + (pn_r(h * 1.5 + seme + 9.0) - 0.5) * 0.45;
	float x = (UV.x - 0.5) / r - ondeggia;
	vec2 q = mat2(vec2(0.93, 0.37), vec2(-0.37, 0.93)) * vec2(x * 1.15, h * 1.6) + seme;          // di sbieco: dritte, le caselle del rumore facevano righe orizzontali
	float g, g2;
	float n = volute(q, g);
	volute(q + vec2(0.16, 0.24), g2);          // lo stesso un passo verso la luce: la differenza dice da che parte guarda la voluta
	float fine = pn_rr(q * vec2(9.0, 7.0) + n * 3.0) * 0.6 + pn_rr(q * vec2(21.0, 16.0)) * 0.4;
	float strappa = mix(-0.10, 0.74, pow(su, 1.5)) + 0.60 * smoothstep(0.86, 1.0, su);
	float c = (1.0 - abs(x) * 0.95) * 0.9 + (n - 0.5) * 1.5 + (fine - 0.5) * 0.42 - strappa;
	c *= smoothstep(0.0, 0.04, su) ;
	float orlo = fwidth(c) * 0.7 + 0.03;
	float copre = smoothstep(-orlo, orlo, c - 0.08);
	// la mano: quattro tinte, non una sfumatura
	float luce = clamp(0.42 + (g - g2) * 2.6 + (fine - 0.5) * 0.5 - 0.18 * smoothstep(0.6, 0.0, c), 0.0, 1.0);
	luce = (floor(luce * 4.0 + (fine - 0.5) * 0.9 + 0.5)) / 4.0;
	vec3 tinta = mix(vec3(0.016, 0.0135, 0.0125), vec3(0.108, 0.080, 0.056), clamp(luce, 0.0, 1.0)) * mix(1.0, 0.36, notte);
	float caldo = pow(1.0 - smoothstep(0.0, 0.26, su + (fine - 0.5) * 0.10 + (n - 0.5) * 0.12), 1.6) * smoothstep(0.35, 0.8, 1.0 - luce);          // di sotto lo scalda la fiamma
	tinta += vec3(0.34, 0.075, 0.012) * caldo * mix(0.22, 0.80, notte);
	ALBEDO = tinta;
	// chi gioca deve vedere la lotta anche col fuoco in mezzo: vicino, il fumo si fa rado
	ALPHA = copre * mix(0.94, 0.70, su) * mix(0.30, 1.0, smoothstep(7.0, 24.0, vicino));
}

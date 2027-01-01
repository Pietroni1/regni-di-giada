shader_type spatial;
// Saetta: una frustata d'inchiostro dal cielo a terra, spezzata; l'anima rovente è un filo, attorno c'è il suo colore carico e un orlo quasi nero. Due rami si staccano e finiscono a punta. Era una riga bianca
// sfocata, grossa come una colonna. Sta su un rettangolo in piedi che guarda sempre chi guarda.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(0.6, 0.85, 1.0, 1.0);
uniform float fase = 0.0;
uniform float seme = 0.0;
varying flat float larga;                      // il rettangolo, in metri
float spezzata(float y, float s) {
	float i = floor(y), f = fract(y);
	return mix(pn_h(i + s), pn_h(i + 1.0 + s), f) - 0.5;
}
void vertex() {
	// ruota attorno all'asse verticale per guardare la visuale
	vec3 verso = normalize(vec3(INV_VIEW_MATRIX[3].x - MODEL_MATRIX[3].x, 0.0, INV_VIEW_MATRIX[3].z - MODEL_MATRIX[3].z));
	vec3 lato = normalize(cross(vec3(0.0, 1.0, 0.0), verso));
	larga = abs(VERTEX.x) * 2.0 * length(MODEL_MATRIX[0].xyz);
	mat4 m = mat4(vec4(lato * length(MODEL_MATRIX[0].xyz), 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(verso, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	float guizzo = floor(fase * 7.0), y = UV.y, x = UV.x - 0.5;
	float stretta = smoothstep(0.0, 0.25, 1.0 - y);        // in basso converge sul punto colpito
	float dev = (spezzata(y * 9.0, seme + guizzo * 3.1) * 0.34 + spezzata(y * 23.0, seme + 7.0 + guizzo) * 0.15 + spezzata(y * 61.0, seme + 17.0 + guizzo) * 0.05) * stretta;
	float vita = 1.0 - smoothstep(0.40, 1.0, fase);
	float grossa = 0.052 * larga * (0.34 + 1.15 * pn_r(y * 13.0 + seme) * (0.5 + 0.5 * pn_r(y * 41.0 + seme))) * mix(0.75, 1.15, y) * vita;      // mezza frustata, orlo compreso
	float t = 1.0 - abs(x - dev) * larga / max(grossa, 0.001);
	// l'anima non sta nel mezzo: vaga dentro la frustata, ora grossa ora niente, e a tratti si sfila in due (chiara in centro e scura ai lati, la saetta era un tubo di vetro)
	float passo = fwidth(x) * larga, di_lato = (x - dev) * larga / max(grossa, 0.001);
	float vaga = (pn_r(y * 17.0 + seme + guizzo * 1.7) - 0.5) * 1.15 + (pn_r(y * 47.0 + seme) - 0.5) * 0.5;
	float fina = (0.10 + 0.26 * pn_r(y * 23.0 + seme + 9.0)) * step(0.20, pn_r(y * 11.0 + seme * 2.0 + guizzo));
	float anima = smoothstep(1.0, 0.55, abs(di_lato - vaga) / max(fina, 1.1 * passo / max(grossa, 0.001))) * step(0.02, fina);
	anima = max(anima, smoothstep(1.0, 0.55, abs(di_lato + vaga * 1.4 + 0.25) / max(fina * 0.55, 0.8 * passo / max(grossa, 0.001))) * step(0.62, pn_r(y * 9.0 + seme + 40.0)));
	for (int i = 0; i < 2; i++) {
		float fi = float(i), parte = 0.22 + 0.34 * pn_h(seme + 3.0 + fi * 11.0), k = y - parte, lungo = 0.16 + 0.16 * pn_h(seme + 5.0 + fi * 7.0);
		if (k > 0.0 && k < lungo) {
			float via = dev + (fi < 0.5 ? 1.0 : -1.0) * k * 1.05 + spezzata(y * 31.0, seme + 31.0 + fi * 9.0 + guizzo) * 0.11 * smoothstep(0.0, 0.05, k);
			t = max(t, 1.0 - abs(x - via) * larga / max(grossa * 0.62 * (1.0 - k / lungo), 0.001));
		}
	}
	t -= (pn_rr(vec2(x * larga * 26.0 + seme, y * 30.0)) * 0.6 + pn_rr(vec2(x * larga * 70.0, y * 90.0 + seme)) * 0.4) * 0.55 * (1.0 - smoothstep(0.55, 0.95, t));          // i bordi se li mangiano le setole
	float calato = step(y, smoothstep(0.0, 0.10, fase) * 1.02);        // la saetta scende dall'alto
	float c = max(smoothstep(0.0, 0.14, t), anima) * calato * smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	float lampo = 0.72 + 0.28 * step(0.45, fract(fase * 9.0));
	ALBEDO = pn_brace(colore.rgb, max(0.06 + 0.46 * max(t, 0.0) * (0.35 + 0.95 * pn_rr(vec2(x * larga * 34.0 + seme, y * 11.0))), anima * (0.72 + 0.28 * pn_r(y * 31.0 + seme))) * lampo) * c * mix(1.5, 1.0, smoothstep(0.0, 0.3, fase));
	ALPHA = c * 0.96 * colore.a;
}

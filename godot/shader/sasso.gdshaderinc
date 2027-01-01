// I sassi che si muovono: quelli che si levano attorno a élite e capi (sasso_levato) e quelli degli avvisi a terra (avviso_sassi). La forma è SegnoTerra.pietra(): una ventina di facce piane, e in UV
// dove sta il punto nella sua faccia. Dipinti come le creature e il terreno: quadretti di due centimetri, pochi toni, niente lucido (quando erano smussati e sfumati sembravano quarzi).
#include "res://shader/comune.gdshaderinc"
const float QUADRETTI = 48.0;          // al metro

// `q` = dove sta il punto, in metri, a pietra ferma (il disegno rotola con lei); `su` = da che parte guarda adesso la faccia, nel mondo. Torna la tinta; `crepa` = quanto lì c'è la sola crepa che fa luce.
vec3 sasso(vec3 q, vec3 su, vec2 uv, float seme, vec3 pietra_, out float crepa, out float fina) {
	vec3 casella = floor(q * QUADRETTI);
	float nitido = 1.0 - smoothstep(0.7, 1.6, length(fwidth(q)) * QUADRETTI);
	float larga = fbm3((casella + 0.5) / QUADRETTI * 11.0);
	fina = mix(0.5, h31(casella + 7.0), nitido);
	crepa = smoothstep(0.034, 0.012, abs(rum3(q * 7.0 + 5.0) - 0.5));
	vec3 c = pietra_ * (0.26 + 0.95 * larga + 0.35 * (fina - 0.5)) * (0.62 + 0.62 * fract(seme * 31.7));
	c = mix(c, pietra_ * 1.25, step(min(min(uv.x, uv.y), 1.0 - uv.x - uv.y), 0.06) * step(0.55, fina) * 0.7);          // sugli spigoli si è scheggiata
	c *= mix(vec3(0.34, 0.27, 0.21), vec3(1.10), smoothstep(-0.65, 0.70, su.y + 0.30 * (fina - 0.5)));               // sotto è ancora sporca di terra
	c *= 1.0 - 0.75 * crepa;
	float l = max(dot(c, vec3(0.30, 0.55, 0.15)), 0.0004);
	return c * pow(max(floor(pow(l, 0.45) * 13.0 + 0.5), 0.6) / 13.0, 2.2222) / l;
}

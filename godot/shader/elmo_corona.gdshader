shader_type spatial;
// L'eclissi dietro la testa dell'Ombra (elmi.gd): un sole che non si vede più. In mezzo un buco vero, da cui si vede la testa; attorno l'orlo che brucia e i raggi di fuoco sfilacciati,
// lunghi e corti, che si muovono piano. `piena` (+15): i raggi si allungano e sull'orlo corre l'ultima goccia di sole.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"

instance uniform vec4 colore : source_color = vec4(0.8, 0.3, 0.95, 1.0);
instance uniform vec4 stato = vec4(0.0);
instance uniform float buco = 0.4;                          // il raggio del buco, in metà del lato
instance uniform float piena = 0.0;
uniform float passi = 54.0;

void fragment() {
	vec2 q = (floor((UV - 0.5) * 2.0 * passi) + 0.5) / passi;      // i quadretti dello stile antico, ma fini il doppio di quelli delle figure (per questo sta in Antico.FUORI)
	float r = length(q), a = atan(q.y, q.x), t = stato.x, vero = length((UV - 0.5) * 2.0);      // il bordo del buco resta tondo: a quadretti sembrava un ingranaggio
	float fuori = (r - buco) / (1.0 - buco);                 // 0 sull'orlo del buco, 1 in fondo
	if (vero < buco * 0.96 || r > 1.0) discard;
	// i raggi: rumore su un cerchio (così non c'è cucitura), che scorre in fuori
	vec2 c = vec2(cos(a), sin(a));
	float lunghi = fbm(c * 2.6 + vec2(t * 0.10, -t * 0.07)), fini = rum3(vec3(c * 9.0, fuori * 1.6 - t * 0.9)), fili = rum3(vec3(c * 24.0, fuori * 2.0 - t * 1.4));
	float quanto = mix(0.30, 0.52, piena) + 0.95 * pow(lunghi, 1.6) + 0.30 * stato.y;
	float raggio = clamp(1.0 - fuori / quanto, 0.0, 1.0);
	float corpo = pow(raggio, 1.7) * smoothstep(0.22, 0.78, fini * 0.62 + fili * 0.38 + raggio * 0.30);
	float orlo = exp(-pow(abs(vero - buco) / 0.020, 1.3));
	float goccia = 0.0;
	if (piena > 0.5) {
		float g = t * 0.35;
		goccia = exp(-pow(length(q - vec2(cos(g), sin(g)) * buco) / 0.075, 1.2));
	}
	vec3 c1 = colore.rgb;
	vec3 luce = c1 * (0.80 * corpo + 1.5 * orlo) + mix(c1, vec3(1.0), 0.65) * (0.55 * orlo * fini + 1.8 * goccia);
	// attorno all'orlo il cielo si fa più scuro: è quello che la fa sembrare un'eclissi e non un'aureola
	float buio = 0.62 * exp(-fuori * 5.5) * (1.0 - 0.5 * orlo);
	ALBEDO = luce;
	ALPHA = clamp(buio, 0.0, 1.0);
}

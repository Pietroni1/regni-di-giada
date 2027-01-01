shader_type spatial;
// Frecce e coltelli da lancio (vie_arco.gd: forma, coltello): canna annerita legata col filo, ferro battuto a mano, penne di falco barrate, coi loro tagli.
// COLOR.r: 0 legno, 0,5 ferro, 1 penna, 0,25 filo. UV.y = metri dalla punta (nelle penne 0-1 verso la cocca), UV.x = giro dell'asta, oppure quanto si è vicini al taglio o all'orlo.
// (Erano tre tinte unite: grandi come alberi, le penne sembravano di cartone.)
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec3 brace : source_color = vec3(1.0, 0.76, 0.25);
uniform float arde = 1.0;

void fragment() {
	float x = UV.x, y = UV.y, parte = COLOR.r;
	vec3 c, e = vec3(0.0);
	if (parte > 0.75) {
		float barba = pn_h(floor(y * 30.0 - x * 8.0) + 3.0), fine = pn_rr(vec2(x * 5.0, y * 90.0 - x * 24.0));
		if (x > 0.90 + 0.10 * barba - 0.26 * step(0.86, barba) * step(0.5, x)) discard;
		float barra = smoothstep(0.34, 0.46, abs(fract(y * 3.1 - x * 0.42 + 0.10 * barba) - 0.5) * 2.0);
		c = mix(vec3(0.030, 0.020, 0.014), vec3(0.300, 0.220, 0.140), barra) * (0.55 + 0.35 * barba + 0.45 * fine);
		c = mix(c, vec3(0.330, 0.270, 0.190), smoothstep(0.11, 0.05, x));                    // il fusto
		e = pn_brace(brace, 0.30 + 0.45 * fine) * smoothstep(0.80, 1.0, y + 0.25 * (fine - 0.5)) * 0.9;          // in fondo, verso la cocca, ardono appena: si contano anche da lontano
	} else if (parte > 0.40) {
		float colpo = pn_rr(vec2(x * 4.0 + 7.0, y * 95.0)) * 0.55 + pn_rr(vec2(x * 11.0, y * 240.0)) * 0.45, filo = smoothstep(0.70, 0.95, x + (colpo - 0.5) * 0.25);
		c = mix(vec3(0.020, 0.018, 0.018), vec3(0.170, 0.155, 0.142), floor(colpo * 5.0 + 0.5) / 5.0);
		c = mix(c, vec3(0.145, 0.062, 0.026), smoothstep(0.58, 0.74, pn_rr(vec2(x * 3.0 + 1.0, y * 42.0))) * 0.8);          // ruggine
		c = mix(c, vec3(0.460, 0.430, 0.385), filo * (0.55 + 0.45 * colpo));                                              // il taglio, passato alla pietra
		e = pn_brace(brace, 0.55) * filo * 0.22;
	} else {
		float fibra = pn_rr(vec2(x * 15.0, y * 11.0)) * 0.6 + pn_rr(vec2(x * 34.0, y * 30.0)) * 0.4, nodo = smoothstep(0.030, 0.012, abs(fract(y / 0.23 + 0.35) - 0.5) * 0.23);
		c = mix(vec3(0.034, 0.022, 0.014), vec3(0.185, 0.122, 0.070), floor(fibra * 5.0 + 0.5) / 5.0) * (1.0 - 0.55 * nodo);
		float giri = 0.5 + 0.5 * sin((y * 150.0 + x) * 6.2831853);
		if (parte > 0.10) {
			c = mix(vec3(0.045, 0.010, 0.008), vec3(0.270, 0.055, 0.032), giri);                         // il filo della legatura
			e = pn_brace(brace, 0.50 + 0.30 * giri) * giri * 0.45;
		}
	}
	ALBEDO = c;
	EMISSION = e * arde;
	ROUGHNESS = 1.0;
}

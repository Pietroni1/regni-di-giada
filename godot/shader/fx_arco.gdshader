shader_type spatial;
// Un arco di fulmine fra due punti qualsiasi (scoppi.gd): un nastro spezzato che si volta verso chi guarda. UV.y = 0 alla partenza … 1 all'arrivo, UV.x = −1…1 di lato.
// Come le saette dal cielo (fx_fulmine.gdshader): un filo rovente, il suo colore carico, l'orlo quasi nero. Copre, così si legge anche a mezzogiorno.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform vec3 arriva = vec3(0.0, 0.0, 4.0);          // dove finisce, partendo dal nodo (metri)
uniform float larga = 0.10;                          // mezzo filo, in metri
uniform float storta = 0.5;                          // quanto si allontana dalla linea dritta
uniform float seme = 0.0;
uniform float fase = 0.0;

varying float v_lato;
varying float v_t;

float caso(float n) { return fract(sin(n * 127.1) * 43758.5453) - 0.5; }
float spezzata(float y, float s) { float i = floor(y); return mix(caso(i + s), caso(i + 1.0 + s), fract(y)); }

vec3 dove(float t, float s, vec3 u, vec3 v) {
	float lascia = sin(t * PI), n = max(3.0, length(arriva) * 2.2);
	return arriva * t + (u * (spezzata(t * n, s) + 0.45 * spezzata(t * n * 2.7, s + 9.0)) + v * (spezzata(t * n, s + 40.0) + 0.45 * spezzata(t * n * 2.7, s + 53.0))) * storta * lascia;
}

void vertex() {
	vec3 y = normalize(arriva);
	vec3 u = normalize(abs(y.y) < 0.9 ? cross(y, vec3(0.0, 1.0, 0.0)) : cross(y, vec3(1.0, 0.0, 0.0))), v = cross(y, u);
	float s = seme + floor(fase * 6.0) * 3.7;          // si rifà storto in un altro modo
	float t = UV.y;
	vec3 p = dove(t, s, u, v), q = dove(min(t + 0.01, 1.01), s, u, v);
	vec3 qui = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 occhio = normalize(CAMERA_POSITION_WORLD - qui);
	vec3 lato = cross(normalize(q - p + y * 1e-4), occhio);
	lato /= max(length(lato), 0.3);
	float lontano = length(CAMERA_POSITION_WORLD - qui);
	VERTEX = p + lato * UV.x * max(larga, lontano * 0.0028) * 5.0 * (1.0 - 0.45 * t);
	v_lato = UV.x;
	v_t = t;
}

void fragment() {
	float corre = step(v_t, smoothstep(0.0, 0.16, fase));          // parte da un nemico e arriva all'altro
	float vita = (1.0 - smoothstep(0.45, 1.0, fase)) * corre;
	float grossa = (0.30 + 0.34 * pn_r(v_t * 15.0 + seme)) * vita;      // mezzo nastro: l'anima, il colore e l'orlo
	float t = 1.0 - abs(v_lato + (pn_r(v_t * 40.0 + seme) - 0.5) * 0.16) / max(grossa, 0.001);
	t -= pn_rr(vec2(v_lato * 7.0 + seme, v_t * 60.0)) * 0.50 * (1.0 - smoothstep(0.55, 0.95, t));
	float c = smoothstep(0.0, 0.16, t) * smoothstep(0.8, 3.4, length(VERTEX));      // davanti agli occhi di chi guarda no: accecava
	ALBEDO = pn_brace(colore.rgb, (0.10 + 0.62 * max(t, 0.0) + 0.45 * smoothstep(0.62, 0.88, t)) * (0.74 + 0.26 * step(0.45, fract(fase * 9.0)))) * c;
	ALPHA = c * 0.96 * colore.a;
}

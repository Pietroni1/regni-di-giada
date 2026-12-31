shader_type spatial;
// Un arco di fulmine fra due punti qualsiasi (scoppi.gd): un nastro spezzato che si volta verso chi guarda. UV.y = 0 alla partenza … 1 all'arrivo, UV.x = −1…1 di lato.
// Il filo copre e l'alone si somma (alfa già moltiplicata): si legge anche a mezzogiorno. fx_fulmine.gdshader fa solo saette dritte dal cielo.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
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
	float d = abs(v_lato);
	float filo = 1.0 - smoothstep(0.10, 0.22, d), alone = pow(max(1.0 - d, 0.0), 2.6);
	float corre = step(v_t, smoothstep(0.0, 0.16, fase));          // parte da un nemico e arriva all'altro
	float vita = (1.0 - smoothstep(0.45, 1.0, fase)) * (0.72 + 0.28 * step(0.45, fract(fase * 9.0))) * corre;
	vita *= smoothstep(0.8, 3.4, length(VERTEX));                  // davanti agli occhi di chi guarda no: accecava
	ALBEDO = (mix(colore.rgb, vec3(1.0), 0.72) * filo * 1.5 + colore.rgb * alone * 0.85) * vita;
	ALPHA = clamp(filo * 0.95 + alone * 0.28, 0.0, 0.97) * vita * colore.a;
}

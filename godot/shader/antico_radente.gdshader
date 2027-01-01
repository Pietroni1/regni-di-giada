shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
// La sabbia (o la neve) che corre rasente a terra quando tira vento: lingue sottili che seguono le gobbe del terreno, a filamenti, e serpeggiano.
#include "fx_pennello.gdshaderinc"
#include "tempo_antico.gdshaderinc"
uniform vec3 scorso = vec3(0.0);
uniform vec3 verso = vec3(16.0, 0.0, 4.0);
uniform vec3 tinta = vec3(1.0);          // per l'aria: la sabbia in luce, la neve più chiara
uniform float forza = 1.0;
const float CAMPO = 40.0;
varying flat vec4 caso;
varying vec2 qui;
varying float velo;

void vertex() {
	vec4 c = caso4(uint(INSTANCE_ID) * 5u + 3u);
	caso = c;
	vec2 va = normalize(verso.xz + vec2(0.0001, 0.0)), tr = vec2(-va.y, va.x);
	vec3 occhio = INV_VIEW_MATRIX[3].xyz, avanti = -INV_VIEW_MATRIX[2].xyz;
	vec2 cuore = occhio.xz + avanti.xz * 11.0;
	vec2 m = mod(c.xy * CAMPO + scorso.xz * (8.0 + floor(c.z * 6.0)) / 16.0 - cuore + CAMPO * 0.5, CAMPO) - CAMPO * 0.5;
	velo = smoothstep(CAMPO * 0.5, CAMPO * 0.34, max(abs(m.x), abs(m.y)));
	float lungo = 10.0 + 9.0 * c.w, largo = 1.6 + 2.2 * c.z;
	float s = UV.y - 0.5;
	vec2 xz = cuore + m + va * s * lungo + tr * ((UV.x - 0.5) * largo + 0.30 * sin(s * lungo * 0.45 + c.w * 6.28 - TIME * 1.7));
	vec3 p = vec3(xz.x, quota(xz) + 0.05 + 0.13 * c.w, xz.y);
	qui = vec2(s * lungo, (UV.x - 0.5) * largo);
	velo *= smoothstep(1.2, 3.5, distance(p, occhio));
	COLOR = vec4(lume(p), 1.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	// fili stretti come un dito e lunghi metri, che si disfano; sotto, un velo largo di polvere. (Più grossi e più chiari erano ciocche di capelli.)
	float t = TIME * (2.2 + 1.4 * caso.x), stretto = fwidth(qui.y) * 0.6;
	float a1 = pn_fitte(9.0, stretto), a2 = pn_fitte(24.0, stretto);
	float fili = pn_rr(vec2(qui.x * 0.42 - t, qui.y * a1 + caso.y * 37.0 + 0.55 * sin(qui.x * 0.7 - t * 0.5))) * 0.50 + pn_rr(vec2(qui.x * 1.05 - t * 1.9, qui.y * a2 - caso.x * 51.0 + 1.1 * sin(qui.x * 0.7 - t * 0.5))) * 0.50;
	float polvere = pn_rr(vec2(qui.x * 0.30 - t * 0.7, qui.y * 0.9 + caso.w * 19.0));
	float orlo = (1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0)) * smoothstep(0.0, 0.30, UV.y) * smoothstep(1.0, 0.62, UV.y);
	ALBEDO = (aria * tinta * (0.85 + 0.35 * fili) + COLOR.rgb) * (1.0 + 2.0 * lampo);
	float soglia = mix(0.84, 0.46, smoothstep(0.25, 0.85, polvere));          // dove la polvere è fitta i fili sono tanti, dove è rada ne resta uno (più giù si chiudono in chiazze piatte)
	ALPHA = clamp((smoothstep(soglia, soglia + 0.30, fili) * 0.42 + smoothstep(0.35, 0.95, polvere) * 0.06) * orlo * velo * forza, 0.0, 0.6);
}

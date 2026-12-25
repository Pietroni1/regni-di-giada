shader_type spatial;
// Capigliature, sopracciglia e barba del pacchetto (modelli/eroi): la loro texture chiara porta le ombre dipinte fra le
// ciocche; qui prendono la tinta scelta, i fili sottili e la fascia di luce delle chiome fatte da codice (ciocche.gdshader).
render_mode diffuse_burley, cull_disabled;
#include "res://shader/comune.gdshaderinc"

uniform sampler2D dipinto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rilievo_t : hint_normal, filter_linear_mipmap;
uniform vec3 colore : source_color = vec3(0.12, 0.08, 0.06);
uniform float lucido = 1.0;
uniform float ombre = 1.0;          // quanto valgono le ombre dipinte (sui rasati si vedrebbero le toppe della texture)

void fragment() {
	vec3 t = texture(dipinto, UV).rgb;
	float ombra = dot(t, vec3(0.3, 0.6, 0.1)) / 0.34;                     // 1 = il grigio medio della texture
	float fitto = clamp(1.0 - fwidth(UV.x) * 420.0, 0.0, 1.0);
	float fili = mix(0.5, rum(vec2(UV.x * 1050.0, UV.y * 26.0)) * 0.6 + rum(vec2(UV.x * 430.0, UV.y * 11.0 + 3.0)) * 0.4, fitto);
	vec3 col = colore * mix(1.0, clamp(ombra, 0.25, 1.7), ombre) * (0.66 + 0.5 * fili);
	float alto = NORMAL.y * 0.5 + 0.5;
	float fascia = smoothstep(0.50, 0.66, alto) * (1.0 - smoothstep(0.72, 0.90, alto));
	col += (colore * 0.7 + 0.045) * fascia * (0.35 + 0.65 * fili) * lucido;
	ALBEDO = col;
	ROUGHNESS = 0.46 + 0.2 * fili;
	SPECULAR = 0.32 * lucido;
	NORMAL_MAP = texture(rilievo_t, UV).rgb;
}

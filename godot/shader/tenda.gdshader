shader_type spatial;
// Un telo teso fra quattro legacci (Tenda): verande dei mercanti, vele d'ombra fra le costole del cobra. Il vento lo gonfia piano in mezzo e lo fa tremare sugli orli;
// di giorno il sole ci passa attraverso, di notte lo accendono da sotto le lanterne. UV = metri di stoffa, UV2 = da 0 a 1 fra un orlo e l'altro.
render_mode cull_disabled, diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

instance uniform vec3 colore = vec3(0.14, 0.006, 0.01);       // (lineari: li converte Tenda.crea)
instance uniform vec3 riga = vec3(0.5, 0.35, 0.18);
instance uniform vec4 vita = vec4(0.0, 0.2, 1.0, 1.0);        // quante righe, quanto è logoro, quanto è grande (metri)
global uniform float notte;
varying vec3 mondo;

void vertex() {
	vec2 c = sin(3.14159 * UV2);
	float libero = c.x * c.y;
	float s = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.137, 0.271, 0.093))) * 6.28;
	VERTEX.y += (sin(TIME * 0.9 + s) * 0.5 + sin(TIME * 2.3 + UV.x * 1.4 + s) * 0.3 + sin(TIME * 3.7 + UV.y * 2.1 + s * 2.0) * 0.2) * 0.075 * libero * min(vita.z, vita.w);
	VERTEX.y += sin(TIME * 6.0 + (UV.x + UV.y) * 5.0 + s) * 0.018 * (1.0 - libero) * max(c.x, c.y);
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec2 orlo = min(UV2, 1.0 - UV2) * vita.zw;                 // metri dagli orli
	float vicino = min(orlo.x, orlo.y), logoro = vita.y;
	float lungo = orlo.x < orlo.y ? UV.y : UV.x;
	if (vicino < 0.02 + 0.16 * logoro * rum(vec2(lungo * 9.0, 2.0)) * rum(vec2(lungo * 31.0, 7.0))) discard;
	if (rum(UV * vec2(2.3, 3.1) + 11.0) * 0.6 + rum(UV * 9.0) * 0.4 > 1.18 - 0.36 * logoro) discard;
	float trama = 0.82 + 0.18 * rum(UV * vec2(60.0, 130.0));
	float macchie = 0.62 + 0.66 * fbm(UV * 0.9 + 5.0);
	vec3 c = colore;
	if (vita.x > 0.5) {
		float r = abs(fract(UV2.x * vita.x) - 0.5) * 2.0;
		c = mix(c, riga, smoothstep(0.62, 0.66, r) * 0.9 + smoothstep(0.05, 0.02, abs(r - 0.42)) * 0.7);
	}
	c = mix(c, riga, smoothstep(0.02, 0.0, abs(vicino - 0.20) - 0.05) * 0.85);         // il bordo cucito
	c *= trama * mix(1.0, macchie, 0.4 + 0.6 * logoro);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.12, 0.98, 0.80), 0.30 * logoro);          // sbiadito dal sole
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	BACKLIGHT = c * 1.1;
	EMISSION = c * 0.05 * notte;
}

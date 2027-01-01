shader_type spatial;
// Fiori e foglie che pendono (l'Albero delle campanelle, il glicine della fonte): carte col dipinto di foglie.png, come le chiome degli alberi, ma coi loro colori. Le forme le fa tools/effetti/fronde.py: l'origine è dove
// il grappolo si attacca, COLOR.r quanto è in luce. Di notte un fiore su tre fa un filo di luce (`forza_luce`: all'albero la alzano le campane).
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;

#include "res://shader/traspare.gdshaderinc"

uniform vec3 fiore_buio : source_color = vec3(0.20, 0.15, 0.13);
uniform vec3 fiore_mezzo : source_color = vec3(0.52, 0.45, 0.37);
uniform vec3 fiore_chiaro : source_color = vec3(0.80, 0.73, 0.62);
uniform vec3 fiore_secco : source_color = vec3(0.50, 0.33, 0.21);
uniform vec3 lume_fiore : source_color = vec3(1.0, 0.70, 0.40);
uniform float forza_luce = 0.0;
uniform float luce_giorno = 0.0;
global uniform float notte;
global uniform sampler2D foglie : filter_nearest_mipmap, repeat_disable;

varying vec3 mondo;

void vertex() {
	vec3 pi = MODEL_MATRIX[3].xyz;
	float giu = max(0.0, -VERTEX.y);
	VERTEX.x += giu * (sin(TIME * 1.1 + pi.x * 0.7 + pi.z * 0.5) * 0.045 + sin(TIME * 2.9 + pi.x * 2.3 + giu * 3.0) * 0.018);
	VERTEX.z += giu * (sin(TIME * 0.9 + pi.z * 0.8 + 1.7) * 0.035 + sin(TIME * 2.4 + pi.z * 1.9 + giu * 2.0) * 0.015);
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = clamp(UV, 0.001, 0.999);
	float livello = floor(clamp(0.5 * log2(max(length(dFdx(UV)) * length(dFdy(UV)) * 65536.0, 1e-6)) + 0.15, 0.0, 5.0));
	vec3 t = textureLod(foglie, vec2(uv.x, (uv.y + 1.0) / 3.0), livello).rgb;          // c'è o non c'è · numero del fiore · quanto è in luce
	float id = t.g, b = t.b, di_faccia = PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), normalize(VERTEX)));
	if (t.r < 0.5 - 0.02 * livello || di_faccia < 0.10 + 0.16 * fract(id * 5.0) || mi_copre_foglie(mondo, CAMERA_POSITION_WORLD, 1.6, id, 0.1)) discard;
	vec3 col = b < 0.45 ? mix(fiore_buio, fiore_mezzo, b / 0.45) : mix(fiore_mezzo, fiore_chiaro, min((b - 0.45) / 0.50, 1.0));
	if (id > 0.88) col = fiore_secco * (0.30 + b);                                        // gli appassiti
	if (id < 0.03) col = vec3(0.050, 0.033, 0.021) * (0.5 + 2.0 * b);                     // i rametti
	ALBEDO = col * COLOR.r;
	EMISSION = col * lume_fiore * (0.12 + 0.88 * step(0.66, fract(id * 7.31))) * forza_luce * mix(luce_giorno, 0.5, notte) * COLOR.r;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;                                                  // le normali escono dal mezzo del grappolo, da tutt'e due le facce della carta
	LIGHT_VERTEX = VERTEX + NORMAL * 0.22;
	NORMAL = normalize(NORMAL + vec3(fract(id * 37.7) - 0.5, fract(id * 91.3) - 0.5, 0.0) * 0.8 * (1.0 - livello * 0.2));
}

void light() {
	float a = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (a > 0.0 ? 0.28 + 0.72 * a : 0.28 + 0.18 * a);
}

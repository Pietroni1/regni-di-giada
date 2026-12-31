shader_type spatial;
// I pini fuori dal Giardino. Ogni ramo è una striscia piegata a spiovente: i rametti e gli aghi li ritaglia questo shader (UV: di traverso, e lungo il ramo; UV2.x: quanto è lungo rispetto a
// quanto è largo, su sei). Di lontano i denti si spengono e resta la sagoma. Sui rami alti è rimasta la polvere della luna caduta; quelli vicini alle schegge ne prendono la luce.
render_mode diffuse_burley, cull_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/giardino.gdshaderinc"

uniform vec3 ago : source_color = vec3(0.115, 0.235, 0.265);
uniform vec3 ago2 : source_color = vec3(0.045, 0.095, 0.140);
uniform vec3 polvere : source_color = vec3(0.62, 0.68, 0.92);
uniform float vento = 0.10;

varying vec3 mondo;
varying vec3 nw;
varying float seme;
varying flat int che;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seme = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917)));
	che = int(COLOR.a * 15.0 + 0.5);
	float alto = VERTEX.y / 14.0;
	VERTEX.x += vento * (alto * alto * 1.6 * sin(TIME * 0.6 + seme * 6.3) + COLOR.g * 0.6 * sin(TIME * 1.3 + mondo.x * 0.4 + mondo.y * 0.7));
	VERTEX.y += vento * COLOR.g * 0.5 * sin(TIME * 1.1 + mondo.z * 0.5 + seme * 9.0);
	nw = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (mi_copre_da(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD, 3.2)) discard;                                                              // vicino ai muri la visuale esce nel bosco
	vec3 c, n = normalize(nw);
	if (!FRONT_FACING) n = -n;
	float pieghe = COLOR.r, polveroso = 0.0;
	if (che == 5) {
		float x = abs(UV.x * 2.0 - 1.0), rami = 6.0 + 9.0 * UV2.x * 2.0, w = UV.y * rami - x * 0.95 + seme * 3.0;
		float vicino = 1.0 - smoothstep(0.22, 0.70, fwidth(UV.y * rami) + fwidth(x) * 0.95);
		float dente = abs(fract(w) - 0.5) * 2.0, aghi = abs(fract(w * 7.0 + x * 5.0) - 0.5) * 2.0;
		float largo = pow(clamp(UV.y / 0.14, 0.0, 1.0), 0.6) * pow(max(1.0 - UV.y, 0.0), 0.50) * 1.18;
		float tiene = mix(0.74, 0.40 + 0.62 * dente - 0.16 * aghi * (1.0 - smoothstep(0.10, 0.30, fwidth(w * 7.0))), vicino);
		if (x > largo * tiene) discard;
		float nervo = smoothstep(0.10, 0.0, x) + 0.6 * smoothstep(0.55, 0.95, dente) * vicino;
		c = mix(ago2, ago, clamp(0.25 + 0.65 * UV.y + 0.25 * nervo + 0.35 * (aghi - 0.5) * vicino, 0.0, 1.0));
		polveroso = smoothstep(0.52, 0.80, rum(mondo.xz * 1.3 + mondo.y * 0.7) * 0.75 + 0.40 * n.y) * smoothstep(0.15, 0.7, UV.y);
		c = mix(c, polvere, polveroso * 0.42);
	} else c = mix(vec3(0.075, 0.060, 0.080), vec3(0.21, 0.175, 0.190), rum(vec2((mondo.x + mondo.z) * 14.0, mondo.y * 2.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - mondo), niente;
	vec3 l = lumi_sala(mondo - origine, n, n, v, 1.0, niente);
	EMISSION = c * (l + di_notte(n)) * mix(0.35, 1.0, pieghe);
	ALBEDO = c;
	BACKLIGHT = c * 0.4;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	AO = pieghe;
}

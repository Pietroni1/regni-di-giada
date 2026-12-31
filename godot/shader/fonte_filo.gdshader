shader_type spatial;
// L'acqua che cade in su (luogo_giardino.gd): gocce grosse e lente che salgono dalle coppe alla luna d'acqua (`pelo` = 0: tubi, con UV.y lungo il filo e COLOR.r la fase di ognuno), e il pelo della vasca, dove i cerchi
// si stringono invece di allargarsi (`pelo` = 1: un disco nel piano, raggio in metri).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shader/comune.gdshaderinc"

uniform float pelo = 0.0;
uniform float svelta = 0.32;
global uniform float notte;

varying float pieno;
varying vec3 pl;

float goccia(float v, float fase, float t) {
	float g = 0.5 + 0.5 * sin(6.2832 * (v * (5.0 + 2.0 * fase) - t * svelta * (1.6 + 0.5 * fase) + fase * 7.0));
	return pow(g, 3.5);
}

void vertex() {
	pl = VERTEX;
	if (pelo < 0.5) {
		float v = UV.y, g = goccia(v, COLOR.r, TIME);
		pieno = g;
		float capi = smoothstep(0.0, 0.06, v) * smoothstep(1.0, 0.93, v);
		VERTEX += NORMAL * (0.050 * g + 0.012 * sin(v * 40.0 - TIME * 3.0) * (1.0 - g)) * mix(1.6, 1.0, capi);
		VERTEX.xz += 0.018 * vec2(sin(v * 9.0 - TIME * 1.3 + COLOR.r * 9.0), cos(v * 8.0 - TIME * 1.1 + COLOR.r * 5.0)) * capi;
	}
}

void fragment() {
	vec3 n = NORMAL;
	vec3 col = vec3(0.20, 0.42, 0.62);
	float a = 0.72;
	float luce = 0.55;
	if (pelo > 0.5) {
		float r = length(pl.xz), k = 0.0;
		vec2 fuori = pl.xz / max(r, 0.01);
		float o = cos(r * 15.0 + TIME * 2.6) * smoothstep(2.2, 0.3, r);          // i cerchi vanno verso il mezzo
		for (int j = 0; j < 8; j++) {
			vec2 c = vec2(sin(float(j) * 0.7854), cos(float(j) * 0.7854)) * 1.62;
			float d = distance(pl.xz, c);
			k += cos(d * 24.0 + TIME * 3.4 + float(j)) * smoothstep(0.75, 0.05, d);
		}
		n = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(fuori.x * 0.10 * o + 0.05 * k, 0.0, fuori.y * 0.10 * o - 0.05 * k, 0.0)).xyz);
		col = mix(vec3(0.012, 0.045, 0.085), vec3(0.03, 0.16, 0.26), smoothstep(0.4, 2.2, r));
		a = 0.94;
		luce = 0.10 + 0.55 * pow(max(o, 0.0), 3.0) * smoothstep(2.0, 0.2, r) + 0.16 * smoothstep(1.2, 0.0, r);
	}
	float f = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	NORMAL = n;
	ALBEDO = mix(col, vec3(0.75, 0.88, 1.0), 0.75 * f);
	METALLIC = 0.0;
	ROUGHNESS = 0.05;
	SPECULAR = 0.75;
	ALPHA = clamp(a + 0.28 * f, 0.0, 1.0) * (pelo > 0.5 ? 1.0 : 0.62 + 0.38 * pieno);
	EMISSION = vec3(0.32, 0.62, 1.0) * (luce * (0.45 + 0.55 * (pelo > 0.5 ? 1.0 : pieno)) + 0.6 * f) * mix(0.10, 0.95, notte);
}

shader_type spatial;
// Lanterne di carta: quelle che salgono piano nel cielo (moto = 1) e i lumini a fiore di loto che galleggiano sul lago
// (moto = 2). La fiamma sta in basso: la carta lì è quasi bianca e in alto si fa ambra e rosa.
// INSTANCE_CUSTOM: x fase (0-1), y quanto salgono (metri), z durata della salita (secondi).
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shader/soglia_comune.gdshaderinc"
uniform float moto = 1.0;
uniform vec3 origine = vec3(3000.0, 0.0, 0.0);
varying vec3 pm;
varying float fase;
varying float dist;
varying float vita;

void vertex() {
	fase = INSTANCE_CUSTOM.x;
	pm = VERTEX;
	vita = 1.0;
	float t = TIME;
	vec3 sposta = vec3(0.0);
	if (moto < 1.5) {
		float f = fract(fase + t / max(INSTANCE_CUSTOM.z, 1.0));
		vita = smoothstep(0.0, 0.10, f) * (1.0 - smoothstep(0.82, 1.0, f));
		sposta = vec3(sin(t * 0.13 + fase * 40.0) * 1.8 + f * 4.0, f * INSTANCE_CUSTOM.y, sin(t * 0.10 + fase * 23.0) * 1.2);
		float s = sin(t * 0.55 + fase * 31.0) * 0.10;
		VERTEX.xy = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * VERTEX.xy;
		VERTEX *= vita;
	} else {
		sposta.y = sin(t * 0.8 + fase * 37.0) * 0.022;
		float s = sin(t * 0.6 + fase * 19.0) * 0.05;
		VERTEX.xy = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * VERTEX.xy;
	}
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + sposta;
	dist = distance(w, CAMERA_POSITION_WORLD);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	float fiamma = 0.90 + 0.07 * sin(t * 7.3 + fase * 51.0) + 0.05 * sin(t * 3.1 + fase * 23.0);
	vec3 c;
	if (moto < 1.5) {
		float y = clamp(pm.y, 0.0, 1.0);
		float caldo = exp(-y * 2.3);
		c = mix(vec3(0.62, 0.115, 0.040), vec3(1.55, 0.78, 0.24), caldo);
		c += vec3(0.9, 0.65, 0.35) * exp(-y * 7.0);
		c *= 0.86 + 0.22 * smoothstep(0.2, 0.9, abs(fract(atan(pm.x, pm.z) / 6.2831853 * 8.0) - 0.5) * 2.0);          // le stecche
		c = mix(c, c * COLOR.rgb * 1.4, 0.45);
	} else {
		float centro = exp(-dot(pm.xz, pm.xz) * 16.0);
		c = mix(COLOR.rgb * COLOR.rgb * 0.24, COLOR.rgb * 0.55 + vec3(0.16, 0.05, 0.0), clamp(centro + pm.y * 0.45, 0.0, 1.0));
		c += vec3(1.5, 0.70, 0.20) * COLOR.a * centro * centro * centro;
	}
	c *= fiamma;
	c = mix(c, FOSCHIA * 1.3, clamp(1.0 - exp(-max(dist - 30.0, 0.0) * 0.0030), 0.0, 0.75) * 0.6);
	ALBEDO = c;
}

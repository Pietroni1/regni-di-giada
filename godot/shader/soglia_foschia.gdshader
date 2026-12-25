shader_type spatial;
// Nebbia bassa che scorre sul lago: teli verticali uno dietro l'altro, fitti al pelo dell'acqua e sfilacciati in alto.
// INSTANCE_CUSTOM: x fase, y forza, z metri per ripetizione. UV.y = 1 sull'acqua.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shader/soglia_comune.gdshaderinc"
uniform vec3 origine = vec3(3000.0, 0.0, 0.0);
uniform vec3 regno : source_color = vec3(0.4, 0.6, 1.0);
uniform float regno_forza = 0.0;
uniform float varco = 0.0;
varying vec3 pw;
varying flat vec4 dati;

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	dati = INSTANCE_CUSTOM;
}

void fragment() {
	float t = TIME;
	float y = 1.0 - UV.y;
	vec2 u = vec2(pw.x / dati.z + dati.x + t * 0.0045, y * 0.20 + dati.x * 3.0);
	float st = nb(u * 0.6 + vec2(-t * 0.0021, t * 0.0015));
	float n = nb(u + (st - 0.5) * 0.22) * 0.62 + nb(u * vec2(2.7, 3.1) - vec2(t * 0.0060, 0.0)) * 0.38;
	float cima = 0.22 + 0.75 * smoothstep(0.32, 0.72, st * 0.5 + n * 0.5);          // l'orlo in alto è mosso
	float a = smoothstep(cima, cima * 0.15, y) * smoothstep(0.26, 0.66, n + 0.28 * (1.0 - y));
	a *= smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x) * smoothstep(0.0, 0.26, y + (n - 0.5) * 0.12);          // al pelo dell'acqua svanisce: sennò il piede del telo è una riga
	vec3 v = CAMERA_POSITION_WORLD - origine - pw;
	float az = atan(-v.x, v.z);
	vec3 c = fumo_verso(az) * 1.12 + vec3(0.075, 0.105, 0.165) * exp(-abs(az) * 5.0) * (1.0 - y);
	c = mix(c, c * 0.6 + regno * 0.10, regno_forza * 0.6);
	ALBEDO = c;
	ALPHA = clamp(a * dati.y, 0.0, 1.0) * (1.0 - 0.7 * varco);
}

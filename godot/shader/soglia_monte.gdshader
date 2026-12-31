shader_type spatial;
// I pinnacoli di calcare del lago e i pini che ci crescono sopra: pareti a colature verticali, terrazze coperte di verde,
// orli accesi dalla luna, foschia ai piedi (soglia_comune: da_lontano). Senza luci vere: è uguale anche nel riflesso.
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shader/soglia_comune.gdshaderinc"

uniform float pianta = 0.0;            // 1 = i pini
uniform vec3 origine = vec3(3000.0, 0.0, 0.0);
varying vec3 pw;
varying vec3 nw;

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nw = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(nw);
	vec3 v = CAMERA_POSITION_WORLD - origine - pw;
	float dist = length(v);
	v /= dist;
	vec3 a = abs(n);
	vec2 u = a.x > a.z ? pw.zy : pw.xy + 11.0;
	vec3 c;
	if (pianta > 0.5) {
		float m = nb(pw.xz * 0.21 + pw.y * 0.13);
		c = mix(vec3(0.018, 0.050, 0.058), vec3(0.060, 0.140, 0.120), smoothstep(0.35, 0.7, m) * (0.4 + 0.6 * max(n.y, 0.0)));
	} else {
		float strie = nb(u * vec2(0.060, 0.0085)), solchi = nb(u * vec2(0.170, 0.021) + 0.4), fine = nb(u * vec2(0.11, 0.075) + 0.7);
		c = mix(vec3(0.075, 0.090, 0.150), vec3(0.260, 0.285, 0.370), smoothstep(0.28, 0.74, strie * 0.45 + solchi * 0.35 + fine * 0.20));
		c *= 1.0 - 0.55 * smoothstep(0.06, 0.0, abs(solchi - 0.47));                     // fessure scure
		float banchi = nb(vec2(u.x * 0.02, pw.y * 0.085) + 0.2);
		c *= 0.80 + 0.40 * smoothstep(0.4, 0.6, banchi);
		float verde = smoothstep(0.28, 0.62, n.y + (fine - 0.5) * 1.1 + (banchi - 0.5) * 0.7);
		c = mix(c, mix(vec3(0.014, 0.042, 0.048), vec3(0.058, 0.130, 0.105), nb(u * 0.19 + 0.3)), verde * 0.92);
		n = normalize(n + vec3(solchi - 0.5, (fine - 0.5) * 0.6, strie - 0.5) * 0.85);
	}
	ALBEDO = da_lontano(c, n, v, pw, dist);
}

shader_type spatial;
// Una tempesta di contratti attorno a Tegata: fogli veri, che girano su sé stessi e si piegano. Una MultiMesh ferma: la strada la fa lo shader. INSTANCE_CUSTOM = quattro numeri a caso.
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/esattori.gdshaderinc"
#include "res://shader/mano.gdshaderinc"
uniform vec3 carta : source_color = vec3(0.56, 0.47, 0.33);
uniform vec3 rosso : source_color = vec3(0.56, 0.020, 0.014);
uniform vec2 raggi = vec2(16.0, 30.0);
uniform vec2 alte = vec2(-2.0, 32.0);
uniform float giri = 0.5;
uniform float vita = 18.0;
uniform float grande = 0.8;
uniform float fuga = 0.0;                                        // 0…1: alla fine si alzano tutti e se ne vanno
varying vec4 mio;
varying vec3 mondo;

void vertex() {
	mio = INSTANCE_CUSTOM;
	float t = fract(TIME / vita * (0.7 + 0.6 * mio.w) + mio.x), a = mio.y * 6.2831853 + t * giri * 6.2831853 + TIME * 0.05;
	float r = mix(raggi.x, raggi.y, mio.z) * (1.0 + 0.10 * sin(TIME * 0.4 + mio.x * 40.0)) * (1.0 + fuga * 1.5);
	vec3 centro = vec3(sin(a) * r, mix(alte.x, alte.y, t) + 1.4 * sin(TIME * 0.6 + mio.w * 30.0) + fuga * 40.0 * (0.4 + mio.w), cos(a) * r * 0.8);
	float f = TIME * (0.5 + 1.3 * mio.z) + mio.x * 60.0;
	vec3 n = normalize(vec3(sin(f), 0.5 * cos(f * 0.7), cos(f * 0.43 + 2.0))), lato = normalize(cross(n, vec3(0.21, 0.95, 0.12))), su = cross(lato, n);
	float g = grande * (0.6 + 0.8 * mio.w) * smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.86, t);
	g *= 1.0 - smoothstep(0.62, 0.82, cos(a)) * step(r, 27.0) * (1.0 - fuga);          // davanti a lui no: si deve vedere
	vec2 v = VERTEX.xy * vec2(1.0, 1.55);
	float piega = 0.22 * sin(v.y * 2.6 + f * 1.7) + 0.10 * sin(v.x * 4.0 - f);          // la carta nell'aria non sta piatta
	VERTEX = centro + (lato * v.x + su * v.y + n * piega) * g * 2.0;
	NORMAL = normalize(n - su * 0.5 * cos(v.y * 2.6 + f * 1.7));
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	vec2 pt = floor(UV * vec2(22.0, 34.0)), u = (pt + 0.5) / vec2(22.0, 34.0);          // il foglio è di ventidue quadretti per trentaquattro
	if (h21(vec2(floor(UV.x * 14.0), floor(mio.x * 90.0))) * 0.10 > 1.0 - abs(UV.y * 2.0 - 1.0)) discard;          // gli orli strappati
	// colonne di scrittura, da destra a sinistra, ognuna lunga quanto serve
	float col = floor(pt.x / 4.0), dentro = mod(pt.x, 4.0), h = h21(vec2(pt.x + mio.x * 90.0, pt.y)), lunga = 0.45 + 0.42 * h21(vec2(col, floor(mio.x * 90.0)));
	float scritta = step(1.0, dentro) * step(0.36, h) * step(0.5, mod(pt.y, 4.0)) * step(0.07, u.y) * step(u.y, lunga) * step(0.07, u.x) * step(u.x, 0.95);
	vec3 c = mix(carta * (0.75 + 0.35 * rum(u * 9.0 + mio.x * 20.0)), vec3(0.02, 0.016, 0.016), scritta);
	c = mix(c, rosso, mano_timbro((vec2(u.x, 1.0 - u.y) - vec2(0.60, 0.10)) / vec2(0.26, 0.17), rum(u * 30.0)) * step(0.45, mio.w));          // qualcuno ha firmato
	ALBEDO = pochi_toni(c, vec3(u, mio.x));
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.10 + orlo_acceso(q);
}

shader_type spatial;
// La pagina di Tegata: ventuno metri per quarantadue, legata alla piega in mezzo al foglio (il suo lato x = -10,5). Esce dalla piega (`alza`), sta ritta, e si chiude su mezzo foglio (`angolo`: 90 ritta,
// 0 distesa). La punta resta indietro, come la carta vera; poi va in cenere (`brucia`).
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
uniform sampler2D scrittura : filter_nearest, repeat_enable;
uniform vec3 carta : source_color = vec3(0.60, 0.49, 0.33);
uniform vec3 acceso : source_color = vec3(1.0, 0.22, 0.05);
uniform float alza = 1.0;
uniform float angolo = 90.0;
uniform float brucia = 0.0;
varying vec2 p;
varying float su;

void vertex() {
	p = VERTEX.xz;
	float d = VERTEX.x + 10.5, fuori = 21.0 * alza, lungo = d - 21.0 + fuori;          // quanto di lei è già uscito dalla piega
	su = lungo;
	float l = max(lungo, 0.0), a0 = radians(angolo), piega = 0.030 * sin(TIME * 2.2 + VERTEX.z * 0.25) + 0.020 * (a0 - 0.2);
	vec2 q = vec2(0.0);                                       // si somma il passo lungo la carta, che si incurva all'indietro
	for (int i = 0; i < 12; i++) { float s = l * (float(i) + 0.5) / 12.0, a = clamp(a0 + piega * s, 0.0, 2.6); q += vec2(cos(a), sin(a)) * l / 12.0; }
	VERTEX = vec3(q.x, q.y + 0.06, VERTEX.z);
	NORMAL = normalize(vec3(-sin(a0), cos(a0), 0.0));
}

void fragment() {
	if (su < 0.0) discard;
	vec2 q = (floor(p / 0.032) + 0.5) * 0.032;
	vec2 uv = vec2(0.5 + (q.x + 10.5) / 45.0, 0.5 - q.y / 45.0);
	vec3 t = texture(scrittura, uv).rgb;
	float g = h21(floor(q / 0.032)), n = fbm(q * 0.6), orlo = min(10.5 - q.x, 21.0 - abs(q.y));
	if (orlo < 0.1 + 0.5 * n) discard;
	vec3 c = mix(carta * (0.14 + 1.0 * t.b) * (0.9 + 0.2 * g), vec3(0.02, 0.016, 0.016), t.r * 0.85), luce = vec3(0.0);
	if (brucia > 0.0) {
		float d = n * 0.8 + 0.2 * rum(q * 3.0) - brucia * 1.05;
		if (d < 0.0) discard;
		c *= smoothstep(0.0, 0.16, d);
		luce = acceso * smoothstep(0.05, 0.0, d) * 3.0;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = luce + c * 0.12;
}

shader_type spatial;
// Un cuscino da terra di stoffa tessuta (Arrivi.cuscino): bordo a denti, un rombo in mezzo, la trama. UV = -1..1 da un orlo all'altro; COLOR.r = ombra verso terra.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"

uniform vec3 campo : source_color = vec3(0.52, 0.12, 0.08);
uniform vec3 filo : source_color = vec3(0.86, 0.68, 0.42);
uniform vec3 scuro : source_color = vec3(0.09, 0.07, 0.12);

float dentro(float d) { float w = max(fwidth(d), 0.006); return smoothstep(w, -w, d); }

void fragment() {
	vec2 q = UV, a = abs(q);
	float orlo = 1.0 - max(a.x, a.y);
	float lungo = a.x > a.y ? q.y : q.x;
	float denti = abs(fract(lungo * 5.0) - 0.5) * 0.20;
	vec3 c = campo * (0.88 + 0.24 * rum(q * 3.0 + campo.xy * 17.0));
	float r = a.x + a.y;
	c = mix(c, scuro, dentro(abs(r - 0.52) - 0.055));
	c = mix(c, filo, dentro(abs(r - 0.52) - 0.018) + dentro(r - 0.16));
	c = mix(c, campo * 0.6, dentro(r - 0.08));
	c = mix(c, scuro, dentro(orlo - 0.17 - denti));
	c = mix(c, filo, dentro(orlo - 0.10 - denti));
	c = mix(c, campo * 0.75, dentro(orlo - 0.05));
	float trama = 0.80 + 0.13 * sin(q.x * 150.0) * sin(q.y * 150.0) + 0.16 * rum(q * vec2(70.0, 95.0));
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.2, 1.02, 0.84), 0.35 * smoothstep(0.45, 0.8, fbm(q * 1.4 + campo.yz * 9.0)));      // liso dove ci si siede
	ALBEDO = c * trama * COLOR.r;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}

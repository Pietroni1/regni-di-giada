shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
// La pioggia che arriva a terra: una coroncina di gocce che salta su e ricade, ogni volta in un posto nuovo attorno a chi gioca, alla quota del terreno (o dell'acqua).
#include "tempo_antico.gdshaderinc"
const float CAMPO = 26.0;
varying flat float eta;
varying flat vec4 caso;
varying flat float velo;

void vertex() {
	vec4 c = caso4(uint(INSTANCE_ID) * 3u + 5u);
	float g = TIME / (0.22 + 0.16 * c.x) + c.y * 91.0, n = floor(g);
	eta = g - n;
	vec4 r = caso4(uint(INSTANCE_ID) * 613u + uint(n) * 7919u);
	caso = r;
	vec3 occhio = INV_VIEW_MATRIX[3].xyz, avanti = -INV_VIEW_MATRIX[2].xyz;
	vec2 cuore = mix(occhio.xz, chi_gioca.w > 0.0 ? chi_gioca.xz : occhio.xz + avanti.xz * 9.0, 0.75);
	vec2 xz = mod(r.xy * CAMPO - cuore + CAMPO * 0.5, CAMPO) - CAMPO * 0.5;
	velo = smoothstep(CAMPO * 0.5, CAMPO * 0.36, length(xz));
	xz += cuore;
	vec3 p = vec3(xz.x, quota(xz) + 0.01, xz.y), V = normalize(p - occhio);
	velo *= smoothstep(1.0, 2.5, distance(p, occhio));
	vec3 lato = normalize(cross(V, vec3(0.0, 1.0, 0.0)));
	float grande = 0.13 + 0.08 * r.z;
	COLOR = vec4(lume(p), 1.0);
	VERTEX = (VIEW_MATRIX * vec4(p + lato * (UV.x - 0.5) * grande * 1.3 + vec3(0.0, 1.0, 0.0) * (1.0 - UV.y) * grande, 1.0)).xyz;
}

void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float a = 0.0;
	for (int i = 0; i < 5; i++) {
		float k = float(i), vx = (k - 2.0) * 0.36 + (fract(caso.x * (k + 3.0) * 7.1) - 0.5) * 0.30, vy = 1.9 + 1.3 * fract(caso.y * (k + 2.0) * 5.3) - 0.35 * abs(k - 2.0);
		vec2 g = vec2(vx * eta * 1.5, vy * eta - 2.6 * eta * eta), m = vec2(vx * 1.5, vy - 5.2 * eta);
		vec2 d = u - g;          // ogni goccia è uno sbaffo lungo il suo moto
		float l = length(m);
		m /= max(l, 0.01);
		float lungo = dot(d, m), largo = abs(dot(d, vec2(-m.y, m.x)));
		a = max(a, smoothstep(0.13, 0.05, largo) * smoothstep(0.24, 0.10, abs(lungo)));
	}
	a = max(a, smoothstep(0.10, 0.02, u.y) * smoothstep(0.25 + 0.75 * eta, 0.05 + 0.6 * eta, abs(u.x)) * 0.7);          // il piede
	ALBEDO = (aria * (1.55 + 1.5 * notte) + vec3(0.030, 0.032, 0.036) + COLOR.rgb) * (1.0 + 2.6 * lampo);
	ALPHA = a * velo * (1.0 - eta * eta) * 0.56;
}

shader_type spatial;
// Un talismano di carta che vola (talismani.gd): esce da terra, gira col suo cerchio, si gonfia nell'aria, il segno si accende e il foglio brucia dal basso. I segni sono inventati: tratti di pennello
// scelti a caso, non caratteri veri.
render_mode cull_disabled, shadows_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec4 colore : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float fase = 0.0;          // 0 → 1: tutta la sua vita
uniform float raggio = 1.6;
uniform float misura = 1.0;
varying float v_seme;
varying float v_luce;

float tratto(vec2 p, vec2 a, vec2 b, float largo) {          // una pennellata: grossa dove comincia, sottile dove finisce
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	float l = largo * (1.0 - 0.62 * h) * (0.85 + 0.3 * sin(h * 9.0));
	return 1.0 - smoothstep(l * 0.72, l, length(pa - ba * h));
}

void vertex() {
	float s = INSTANCE_CUSTOM.x, giro = INSTANCE_CUSTOM.y, giu = INSTANCE_CUSTOM.z, mio = INSTANCE_CUSTOM.w;
	v_seme = s;
	float f = clamp((fase - 0.10 * mio) / 0.90, 0.0, 1.0);          // non tutti insieme
	float nasce = 1.0 - pow(1.0 - clamp(f / 0.26, 0.0, 1.0), 3.0);
	float a = giro * TAU + fase * 1.5 + (s - 0.5) * 0.25;
	float r = raggio * (0.45 + 0.55 * nasce) * (0.92 + 0.16 * s);
	float su = mix(giu - 0.45, 0.62 + 0.55 * mio, nasce) + 0.35 * smoothstep(0.55, 1.0, f) + 0.05 * sin(TIME * 3.0 + s * 40.0);
	// il foglio: si inarca, la coda sventola, e si torce un poco
	float v = UV.y;
	vec3 p = VERTEX * misura;
	float vento = sin(v * 4.2 - TIME * 9.0 + s * 50.0) * (0.02 + 0.075 * v) + 0.05 * (v - 0.4) * (v - 0.4) * 4.0 * (1.0 - nasce);
	float torce = (sin(TIME * 2.6 + s * 30.0) * 0.22 + (1.0 - nasce) * 1.6) * (v + 0.3);
	float dv = cos(v * 4.2 - TIME * 9.0 + s * 50.0) * 0.5;
	p.z += vento * misura;
	float ct = cos(torce), st = sin(torce);
	p = vec3(ct * p.x + st * p.z, p.y, -st * p.x + ct * p.z);
	vec3 n = normalize(vec3(st, dv * (0.2 + 0.8 * v), ct));
	// inclinato in dentro, col segno rivolto fuori
	float pende = 0.20 + 0.12 * sin(s * 20.0);
	float cp = cos(pende), sp = sin(pende);
	p = vec3(p.x, cp * p.y + sp * p.z, -sp * p.y + cp * p.z);
	n = vec3(n.x, cp * n.y + sp * n.z, -sp * n.y + cp * n.z);
	float ca = cos(a), sa = sin(a);
	VERTEX = vec3(ca * p.x + sa * (p.z + r), p.y + su, -sa * p.x + ca * (p.z + r));
	NORMAL = vec3(ca * n.x + sa * n.z, n.y, -sa * n.x + ca * n.z);
	v_luce = smoothstep(0.12, 0.34, f);
}

void fragment() {
	vec2 u = vec2((UV.x - 0.5) * 0.19, UV.y * 0.56) / 0.19;          // in larghezze di foglio: x -0,5…0,5, y 0…2,95
	float mio = v_seme * 91.0;
	float fibre = rum(vec2(u.x * 9.0, u.y * 46.0) + mio) * 0.6 + rum(u * 34.0 + mio) * 0.4;
	float bordo = min(0.5 - abs(u.x), min(u.y, 2.95 - u.y));
	// il fuoco: parte dal basso e risale, più un morso su un lato
	float brucia = smoothstep(0.52, 0.98, fase) * 1.35;
	float resta = (1.0 - UV.y) * 0.85 + (rum(u * 3.4 + mio) - 0.5) * 0.32 + (rum(u * 13.0 + mio) - 0.5) * 0.10 + 0.12 - brucia + step(brucia, 0.001);
	if (resta < 0.0 || bordo < 0.012 + 0.03 * rum(u * 8.0 + mio)) discard;
	vec3 carta = mix(vec3(0.62, 0.47, 0.22), vec3(0.86, 0.72, 0.42), fibre);
	carta *= 0.78 + 0.22 * smoothstep(0.0, 0.16, bordo);
	// la cornice rossa e il sigillo in fondo
	float cornice = smoothstep(0.018, 0.008, abs(bordo - 0.075)) * step(0.35, rum(u * 11.0 + mio) + 0.2);
	vec2 q = u - vec2(0.0, 2.48);
	float quadro = max(abs(q.x), abs(q.y));
	float sigillo = (1.0 - smoothstep(0.17, 0.185, quadro)) * (1.0 - smoothstep(0.03, 0.015, abs(abs(q.x) - abs(q.y) * 0.4 - 0.03)) * step(quadro, 0.13));
	vec3 col = mix(carta, vec3(0.55, 0.045, 0.03), clamp(cornice * 0.7 + sigillo * 0.88, 0.0, 1.0));
	// il segno: due ideogrammi inventati, quattro pennellate l'uno
	float segno = 0.0;
	for (int g = 0; g < 2; g++) {
		vec2 c = u - vec2(0.0, 0.62 + float(g) * 0.92);
		for (int i = 0; i < 4; i++) {
			float k = mio + float(g) * 17.0 + float(i) * 3.7;
			vec2 a = vec2(h21(vec2(k, 1.0)) - 0.5, h21(vec2(k, 2.0)) - 0.5);
			vec2 d = i < 2 ? vec2(0.55, 0.10) * (float(i) * 1.0 - 0.5) * 2.0 : vec2(0.12, 0.62);
			vec2 da = a * vec2(0.34, 0.52) - d * 0.5, ad = da + d + (vec2(h21(vec2(k, 3.0)), h21(vec2(k, 4.0))) - 0.5) * 0.24;
			segno = max(segno, tratto(c, clamp(da, vec2(-0.33), vec2(0.33)), clamp(ad, vec2(-0.33), vec2(0.36)), 0.072));
		}
	}
	segno *= 0.72 + 0.28 * smoothstep(0.25, 0.45, fibre);
	col = mix(col, vec3(0.03, 0.022, 0.02), segno * 0.92);
	// carbonizzato presso il fuoco, e il filo di brace
	float nero = 1.0 - smoothstep(0.05, 0.22, resta);
	nero *= step(0.001, brucia);
	col = mix(col, vec3(0.03, 0.02, 0.015), nero * 0.92);
	float filo = (1.0 - smoothstep(0.0, 0.055, resta)) * step(0.001, brucia);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	BACKLIGHT = carta * 0.35;
	vec3 acceso = mix(colore.rgb, vec3(1.0), 0.18);
	EMISSION = acceso * segno * v_luce * 2.6 * (1.0 - nero) + colore.rgb * carta * (0.16 + 0.34 * v_luce) * (1.0 - nero) + mix(vec3(1.0, 0.30, 0.05), colore.rgb, 0.35) * filo * 3.0;
}

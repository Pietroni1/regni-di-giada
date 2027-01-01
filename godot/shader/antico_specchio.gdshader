shader_type spatial;
// Lo specchio del Lago nello stile antico: prende il posto di specchio.gdshader (Antico.RIFATTI) coi suoi stessi parametri. L'acqua è quella di acqua_antica.gdshaderinc; qui c'è quello che ci si
// specchia: il cielo dipinto, le rive, le isole che galleggiano e l'anello di luna.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;
#define NUBI_ANTICHE

#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"
#include "res://shader/fondale.gdshaderinc"
#include "res://shader/acqua_antica.gdshaderinc"

uniform vec3 fondo : source_color = vec3(0.04, 0.34, 0.46);          // (del vestito di prima: qui il colore dell'acqua è suo)
uniform float intero = 1.0;
uniform sampler2D sagome : filter_linear, repeat_disable;
uniform vec4 isole[8];
uniform vec4 anello = vec4(0.0);
uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
global uniform float notte;
global uniform vec4 chi_gioca;

varying vec3 pm;

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float in_alto(vec2 p) {
	vec2 q = ((p - quote_origine) / quote_passo + 0.5) / quote_lato;
	vec2 dentro = step(vec2(0.0), q) * step(q, vec2(1.0));
	return mix(-99.0, textureLod(sagome, q, 0.0).r, dentro.x * dentro.y);
}

// Quello che si vede riflesso lungo `r` partendo da `p` (com'è in specchio.gdshader).
vec3 riflesso(vec3 p, vec3 r, mat4 vista, mat4 proiezione, float aspetto) {
	vec3 col = cielo(r);
	float t = 1.2, prima = 0.0, preso = 0.0;
	for (int k = 0; k < 30; k++) {
		vec3 q = p + r * t;
		if (q.y < in_alto(q.xz)) { preso = 1.0; break; }
		prima = t;
		t += t * 0.18 + 0.4;
	}
	if (preso > 0.5) for (int k = 0; k < 4; k++) {
		float m = 0.5 * (prima + t);
		vec3 q = p + r * m;
		if (q.y < in_alto(q.xz)) t = m; else prima = m;
	}
	for (int k = 0; k < 8; k++) {
		if (isole[k].w <= 0.0) continue;
		vec3 o = (p - isole[k].xyz) * vec3(1.0, 0.62, 1.0), d = r * vec3(1.0, 0.62, 1.0);
		float a = dot(d, d), b = dot(o, d), e = b * b - a * (dot(o, o) - isole[k].w * isole[k].w);
		if (e <= 0.0) continue;
		float ti = (-b - sqrt(e)) / a;
		if (ti > 0.0 && (preso < 0.5 || ti < t)) { t = ti + sqrt(e) / a * 0.35; preso = 1.0; }
	}
	if (anello.w > 0.0 && abs(r.z) > 0.001) for (int k = -1; k <= 1; k++) {
		float ti = (anello.z + float(k) * 0.8 - p.z) / r.z;
		if (ti <= 0.0 || (preso > 0.5 && ti > t)) continue;
		vec2 q = p.xy + r.xy * ti - anello.xy;
		if (q.y > 0.0 && abs(length(q) - anello.w) < 1.25) { t = ti; preso = 1.0; }
	}
	if (preso < 0.5) return col;
	vec4 c = proiezione * (vista * vec4(p + r * t, 1.0));
	vec2 uv = c.xy / c.w * 0.5 + 0.5;
	float si = step(0.01, c.w) * smoothstep(0.0, 0.05, uv.x) * smoothstep(1.0, 0.95, uv.x) * smoothstep(0.0, 0.10, uv.y) * smoothstep(1.0, 0.97, uv.y);
	if (chi_gioca.w > 0.0) {                  // davanti a quel punto c'è chi gioca: sarebbe lui, non quello che sta dietro
		vec4 g = proiezione * (vista * vec4(chi_gioca.xyz, 1.0));
		si *= smoothstep(0.7, 1.3, length((uv - (g.xy / g.w * 0.5 + 0.5)) * vec2(aspetto, 0.55)) * g.w * 0.62);
	}
	vec3 sagoma = mix(basso, alto, 0.4) * 0.16 + foschia * 0.06;
	return mix(sagoma, textureLod(schermo, clamp(uv, vec2(0.001), vec2(0.999)), 0.0).rgb, si);
}

void fragment() {
	float dist = length(VERTEX), t = TIME * 0.6, tt = floor(TIME * 8.0) / 8.0;
	vec2 l = quadretto(pm, dist);
	vec3 qui = vec3(l.x + quote_origine.x, pm.y, l.y + quote_origine.y);
	float folata = folate(l, t);
	vec3 n = pelo_acqua(qui.xz, t, 0.016 + 0.050 * folata, 1.0 - smoothstep(18.0, 70.0, dist));
	vec3 v = normalize(CAMERA_POSITION_WORLD - qui);
	float taglio = 1.0 - clamp(v.y, 0.0, 1.0);                          // dal piano fermo, non dall'onda: sennò il chiarore cambiava a ogni quadretto
	vec3 r = reflect(-v, n);
	r = normalize(vec3(r.x, max(r.y, 0.003), r.z));
	float f;
	vec3 su;
	if (intero > 0.5) {
		f = 0.08 + 0.86 * pow(taglio, 2.2);
		su = riflesso(qui, r, VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y);
	} else {
		f = 0.05 + 0.85 * pow(taglio, 3.0);
		su = mix(basso, alto, smoothstep(-0.02, 0.2, r.y)) * 0.8 + stelle_riflesse(r, TIME) * stelle * notte * 1.6;
	}
	su = increspa(su, l, folata, tt, dist);
	float sotto = max(0.0, fondale(qui));
	float schiuma = sotto < 0.55 && dist < 95.0 ? bava(l, pm.y, sotto, tt) * (1.0 - smoothstep(55.0, 95.0, dist)) : 0.0;
	float densa = mix(0.30, 0.93, smoothstep(0.02, 0.42, sotto + (macchie(l * 1.3) - 0.5) * 0.10));          // a riva si vede il fondo, a chiazze
	ALBEDO = mix(torba(l), colore_bava(notte), schiuma);
	EMISSION = su * f * 0.92 * (1.0 - 0.75 * schiuma) + piove(l, TIME, dist);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = clamp(max(mix(densa, 0.985, f), schiuma * 0.85), 0.0, 1.0) * step(0.004, sotto);
}

shader_type spatial;
// Lo specchio del Lago del Cielo Capovolto: acqua bassa e ferma. Riflette il cielo vero (la stessa funzione che dipinge la volta: luna, stelle, aurora, nubi,
// monti) e quello che gli sta sotto: rive, alberi, scogli, la sala, le isole sospese. Guardando in giù si vede il fondo, a riva sfuma e fa un filo di schiuma.
// Per sapere che cosa c'è davanti a un raggio riflesso non si usa la profondità della scena (dove manca vale zero) ma `sagome`, una mappa di quanto è alto
// ogni punto (lago.gd); il colore si prende dall'immagine già disegnata, e quando quel punto è fuori dallo schermo resta la sua sagoma scura.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"
#include "res://shader/fondale.gdshaderinc"

uniform vec3 fondo : source_color = vec3(0.04, 0.34, 0.46);
uniform float intero = 1.0;                 // 0 = solo i colori del cielo e qualche stella (qualità bassa)
uniform sampler2D sagome : filter_linear, repeat_disable;             // stessa griglia delle altezze
uniform vec4 isole[8];                      // le isole sospese: centro e raggio (0 = nessuna)
uniform vec4 anello = vec4(0.0);            // l'anello di luna (arrivi.gd): centro a pelo d'acqua e raggio. Sta nel piano x-y: con la sua immagine si chiude
uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
global uniform float notte;
global uniform vec4 chi_gioca;

varying vec3 pm;

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float in_alto(vec2 p) {
	vec2 q = ((p - quote_origine) / quote_passo + 0.5) / quote_lato;
	vec2 dentro = step(vec2(0.0), q) * step(q, vec2(1.0));
	return mix(-99.0, textureLod(sagome, q, 0.0).r, dentro.x * dentro.y);
}

// Quello che si vede riflesso lungo `r` partendo da `p`.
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
		// larghe come il raggio, alte il doppio, con la punta in giù: un uovo basta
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
	vec3 sagoma = mix(basso, alto, 0.4) * 0.22 + foschia * 0.10;
	return mix(sagoma, textureLod(schermo, clamp(uv, vec2(0.001), vec2(0.999)), 0.0).rgb, si);
}

void fragment() {
	// quasi ferma: le stesse onde dei laghi, molto più basse e lente
	vec3 n = pelo_acqua(pm.xz, TIME * 0.6, 0.032, 1.0 - smoothstep(25.0, 90.0, length(VERTEX)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - pm);
	float di_taglio = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	vec3 r = reflect(-v, n);
	r = normalize(vec3(r.x, max(r.y, 0.003), r.z));
	float f;
	vec3 su;
	if (intero > 0.5) {
		f = 0.12 + 0.88 * pow(di_taglio, 1.7);
		su = riflesso(pm, r, VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y);
	} else {
		f = 0.06 + 0.94 * pow(di_taglio, 3.0);
		su = mix(basso, alto, smoothstep(-0.02, 0.2, r.y)) * 0.92 + stelle_riflesse(r, TIME) * stelle * notte * 2.2;
	}
	// quanta acqua c'è sotto: a riva e attorno alle isole sfuma, con un filo di schiuma
	float sotto = max(0.0, fondale(pm));
	float riva = smoothstep(0.0, 0.14, sotto);
	float schiuma = schiuma_riva(pm.xz, sotto * 1.8, TIME) * (1.0 - smoothstep(40.0, 130.0, length(VERTEX)));
	ALBEDO = mix(fondo, vec3(0.9, 0.96, 1.0), schiuma * 0.6) * (1.0 - f * 0.85);
	EMISSION = su * f * mix(0.85, 0.94, intero);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(0.6, 0.98, f) * riva + schiuma * 0.35, 0.0, 1.0);
}

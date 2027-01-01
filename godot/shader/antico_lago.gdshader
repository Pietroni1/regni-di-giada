shader_type spatial;
// I laghi dei tre regni nello stile antico: prende il posto di acqua.gdshader (Antico.RIFATTI) coi suoi stessi parametri, e in più il cielo intero (Tenebra.copia_cielo). L'acqua è quella di
// acqua_antica.gdshaderinc, la stessa del Lago; ci si specchiano il cielo dipinto e, nera, la riva di là con la sua fila d'alberi. (Prima erano maglie celesti tutte uguali: il fondo di una piscina.)
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;
#define NUBI_ANTICHE

#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"
#include "res://shader/fondale.gdshaderinc"
#include "res://shader/acqua_antica.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.10, 0.33, 0.42);          // (del vestito di prima: qui il colore dell'acqua è suo)
uniform float intero = 1.0;                                           // 0 sui computer deboli: un cielo a due tinte
global uniform float notte;

varying vec3 pm;

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

// quanto è alta la riva in un punto, con quello che ci cresce sopra
float in_alto(vec2 p) {
	vec2 q = ((p - quote_origine) / quote_passo + 0.5) / quote_lato;
	vec2 dentro = step(vec2(0.0), q) * step(q, vec2(1.0));
	float h = textureLod(altezze, q, 0.0).r;
	return mix(-99.0, h + smoothstep(0.5, 1.6, h) * (0.4 + 5.5 * pow(macchie(p * 0.19 + 3.0), 2.0)), dentro.x * dentro.y);
}

vec3 riflesso(vec3 p, vec3 r) {
	float t = 1.5;
	for (int k = 0; k < 16; k++) {
		vec3 q = p + r * t;
		if (q.y < in_alto(q.xz)) return mix(basso, alto, 0.4) * mix(0.14, 0.34, smoothstep(20.0, 160.0, t)) + foschia * 0.06;          // la riva: nera da vicino, velata dall'aria in fondo
		t += t * 0.30 + 0.6;
	}
	return cielo(r);
}

void fragment() {
	float dist = length(VERTEX), t = TIME * 0.6, tt = floor(TIME * 8.0) / 8.0;
	vec2 l = quadretto(pm, dist);
	vec3 qui = vec3(l.x + quote_origine.x, pm.y, l.y + quote_origine.y);
	float folata = folate(l, t);
	vec3 n = pelo_acqua(qui.xz, t, 0.022 + 0.055 * folata, 1.0 - smoothstep(18.0, 70.0, dist));
	vec3 v = normalize(CAMERA_POSITION_WORLD - qui);
	float taglio = 1.0 - clamp(v.y, 0.0, 1.0);
	vec3 r = reflect(-v, n);
	r = normalize(vec3(r.x, max(r.y, 0.003), r.z));
	float f = 0.07 + 0.80 * pow(taglio, 2.3);
	vec3 su = intero > 0.5 ? riflesso(qui, r) : mix(basso, alto, smoothstep(-0.02, 0.2, r.y)) * 0.8 + stelle_riflesse(r, TIME) * stelle * notte * 1.6;
	su = increspa(su, l, folata, tt, dist);
	float sotto = max(0.0, fondale(qui));
	float schiuma = sotto < 0.55 && dist < 95.0 ? bava(l, pm.y, sotto, tt) * (1.0 - smoothstep(55.0, 95.0, dist)) : 0.0;
	float densa = mix(0.24, 0.95, smoothstep(0.02, 0.75, sotto + (macchie(l * 1.3) - 0.5) * 0.18));          // a riva si vede il fondo, a chiazze
	ALBEDO = mix(torba(l), colore_bava(notte), schiuma);
	EMISSION = su * f * 0.92 * (1.0 - 0.75 * schiuma) + piove(l, TIME, dist);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = clamp(max(mix(densa, 0.985, f), schiuma * 0.85), 0.0, 1.0) * step(0.008, sotto);
}

shader_type spatial;
// La vipera di Madre delle Serpi (anime.gd; la forma: tools/effetti/anime.py). Nasce diritta lungo -z e qui striscia: l'onda sta ferma nel mondo ed è lei che ci passa dentro,
// come fanno le serpi vere. `percorso`: i metri che ha fatto; la parte di corpo che non è ancora uscita da dove è nata non si vede. `fase` 0-1: si disfa.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.26, 0.46, 0.12);
uniform vec3 ventre : source_color = vec3(0.86, 0.90, 0.42);
uniform vec3 acceso : source_color = vec3(0.66, 1.0, 0.16);
uniform float lunga = 2.4;
uniform float grossa = 1.35;
uniform float percorso = 0.0;
uniform float curva = 0.0;          // 1 / raggio della curva che sta facendo (0 = va diritta)
uniform float alza = 0.20;          // quanto tiene su la testa
uniform float tesa = 0.0;           // 1: si distende nel balzo
uniform float fase = 0.0;
varying float dietro;
varying vec3 pm;

void vertex() {
	const float K = 5.4;
	float m = max(-VERTEX.z, 0.0) * lunga, s = percorso - m;
	float a = (0.030 + 0.15 * smoothstep(0.0, 0.40, m)) * (1.0 - 0.85 * tesa);
	float gira = curva * m;
	vec2 base = abs(curva) > 0.001 ? vec2((1.0 - cos(gira)) / curva, -sin(gira) / curva) : vec2(0.0, -m);
	vec2 av = vec2(-sin(gira), cos(gira));                          // verso la testa, lungo la strada
	vec2 di_lato = vec2(av.y, -av.x);
	float t = a * K * cos(s * K);
	base += di_lato * a * sin(s * K);
	av = normalize(av + di_lato * t);
	di_lato = vec2(av.y, -av.x);
	vec3 v = VERTEX * lunga * vec3(grossa, grossa, VERTEX.z > 0.0 ? grossa : 1.0);
	float su = alza * exp(-pow(m / 0.36, 2.0)) + 0.045 * grossa;
	VERTEX = vec3(base.x + di_lato.x * v.x + av.x * max(v.z, 0.0), su + v.y, base.y + di_lato.y * v.x + av.y * max(v.z, 0.0));
	NORMAL = normalize(vec3(di_lato.x * NORMAL.x + av.x * NORMAL.z, NORMAL.y, di_lato.y * NORMAL.x + av.y * NORMAL.z));
	dietro = m;
	pm = v;
}

float scaglia(vec2 q) {
	for (int k = 0; k < 2; k++) {
		float riga = floor(q.y) - float(k), x = fract(q.x + 0.5 * mod(riga, 2.0)) - 0.5, d = length(vec2(x * 1.05, (q.y - riga) * 0.62));
		if (k == 1 || d < 0.62) return clamp(d / 0.62, 0.0, 1.0);
	}
	return 1.0;
}

void fragment() {
	float n = rum3(pm * 17.0) * 0.7 + rum3(pm * 41.0) * 0.3, muore = fase * 1.1;
	if (dietro > percorso || n < muore) discard;
	vec3 N = normalize(NORMAL);
	float su = 0.5 + 0.5 * dot(N, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float orlo = pow(1.0 - clamp(abs(dot(N, normalize(VIEW))), 0.0, 1.0), 2.6);
	float lato = (fract(UV.x + 0.5) - 0.5) * 2.0, giro = abs(lato);          // 0 sul dorso, ±1 sotto
	float corpo = step(0.0, UV.y);
	// il disegno della vipera: un fulmine scuro lungo la schiena, coi bordi chiari, e una fila di macchie sui fianchi
	float denti = abs(fract(UV.y * lunga * 2.3) * 2.0 - 1.0) * 2.0 - 1.0;
	float fuori = abs(lato - 0.17 * denti);
	float fulmine = 1.0 - smoothstep(0.13, 0.17, fuori), filo = smoothstep(0.13, 0.17, fuori) * (1.0 - smoothstep(0.19, 0.24, fuori));
	float macchia = 1.0 - smoothstep(0.10, 0.15, length(vec2(giro - 0.56, (fract(UV.y * lunga * 4.6) - 0.5) * 0.42)));
	vec3 base = mix(colore, ventre, smoothstep(0.62, 0.92, giro));
	base = mix(base, colore * 0.07, max(fulmine, macchia * 0.85) * corpo);
	base = mix(base, mix(acceso, ventre, 0.5) * 1.1, filo * corpo);
	float sc = scaglia(vec2(UV.x * 20.0, UV.y * lunga * 26.0)) * corpo;
	vec3 c = base * (0.30 + 0.85 * su) * mix(1.0, 0.55, smoothstep(0.62, 0.98, sc)) * COLOR.r;
	c += acceso * orlo * 0.20 + base * (1.0 - sc) * su * 0.14;
	c = mix(c, vec3(1.0, 0.16, 0.22), step(0.5, COLOR.b));                   // la lingua
	c = mix(c, acceso * 2.4, step(COLOR.g, 0.5));                            // gli occhi
	c += acceso * 2.0 * (1.0 - smoothstep(muore, muore + 0.10, n)) * step(0.001, fase);
	ALBEDO = c;
}

shader_type spatial;
// I tamburi e i gong dell'Arena (tools/effetti/arena.py): legno laccato di rosso, borchie e anelli d'oro (G = 0) e un terzo materiale (A = 0), che è la
// pelle dei tamburi, col loto dipinto e consumato dai colpi, o il bronzo battuto dei gong. Il disegno è fatto coi metri del pezzo.
render_mode diffuse_burley;
#include "res://shader/pietra_loto.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 lacca : source_color = vec3(0.40, 0.045, 0.040);
uniform vec3 oro : source_color = vec3(0.86, 0.62, 0.26);
uniform vec3 pelle : source_color = vec3(0.66, 0.55, 0.42);
uniform vec3 bronzo : source_color = vec3(0.62, 0.42, 0.20);
uniform float gong = 0.0;                 // 1 = il terzo materiale è bronzo
uniform float alto = 2.05;                // a che altezza sta il mezzo del disco
uniform vec4 lume = vec4(0.0);            // la lanterna di pietra lì accanto: dove sta (metri del pezzo) e fin dove arriva. Luce vera non ne ha, e di notte chi arrivava vedeva un gong nero
uniform vec3 lume_colore : source_color = vec3(1.0, 0.72, 0.46);
global uniform float notte;
global uniform float bagnato;

varying vec3 pl;
varying vec3 nl;
varying vec3 mondo;

void vertex() { pl = VERTEX; nl = NORMAL; mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec3 n = normalize(nl);
	Pietra q = pietra_tre_lati(pl.yzx * vec3(1.0, 0.30, 1.0), n.yzx, 1.7);               // stirata: diventa la vena del legno
	float pixel = length(VERTEX) * 1.7 / VIEWPORT_SIZE.y;
	float pieghe = COLOR.r, spigolo = COLOR.b;
	// la lacca: lucida, scura nelle pieghe, saltata sugli spigoli fino al legno
	vec3 c = lacca * clamp(1.0 + q.tono * 1.5, 0.4, 1.7);
	float saltata = smoothstep(0.62, 0.90, spigolo + q.tono * 0.9);
	c = mix(c, vec3(0.30, 0.19, 0.12) * (1.0 + q.tono), saltata * 0.8);
	float met = 0.0, ruv = mix(0.34, 0.80, saltata);
	// il terzo materiale
	float terzo = 1.0 - COLOR.a;
	vec2 d = pl.xy - vec2(0.0, alto);
	float r = length(d), a = atan(d.x, d.y);
	if (terzo > 0.01) {
		vec3 ct;
		float mt = 0.0, rt = 0.72;
		if (gong > 0.5) {
			// battuto a martello: cerchi irregolari di ammaccature, lucido in mezzo dove lo colpiscono
			float battuto = sin(r * 62.0 + sin(a * 9.0) * 0.8) * 0.5 + 0.5;
			float patina = smoothstep(-0.02, 0.16, q.tono + 0.22 * smoothstep(0.75, 0.35, pieghe) + 0.10 * smoothstep(0.4, 1.0, r));
			ct = mix(bronzo * (0.80 + 0.30 * battuto), vec3(0.13, 0.27, 0.23), patina * 0.62);
			ct = mix(ct, bronzo * 1.45, smoothstep(0.30, 0.12, r) * 0.6);
			mt = 0.78 * (1.0 - patina * 0.8); rt = mix(0.34, 0.74, patina);
		} else {
			// la pelle: chiara, macchiata dagli anni, più scura dove battono; il loto dipinto di rosso e d'oro
			float usura = smoothstep(0.05, 0.42, r + q.tono * 0.5);
			ct = pelle * clamp(1.0 + q.tono * 0.9, 0.5, 1.4) * mix(0.72, 1.0, usura) * mix(1.0, 0.70, smoothstep(0.72, 0.90, r));
			float g = 0.7853982;
			float dipinto = 0.0, filo = 0.0;
			for (int i = 0; i < 2; i++) {
				float as = mod(a + g * (0.5 + 0.5 * float(i)), g) - g * 0.5;
				float t = (r * cos(as) - 0.10) / (i == 0 ? 0.50 : 0.62);
				float w = 0.170 * sagoma(t) * step(0.0, t) * step(t, 1.0) - abs(r * sin(as));
				float dentro = smoothstep(-pixel, pixel, w) * (1.0 - dipinto);
				dipinto = max(dipinto, dentro);
				filo = max(filo * (1.0 - dentro), dentro * (1.0 - smoothstep(0.022, 0.022 + pixel, w)));
			}
			float anello = smoothstep(0.024 + pixel, 0.024, abs(r - 0.775));
			float vernice = smoothstep(-0.13, 0.03, q.tono + 0.16 * (usura - 0.5));
			ct = mix(ct, lacca * 1.25, dipinto * vernice * 0.88);
			ct = mix(ct, oro * 0.85, max(filo, anello) * vernice * 0.9);
			ct = mix(ct, oro * 0.75, smoothstep(0.105, 0.095, r) * vernice * 0.8);
		}
		c = mix(c, ct, terzo); met = mix(met, mt, terzo); ruv = mix(ruv, rt, terzo);
	}
	float al = 1.0 - COLOR.g;
	c = mix(c, oro * clamp(0.80 + q.tono + 0.3 * spigolo, 0.4, 1.3), al);
	met = mix(met, 0.75, al); ruv = mix(ruv, 0.36, al);
	c *= mix(vec3(0.24, 0.20, 0.26), vec3(1.0), smoothstep(0.08, 0.80, pieghe));
	ALBEDO = clamp(c, 0.0, 1.0) * (1.0 - 0.15 * bagnato);
	METALLIC = met;
	ROUGHNESS = ruv * (1.0 - 0.35 * bagnato);
	SPECULAR = 0.35;
	vec3 nn = normalize(mat3(MODEL_MATRIX) * piega(n, q.pende.zxy, 0.35 * (1.0 - al)));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	float orlo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.34, 0.30, 0.80) * orlo * notte * 0.07 
		+ oro_vivo(mix(c, oro, al), nn, normalize(CAMERA_POSITION_WORLD - mondo), notte) * max(al, met * (1.0 - al)) * mix(0.35, 1.0, pieghe);
	if (lume.w > 0.0 && notte > 0.01) {
		vec3 v = lume.xyz - pl;
		float d = length(v);
		vec3 verso = mat3(MODEL_MATRIX) * (v / d);
		vec3 h = normalize(verso + normalize(CAMERA_POSITION_WORLD - mondo));
		float arriva = pow(clamp(1.0 - d / lume.w, 0.0, 1.0), 1.5) * notte * mix(0.35, 1.0, pieghe);
		// (il bronzo più che prenderla la riflette: rischiarato tutto uguale sembrava un disco dipinto d'arancio)
		EMISSION += lume_colore * arriva * (ALBEDO * (0.12 + 0.88 * clamp(dot(nn, verso), 0.0, 1.0)) * mix(1.9, 0.55, met) + mix(vec3(0.10), ALBEDO * 1.7, met) * pow(clamp(dot(nn, h), 0.0, 1.0), mix(40.0, 7.0, ruv)));
	}
}

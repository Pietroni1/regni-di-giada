shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
// Il tempo che fa nello stile antico: pioggia, neve, cenere, sabbia e petali, uno shader per tutti (`genere`). Niente sistema di particelle: ogni goccia ha un posto suo nel
// mondo, in una scatola che si ripete e segue la visuale, e scorre col vento (`scorso`, che somma tempo_antico.gd: se cambia il vento non fa salti). Così c'è pioggia anche
// davanti a chi corre a cavallo, e non la si vede nascere.
// Una goccia è una **cosa vera lunga quanto fa in un fotogramma**: due capi nello spazio, e la prospettiva la accorcia da sé quando viene verso chi guarda. Prima la striscia
// restava lunga comunque, girata a caso: la tempesta di sabbia era una pioggia di stecchini.
uniform int genere = 0;                  // 0 pioggia · 1 neve · 2 cenere · 3 sabbia · 4 petali
uniform vec3 scorso = vec3(0.0);         // quanta strada ha fatto il vento (metri)
uniform vec3 verso = vec3(0.0, -27.0, 0.0);      // adesso, metri al secondo
uniform vec3 scatola = vec3(30.0, 18.0, 30.0);
uniform float folata = 0.0;              // quanto il vento è a raffiche: cortine più fitte e più rade che passano
#include "tempo_antico.gdshaderinc"

varying flat vec4 caso;
varying flat float velo;                 // quanto si vede
varying flat float scelta;
varying float luce;
varying flat float tira;                 // quante volte è più lunga che larga: un fiocco tirato dal vento è uno sbaffo, non un fiocco stirato

float onda(vec2 p) {          // un rumore largo, per le cortine
	return 0.5 + 0.25 * (sin(p.x + 1.7 * sin(p.y * 0.7)) + sin(p.y * 1.3 + 1.1 * sin(p.x * 0.9 + 2.0)));
}

void vertex() {
	vec4 c = caso4(uint(INSTANCE_ID) * 2u), d = caso4(uint(INSTANCE_ID) * 2u + 1u);
	vec3 occhio = INV_VIEW_MATRIX[3].xyz, avanti = -INV_VIEW_MATRIX[2].xyz;
	// due su cinque stanno in una scatola grande la metà: vicino servono fitte, lontano bastano rade
	vec3 L = scatola * (d.x < 0.4 ? 0.5 : 1.0);
	vec3 mezzo = occhio + vec3(avanti.x, avanti.y * 0.5, avanti.z) * L.x * 0.36;
	float k = (14.0 + floor(d.y * 5.0)) / 16.0;          // ognuna un po' più svelta o più lenta (a sedicesimi: il giro si richiude)
	vec3 p = c.xyz * L + scorso * k;
	vec3 v = verso * k;
	float t = TIME;
	if (genere == 1 || genere == 2) {          // neve e cenere dondolano
		float w = (genere == 1 ? 1.5 : 0.9) * (0.6 + 0.8 * d.z), a = (genere == 1 ? 0.22 : 0.38);
		p += vec3(sin(t * w + d.w * 6.28), 0.35 * sin(t * w * 1.7 + c.w * 6.28), cos(t * w * 0.8 + c.w * 6.28)) * a;
	}
	p = mod(p - mezzo + L * 0.5, L) - L * 0.5;
	vec3 orlo = abs(p) / (L * 0.5);
	velo = smoothstep(1.0, 0.86, max(orlo.x, max(orlo.y, orlo.z)));
	p += mezzo;
	vec3 da = p - occhio;
	float lungi = length(da), fondo = max(dot(da, avanti), 0.01);
	vec3 V = da / max(lungi, 0.001);
	float punto = 2.0 * fondo / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);          // quanto è grande un punto dello schermo, lì dov'è (la matrice ha la y rovesciata: senza abs veniva negativo)
	velo *= genere == 1 ? smoothstep(1.2, 4.5, lungi) : smoothstep(0.7, 2.4, lungi);
	float cortina = onda(p.xz * 0.16 - scorso.xz * 0.02 + vec2(t * 0.35, t * 0.11));
	velo *= mix(1.0, 0.25 + 1.5 * cortina * cortina, folata);
	luce = 1.0;
	tira = 1.0;
	scelta = d.w;
	caso = c;
	vec2 q = UV - 0.5;
	vec3 posto;
	if (genere == 4) {          // un petalo gira su sé stesso e si vede di piatto e di taglio
		float a1 = t * (0.9 + 1.9 * d.z) * (d.w < 0.5 ? 1.0 : -1.0) + c.w * 6.28, a2 = t * (0.6 + 1.3 * c.w) + d.z * 6.28;
		vec3 e1 = vec3(cos(a1), 0.0, sin(a1)), n = normalize(vec3(-sin(a1) * sin(a2), cos(a2), cos(a1) * sin(a2))), e2 = cross(n, e1);
		float g = 0.075 + 0.055 * d.z;
		posto = p + (e1 * q.x + e2 * q.y) * max(g, punto * 2.0);
		luce = 0.50 + 0.62 * abs(n.y) + 0.25 * smoothstep(0.2, 0.9, dot(n, V));
	} else {
		float grano = genere == 0 ? 0.0075 : genere == 1 ? 0.018 + 0.022 * d.z * d.z : genere == 2 ? 0.026 + 0.034 * d.z * d.z : 0.0065 + 0.006 * d.z;
		float posa = genere == 0 ? 0.020 + 0.012 * d.z : genere == 3 ? 0.009 + 0.010 * d.z : 0.013;          // secondi di moto che si vedono in una volta
		float va = length(v);
		vec3 A = v / max(va, 0.001);
		vec3 su = A - V * dot(A, V);
		float s = length(su);
		su = s > 0.02 ? su / s : normalize(cross(V, vec3(1.0, 0.0, 0.0)));
		vec3 lato = cross(su, V);
		float w = max(grano, punto * 2.1);          // (sotto i due punti una riga di traverso si rompe in trattini)
		velo *= mix(1.0, grano / w, genere == 0 || genere == 3 ? 0.80 : 0.55);          // più sottile di un punto non si può: allora si vede meno, sennò in fondo frigge
		float gira = genere == 2 ? 0.30 + 0.70 * abs(cos(t * (1.1 + 2.0 * d.z) + c.w * 6.28)) : 1.0;          // la falda di cenere si volta
		posto = p + A * q.y * va * posa + su * q.y * w + lato * q.x * w * gira;
		tira = 1.0 + va * posa * s / w;
	}
	COLOR = vec4(lume(p), 1.0);
	VERTEX = (VIEW_MATRIX * vec4(posto, 1.0)).xyz;
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	vec3 col;
	float a;
	if (genere == 0) {
		a = smoothstep(-1.0, 0.55, -u.y) * smoothstep(1.0, 0.86, -u.y) * (1.0 - u.x * u.x);          // il capo che cade è il più chiaro
		col = aria * (1.55 + 1.5 * notte) + vec3(0.030, 0.032, 0.036);
		a *= 0.56;
	} else if (genere == 3) {
		a = (1.0 - u.y * u.y) * (1.0 - u.x * u.x);
		col = aria * mix(0.40, 1.65, step(0.45, scelta)) + vec3(0.016, 0.008, 0.003);          // granelli in luce e granelli in ombra
		a *= 0.62;
	} else if (genere == 4) {
		// un petalo di ciliegio: a goccia, con la tacca in cima, l'unghia scura alla base e una piega
		float largo = 0.78 * sqrt(max(0.0, 1.0 - u.y * u.y)) * (0.72 + 0.28 * u.y);
		float tacca = smoothstep(0.02, 0.10, abs(u.x) + (0.80 - u.y) * 0.9);
		a = smoothstep(0.0, 0.10, largo - abs(u.x)) * tacca;
		vec3 t1 = mix(vec3(0.400, 0.050, 0.050), vec3(0.520, 0.190, 0.105), smoothstep(0.35, 0.95, scelta));          // ciliegia cupa, qualcuno già ruggine
		col = t1 * mix(0.45, 1.15, smoothstep(-0.9, 0.5, u.y)) * (0.86 + 0.22 * smoothstep(0.10, 0.0, abs(u.x - 0.10 * u.y)));
		col *= luce * (aria * 2.4 + vec3(0.16));
	} else {
		// un fiocco o una falda: l'orlo è strappato, non un pallino sfocato
		float an = atan(u.y, u.x), r = length(u);
		float orlo = mix(0.74 + 0.16 * sin(an * 3.0 + caso.x * 6.28) + 0.10 * sin(an * 5.0 + caso.y * 6.28), 1.0, smoothstep(1.4, 2.6, tira));
		a = smoothstep(orlo, orlo - mix(0.22, 0.75, smoothstep(1.4, 2.6, tira)), r);
		if (genere == 1) col = mix(aria * 1.9 + vec3(0.050, 0.054, 0.060), aria * 1.2, smoothstep(-0.5, 0.9, u.y) * 0.6);
		else {
			col = mix(aria * 0.30, aria * (1.5 + notte), step(0.55, scelta)) + vec3(0.006);          // cenere nera e cenere grigia
			float brace = step(0.955, caso.w) * (0.45 + 0.55 * sin(TIME * (3.0 + 4.0 * caso.x) + caso.y * 6.28));
			col = mix(col, vec3(1.0, 0.26, 0.05) * (0.35 + 0.65 * notte), max(brace, 0.0) * smoothstep(orlo, 0.1, r));
		}
		a *= 0.92;
	}
	ALBEDO = (col + COLOR.rgb * (genere == 4 ? vec3(0.5, 0.2, 0.2) : vec3(1.0))) * (1.0 + 2.6 * lampo);
	ALPHA = clamp(a * velo, 0.0, 1.0);
}

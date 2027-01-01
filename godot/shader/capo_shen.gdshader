shader_type spatial;
// Shen, il Custode Insonne (tools/effetti/capo_shen.py): tessere di giada cucite col filo d'oro, seta viola tessuta d'occhi, legno laccato, oro, e cera che lascia passare
// la luce delle fiammelle. Dentro non c'è nessuno: fumo d'incenso viola e, lontane, mille candele. Le lanterne (`parte` 9, la carta accesa) prendono la tinta da `veste`.
render_mode diffuse_burley;

#include "res://shader/cotto_comune.gdshaderinc"

uniform vec3 giada : source_color = vec3(0.15, 0.32, 0.245);
uniform vec3 seta : source_color = vec3(0.25, 0.10, 0.34);
uniform vec3 lacca : source_color = vec3(0.17, 0.115, 0.15);
uniform vec3 cera : source_color = vec3(0.70, 0.58, 0.42);
uniform vec3 fiamma : source_color = vec3(1.0, 0.66, 0.26);

// dove bruciano le fiammelle, nella posa ferma: otto in testa e quattro sul giogo (le altre quattro sono allo specchio). Sono i numeri di `punte()` in capo_shen.py.
const vec3 IN_TESTA[8] = vec3[8](vec3(0.000, 2.678, -0.030), vec3(0.087, 2.583, -0.010), vec3(-0.079, 2.548, 0.004), vec3(0.053, 2.603, -0.100), vec3(-0.060, 2.523, -0.088), vec3(0.010, 2.498, 0.046), vec3(0.115, 2.488, -0.066), vec3(-0.117, 2.473, -0.042));
const vec3 SUL_GIOGO[4] = vec3[4](vec3(0.300, 2.252, -0.200), vec3(0.380, 2.191, -0.200), vec3(0.590, 2.307, -0.200), vec3(0.815, 2.187, -0.200));

// Su quale tessera cade questo punto: dove dentro di lei (0…1), quale è, e i suoi lati in metri. `liscia` = 1 dove la giada è una lastra sola.
vec2 tessera(int parte, vec3 p, out vec2 quale, out vec2 lati, out float liscia) {
	const float GIRO = 0.1591549;
	vec2 u;
	lati = vec2(0.066, 0.078);
	liscia = 0.0;
	if (parte == 0) { u = vec2(atan(p.x, p.z + 0.022) * GIRO * 26.0 + 0.5, (1.988 - p.y) / 0.078); }
	else if (parte == 2) {
		vec2 g = vec2(abs(p.x) - 0.150, p.z + 0.047);
		u = vec2(atan(g.x, g.y) * GIRO * 11.0, (1.25 - p.y) / 0.074); lati = vec2(0.060, 0.074);
		liscia = step(0.138, length(g));                                    // le lastre sui fianchi
	}
	else if (parte == 3) { u = vec2(p.x / 0.064 + 0.5, (1.335 - p.y) / 0.076); lati = vec2(0.064, 0.076); }
	else if (parte == 4) { u = vec2(atan(p.z + 0.090, p.y - 1.892) * GIRO * 8.0, (abs(p.x) - 0.560) / 0.074); lati = vec2(0.064, 0.074); }
	else if (parte == 6) {
		if (p.y > 1.9 && abs(p.x) < 0.3) { u = vec2(atan(p.x, p.z + 0.036) * GIRO * 10.0, (2.13 - p.y) / 0.044); lati = vec2(0.049, 0.044); }
		else { u = vec2(atan(p.x, p.z + 0.016) * GIRO * 17.0, (1.60 - p.y) / 0.072); lati = vec2(0.060, 0.072); liscia = step(0.5, abs(p.x)); }
	}
	else if (parte == 7) {
		if (p.y < 0.150) { u = vec2((abs(p.x) - 0.148) / 0.052 + 0.5, (p.z + 0.1) / 0.058); lati = vec2(0.052, 0.058); }
		else { u = vec2(atan(abs(p.x) - 0.148, p.z + 0.075) * GIRO * 9.0, (0.70 - p.y) / 0.074); lati = vec2(0.060, 0.074); }
		liscia = step(distance(vec3(abs(p.x), p.yz), vec3(0.148, 0.719, 0.019)), 0.112);          // il ginocchio
	}
	else { u = vec2(0.5); liscia = 1.0; }                                  // la maschera e le lastre delle spalle
	u.x += 0.5 * mod(floor(u.y), 2.0);                                     // sfalsate, come le lamelle di un'armatura
	quale = floor(u);
	return u - quale;
}

// La seta distesa sul piano, in metri: per il disegno tessuto.
vec2 distesa(int parte, vec3 p) {
	if (parte == 0) return vec2(atan(p.x, p.z + 0.022) * 0.28, p.y);
	if (parte == 1) return vec2(atan(p.z + 0.088, p.y - 1.892) * 0.125, abs(p.x));
	if (parte == 2) return vec2(atan(p.x, p.z + 0.044) * 0.30, p.y);
	if (parte == 3) return vec2(p.x, p.y);
	return vec2(atan(p.x, p.z + 0.016) * 0.18, p.y);
}

float mandorla(vec2 p, vec2 mezzo) {
	float r = dot(mezzo, mezzo) / (2.0 * mezzo.y);
	return max(length(p + vec2(0.0, r - mezzo.y)), length(p - vec2(0.0, r - mezzo.y))) - r;
}

float tratto(float d, float mezzo, float passo) {
	float w = max(mezzo, passo * 0.6);
	return smoothstep(w + passo * 0.6, w - passo * 0.6, abs(d)) * mezzo / w;
}

void pelle_shen(Punto o, inout Pelle s) {
	vec3 c, q = o.q;
	float passo = o.passo, h = 0.0;
	if (o.mat == 0 || o.mat == 2) {
		// ---------------------------------------- la giada: ogni tessera viene da un altro blocco
		vec2 quale, lati;
		float liscia;
		vec2 f = tessera(o.parte, o.p, quale, lati, liscia);
		float caso = mix(fract(sin(dot(quale + float(o.parte) * 7.0 + (o.p.x < 0.0 && o.parte != 0 && o.parte != 3 ? 31.0 : 0.0), vec2(127.1, 311.7))) * 43758.5453), 0.52, liscia);
		float nuvole = fbm3(q * vec3(5.0, 3.6, 5.0) + 1.3 * vec3(o.media, o.grande, o.media) + caso * 0.7);
		float vena = smoothstep(0.045, 0.0, abs(fbm3(q * 4.0 + 7.0 + caso * 0.5) - 0.5)) * 0.6;
		bool volto = o.parte == 8;
		vec3 chiara = volto ? vec3(0.60, 0.59, 0.48) : mix(giada, vec3(0.40, 0.50, 0.38), 0.46), media = volto ? vec3(0.42, 0.45, 0.36) : giada, scura = giada * (volto ? vec3(0.80, 0.86, 0.80) : vec3(0.34, 0.46, 0.50));
		float tono = nuvole + 0.17 * (caso - 0.5);
		c = mix(scura, media, smoothstep(0.24, 0.50, tono));
		c = mix(c, chiara, smoothstep(0.47, 0.74, tono + vena * 0.25));
		c = mix(c, vec3(0.40, 0.21, 0.085), smoothstep(0.64, 0.78, fbm3(q * 3.4 + 40.0)) * 0.50 * (volto ? 0.4 : 1.0));          // la ruggine della giada
		c = mix(c, chiara, vena * 0.30);
		// le lamelle: ognuna copre l'orlo di quella sotto; angoli tondi, il filo d'oro che le cuce ai lati e la luce di dentro nelle fughe
		float cucita = 1.0 - liscia, si_legge = 1.0 - smoothstep(0.0034, 0.0075, passo);
		vec2 lat = abs(f - 0.5) * lati - (lati * 0.5 - 0.0130 - vec2(0.0016));
		float dentro = 0.0130 - length(max(lat, 0.0)) - min(max(lat.x, lat.y), 0.0);
		float fuga = smoothstep(0.0008 + passo * 0.6, -0.0010 - passo * 0.2, dentro) * 0.0060 / (0.0060 + passo) * cucita;
		vec2 orlo = min(f, 1.0 - f) * lati;
		float filo = tratto(abs(f.y - 0.5) * lati.y - 0.0110, 0.0013, passo) * smoothstep(0.0115, 0.0100, orlo.x) * si_legge * cucita;
		float sotto = smoothstep(0.30, 0.0, f.y) * cucita;                      // l'ombra di quella sopra
		h += (0.0060 * f.y * smoothstep(-0.0005, 0.0050, dentro) + 0.0020 * (caso - 0.5) + 0.0035 * (caso - 0.5) * (f.x - 0.5)) * cucita * o.vicino + 0.0016 * filo;
		c *= (1.0 - 0.80 * fuga) * (1.0 - 0.42 * sotto);
		c = mix(c, c * 1.25 + vec3(0.02, 0.04, 0.03), smoothstep(0.0100, 0.0030, dentro) * smoothstep(0.70, 0.95, f.y) * cucita * si_legge);          // l'orlo in basso, consumato
		s.ruvida = 0.26 + 0.16 * nuvole + 0.4 * fuga;
		s.met = 0.0;
		s.lucido = 0.62;
		// la luce che ha dentro filtra dove la pietra è chiara e sottile, e dalle fughe
		s.luce = chiara * vec3(0.12, 0.28, 0.20) * (volto ? 0.45 : 1.0) * (0.03 + 0.22 * smoothstep(0.52, 0.85, nuvole) + 0.10 * vena) * (1.0 - filo) + brace * 0.26 * fuga;
		if (volto) {
			// la maschera si è spaccata più volte, e qualcuno l'ha risaldata con l'oro
			vec2 v = celle3(o.p * 8.5 + 0.35 * vec3(o.media, o.grande, o.media) + 3.0);
			filo = tratto(v.x * 0.11, 0.0016, passo) * smoothstep(0.47, 0.56, rum3(o.p * 9.0 + 5.0));
			h += 0.0010 * filo;
		}
		c = mix(c, borchie * (0.75 + 0.5 * o.media), filo);
		s.met = mix(s.met, 0.6, filo);
		s.ruvida = mix(s.ruvida, 0.34, filo);
		s.polvere = 0.20;
		s.nuda = 0.0;
		s.crepe = 0.75;
	} else if (o.mat == 1) {
		// ---------------------------------------- la seta: cangiante nelle pieghe, tessuta d'occhi aperti
		vec2 t = distesa(o.parte, o.p) / vec2(0.094, 0.066);
		t.x += 0.5 * mod(floor(t.y), 2.0);
		vec2 m = (fract(t) - 0.5) * vec2(0.094, 0.066);
		float si_legge = 1.0 - smoothstep(0.0026, 0.0062, passo);
		float occhio = max(tratto(mandorla(m, vec2(0.030, 0.0135)), 0.0011, passo), max(tratto(length(m) - 0.0085, 0.0010, passo), smoothstep(0.0042 + passo * 0.5, 0.0042 - passo * 0.5, length(m))));
		float ciglia = tratto(m.x, 0.0009, passo) * step(0.0165, abs(m.y)) * step(abs(m.y), 0.0230);
		float d = max(occhio, ciglia) * si_legge * smoothstep(0.30, 0.60, o.media + 0.25);
		c = mix(seta * vec3(0.42, 0.34, 0.60), seta * vec3(1.15, 1.05, 1.10), smoothstep(0.20, 0.85, o.pieghe));
		c = mix(c, seta * vec3(1.9, 1.0, 1.25) + vec3(0.03, 0.0, 0.02), smoothstep(0.35, 0.9, o.spigolo) * 0.5);
		c *= 0.86 + 0.22 * o.media + 0.06 * o.fine;
		c = mix(c, borchie * vec3(0.95, 0.88, 0.80), d * 0.85 + 0.035 * (1.0 - si_legge));
		h += 0.0008 * d;
		s.ruvida = mix(0.46, 0.36, d);
		s.met = 0.35 * d;
		s.lucido = 0.55;
		s.luce = brace * 0.10 * smoothstep(0.55, 0.15, o.pieghe);
		s.polvere = 0.22;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else if (o.mat == 3) {
		// ---------------------------------------- legno laccato: nero prugna, e il rosso di sotto dove si è consumato
		float usura = smoothstep(0.45, 0.85, o.spigolo + 0.45 * (o.media - 0.5)) + 0.8 * smoothstep(0.66, 0.76, fbm3(q * 9.0 + 3.0));
		c = mix(lacca * (0.75 + 0.5 * o.media), vec3(0.34, 0.060, 0.045), clamp(usura, 0.0, 1.0) * 0.8);
		s.ruvida = mix(0.24, 0.55, clamp(usura, 0.0, 1.0)) + 0.10 * o.media;
		s.lucido = 0.6;
		s.met = 0.0;
		s.polvere = 0.30;
		s.nuda = 0.0;
		s.crepe = 0.3;
	} else if (o.mat == 5) {
		// ---------------------------------------- la cera: colata sopra colata; vicino alla fiamma si accende
		float presso = 0.0;
		if (o.parte == 8) { for (int i = 0; i < 8; i++) presso += exp(-distance(o.p, IN_TESTA[i]) * 17.0); }
		else { for (int i = 0; i < 4; i++) presso += exp(-distance(vec3(abs(o.p.x), o.p.yz), SUL_GIOGO[i]) * 17.0); }
		// più vecchia in basso, e più scura: ogni colata copre quella di prima
		float strato = 0.5 + 0.5 * sin(q.y * 95.0 + 5.0 * o.media + 3.0 * o.grande), vecchia = smoothstep(0.25, -0.05, presso);
		c = cera * (0.74 + 0.30 * o.media) * mix(vec3(0.46, 0.32, 0.24), vec3(1.0), smoothstep(0.10, 0.85, o.pieghe));
		c = mix(c, c * vec3(0.72, 0.60, 0.50), vecchia * (0.45 + 0.35 * strato));
		c = mix(c, vec3(0.30, 0.22, 0.18), smoothstep(0.58, 0.80, fbm3(q * 6.0 + 60.0)) * 0.42 * (1.0 - min(presso, 1.0)));                 // il fumo di mille anni
		h += 0.0012 * o.media + 0.0010 * strato;
		s.ruvida = 0.42;
		s.lucido = 0.45;
		s.met = 0.0;
		s.luce = fiamma * mix(vec3(1.0, 0.55, 0.30), vec3(1.0), clamp(presso, 0.0, 1.0)) * min(presso, 1.4) * 0.70 + cera * fiamma * 0.022;
		s.polvere = 0.10;
		s.nuda = 0.0;
		s.crepe = 0.0;
	} else {
		s.c = borchie;
		pelle_cotta(o, s);
		c = mix(s.c, borchie, 0.45) * (0.85 + 0.3 * o.media);
		h = s.h;
		s.ruvida = min(s.ruvida, 0.42);
		s.met = max(s.met, 0.5);
		s.polvere = 0.12;
		s.nuda = 0.0;
		s.crepe = 0.0;
	}
	s.c = c;
	s.h = h;
	// ---------------------------------------------------------------- quello che c'è dentro
	if (o.parte == 9) {
		// la carta di una lanterna: più chiara dov'è la fiamma, con le fibre
		vec3 tinta = mix(brace, veste.rgb, veste.a);
		float cuore = smoothstep(0.120, 0.0, length(vec2(o.p.y + 0.012, 0.0))), fibre = 0.86 + 0.22 * rum3(o.p * vec3(60.0, 14.0, 60.0));
		s.fuoco = mix(tinta * 0.55, tinta * 1.25 + vec3(0.42, 0.36, 0.30), cuore * cuore) * fibre * (0.92 + 0.08 * sin(TIME * 7.3 + veste.r * 31.0 + suo * 60.0));
		// su ogni faccia un occhio dipinto a inchiostro, col pennello che si carica e si scarica: la palpebra di sopra grossa, le ciglia, sotto tre gocce; e la riga di cornice
		float lato = round(atan(o.p.x, o.p.z) * 0.9549297) * 1.0471976;
		vec2 f = vec2(o.p.x * cos(lato) - o.p.z * sin(lato), o.p.y - 0.012);
		float carica = 0.72 + 0.56 * rum3(vec3(f * 55.0, lato * 3.0)), w = passo * 0.8 + 0.0006;
		float m = mandorla(f, vec2(0.0430, 0.0235)), grosso = mix(0.0016, 0.0046, smoothstep(-0.006, 0.020, f.y)) * carica;
		float china = smoothstep(w, -w, abs(m) - grosso);
		china = max(china, smoothstep(w, -w, abs(length(f) - 0.0145) - 0.0022 * carica));
		china = max(china, smoothstep(w, -w, length(f) - 0.0068) * smoothstep(-w, w, length(f - vec2(-0.0024, 0.0030)) - 0.0019));
		for (int k = -2; k <= 2; k++) {
			vec2 da = vec2(float(k) * 0.0145, 0.0290 - 0.0030 * float(k * k)), v = vec2(float(k) * 0.0035, 0.0165 - 0.0016 * float(k * k));
			float t = clamp(dot(f - da, v) / dot(v, v), 0.0, 1.0);
			china = max(china, smoothstep(w, -w, length(f - da - v * t) - 0.0026 * (1.0 - 0.75 * t) * carica));
		}
		for (int k = -1; k <= 1; k++) {                                    // sotto, tre gocce: quella di mezzo più lunga
			vec2 g = f - vec2(float(k) * 0.0165, -0.0430 + 0.0030 * float(k * k));
			float lunga = k == 0 ? 0.0300 : 0.0170, t = clamp(-g.y / lunga, 0.0, 1.0);
			china = max(china, smoothstep(w, -w, length(g + vec2(0.0, lunga * t)) - mix(0.0012, 0.0040, t) * carica));
		}
		china = max(china, 0.75 * smoothstep(w, -w, abs(max(abs(f.x) - 0.0420, abs(f.y + 0.012) - 0.0880)) - 0.0009));
		s.fuoco *= mix(vec3(1.0), vec3(0.055, 0.025, 0.075), china * 0.93);
	} else {
		// incenso viola che gira piano, e mille candele lontane
		float fumo = fbm3(o.p * 7.0 + vec3(0.0, -TIME * 0.10, TIME * 0.05)) + 0.5 * (fbm3(o.p * 17.0 + vec3(TIME * 0.07, -TIME * 0.16, 0.0)) - 0.5);
		vec2 v = celle3(o.p * 26.0 + vec3(0.0, -TIME * 0.03, 0.0));
		float lume = smoothstep(0.42, 0.78, v.x) * step(0.45, v.y) * (0.65 + 0.35 * sin(TIME * (3.0 + v.y * 5.0) + v.y * 60.0));
		s.fuoco = mix(brace * vec3(0.14, 0.10, 0.22), brace * vec3(0.95, 0.85, 1.05), smoothstep(0.30, 0.78, fumo)) + fiamma * 1.5 * lume;
	}
}
#define PELLE pelle_shen
#include "res://shader/cotto_corpo.gdshaderinc"

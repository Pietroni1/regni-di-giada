// Le creature nello stile antico (1 gennaio): figure scolpite in Python (tools/effetti), dipinte a quadretti di tre centimetri con pochi toni, come le mura e il terreno. È la mano di bottino.gdshader
// a misura di corpo. Lo usano creatura_antica.gdshader (corpi chiusi) e creatura_antica_orli.gdshader (stoffe, carta, membrane: due facce e orli a brandelli).
// Tre materie a pezzo, lette dai colori dei vertici come in tutte le nostre sculture: R luce nelle pieghe, G = 0 la seconda, B spigolo, A = 0 la terza. Ognuna ha un colore e quattro numeri:
// (metallo 0…1, lustro in più 0…1, luce propria, trama). Le trame sono fatte per stare insieme: nessuna è liscia, nessuna è lucida.
//   0 carne, pelle di fungo: chiazze, pori, macchie scure      5 osso: ingiallito, crepe, bruno nelle orbite
//   1 tela: fili grossi e disuguali, sudicia in basso                     6 pelo, paglia: pennellate in giù
//   2 pietra, coccio: crepe e scheggiature                     7 lacca, chitina: screpolata, consumata sugli spigoli
//   3 legno, corteccia, corno: fibre lungo y                   8 carta, pergamena: bruciacchiata agli orli; la luce propria le passa da dentro
//   4 squame: file che si coprono (UV.x attorno, UV.y lungo il corpo, in metri; senza UV si posano dai tre lati)      9 bagnato, vetro, occhi, resina      10 lamelle: raggi attorno a y
// I colori delle ricette si possono scrivere accesi: alle terre li porta `terra`. Un colore chiaro su tutto il corpo però sembra plastica: il chiaro sta su un quinto della figura (osso, denti, lumi).
#include "res://shader/comune.gdshaderinc"
uniform float fitto = 36.0;                    // quadretti al metro della forma: 36 per la misura d'uomo; chi è ingrandito tre volte ne vuole 100, sennò i quadretti diventano mattoni
uniform vec4 prima : source_color = vec4(0.30, 0.25, 0.20, 1.0);
uniform vec4 prima_com = vec4(0.0);
uniform vec4 seconda : source_color = vec4(0.55, 0.48, 0.36, 1.0);
uniform vec4 seconda_com = vec4(0.0, 0.0, 0.0, 5.0);
uniform vec4 terza : source_color = vec4(0.8, 0.3, 0.1, 1.0);
uniform vec4 terza_com = vec4(0.0, 0.0, 1.0, 9.0);
uniform vec4 macchia : source_color = vec4(0.03, 0.02, 0.015, 1.0);      // di che cosa è sporca, e di che colore sono le chiazze e le fasce
uniform float macchie = 0.35;                  // quanto
uniform float fasce = 0.0;                     // squame della prima materia: fasce di traverso del colore `macchia`, quante al metro (la seconda, il ventre, ha solo le chiazze)
instance uniform float desta = 1.0;            // quanto è sveglia: i lumi di chi dorme si abbassano
instance uniform float fase = 0.0;             // perché due vicine non respirino insieme
global uniform float notte;
varying vec3 qui;                              // dove sta il punto a figura ferma, e da che parte guarda
varying vec3 dritto;
varying vec4 dati;
varying vec2 rete;
varying flat float ha_rete;

float chiarezza(vec3 c) { return dot(c, vec3(0.30, 0.55, 0.15)); }
vec3 terra(vec3 c) {
	float l = chiarezza(c);
	c = max(mix(vec3(l), c, 0.92), vec3(0.0)) * vec3(1.0, 0.92, 0.80);
	return c * 0.84 / (1.0 + 1.25 * l);
}

// Il punto, la sua materia e la sua luce propria. `viso` = quanto la faccia guarda chi la guarda.
void dipinta(float viso, out vec3 albedo, out vec3 suo, out float ombra, out float lustro) {
	float due = step(dati.g, 0.5), tre = step(dati.a, 0.5);
	vec4 com = tre > 0.5 ? terza_com : (due > 0.5 ? seconda_com : prima_com);
	vec3 col = tre > 0.5 ? terza.rgb : (due > 0.5 ? seconda.rgb : prima.rgb);
	int trama = int(com.w + 0.5);
	float k = fitto / 100.0;
	vec3 n = normalize(dritto), r = qui * k, q = (floor(qui * fitto) + 0.5) / 100.0;          // r, q: la posizione contata in quadretti, a cento al metro
	vec2 u = (floor(piano(qui, n) * fitto) + 0.5) / 100.0;
	float nitido = 1.0 - smoothstep(0.7, 1.6, length(fwidth(qui)) * fitto);          // da lontano un quadretto è meno di un punto: la grana si spegne, sennò frigge
	float larga = fbm3(q * 13.0 + 3.1), media = rum3(q * 34.0), fina = mix(0.5, h31(floor(qui * fitto) + 7.0), nitido);
	ombra = floor(clamp(dati.r + (media - 0.5) * 0.18, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
	float spigolo = smoothstep(0.28, 0.60, dati.b + (fina - 0.5) * 0.30), vivo = 0.0;
	lustro = 0.06 + 0.20 * com.y;
	vec3 c;
	if (com.x > 0.3) {
		float caldo = smoothstep(0.10, 0.45, (col.r - col.b) / max(col.r, 0.01));          // verderame sul bronzo, ruggine sul ferro
		vec3 patina = mix(vec3(0.075, 0.036, 0.020), vec3(0.034, 0.078, 0.057), caldo) * (0.6 + 0.8 * fina);
		float preso = smoothstep(0.40, 0.58, 0.52 * larga + 0.22 * media + 0.42 * (1.0 - dati.r) - 0.25 * dati.b);
		c = mix(col * (0.12 + 0.56 * larga), patina, preso * 0.86);
		c = mix(c, col * 0.95, spigolo * 0.80);
		lustro = 0.20 + 0.15 * com.y; vivo = 0.02;
	} else if (trama == 1) {
		// i fili in piedi e quelli di traverso, ognuno col suo spessore; a tratti si vedono gli uni, a tratti gli altri. (Una casella chiara e una scura era una scacchiera)
		float filo = mix(h21(vec2(floor(u.x * 100.0), 3.0)), h21(vec2(floor(u.y * 100.0), 9.0)), step(0.5, rum3(q * vec3(31.0, 17.0, 31.0) + 5.0)));
		c = col * (0.62 + 0.48 * mix(0.5, filo, nitido)) * (0.42 + 0.95 * larga);
		c = mix(c, macchia.rgb + c * 0.25, macchie * smoothstep(0.50, 0.72, 0.75 * larga + 0.35 * media - r.y * 0.45 + 0.12));
		c = mix(c, col * 1.05 + 0.01, spigolo * 0.35);
		lustro *= 0.5;
	} else if (trama == 2) {
		float crepa = smoothstep(0.085, 0.02, celle(u * 17.0 + 3.0).x) * smoothstep(0.40, 0.60, larga);
		c = col * (0.34 + 0.85 * larga + 0.40 * (fina - 0.5)) * (1.0 - 0.62 * crepa);
		c = mix(c, macchia.rgb * (0.6 + 0.8 * fina), macchie * smoothstep(0.52, 0.62, fbm3(q * 21.0 + 9.0)));
		c = mix(c, col * 1.10 + 0.01, spigolo * 0.55);
	} else if (trama == 3) {
		float v = fbm3(q * vec3(66.0, 15.0, 66.0));
		c = col * (0.20 + 1.15 * v) * (0.62 + 0.60 * larga);
		c *= 1.0 - 0.60 * smoothstep(0.38, 0.30, v);
		c = mix(c, macchia.rgb * (0.6 + 0.8 * fina), macchie * smoothstep(0.54, 0.66, larga));
		c = mix(c, col * 1.12 + 0.01, spigolo * 0.45);
	} else if (trama == 4) {
		// le squame, a incastro: la punta tonda di ognuna (verso il basso, o verso la coda) sta sopra la radice della fila dopo. Chiara in punta, nera dove la vicina le fa ombra
		vec2 s = ha_rete > 0.5 ? rete * k : u;
		s *= vec2(26.0, 19.0);
		float fila = floor(s.y), gx = fract(s.x + 0.5 * mod(fila, 2.0)) - 0.5;
		float d = fract(s.y) - 1.7 * gx * gx;          // > 0: dentro la squama di questa fila, e quanto è lontana dal suo orlo
		if (d < 0.0) fila -= 1.0;
		float caso = h21(vec2(floor(s.x + 0.5 * mod(fila, 2.0)), fila));
		float punta = mix(0.60, d < 0.0 ? 0.04 + 0.50 * smoothstep(0.0, 0.42, -d) : 1.0 - 0.52 * smoothstep(0.08, 1.05, d), nitido);
		c = col * (0.20 + 0.84 * punta * (0.6 + 0.5 * caso)) * (0.60 + 0.70 * larga);
		float banda = fasce > 0.0 && due < 0.5 ? smoothstep(0.38, 0.50, abs(fract(rete.y * fasce + 0.16 * (media - 0.5)) - 0.5) + 0.05 * (larga - 0.5)) : smoothstep(0.50, 0.64, larga) * macchie;
		c = mix(c, macchia.rgb * (0.45 + 0.95 * punta) * (0.7 + 0.5 * caso), banda * 0.92);
		c = mix(c, col * 1.1, spigolo * 0.30);
	} else if (trama == 5) {
		float crepa = smoothstep(0.050, 0.010, celle(u * vec2(23.0, 11.0) + 1.0).x) * smoothstep(0.46, 0.60, larga);
		float v = fbm3(q * vec3(44.0, 12.0, 44.0) + 2.0);
		c = col * (0.46 + 0.50 * larga + 0.30 * (v - 0.5)) * (1.0 - 0.60 * crepa);
		c = mix(c, col * vec3(0.36, 0.23, 0.13), smoothstep(0.62, 0.30, dati.r + 0.35 * (v - 0.5)) * 0.85);          // bruno dove si annida lo sporco
		c = mix(c, col * 1.06, spigolo * 0.40);
	} else if (trama == 6) {
		float p = rum3(q * vec3(115.0, 21.0, 115.0));
		c = col * (0.22 + 1.10 * p) * (0.60 + 0.65 * larga);
		c = mix(c, macchia.rgb * (0.4 + 1.0 * p), macchie * smoothstep(0.48, 0.62, larga));
		lustro *= 0.5;
	} else if (trama == 7) {
		float maglia = smoothstep(0.075, 0.015, celle(u * 21.0).x);
		float via = smoothstep(0.515, 0.565, 0.60 * larga + 0.28 * media + 0.30 * dati.b);
		c = col * (0.40 + 0.85 * larga) * (1.0 - 0.42 * maglia);
		c = mix(c, macchia.rgb * (0.6 + 1.3 * fina), via * (0.4 + 0.6 * macchie));
		c = mix(c, col * 1.15 + 0.012, spigolo * 0.30 * (1.0 - via));
		lustro += 0.10 * (1.0 - via);
	} else if (trama == 8) {
		float umido = smoothstep(0.50, 0.66, 0.70 * larga + 0.25 * media + 0.25 * dati.b);
		c = col * (0.52 + 0.46 * larga) * mix(vec3(1.0), vec3(0.50, 0.34, 0.19), umido * 0.80);
		c = mix(c, macchia.rgb, macchie * smoothstep(0.35, 0.75, dati.b + 0.35 * (media - 0.5)));
		lustro *= 0.3;
	} else if (trama == 9) {
		float dentro = pow(viso, 1.6);
		dentro = floor(clamp(dentro + (larga - 0.5) * 0.8, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
		c = col * mix(0.07, 0.80, dentro) * (0.55 + 0.65 * media);
		vivo = 0.10 * dentro; lustro += 0.18;
	} else if (trama == 10) {
		// le lamelle: raggi attorno all'asse del fungo, scuri in fondo
		float a = atan(r.z, r.x), raggio = length(r.xz);
		float quante = floor(max(raggio * 150.0, 8.0)) * 1.0;
		float l = abs(fract(a / 6.28318 * 44.0) - 0.5) * 2.0;
		l = mix(0.5, floor(l * 3.0 + 0.5) / 3.0, nitido);
		c = col * (0.16 + 0.95 * l) * (0.60 + 0.65 * larga);
	} else {
		// la carne: chiazze larghe, pori, e una seconda tinta che sale dalle pieghe
		float pori = smoothstep(0.62, 0.74, rum3(q * 52.0 + 1.7)) * smoothstep(0.35, 0.6, larga);
		c = col * (0.30 + 1.00 * larga + 0.24 * (fina - 0.5)) * (1.0 - 0.50 * pori);
		c = mix(c, macchia.rgb * (0.5 + 0.9 * media), macchie * smoothstep(0.47, 0.60, fbm3(q * vec3(19.0, 11.0, 19.0) + 11.0) + 0.16 * (0.6 - dati.r)));
		c = mix(c, col * 1.10, spigolo * 0.35);
	}
	// la luce dipinta: chiaro in cima, scuro sotto e nelle pieghe
	c = terra(c) * mix(0.14, 1.0, ombra) * mix(0.58, 1.08, smoothstep(-0.55, 0.85, n.y + (media - 0.5) * 0.25));
	float l = max(chiarezza(c), 0.0004);                               // pochi toni, divisi come li divide l'occhio
	float tono = max(floor(pow(l, 0.45) * 15.0 + 0.5 + (fina - 0.5) * 0.35), 0.6) / 15.0;
	albedo = c * pow(tono, 2.2222) / l;
	// la luce propria è brace, non neon: un colore pieno che respira, più forte di notte
	vec3 acceso = pow(col, vec3(1.45));
	float fiato = 0.82 + 0.14 * sin(TIME * 2.3 + fase * 6.283);
	suo = acceso * com.z * fiato * (0.50 + 0.85 * media) * mix(0.55, 1.0, notte) * mix(0.10, 1.0, desta) + terra(col) * vivo;
}

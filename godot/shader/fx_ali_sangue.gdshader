shader_type spatial;
// Le ali della Sete Rossa: cinque dita d'osso nero che partono dal polso e, teso fra l'una e l'altra, sangue rappreso a fili, bucato e strappato in fondo, che cola. Un quadro solo per ala, piegato all'indietro
// in punta. (Erano due ventagli di carta rossa con le stecche tratteggiate.)
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.85, 0.02, 0.05);
uniform float fase = 0.0;                // 0 nasce, 0,25 c'è, 1 se n'è andata (vedi Tecniche.tieni)
uniform float seme = 0.0;                // le due ali non sono la stessa allo specchio
global uniform float notte;
const float METRI = 1.55;                // quanto vale 1 nel disegno
// le dita viste dal polso: angolo (discendente) e lunghezza; l'ultimo è il braccio, che torna alla spalla
const vec2 DITA[6] = vec2[](vec2(-0.08, 0.66), vec2(-0.66, 0.78), vec2(-1.12, 0.86), vec2(-1.52, 0.84), vec2(-1.92, 0.70), vec2(-2.25, 0.64));
const vec2 POLSO = vec2(0.40, 0.50);

void vertex() {
	float x = UV.x;
	VERTEX.z -= 0.42 * x * x + 0.05 * sin(TIME * 2.4 + seme) * x;          // le punte restano indietro
}

float osso(vec2 p, vec2 a, vec2 b, float ra, float rb) {          // distanza da un osso che si assottiglia (negativa dentro)
	vec2 ab = b - a; float h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * h) - mix(ra, rb, h) * (1.0 + 0.55 * pow(abs(h - 0.5) * 2.0, 6.0));          // gonfio ai capi, come gli ossi
}

void fragment() {
	vec2 p = vec2(UV.x * 1.15 - 0.05, (0.5 - UV.y) * 1.55);
	float nata = smoothstep(0.0, 0.22, fase), via = smoothstep(0.28, 1.0, fase);
	vec2 d = p - POLSO;
	float r = length(d), a = atan(d.y, d.x);
	if (a > 1.2) a -= TAU;          // da qui in giù solo angoli che scendono
	a += (0.62 * r * r + 0.10 * sin(r * 9.0 + seme)) * smoothstep(-2.3, -1.2, a);          // le dita si piegano in giù e sono nodose: dritte erano le stecche di un ombrello
	// fra quali due dita siamo, e quanto è lunga la pelle lì: tesa alle dita, scavata in mezzo
	float u = 0.0, lunga = 0.0, quale = -1.0, vicino = 9.0;
	for (int i = 0; i < 5; i++) {
		vec2 da = DITA[i], fino = DITA[i + 1];
		float storto = 0.05 * sin(r * 5.0 + float(i) * 2.0 + seme);
		if (a <= da.x + storto && a > fino.x + storto) {
			u = (da.x + storto - a) / (da.x - fino.x);
			lunga = mix(da.y, fino.y, u) - (i == 4 ? 0.10 : 0.24 + 0.12 * pn_h(float(i) + seme)) * pow(sin(u * 3.14159), 0.8) * (0.55 + 0.45 * mix(da.y, fino.y, u));
			quale = float(i);
		}
	}
	float fili_di = a * 15.0 + seme * 3.0;          // i fili partono dal polso
	float fili = pn_rr(vec2(fili_di * 1.7, r * 2.2 - TIME * 0.35)) * 0.55 + pn_rr(vec2(fili_di * 4.6 + 9.0, r * 5.0 - TIME * 0.8)) * 0.45;
	float chiazze = pn_rr(p * 6.5 + seme * 5.0), sfilaccia = pn_rr(vec2(fili_di * 2.9, 4.0 + TIME * 0.2));
	float fine = lunga * nata + 0.26 * (sfilaccia - 0.50) - 0.30 * via;
	float pelle = quale < 0.0 ? 0.0 : smoothstep(0.0, 0.03, fine - r);
	float largo = sin(clamp(u, 0.0, 1.0) * 3.14159) * smoothstep(0.15, 0.55, r);          // i buchi si aprono a metà fra due dita, lontano dal polso
	pelle *= smoothstep(0.0, 0.10, fili * 0.55 + chiazze * 0.60 - 0.27 + 0.42 * smoothstep(0.95, 0.45, r / max(lunga, 0.05)) - 0.26 * largo - 0.62 * via);

	// gli ossi
	float o = osso(p, vec2(-0.03, 0.0), vec2(0.17, 0.22), 0.034, 0.028);
	o = min(o, osso(p, vec2(0.17, 0.22), POLSO, 0.028, 0.030));
	for (int i = 0; i < 5; i++) {
		vec2 dd = DITA[i]; float l = dd.y * nata;
		float pieg = dd.x + 0.05 * sin(r * 5.0 + float(i) * 2.0 + seme);          // lo stesso storto della pelle
		float lungo = clamp(r / max(l, 0.01), 0.0, 1.0);
		float di_lato = abs(sin(a - pieg)) * r;
		float nocca = 0.008 * smoothstep(0.05, 0.0, abs(lungo - 0.48));
		if (cos(a - pieg) > 0.0 && r > 0.02) o = min(o, max(di_lato - mix(0.023, 0.005, lungo) - nocca, r - l));
	}
	o = min(o, osso(p, POLSO, POLSO + vec2(-0.03, 0.10), 0.022, 0.012));          // l'artiglio del polso
	o = min(o, osso(p, POLSO + vec2(-0.03, 0.10), POLSO + vec2(0.035, 0.17), 0.012, 0.002));
	float passo = fwidth(p.x) * 1.0, e_osso = smoothstep(passo, -passo * 0.3, o) * (1.0 - smoothstep(0.55, 0.95, via));

	// il colore: nero di crosta, rosso scuro dove è teso, lucido solo su qualche filo
	float caldo = 0.08 + 0.36 * smoothstep(0.34, 0.74, fili) + 0.22 * smoothstep(0.45, 0.8, chiazze) + 0.22 * smoothstep(0.06, 0.0, fine - r) * step(0.02, pelle) + (1.0 - nata) * 0.35;
	caldo -= 0.34 * smoothstep(0.045, 0.0, o);          // l'osso fa ombra alla pelle che gli sta accanto
	vec3 tinta = pn_brace(colore, clamp(caldo, 0.05, 0.86)) * mix(1.0, 0.85, notte);
	vec4 k = texture(scolpite, vec3(p * METRI / LATO * 2.0 + seme * 0.3, float(OSSO)));
	float giro = clamp(-o / 0.022, 0.0, 1.0);
	vec3 corno = rampa(vec3(0.125, 0.074, 0.042), clamp(0.08 + 0.34 * giro * giro + (k.r - 0.40) * 1.2 - 0.20 * k.g, 0.0, 0.56));
	corno = mix(corno, pn_brace(colore, 0.38), 0.70 * smoothstep(0.50, 0.70, chiazze));          // sporco di sangue
	corno *= mix(1.0, 0.55, notte);
	float c = max(pelle * 0.96, e_osso);
	ALBEDO = mix(tinta * pelle * 0.96, corno, e_osso);
	ALPHA = c;
}

shader_type spatial;
// Pavimenti delle Prove del Sigillo, uno per stanza. La mesh porta: UV = metri dal centro della stanza,
// UV2 = mezza larghezza e mezza profondità, COLOR.r = tipo (0 corridoio, 0.2 sala, 0.4 bivio, 0.6 boss, 0.8 ponte o
// passerella, 1.0 tesoro), COLOR.gba = colore del segno della stanza.
// stile 0 = tomba: lastre consumate, fascia intarsiata lungo i muri, medaglione al centro delle sale (nella sala del
// boss un grande sigillo che pulsa); stile 1 = fucina: piastre di basalto incorniciate di ferro, vene di brace.
// `motivo` è il tema dell'ala (Cripta.ALI_TEMI): 0 = quello della Prova; 1 lastre irregolari su terra battuta (ossario),
// 2 scacchi diagonali lucidi (bronzo e giada, tesoro), 3 assito laccato, 4 lamiera rigata con ribattini, 5 crosta di
// scoria piena di crepe accese, 6 ossidiana a faccette; per il giardino (stile 2): 7 ciottoli tondi lilla e azzurri col
// muschio nelle fughe, 8 sottobosco (terra, muschio, foglie, spore che brillano), 9 lastre con l'erba nelle fughe e i
// petali caduti, 10 terra ed erba secca del cimitero, 11 lastre di pietra di luna con vene d'argento. `emblema` è il disegno al centro delle sale: 0 stella a petali,
// 1 ruota dentata, 2 luna, 3 sigillo (due quadrati intrecciati), 4 sole a raggi.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.30, 0.28, 0.33);
uniform vec3 brace : source_color = vec3(1.0, 0.36, 0.08);
uniform int stile = 0;
uniform int motivo = 0;
uniform int emblema = 0;
// Dove le sale sono scolpite (Blocco 35, `inciso` > 0; a zero resta tutto com'era) niente fasce né medaglioni: lastre di pietra vera, scheggiate e consumate, e la cera scesa dai muri che si è
// rappresa sul pavimento, spessa. Nella sala del boss la cera ha coperto quasi tutto: è la cima di un cero grande come la sala, e lo stoppino (`stoppino`, metri dal centro) è il Custode.
// Dove c'è una cosa scolpita posata nel pavimento (`incavi`: x e z del centro nel mondo, mezza larghezza e mezza profondità; profondità zero = tondo) qui si lascia il buco.
uniform float inciso = 0.0;
// Quello che mille anni hanno lasciato per terra, in una mappa sola come quella del chiarore, due caselle al metro (`_tracce` in sale_cripta.gd): R dove si è sempre camminato, G la cera uscita
// dalle nicchie e scesa lungo i muri, B il legno bruciato, A le lastre di chi dorme là sotto (quale delle quattro figure + quattro volte il verso della testa, più uno; zero: nessuna).
uniform sampler2D tracce : filter_linear, repeat_disable, hint_default_transparent;
// Le quattro figure a bassorilievo, due per due, e il lago di cera della sala del boss (tools/effetti/sale_cripta_terra.py): R e G la pendenza, B il tono, A l'ottone, o dov'è la cera.
uniform sampler2D tombe : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform sampler2D lago : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform float lago_lato = 30.0;
uniform vec3 ottone : source_color = vec3(0.60, 0.53, 0.36);
uniform vec3 assi : source_color = vec3(0.36, 0.27, 0.185);
uniform vec4 incavi[4];
uniform int quanti_incavi = 0;
uniform vec2 stoppino = vec2(0.0);
uniform vec3 cera : source_color = vec3(0.78, 0.72, 0.61);
uniform sampler2D pelle : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// La luce che ceri, nicchie e torce lasciano per terra: una mappa sola per tutta la Prova, una casella ogni metro (la riempie `sale_cripta.gd`). Ogni lume ha la sua pozza larga e il suo
// riflesso, e nessuno costa una luce vera. Dove non arriva niente la pietra riflette il viola delle volte (`notte`): mai nero.
uniform sampler2D chiarore : filter_linear, repeat_disable, hint_default_black;
uniform vec4 chiarore_dove = vec4(0.0, 0.0, 1.0, 1.0);          // angolo e misura, metri del mondo
uniform vec3 notte : source_color = vec3(0.50, 0.58, 0.71);
uniform float quanta_notte = 1.0;
uniform float chiara = 1.0;
varying vec3 pm;

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float anello(float r, float R, float w) { return smoothstep(w, w * 0.35, abs(r - R)); }

// Fiorellini, petali o spore sparsi: x = quanto il punto lo è, y = numero casuale.
vec2 fiori(vec2 p, float fitti, float soglia) {
	vec2 g = p * fitti, i = floor(g);
	vec2 o = vec2(h21(i + 1.0), h21(i + 9.0)) * 0.6 + 0.2;
	vec2 q = fract(g) - o;
	float chi = h21(i + 4.0);
	float d = length(q * vec2(1.0, 1.0 + chi)) * (1.0 + 0.25 * cos(5.0 * atan(q.y, q.x) + chi * 6.0));
	return vec2(smoothstep(0.17, 0.09, d) * step(soglia, chi), chi);
}

// Il disegno al centro della sala: p in metri dal centro, R il raggio. Restituisce quanto il punto è «segno» (0-1).
float disegno(vec2 p, float R) {
	float r = length(p);
	float ang = atan(p.y, p.x);
	float m;
	if (emblema == 1) {
		// ruota dentata: dodici denti, sei razze, mozzo
		float denti = step(0.5, fract(ang / 6.2832 * 12.0)) * step(R * 0.84, r) * step(r, R);
		float razze = step(abs(sin(ang * 3.0)), 0.13) * step(R * 0.24, r) * step(r, R * 0.78);
		m = denti + razze + anello(r, R * 0.8, 0.09) + anello(r, R * 0.24, 0.07) + step(r, R * 0.09);
	} else if (emblema == 2) {
		// luna: una falce dentro un cerchio, tre stelle
		float falce = step(r, R * 0.7) * step(R * 0.6, length(p - vec2(R * 0.3, -R * 0.08)));
		float stelle = 0.0;
		for (int i = 0; i < 3; i++) {
			vec2 q = p - R * vec2(0.36 + 0.14 * float(i), -0.3 + 0.3 * float(i));
			stelle += step(abs(q.x) + abs(q.y), R * (0.07 - 0.012 * float(i)));
		}
		m = falce + stelle + anello(r, R, 0.07) + anello(r, R * 0.9, 0.03);
	} else if (emblema == 3) {
		// sigillo: due quadrati intrecciati, cerchio e punto
		float q1 = max(abs(p.x), abs(p.y));
		float q2 = (abs(p.x) + abs(p.y)) * 0.7071;
		m = anello(q1, R * 0.66, 0.07) + anello(q2, R * 0.66, 0.07) + anello(r, R * 0.36, 0.05) + step(r, R * 0.1) + anello(r, R, 0.07);
	} else if (emblema == 4) {
		// sole: dodici raggi, lunghi e corti alternati
		float k = fract(ang / 6.2832 * 12.0);
		float punta = 1.0 - abs(k - 0.5) * 2.0;
		float lungo = mod(floor(ang / 6.2832 * 12.0), 2.0);
		float raggio = step(r, R * (0.42 + (0.5 - 0.16 * lungo) * punta * punta)) * step(R * 0.34, r);
		m = raggio + anello(r, R * 0.3, 0.06) + step(r, R * 0.14) + anello(r, R, 0.05);
	} else {
		float petali = smoothstep(0.02, 0.0, abs(cos(ang * 4.0)) * 0.5 + 0.55 - r / R) * step(r, R * 0.92);
		float cerchi = anello(r, R, 0.07) + anello(r, R * 0.92, 0.04) + anello(r, R * 0.42, 0.05);
		float tacche = step(0.82, fract(ang / 6.2832 * 24.0)) * step(abs(r - R * 0.96), R * 0.04);
		m = cerchi + petali + tacche;
	}
	return clamp(m, 0.0, 1.0);
}

// La cera scesa dalle nicchie e lungo i muri: x quanto ce n'è (sotto zero: pietra nuda, e quanto è lontano l'orlo), y l'altezza, z quanto è chiara. In metri del mondo: passa le soglie senza tagliarsi.
vec3 colata(vec2 q) {
	float quanta = texture(tracce, (q - chiarore_dove.xy) / chiarore_dove.zw).g;
	if (quanta < 0.01) return vec3(-1.0, 0.0, 1.0);
	return vec3(fbm(q * 0.75) + 0.12 * (rum(q * 2.6) - 0.5) + 0.90 * quanta - 0.83, 0.03 * rum(q * 1.6), 0.86);
}

float spessa(vec3 f) { return smoothstep(0.0, 0.10, f.x) * 0.065 + f.y; }

void fragment() {
	vec2 p = UV;
	vec2 hs = floor(UV2 * 2.0 + 0.5) * 0.5;       // arrotondato: l'interpolazione lo sporca di un niente, e dentro h21 quel niente diventa righe
	float tipo = COLOR.r;
	vec3 segno = COLOR.gba;
	float bordo = min(hs.x - abs(p.x), hs.y - abs(p.y));          // metri dal muro più vicino
	for (int i = 0; i < quanti_incavi; i++) {
		vec2 d = abs(pm.xz - incavi[i].xy);
		if (incavi[i].w > 0.0 ? max(d.x - incavi[i].z, d.y - incavi[i].w) < 0.0 : length(d) < incavi[i].z) discard;
	}
	bool lungo_z = hs.y > hs.x;
	vec3 col;
	float h = 0.0;
	vec3 luce = vec3(0.0);
	float ruv = 0.9, incera = 0.0;
	// il rumore fine si spegne con la distanza; il rilievo delle fughe si calcola dalle coordinate (inclina, più sotto)
	float lontano = length(VERTEX);
	float grana = 0.5 + (rum(p * 0.8 + hs) - 0.5) * 0.85 * smoothstep(60.0, 18.0, lontano) + (rum(p * 2.7) - 0.5) * 0.45 * smoothstep(22.0, 6.0, lontano);
	vec2 inclina = vec2(0.0), scolpita = vec2(0.0);
	vec4 tomba = vec4(0.5, 0.5, 0.5, 0.0);
	vec4 passata = inciso > 0.0 ? texture(tracce, (pm.xz - chiarore_dove.xy) / chiarore_dove.zw) : vec4(0.0);
	float via = smoothstep(0.20, 0.72, passata.r + 0.36 * (grana - 0.5)), passa = 0.0;       // il sentiero, e dove la cera è così sottile che la luce la attraversa
	if (tipo > 0.7 && tipo < 0.9) {
		// ponte o passerella: tavoloni di pietra (tomba) o grata di ferro sopra la lava (fucina)
		float lungo = lungo_z ? p.y : p.x, trav = lungo_z ? p.x : p.y, mezza = lungo_z ? hs.x : hs.y;
		float pa = stile == 2 ? 0.46 : 1.25;                     // nel giardino sono tavole di legno, strette
		float asse = fract(lungo / pa);
		float fuga = smoothstep(0.0, 0.05, min(asse, 1.0 - asse) * pa / 1.25);
		float smusso = smoothstep(0.1, 0.0, min(asse, 1.0 - asse) * pa / 1.25) * (asse < 0.5 ? 1.0 : -1.0);
		inclina = lungo_z ? vec2(0.0, smusso) : vec2(smusso, 0.0);
		float id = h21(vec2(floor(lungo / pa), 2.0));
		if (stile == 1) {
			float barra = smoothstep(0.0, 0.08, abs(fract(trav / 0.5) - 0.5) - 0.2);
			col = vec3(0.085, 0.075, 0.07) * (0.7 + 0.6 * grana) * (0.8 + 0.4 * id);
			luce = brace * (1.0 - fuga) * 1.6 + brace * (1.0 - barra) * 0.5 * smoothstep(0.3, 1.2, mezza - abs(trav));
			col *= mix(0.4, 1.0, barra);
			h = fuga + barra * 0.6;
			ruv = 0.55;
		} else if (stile == 2) {
			float vena = rum(vec2(trav * 1.3 + id * 9.0, lungo * 18.0));
			col = vec3(0.23, 0.15, 0.10) * (0.6 + 0.7 * id) * (0.6 + 0.7 * vena);
			col = mix(vec3(0.01, 0.012, 0.02), col, fuga);
			float chiodo = smoothstep(0.045, 0.025, length(vec2((asse - 0.5) * pa, mezza - abs(trav) - 0.75)));
			col = mix(col, vec3(0.06, 0.06, 0.07), chiodo);
			h = fuga + vena * 0.5;
			ruv = 0.8;
		} else {
			col = colore * (0.7 + 0.5 * id) * (0.7 + 0.6 * grana);
			col = mix(colore * 0.15, col, fuga);
			h = fuga + grana * 0.4;
			if (inciso > 0.0) {
				// assi di legno vero, larghe una spanna e mezza, venate per il loro lungo: brune, grigie in mezzo dove si cammina, nere dove il fuoco è salito dalle bocche
				float n = floor(lungo / 0.44), fl = fract(lungo / 0.44), caso = h21(vec2(n, 5.0)), cade = (caso - 0.5) * 0.07;
				float nodo = exp(-pow(length(vec2((trav - (h21(vec2(n, 8.0)) - 0.5) * 6.0) * 1.6, (fl - 0.5) * 2.2)) * 2.2, 2.0));
				float corre = trav * 1.2 + caso * 37.0, storta = fl + 0.35 * nodo * sign(fl - 0.5) + 0.10 * rum(vec2(corre * 0.7, n));
				float vena = rum(vec2(corre, storta * 9.0 + n * 3.0)), fibra = rum(vec2(corre * 2.3, storta * 31.0 + n * 7.0)), crepa_ = smoothstep(0.76, 0.84, rum(vec2(corre * 0.55, storta * 15.0 + n)));
				float orlo = min(fl, 1.0 - fl) * 0.44 - 0.006 * rum(vec2(trav * 6.0, n)) , spazio = smoothstep(0.004, 0.018, orlo), nuova = step(0.90, h21(vec2(n, 11.0)));
				col = assi * (0.62 + 0.62 * caso + 0.30 * nuova) * (0.58 + 0.50 * vena + 0.34 * fibra) * (1.0 - 0.45 * nodo) * (1.0 - 0.6 * crepa_ * smoothstep(20.0, 8.0, lontano));
				float calpesta = smoothstep(0.80, 0.25, abs(trav) / mezza + 0.45 * (rum(p * 0.9) - 0.5));
				col = mix(col, vec3(dot(col, vec3(0.34))) * vec3(1.18, 1.05, 0.90) * 1.25, calpesta * 0.55);
				float chiodo = smoothstep(0.034, 0.024, length(vec2((abs(fl - 0.5) - 0.24) * 0.44, mezza - abs(trav) - 0.68)));
				col = mix(col, vec3(0.16, 0.12, 0.08), chiodo);
				float arso = smoothstep(0.16, 0.62, passata.b + 0.42 * (rum(p * 2.3 + 7.0) - 0.5) + 0.22 * (fibra - 0.5));
				col *= mix(vec3(1.0), vec3(0.13, 0.115, 0.115), arso);
				col = mix(assi * 0.05, col, spazio) * chiara;
				inclina = (lungo_z ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * (smoothstep(0.055, 0.0, orlo) * (fl < 0.5 ? 1.0 : -1.0) + cade * 2.0 + (vena - 0.5) * 0.30 * smoothstep(24.0, 8.0, lontano));
				ruv = mix(0.72, 0.52, calpesta);
			}
		}
		float cordolo = smoothstep(0.5, inciso > 0.0 ? 0.47 : 0.35, mezza - abs(trav));
		col = mix(col, (inciso > 0.0 ? assi * 0.55 * (0.7 + 0.6 * grana) * chiara : stile == 1 ? vec3(0.06, 0.055, 0.05) : (stile == 2 ? vec3(0.09, 0.06, 0.045) : colore * 0.55)), cordolo);
	} else {
		// lastre: nei corridoi corrono per il lungo, nelle sale sono quadrate
		vec2 passo = tipo < 0.1 ? (lungo_z ? vec2(1.5, 3.0) : vec2(3.0, 1.5)) : vec2(2.4, 2.4);
		vec2 g = p / passo;
		if (tipo < 0.1) { if (lungo_z) g.y += mod(floor(g.x), 2.0) * 0.5; else g.x += mod(floor(g.y), 2.0) * 0.5; }
		vec2 f = fract(g);
		float id = h21(floor(g) + hs), spacco = 0.0;
		vec2 mezze = vec2(0.0);                                 // una lastra spezzata: le due metà non sono più in piano
		bool dorme = false;
		if (inciso > 0.0 && motivo < 2 && tipo > 0.1) {
			vec2 casa = floor(p / 2.4), centro = pm.xz + (casa + 0.5) * 2.4 - p;
			int chi = int(texelFetch(tracce, ivec2((centro - chiarore_dove.xy) / chiarore_dove.zw * vec2(textureSize(tracce, 0))), 0).a * 255.0 + 0.5) - 1;
			dorme = chi >= 0;
			if (dorme) {
				int giro = chi / 4;
				vec2 su = giro == 0 ? vec2(0.0, 1.0) : (giro == 1 ? vec2(1.0, 0.0) : (giro == 2 ? vec2(0.0, -1.0) : vec2(-1.0, 0.0))), de = vec2(-su.y, su.x), q = f - 0.5;
				vec2 v = vec2(0.5 + dot(q, de), 0.5 - dot(q, su)) * 0.992 + 0.004, dx = dFdx(p) / 4.8, dy = dFdy(p) / 4.8;
				tomba = textureGrad(tombe, (v + vec2(float(chi % 2), float((chi / 2) % 2))) * 0.5, vec2(dot(dx, de), -dot(dx, su)), vec2(dot(dy, de), -dot(dy, su)));
				scolpita = (de * (tomba.r - 0.5) + su * (tomba.g - 0.5)) * 2.8;
			} else if (motivo == 0) {
				float due = h21(vec2(floor(casa.x * 0.5), casa.y) + hs + 3.0), mia = h21(casa + hs + 17.0);
				if (due < 0.34) {                                  // due lastre in una
					passo.x = 4.8;
					f.x = (f.x + mod(casa.x, 2.0)) * 0.5;
					id = h21(vec2(floor(casa.x * 0.5), casa.y) + hs * 1.3);
				} else if (mia < 0.20) {                           // una rattoppata con quattro piccole
					vec2 k = f * 2.0;
					passo = vec2(1.2);
					f = fract(k);
					id = h21(casa * 2.0 + floor(k) + hs);
				}
				if (mia > 0.70) {                                  // una spezzata
					vec2 verso = vec2(cos(mia * 61.0), sin(mia * 61.0));
					float riga = dot(f - 0.5, verso) + 0.10 * (rum(p * 1.6 + hs) - 0.5) + 0.04 * (rum(p * 5.3) - 0.5) + 0.36 * (id - 0.5);
					spacco = smoothstep(0.014, 0.004, abs(riga));
					mezze = verso * (riga > 0.0 ? 0.075 : -0.055);
				}
			}
		}
		if (inciso > 0.0) f = clamp(f + (vec2(rum(p * 3.1 + hs), rum(p * 3.1 + 40.0)) - 0.5) * (motivo > 1 || dorme ? 0.012 : 0.050) * step(float(motivo), 1.5), 0.001, 0.999);          // gli spigoli scheggiati
		float fuga = smoothstep(0.0, 0.03, min(min(f.x, 1.0 - f.x) * passo.x, min(f.y, 1.0 - f.y) * passo.y) / 2.4);
		vec2 dm = min(f, 1.0 - f) * passo;                       // metri dalla fuga più vicina, per asse
		inclina = vec2(smoothstep(0.12, 0.0, dm.x) * (f.x < 0.5 ? 1.0 : -1.0), smoothstep(0.12, 0.0, dm.y) * (f.y < 0.5 ? 1.0 : -1.0));
		col = colore * (0.72 + 0.45 * id) * (0.68 + 0.64 * grana);
		bool fascia = true;                                     // la fascia intarsiata lungo i muri
		bool medaglione = true;                                 // il disegno al centro delle sale (non su terra ed erba)
		if (motivo == 1) {
			// ossario: lastre irregolari affondate nella terra, schegge d'osso
			vec2 cr = celle(p * 0.6 + hs);
			if (dorme) cr = vec2(fuga * 0.2, id);
			fuga = smoothstep(0.02, 0.09, cr.x);
			col = colore * (0.6 + 0.6 * fract(cr.y * 9.7)) * (0.6 + 0.8 * grana);
			float osso = step(0.965, h21(floor(p * 3.5) + hs)) * smoothstep(0.3, 0.1, length(fract(p * 3.5) - 0.5)) * (1.0 - step(0.01, inciso));
			col = mix(col, vec3(0.6, 0.55, 0.43), osso * fuga);
			inclina = vec2(0.0);
			h = fuga + grana * 0.6;
			ruv = 0.97;
			fascia = false;
			col = mix(vec3(0.05, 0.04, 0.03) * (0.6 + 0.8 * grana), col, fuga);
			fuga = 1.0;
		} else if (motivo == 2) {
			// scacchi diagonali lucidi, filetti di bronzo
			vec2 q = vec2(p.x + p.y, p.x - p.y) / 2.26;
			vec2 fq = fract(q);
			float scuro = mod(floor(q.x) + floor(q.y), 2.0);
			float filetto = smoothstep(0.0, 0.03, min(min(fq.x, 1.0 - fq.x), min(fq.y, 1.0 - fq.y)) * 1.6);
			col = mix(colore * 1.25, colore * 0.42, scuro) * (0.85 + 0.3 * grana);
			col = mix(vec3(0.42, 0.29, 0.12), col, filetto);
			inclina = vec2(0.0);
			h = filetto;
			ruv = 0.28;
			fuga = 1.0;
		} else if (motivo == 3) {
			// assito laccato: tavole per il lungo, giunte sfalsate, chiodi
			float lungo = lungo_z ? p.y : p.x, trav = lungo_z ? p.x : p.y;
			float n = floor(trav / 0.44);
			float ft = fract(trav / 0.44);
			float fl = fract(lungo / 3.6 + h21(vec2(n, 3.0)));
			float giunta = smoothstep(0.0, 0.035, min(ft, 1.0 - ft) * 0.44) * smoothstep(0.0, 0.006, min(fl, 1.0 - fl));
			float vena = rum(vec2(lungo * 0.7 + n * 3.1, trav * 7.0));
			col = colore * (0.75 + 0.5 * h21(vec2(n, floor(lungo / 3.6 + h21(vec2(n, 3.0)))))) * (0.75 + 0.5 * vena);
			float chiodo = smoothstep(0.03, 0.018, length(vec2((abs(fl - 0.5) - 0.47) * 3.6, (ft - 0.5) * 0.44)));
			col = mix(col, vec3(0.55, 0.4, 0.15), chiodo);
			float sm = smoothstep(0.05, 0.0, min(ft, 1.0 - ft) * 0.44) * (ft < 0.5 ? 1.0 : -1.0);
			inclina = lungo_z ? vec2(sm, 0.0) : vec2(0.0, sm);
			h = giunta;
			ruv = 0.42;
			fuga = giunta;
		} else if (motivo == 4) {
			// lamiera: piastre con ribattini e rigatura a spina
			float rib = smoothstep(0.07, 0.04, length(dm - 0.16));
			float riga = smoothstep(0.035, 0.02, abs(fract((p.x + (mod(floor(p.y / 0.3), 2.0) < 0.5 ? p.y : -p.y)) / 0.3) - 0.5) * 0.3 - 0.02) * step(0.3, min(dm.x, dm.y));
			col = colore * (0.8 + 0.3 * id) * (0.8 + 0.4 * grana) * (1.0 + 0.35 * riga) + vec3(0.12, 0.13, 0.14) * rib;
			h = riga * 0.6 + rib;
			ruv = 0.42;
		} else if (motivo == 5) {
			// scoria: crosta nera, crepe accese fitte
			vec2 cr = celle(p * 0.7 + hs * 3.0);
			float vena = smoothstep(0.05, 0.0, cr.x) * smoothstep(0.35, 0.65, fbm(p * 0.13 + hs));
			col = colore * (0.5 + 0.7 * fract(cr.y * 5.3)) * (0.7 + 0.6 * grana);
			luce = brace * vena * (2.0 + 1.2 * sin(TIME * 1.2 + cr.y * 17.0));
			col *= 1.0 - 0.6 * vena;
			inclina = vec2(0.0);
			h = fract(cr.y * 5.3);
			ruv = 0.8;
			fuga = 1.0;
			fascia = false;
		} else if (motivo == 6) {
			// ossidiana: faccette lucide, vene di brace rade
			vec2 cr = celle(p * 0.5 + hs);
			col = colore * (0.5 + 1.2 * fract(cr.y * 7.3));
			float vena = smoothstep(0.025, 0.0, cr.x) * smoothstep(0.5, 0.75, fbm(p * 0.2 + hs));
			luce = brace * vena * 1.4;
			inclina = vec2(0.0);
			ruv = 0.2;
			fuga = 1.0;
		} else if (motivo == 7) {
			// ciottoli tondi, lilla e azzurri, col muschio nelle fughe e qualche sasso che riflette la luna
			vec2 cr = celle(p * 2.7 + hs);
			float sasso = smoothstep(0.04, 0.2, cr.x);
			float tono = fract(cr.y * 9.7);
			vec3 base = mix(colore, colore * vec3(0.7, 0.95, 1.28), step(0.55, tono)) * (0.5 + 0.55 * tono);
			col = base * (0.65 + 0.6 * grana) * (0.45 + 0.7 * smoothstep(0.0, 0.34, cr.x));
			col = mix(vec3(0.035, 0.11, 0.07) * (0.6 + 0.8 * grana), col, sasso);
			luce = vec3(0.5, 0.62, 1.0) * smoothstep(0.3, 0.44, cr.x) * step(0.9, tono) * 0.12;
			inclina = vec2(0.0);
			h = sasso;
			ruv = mix(0.96, 0.5, sasso);
			fuga = 1.0;
		} else if (motivo == 8) {
			// sottobosco: terra scura, chiazze di muschio, foglie cadute, spore che brillano
			float mus = smoothstep(0.4, 0.65, fbm(p * 0.22 + hs));
			col = mix(colore * (0.5 + 0.8 * grana), vec3(0.045, 0.16, 0.10) * (0.6 + 0.9 * grana), mus);
			vec2 fo = celle(p * 2.4 + hs);
			float foglia = step(0.8, fo.y) * smoothstep(0.02, 0.1, fo.x);
			col = mix(col, vec3(0.15, 0.09, 0.2) * (0.7 + 0.6 * grana), foglia * 0.7);
			vec2 sp = fiori(p + hs, 1.15, 0.74);
			col = mix(col, brace * 0.6, sp.x);
			luce = brace * sp.x * (0.9 + 0.5 * sin(TIME * 1.3 + sp.y * 30.0));
			inclina = vec2(0.0);
			h = grana * 0.6 + foglia * 0.4;
			ruv = 0.97;
			fuga = 1.0;
			fascia = false;
			medaglione = false;
		} else if (motivo == 9) {
			// lastre consumate con l'erba nelle fughe e i petali caduti dei glicini
			h = fuga + grana * 0.35 + id * 0.2;
			col = mix(vec3(0.04, 0.14, 0.07) * (0.6 + 0.8 * grana), col, fuga);
			vec2 pe = fiori(p + hs, 2.7, 0.6);
			col = mix(col, brace * 0.7, pe.x);
			luce = brace * pe.x * 0.3;
			fuga = 1.0;
		} else if (motivo == 10) {
			// cimitero: terra smossa ed erba secca, pietre affioranti, muffa che fa un filo di luce
			float er = smoothstep(0.35, 0.7, fbm(p * 0.3 + hs));
			vec3 terra = colore * (0.45 + 0.8 * grana);
			vec3 erba = vec3(0.13, 0.17, 0.11) * (0.6 + 0.9 * rum(p * vec2(9.0, 2.5)));
			col = mix(terra, erba, er);
			vec2 cr = celle(p * 0.9 + hs);
			float pietra = step(0.82, cr.y) * smoothstep(0.05, 0.16, cr.x);
			col = mix(col, vec3(0.27, 0.29, 0.33) * (0.7 + 0.5 * grana), pietra);
			float muffa = smoothstep(0.62, 0.8, fbm(p * 0.6 + hs + 3.0)) * (1.0 - pietra);
			col = mix(col, brace * 0.3, muffa * 0.5);
			luce = brace * muffa * 0.14;
			inclina = vec2(0.0);
			h = pietra + grana * 0.5;
			ruv = 0.97;
			fuga = 1.0;
			fascia = false;
			medaglione = false;
		} else if (motivo == 11) {
			// pietra di luna: lastre chiare, vene d'argento che fanno un filo di luce
			h = fuga + grana * 0.25;
			float vena = smoothstep(0.022, 0.0, celle(p * 0.28 + hs).x);
			col = mix(col, vec3(0.8, 0.85, 1.0), vena * 0.6);
			luce = brace * vena * (0.35 + 0.15 * sin(TIME * 0.9 + p.x * 0.3 + p.y * 0.2));
			ruv = 0.5;
		} else if (stile == 1) {
			// cornice di ferro attorno a ogni piastra e vene di brace rade
			float cornice = smoothstep(0.06, 0.1, min(min(f.x, 1.0 - f.x) * passo.x, min(f.y, 1.0 - f.y) * passo.y));
			col = mix(vec3(0.07, 0.062, 0.058), col, cornice);
			vec2 cr = celle(p * 0.45 + hs * 3.0);
			float vena = smoothstep(0.03, 0.0, cr.x) * smoothstep(0.55, 0.78, fbm(p * 0.16 + hs));
			luce = brace * vena * (1.6 + 0.9 * sin(TIME * 1.1 + cr.y * 17.0));
			col *= 1.0 - 0.5 * vena;
			h = cornice * 0.6 + grana * 0.4;
			ruv = mix(0.5, 0.9, cornice);
		} else {
			h = fuga + grana * 0.35 + id * 0.2;
			// crepe e polvere
			float crepa = smoothstep(0.02, 0.0, celle(p * 0.3 + hs).x) * smoothstep(0.5, 0.75, fbm(p * 0.21 + 5.0));
			col *= 1.0 - 0.6 * crepa;
		}
		col = mix(colore * 0.14, col, inciso > 0.0 ? mix(fuga, 1.0, 0.45 * via) : fuga);
		if (inciso > 0.0) {
			vec4 g = texture(pelle, pm.xz / 2.9);
			float e = 0.03 + 0.0016 * lontano, passi = motivo == 3 ? 0.25 : 1.0;
			vec2 pende = vec2(texture(pelle, (pm.xz + vec2(e, 0.0)) / 2.9).a, texture(pelle, (pm.xz + vec2(0.0, e)) / 2.9).a) - g.a;
			col *= mix(vec3(1.0), g.rgb * 4.4, 0.50 * passi) * chiara;
			inclina = clamp(inclina - pende / e * 0.030 * passi, vec2(-1.0), vec2(1.0));
			col *= (1.0 - 0.80 * spacco) * (1.0 + 1.6 * mezze.x);
			inclina += mezze;
			// chi dorme sotto il pavimento: la sua lastra è di una pietra più chiara, e quello che sporge l'hanno lucidato i passi
			if (dorme) {
				float dentro = step(0.004, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y))), figura = smoothstep(0.36, 0.60, tomba.b);
				float logora = 0.30 * via + 0.22 * smoothstep(0.45, 0.75, rum(p * 0.8 + 13.0));
				col = mix(col, vec3(dot(col, vec3(0.34))) * vec3(1.08, 1.05, 0.96), 0.60);
				col *= mix(mix(0.72, 1.0, figura) * (0.26 + 1.50 * tomba.b), 0.95, logora);
				col = mix(col, ottone * (0.45 + 0.90 * tomba.b) * (0.75 + 0.5 * grana), tomba.a * 0.80);
				inclina = inclina * 0.35 + scolpita * 1.05 * (1.0 - logora) * dentro;
				ruv = mix(ruv, 0.42, max(tomba.a, figura * 0.7));
			}
			// dove si è camminato per mille anni: più chiara, spianata, le fughe piene di polvere
			float quanto = via * (motivo > 1 ? 0.30 : 0.90);
			vec3 piana = mix(colore, vec3(dot(colore, vec3(0.34))), 0.55) * vec3(1.10, 1.04, 0.95) * chiara * (0.80 + 0.40 * rum(p * 0.7 + 3.0)) * (0.85 + 0.3 * id);
			col = mix(col, mix(col * 1.45, piana * 0.95, motivo > 1 ? 0.0 : (dorme ? 0.12 : 0.62)), quanto);
			inclina *= 1.0 - 0.75 * quanto * (dorme ? 0.3 : 1.0);
			ruv = mix(ruv, min(ruv, 0.48), quanto);
			vec3 qui = colata(pm.xz);
			if (qui.x > -0.20) {
				float s = spessa(qui), dove = smoothstep(0.0, 0.035, qui.x);
				vec2 w = (vec2(spessa(colata(pm.xz + vec2(e, 0.0))), spessa(colata(pm.xz + vec2(0.0, e)))) - s) / e;
				col *= mix(1.0, 0.45, smoothstep(-0.10, 0.0, qui.x) * (1.0 - dove));                               // l'ombra sotto l'orlo della cera
				float sporca = smoothstep(0.35, 0.75, grana) * 0.55 + 0.30 * smoothstep(0.42, 0.62, rum(p * 0.55 + 21.0));
				vec3 k = cera * (0.84 + 0.28 * grana) * mix(vec3(1.0), vec3(0.70, 0.66, 0.62), sporca) * qui.z * mix(0.72, 1.0, smoothstep(0.0, 0.10, qui.x));
				col = mix(col, k, dove);
				inclina = mix(inclina, clamp(-w * 2.2, vec2(-1.3), vec2(1.3)), dove);
				ruv = mix(ruv, 0.42, dove);
				incera = dove;
				passa = dove * smoothstep(0.14, 0.02, qui.x) * 0.6;
			}
			if (tipo > 0.5 && tipo < 0.7) {
				// il lago: tre mani di cera una sull'altra, ognuna col suo orlo tondo e gonfio. Lucida; dove è sottile la luce la attraversa; sotto lo stoppino è ancora calda
				vec4 l = texture(lago, (p - stoppino) / lago_lato + 0.5);
				float sotto = clamp(1.0 - 2.0 * l.b, 0.0, 1.0), macchia = smoothstep(0.46, 0.66, fbm(p * 0.42 + 21.0)), d = length(p - stoppino);
				float fresca = smoothstep(12.5, 3.5, d + 5.0 * (fbm(p * 0.21 + 3.0) - 0.5));                       // in fuori è la più vecchia: grigia di cenere; in mezzo cola ancora
				col *= 1.0 - 0.72 * sotto;
				vec3 k = cera * (0.93 + 0.14 * grana) * mix(vec3(0.66, 0.66, 0.68), vec3(1.10, 1.06, 0.98), fresca) * mix(vec3(1.0), vec3(0.78, 0.75, 0.70), macchia * 0.7) * (1.0 - 0.5 * sotto);
				col = mix(col, k, l.a);
				inclina = mix(inclina, vec2(l.r - 0.5, 0.5 - l.g) * 3.0 + (vec2(rum(p * 2.1), rum(p * 2.1 + 30.0)) - 0.5) * 0.10, l.a);
				ruv = mix(ruv, 0.24 + 0.16 * macchia, l.a);
				incera = max(incera, l.a);
				passa = mix(passa, clamp(2.0 * l.b - 1.0, 0.0, 1.0), l.a);
				float accanto = passata.b * passata.b;                                                             // attorno a un mozzicone acceso la cera è molle, e la luce ci gira dentro
				luce += l.a * cera * vec3(1.0, 0.60, 0.26) * accanto * (0.50 + 0.6 * passa + 0.05 * sin(TIME * 6.1 + p.x));
				luce += l.a * cera * mix(vec3(1.0, 0.76, 0.46), segno, 0.08) * exp(-d * 0.24) * (0.55 + 0.45 * passa + 0.08 * sin(TIME * 1.7) + 0.04 * sin(TIME * 5.3));
			}
		} else if (tipo > 0.1) {
			// fascia intarsiata a 0,8-1,5 m dai muri
			float fb = smoothstep(0.0, 0.05, bordo - 0.8) * smoothstep(0.0, 0.05, 1.5 - bordo) * (fascia ? 1.0 : 0.0);
			float filo = anello(bordo, 0.86, 0.05) + anello(bordo, 1.44, 0.05);
			float lungo = abs(hs.x - abs(p.x) - bordo) < 0.001 ? p.y : p.x;
			float dente = step(0.5, fract(lungo / 0.7)) * step(abs(bordo - 1.15), 0.14);
			col = mix(col, colore * 0.5, fb * 0.7);
			col = mix(col, segno * 0.5 + colore * 0.5, clamp(filo + dente, 0.0, 1.0) * fb);
			luce += segno * clamp(filo, 0.0, 1.0) * fb * 0.12;
			h += (filo + dente) * fb * 0.7;
			// medaglione al centro
			float r = length(p);
			float R = min(hs.x, hs.y) * (tipo > 0.5 && tipo < 0.7 ? 0.62 : 0.4);
			if (r < R * 1.15 && medaglione) {
				float m = disegno(p, R);
				col = mix(col * 0.85, segno * 0.3 + colore * 0.75, m);
				h += m * 0.8;
				float forza = tipo > 0.5 && tipo < 0.7 ? 0.34 + 0.16 * sin(TIME * 1.4 - r * 0.6) : 0.1;
				luce += segno * m * forza;
			}
		}
	}
	if (inciso > 0.0) {
		const vec3 PESI = vec3(0.45, 0.42, 0.13);
		vec2 qua = (pm.xz - chiarore_dove.xy) / chiarore_dove.zw, un = 1.3 / chiarore_dove.zw;
		vec3 arriva = texture(chiarore, qua).rgb;
		float quanta = dot(arriva, PESI);
		arriva = mix(arriva, vec3(quanta) * vec3(1.06, 1.02, 0.84), 0.70 * incera);                                 // la cera resta avorio anche sotto una fiamma arancio
		vec2 verso = vec2(dot(texture(chiarore, qua + vec2(un.x, 0.0)).rgb, PESI), dot(texture(chiarore, qua + vec2(0.0, un.y)).rgb, PESI)) - quanta;
		float rade = clamp(1.0 - 1.7 * dot(inclina, verso / max(length(verso), 0.03)), 0.2, 2.6);                  // luce bassa: ogni spigolo fa la sua ombra
		vec3 a_me = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		vec2 via_occhio = -a_me.xz / max(length(a_me.xz), 0.05) / chiarore_dove.zw;
		vec3 specchio = texture(chiarore, qua + via_occhio * 1.7).rgb * 0.55 + texture(chiarore, qua + via_occhio * 4.2).rgb * 0.45;
		rade = mix(rade, clamp(1.0 - 1.15 * dot(inclina, verso / max(length(verso), 0.03)), 0.42, 2.2), incera);
		float piede = mix(0.25, 1.0, max(smoothstep(0.35, 0.72, grana), via)) * (1.0 - 0.7 * clamp(length(inclina), 0.0, 1.0));              // lucida dove si è camminato
		float freddo = clamp(1.0 + 0.95 * dot(inclina, vec2(-0.72, -0.55)), 0.30, 1.9);                             // anche il velo viola viene da una parte: il rilievo si legge pure al buio
		vec3 velo = mix(notte, vec3(dot(notte, vec3(0.34))) * vec3(1.02, 1.05, 0.86), 0.85 * incera);               // la cera resta avorio anche al buio
		if (incera > 0.01) {                                                                                        // bagnata di luce: il riflesso dei ceri sull'orlo che li guarda, e l'orlo sottile acceso da dentro
			vec3 su_lei = normalize(vec3(-inclina.x, 1.0, -inclina.y)), al_lume = normalize(vec3(verso.x, 0.5 * length(verso) + 0.01, verso.y));
			float lampo = pow(max(dot(su_lei, normalize(al_lume + a_me)), 0.0), 46.0);
			vec3 riflesso = texture(chiarore, qua + via_occhio * 2.6 - inclina * 1.5 / chiarore_dove.zw).rgb;
			luce += incera * (arriva * lampo * 0.85 + riflesso * pow(1.0 - clamp(dot(su_lei, a_me), 0.0, 1.0), 2.0) * 0.16);
			luce += col * passa * (arriva * vec3(1.5, 1.05, 0.60) + velo * vec3(0.50, 0.36, 0.20));
		}
		luce += col * (arriva * rade + velo * quanta_notte * freddo * (1.0 - 0.5 * smoothstep(0.0, 0.6, quanta)));
		luce += specchio * piede * pow(1.0 - clamp(a_me.y, 0.0, 1.0), 2.2) * 0.09;
	}
	ALBEDO = col;
	ROUGHNESS = ruv;
	SPECULAR = ruv < 0.5 ? 0.6 : 0.3;
	EMISSION = luce;
	// le lastre hanno gli spigoli smussati: la normale si piega verso la fuga (h serve solo a chi vuole più rilievo)
	vec3 nw = normalize(vec3(-inclina.x * 0.8, 1.0, -inclina.y * 0.8) + vec3(0.0, h * 0.0, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}

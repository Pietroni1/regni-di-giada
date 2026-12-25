shader_type spatial;
// Le sale scolpite della Cripta (tools/effetti/sale_cripta.py): statue dipinte nella pietra dei muri, ognuna col suo lume. La luce del lume è già cotta nelle UV (x quanto il punto
// vede la fiamma, y quanta luce gli torna dalle altre facce): qui ci si mettono il colore della fiamma, il suo tremare e la distanza, e una nicchia accesa non costa una luce vera.
// Colori dei vertici: R quanta luce arriva nelle pieghe, G = 0 metallo, B spigolo, A = 0 cera; G e A insieme a zero: ciò che fa luce. UV2: x stoffa, y alabastro (volti e mani),
// tutte e due: la veste. Ogni copia può avere un colore di lume suo (dati del MultiMesh: rgb; a = il suo seme); a zero vale `lume`.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 pietra : source_color = vec3(0.30, 0.30, 0.36);
uniform vec3 metallo : source_color = vec3(0.56, 0.38, 0.16);
uniform vec3 cera : source_color = vec3(0.70, 0.645, 0.52);
uniform vec3 manti[6] : source_color;          // le stoffe dell'ala: ognuno di quelli che dormono ha la sua, e due copie dello stesso pezzo non sono mai vestite uguali
uniform vec4 chi[4];                            // dove stanno, nei metri del pezzo: x, y dei piedi, z, scala (negativa: è sdraiato con la testa a sinistra; meno dieci: con la testa a destra)
uniform int quanti_chi = 0;
uniform vec3 veste : source_color = vec3(0.40, 0.11, 0.09);
uniform vec3 carne : source_color = vec3(0.60, 0.53, 0.47);
uniform vec3 iride : source_color = vec3(0.62, 0.30, 1.0);        // gli occhi aperti: ciò che fa luce e ha le UV2 a uno
uniform vec3 polvere : source_color = vec3(0.40, 0.40, 0.42);     // mille anni di cenere e cera, posati su tutto ciò che guarda in su
uniform float quanta_polvere = 0.85;
uniform vec3 lume : source_color = vec3(1.0, 0.66, 0.30);
uniform vec4 fiamme[6];             // dove stanno i lumi del pezzo (metri suoi) e fin dove arriva la loro luce
uniform int quante = 0;
uniform float potenza = 7.4;        // la luce dritta
uniform float rimbalzo = 6.4;       // quella che torna
uniform float verderame = 0.35;
uniform vec3 ossido : source_color = vec3(0.12, 0.36, 0.30);      // verderame sul bronzo, ruggine sul ferro
uniform float bronzo = 0.0;         // quello che è pietra è metallo fuso (il gigante)
uniform vec3 notte : source_color = vec3(0.50, 0.50, 0.78);       // il viola delle volte: lo stesso del pavimento, per ciò che ci sta posato dentro
uniform float velo = 0.0;
uniform float carta_forte = 2.7;     // quanto è accesa la carta delle lanterne: dove sono decine, di meno, sennò diventano tutte bianche
uniform float carta_sfuma = 0.45;    // quanto è più scura, e più calda, lontano dalla fiamma
uniform float stecche = 0.0;         // > 0: la carta è tesa su stecche di bambù, una ogni tanti metri
uniform float lucida = 0.0;         // la pietra levigata (lacca, giada): riflette il lume
uniform vec3 legno : source_color = vec3(0.0);         // non nero: fra `legno_y.x` e `legno_y.y` quello che è pietra è un montante di legno vecchio
uniform vec2 legno_y = vec2(0.43, 4.52);
uniform float opaco = 0.0;          // quanto è spento il lucido (il bronzo su cui si cammina)
uniform float tremolio = 1.0;       // a zero la luce sta ferma (quella che entra dal buco della volta)
// La volta non ha lumi suoi: la rischiara da sotto quello che ceri e torce lasciano per terra (la stessa mappa del pavimento, `chiarore`), e sugli spigoli le corre un filo di luce fredda.
uniform float dal_basso = 0.0;
uniform sampler2D chiarore : filter_linear, repeat_disable, hint_default_black;
uniform vec4 chiarore_dove = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 freddo : source_color = vec3(0.42, 0.50, 0.90);
uniform float quanto_filo = 0.0;
uniform float scende = 0.0;         // > 0: è un muro, e quella luce sale dal pavimento: ogni tanti metri si perde per due terzi
uniform float sopra = -100.0;       // da che altezza in su valgono: il fusto delle colonne, sopra il capitello, è già volta
uniform vec2 conci = vec2(0.0);     // > 0: murata a corsi, metri del pezzo (lunghi, alti)
uniform float corsi_uv = 0.0;       // a uno: i metri dei corsi stanno nelle UV (la cupola, che gira: lì non c'è luce cotta)
uniform float fermo = 0.0;          // a uno: sta posato nel pavimento, e non si apre davanti a chi gioca
uniform float brace = 0.0;          // a uno: ciò che fa luce non è carta ma brace: una crosta di cenere, e il rosso che le respira nelle crepe
uniform float ghirlanda = 0.0;      // a uno: la cera che pende dalla cornice; quanto pende, e se c'è, lo decide il posto: lo stesso pezzo di tre metri non è mai uguale a quello accanto
uniform float grande = 0.0;         // > 0: architravi e cose che coprono la visuale: entro questi metri svaniscono
uniform sampler2D pelle : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float forza_pelle = 0.45;
uniform float lato_pelle = 2.6;

varying vec3 ps;                    // metri del mondo contando dal pezzo
varying vec3 nm;
varying vec3 suo;                   // metri del pezzo
varying vec3 sua_n;
varying flat vec4 mio;
varying mat3 al_pezzo;              // dalla visuale al pezzo

void vertex() {
	if (ghirlanda > 0.0 && COLOR.g > 0.5 && COLOR.a < 0.5) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, 0.0, 1.0)).xyz;
		float ce_n_e = smoothstep(0.36, 0.52, rum3(vec3(w.x, 3.0, w.z) * 0.46)), lunga = mix(0.25, 2.5, pow(rum3(vec3(w.x, 9.0, w.z) * 1.9), 1.7));
		if (VERTEX.y < 0.60) VERTEX.y = 0.60 + (VERTEX.y - 0.60) * ce_n_e * lunga;
		VERTEX.z -= 0.085 * (1.0 - ce_n_e);
	}
	ps = mat3(MODEL_MATRIX) * VERTEX;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	suo = VERTEX;
	sua_n = NORMAL;
	mio = INSTANCE_CUSTOM;
	if (mio.a == 0.0) mio.a = fract(dot(MODEL_MATRIX[3].xz, vec2(0.1371, 0.2917)));
	if (dot(mio.rgb, vec3(1.0)) < 0.001) mio.rgb = lume;
	al_pezzo = transpose(mat3(MODELVIEW_MATRIX));
}

float quanto_arriva(float d, float r) {
	float w = clamp(1.0 - (d / r) * (d / r), 0.0, 1.0);
	float k = d / (0.30 * r);
	return w * w / (1.0 + k * k);
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (fermo < 0.5 && (grande > 0.0 ? mi_copre_grande(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD, grande) : mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD))) discard;
	float lontano = -VERTEX.z;
	float pieghe = COLOR.r, spigolo = COLOR.b;
	// ogni materia è un guscio a parte: qui non si sfuma niente
	float luce = step(COLOR.g + COLOR.a, 0.5), resto = 1.0 - luce;
	float me = step(COLOR.g + 0.5, COLOR.a), ce = step(COLOR.a + 0.5, COLOR.g);
	float ve = step(0.5, min(UV2.x, UV2.y)) * resto, st = step(0.5, UV2.x) * (resto - ve), ca = step(0.5, UV2.y) * (resto - ve);
	float sasso = clamp(1.0 - me - ce - ve - st - ca - luce, 0.0, 1.0), fuso = max(me, sasso * bronzo);
	vec3 q = ps + mio.a * 40.0;
	vec3 n = normalize(nm);
	float nube = fbm3(q * 1.1), media = fbm3(q * 3.4 + 4.0), fine = rum3(q * 21.0);
	float da_vicino = smoothstep(13.0, 6.0, lontano);
	// la pietra dipinta, sui tre piani
	vec3 pesi = pow(abs(n), vec3(6.0));
	pesi /= pesi.x + pesi.y + pesi.z;
	vec3 w = q / lato_pelle;
	vec4 t = texture(pelle, w.zy) * pesi.x + texture(pelle, w.xz) * pesi.y + texture(pelle, w.xy) * pesi.z;
	vec3 c = pietra * (0.72 + 0.44 * nube) * (0.86 + 0.26 * media) * mix(vec3(1.0), t.rgb * 4.4, forza_pelle);
	c = mix(c, c * vec3(1.10, 1.0, 0.86), smoothstep(0.48, 0.70, media));
	float rilievo_mio = (t.a - 0.5) * 1.3 * forza_pelle * sasso, umido = 0.0;
	if (conci.x > 0.0) {
		vec2 k = corsi_uv > 0.5 ? UV : (abs(sua_n.z) > 0.7 ? suo.xy : vec2(suo.z, abs(suo.x) - 0.55 * suo.y));
		k = (k + 0.22 * vec2(rum3(q * 0.8), rum3(q * 0.8 + 9.0)) + 0.05 * vec2(media, fine)) / conci;
		k.x += fract(sin(floor(k.y) * 37.7 + mio.a * 9.0) * 437.5) * 3.0;
		k.x += 0.24 * sin(k.x * 2.4 + floor(k.y) * 1.7);                              // pietre lunghe e pietre corte, mai in fila
		vec2 casa = floor(k), m = min(fract(k), 1.0 - fract(k)) * conci;
		float caso = fract(sin(dot(casa, vec2(12.9898, 78.233)) + mio.a * 40.0) * 43758.5), tono = fract(caso * 57.31), d = min(m.x, m.y), sfuma = fwidth(d);
		float malta = smoothstep(0.004 - sfuma, 0.060 + sfuma, d);
		c *= (0.74 + 0.46 * caso) * mix(vec3(0.90, 0.98, 1.08), vec3(1.10, 1.0, 0.90), tono) * mix(mix(0.72, 0.40, smoothstep(40.0, 12.0, lontano)), 1.0, malta);
		rilievo_mio += (malta + 0.7 * caso) * 0.50;
	}
	// il montante di legno: quattro assi, le venature che girano attorno ai nodi, grigio dove è asciutto, nero e lucido dove l'acqua è risalita
	if (legno.r + legno.g + legno.b > 0.001) {
		float qui = sasso * smoothstep(legno_y.x, legno_y.x + 0.02, suo.y) * smoothstep(legno_y.y, legno_y.y - 0.02, suo.y);
		float u = (abs(n.z) > 0.6 ? suo.x : suo.z) / 0.205 + 0.5, asse = floor(u), giunta = min(fract(u), 1.0 - fract(u)) * 0.205;
		float caso = fract(sin(asse * 12.9 + mio.a * 78.2) * 437.5);
		vec2 k = vec2(suo.x + suo.z, suo.y + caso * 9.0);
		vec2 nodo = vec2(k.x - (asse + 0.02 + 0.2 * caso) * 0.205, fract(k.y / 1.7) * 1.7 - 0.85);
		float piega_v = 0.045 * exp(-dot(nodo * vec2(9.0, 3.2), nodo * vec2(9.0, 3.2))) * sign(nodo.x);
		float anelli = 0.5 + 0.5 * sin((k.x + piega_v + 0.110 * rum3(vec3(k * vec2(5.0, 0.55), caso * 7.0))) * 118.0);
		float fibra = rum3(vec3((k.x + piega_v) * 60.0, k.y * 2.3, caso * 31.0));
		float crepa = smoothstep(0.72, 0.80, rum3(vec3(k.x * 30.0, k.y * 0.9, caso * 17.0)));
		vec3 l = legno * (0.72 + 0.40 * caso) * mix(1.0, 0.76 + 0.36 * anelli, 0.25 + 0.75 * da_vicino) * (0.74 + 0.48 * fibra);
		l = mix(l, vec3(dot(l, vec3(0.33))) * vec3(1.18, 1.16, 1.12), 0.45 + 0.3 * media);
		umido = smoothstep(1.55, 0.45, suo.y + 0.55 * (nube - 0.5) + 0.25 * (fibra - 0.5));
		l = mix(l, l * vec3(0.40, 0.46, 0.41) + vec3(0.006, 0.014, 0.008), umido);
		float buio = max(crepa * 0.8, smoothstep(0.011, 0.004, giunta));
		l *= 1.0 - 0.72 * buio;
		c = mix(c, l, qui);
		umido *= qui;
		rilievo_mio = mix(rilievo_mio, (anelli * 0.20 + fibra * 0.5 - buio * 1.6) * 0.55 * da_vicino, qui);
	}
	// le stoffe: ognuno ha la sua; stese a pennellate lunghe come le pieghe, schiarite dove la piega sporge, con un orlo ricamato in basso
	float pennello = st + ve > 0.5 ? fbm3(vec3(q.x * 7.0, q.y * 1.6, q.z * 7.0)) : 0.5;
	vec3 manto = manti[0];
	float steso = 0.0;
	if (st > 0.01) {
		int io = 0;
		float vicino = 1e6;
		for (int i = 0; i < quanti_chi; i++) {
			vec4 k = chi[i];
			float sua = k.w < -10.0 ? -k.w - 10.0 : abs(k.w), d = k.w > 0.0 ? length(suo.xz - k.xz) / sua : abs(suo.y - k.y - 0.12 * sua) / sua;
			if (d < vicino) { vicino = d; io = i; }
		}
		float caso = fract(sin(float(io) * 71.7 + mio.a * 311.0) * 91.3);
		manto = manti[int(caso * 5.99)];
		float logora = smoothstep(0.46, 0.86, spigolo) * (0.45 + 0.55 * media);
		manto = mix(manto, mix(manto, vec3(dot(manto, vec3(0.34))), 0.45) * 1.55 + vec3(0.055, 0.050, 0.044), logora);
		if (quanti_chi > 0) {                                                        // il ricamo: palpebre chiuse, filo d'oro consumato (in piedi gira attorno all'orlo, da sdraiati corre sul telo che pende)
			vec4 k = chi[io];
			float sua = k.w < -10.0 ? -k.w - 10.0 : abs(k.w);
			steso = 1.0 - step(0.0, k.w);
			float h = (suo.y - k.y) / sua + mix(-0.150, 0.330, steso), giro = mix(atan(suo.x - k.x, suo.z - k.z) * 0.36, suo.x / sua, steso);
			vec2 r = vec2((fract(giro / 0.078) - 0.5) * 0.078, h);
			float filo = max(smoothstep(0.0062, 0.0030, abs(r.y - 11.0 * r.x * r.x + 0.010)) * step(abs(r.x), 0.031), smoothstep(0.0055, 0.0030, length(r - vec2(0.0, 0.020))));
			filo = max(filo, smoothstep(0.0040, 0.0018, abs(abs(h - 0.002) - 0.040)));
			manto = mix(manto, metallo * 0.85, filo * smoothstep(0.30, 0.55, media + 0.25 * fine) * smoothstep(11.0, 5.0, lontano) * 0.9);
		}
	}
	vec3 tinta = manto * st + veste * ve + carne * ca + metallo * me + cera * ce;
	tinta *= mix(1.0, (0.62 + 0.66 * pennello) * (0.80 + 0.36 * nube) * (0.94 + 0.12 * fine), clamp(st + ve, 0.0, 1.0)) * mix(1.0, 0.92 + 0.14 * media, ca);
	tinta = mix(tinta, tinta * vec3(0.96, 0.90, 0.78), ce * smoothstep(0.40, 0.75, media) * 0.7);
	c = c * sasso + tinta;
	// il metallo vecchio: bruno e opaco dove è piatto, scoperto e chiaro sugli spigoli e dove l'hanno toccato
	c *= mix(vec3(1.0), mix(vec3(0.38, 0.40, 0.44), vec3(1.22, 1.18, 1.10), smoothstep(0.34, 0.86, spigolo + 0.42 * (media - 0.5) + 0.12 * (fine - 0.5))), me);
	float patina = fuso * clamp(smoothstep(0.42, 0.72, media) * 0.8 + smoothstep(0.75, 0.25, pieghe) * 0.6, 0.0, 1.0) * verderame;
	c = mix(c, ossido * (0.7 + 0.5 * nube), patina * 0.8);
	c = mix(c, c * 1.38 + 0.03 * sasso, smoothstep(0.42, 0.90, spigolo) * (0.35 + 0.65 * media) * (1.0 - st));
	float posa = smoothstep(0.12, 0.80, n.y + 0.35 * (media - 0.5)) * (0.50 + 0.80 * media) * quanta_polvere * smoothstep(0.15, 0.60, pieghe) * clamp(st * mix(0.42, 0.10, steso) + ve * 0.25 + sasso * 0.7 + me * 0.45 + ce * 0.12, 0.0, 1.0);          // (chi è sdraiato guarda tutto in su: con la polvere delle spalle addosso pareva nudo)
	c = mix(c, polvere * (0.75 + 0.45 * nube), clamp(posa, 0.0, 0.85));
	// le pieghe: fredde nella pietra e nelle stoffe, calde nella cera, scure e nette nei volti (la riga delle palpebre e della bocca)
	vec3 fondo = mix(mix(vec3(0.24, 0.24, 0.32), vec3(0.44, 0.35, 0.27), ce), vec3(0.20, 0.11, 0.10), ca);
	c *= mix(fondo, vec3(1.0), smoothstep(mix(0.08, 0.26, max(ca, ce * 0.6)), mix(0.80, 0.94, max(ca, ce)), pieghe));
	if (ghirlanda > 0.0)                                              // dove non c'è un cero vicino la cera è vecchia, grigia, e resta nell'ombra
		c *= mix(vec3(1.0), mix(vec3(0.20, 0.20, 0.23), vec3(1.0), smoothstep(0.03, 0.34, dot(texture(chiarore, (mondo.xz - chiarore_dove.xy) / chiarore_dove.zw).rgb, vec3(0.34)))), ce);
	ALBEDO = c;
	float liscia = lucida * sasso;
	ROUGHNESS = mix(mix(mix(0.92, 0.36, max(liscia, umido * 0.8)), mix(0.38, 0.85, patina), fuso), 0.46, max(ce, ca * 0.7));
	METALLIC = fuso * 0.45 * (1.0 - patina) * (1.0 - 0.6 * opaco);
	SPECULAR = 0.30 * (1.0 - 0.7 * opaco);
	ROUGHNESS = mix(ROUGHNESS, 0.95, opaco);
	NORMAL = rilievo(NORMAL, VERTEX, (media * 0.45 + fine * 0.12) * (sasso * (1.0 - step(0.001, legno.r)) + 0.4 * (st + ve)) + (fine * 0.10 + pennello * 0.5) * (st + ve) * da_vicino + rilievo_mio, 0.026);
	// il lume
	vec3 ns = normalize(al_pezzo * NORMAL), vs = normalize(al_pezzo * VIEW);
	float passa = 0.42 * ce + 0.12 * ca + 0.10 * (st + ve);           // la cera e l'alabastro si lasciano attraversare
	float dritta = 0.0, lampo = 0.0, dentro = 0.0;
	for (int i = 0; i < quante; i++) {
		vec3 l = fiamme[i].xyz - suo;
		float d = length(l);
		l /= max(d, 0.001);
		float a = quanto_arriva(d, fiamme[i].w), nl = dot(ns, l);
		dritta += a * (clamp(nl * 0.85 + 0.15, 0.0, 1.0) + passa * clamp(0.6 - nl * 0.4, 0.0, 1.0));
		lampo += a * pow(clamp(dot(ns, normalize(l + vs)), 0.0, 1.0), 38.0) * step(0.0, nl);
		dentro += exp(-d * 5.5);
	}
	float seme = mio.a * 40.0;
	float trema = 0.90 + (0.06 * sin(TIME * 7.3 + seme) + 0.04 * sin(TIME * 17.0 + seme * 3.0) + 0.05 * sin(TIME * 1.1 + seme * 2.0)) * tremolio;
	vec3 arriva = mio.rgb * trema;
	arriva = mix(arriva, vec3(dot(arriva, vec3(0.42, 0.42, 0.16))) * vec3(1.06, 1.0, 0.88), 0.66 * ce);          // la cera resta avorio anche sotto una fiamma arancio
	float quanta = dritta * potenza * UV.x + UV.y * rimbalzo * (0.35 + 0.65 * pieghe);
	quanta /= 1.0 + quanta * 0.20;                                    // vicino alla fiamma non si brucia: le forme restano
	EMISSION = (c + 0.006) * arriva * quanta + c * notte * velo * (0.35 + 0.65 * pieghe) * (0.55 + 0.45 * clamp(dot(n, vec3(-0.62, 0.60, 0.50)), 0.0, 1.0));
	EMISSION += c * mix(arriva, vec3(1.0, 0.46, 0.17) * trema, 0.55) * dentro * ce * 2.3;                          // sotto la fiamma il cero è acceso dentro
	EMISSION += arriva * lampo * (1.0 - 0.85 * opaco) * UV.x * (fuso * 1.6 * c * 2.0 * (1.0 - 0.7 * patina) + ce * 0.30 + ca * 0.16 + liscia * 0.9 + umido * 0.25);
	float in_alto = smoothstep(sopra - 0.3, sopra + 0.5, suo.y);
	if (dal_basso > 0.0)
		EMISSION += in_alto * c * texture(chiarore, (mondo.xz - chiarore_dove.xy) / chiarore_dove.zw).rgb * dal_basso * (0.30 + 0.70 * clamp(0.35 - 0.65 * n.y, 0.0, 1.0)) * (0.35 + 0.65 * pieghe) * (scende > 0.0 ? exp(-max(mondo.y, 0.0) / scende) : 1.0);
	if (quanto_filo > 0.0)
		EMISSION += in_alto * freddo * quanto_filo * resto * (0.35 + 0.65 * nube) * (smoothstep(0.66, 0.92, spigolo) * 0.55 + 0.45 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0));
	// la carta delle lanterne: accesa nel mezzo, più scura e più calda verso l'orlo; ognuna può avere una tinta sua (le UV2, che qui non dicono altro)
	float mezzo = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.8);
	float occhi = step(0.9, min(UV2.x, UV2.y));
	vec3 carta = mix(mix(mix(mio.rgb, vec3(1.0, 0.30, 0.10), UV2.x * 0.75), vec3(0.35, 1.0, 0.62), UV2.y * 0.65), iride, occhi);
	float sfuma_ = mix(carta_sfuma, 0.97, occhi), accesa = 1.0 - sfuma_ + sfuma_ * pieghe;            // (l'iride: raggi, chiari vicino alla pupilla e spenti all'orlo)
	carta = pow(carta, vec3(1.0 + 1.8 * max(sfuma_ - 0.45, 0.0) * (1.6 - pieghe)));
	if (stecche > 0.0) {                                              // il bambù fa ombra, e fra una stecca e l'altra la carta è un poco rientrata
		float a = abs(fract(suo.y / stecche + 0.13) - 0.5) * 2.0, largo = fwidth(suo.y / stecche) * 2.0;
		accesa *= mix(1.0, mix(1.10, 0.40, smoothstep(0.62 - largo, 0.94 + largo * 0.3, a)), clamp(1.6 - largo * 2.2, 0.0, 1.0)) * (0.82 + 0.36 * media);
	}
	vec3 splende = mix(carta * carta * 0.28 * carta_forte, carta * carta_forte, mezzo) * trema * accesa;
	if (brace > 0.0) {
		float crosta = smoothstep(0.40, 0.60, fbm3(ps * 8.0) + 0.26 * n.y - 0.13), respira = 0.62 + 0.38 * sin(TIME * 0.8 + 5.0 * rum3(ps * 1.7));
		splende = mix(mio.rgb * vec3(1.0, 0.60, 0.45) * (1.5 + 1.3 * respira), vec3(0.020, 0.012, 0.012) + mio.rgb * vec3(1.0, 0.5, 0.3) * 0.16 * respira, crosta) * mix(1.0, 0.55 + 0.6 * nube, 0.5);
	}
	EMISSION = mix(EMISSION, splende, luce);
	ALBEDO *= 1.0 - luce;
}

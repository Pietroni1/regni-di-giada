// Il disegno dei guerrieri vuoti e dei capi scolpiti: chi lo include ha già incluso cotto_comune.gdshaderinc e ha detto qual è la sua pelle (`#define PELLE pelle_…`).
// Prima la pelle; poi, uguali per tutti, la polvere, le crepe che si aprono con le ferite, gli spigoli, la fuliggine e la brace che si vede dentro.
void fragment() {
	int mat = int(che.x + 0.5), parte = int(che.y + 0.5);
	float pieghe = COLOR.r, dentro = step(0.5, COLOR.g), spigolo = COLOR.b, fumo = 1.0 - COLOR.a;
	vec3 q = pf + suo * vec3(17.0, 5.0, 11.0);
	float passo = 0.85 * max(length(dFdx(pf)), length(dFdy(pf)));       // metri che copre un punto dello schermo
	float vicino = 1.0 - smoothstep(0.0045, 0.013, passo);
	float grande = fbm3(q * 3.2);
	float media = fbm3(q * 11.0 + 4.0);
	float fine = rum3(q * 95.0);
	Punto o = Punto(pf, nf, q, mat, parte, pieghe, spigolo, grande, media, fine, passo, vicino, dentro);
	Pelle s = Pelle(nudo * (0.70 + 0.60 * grande) * (0.86 + 0.28 * media), 0.0, 0.90, 0.0, vec3(0.0), materia == 1 ? 0.26 : 0.46, 1.0, materia == 0 ? 0.75 : 0.2, 0.28, vec3(-1.0));
	PELLE(o, s);
	vec3 c = s.c;
	float h = s.h, ruvida = s.ruvida, met = s.met;
	// ------------------------------------------------ la polvere dei secoli: sulle spalle, sulla testa, sui piedi, in cima a ogni piastra
	float posata = smoothstep(0.42, 0.98, nf.y + 0.50 * (media - 0.5)) * smoothstep(0.34, 0.66, grande + 0.18 * fine) + 0.14 * smoothstep(0.55, 0.72, fbm3(q * 4.3 + 31.0));
	posata = clamp(posata, 0.0, 1.0) * s.polvere * (1.0 - fumo);
	c = mix(c, polvere * vec3(0.50, 0.46, 0.42) * (0.70 + 0.60 * fine), posata * 0.85);
	ruvida = mix(ruvida, 0.95, posata);
	met *= 1.0 - posata;
	// ------------------------------------------------ le crepe vecchie: piccole, a schegge, raccolte in poche zone (diverse da uno all'altro; mai più di mezzo corpo), si aprono sul fuoco
	vec2 v = celle3(q * 5.2 + 0.55 * vec3(rum3(q * 9.0), rum3(q * 9.0 + 5.0), rum3(q * 9.0 + 11.0)));
	float rotto = min(crepe, 1.0) * s.crepe, acceso = accese;
	float dove = smoothstep(0.56, 0.68, fbm3(q * 2.6 + 21.0) + 0.12 * (crepe - 0.5)), apre = 0.020 * mix(0.40, 1.80, rum3(q * 6.0 + 50.0));
	// e quelle dei colpi presi: poche, larghe, che si interrompono e si ramificano solo lì accanto. Più è ferito, più sono e più ci passa il fuoco: la forma sotto si deve
	// sempre leggere (un reticolo fitto dappertutto pareva il manto di una giraffa)
	float taglio = 0.0, bagliore = 0.0;
	if (ferite > 0.01) {
		vec2 g = celle3(q * 2.3 + 0.80 * vec3(rum3(q * 4.6 + 2.0), rum3(q * 4.6 + 7.0), rum3(q * 4.6 + 13.0)) + 0.16 * vec3(rum3(q * 19.0), rum3(q * 19.0 + 5.0), 0.0));
		float ce = smoothstep(0.0, 0.16, rum3(q * 3.3 + 70.0) - mix(0.76, 0.26, ferite)) * s.crepe;
		float larga = (0.022 + 0.034 * ferite) * mix(0.35, 1.45, rum3(q * 8.0 + 30.0)) * ce, vista = max(larga, passo * 4.2);
		taglio = smoothstep(vista, vista * 0.25, g.x) * step(0.004, larga) * larga / vista;
		bagliore = exp(-g.x * 8.0) * ce;
		float rami = smoothstep(0.34, 0.10, g.x) * ce * smoothstep(0.25, 0.90, ferite);
		dove = max(dove, rami);
		rotto = max(rotto, rami * 0.9);
		acceso = max(acceso, rami);
		h += (0.0045 * (g.y - 0.5) - 0.0060 * taglio) * ce * vicino;
	}
	float largo = max(apre, passo * 7.0);
	float crepa = smoothstep(largo, 0.0, v.x) * dove * rotto * (apre / largo);
	float alone = exp(-v.x * 11.0) * dove * rotto;
	c *= 1.0 - 0.80 * max(crepa, taglio);
	h -= 0.0030 * crepa * vicino;
	h += 0.0010 * (v.y - 0.5) * dove * rotto;
	// spigoli consumati e fondo delle pieghe
	c = mix(c, mix(c, nudo, s.nuda) * 1.28 + 0.015, smoothstep(0.42, 0.95, spigolo) * (0.25 + 0.6 * media));
	c *= mix(vec3(0.26, 0.24, 0.30), vec3(1.0), smoothstep(0.02, 0.80, pieghe));
	c = metallo_vecchio(c, met, spigolo, media, fine, nf.y);
	c = tinta_vecchia(c, 0.070);
	c *= mix(1.0, 0.20, fumo * fumo);
	// ------------------------------------------------ la brace: quello che si vede dentro
	float battito = 0.86 + 0.14 * sin(TIME * 1.9 + suo * 40.0);
	float fondo = 1.0 - pieghe;
	float brucia = clamp(0.26 + 0.90 * fondo + 0.75 * (fbm3(pf * 13.0 + vec3(0.0, -TIME * 0.16, suo * 9.0)) - 0.5) + 0.30 * (rum3(pf * 42.0 - vec3(0.0, TIME * 0.35, 0.0)) - 0.5) - 0.55 * fumo, 0.0, 1.0);
	if (parte == 8) brucia *= mix(1.15, 0.22, smoothstep(2.09, 2.31, pf.y + 0.05 * (media - 0.5)));                         // nella testa il fuoco sta in fondo, al collo: il cranio è buio
	vec3 carbone = mix(brace * vec3(0.10, 0.04, 0.04), brace * vec3(1.0, 0.78, 0.60), smoothstep(0.08, 0.55, brucia));
	carbone = mix(carbone, brace * 1.25 + vec3(0.30, 0.26, 0.12), smoothstep(0.55, 1.0, brucia));
	if (s.fuoco.r >= 0.0) carbone = s.fuoco;
	ALBEDO = mix(clamp(c, 0.0, 1.0), vec3(0.02), dentro);
	METALLIC = met * (1.0 - dentro);
	ROUGHNESS = mix(ruvida, 1.0, max(dentro, fumo));
	SPECULAR = s.lucido;
	NORMAL = rilievo(NORMAL, VERTEX, h * (1.0 - dentro), 1.0);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float viva = fuoco * forza * battito;
	float riflesso = mix(0.12, 1.0, smoothstep(0.12, 0.78, brucia + 0.40 * media));                     // sulla fuliggine la brace si riflette a chiazze che tremano: uguale dappertutto, l'interno di una veste pareva un cartone rosso
	EMISSION = carbone * dentro * viva * mix(1.9, 2.6, notte)
		+ (1.0 - dentro) * (s.luce * viva + brace * viva * (acceso * (crepa * 2.6 + alone * mix(0.10, 0.26, notte)) + taglio * 3.0 + bagliore * mix(0.10, 0.30, notte) + (c + 0.02) * fumo * fumo * mix(0.30, 0.80, notte) * riflesso)
			+ vec3(0.34, 0.28, 0.13) * viva * taglio * taglio
			+ mix(vec3(0.32, 0.42, 0.85), brace, 0.18) * bordo * notte * 0.20 * (0.3 + 0.7 * pieghe));
}

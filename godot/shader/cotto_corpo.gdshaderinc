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
	c = mix(c, polvere * (0.78 + 0.34 * fine), posata);
	ruvida = mix(ruvida, 0.95, posata);
	met *= 1.0 - posata;
	// ------------------------------------------------ crepe a schegge: si aprono sul fuoco quando c'è
	vec2 v = celle3(q * 5.2 + 0.55 * vec3(rum3(q * 9.0), rum3(q * 9.0 + 5.0), rum3(q * 9.0 + 11.0)));
	float rotto = max(crepe, ferite * 1.15) * s.crepe, acceso = max(accese, smoothstep(0.15, 0.85, ferite) * 1.1);
	float dove = smoothstep(0.50, 0.66, fbm3(q * 2.6 + 21.0) + 0.22 * (crepe - 0.5) + 0.30 * ferite);
	float apre = (0.020 + 0.022 * ferite) * mix(0.40, 1.80, rum3(q * 6.0 + 50.0)), largo = max(apre, passo * 9.0);
	float crepa = smoothstep(largo, 0.0, v.x) * dove * rotto * (apre / largo);
	float alone = exp(-v.x * 11.0) * dove * rotto;
	c *= 1.0 - 0.80 * crepa;
	h -= 0.0030 * crepa * vicino;
	h += (0.0010 + 0.0030 * ferite) * (v.y - 0.5) * dove * rotto;
	// spigoli consumati e fondo delle pieghe
	c = mix(c, mix(c, nudo, s.nuda) * 1.28 + 0.015, smoothstep(0.42, 0.95, spigolo) * (0.25 + 0.6 * media));
	c *= mix(vec3(0.26, 0.24, 0.30), vec3(1.0), smoothstep(0.02, 0.80, pieghe));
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
	EMISSION = carbone * dentro * viva * mix(1.9, 2.6, notte)
		+ (1.0 - dentro) * (s.luce * viva + brace * viva * (acceso * (crepa * 2.6 + alone * mix(0.10, 0.26, notte)) + (c + 0.02) * fumo * fumo * mix(0.30, 0.80, notte))
			+ mix(vec3(0.32, 0.42, 0.85), brace, 0.18) * bordo * notte * 0.20 * (0.3 + 0.7 * pieghe));
}

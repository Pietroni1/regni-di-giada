shader_type spatial;
// I guerrieri vuoti (tools/effetti/terrecotte.py): coccio dipinto che si scrosta, bronzo con la patina, arenaria mangiata dal vento. Dentro, la brace.
// Colori dei vertici: R = quanta luce arriva nelle pieghe, G = 1 dentro al vuoto (la brace), B = spigolo, A = 1 - fuliggine. UV = (materiale, parte del corpo).
// CUSTOM0 e CUSTOM1: dove sta il punto, e da che parte guarda, nella posa a braccia aperte (Mostri._da_ferma). Tutto il disegno si calcola lì: resta fermo addosso
// quando si muovono, e i cocci che cadono (cocci.gd) tengono quello che avevano.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"

uniform int materia = 0;                                            // 0 argilla dipinta, 1 bronzo, 2 arenaria, 3 crosta di lava
uniform vec3 nudo : source_color = vec3(0.62, 0.44, 0.34);          // la materia sotto la pittura
uniform vec3 stoffa : source_color = vec3(0.66, 0.20, 0.15);
uniform vec3 piastre : source_color = vec3(0.29, 0.255, 0.27);
uniform vec3 cuoio : source_color = vec3(0.27, 0.235, 0.225);      // capelli, cinture
uniform vec3 borchie : source_color = vec3(0.80, 0.66, 0.40);
uniform vec3 laccio : source_color = vec3(0.78, 0.36, 0.22);
uniform vec3 polvere : source_color = vec3(0.66, 0.57, 0.47);       // quella che si è posata mentre stavano fermi
uniform float pittura = 0.62;                                       // quanta ne resta
uniform vec3 brace : source_color = vec3(1.0, 0.33, 0.06);
uniform float forza = 1.0;
uniform float crepe = 0.6;                                          // quante crepe
uniform float accese = 0.0;                                         // nelle crepe si vede il fuoco
uniform float patina = 0.6;                                         // bronzo: quanto verderame
global uniform float notte;
instance uniform float fuoco = 1.0;                                 // si spegne quando cade
instance uniform float ferite = 0.0;                                 // quanta vita ha perso: le crepe si moltiplicano e si accendono
instance uniform float suo = 0.0;                                   // 0…1: ognuno è scrostato a modo suo
instance uniform vec4 veste = vec4(0.0);                            // un'altra tinta per la stoffa (a = quanta)

varying vec3 pf;
varying vec3 nf;
varying vec2 che;

void vertex() {
	pf = CUSTOM0.xyz;
	nf = CUSTOM1.xyz;
	che = UV;
}

// Bordo fra celle di Voronoi nello spazio: x = distanza dal bordo, y = un numero della cella.
vec2 celle3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0, id = 0.0;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 g = vec3(float(x), float(y), float(z)), k = i + g;
		vec3 o = fract(sin(vec3(dot(k, vec3(12.9898, 78.233, 37.719)), dot(k, vec3(39.346, 11.135, 83.155)), dot(k, vec3(73.156, 52.235, 9.151)))) * 43758.5453);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = o.x; } else if (d < d2) d2 = d;
	}
	return vec2(d2 - d1, id);
}

// La piastrina della corazza sotto questo punto: dove cade dentro di lei (0…1, la y verso l'orlo), quale è, e i suoi lati in metri. Sono gli stessi conti con cui
// terrecotte.py fa i gradini fra una fila e l'altra.
vec2 piastra(int parte, vec3 p, out vec2 quale, out vec2 lati) {
	const float GIRO = 0.1591549;
	vec2 u;
	if (parte == 0) { u = vec2(atan(p.x, p.z + 0.024) * GIRO * 24.0, (1.90 - p.y) / 0.066); lati = vec2(0.060, 0.066); }
	else if (parte == 2) { u = vec2(atan(p.x, p.z + 0.040) * GIRO * 24.0, (1.24 - p.y) / 0.066); lati = vec2(0.072, 0.066); }
	else if (parte == 3) { u = vec2(p.x / 0.196 * 3.0 + 0.5, (1.30 - p.y) / 0.062); lati = vec2(0.065, 0.062); }
	else if (parte == 1) { u = vec2(atan(p.z + 0.088, p.y - 1.880) * GIRO * 16.0, (abs(p.x) - 0.232) / 0.072); lati = vec2(0.056, 0.072); }
	else { u = vec2(atan(p.z + 0.090, p.y - 1.892) * GIRO * 12.0, (abs(p.x) - 0.71) / 0.060); lati = vec2(0.040, 0.060); }
	quale = floor(u);
	return u - quale;
}

void fragment() {
	int mat = int(che.x + 0.5), parte = int(che.y + 0.5);
	float pieghe = COLOR.r, dentro = step(0.5, COLOR.g), spigolo = COLOR.b, fumo = 1.0 - COLOR.a;
	vec3 q = pf + suo * vec3(17.0, 5.0, 11.0);
	float passo = 0.85 * max(length(dFdx(pf)), length(dFdy(pf)));       // metri che copre un punto dello schermo
	float vicino = 1.0 - smoothstep(0.0045, 0.013, passo);
	float grande = fbm3(q * 3.2);
	float media = fbm3(q * 11.0 + 4.0);
	float fine = rum3(q * 95.0);
	float h = 0.0;                                                     // il rilievo, in metri
	vec3 c = nudo * (0.70 + 0.60 * grande) * (0.86 + 0.28 * media);
	float ruvida = 0.90, met = 0.0;
	// ------------------------------------------------ la materia nuda
	if (materia == 0) {
		c = mix(c, c * vec3(0.50, 0.46, 0.50), smoothstep(0.52, 0.72, fbm3(q * 2.0 + 9.0)) * 0.75);                 // le nuvole del forno
		c = mix(c, c * vec3(1.20, 1.08, 0.92), smoothstep(0.55, 0.75, media));
		if (mat < 2) {                                                                                              // il pettine del vasaio: solo sull'argilla, e solo da vicino
			h += 0.00035 * sin(pf.y * 900.0 + 6.0 * rum3(q * 14.0)) * smoothstep(0.50, 0.62, rum3(q * 5.0 + 2.0)) * (1.0 - smoothstep(0.0008, 0.0022, passo));
		}
	} else if (materia == 1) {
		c = mix(c, c * vec3(0.62, 0.60, 0.66), smoothstep(0.35, 0.65, media) * 0.5);
	} else if (materia == 3) {
		float grumi = fbm3(q * 17.0 + 2.0), bolle = rum3(q * 52.0);                                                  // grumi, bolle, e il vetro dov'è gelata in fretta
		c = nudo * (0.50 + 0.85 * grumi) * (0.84 + 0.32 * bolle);
		c = mix(c, c * vec3(1.45, 1.02, 0.88), smoothstep(0.50, 0.80, media));
		ruvida = 0.86 - 0.42 * smoothstep(0.52, 0.72, fbm3(q * 6.0 + 13.0));
		h += 0.0085 * grumi + 0.0024 * bolle * vicino;
	} else {
		float strato = rum(vec2(pf.y * 34.0 + 2.6 * (grande - 0.5), suo * 9.0)), sottile = rum(vec2(pf.y * 150.0 + 3.0 * media, 3.0));
		c *= 0.80 + 0.34 * strato + 0.12 * sottile;
		c = mix(c, c * vec3(1.12, 0.84, 0.66), smoothstep(0.55, 0.80, strato) * 0.6);
		h += 0.0022 * strato + 0.0008 * sottile * vicino;
	}
	c *= 0.93 + 0.13 * fine;
	h += 0.0006 * fine * vicino + 0.0014 * media;
	// ------------------------------------------------ la corazza: piastrine legate, una fila sull'altra
	vec2 numero = vec2(0.0), lati = vec2(0.06);
	float cordino = 0.0, ombra_fila = 1.0, manca = 0.0, caso = 0.5;
	if (mat == 2 && parte < 5) {
		vec2 f = piastra(parte, pf, numero, lati);
		caso = fract(sin(dot(numero + float(parte) * 7.0 + floor(suo * 50.0), vec2(127.1, 311.7))) * 43758.5453);
		vec2 orlo = min(f, 1.0 - f) * lati;
		float fuga = smoothstep(0.0032 + passo * 0.7, 0.0, orlo.x) * 0.0045 / (0.0045 + passo);
		float a_botte = 1.0 - pow(abs(f.x * 2.0 - 1.0), 4.0);
		h += 0.0040 * a_botte * vicino - 0.0040 * fuga * vicino + 0.0022 * (caso - 0.5) * vicino;
		ombra_fila = mix(0.40, 1.0, smoothstep(0.0, 0.26, f.y)) * (1.0 - 0.65 * fuga);
		// i lacci: due cordini per piastra, e il chiodo in basso
		vec2 m = vec2((abs(f.x - 0.5) - 0.24) * lati.x, (f.y - 0.45) * lati.y);
		float d = length(vec2(m.x, max(abs(m.y) - 0.0095, 0.0))) - 0.0044;
		cordino = smoothstep(passo * 0.8, -passo * 0.8, d) * step(0.10, caso) * vicino * (materia == 1 ? 0.0 : 1.0);
		h += 0.0030 * smoothstep(0.0025, -0.0040, d) * step(0.10, caso) * vicino;
		float chiodo = length(vec2((f.x - 0.5) * lati.x, (f.y - 0.80) * lati.y)) - 0.0062;
		h += 0.0032 * smoothstep(0.0020, -0.0050, chiodo) * vicino;
		manca = step(caso, 0.055);                                       // qualcuna è saltata: resta la sede, scura
		h -= 0.0060 * manca * vicino;
	}
	// ------------------------------------------------ la pittura, dove ha tenuto
	vec3 tinta = nudo;
	float tiene = pittura;
	if (mat == 1) { tinta = mix(stoffa, veste.rgb, veste.a); }
	else if (mat == 2) { tinta = piastre * (0.75 + 0.6 * caso); tiene += 0.10; }
	else if (mat == 3) { tinta = cuoio; tiene += 0.14; }
	else if (mat == 0) { tinta = nudo * vec3(1.35, 1.30, 1.20) + 0.05; tiene -= 0.34; }
	if (materia == 0 && mat != 4) {
		// la pittura non sbiadisce a macchie tonde: salta a scaglie, con gli spigoli
		float scaglia = vicino > 0.02 ? celle3(q * 34.0 + 1.2 * media).y - 0.5 : 0.0;
		float squama = fbm3(q * 7.5 + 3.0) * 0.86 + rum3(q * 33.0) * 0.14 + 0.17 * scaglia * vicino + 0.16 * (1.0 - pieghe) - 0.24 * smoothstep(0.35, 0.9, spigolo);
		float soglia = 0.80 - tiene * 0.62, orlo = 0.005 + passo * 1.5;
		float su = smoothstep(soglia - orlo, soglia + orlo, squama);
		float labbro = smoothstep(soglia - 0.028, soglia, squama) * (1.0 - su);                                      // il gesso bianco che spunta sotto la pittura
		vec3 pelle = tinta * (0.72 + 0.55 * media) * (0.90 + 0.18 * fine);
		pelle = mix(pelle, pelle * 1.5 + 0.02, smoothstep(0.60, 0.80, rum3(q * vec3(5.0, 26.0, 5.0))) * 0.35);       // sbiadita a strisce, dov'è colata l'acqua
		c = mix(c, vec3(0.56, 0.49, 0.41) * (0.8 + 0.3 * media), labbro * 0.45 * smoothstep(0.35, 0.60, rum3(q * 21.0 + 5.0)));
		c = mix(c, pelle, su);
		h += 0.0011 * su;
		ruvida = mix(ruvida, mat == 2 ? 0.52 : 0.78, su);
	} else if (materia == 1) {
		// il bronzo: lucido dove si tocca, verde nelle pieghe; le fasce portano una greca a spirale
		vec3 cb = mat == 4 ? borchie : (mat == 1 ? nudo * vec3(0.62, 0.56, 0.52) : (mat == 3 ? cuoio : c));
		if (mat == 1) {
			vec2 s = fract(vec2(atan(pf.x, pf.z + 0.03) * 6.0, pf.y * 27.0)) * 2.0 - 1.0;
			float spira = fract(max(abs(s.x), abs(s.y)) * 2.5 - atan(s.y, s.x) * 0.1591549), si_legge = 1.0 - smoothstep(0.0014, 0.0036, passo);          // (da lontano sfrigola)
			float solco = smoothstep(0.30, 0.45, spira) * smoothstep(0.95, 0.80, spira);
			h -= 0.0020 * solco * si_legge;
			cb *= 1.0 - mix(0.18, 0.45 * solco, si_legge);
		}
		float verde = clamp(smoothstep(0.42, 0.70, fbm3(q * 5.0 + 3.0)) * 0.9 + smoothstep(0.70, 0.25, pieghe) * 0.75 - 0.6 * smoothstep(0.35, 0.8, spigolo), 0.0, 1.0) * patina * (mat == 4 ? 0.35 : 1.0);
		c = mix(cb * (0.8 + 0.4 * media), mix(vec3(0.12, 0.32, 0.27), vec3(0.26, 0.50, 0.42), media) * (0.8 + 0.3 * fine), verde);
		met = mix(mat == 4 ? 0.55 : 0.72, 0.05, verde);
		ruvida = mix(0.36, 0.86, verde);
		h += 0.0012 * verde * media;
	} else if (materia == 2 && mat != 4) {
		// l'arenaria: la pittura è rimasta dove il vento non arriva, sbiadita a fasce; la sabbia si posa sui ripiani
		float resta = smoothstep(0.50, 0.68, fbm3(q * 6.0) * 0.8 + 0.46 * (1.0 - pieghe) + 0.10 * rum3(q * vec3(6.0, 40.0, 6.0)) + 0.42 * (tiene - 0.5) - 0.30 * smoothstep(0.35, 0.9, spigolo) + (mat == 1 ? 0.20 : 0.0));
		c = mix(c, mix(tinta, nudo, 0.14) * (0.78 + 0.66 * media), resta * (mat == 0 ? 0.0 : 0.88));
		c = mix(c, nudo * vec3(1.12, 1.02, 0.90), smoothstep(0.55, 0.95, nf.y) * 0.30);
	}
	if (mat == 4 && materia != 1) {
		c = borchie * (0.65 + 0.6 * media);
		float ossido = smoothstep(0.45, 0.65, fbm3(q * 14.0)) * min(0.7, patina * 1.2);
		c = mix(c, vec3(0.15, 0.36, 0.30), ossido);
		met = mix(0.70, 0.05, ossido);
		ruvida = mix(0.38, 0.85, ossido);
	}
	c = mix(c, mix(laccio, veste.rgb * 1.7 + 0.03, veste.a * 0.65) * (0.7 + 0.5 * media), cordino * (1.0 - manca) * smoothstep(0.20, 0.45, media + 0.2));
	c = mix(c, nudo * 0.35, manca * 0.8);
	c *= ombra_fila;
	// ------------------------------------------------ la polvere dei secoli: sulle spalle, sulla testa, sui piedi, in cima a ogni piastra
	float posata = smoothstep(0.42, 0.98, nf.y + 0.50 * (media - 0.5)) * smoothstep(0.34, 0.66, grande + 0.18 * fine) + 0.14 * smoothstep(0.55, 0.72, fbm3(q * 4.3 + 31.0));
	posata = clamp(posata, 0.0, 1.0) * (materia == 1 ? 0.26 : 0.46) * (1.0 - fumo);
	c = mix(c, polvere * (0.78 + 0.34 * fine), posata);
	ruvida = mix(ruvida, 0.95, posata);
	met *= 1.0 - posata;
	// ------------------------------------------------ crepe a schegge: si aprono sul fuoco quando c'è
	vec2 v = celle3(q * 5.2 + 0.55 * vec3(rum3(q * 9.0), rum3(q * 9.0 + 5.0), rum3(q * 9.0 + 11.0)));
	float rotto = max(crepe, ferite * 1.15), acceso = max(accese, smoothstep(0.15, 0.85, ferite) * 1.1);
	float dove = smoothstep(0.50, 0.66, fbm3(q * 2.6 + 21.0) + 0.22 * (crepe - 0.5) + 0.30 * ferite);
	float apre = (0.020 + 0.022 * ferite) * mix(0.40, 1.80, rum3(q * 6.0 + 50.0)), largo = max(apre, passo * 9.0);
	float crepa = smoothstep(largo, 0.0, v.x) * dove * rotto * (apre / largo);
	float alone = exp(-v.x * 11.0) * dove * rotto;
	c *= 1.0 - 0.80 * crepa;
	h -= 0.0030 * crepa * vicino;
	h += (0.0010 + 0.0030 * ferite) * (v.y - 0.5) * dove * rotto;
	// spigoli consumati e fondo delle pieghe
	c = mix(c, mix(c, nudo, materia == 0 ? 0.75 : 0.2) * 1.28 + 0.015, smoothstep(0.42, 0.95, spigolo) * (0.25 + 0.6 * media));
	c *= mix(vec3(0.26, 0.24, 0.30), vec3(1.0), smoothstep(0.02, 0.80, pieghe));
	c *= mix(1.0, 0.20, fumo * fumo);
	// ------------------------------------------------ la brace: quello che si vede dentro
	float battito = 0.86 + 0.14 * sin(TIME * 1.9 + suo * 40.0);
	float fondo = 1.0 - pieghe;
	float brucia = clamp(0.26 + 0.90 * fondo + 0.75 * (fbm3(pf * 13.0 + vec3(0.0, -TIME * 0.16, suo * 9.0)) - 0.5) + 0.30 * (rum3(pf * 42.0 - vec3(0.0, TIME * 0.35, 0.0)) - 0.5) - 0.55 * fumo, 0.0, 1.0);
	if (parte == 8) brucia *= mix(1.15, 0.22, smoothstep(2.09, 2.31, pf.y + 0.05 * (media - 0.5)));                         // nella testa il fuoco sta in fondo, al collo: il cranio è buio
	vec3 carbone = mix(brace * vec3(0.10, 0.04, 0.04), brace * vec3(1.0, 0.78, 0.60), smoothstep(0.08, 0.55, brucia));
	carbone = mix(carbone, brace * 1.25 + vec3(0.30, 0.26, 0.12), smoothstep(0.55, 1.0, brucia));
	ALBEDO = mix(clamp(c, 0.0, 1.0), vec3(0.02), dentro);
	METALLIC = met * (1.0 - dentro);
	ROUGHNESS = mix(ruvida, 1.0, max(dentro, fumo));
	SPECULAR = 0.28;
	NORMAL = rilievo(NORMAL, VERTEX, h * (1.0 - dentro), 1.0);
	float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float viva = fuoco * forza * battito;
	EMISSION = carbone * dentro * viva * mix(1.9, 2.6, notte)
		+ (1.0 - dentro) * (brace * viva * (acceso * (crepa * 2.6 + alone * mix(0.10, 0.26, notte)) + (c + 0.02) * fumo * fumo * mix(0.30, 0.80, notte))
			+ mix(vec3(0.32, 0.42, 0.85), brace, 0.18) * bordo * notte * 0.20 * (0.3 + 0.7 * pieghe));
}

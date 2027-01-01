shader_type spatial;
// Gli oggetti caduti a terra (modelli/bottino.glb, scolpiti da tools/effetti/bottino.py) e quelli della borsa, che ne sono il ritratto: tre materie a pezzo, lette dai colori dei vertici (R luce nelle pieghe,
// G = 0 la seconda, B spigolo, A = 0 la terza). Ognuna ha un colore e quattro numeri: metallo, ruvido, luce propria, trama.
// Trame: 0 liscia (cera, terra, pelle di fungo) · 1 tela · 2 pietra · 3 legno, cuoio, corno · 4 gemma · 5 madreperla · 6 pelo e paglia · 7 lacca · 8 carta · 9 resina, vetro scuro. Sopra 0,3 di metallo è metallo,
// qualunque trama abbia.
// Lo stile antico è scritto qui (31 dicembre), non dal traduttore: è tutta roba vecchia, dipinta a quadretti di un centimetro con pochi toni, e niente è lucido. Il colore dice ancora che cos'è: la fiasca della
// vita è rossa, ma di lacca venuta via. I colori delle ricette possono restare accesi: alle terre li porta `terra`.
// Ogni tanto un luccichio attraversa l'oggetto, nel colore della sua rarità: è quello che si cerca con gli occhi nell'erba. Non dipende dalla luce: di notte è l'unica cosa che si vede da lontano.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shader/comune.gdshaderinc"
const float FITTO = 100.0;                     // quadretti al metro. Le erbe, le vene e i cofani sono scolpiti a un terzo: nel mondo vengono di tre centimetri, come il terreno
uniform vec4 prima : source_color = vec4(0.6, 0.5, 0.4, 1.0);
uniform vec4 prima_com = vec4(0.0, 0.7, 0.0, 0.0);
uniform vec4 seconda : source_color = vec4(0.8, 0.6, 0.2, 1.0);
uniform vec4 seconda_com = vec4(0.0, 0.7, 0.0, 0.0);
uniform vec4 terza : source_color = vec4(0.3, 0.2, 0.1, 1.0);
uniform vec4 terza_com = vec4(0.0, 0.7, 0.0, 0.0);
uniform float vecchio = 0.0;                   // ancora più consumata: macchie, sporco nelle pieghe, e dove è venuta via si vede `sotto` (i cofani di Yun)
uniform vec4 sotto : source_color = vec4(0.16, 0.09, 0.05, 1.0);
instance uniform vec4 raro : source_color = vec4(0.9, 0.86, 0.78, 1.0);
instance uniform float fase = 0.0;
instance uniform float spinta = 1.0;          // quanto è forte il luccichio: poco per i comuni
global uniform float notte;
varying vec3 qui;
varying vec3 dritto;
varying vec4 dati;

void vertex() { qui = VERTEX; dritto = NORMAL; dati = COLOR; }

float chiarezza(vec3 c) { return dot(c, vec3(0.30, 0.55, 0.15)); }

// Il bianco diventa osso, il giallo ottone, e quello che è già scuro resta com'è.
vec3 terra(vec3 c) {
	float l = chiarezza(c);
	c = max(mix(vec3(l), c, 0.92), vec3(0.0)) * vec3(1.0, 0.91, 0.79);
	return c * 0.86 / (1.0 + 1.15 * l);
}

void fragment() {
	float due = step(dati.g, 0.5), tre = step(dati.a, 0.5);
	vec4 com = tre > 0.5 ? terza_com : (due > 0.5 ? seconda_com : prima_com);
	vec3 col = tre > 0.5 ? terza.rgb : (due > 0.5 ? seconda.rgb : prima.rgb);
	int trama = int(com.w + 0.5);
	vec3 n = normalize(dritto);
	vec3 q = (floor(qui * FITTO) + 0.5) / FITTO;
	vec2 u = (floor(piano(qui, n) * FITTO) + 0.5) / FITTO;
	float nitido = 1.0 - smoothstep(0.7, 1.6, length(fwidth(qui)) * FITTO);          // da lontano un quadretto è meno di un punto: la grana si spegne, sennò frigge
	float larga = fbm3(q * 13.0 + 3.1), media = rum3(q * 34.0), fina = mix(0.5, h31(floor(qui * FITTO) + 7.0), nitido);
	float ombra = floor(clamp(dati.r + (media - 0.5) * 0.18, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
	float spigolo = smoothstep(0.28, 0.60, dati.b + (fina - 0.5) * 0.30);
	float vivo = 0.0, ru = 0.90, lustro = 0.10;
	vec3 c = col;
	if (com.x > 0.3) {
		// il metallo: patina nelle pieghe (verderame sull'oro e sul bronzo, ruggine sul ferro), e gli spigoli lucidati dalle mani
		float caldo = smoothstep(0.10, 0.45, (col.r - col.b) / max(col.r, 0.01));
		vec3 patina = mix(vec3(0.075, 0.036, 0.020), vec3(0.034, 0.078, 0.057), caldo) * (0.6 + 0.8 * fina);
		float preso = smoothstep(0.40, 0.58, 0.52 * larga + 0.22 * media + 0.42 * (1.0 - dati.r) - 0.25 * dati.b);
		c = mix(col * (0.12 + 0.56 * larga), patina, preso * 0.86);
		c = mix(c, col * 0.95, spigolo * 0.80);
		ru = 0.62; lustro = 0.24;
	} else if (trama == 1) {
		// la tela: un filo sopra e uno sotto, scolorita a chiazze, sporca dove tocca terra
		// i fili in piedi e quelli di traverso, ognuno col suo spessore (una casella chiara e una scura era una scacchiera)
		float filo = mix(h21(vec2(floor(u.x * FITTO), 3.0)), h21(vec2(floor(u.y * FITTO), 9.0)), step(0.5, rum3(q * vec3(31.0, 17.0, 31.0) + 5.0)));
		c = col * (0.62 + 0.48 * mix(0.5, filo, nitido)) * (0.42 + 0.95 * larga);
		c = mix(c, vec3(0.040, 0.026, 0.017) + c * 0.30, smoothstep(0.52, 0.70, 0.75 * larga + 0.35 * media - qui.y * 0.9));
		c = mix(c, col * 1.05 + 0.02, spigolo * 0.35);
		lustro = 0.04;
	} else if (trama == 2) {
		// la pietra: scheggiata a colpi corti, tutti nello stesso verso; le chiazze larghe appena (col tono pieno era una mimetica), e qualche crepa
		float crepa = smoothstep(0.085, 0.02, celle(u * 17.0 + 3.0).x) * smoothstep(0.40, 0.60, larga);
		float colpi = rum3(q * vec3(38.0, 90.0, 38.0) + larga * 4.0);
		c = col * (0.52 + 0.24 * larga + 0.50 * (colpi - 0.5) + 0.20 * (fina - 0.5)) * (1.0 - 0.62 * crepa);
		c = mix(c, col * 1.10 + 0.015, spigolo * 0.55);
		lustro = 0.06;
	} else if (trama == 3) {
		float v = fbm3(q * vec3(17.0, 66.0, 17.0));
		c = col * (0.22 + 1.15 * v) * (0.66 + 0.55 * larga);
		c *= 1.0 - 0.55 * smoothstep(0.36, 0.28, v);
		c = mix(c, col * 1.15 + 0.015, spigolo * 0.45);
	} else if (trama == 4) {
		// la gemma: scura, ogni faccia un tono solo, e una o due che prendono la luce; niente trasparenza da vetrina
		float faccia = h31(floor(n * 6.0 + 0.5));
		float lume = 0.5 + 0.5 * dot(n, normalize(vec3(-0.50, 0.75, 0.42)));
		float tono = floor(clamp(0.72 * lume + 0.42 * faccia - 0.16, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
		float velo = smoothstep(0.075, 0.02, celle(u * 13.0 + 5.0).x) * smoothstep(0.46, 0.60, larga);          // le incrinature che ha dentro
		c = col * mix(0.05, 0.60, tono * tono) * (0.45 + 0.95 * larga) * (1.0 + 0.9 * velo);
		c = mix(c, col * 0.5 + vec3(0.34, 0.30, 0.24), step(0.88, faccia) * step(0.50, lume) * 0.70);
		vivo = 0.03 + 0.09 * tono * tono;
	} else if (trama == 5) {
		float guarda = floor(clamp(dot(NORMAL, VIEW), 0.0, 1.0) * 6.0 + 0.5) / 6.0;
		c = mix(col * (0.24 + 0.72 * larga), 0.16 + 0.16 * cos(6.283 * (vec3(0.0, 0.33, 0.62) + guarda * 1.1 + larga * 0.9)), 0.40);
		c = mix(c, vec3(0.10, 0.085, 0.060), smoothstep(0.50, 0.68, 0.55 * larga + 0.45 * (1.0 - dati.r) + 0.15 * media) * 0.75);
		ru = 0.60; lustro = 0.20;
	} else if (trama == 6) {
		float p = rum3(q * vec3(115.0, 21.0, 115.0));
		c = col * (0.22 + 1.10 * p) * (0.60 + 0.65 * larga);
		lustro = 0.04;
	} else if (trama == 7) {
		// la lacca: screpolata, e dove le mani l'hanno portata via si vede il fondo nero
		float rete = smoothstep(0.075, 0.015, celle(u * 21.0).x);
		float via = smoothstep(0.515, 0.565, 0.60 * larga + 0.28 * media + 0.30 * dati.b);
		c = col * (0.40 + 0.85 * larga) * (1.0 - 0.42 * rete);
		c = mix(c, vec3(0.030, 0.018, 0.012) * (0.6 + 1.3 * fina), via);
		c = mix(c, col * 1.15 + 0.012, spigolo * 0.30 * (1.0 - via));
		ru = 0.62; lustro = 0.22 * (1.0 - via);
	} else if (trama == 8) {
		// la carta: ingiallita, bruna agli orli, con le macchie d'umido
		float umido = smoothstep(0.50, 0.66, 0.70 * larga + 0.25 * media + 0.25 * dati.b);
		c = col * (0.52 + 0.46 * larga) * mix(vec3(1.0), vec3(0.50, 0.34, 0.19), umido * 0.80);
		lustro = 0.03;
	} else if (trama == 9) {
		// la resina, il vetro scuro: quasi nero agli orli, e dentro un lume fermo
		float dentro = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
		dentro = floor(clamp(dentro + (larga - 0.5) * 0.8, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
		c = col * mix(0.07, 0.80, dentro) * (0.55 + 0.65 * media);
		vivo = 0.16 * dentro;
	} else {
		// liscia: terra, cera, pelle di fungo, smalto. Butterata e scolorita in cima
		float buchi = smoothstep(0.62, 0.74, rum3(q * 52.0 + 1.7)) * smoothstep(0.35, 0.6, larga);
		c = col * (0.30 + 1.00 * larga + 0.20 * (fina - 0.5)) * (1.0 - 0.45 * buchi);
		c = mix(c, col * 1.10, spigolo * 0.35);
	}
	if (vecchio > 0.0) {
		float fini = rum3(q * 64.0), colate = fbm3(q * vec3(26.0, 7.0, 26.0) + 2.0);
		c *= mix(1.0, (0.46 + 1.00 * larga) * (0.78 + 0.44 * fini), vecchio);
		float via = smoothstep(0.50, 0.60, 0.52 * larga + 0.40 * colate + 0.22 * dati.b + 0.10 * (fini - 0.5));
		c = mix(c, sotto.rgb * (0.55 + 0.90 * fini), via * vecchio * (1.0 - 0.6 * tre));
	}
	// la luce dipinta: chiaro in cima, scuro sotto e nelle pieghe
	c = terra(c) * mix(0.16, 1.0, ombra) * mix(0.62, 1.08, smoothstep(-0.55, 0.85, n.y + (media - 0.5) * 0.25));
	// pochi toni, divisi come li divide l'occhio
	float l = max(chiarezza(c), 0.0004);
	float toni = trama == 2 && com.x < 0.3 ? 24.0 : 15.0;          // (la pietra è quasi tutta nei toni scuri, dove i gradini sono più alti)
	float tono = max(floor(pow(l, 0.45) * toni + 0.5 + (fina - 0.5) * 0.35), 0.6) / toni;
	c *= pow(tono, 2.2222) / l;
	ALBEDO = c;
	METALLIC = 0.0;
	ROUGHNESS = ru;
	SPECULAR = lustro;
	AO = mix(0.50, 1.0, ombra);
	AO_LIGHT_AFFECT = 0.5;
	// la luce propria è brace, non neon: un colore pieno, che respira. Un metallo di notte non ha niente da riflettere e diventa un buco: gliene resta un poco di suo
	vec3 acceso = pow(col, vec3(1.45));
	vec3 suo = acceso * com.z * (0.80 + 0.12 * sin(TIME * 2.3 + fase * 6.283)) * (0.55 + 0.80 * media) + col * (vivo + (com.x > 0.3 ? 0.02 : 0.0));
	float guarda_ = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float onda = fract(TIME / 3.6 + fase) * 3.6;
	float dove = dot(qui, vec3(0.62, 0.70, 0.35));
	float banda = exp(-pow((dove + 0.34 - onda * 1.15) * 11.0, 2.0));
	float orlo = pow(1.0 - guarda_, 3.0);
	EMISSION = suo + raro.rgb * spinta * (banda * (0.22 + 0.60 * orlo) + orlo * 0.16) * mix(1.0, 0.55, notte);
}

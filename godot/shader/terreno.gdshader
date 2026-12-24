shader_type spatial;
// Terreno dipinto: i pesi dei materiali arrivano da due texture esportate dal server (dati/terreno.bin), i colori da
// texture dipinte ripetibili (texture/terreno.png, generate da tools/godot/texture_terreno.py): costa pochi campionamenti
// al posto del rumore calcolato punto per punto. L'altezza (alfa) fa incastrare i materiali ai confini e dà il rilievo.

uniform sampler2D pesi_a : filter_linear, repeat_disable;   // secco, bosco, sabbia, terra
uniform sampler2D pesi_b : filter_linear, repeat_disable;   // roccia, neve, lastricato
// (senza `source_color`: le texture sono state dipinte e tarate a vista col motore Compatibilità; con Forward+ la
// conversione piena da sRGB dava un terreno scuro e marrone, nessuna conversione uno slavato: `tono` sta nel mezzo)
uniform sampler2DArray strati : filter_linear_mipmap_anisotropic, repeat_enable;   // 0 prato … 7 lastricato
uniform sampler2DArray strati_notte : filter_linear_mipmap_anisotropic, repeat_enable;   // gli stessi, ridipinti per la notte
global uniform float notte;         // 0 giorno … 1 notte (tenebra.gd): le due pile sfumano l'una nell'altra
global uniform float bagnato;       // 0 asciutto … 1 pioggia: terreno più scuro e lucido
uniform sampler2D variazione : filter_linear_mipmap, repeat_enable;
uniform float tono = 1.45;          // esponente applicato ai colori delle texture (2.2 = conversione piena da sRGB)
uniform float meta = 300.0;
uniform float passo = 5.0;          // metri coperti da un riquadro di texture
uniform int giranti = 23;           // materiali senza un verso, un bit per strato (Mondo.senza_verso): prato, secco, bosco, terra; +256: a corsi
uniform vec2 centro = vec2(0.0);    // centro dei pesi (mappe lontane: il centro della mappa; tiene piccoli i numeri)
uniform vec3 tinta = vec3(1.0);     // colore sopra le texture (mappe: la cenere delle Vestigia)
uniform float grigio = 0.0;         // quanto colore si toglie alle texture prima della tinta
uniform float confine = 100000.0;   // da questa distanza dal centro in fuori ci sono i monti: la roccia ha i blocchi larghi anche da vicino
uniform float quadro = 0.0;         // 1 = il confine è un quadrato (i tre regni), 0 = un cerchio (le mappe lontane)
uniform float pelo = -1000.0;       // quota dell'acqua: a riva la terra è bagnata, più scura e lucida

varying vec3 pm;   // posizione nel mondo
varying vec3 nm;   // normale nel mondo
varying vec3 di_lume;      // da fragment a light: come cambia il colore del terreno sotto una luce calda, di notte
varying float lucido;      // da fragment a light: SPECULAR

vec3 rilievo(vec3 n, vec3 pos, float h, float forza) {
	vec3 dpx = dFdx(pos), dpy = dFdy(pos);
	float dhx = dFdx(h), dhy = dFdy(h);
	vec3 r1 = cross(dpy, n), r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * n - forza * grad);
}

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// un materiale nella pila dell'ora che è (tutte e due solo all'alba e al tramonto)
vec4 strato(vec2 uv, float i, vec2 dx, vec2 dy) {
	if (notte < 0.01) return textureGrad(strati, vec3(uv, i), dx, dy);
	if (notte > 0.99) return textureGrad(strati_notte, vec3(uv, i), dx, dy);
	return mix(textureGrad(strati, vec3(uv, i), dx, dy), textureGrad(strati_notte, vec3(uv, i), dx, dy), notte);
}

// Lo stesso riquadro ogni cinque metri si vedeva (i fiori in griglia): i materiali senza un verso, a chiazze, si leggono girati di
// 37 gradi e spostati; dove le due versioni si incontrano vince la più alta, come fra due materiali. (Erano 126: contro la griglia fa
// lo stesso, ma la luce dipinta finiva dalla parte opposta e i sassi della ghiaia sembravano buchi)
const mat2 GIRO = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
vec4 strato_vario(vec2 uv, int i, vec2 dx, vec2 dy, float giro) {
	float k = ((giranti >> i) & 1) == 1 ? giro : 0.0;
	if (k < 0.01) return strato(uv, float(i), dx, dy);
	vec4 b = strato(GIRO * uv + 0.37, float(i), GIRO * dx, GIRO * dy);
	if (k > 0.99) return b;
	vec4 a = strato(uv, float(i), dx, dy);
	return mix(a, b, smoothstep(-0.12, 0.12, (k - 0.5) * 1.2 + (b.a - a.a) * 0.5));
}

// La roccia da vicino ha blocchi di mezzo metro; sui monti lontani lo stesso riquadro ogni cinque metri faceva una griglia. Oltre
// una quarantina di metri si legge due volte, molto più larga (31 e 84 metri, la seconda girata): una lettura sola faceva del monte
// dietro il borgo un muro di ciottoli tutti uguali. `alta` < 1 stira i blocchi verso l'alto (le pareti proiettate di lato).
// L'arenaria è a corsi: la seconda lettura non si gira (da lontano gli strati scendevano in verticale), e anche da vicino la lettura
// larga, sfocata, tinge i banchi: sennò su una parete alta trenta metri i cinque del riquadro si contavano.
const float LARGA = 6.3;
// Sui monti di confine i blocchi sono larghi anche a due passi: lì quelli fitti ci si posano sopra, solo come chiari e scuri (`accanto`).
vec4 roccia(vec2 uv, vec2 dx, vec2 dy, float sfuma, float lungi, float alta, float accanto) {
	bool corsi = ((giranti >> 13) & 1) == 1;
	vec2 m = vec2(1.0, alta) / LARGA;
	vec4 a = vec4(0.0), b = vec4(0.0);
	if (lungi < 0.99 || accanto > 0.01) a = strato(uv, 5.0, dx * sfuma, dy * sfuma);
	if (lungi > 0.01) {
		float s2 = 1.0 + 0.8 * notte;
		vec2 u = uv * m, ux = dx * m * s2, uy = dy * m * s2;
		b = mix(strato(u + 0.21, 5.0, ux, uy), corsi ? strato(u * 0.37 + 0.6, 5.0, ux * 0.37, uy * 0.37)
				: strato(u.yx * 0.37 + 0.6, 5.0, ux.yx * 0.37, uy.yx * 0.37), 0.5);
		if (accanto > 0.01) {
			// contro sé stessa sfocata e senza il muschio (`nuda`): contro la media del riquadro il muschio, in grigio, faceva una mimetica
			float media = dot(mix(textureLod(strati, vec3(uv, 5.0), 5.0), textureLod(strati_notte, vec3(uv, 5.0), 5.0), notte).rgb, vec3(0.3, 0.59, 0.11));
			float nuda = 1.0 - smoothstep(0.01, 0.07, a.g - max(a.r, a.b));
			b.rgb *= mix(1.0, clamp(dot(a.rgb, vec3(0.3, 0.59, 0.11)) / max(media, 0.01), 0.55, 1.5), accanto * 0.7 * nuda);
			b.a = mix(b.a, a.a, accanto * 0.35);
		}
		if (lungi > 0.99) return b;
	}
	if (corsi) {
		vec3 banchi = textureLod(strati, vec3(uv * m + 0.21, 5.0), 3.5).rgb / textureLod(strati, vec3(0.5, 0.5, 5.0), 10.0).rgb;
		banchi = mix(banchi, vec3(dot(banchi, vec3(0.3, 0.59, 0.11))), notte);   // le tinte del giorno, di notte, erano strisce viola elettrico
		a.rgb *= mix(vec3(1.0), banchi, 0.7);
	}
	if (lungi < 0.01) return a;
	return mix(a, b, smoothstep(-0.15, 0.15, (lungi - 0.5) * 1.3 + (b.a - a.a) * 0.4));
}

void fragment() {
	vec2 lp = pm.xz - centro;
	vec2 uvm = (lp + meta) / (2.0 * meta);
	vec4 a = texture(pesi_a, uvm);
	vec4 b = texture(pesi_b, uvm);
	vec3 var = texture(variazione, lp / 97.0).rgb;
	vec2 uv = lp / passo;
	// da lontano si prendono livelli più sfumati: i pendii in fondo, di notte e col contrasto della passata finale, erano una
	// grana di puntini
	float dist = length(VERTEX);
	float sfuma = 1.0 + (1.8 + 7.0 * notte) * smoothstep(28.0, 150.0, dist);
	float dal_centro = mix(length(lp), max(abs(lp.x), abs(lp.y)), quadro);
	float lungi = max(smoothstep(38.0, 95.0, dist), smoothstep(confine - 5.0, confine + 9.0, dal_centro));
	float accanto = (1.0 - smoothstep(14.0, 40.0, dist)) * step(0.01, lungi);
	vec2 dx = dFdx(uv) * sfuma, dy = dFdy(uv) * sfuma;
	float tot = a.r + a.g + a.b + a.a + b.r + b.g + b.b;
	float pesi[8] = float[8](max(0.0, 1.0 - tot), a.r, a.g, a.b, a.a, b.r, b.g, b.b);
	float giro = smoothstep(0.45, 0.55, texture(variazione, lp / 26.0).b);
	// si campionano solo i materiali presenti in quel punto (di solito uno o due)
	vec3 col = vec3(0.0);
	float somma = 0.0, alt = 0.0, sasso = 0.0;
	for (int i = 0; i < 8; i++) {
		if (pesi[i] > 0.02) {
			vec4 t = i == 5 ? roccia(uv, dFdx(uv), dFdy(uv), sfuma, lungi, 1.0, accanto) : strato_vario(uv, i, dx, dy, giro);
			// incastro: dove due materiali si incontrano vince quello più «alto» (ciuffi d'erba sopra la terra, lastre sopra l'erba)
			float w = pesi[i] * (0.35 + t.a) * pesi[i];
			col += t.rgb * w;
			alt += t.a * w;
			somma += w;
			if (i == 5) sasso = w;
		}
	}
	col /= max(somma, 1e-4);
	alt /= max(somma, 1e-4);
	sasso /= max(somma, 1e-4);
	// i fianchi ripidi (rive scavate, salti di quota): le texture stese dall'alto vi si stiravano a strisce. Lì affiora la
	// roccia, proiettata di lato, che sale fra le zolle secondo l'altezza dipinta
	vec3 n = normalize(nm);
	vec3 mx = dFdx(pm) / passo, my = dFdy(pm) / passo;
	float ripido = 1.0 - smoothstep(0.58, 0.80, n.y);
	if (ripido > 0.01) {
		vec3 l3 = vec3(lp.x, -pm.y, lp.y) / passo;
		float k = smoothstep(0.32, 0.68, abs(n.x) / (abs(n.x) + abs(n.z) + 1e-4));
		vec4 r = vec4(0.0);
		if (k > 0.01) r += roccia(l3.zy, vec2(mx.z, -mx.y), vec2(my.z, -my.y), sfuma, lungi, 0.5, accanto) * k;
		if (k < 0.99) r += roccia(l3.xy + 0.37, vec2(mx.x, -mx.y), vec2(my.x, -my.y), sfuma, lungi, 0.5, accanto) * (1.0 - k);
		// sulle pareti lontane, canaloni e costoni che scendono: larghi una ventina di metri, alti cinque volte tanto
		if (lungi > 0.01) r.rgb *= mix(1.0, clamp(1.0 + (texture(variazione, vec2(k > 0.5 ? lp.y : lp.x, pm.y * 0.2) / 70.0).g - 0.5) * 1.6, 0.55, 1.5), lungi);
		float w = smoothstep(0.0, 0.5, ripido * 1.5 - (1.0 - r.a) * 0.5 - alt * 0.25);
		col = mix(col, r.rgb, w);
		alt = mix(alt, r.a, w);
		sasso = mix(sasso, 1.0, w);
	}
	// di notte i puntini molto chiari e saturi delle texture (spore, crepe di brace, schegge, fiorellini) fanno un filo di luce
	float cmax = max(col.r, max(col.g, col.b)), cmin = min(col.r, min(col.g, col.b));
	float acceso = smoothstep(0.72, 0.95, cmax) * smoothstep(0.4, 0.68, (cmax - cmin) / max(cmax, 0.001)) * notte;
	col = pow(col, vec3(tono));
	EMISSION = col * acceso * 1.5 * (1.0 - 0.75 * grigio);     // dove la cenere spegne i colori (Vestigia) le crepe accese erano fili bianchi
	// l'aria della notte davanti ai monti lontani: quelli in ombra di luna erano neri pieni
	EMISSION += vec3(0.010, 0.030, 0.072) * notte * smoothstep(60.0, 260.0, dist);
	// toni che cambiano lentamente su decine di metri: rompono la ripetizione dei riquadri
	col *= 0.78 + 0.44 * var.r;
	col = mix(col, col * vec3(1.12, 1.04, 0.82), (var.g - 0.5) * 0.7 * pesi[0]);
	// la roccia di notte è quasi grigia: il blu lo mettono già la luna e la passata finale (dipinta di blu, diventava elettrica)
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(0.98, 1.0, 1.10), 0.55 * sasso * notte);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), grigio) * tinta;
	float riva = 1.0 - smoothstep(0.02, 0.34 + 0.12 * alt, pm.y - pelo);
	ALBEDO = col * (1.0 - 0.22 * bagnato) * (1.0 - 0.38 * riva);
	// il rilievo: fine da vicino; sulla roccia lontana quello dei gradoni (sei volte più alti), che dà corpo ai monti
	float lontano = smoothstep(30.0, 110.0, dist);
	NORMAL = rilievo(NORMAL, VERTEX, alt, 0.05 * (1.0 - lontano) + 0.17 * sasso * lungi * (1.0 - smoothstep(220.0, 420.0, dist)));
	float acqua = max(bagnato, riva);
	ROUGHNESS = mix(0.95, 0.75, b.b) * (1.0 - 0.45 * acqua);
	SPECULAR = 0.22 + 0.25 * acqua;
	lucido = SPECULAR;
	// il colore che avrebbe senza il blu della notte, come rapporto con quello dipinto
	float lum = dot(ALBEDO, vec3(0.3, 0.59, 0.11));
	di_lume = mix(vec3(1.0), vec3(max(ALBEDO.r, lum * 1.15), ALBEDO.g, ALBEDO.b * 0.5) / max(ALBEDO, vec3(0.004)), notte);
}

float schlick(float u) {
	float m = 1.0 - u, m2 = m * m;
	return m2 * m2 * m;
}

// Le stesse formule del motore (Burley e GGX), con una cosa in più: sotto lanterne, fuochi e bracieri il terreno della notte si
// mostra del suo colore vero. È dipinto di blu, e una luce arancio su un selciato blu non lasciava nessuna pozza.
void light() {
	float nl = min(dot(NORMAL, LIGHT), 1.0);
	if (nl > 0.0) {
		float nv = max(dot(NORMAL, VIEW), 1e-4);
		vec3 h = normalize(VIEW + LIGHT);
		float nh = clamp(dot(NORMAL, h), 0.0, 1.0), lh = clamp(dot(LIGHT, h), 0.0, 1.0);
		vec3 luce = LIGHT_COLOR * ATTENUATION * nl;
		float f = 2.0 * lh * lh * ROUGHNESS - 0.5;
		vec3 d = luce * (1.0 + f * schlick(nv)) * (1.0 + f * schlick(nl)) / PI;
		if (!LIGHT_IS_DIRECTIONAL) d *= mix(vec3(1.0), di_lume, smoothstep(0.0, 0.3, (LIGHT_COLOR.r - LIGHT_COLOR.b) / max(LIGHT_COLOR.r, 1e-3)));
		DIFFUSE_LIGHT += d;
		float al = ROUGHNESS * ROUGHNESS, q = nh * nh * (al * al - 1.0) + 1.0;
		float f0 = 0.16 * lucido * lucido;
		SPECULAR_LIGHT += luce * (al * al / (PI * q * q)) * (0.5 / mix(2.0 * nl * nv, nl + nv, al)) * (f0 + (min(f0 * 16.5, 1.0) - f0) * schlick(lh)) * SPECULAR_AMOUNT;
	}
}

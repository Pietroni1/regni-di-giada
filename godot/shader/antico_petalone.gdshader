shader_type spatial;
// I petali di pietra dell'Arena del Loto nello stile antico: prende il posto di petalo.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Conci alti due metri, laccati di rosso tanto tempo fa: la lacca è rimasta
// a lembi, dove piove meno; l'orlo è di bronzo, e il suo verderame cola giù. Di notte, in fondo alle vene, un po' di brace. Erano cremisi lucido con l'orlo d'oro: ventiquattro addobbi.
// UV.x = di traverso (0,5 = la nervatura), UV.y = 0 al piede e 1 in punta; nei colori dei vertici R = pieghe, G = 0 sull'orlo, B = spigoli.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/arena_antica.gdshaderinc"

uniform vec3 centro = vec3(0.0);
uniform float lungo = 17.6;
uniform float mezzo = 5.9;
uniform vec3 pietra : source_color = vec3(0.54, 0.47, 0.46);
uniform float rotto = 0.0;           // 1 = il petalo spezzato e la sua punta
uniform float colpo = -1.0;          // secondi da quando qualcuno è caduto (ArenaLoto.onda): la brace sale nelle vene
global uniform float notte;
global uniform float bagnato;

varying vec3 pm;
varying vec3 nm;
varying vec3 pl;
varying vec3 nl;
varying float testa;
varying flat float seme;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centro;
	nm = mat3(MODEL_MATRIX) * NORMAL;
	pl = VERTEX * length(MODEL_MATRIX[1].xyz);
	nl = NORMAL;
	testa = NORMAL.y;
	seme = fract(sin(dot(floor(MODEL_MATRIX[3].xz * 4.0), vec2(0.713, 0.379))) * 437.58);
}

void fragment() {
	if (mi_copre_grande(pm + centro, CAMERA_POSITION_WORLD, 9.0)) discard;
	vec3 vx = dFdx(VERTEX), vy = dFdy(VERTEX);
	float dist = length(VERTEX), w0 = max(sagoma(UV.y) * mezzo, 0.05);
	// la pelle: coi metri del petalo (di traverso, in su); sull'orlo e dove è spezzato, che nelle UV non hanno spessore, da fuori
	bool fuori = COLOR.g < 0.5 || abs(testa) > 0.80 && rotto > 0.5;
	vec3 an = abs(normalize(nl)), p3 = vec3(pl.x, -pl.y, pl.z);
	bool lat = an.x > an.z;
	vec2 um = vec2((UV.x * 2.0 - 1.0) * w0, -UV.y * lungo), m = fuori ? (an.y > 0.74 ? p3.xz : (lat ? p3.zy : p3.xy)) : um;
	vec2 gx = fuori ? (an.y > 0.74 ? dFdx(p3).xz : (lat ? dFdx(p3).zy : dFdx(p3).xy)) : dFdx(um), gy = fuori ? (an.y > 0.74 ? dFdy(p3).xz : (lat ? dFdy(p3).zy : dFdy(p3).xy)) : dFdy(um);
	vec2 tt = m * AL_METRO, manca = (floor(tt) + 0.5 - tt) / AL_METRO, s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.035 / max(length(vx * s.x + vy * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + vx * s.x + vy * s.y + NORMAL * 0.08;
	vec4 v = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	vec3 n = normalize(normalize(nm) + dFdx(nm) * s.x + dFdy(nm) * s.y), q = pm + dFdx(pm) * s.x + dFdy(pm) * s.y;
	vec2 uv = UV + dFdx(UV) * s.x + dFdy(UV) * s.y;
	float t = uv.y, u = uv.x * 2.0 - 1.0, au = abs(u), w = max(sagoma(t) * mezzo, 0.05), px = max(length(gx), length(gy));
	float davanti = smoothstep(-0.15, 0.25, dot(n, normalize(vec3(-q.x, 0.0, -q.z)) + vec3(0.0, 0.35, 0.0)));          // 1 sulla faccia che guarda il campo
	vec2 mq = m + manca + floor(vec2(seme, fract(seme * 17.3)) * 256.0) / AL_METRO;
	float larghe = pelle_a(mq, MARMO, gx, gy, 5.0).a, medie = pelle_a(mq + 1.3, PIETRA, gx, gy, 1.7).a;
	// i conci: seguono la curva del petalo, ognuno col suo tono e il suo pezzo di pelle
	float riga = t * lungo / 2.05 + 0.42 * u * u + 0.10 * (larghe - 0.5), corso = floor(riga);
	float fetta = u * 2.35 + (mod(corso, 2.0) - 0.5) * 0.5 + (a_caso(vec2(corso, seme * 40.0)) - 0.5) * 0.25;
	float id = a_caso(vec2(corso, floor(fetta)) + seme * 17.0), id2 = fract(id * 91.7), fr = fract(riga), ff = fract(fetta);
	float orlo = min(min(fr, 1.0 - fr) * 2.05, min(ff, 1.0 - ff) * w / 2.35), rosa = medie;
	float fuga = smoothstep(0.050, 0.018, orlo - 0.060 * smoothstep(0.50, 0.90, rosa)) * min(1.0, 0.07 / max(px, 0.001));
	float smusso = smoothstep(0.17, 0.05, orlo) * (1.0 - fuga);
	vec2 mc = mq + floor(vec2(id, id2) * 256.0) / AL_METRO;
	vec4 k = pelle_a(mc, v.g < 0.5 ? BRONZO : (id2 > 0.45 ? MARMO : PIETRA), gx, gy, 1.0);

	// la pietra nuda
	float rottura = rotto * max(smoothstep(1.9, 0.5, abs((t - 0.545) * lungo - 0.34 * u * w + 2.4 * (medie - 0.5))), smoothstep(0.62, 0.84, abs(testa)) * smoothstep(3.4, 2.2, abs((t - 0.545) * lungo)));
	float chiaro = k.r + 0.20 * clamp(v.b * 1.25 - 0.15, 0.0, 1.0) * (0.5 + k.b) + 0.18 * (larghe - 0.5) + 0.07 * smusso;
	float buio = mix(0.30, 1.04, smoothstep(0.06, 0.88, v.r));
	vec3 nuda = antica(pietra, 0.75) * mix(0.92, 1.25, rottura);
	vec3 c = rampa(mix(nuda, vec3(0.062, 0.057, 0.030), k.g * 0.55 * (1.0 - rottura)), clamp(chiaro * buio, 0.0, 1.0)) * (0.74 + 0.44 * id);
	// le vene: sette solchi, più la raggera sottile che il pittore ci aveva messo
	float solco = 0.0, sponda = 0.0, fondo = 0.0;
	for (int i = 0; i < 4; i++) {
		float dove = float(i) * 0.265, d = (au - dove) * w, viva = 1.0 - smoothstep(0.86 - 0.30 * dove, 0.97 - 0.34 * dove, t), larga = 0.20 * (i == 0 ? 1.0 : 0.8);
		solco = max(solco, smoothstep(larga, larga * 0.35, abs(d)) * viva);
		fondo = max(fondo, smoothstep(larga * 0.45 + px, larga * 0.15, abs(d)) * viva * (i == 0 ? 1.0 : 0.75 - 0.35 * dove) * min(1.0, 0.16 / max(px, 0.001)));
		sponda += smoothstep(larga * 2.4, larga, abs(d)) * sign(d) * (1.0 - smoothstep(larga, larga * 0.5, abs(d))) * viva;
	}
	float raggera = abs(fract(au * 13.0 + 0.9 * (larghe - 0.5) + 0.22 * sin(t * 19.0 + seme * 9.0)) - 0.5) * w / 13.0;
	float sottili = smoothstep(0.045 + px * 0.5, 0.015, raggera) * smoothstep(0.03, 0.09, au) * (1.0 - smoothstep(0.88, 0.97, au)) * (1.0 - smoothstep(0.78, 0.95, t)) * min(1.0, 0.06 / max(px, 0.001));
	// la lacca: resta a lembi, di più in alto e nelle pieghe; se ne va dal piede, dagli spigoli e dalle fughe. L'orlo di ogni lembo è sollevato: una riga chiara, e sotto il bolo
	float tiene = 0.52 + 0.95 * (larghe - 0.5) + 0.62 * (medie - 0.5) + 0.16 * (id - 0.5) + 0.34 * (smoothstep(0.02, 0.60, t) - 0.55) + 0.20 * solco - 0.22 * smoothstep(0.45, 0.9, v.b) - 0.34 * fuga - 0.10 * (1.0 - davanti) - rottura * 1.5;
	tiene += 0.10 * (k.a - 0.5);
	float lembo = step(0.50, tiene), crosta = smoothstep(0.030, 0.006, abs(tiene - 0.512)) * min(1.0, 0.05 / max(px, 0.001));
	vec3 tinta = mix(LACCA_CUPA, LACCA, smoothstep(0.0, 0.70, t + 0.5 * (larghe - 0.5))) * (0.82 + 0.36 * id2) * mix(0.55, 1.0, davanti);
	float lacca_t = 0.40 + 0.75 * (k.r - 0.4) + 0.16 * clamp(v.b * 1.25 - 0.15, 0.0, 1.0) + 0.16 * (larghe - 0.5) - 0.10 * sottili;
	c = mix(c, rampa(tinta, clamp(lacca_t * buio, 0.0, 1.0)), lembo);
	c = mix(c, BOLO * (0.6 + k.r), smoothstep(0.0, 1.0, crosta) * (1.0 - lembo) * 0.9);
	c = mix(c, c * 1.55 + 0.004, crosta * lembo * 0.7);
	c *= 1.0 - 0.45 * sottili * davanti * (0.4 + 0.6 * lembo);
	c *= (1.0 - 0.62 * solco * davanti) * (1.0 - 0.72 * fuga);
	c *= mix(vec3(1.0), vec3(0.82, 0.68, 0.52), smoothstep(0.75, 0.25, v.r) * 0.8);
	// l'acqua: righe scure dall'orlo in giù; vicino all'orlo si porta dietro il verderame
	float cola = colature(um.x + manca.x + seme * 7.0, t * lungo, px) * (1.0 - abs(n.y));
	float vicino = smoothstep(3.4, 0.2, (1.0 - au) * w) * smoothstep(0.10, 0.4, t);
	c = mix(c, c * 0.42, cola * 0.8 * smoothstep(1.0, 0.6, t));
	c = mix(c, VERDERAME * (0.35 + 0.9 * k.r), cola * vicino * 0.55);
	// l'orlo di bronzo (da lontano, dove il modello si semplifica, lo ridisegna la formula)
	float al = max(1.0 - v.g, smoothstep(0.42, 0.30, (1.0 - au) * w) * smoothstep(0.05, 0.10, t) * smoothstep(9.0, 30.0, dist) * step(0.35, v.g + smoothstep(20.0, 60.0, dist)));
	if (al > 0.5) c = bronzo(k, v.b, v.r) * mix(0.75, 1.0, davanti) * (1.0 - 0.35 * smoothstep(0.55, 0.75, medie));
	// il muschio: al piede e dove la pietra guarda in su
	float su = smoothstep(6.5, 0.4, q.y) * 0.72 + n.y * 0.55 + smoothstep(0.8, 0.3, v.r) * 0.25 + (larghe - 0.5) * 1.6 + (k.b - 0.5) * 0.12 - 0.4 * al;
	if (su > 0.86) c = cuscino(pelle_a(mq, MUSCHIO, gx, gy, 1.0), smoothstep(0.86, 1.1, su)) * mix(0.45, 1.0, v.r);
	else c *= mix(0.60, 1.0, smoothstep(0.86, 0.76, su));
	ALBEDO = c * (1.0 - 0.25 * bagnato);
	ROUGHNESS = 1.0;
	vec3 traverso = normalize(cross(n, vec3(0.0, 1.0, 0.0)) + 1e-4);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + traverso * sponda * sign(u) * 0.45 * davanti), 0.0)).xyz);
	// la notte: brace in fondo alle vene, che verso la punta si spegne, e a tratti; quando qualcuno cade sale fino in cima
	float viva = smoothstep(0.42, 0.66, medie + 0.30 * (larghe - 0.5) + 0.10 * sin(t * 11.0 - TIME * 0.5 + seme * 20.0));
	float corsa = colpo < 1.0 ? 0.0 : exp(-pow((t - (colpo - 1.25) * 0.85) / 0.16, 2.0)) + 0.35 * smoothstep(1.15, 2.15, colpo) * exp(-max(colpo - 2.45, 0.0) * 1.6);
	float cova = viva * pow(clamp(1.0 - t * 1.02, 0.0, 1.0), 1.25) * notte;
	EMISSION = BRACE * (fondo * (1.15 * cova + corsa * mix(0.9, 1.5, notte)) + solco * (0.05 * cova + 0.08 * corsa)) * davanti * (1.0 - al) * (1.0 - step(0.86, su));
	EMISSION += c * vec3(0.66, 0.56, 0.54) * (0.20 + 0.50 * smoothstep(0.45, 0.95, v.b)) * notte;          // … e la luna sulla lacca: un filo, di più sugli spigoli, sennò i petali sono ventiquattro sagome nere
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

shader_type spatial;
// Le cose scolpite (statue, tombe, ossa, spade di pietra, lanterne, le rovine delle Vestigia) nello stile antico: prende il posto di scolpita.gdshader (Antico.RIFATTI) coi suoi stessi parametri. La pelle è dipinta
// (tools/antico/scolpite.py): pietra a colpi di scalpello, marmo consumato, osso, bronzo, ferro, legno, tela; il colore di ogni cosa resta il suo, portato fra le tinte di terra. Passata per il traduttore era
// gesso a quadretti, col muschio mimetico e le rune al neon.
// Nei colori dei vertici: R = luce nelle pieghe, G = 0 dove il materiale è un altro, B = spigoli, A = 0 sul terzo materiale (con `ferro`, `alone` e `scrosta` vuol dire altro: vedi lì).
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.40, 0.39, 0.42);
uniform vec3 rupe : source_color = vec3(0.24, 0.24, 0.27);
uniform vec3 altro : source_color = vec3(0.62, 0.47, 0.20);
uniform float altro_metallo = 0.8;
uniform int ferro = 0;              // 1 = il primo materiale è ferro (l'alfa dice quanto è vecchio; a zero, sassi), 2 = il secondo (a zero, cuoio)
uniform vec3 cuoio : source_color = vec3(0.215, 0.145, 0.10);
uniform vec3 altro_luce : source_color = vec3(0.0);
uniform float forza_luce = 0.0;
uniform float luce_giorno = 0.33;
uniform float alone = 0.0;          // le rune: quanto il solco rischiara la pietra attorno (lì l'alfa è quest'alone)
uniform float si_apre = 0.0;         // metri: le cose grandi come una casa, che vicino alla visuale spariscono intere (mi_copre_grande)
uniform float muschio = 0.5;
uniform float colature = 0.6;
uniform float scrosta = 0.0;        // 1 = vernice su legno, che se ne va a scaglie
uniform float licheni = 0.0;
uniform float metallo = 0.0;        // 1 = bronzo
uniform float verderame = 1.0;
uniform float lucida = 0.0;         // giada
uniform float sporco = 0.0;         // ossa
uniform float panno = 0.0;          // 1 = stoffa pesante dimenticata lì: tela lisa, stinta a chiazze, la polvere sulle pieghe (il mantello sul trono)
uniform float neve = 0.0;
uniform float luna = 0.0;
uniform vec4 fiamma = vec4(0.0);    // una fiamma lì accanto: dove (metri della statua) e fin dove arriva
uniform vec3 fiamma_colore : source_color = vec3(0.4, 0.8, 1.0);
uniform float fiamma_giorno = 0.7;
uniform vec4 nocche = vec4(0.0);    // una mano che si stringe (tempio)
uniform float stretta = 0.0;
uniform float velo : hint_range(0.0, 1.0) = 0.0;
uniform vec2 corsi = vec2(0.0);     // i muri fatti di conci: altezza della fila, lunghezza della pietra
uniform vec4 tondo = vec4(0.0);
global uniform float notte;
global uniform float bagnato;

varying vec3 pl;                    // metri della cosa com'è stata scolpita: la pelle sta su di lei, anche se dondola o è caduta
varying vec3 nl;
varying vec3 nm;
varying vec3 pm;
varying vec3 alla_fiamma;
varying flat vec3 storta;           // dove comincia il riquadro: due cose uguali non hanno le stesse macchie

void vertex() {
	pl = VERTEX;
	nl = NORMAL;
	if (stretta != 0.0) {
		float quanto = nocche.w < 0.5 ? smoothstep(nocche.x - 0.05, nocche.x + 0.30, VERTEX.y) * step(0.95, VERTEX.z) : smoothstep(nocche.y - 0.10, nocche.y + 0.35, VERTEX.z);
		float seno = sin(stretta * quanto), coseno = cos(stretta * quanto);
		vec2 via = VERTEX.yz - nocche.xy;
		VERTEX.yz = nocche.xy + vec2(via.x * coseno + via.y * seno, via.y * coseno - via.x * seno);
		NORMAL.yz = vec2(NORMAL.y * coseno + NORMAL.z * seno, NORMAL.z * coseno - NORMAL.y * seno);
	}
	alla_fiamma = fiamma.xyz - pl;
	pl *= vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	nm = mat3(MODEL_MATRIX) * NORMAL;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = dot(floor(MODEL_MATRIX[3].xz * 4.0), vec2(0.1371, 0.2917));
	storta = corsi.x > 0.0 ? vec3(0.0) : floor(fract(vec3(s, s * 1.73 + 0.3, s * 2.31 + 0.7)) * 256.0) / AL_METRO;
}

void fragment() {
	if (si_apre > 0.0 ? mi_copre_grande(pm, CAMERA_POSITION_WORLD, si_apre) : mi_copre(pm, CAMERA_POSITION_WORLD)) discard;
	// da che lato si guarda la pelle
	vec3 n0 = normalize(nl), an = abs(n0), p = vec3(pl.x, -pl.y, pl.z);
	bool piano = an.y > 0.74, di_lato = an.x > an.z;
	vec3 px = dFdx(p), py = dFdy(p);
	vec2 m = piano ? p.xz : (di_lato ? p.zy : p.xy), gx = piano ? px.xz : (di_lato ? px.zy : px.xy), gy = piano ? py.xz : (di_lato ? py.zy : py.xy);
	m += piano ? storta.xz : (di_lato ? storta.zy : storta.xy);
	// tutto si legge al centro del pixel dipinto, luce compresa (come nel terreno e nelle rupi)
	vec2 t = m * AL_METRO, id = floor(t), manca = (id + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.035 / max(length(dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y + normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz) * 0.07;          // un dito fuori: sulle facce tonde l'ombra di sé stessa faceva la scacchiera
	vec4 v = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	vec3 n = normalize(normalize(nm) + dFdx(nm) * s.x + dFdy(nm) * s.y), q = pl + dFdx(pl) * s.x + dFdy(pl) * s.y;
	float pieghe = v.r, pietra_qui = step(0.5, v.g), al = 1.0 - pietra_qui, spigolo = v.b, sotto = 1.0 - v.a;
	vec2 mc = m + manca;

	// i conci: ogni pietra il suo tono e il suo pezzo di pelle
	float fuga = 0.0, tono = 1.0;
	bool liscia = false;
	if (corsi.x > 0.0 && pietra_qui > 0.5 && sotto < 0.5 && an.y < 0.70) {
		vec2 attorno = q.xz - tondo.xy;
		float u = length(attorno) < tondo.z ? atan(attorno.x, attorno.y) * tondo.w : (di_lato ? q.z : q.x);
		float fila = floor(q.y / corsi.x), sf = 0.5 * mod(fila, 2.0), col = floor(u / corsi.y + sf);
		float orlo = min(corsi.x * 0.5 - abs(q.y - (fila + 0.5) * corsi.x), corsi.y * 0.5 - abs(u - (col + 0.5 - sf) * corsi.y));
		float dado = a_caso(vec2(fila, col)), largo = max(length(gx), length(gy));
		vec2 salto = floor(vec2(dado, fract(dado * 17.3)) * 256.0) / AL_METRO;
		mc += salto;
		float mangiato = textureGrad(scolpite, vec3(mc / 1.6, float(PIETRA)), gx / 1.6, gy / 1.6).a;
		fuga = smoothstep(0.034, 0.010, orlo - 0.045 * smoothstep(0.50, 0.90, mangiato)) * min(1.0, 0.04 / max(largo, 0.001));
		tono = 0.76 + 0.48 * dado;
		liscia = fract(dado * 7.7) > 0.45;          // mezze sono squadrate a scalpello, mezze levigate
	}

	// di che cosa è fatto qui
	int quale = panno > 0.5 ? TELA : metallo > 0.3 ? BRONZO : scrosta > 0.5 ? LEGNO : sporco > 0.0 || luna > 0.0 && forza_luce <= 0.0 ? OSSO : !liscia && (licheni > 0.0 || corsi.x > 0.0 || alone > 0.0) ? PIETRA : MARMO;
	vec3 tinta = antica(colore, 0.55), macchia = vec3(0.066, 0.061, 0.032);          // il lichene
	float quanta = 0.30 + 0.50 * licheni, terzo = sotto;
	if (quale == TELA) { macchia = mix(tinta, vec3(luma(tinta)) * vec3(1.15, 1.0, 0.82), 0.62); quanta = 0.95; }
	else if (quale == BRONZO) { tinta = vec3(0.066, 0.041, 0.019); macchia = vec3(0.030, 0.047, 0.035); quanta = verderame; }
	else if (quale == OSSO) { macchia = vec3(0.044, 0.030, 0.017); quanta = 1.0; }
	else if (quale == LEGNO) { macchia = antica(rupe, 0.55) * 0.80; quanta = smoothstep(0.05, 0.55, sotto); terzo = 0.0; }
	if (ferro == 1) {
		terzo = smoothstep(0.60, 0.95, sotto);
		if (terzo < 0.5) { quale = FERRO; tinta = vec3(0.036, 0.034, 0.033); macchia = vec3(0.078, 0.033, 0.013); quanta = 0.55 + 0.45 * clamp(sotto * 2.0, 0.0, 1.0); }
	} else if (alone > 0.0) terzo = 0.0;
	if (al > 0.5) {
		tinta = antica(altro, 0.55) * 0.80;
		if (ferro == 2) {
			if (sotto > 0.75) { quale = TELA; tinta = antica(cuoio, 0.55); macchia = tinta * 0.6; }
			else { quale = FERRO; tinta = vec3(0.036, 0.034, 0.033); macchia = vec3(0.078, 0.033, 0.013); quanta = 0.55 + 0.45 * clamp(sotto * 2.0, 0.0, 1.0); }
		} else if (altro_metallo > 0.25) { quale = BRONZO; tinta = vec3(0.066, 0.041, 0.019); macchia = vec3(0.030, 0.047, 0.035); quanta = 0.75; }
		else { macchia = tinta; quanta = 0.0; }
	} else if (terzo > 0.5) { tinta = antica(rupe, 0.55); macchia = tinta; quanta = 0.0; }

	vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(quale)), gx / LATO, gy / LATO);
	float macchie = textureGrad(scolpite, vec3(mc / 11.0 + 0.3, 1.0), gx / 11.0, gy / 11.0).a;          // chiazze larghe, in metri
	// il tono: dipinto, più scuro nelle pieghe, più chiaro sugli spigoli consumati
	float chiaro = k.r + 0.20 * clamp(spigolo * 1.25 - 0.15, 0.0, 1.0) * (0.5 + k.b) + 0.16 * (macchie - 0.5);
	chiaro *= mix(0.30, 1.04, smoothstep(0.06, 0.88, pieghe));
	vec3 c = rampa(mix(tinta, macchia, clamp(k.g * quanta, 0.0, 1.0)), clamp(chiaro, 0.0, 1.0)) * tono;
	// la polvere e il fumo che restano in fondo alle pieghe
	c = mix(c, c * vec3(0.80, 0.66, 0.50), smoothstep(0.75, 0.25, pieghe) * 0.8);
	// le colature: righe scure che scendono dove è a picco
	float a_picco = smoothstep(0.75, 0.35, abs(n.y));
	vec2 cs = vec2((di_lato ? q.z : q.x) / 2.6 + storta.x, -q.y / 46.0 + storta.y);
	float cola = smoothstep(0.50, 0.78, textureLod(scolpite, vec3(cs, 0.0), clamp(log2(length(gx) * AL_METRO * 1.6), 0.0, 6.0)).a);
	c *= 1.0 - 0.50 * cola * a_picco * colature * (1.0 - al);
	// la giada: cupa dov'è spessa, accesa sugli orli sottili
	c *= mix(1.0, mix(0.62, 1.75, smoothstep(0.25, 0.80, spigolo)), lucida * (1.0 - sotto) * (1.0 - al));
	c *= 1.0 - 0.72 * fuga;

	// il muschio: sui ripiani e nelle pieghe vicino a terra, a cuscini, con la sua ombra sotto
	float lana = muschio * (1.0 - al) * (ferro == 1 && terzo < 0.5 ? 0.25 : 1.0);
	if (lana > 0.02) {
		float su = n.y * 0.95 + smoothstep(1.3, 0.0, q.y) * 0.30 + smoothstep(0.8, 0.3, pieghe) * 0.18 + (macchie - 0.5) * 1.15 + (k.b - 0.5) * 0.10;
		float limite = mix(1.45, 0.80, clamp(lana, 0.0, 1.0));
		if (su > limite) {
			vec4 w = textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO);
			c = rampa(mix(vec3(0.0250, 0.0275, 0.0095), vec3(0.0460, 0.0370, 0.0130), w.g), clamp(w.r + 0.25 * (smoothstep(limite, limite + 0.25, su) - 0.6), 0.0, 1.0)) * mix(0.45, 1.0, pieghe);
		} else c *= mix(0.50, 1.0, smoothstep(limite, limite - 0.11, su));
	}
	if (neve > 0.0) {
		float su = n.y + (k.b - 0.5) * 0.35 + (macchie - 0.5) * 0.5;
		if (su > 0.60 && pieghe > 0.25) c = vec3(0.300, 0.305, 0.300) * (0.72 + 0.50 * textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO).r);
		else c *= mix(0.60, 1.0, smoothstep(0.60, 0.48, su));
	}
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;

	vec3 luce = vec3(0.0);
	if (forza_luce > 0.0 || alone > 0.0) {
		vec3 lume = alone > 0.0 ? vec3(0.78, 0.20, 0.045) : lume_antico(altro_luce);          // (le rune covano brace, qualunque colore avessero)
		float vivo = 0.86 + 0.14 * sin(TIME * 1.7 + storta.x * 9.0);
		if (alone > 0.0) {          // le rune: ogni segno respira per conto suo, e qualcuno è spento da un pezzo
			float riga = floor(pl.y / 0.40) + storta.y * 31.0, d = a_caso(vec2(riga, 3.0));
			vivo = d < 0.30 ? 0.05 : 0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * (0.35 + 0.5 * d) + d * 40.0));
			vivo *= 0.55 + 0.9 * k.r;
			luce += lume * alone * sotto * sotto * notte * vivo * (0.02 + c * 2.2) * (1.0 - al);
		}
		// una zucca, un occhio, una lanterna: il lume sta dentro, perciò è chiaro dove la buccia si guarda di fronte e scuro di brace verso gli orli (un bronzo non è una lampada: riluce appena del suo)
		float davanti = floor(pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6) * 7.0 + 0.5) / 7.0;
		vec3 buccia = mix(vec3(0.19, 0.075, 0.030), vec3(0.72), davanti) * mix(0.25, 1.15, smoothstep(0.15, 0.62, k.r)) * (1.0 - 0.45 * clamp(k.g, 0.0, 1.0));
		luce += lume * min(forza_luce, 1.35) * al * mix(luce_giorno, 1.0, notte) * vivo * (al > 0.5 && quale == BRONZO ? c * 1.6 * mix(0.35, 1.0, k.r * 1.6) : buccia);
	}
	if (luna > 0.0) luce += c * vec3(0.62, 0.60, 0.55) * luna * notte * (1.0 - al) * pieghe * (0.35 + 0.65 * clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
	if (fiamma.w > 0.0) {
		float lontana = length(alla_fiamma), verso_lei = dot(alla_fiamma / max(lontana, 0.001), n0);
		float arriva = pow(clamp(1.0 - lontana / fiamma.w, 0.0, 1.0), 1.8) * (0.12 * mix(smoothstep(-0.75, -0.40, verso_lei), 1.0, velo) + 0.88 * clamp(verso_lei * 0.85 + 0.15, 0.0, 1.0) + velo * clamp(0.35 - verso_lei, 0.0, 1.0) * (0.45 + 0.75 * pieghe));
		float passi = TONI * 1.5;
		arriva = floor(arriva * passi + 0.5) / passi;          // si ferma a gradini come le altre luci
		luce += (c + 0.006) * lume_antico(fiamma_colore) * arriva * mix(fiamma_giorno, mix(4.6, 2.0, fredda(fiamma_colore)), notte) * (0.86 + 0.09 * sin(TIME * 9.0 + storta.x) + 0.05 * sin(TIME * 23.0 + storta.y * 3.0));
	}
	EMISSION = luce;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

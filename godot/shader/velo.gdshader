shader_type canvas_item;
render_mode unshaded;
#include "res://shader/velo_luoghi.gdshaderinc"
// Il velo del caricamento (velo.gd): la notte dei Regni e, in mezzo, l'anello di luna del gioco: giada spezzata in alto,
// orlata di bronzo, con la luna rossa dentro. La luce sale dal basso lungo i due bracci fino alla rottura (`quanto`) e intanto la
// luna cresce, da falce a piena. Le misure dell'anello sono quelle dell'emblema (emblemi.gd).
// Stile antico (31 dicembre): lo stesso cielo della soglia, rosso e nero, col fumo a falde e le braci che salgono; si guarda a quadretti di due o tre punti dello
// schermo, con pochi toni. Le misure degli orli (`px`) si calcolano: sui quadretti `fwidth` farebbe zero dentro e un salto sul bordo.
// p = punto dello schermo attorno al centro dell'anello, in raggi (1 = mezzo della fascia di giada, y verso il basso).

uniform vec2 misura = vec2(1600.0, 900.0);          // schermo (solo le proporzioni)
uniform vec2 centro = vec2(0.5, 0.385);
uniform float raggio = 0.205;                       // in altezze di schermo
uniform float quanto : hint_range(0.0, 1.0) = 0.0;
uniform float coperto : hint_range(0.0, 1.0) = 1.0; // si chiude: 0 niente, 1 copre tutto
uniform bool dalla_luna = true;                     // si chiude nella luce della luna (sennò: la nebbia della notte)
uniform float chiaro : hint_range(0.0, 1.0) = 0.0;  // la luce della luna che si ritira
uniform float apre : hint_range(0.0, 1.0) = 0.0;    // si apre: l'anello si allarga e dentro c'è il mondo
uniform int posto = 0;                              // le sagome in fondo (velo_luoghi.gdshaderinc), 0 = nessuna
uniform vec3 tinta : source_color = vec3(0.45, 0.60, 1.0);       // l'aria del posto dove si arriva
uniform float arrivo : hint_range(0.0, 1.0) = 0.0;  // quanto si vedono sagome e aria del posto

const float ROTTO = 0.40;                           // mezza apertura della rottura (radianti)
const vec3 LUCE_LUNA = vec3(1.0, 0.36, 0.17);

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return n(p) * 0.5 + n(p * 2.1 + 7.3) * 0.27 + n(p * 4.3 + 3.1) * 0.15 + n(p * 8.7) * 0.08; }

float stelle(vec2 p, float fitte, float quante) {
	vec2 c = floor(p * fitte), f = fract(p * fitte) - 0.5;
	float caso = h(c);
	if (caso > quante) { return 0.0; }
	vec2 dove = (vec2(h(c + 3.1), h(c + 7.7)) - 0.5) * 0.7;
	float grande = mix(0.035, 0.10, pow(h(c + 1.7), 3.0));
	float d = length(f - dove);
	float trema = 0.62 + 0.38 * sin(TIME * (0.7 + 1.9 * h(c + 9.2)) + caso * 90.0);
	return (smoothstep(grande, 0.0, d) + 0.35 * smoothstep(grande * 3.5, 0.0, d)) * trema * mix(0.5, 1.0, h(c + 5.5));
}

// braci che salgono dal basso, storte dal vento, e si spengono a metà cielo
float braci(vec2 q, float fitte, float seme) {
	vec2 g = q * fitte + vec2(sin(q.y * 1.7 + TIME * 0.5 + seme) * 0.35, TIME * (0.30 + 0.05 * seme));
	vec2 c = floor(g), f = fract(g) - 0.5;
	float caso = h(c + seme * 17.0);
	if (caso > 0.16) { return 0.0; }
	vec2 dove = (vec2(h(c + 2.3), h(c + 6.1)) - 0.5) * 0.7;
	float grande = 0.030 + 0.055 * h(c + 4.4);
	vec2 d = abs(f - dove);
	return step(max(d.x, d.y), grande) * (0.55 + 0.45 * sin(TIME * (3.0 + 5.0 * h(c + 8.8)) + caso * 70.0));
}

vec3 notte(vec2 uv, vec2 q, float luna) {
	// nero in alto, sangue e ruggine verso il basso, dove si raccoglie il fumo
	vec3 c = mix(vec3(0.010, 0.006, 0.007), mix(vec3(0.120, 0.034, 0.020), tinta * 0.110 + vec3(0.040, 0.014, 0.010), arrivo * 0.75), smoothstep(0.10, 1.0, uv.y));
	c += vec3(1.0, 0.72, 0.52) * (stelle(q, 7.0, 0.16) * 0.42 + stelle(q + 4.0, 15.0, 0.12) * 0.22) * smoothstep(0.80, 0.20, uv.y);
	// due falde di fumo dall'orlo netto: quella dietro larga e lenta, quella davanti più scura, accesa sul bordo verso la luna
	float verso_luna = smoothstep(4.6, 0.8, length(q));
	vec2 a = vec2(q.x * 0.42 + TIME * 0.012, q.y * 1.05 + 2.0);
	float n1 = fbm(a);
	c = mix(c, c * 0.45 + (vec3(0.105, 0.030, 0.020) + tinta * 0.028 * arrivo) * (0.5 + 0.9 * verso_luna * (0.35 + 0.65 * luna)), step(0.47, n1) * 0.80);
	vec2 b = vec2(q.x * 0.62 - TIME * 0.021, q.y * 1.9 + 9.0);
	float n2 = fbm(b), orlo = fbm(b + normalize(-q + 1e-4) * vec2(0.62, 1.9) * 0.045);
	float dentro = step(0.545, n2);
	vec3 nera = vec3(0.022, 0.009, 0.008) + (vec3(0.300, 0.080, 0.038) * (0.4 + 0.6 * luna)) * verso_luna * step(orlo, 0.545);
	c = mix(c, nera, dentro * 0.86);
	// la foschia bassa, del colore del posto
	float bassa = fbm(vec2(q.x * 0.9 - TIME * 0.022, q.y * 2.6 + 4.0));
	c += (vec3(0.150, 0.048, 0.024) * (1.0 - 0.45 * arrivo) + tinta * 0.110 * arrivo) * smoothstep(0.34, 0.80, bassa) * smoothstep(0.55, 1.0, uv.y) * (0.55 + 0.45 * luna);
	c += vec3(1.0, 0.42, 0.12) * (braci(q, 2.6, 1.0) + braci(q + 3.0, 4.3, 2.0) * 0.7) * smoothstep(0.12, 0.75, uv.y) * 0.85;
	return c;
}

float scheggia(vec2 p, vec2 c, float giro, vec2 m) {
	p -= c;
	float s = sin(giro), k = cos(giro);
	p = vec2(k * p.x + s * p.y, -s * p.x + k * p.y) / m;
	return abs(p.x) + abs(p.y) * 0.8 + 0.25 * abs(p.x + p.y);
}

void fragment() {
	float passo = max(1.0, floor(misura.y / 400.0 + 0.5));
	vec2 uv = (floor(UV * misura / passo) + 0.5) * passo / misura;
	vec2 q = (uv - centro) * vec2(misura.x / misura.y, 1.0) / raggio;
	float ingrandisce = 1.0 + 7.5 * apre * apre * apre + 0.35 * apre;
	vec2 p = q / ingrandisce;
	float r = length(p);
	float px = passo * 0.55 / (misura.y * raggio * ingrandisce) + 1e-4;
	float ang = atan(p.x, -p.y);                      // 0 in cima, ±PI in basso
	float aa = abs(ang);
	float pieno = smoothstep(0.965, 1.0, quanto);     // alla fine la luce salta la rottura

	vec3 col = sagome(notte(uv, q, quanto), vec2((uv.x - 0.5) * misura.x / misura.y, 1.0 - uv.y), posto, tinta, quanto, passo * 0.55 / misura.y, arrivo);

	// ---- la luna: mari larghi e morbidi, crateri; cresce da falce a piena
	const float RL = 0.585;
	float sfera = sqrt(max(0.0, 1.0 - r * r / (RL * RL)));
	float disco = 1.0 - smoothstep(RL - px, RL + px, r);
	vec2 s = p / (0.62 + 0.38 * sfera) / 1.25;
	float mari = smoothstep(0.43, 0.60, fbm(s * 2.5 + vec2(3.1, 8.4))) * smoothstep(0.62, 0.20, length(s - vec2(-0.08, -0.06)));
	vec3 pietra = mix(vec3(1.0, 0.86, 0.72), vec3(0.74, 0.17, 0.085), smoothstep(0.10, 0.75, mari + 0.35 * smoothstep(0.40, 0.62, fbm(s * 5.2 + 4.0)))) * (0.86 + 0.22 * fbm(s * 15.0));
	for (int i = 0; i < 6; i++) {
		vec2 c = vec2(h(vec2(float(i), 2.7)), h(vec2(5.1, float(i)))) * 0.66 - 0.33;
		float k = length(s - c) / (0.026 + 0.040 * h(vec2(float(i), 9.3)));
		pietra *= 1.0 - 0.15 * smoothstep(1.0, 0.75, k);
		pietra += 0.12 * smoothstep(0.30, 0.0, abs(k - 1.0)) * smoothstep(0.6, -0.6, dot(normalize(s - c + 1e-4), normalize(vec2(1.0, 0.7))));
	}
	pietra *= 0.74 + 0.30 * pow(sfera, 0.6);
	float fase = mix(2.45, 0.0, smoothstep(0.0, 0.95, quanto));     // da dove viene la luce: quasi da dietro … di fronte
	vec3 normale = vec3(p / RL, sfera);
	float illumina = smoothstep(-0.10, 0.22, dot(normale, normalize(vec3(-sin(fase) * 0.93, -sin(fase) * 0.36, cos(fase)))));
	vec3 cinerea = vec3(0.090, 0.026, 0.022) * (0.55 + 0.75 * pietra);  // la parte in ombra si intravede
	float alone = exp(-max(r - RL, 0.0) * 2.6) * (0.08 + 0.36 * quanto);
	col += LUCE_LUNA * alone * smoothstep(3.2, 0.6, r);
	col = mix(col, mix(cinerea, pietra, illumina), disco);
	float nube = smoothstep(0.46, 0.80, fbm(vec2(p.x * 1.2 - TIME * 0.035, p.y * 5.0 + 2.0))) * smoothstep(0.30, 0.05, abs(p.y - 0.26)) * smoothstep(0.92, 0.40, r);
	col = mix(col, vec3(0.105, 0.030, 0.024), nube * 0.70);

	// ---- l'anello: giada con le vene, intagliata a onde, fra due orli d'oro; la luce la riempie dal basso
	const float LARGO = 0.122;
	float d = (r - 1.0) / LARGO;
	float rotto = ROTTO + 0.075 * n(vec2(r * 21.0, sign(p.x) * 9.0)) + 0.03 * sign(p.x);
	float intero = smoothstep(rotto, rotto + 0.015, aa);
	float corpo = (1.0 - smoothstep(1.0 - px / LARGO, 1.0 + px / LARGO, abs(d))) * intero;
	float strada = 1.0 - (aa - ROTTO) / (PI - ROTTO);                 // 0 in basso … 1 alla rottura
	float fronte = quanto * 1.03 - strada;
	float acceso = smoothstep(-0.012, 0.030, fronte);
	float punta = exp(-abs(fronte) * 26.0) * smoothstep(0.0, 0.03, quanto) * (1.0 - pieno);
	vec2 dir = p / max(r, 1e-3);
	float tondo = clamp(1.0 - d * d, 0.0, 1.0);
	float luce = 0.5 + 0.5 * dot(dir * d, normalize(vec2(-0.5, -0.85)));
	float vene = fbm(vec2(aa * 4.0 + 3.0 * step(0.0, p.x), r * 7.2) + fbm(p * 4.0) * 2.4);
	vec3 giada = mix(vec3(0.022, 0.050, 0.044), vec3(0.150, 0.225, 0.180), luce * 0.72 + tondo * 0.20);      // spenta è pietra vecchia: la giada si vede solo dove arriva la luce
	vec3 viva = mix(vec3(0.045, 0.390, 0.270), vec3(0.480, 0.930, 0.660), luce * 0.62 + tondo * 0.30);
	viva = mix(viva, vec3(0.92, 1.0, 0.96), smoothstep(0.52, 0.80, vene) * 0.75);
	giada = mix(giada, vec3(0.300, 0.340, 0.270), smoothstep(0.56, 0.80, vene) * 0.40);
	vec3 pasta = mix(giada, viva, acceso);
	pasta = mix(pasta, pasta * 0.55, smoothstep(0.46, 0.20, vene) * 0.5);
	float onda = abs(d - 0.34 * sin(aa * 21.0));
	float solco = smoothstep(0.17, 0.05, onda) + 0.8 * smoothstep(0.09, 0.02, abs(abs(d) - 0.66));
	float cresta = smoothstep(0.17, 0.05, abs(d - 0.34 * sin(aa * 21.0) + 0.17));
	pasta = mix(pasta, pasta * 0.45, clamp(solco, 0.0, 1.0) * mix(0.75, 0.45, acceso));
	pasta += vec3(0.5, 0.8, 0.7) * cresta * mix(0.10, 0.22, acceso);
	pasta += vec3(0.75, 1.0, 0.92) * punta * 0.9;
	col = mix(col, pasta, corpo);
	vec3 oro = mix(vec3(0.300, 0.170, 0.075), vec3(0.900, 0.640, 0.340), clamp(0.5 - 0.5 * dir.y - 0.25 * dir.x, 0.0, 1.0));
	oro = mix(oro * 0.62, oro * 1.15, acceso) + vec3(0.8, 0.9, 0.7) * punta * 0.7;
	float orlo = smoothstep(px / LARGO + 0.075, 0.075, abs(abs(d) - 0.98)) * intero;
	col = mix(col, oro, orlo);
	// cinque fasce d'oro con la gemma, come nell'emblema
	const float PASSO = 1.0053;
	float af = aa > 2.6 ? PI - aa : abs(aa - floor(aa / PASSO + 0.5) * PASSO);
	float fascia = smoothstep(0.052 + px, 0.052 - px, af) * smoothstep(1.22 + px / LARGO, 1.22 - px / LARGO, abs(d)) * step(0.7, aa);
	vec3 metallo = mix(vec3(0.270, 0.150, 0.065), vec3(0.900, 0.640, 0.330), clamp(luce * 0.85 + 0.25 * tondo, 0.0, 1.0)) * mix(0.62, 1.1, acceso);
	metallo *= 1.0 - 0.5 * smoothstep(px * 1.6, 0.0, abs(af - 0.037));
	float gemma = length(vec2(af, d * LARGO)) / 0.027;
	vec3 occhio = mix(vec3(0.120, 0.020, 0.016), mix(vec3(0.260, 0.060, 0.045), vec3(1.0, 0.560, 0.300), acceso), smoothstep(1.0, 0.0, length(vec2(af, d * LARGO + 0.010)) / 0.027));
	metallo = mix(metallo, occhio, smoothstep(1.1, 0.9, gemma));
	col = mix(col, metallo, fascia);
	// le schegge sospese nella rottura: si accendono per ultime
	float galleggia = 0.014 * sin(TIME * 0.9);
	float f1 = scheggia(p, vec2(0.02, -1.02 + galleggia), 0.35, vec2(0.060, 0.090));
	float f2 = scheggia(p, vec2(-0.20, -0.99 - galleggia), -0.5, vec2(0.040, 0.066));
	float f3 = scheggia(p, vec2(0.225, -1.00 + galleggia * 0.7), 0.9, vec2(0.034, 0.054));
	float sch = min(f1, min(f2, f3));
	vec3 pezzo = mix(vec3(0.070, 0.120, 0.100), vec3(0.720, 1.0, 0.840), clamp(0.30 + 0.70 * pieno - (p.y + 1.0) * 2.2, 0.0, 1.0));
	col = mix(col, pezzo * (0.75 + 0.35 * smoothstep(0.55, 0.45, sch)), smoothstep(1.0 + px * 14.0, 1.0, sch));
	// il chiarore della giada accesa, e quello del ponte di luce sulla rottura
	float vicino = exp(-abs(r - 1.0) * 6.5);
	float arco = mix(acceso * intero, 1.0, pieno);
	col += vec3(0.16, 0.62, 0.52) * vicino * arco * (0.24 + 0.05 * sin(TIME * 1.7)) * (1.0 - corpo * 0.75);
	col += vec3(0.55, 1.0, 0.86) * exp(-abs(r - 1.0) * 15.0) * punta * 0.55;
	col += vec3(0.62, 1.0, 0.88) * exp(-abs(d) * 1.9) * pieno * (1.0 - intero) * 0.55;

	// ---- si arriva dalla luce della luna, che si ritira dentro il disco
	if (chiaro > 0.0) {
		float ampio = mix(0.35, 9.0, chiaro * chiaro);
		float bagliore = smoothstep(ampio, ampio * 0.15, length(q)) * smoothstep(0.0, 0.22, chiaro);
		col = mix(col, vec3(1.0, 0.70, 0.50), clamp(bagliore + chiaro * chiaro * 0.9, 0.0, 1.0));
	}
	// pochi toni, come il cielo del gioco: i gradini stanno sulla luce, il colore resta suo
	float l = max(sqrt(max(col.r, max(col.g, col.b))), 0.004);
	float tono = floor(l * 24.0 + 0.5 + (h(floor(uv * misura / passo)) - 0.5) * 0.30) / 24.0;
	col *= (tono * tono) / (l * l);

	// ---- quanto copre
	float a = 1.0;
	if (coperto < 1.0) {
		if (dalla_luna) {
			a = smoothstep(0.0, 1.0, coperto * 1.8 - length(q) * 0.13);
		} else {
			a = smoothstep(0.0, 0.55, coperto * 1.55 - fbm(q * 0.8 + 3.0) + 0.0 * TIME);
			a = max(a, smoothstep(0.75, 1.0, coperto));
		}
	}
	if (apre > 0.0) {
		// dentro l'anello il velo svanisce, fuori resta finché l'anello non è uscito dallo schermo
		float dentro = smoothstep(1.0 - LARGO * 0.95, 1.0 - LARGO * 1.6, r);
		a = mix(1.0, 1.0 - smoothstep(0.04, 0.42, apre), dentro);
		a *= 1.0 - smoothstep(0.86, 1.0, apre);
	}
	COLOR = vec4(col, a);
}

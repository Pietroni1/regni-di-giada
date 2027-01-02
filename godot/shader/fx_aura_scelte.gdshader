shader_type spatial;
// Le auree che chiunque può scegliersi (aura_via.gd, forme di tools/effetti/aure.py): le facce di Omote, le carte di Nanashi, le campane di Kotoba, la catena spezzata, le lanterne nere, il loto. In una mesh
// sola come quelle di classe, ma ognuna si muove a modo suo (`moto`): non è sei volte lo stesso giro con un oggetto diverso.
// Quasi tutto si conta **da chi guarda** (`verso_chi`): chi gioca si vede di spalle, e lì davanti resta sempre un varco.
//   UV2.x  0 il corpo · 4 una lingua della vampata · 6 una lingua attaccata a un punto della figura (VERTEX; COLOR.r quanto è alta in metri, g il suo caso) · 7 il rotolo che scorre
//   UV2.y  quale figura · COLOR: r quanta luce arriva nelle pieghe, b spigolo, a·16 la sua pelle · UV: vedi aure.py
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/fx_aura.gdshaderinc"

const int CARTA = 10, TRUCCO = 11, CARTA_NERA = 12, PETALO = 13, BOCCHE = 14;          // le pelli che non stanno nella pila
const float GIRO = 6.2831853;
uniform int moto = 1;                     // 1 maschere · 2 fogli · 3 campane · 4 catene · 5 lanterne · 6 loto
uniform float quante = 5.0;
uniform vec4 posa[16];                    // a che punto del giro (0 davanti a chi guarda, 0,5 di là da chi la porta), raggio, quota, misura

varying vec4 dati;                        // luce nelle pieghe, spigolo, quanto è viva la sua brace, quanto si combatte
varying vec2 uvm;
varying float grande;
varying float cuore;                      // del petalo: 1 sulla faccia di dentro
varying flat float chi;
varying flat int pelle;
varying flat int cosa;
varying flat int quale;

mat3 gx(float a) { return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(a), sin(a)), vec3(0.0, -sin(a), cos(a))); }
mat3 gy(float a) { return mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a))); }
mat3 gz(float a) { return mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0)); }
vec3 verso(float a) { return vec3(sin(a), 0.0, cos(a)); }
// Di là da chi la porta si passa sopra il suo nome, non attraverso: gli elmi alti arrivano fin lì.
float sopra_nome(float a) { return pow(max(-cos(a), 0.0), 3.0); }
float in_giro(float r) { return mod(r + PI, GIRO) - PI; }
// Chi gira si tiene fuori dal varco davanti a chi guarda: lo salta in fretta, da un lato all'altro.
float scansa(float r, float varco) { r = in_giro(r); return r + varco * (1.0 - abs(r) / PI) * clamp(r * 5.0, -1.0, 1.0); }

// La catena: a che punto sta l'anello `j` (anche a metà). Un giro e poco più, storto: passa ai piedi davanti a chi guarda e sopra la testa di là. Va a strappi, e dopo ogni strappo un tremito le corre addosso.
vec3 via_catena(float j, float t, float lotta, float verso_chi) {
	float u = j / (quante - 1.0), capo = max(abs(u - 0.5) - 0.36, 0.0) / 0.14, tira = t / 1.9, f = fract(tira), rho = GIRO * (1.08 * (0.5 - u)) + 0.22 * capo * capo * sign(u - 0.5) + PI - 0.74 * (floor(tira) + smoothstep(0.0, 0.30, f)), a = in_giro(rho);
	a += 0.07 * sin(2.0 * a);                                            // (di lato la strada è più lunga: gli anelli restano a contatto)
	float trema = exp(-5.0 * max(f - 0.16, 0.0)) * smoothstep(0.05, 0.18, f) * (0.050 + 0.05 * lotta);          // (i due capi pendono, e di tanto vanno meno avanti: sennò gli anelli si staccano)
	float raggio = 1.10 + 0.17 * lotta + 0.34 * (u - 0.5) + 0.10 * sin(3.0 * rho + 1.0 + 0.4 * t) + trema * sin(j * 1.1 - t * 34.0);
	float y = 1.40 - 1.04 * cos(a) + 0.46 * sopra_nome(a) + 0.16 * sin(2.0 * rho + 0.9 + 0.5 * t) + 0.30 * (u - 0.5) + trema * cos(j * 1.3 - t * 29.0) - 0.24 * capo * capo;
	return verso(verso_chi + a) * raggio + vec3(0.0, max(y, 0.16), 0.0);
}

// Il rotolo: nasce basso da un lato, passa di là sopra la testa, scende e brucia dall'altro. `w` quale dei due.
vec3 via_rotolo(float s, float w, float t, float lotta, float verso_chi) {
	float a = mix(0.17, 0.83, w < 0.5 ? s : 1.0 - s) * GIRO + 0.16 * sin(t * 0.37 + w * 2.0);
	float raggio = (w < 0.5 ? 1.04 : 1.30) + 0.18 * lotta + 0.09 * sin(s * 10.0 - t * 1.3 + w), y = (w < 0.5 ? 0.62 + 2.12 * pow(sin(PI * s), 0.8) : 0.34 + 0.95 * sin(PI * s)) + 0.085 * sin(s * 15.0 - t * 2.4 + w * 3.0);
	return verso(verso_chi + a) * raggio + vec3(0.0, y, 0.0);
}

void vertex() {
	cosa = int(UV2.x + 0.5);
	float t = stato.x, lotta = stato.y;
	vec3 occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, resta = vec3(stato.z, 0.0, stato.w), p = VERTEX, n = NORMAL;
	uvm = UV;
	grande = 1.0;
	cuore = 0.0;
	pelle = int(COLOR.a * 16.0 + 0.5);
	quale = 0;
	if (cosa == 4) {
		float via, s;
		VERTEX = au_vampata(floor(COLOR.r * 16.0 + 0.5), UV2.y, UV, occhio, s, via);
		NORMAL = vec3(0.0, 1.0, 0.0);
		chi = s;
		dati = vec4(1.0, 0.0, 0.0, via);
	} else {
		quale = int(UV2.y + 0.5);
		float k = float(quale), verso_chi = atan(occhio.x, occhio.z), q = sboccia(nata * 1.7 - 0.6 * k / quante), vivo = 0.0, torna = clamp(q, 0.0, 1.0);
		vec4 g = posa[min(quale, 15)];
		chi = k * 3.1 + 0.7;
		vec3 dove = vec3(0.0), su = vec3(0.0, 1.0, 0.0);
		mat3 b = mat3(1.0);
		if (moto == 1) {
			// le maschere stanno ferme a guardare chi le guarda; ogni tanto si cambia scena: giù una quinta e avanti di un posto, girando su sé stesse
			float u = t / 2.7 + 0.35, f = fract(u), prima = floor(u), r = in_giro((k + 0.5 + prima + sboccia(f / 0.30)) * GIRO / quante), spin = (mod(k, 2.0) < 0.5 ? 1.0 : -1.0) * GIRO * smoothstep(0.0, 0.27, f);
			float china = mix(pn_h(k * 3.7 + prima * 1.9) - 0.5, pn_h(k * 3.7 + prima * 1.9 + 1.9) - 0.5, smoothstep(0.0, 0.30, f));
			vec3 f1 = verso(verso_chi + r);
			dove = f1 * (g.y + 0.20 * lotta) + vec3(0.0, g.z - 0.70 * cos(r) + 0.62 * sopra_nome(r) + 0.05 * sin(t * 1.3 + chi) - 0.22 * sin(PI * smoothstep(0.0, 0.30, f)), 0.0);
			vec3 z = normalize(normalize(occhio - dove) + f1 * 0.40 * abs(sin(r)) + vec3(0.0, -0.10, 0.0)), x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
			b = mat3(x, cross(z, x), z) * gy(spin + 0.09 * lotta * sin(t * 27.0 + chi)) * gz(0.85 * china) * gx(0.10 * sin(t * 0.9 + chi) + 0.10 * lotta * sin(t * 21.0 + chi * 2.0));
			vivo = 0.55 + 0.25 * sin(t * 2.1 + chi) + 0.35 * lotta;
			grande = g.w;
		} else if (moto == 2) {
			// le pagine salgono da terra ai lati, sventolando, e intanto bruciano dal fondo: in cima ne resta l'orlo
			float giri = t * (0.115 + 0.035 * pn_h(chi)) + k / quante, u = fract(giri), s = chi + floor(giri) * 5.3, r = (mod(k, 2.0) < 0.5 ? -1.0 : 1.0) * mix(0.72, 2.70, pn_h(s + 1.0)) + 0.9 * (u - 0.5);
			dove = verso(verso_chi + r) * (0.82 + 0.50 * pn_h(s + 2.0) + 0.16 * sin(u * 9.0 + s) + 0.2 * lotta) + vec3(0.0, 0.06 + 2.70 * u + 0.05 * sin(t * 2.2 + s), 0.0);
			b = gy(verso_chi + 1.1 * sin(t * 0.8 + s)) * gx(-0.25 + 0.75 * sin(t * 1.25 + s * 2.0)) * gz(0.8 * sin(t * 0.95 + s * 1.3));
			vivo = mix(-0.12, 1.06, pow(u, 1.25));
			if (cosa == 6) p.y = mix(-0.70, 0.70, vivo) + 0.04;
			p.z += 0.55 * p.x * p.x * sin(t * 1.1 + s) + 0.085 * sin(p.y * 4.2 + t * 5.0 + s);
			grande = (0.36 + 0.10 * pn_h(s + 4.0)) * smoothstep(0.0, 0.10, u);
		} else if (moto == 3) {
			// le campane non girano: appese a una trave che non c'è, ognuna col suo dondolio; quando arriva in fondo batte, e le bocche si accendono
			float r = g.x * GIRO + 0.16 * sin(t * 0.31 + chi * 2.0), w = t * (2.05 / sqrt(g.w + 0.55)) + chi * 1.7, forte = 0.34 + 0.34 * lotta;
			vec3 f1 = verso(verso_chi + r);
			dove = f1 * (g.y + 0.18 * lotta) + vec3(0.0, g.z + 0.04 * sin(t * 0.8 + chi), 0.0);
			b = gy(verso_chi + r * 0.5 + 0.35 * sin(chi * 4.0)) * gz(forte * sin(w)) * gx(0.10 * sin(w * 0.73 + 1.0)) * gy(quale == 1 ? PI * 0.5 - r * 0.5 - 0.35 * sin(chi * 4.0) + 0.4 * sin(t * 0.35) : t * 0.12 + chi);          // (la spaccata tiene la crepa verso chi guarda)
			vivo = smoothstep(0.80, 1.0, abs(sin(w - 0.25)));
			su = normalize(-(gy(verso_chi + r * 0.5 + 0.35 * sin(chi * 4.0)) * gz(1.5 * forte * sin(w - 0.55)))[1] + resta * 0.6);          // il battaglio è una lingua di fuoco, e arriva dopo
			grande = g.w;
		} else if (moto == 4) {
			float j = min(k, quante - 1.0);
			vec3 qui = via_catena(j, t, lotta, verso_chi), y = normalize(via_catena(j - 0.5, t, lotta, verso_chi) - via_catena(j + 0.5, t, lotta, verso_chi)), x = normalize(cross(y, vec3(qui.x, 0.0, qui.z)));
			float rulla = (mod(j, 2.0) < 0.5 ? 0.0 : PI * 0.5) + 0.35 * sin(j * 0.9 + t * 0.7) + 0.3;
			b = mat3(x, y, cross(x, y)) * gy(rulla);
			dove = qui;
			if (k > quante - 0.5) {                                          // il ceppo, appeso all'ultimo anello: pende dritto e sbatte
				float w = t * 3.1;
				dove -= y * 0.13;
				b = gy(verso_chi + 0.7 * sin(t * 0.6)) * gz(0.30 * sin(w) + 0.25 * lotta * sin(w * 2.3)) * gx(0.22 * sin(w * 0.8 + 1.0));
			}
			vivo = max(smoothstep(quante - 9.0, quante - 1.5, k), smoothstep(4.5, 0.0, k));
			grande = g.w;
			q = sboccia(nata * 1.7 - 0.6 * k / quante);
		} else if (moto == 5) {
			// le lanterne vanno alla deriva in due file: quella bassa fa il giro, e davanti a chi guarda scende fino ai polpacci (la schiena resta libera); quella alta va e viene sopra le spalle.
			// La brace passa dall'una all'altra, e quelle che lascia quasi si spengono
			float bassa = step(k, 2.5), r = mix(g.x * GIRO + 0.42 * sin(t * 0.23 + chi), scansa(g.x * GIRO + t * 0.19, 0.30), bassa), soffio = t * 0.9 + chi;
			dove = verso(verso_chi + r) * (g.y + 0.20 * lotta) + vec3(0.0, g.z - 0.58 * bassa * cos(r) + 0.11 * sin(t * 0.62 + chi * 1.7) + 0.05 * sin(t * 1.9 + chi), 0.0) + resta * 0.45;
			b = gy(chi * 2.0 + 0.5 * sin(t * 0.3 + chi)) * gz(0.16 * sin(soffio * 1.3) + (0.10 + 0.20 * lotta) * sin(soffio * 2.9)) * gx(0.14 * sin(soffio));
			mat3 tira = mat3(1.0);
			float corre = length(resta);
			if (corre > 0.02) {          // se si corre il filo si tende e la lanterna resta indietro
				vec3 ax = cross(vec3(0.0, -1.0, 0.0), resta / corre);
				float an = 1.1 * corre, c = cos(an), s = sin(an);
				tira = mat3(vec3(c + ax.x * ax.x * (1.0 - c), ax.x * ax.z * 0.0, ax.x * ax.z * (1.0 - c)), vec3(0.0, c, 0.0), vec3(ax.x * ax.z * (1.0 - c), 0.0, c + ax.z * ax.z * (1.0 - c)));
				tira[0].y = ax.z * s;
				tira[2].y = -ax.x * s;
				tira[1].x = -ax.z * s;
				tira[1].z = ax.x * s;
			}
			b = tira * b;
			vivo = mix(0.46, 1.15, pow(0.5 + 0.5 * cos(t * 0.95 - k * GIRO / quante), 1.5)) * (0.86 + 0.14 * sin(t * 13.0 + chi * 5.0) * sin(t * 7.3 + chi));
			vivo = max(vivo, 0.75 * lotta);
			grande = g.w;
		} else {
			// il loto: due corone di petali che si aprono e si chiudono attorno alle gambe, con la brace in fondo al fiore; sei se ne staccano e salgono, e in cima la brace se li è mangiati
			float apre, curva_;
			if (k < 9.5) {
				float di_fuori = 1.0 - mod(k, 2.0), a = (k + 0.5) / 10.0 * GIRO + verso_chi + 0.10 * sin(t * 0.5 + chi);
				apre = mix(0.34, 0.78, 0.5 + 0.5 * sin(t * 0.85 + di_fuori * 0.6)) + 0.05 * sin(t * 1.7 + chi) + 0.24 * lotta + 0.38 * di_fuori + clamp(0.9 * dot(verso(a), resta), -0.45, 0.45);          // (correndo il vento li piega tutti indietro)
				curva_ = 1.15 + 0.15 * pn_h(chi + 1.0);          // (vanno in fuori e poi in su: dritti erano assi)
				dove = verso(a) * (0.28 + 0.14 * di_fuori + 0.10 * lotta) + vec3(0.0, 0.02, 0.0);
				dove.y += dot(dove.xz * 2.0, pende);
				b = gy(a + PI) * gx(-apre);
				grande = g.w * (0.84 + 0.16 * di_fuori + 0.14 * pn_h(chi)) * torna;
				p.x *= 1.38;
			} else {
				float giri = t * (0.085 + 0.02 * pn_h(chi)) + k * 0.1717, u = fract(giri), s = chi + floor(giri) * 5.3, r = (mod(k, 2.0) < 0.5 ? -1.0 : 1.0) * mix(0.90, 2.45, pn_h(s + 1.0)) + 0.55 * (u - 0.5);
				dove = verso(verso_chi + r) * (1.06 + 0.26 * pn_h(s + 2.0) + 0.20 * lotta) + vec3(0.0, 0.50 + 2.35 * u * u * (1.6 - 0.6 * u), 0.0) + resta * 0.4;
				b = gy(verso_chi + 0.25 * r + 1.1 * sin(t * 0.5 + s)) * gz(0.55 * sin(t * 0.63 + s * 2.0)) * gx(-0.25 + 0.60 * sin(t * 0.47 + s));
				curva_ = 1.05 + 0.4 * sin(t * 0.9 + s);
				vivo = max(smoothstep(0.35, 1.0, u), 0.001);
				if (cosa == 6) p.y = max(0.96 - 0.92 * vivo, 0.06);
				grande = g.w * (0.80 + 0.30 * pn_h(s + 4.0)) * smoothstep(0.0, 0.16, u);
				p.y -= 0.45;
				p.x *= 1.15;
			}
			cuore = step(0.25, n.z);
			// il petalo si piega lungo la costa
			float base = k < 9.5 ? 0.0 : 0.45, v = p.y + base, c = cos(curva_ * v), s = sin(curva_ * v), z = p.z;
			p.y = s / curva_ - base;
			p.z = z * c - (1.0 - c) / curva_;
			p.y += z * s;
			n.yz = vec2(n.y * c + n.z * s, n.z * c - n.y * s);
		}
		if (moto != 6) dove += resta * (0.45 + 0.35 * pn_h(chi));
		if (!(moto == 6 && k < 9.5)) { dove = mix(vec3(0.0, 1.1, 0.0), dove, q); grande *= torna; }
		dati = vec4(COLOR.r, COLOR.b, vivo, lotta);
		if (cosa == 0) {
			VERTEX = dove + b * (p * grande);
			NORMAL = normalize(b * n);
		} else if (cosa == 6) {
			float s = chi + COLOR.g * 37.0, alta = COLOR.r * (0.75 + 0.5 * pn_h(s)) * (1.0 + 0.30 * lotta) * torna * (moto == 2 ? smoothstep(0.0, 0.2, vivo) * smoothstep(0.84, 0.55, vivo) : moto == 5 ? 0.55 + 0.45 * vivo : moto == 6 ? smoothstep(1.0, 0.8, vivo) : 1.0);
			vec3 da = dove + b * (p * grande);
			if (moto == 3 && COLOR.g > 0.1) da += verso(verso_chi + PI + (COLOR.g - 0.55) * 3.3) * (0.36 * grande);          // il fuoco che esce dalla bocca e le sale dietro
			if (moto != 3 || COLOR.g > 0.1) su = normalize(vec3(0.0, 1.0, 0.0) + resta * 1.3 + vec3(0.14 * sin(s), 0.0, 0.14 * cos(s * 1.7)));
			vec3 lato = cross(su, occhio - da);
			lato /= max(length(lato), 0.001);
			VERTEX = da + lato * (UV.x * alta * (moto == 3 ? 0.22 : 0.34)) + su * ((UV.y - 0.14) * alta);
			NORMAL = vec3(0.0, 1.0, 0.0);
			chi = s;
		} else {
			float s = UV.y * torna, w = k;
			vec3 qui = via_rotolo(s, w, t, lotta, verso_chi), lungo = normalize(via_rotolo(s + 0.01, w, t, lotta, verso_chi) - via_rotolo(s - 0.01, w, t, lotta, verso_chi));
			vec3 f1 = normalize(vec3(qui.x, 0.0, qui.z)), alto = normalize(cross(f1, lungo)), dietro = cross(lungo, alto);
			alto *= sign(alto.y + 0.0001);
			float gira = 0.55 * sin(s * 7.0 - t * 1.1 + w * 2.0) - 0.15;
			vec3 largo = alto * cos(gira) + dietro * sin(gira);
			VERTEX = mix(vec3(0.0, 1.1, 0.0), qui + resta * (0.35 + 0.9 * s), torna) + largo * (UV.x * (w < 0.5 ? 0.185 : 0.125) * torna);
			NORMAL = normalize(cross(largo, lungo));
			uvm = vec2(UV.x, UV.y * (w < 0.5 ? 5.4 : 4.4));
			dati.z = UV.y;
		}
	}
}

// Un segno di pennello in una casella: da tre a sette tratti, sorteggiati. Non è nessuna scrittura.
float tratto(vec2 q, float mezza, float grosso) { return max(abs(q.y + 0.10 * q.x) - grosso * (1.0 - 0.35 * q.x / mezza), abs(q.x) - mezza); }
float scritto(vec2 g, float caso) {
	g = (fract(g) - 0.5) * 2.3;
	if (pn_h(caso + 3.0) > 0.5) g.x = -g.x;
	float a = pn_h(caso), b = pn_h(caso + 1.0), c_ = pn_h(caso + 2.0), d = tratto(g - vec2(0.0, 0.70 - 0.35 * a), 0.50 + 0.35 * b, 0.12);
	if (a > 0.30) d = min(d, tratto(g - vec2(0.1, -0.05 + 0.3 * b), 0.80 - 0.4 * c_, 0.11));
	if (b > 0.45) d = min(d, tratto(g + vec2(0.0, 0.75), 0.75, 0.13));
	if (c_ > 0.25) d = min(d, tratto((g - vec2(0.55 * b - 0.35, 0.0)).yx, 0.55 + 0.4 * a, 0.11));
	if (a < 0.55) d = min(d, tratto((g - vec2(0.55, -0.25)).yx, 0.55, 0.10));
	if (b < 0.60) d = min(d, tratto(vec2(g.x + g.y, g.y - g.x + 0.25) * 0.707 + vec2(0.35, 0.25), 0.45, 0.13));
	if (c_ < 0.45) d = min(d, tratto(vec2(g.x - g.y, g.y + g.x + 0.10) * 0.707 - vec2(0.45, 0.05), 0.40, 0.12));
	return step(d, 0.0) * step(max(abs(g.x), abs(g.y)), 1.02);
}

// La carta del registro: gialla di fumo, le colonne scritte a inchiostro, gli orli mangiati dal fuoco. `m`: metri di carta (colonne lungo x), `arso`: quanto manca all'orlo che brucia, in metri (sotto zero non c'è più).
void carta(vec2 m, float arso, float seme_, out vec3 tinta, out vec3 brace_) {
	vec4 k = texture(scolpite, vec3(m * 1.7 / LATO + seme_ * 0.13, float(TELA)));
	vec2 g = m / vec2(0.082, 0.070), passo = fwidth(g);
	float colonna = floor(g.x), caso = colonna * 7.3 + floor(g.y) * 3.1 + seme_, c_e = step(0.14, pn_h(caso + 0.4)), vede = smoothstep(0.55, 0.28, max(passo.x, passo.y));
	float inchiostro = mix(0.42, scritto(g, caso) * c_e, vede);
	tinta = vec3(0.245, 0.160, 0.074) * (0.55 + 0.95 * k.r) * mix(0.72, 1.10, pn_rr(m * 9.0 + seme_));
	tinta = mix(tinta, vec3(0.013, 0.010, 0.009), 0.92 * inchiostro);
	tinta = mix(tinta, vec3(0.010, 0.007, 0.006), smoothstep(0.065, 0.018, arso));
	float viva = smoothstep(0.42, 0.66, pn_rr(m * vec2(7.0, 9.0) + seme_ + vec2(0.0, stato.x * 0.5)));          // l'orlo arde a tratti: acceso da capo a fondo era un filo al neon
	brace_ = au_brace(0.92 * viva * smoothstep(0.036, 0.006, arso)) * smoothstep(0.042, 0.024, arso) * viva;
}

void fragment() {
	float t = stato.x, guizza = pn_rr(vec2(uvm.y * 5.0 + chi, t * 2.3));
	vec3 base = vec3(0.1), arde = vec3(0.0);
	float tono = 0.42, chiaro = mix(0.10, 0.22, notte);
	if (cosa == 4 || cosa == 6) {
		vec3 luce;
		if (!au_fuoco(cosa == 4 ? 4 : 5, uvm, chi, t, moto == 3 && cosa == 6 ? max(dati.w, 0.7) : dati.w, 0.0, luce)) discard;
		ALBEDO = vec3(0.0);
		EMISSION = luce;
	} else {
		if (cosa == 7) {
			// il rotolo scorre dentro la sua strada: la carta nuova arriva da una parte, dall'altra brucia, e i due orli sono già stati nel fuoco
			float s = dati.z, largo = quale == 0 ? 0.185 : 0.125;
			vec2 m = vec2(uvm.y - t * 0.24, uvm.x * largo);
			float rotto = pn_rr(vec2(m.x * 9.0, sign(uvm.x) * 3.0 + 7.0)) * 0.050 + pn_rr(vec2(m.x * 31.0, sign(uvm.x) * 5.0)) * 0.018, orlo = (1.0 - abs(uvm.x)) * largo - rotto + 0.022;
			float capi = min((s - 0.015) * 2.2, (0.985 - s) * (0.55 + 0.25 * dati.w)) - 0.16 * pn_rr(vec2(m.x * 14.0, m.y * 22.0 + 3.0)) * smoothstep(0.55, 1.0, max(s, 1.0 - s * 2.0));
			float buco = (pn_rr(vec2(m.x * 5.0, m.y * 9.0) + 11.0) - 0.16) * 0.16, arso = min(min(orlo, capi), buco);
			if (arso < 0.0) discard;
			carta(m, arso, 1.0 + float(quale) * 5.0, base, arde);
			ALBEDO = base;
			EMISSION = base * chiaro * 1.4 + arde;
		} else if (pelle == CARTA) {
			vec2 m = vec2(uvm.x * 0.5, uvm.y * 1.4) * 0.42;
			float arso = (uvm.y - dati.z) * 0.32 - 0.05 * pn_rr(m * 26.0 + chi) - 0.03 * pn_rr(m * 60.0), orlo = min(min(1.0 - abs(uvm.x), 2.8 * min(uvm.y, 1.0 - uvm.y)) * 0.16, 1.0) - 0.018 * pn_rr(m * 40.0 + chi);
			if (arso < 0.0 || orlo < 0.0) discard;
			carta(m, arso, chi, base, arde);
			ALBEDO = base;
			EMISSION = base * chiaro * 1.4 + arde;
		} else {
			vec2 m = uvm;
			if (pelle == TRUCCO || pelle == OSSO) m = uvm * grande;
			else if (pelle == BOCCHE || pelle == BRONZO) m = vec2(uvm.x * 2.6, uvm.y) * grande;
			else if (pelle == CARTA_NERA) m = vec2(uvm.x * 1.15, uvm.y * 0.5) * grande;
			else if (pelle == PETALO) m = vec2(uvm.x * 0.25, uvm.y) * grande;
			else m = uvm * grande;
			int pila = pelle == TRUCCO ? LEGNO : pelle == BOCCHE ? BRONZO : pelle == CARTA_NERA ? TELA : pelle == PETALO ? OSSO : pelle;
			vec4 k = texture(scolpite, vec3((pila == FERRO ? m.yx : m) * 3.2 / LATO + chi * 0.17, float(pila)));
			tono = 0.42 + (k.r - 0.40) * 1.05 - 0.55 * (1.0 - dati.x) + 0.20 * dati.y;
			if (pelle == TRUCCO) {
				// legno dipinto, vecchio di secoli: la pittura è saltata a scaglie. Il trucco è quello di Omote (esa_materia.gdshader, tipo 1)
				vec2 f = vec2(abs(uvm.x), uvm.y);
				float occhi = length((f - vec2(0.155, 0.060)) * vec2(1.0, 1.4)), labbra = smoothstep(0.03, 0.0, length((f - vec2(0.0, -0.250)) * vec2(0.85, 1.25)) - (quale == 2 ? 0.085 : 0.170));
				vec3 rosso = vec3(0.105, 0.010, 0.007);
				base = quale == 0 ? vec3(0.205, 0.140, 0.066) : quale == 1 ? vec3(0.170, 0.098, 0.036) : quale == 2 ? vec3(0.330, 0.285, 0.205) : quale == 3 ? rosso * 1.35 : vec3(0.120, 0.128, 0.096);
				base = mix(base, rosso, labbra * (quale == 3 ? 0.0 : 0.85));
				base = mix(base, vec3(0.007, 0.005, 0.006), smoothstep(0.060, 0.0, occhi - 0.095) * 0.85);
				if (quale == 2) base = mix(base, vec3(0.008), max(step(0.44, uvm.y + 0.35 * uvm.x * uvm.x), smoothstep(0.045, 0.025, length((f - vec2(0.155, 0.285)) * vec2(0.55, 1.4)))));
				if (quale == 0) base = mix(base, rosso, smoothstep(0.05, 0.02, abs(f.y - 0.17 - 0.55 * (f.x - 0.05))) * step(0.04, f.x) * step(f.x, 0.30));
				float saltata = smoothstep(0.66, 0.73, pn_rr(uvm * 7.0 + chi) * 0.6 + pn_rr(uvm * 19.0) * 0.4 + 0.12 * dati.y);
				base = mix(base, vec3(0.040, 0.024, 0.013), 0.9 * saltata);
				// una crepa per faccia, con la brace dentro
				float riga = abs(uvm.x - 0.16 * sin(chi * 5.0) - 0.10 * (pn_rr(vec2(uvm.y * 9.0, chi)) - 0.5) - 0.06 * uvm.y), viva = smoothstep(-0.10, 0.45, uvm.y * sign(sin(chi * 9.0)));
				arde = au_brace(0.95 * viva * (0.55 + 0.45 * guizza)) * smoothstep(0.022, 0.008, riga * (2.0 - viva)) * step(0.1, viva);
				if (!FRONT_FACING) {          // dentro la faccia non c'è nessuno: c'è il fuoco
					base = vec3(0.012, 0.008, 0.006);
					float fondo = pn_rr(vec2(uvm.x * 5.0 + chi, uvm.y * 3.5 - t * 2.1)) * 0.6 + pn_rr(vec2(uvm.x * 11.0, uvm.y * 8.0 - t * 3.7)) * 0.4;
					arde = au_brace(clamp(dati.z * (0.35 + 0.85 * fondo) + 0.10, 0.0, 0.95)) * 1.1;
				}
			} else if (pelle == BOCCHE) {
				// il bronzo di Kotoba: verde nelle pieghe, e attorno all'orlo le bocche che urlano. Dal giù in su: bocche, parole, borchie
				float y = uvm.y, passo = fwidth(uvm.y);
				base = mix(vec3(0.118, 0.064, 0.022), vec3(0.026, 0.054, 0.040), 0.85 * smoothstep(0.35, 0.70, pn_rr(vec2(uvm.x * 9.0, y * 3.0) + chi) * 0.7 + 0.5 * (1.0 - dati.x) * k.g));
				tono = mix(0.40, tono, 0.85) - 0.16 + 0.34 * smoothstep(0.62, 0.99, dot(normalize(NORMAL), vec3(-0.36, 0.66, 0.66)));          // (il lustro del metallo: senza, era terracotta)
				vec2 bo = vec2((fract(uvm.x * 9.0) - 0.5) * 0.30, y - 0.130) * vec2(1.0, 1.15 + 0.5 * pn_h(floor(uvm.x * 9.0) + chi));
				float bocca = length(bo * vec2(1.22, 0.80)) * 0.90 + 0.007 * abs(fract(bo.x * 62.0) - 0.5) * step(0.022, abs(bo.y)), parole = step(0.255, y) * step(y, 0.495);
				tono += 0.28 * smoothstep(0.030, 0.0, abs(bocca - 0.062)) - 0.55 * parole * scritto(vec2(uvm.x * 24.0, (y - 0.255) / 0.080), floor(uvm.x * 24.0) * 7.0 + floor((y - 0.255) / 0.080) * 3.0 + chi) * smoothstep(0.05, 0.02, passo);
				if (y > 0.555 && y < 0.685) tono += 0.50 * smoothstep(0.34, 0.16, length(vec2(fract(uvm.x * 20.0) - 0.5, fract((y - 0.555) / 0.065) - 0.5))) * smoothstep(0.03, 0.01, passo);
				if (y > 0.735) {          // la calotta: lì il giro si stringe, e la pelle verrebbe a spicchi
					base = vec3(0.066, 0.046, 0.022);
					tono = 0.30 + 0.20 * smoothstep(0.55, 0.97, dot(normalize(NORMAL), vec3(-0.36, 0.66, 0.66))) + 0.10 * step(y, 0.752);
				}
				float urla = smoothstep(0.052, 0.040, bocca);
				base = mix(base, vec3(0.006, 0.004, 0.003), urla);
				arde = au_brace(clamp((0.58 + 0.42 * dati.z + 0.15 * dati.w) * (0.62 + 0.45 * guizza) * (1.25 - 9.0 * bocca) * smoothstep(0.050, -0.030, bo.y), 0.0, 0.87)) * urla;          // (spalancate, coi denti, e accese solo in fondo: piene erano fari)
				if (!FRONT_FACING || dati.x < 0.35) { base *= 0.25; arde += au_brace(clamp(0.25 + 0.45 * dati.z, 0.0, 0.8)) * smoothstep(0.60, 0.05, y) * (0.4 + 0.6 * guizza); }
				if (quale == 1) {
					// la spaccata: si è aperta dall'orlo fin sotto il drago, e da lì si vede che dentro brucia
					float crepa = abs(uvm.x - 0.50 + 0.060 * (pn_rr(vec2(y * 11.0, 3.0)) - 0.5) + 0.030 * sign(sin(y * 37.0)) * pn_rr(vec2(y * 29.0, 1.0))) - 0.052 * smoothstep(0.66, 0.0, y);
					if (crepa < 0.0 && y < 0.66) discard;
					arde += au_brace((0.55 + 0.35 * guizza) * smoothstep(0.034, 0.0, crepa)) * smoothstep(0.036, 0.018, crepa) * step(y, 0.70);
				}
			} else if (pelle == CARTA_NERA) {
				// carta nera tesa su sette cerchi e sei stecche, e la brace dietro: si vede il rosso di chi guarda un lume con la mano davanti. Le rotte hanno i cerchi nudi
				float y = uvm.y, cerchi = smoothstep(0.34, 0.46, abs(fract(y * 7.0) - 0.5)), stecche = step(abs(fract(uvm.x * 6.0) - 0.5), 0.055), osso = max(cerchi, stecche), rotta = quale == 1 || quale == 4 ? 1.0 : 0.0;
				float strappo = pn_rr(vec2(uvm.x * 7.0, y * 3.5) + chi) * 0.65 + pn_rr(vec2(uvm.x * 19.0, y * 11.0) + chi) * 0.35 - mix(0.16, 0.50, rotta);
				if (strappo < 0.0 && osso < 0.5) discard;
				float dietro = exp(-pow((y - 0.36) / 0.26, 2.0)), faccia = abs(dot(normalize(NORMAL), VIEW));
				base = mix(vec3(0.016, 0.012, 0.012), vec3(0.030, 0.019, 0.012), osso);
				float luce = dati.z * dietro * (1.0 + 0.45 * notte) * (0.10 + 0.66 * pow(faccia, 3.0)) * (0.62 + 0.65 * k.r) * (1.0 - 0.9 * osso) * (FRONT_FACING ? 1.0 : 1.8);
				luce += strappo < 0.055 && osso < 0.5 ? 0.75 * (0.4 + 0.6 * guizza) * smoothstep(0.055, 0.010, strappo) : 0.0;
				arde = au_brace(clamp(luce, 0.0, 0.95)) * smoothstep(0.03, 0.12, luce);
			} else if (pelle == PETALO) {
				// nero e grasso, le vene che si aprono a ventaglio; brucia sull'orlo, e chi sale si consuma dalla punta
				float x = uvm.x, v = uvm.y, vene = abs(fract(x * (4.5 + 2.0 * v) + 0.5) - 0.5), dentro = smoothstep(0.55, 0.05, v);
				base = mix(vec3(0.015, 0.011, 0.015), vec3(0.050, 0.014, 0.020), dentro);
				tono += 0.12 + 0.30 * pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0) - 0.30 * smoothstep(0.16, 0.04, vene) + 0.10 * (k.a - 0.5);
				float denti = pn_rr(vec2(x * 4.0 + chi, v * 9.0)) * 0.7 + pn_rr(vec2(x * 11.0, v * 23.0) + chi) * 0.3, al_bordo = min((1.0 - abs(x)) * 0.25, (1.0 - v) * 0.9) + 0.035 * (denti - 0.5), arso = dati.z > 0.0 ? min(al_bordo, 0.5 * (1.0 - 1.05 * dati.z - v) + 0.16 * (denti - 0.4)) : al_bordo;
				if (arso < -0.012) discard;
				float cova = smoothstep(0.062, 0.004, arso) * (0.16 + 0.84 * smoothstep(0.34, 0.74, pn_rr(vec2(x * 3.0 + chi, v * 6.0 - t * 0.9)))) * smoothstep(0.02, 0.30, v) * (1.0 + 0.2 * dati.w);
				cova = max(cova, (0.70 * smoothstep(0.14, 0.02, vene) + 0.45 * smoothstep(0.30, 0.05, v)) * smoothstep(0.62, 0.05, v) * (0.5 + 0.6 * guizza) * (0.25 + 0.75 * cuore));          // in fondo al fiore la brace passa dalle vene
				arde = au_brace(clamp(cova, 0.0, 0.86)) * smoothstep(0.20, 0.34, cova);          // (oltre, l'orlo veniva bianco)
			} else {
				if (pelle == LEGNO) base = vec3(0.034, 0.020, 0.013);
				else if (pelle == TELA) base = vec3(0.070, 0.016, 0.012);
				else if (pelle == BRONZO) base = vec3(0.096, 0.054, 0.020);
				else if (pelle == OSSO) base = vec3(0.150, 0.106, 0.058);
				else {          // il ferro della catena: ruggine nelle pieghe, e in fondo è appena uscito dalla forgia
					base = mix(vec3(0.088, 0.086, 0.092), vec3(0.092, 0.038, 0.015), smoothstep(0.35, 0.70, k.g + 0.3 * (1.0 - dati.x)));
					float scaglia = pn_rr(uvm * vec2(15.0, 7.0) + chi) * 0.7 + pn_rr(uvm * vec2(34.0, 16.0) - chi) * 0.3;          // rovente, ma con la scoria nera sopra: acceso tutto uguale era plastica
					float cova = dati.z * (0.22 + 0.62 * smoothstep(0.30, 0.72, scaglia + 0.18 * (guizza - 0.5) + 0.20 * (dati.z - 0.7)) + 0.16 * dati.y) * (0.90 + 0.10 * dati.w);
					arde = au_brace(clamp(cova, 0.0, 0.97)) * smoothstep(0.10, 0.30, cova);
				}
				if (pelle == TELA && uvm.y > -0.30) { base = vec3(0.030, 0.022, 0.018); if (uvm.y > -0.22 + 0.16 * pn_rr(vec2(uvm.y * 60.0, chi))) discard; }          // il filo finisce nel niente
			}
			ALBEDO = rampa(base, clamp(tono, 0.0, 1.0));
			EMISSION = ALBEDO * chiaro + arde;
		}
	}
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

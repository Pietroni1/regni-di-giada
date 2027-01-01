shader_type spatial;
// Gli oggetti che girano attorno alle caviglie di chi ha un'armatura dal +12 in su (segno_passi.gd): punte di spada, gocce d'ombra, grani, teschi, mani.
// Tutto il movimento è qui. Le misure sono in metri del mondo: in sella il giro si allarga ma i pezzi non si deformano.
// Le materie sono quelle dipinte dello stile antico (pelli_antiche), a grana fine: passando dal traduttore i teschi erano pulcini di gesso e le gocce palline di gomma.
render_mode diffuse_lambert, specular_disabled, shadows_disabled, cull_back;

#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"
global uniform float notte;

uniform int quale = 0;                                      // 0 punte di spada, 1 gocce, 2 grani, 3 teschi, 4 mani
instance uniform vec4 colore : source_color = vec4(0.7, 0.8, 1.0, 1.0);
instance uniform vec4 colore2 : source_color = vec4(1.0);
instance uniform vec4 stato = vec4(0.0);                    // tempo, slancio di un colpo, quanto restano indietro (x, z)

varying vec3 v_q;                                           // il punto sul pezzo, prima di girarlo
varying float v_seme;
varying float v_dato;                                       // punte e grani: che pezzo è; gocce: a che punto della vita
varying flat float v_grande;                                // i metri di un'unità della forma

void vertex() {
	float t = stato.x, s = INSTANCE_CUSTOM.w, misura = COLOR.r;
	float giro = INSTANCE_CUSTOM.x * TAU + t * COLOR.b;
	float r = INSTANCE_CUSTOM.z * (1.0 + 0.30 * stato.y);
	vec3 fuori = vec3(cos(giro), 0.0, sin(giro)), lungo = vec3(-sin(giro), 0.0, cos(giro));
	vec3 centro = fuori * r, p = VERTEX, n = NORMAL;
	mat3 m = mat3(lungo, vec3(0.0, 1.0, 0.0), fuori);
	v_q = VERTEX;
	v_seme = s;
	v_dato = COLOR.g;
	if (quale == 3) {
		// in fila, col mento basso, e ognuno guarda in fuori
		centro = fuori * (r + 0.03 * sin(giro * 2.0 + t));
		centro.y = 0.22 + 0.05 * sin(giro * 3.0 + t * 1.3) + 0.10 * stato.y;
		float china = 0.22 + 0.20 * sin(t * 1.7 + s * 40.0) - 0.7 * stato.y;
		vec3 su = normalize(vec3(0.0, cos(china), 0.0) + fuori * sin(china));
		m = mat3(cross(su, fuori), su, normalize(fuori - su * dot(fuori, su)));
	} else if (quale == 4) {
		// esce da terra, afferra l'aria, torna giù; ogni volta da un'altra parte
		float vita = t * COLOR.b + s * 9.0, f = fract(vita), volta = floor(vita), a = TAU * fract(INSTANCE_CUSTOM.x + volta * 0.618);
		vec3 f2 = vec3(cos(a), 0.0, sin(a)), l2 = vec3(-sin(a), 0.0, cos(a));
		float su_giu = smoothstep(0.0, 0.18, f) * (1.0 - smoothstep(0.72, 0.95, f));
		centro = f2 * r;
		centro.y = -0.30 + 0.30 * su_giu;
		p.z += p.y * p.y * 1.6 * smoothstep(0.30, 0.55, f);          // le dita si chiudono
		float dondola = 0.25 * sin(t * 2.3 + s * 30.0);
		vec3 su = normalize(vec3(0.0, 1.0, 0.0) + l2 * dondola + f2 * (0.15 + 0.5 * stato.y));
		vec3 av = normalize(-f2 - su * dot(-f2, su));
		m = mat3(cross(su, av), su, av);
	} else if (quale == 0) {
		// in piedi sulla punta, un po' aperte come una corona; quando si colpisce si aprono di più
		centro.y = INSTANCE_CUSTOM.y + 0.035 * sin(t * (1.1 + 0.5 * s) + s * 60.0);
		vec3 su = normalize(vec3(0.0, 1.0, 0.0) + fuori * (0.20 + 0.10 * sin(t * 0.7 + s * 30.0) + 0.55 * stato.y) + lungo * (0.16 * sin(t * 0.9 + s * 50.0) + 0.45 * stato.y));
		vec3 piatto = normalize(fuori - su * dot(fuori, su));
		m = mat3(cross(su, piatto), su, piatto);
		v_q = vec3(UV.x, UV.y, 0.0);
	} else if (quale == 1) {
		// si gonfia da terra, si stacca, sale e svanisce; ogni volta da un'altra parte
		float vita = t * COLOR.b + s * 9.0, f = fract(vita), n_volta = floor(vita);
		float a = TAU * fract(INSTANCE_CUSTOM.x + n_volta * 0.618);
		centro = vec3(cos(a), 0.0, sin(a)) * r * (0.72 + 0.28 * fract(s * 5.0 + n_volta * 0.37));
		// una goccia d'inchiostro che cade all'insù: la testa grossa, storta, e una coda che si sfila verso terra e si strappa
		float giu = max(0.0, -p.y), tira = smoothstep(0.06, 0.40, f), storta = pn_r(s * 40.0 + p.y * 1.6 + 0.9 * sin(atan(p.x, p.z) + s * 9.0));
		p.xz *= mix(1.0, pow(max(1.0 - giu, 0.0), 0.35) * (0.10 + 0.90 * pow(1.0 - giu, 1.6)), tira) * (0.78 + 0.44 * storta);
		p.y *= 1.0 + tira * giu * (3.4 + 3.0 * fract(s * 13.0));
		p.xz += vec2(sin(p.y * 1.7 + t * 2.0 + s * 20.0), cos(p.y * 1.3 + t * 1.7)) * 0.16 * giu * giu * tira;
		misura *= smoothstep(0.0, 0.32, f) * (1.0 - smoothstep(0.80, 1.0, f)) * mix(1.0, 0.45, smoothstep(0.40, 0.95, f));
		centro.y = misura * 0.7 + INSTANCE_CUSTOM.y * pow(max(f - 0.32, 0.0) / 0.68, 1.35);
		m = mat3(1.0);
		v_dato = f;
	} else if (quale == 2) {
		// una collana che ondeggia attorno alle caviglie
		centro = fuori * (r + 0.05 * sin(giro * 3.0 + t * 1.1));
		centro.y = 0.27 + 0.13 * sin(giro * 2.0 + t * 0.9) + 0.045 * sin(giro * 3.0 - t * 1.7);
		float sale = 0.26 * cos(giro * 2.0 + t * 0.9) + 0.135 * cos(giro * 3.0 - t * 1.7);
		vec3 filo = normalize(lungo + vec3(0.0, sale, 0.0));
		vec3 su = normalize(cross(fuori, filo));
		m = mat3(filo, -su, fuori);
	}
	vec2 resta = stato.zw * (0.55 + 0.75 * s);
	centro += vec3(resta.x, length(resta) * 0.22, resta.y);
	v_grande = misura;
	vec3 largo = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX = centro + (m * p) * misura / largo;
	NORMAL = normalize((m * n) * largo);
}

vec4 pelle(vec2 m, int strato) { return texture(scolpite, vec3(m * 3.2 / LATO + v_seme * 7.3, float(strato))); }

void fragment() {
	float t = stato.x, arde = 0.0;
	vec3 c1 = colore.rgb, c;
	if (quale >= 3) {
		// osso ingiallito, lercio nelle pieghe; nei teschi la brace sta in fondo agli occhi
		vec4 k = pelle(vec2(v_q.y + v_q.z * 0.35, v_q.x + v_q.z * 0.7) * v_grande, OSSO);
		vec2 dove = vec2(v_q.x + v_q.z * 0.8, v_q.y + v_q.z * 0.5) + v_seme * 3.0;
		float sporco = smoothstep(0.34, 0.66, pn_rr(dove * 31.0) * 0.6 + pn_rr(dove.yx * 83.0) * 0.4);
		float orbita = quale == 3 ? (1.0 - smoothstep(0.012, 0.024, length(vec2(abs(v_q.x) - 0.032, v_q.y + 0.004)))) * smoothstep(0.03, 0.05, v_q.z) : 0.0;
		if (quale == 4) sporco = max(sporco * 0.8, smoothstep(0.10, -0.03, v_q.y));          // le mani escono dalla terra, e ne portano su
		c = rampa(mix(vec3(0.175, 0.132, 0.080), vec3(0.058, 0.035, 0.019), sporco * 0.85), clamp(0.40 + (k.r - 0.40) * 1.15, 0.0, 1.0)) * (1.0 - 0.9 * orbita);
		arde = max(orbita * (0.72 + 0.28 * stato.y), step(0.64, k.g) * (0.16 + 0.45 * stato.y));
	} else if (quale == 0) {
		// ferro rotto in battaglia: nero e rugginoso, chiaro solo sul filo sbeccato; la brace corre nello sguscio a tratti
		float filo = abs(v_q.x), alto = v_q.y;
		bool rotta = alto > 1.2;
		vec4 k = pelle(vec2(v_q.x * 0.165, alto) * v_grande, FERRO);
		float ruggine = smoothstep(0.50, 0.66, pn_rr(vec2(v_q.x * 2.2 + v_seme * 30.0, alto * 6.0))), lucido = smoothstep(0.72, 0.95, filo) * step(0.22, pn_r(alto * 26.0 + v_seme * 50.0));
		c = rampa(mix(vec3(0.088, 0.096, 0.108), vec3(0.098, 0.040, 0.016), ruggine * 0.8), clamp(0.34 + (k.r - 0.40) * 1.05 + 0.34 * lucido, 0.0, 1.0));
		float sguscio = rotta ? 0.0 : smoothstep(0.26, 0.12, filo);
		c *= 1.0 - 0.65 * sguscio;
		arde = sguscio * smoothstep(0.38, 0.72, pn_r(alto * 7.0 - t * 1.6 + v_seme * 40.0) + 0.25 * stato.y) * (0.52 + 0.40 * stato.y) + (rotta ? 0.34 * smoothstep(0.45, 0.75, pn_r(t * 1.3 + v_seme * 60.0)) : 0.0);
	} else if (quale == 1) {
		// inchiostro: nero, qualche setola del suo colore dove gira, e la coda a brandelli
		float coda = clamp(-v_q.y, 0.0, 1.0), giro = atan(v_q.x, v_q.z);
		float setole = pn_rr(vec2(sin(giro) * 2.2 + cos(giro) * 1.3 + v_seme * 40.0, v_q.y * 1.1 + t * 0.9));
		if (setole < 0.44 * coda * smoothstep(0.10, 0.40, v_dato) - 0.02 + 0.55 * smoothstep(0.72, 1.0, v_dato)) discard;
		c = vec3(0.008, 0.006, 0.010);
		float bordo = smoothstep(0.50, 0.92, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
		arde = 0.56 * bordo * smoothstep(0.52, 0.66, setole) * (0.85 + 0.6 * stato.y);
	} else {
		// una collana di grani: legno scuro, i più grossi d'ottone, la brace nella scanalatura
		float grande = step(0.5, v_dato), asse = abs(v_q.x), solco = smoothstep(0.13, 0.05, asse), righe = smoothstep(0.050, 0.015, abs(asse - 0.46));
		vec4 k = pelle(vec2(v_q.x, atan(v_q.z, v_q.y)) * v_grande, grande > 0.5 ? BRONZO : LEGNO);
		c = rampa(mix(vec3(0.095, 0.040, 0.020), vec3(0.215, 0.132, 0.050), grande), clamp(0.40 + (k.r - 0.40) * 1.1 - 0.30 * max(max(solco, righe * 0.8), smoothstep(0.90, 0.95, asse)), 0.0, 1.0));
		arde = solco * (0.40 + 0.35 * smoothstep(0.35, 0.65, pn_rr(vec2(atan(v_q.z, v_q.y) * 2.2 + v_seme * 20.0, t * 1.6))) + 0.3 * stato.y);
	}
	arde = clamp(arde, 0.0, 1.0);
	ALBEDO = c;
	EMISSION = c * mix(0.10, 0.22, notte) + pn_brace(c1, arde) * smoothstep(0.14, 0.28, arde);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

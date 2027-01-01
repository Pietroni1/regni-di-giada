shader_type spatial;
// Gli oggetti che girano attorno alle caviglie di chi ha un'armatura dal +12 in su (segno_passi.gd): punte di spada, gocce d'ombra, grani, lune.
// Tutto il movimento è qui. Le misure sono in metri del mondo: in sella il giro si allarga ma i pezzi non si deformano.
render_mode shadows_disabled, cull_back;

#include "res://shader/comune.gdshaderinc"

uniform int quale = 0;                                      // 0 punte di spada, 1 gocce, 2 grani, 3 lune, 4 teschi, 5 mani
instance uniform vec4 colore : source_color = vec4(0.7, 0.8, 1.0, 1.0);
instance uniform vec4 colore2 : source_color = vec4(1.0);
instance uniform vec4 stato = vec4(0.0);                    // tempo, slancio di un colpo, quanto restano indietro (x, z)

varying vec3 v_q;                                           // il punto sul pezzo, prima di girarlo
varying float v_seme;
varying float v_dato;                                       // punte e grani: che pezzo è; gocce: a che punto della vita; lune: la fase
varying float v_giu;                                        // quanto è vicino a terra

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
	if (quale == 4) {
		// in fila, col mento basso, e ognuno guarda in fuori
		centro = fuori * (r + 0.03 * sin(giro * 2.0 + t));
		centro.y = 0.22 + 0.05 * sin(giro * 3.0 + t * 1.3) + 0.10 * stato.y;
		float china = 0.22 + 0.20 * sin(t * 1.7 + s * 40.0) - 0.7 * stato.y;
		vec3 su = normalize(vec3(0.0, cos(china), 0.0) + fuori * sin(china));
		m = mat3(cross(su, fuori), su, normalize(fuori - su * dot(fuori, su)));
	} else if (quale == 5) {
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
		float coda = smoothstep(0.10, 0.34, f) * (1.0 - smoothstep(0.36, 0.62, f));
		float giu = max(0.0, -p.y);
		p.xz *= mix(1.0, 0.16, coda * smoothstep(0.0, 0.9, giu));
		p.y *= 1.0 + coda * 2.2 * giu;
		float trema = 0.16 * sin(f * 60.0) * (1.0 - smoothstep(0.45, 0.8, f)) * smoothstep(0.38, 0.45, f);
		p *= vec3(1.0 - trema * 0.5, 1.0 + trema, 1.0 - trema * 0.5);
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
	} else {
		centro.y = 0.30 + INSTANCE_CUSTOM.y + 0.09 * sin(giro + t * 0.5) + 0.03 * sin(t * 1.3 + s * 40.0);
		m = mat3(vec3(cos(t * 0.3 + s * 9.0), 0.0, sin(t * 0.3 + s * 9.0)), vec3(0.0, 1.0, 0.0), vec3(-sin(t * 0.3 + s * 9.0), 0.0, cos(t * 0.3 + s * 9.0)));
		v_dato = giro;
	}
	vec2 resta = stato.zw * (0.55 + 0.75 * s);
	centro += vec3(resta.x, length(resta) * 0.22, resta.y);
	v_giu = centro.y;
	vec3 largo = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX = centro + (m * p) * misura / largo;
	NORMAL = normalize((m * n) * largo);
}

void fragment() {
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0), t = stato.x;
	vec3 c1 = colore.rgb, c2 = colore2.rgb;
	if (quale >= 4) {
		float n = fbm3(v_q * 24.0 + v_seme * 9.0);
		vec3 c = mix(vec3(0.070, 0.042, 0.022), vec3(0.440, 0.365, 0.235), smoothstep(0.25, 0.75, n + 0.12)) * (0.6 + 0.6 * n);          // osso vecchio, non gesso
		float orbita = quale == 4 ? (1.0 - smoothstep(0.012, 0.024, length(vec2(abs(v_q.x) - 0.032, v_q.y + 0.004)))) * smoothstep(0.03, 0.05, v_q.z) : 0.0;
		ALBEDO = mix(c, vec3(0.02), orbita);
		ROUGHNESS = 0.9;
		SPECULAR = 0.2;
		EMISSION = c1 * orbita * (1.5 + 1.6 * stato.y) + c1 * pow(1.0 - nv, 3.0) * (0.06 + 0.45 * stato.y) * n;
	} else if (quale == 0) {
		float filo = abs(v_q.x), alto = v_q.y;
		float graffi = rum(vec2(v_q.x * 7.0 + v_seme * 50.0, alto * 46.0));
		bool rotta = alto > 1.2;
		float ruggine = smoothstep(0.52, 0.72, fbm(vec2(v_q.x * 2.2 + v_seme * 30.0, alto * 3.4)));
		vec3 c = mix(vec3(0.085, 0.080, 0.078), vec3(0.400, 0.370, 0.330), smoothstep(0.55, 1.0, filo)) * (0.55 + 0.75 * graffi);          // ferro battuto: chiaro solo sul filo
		c = mix(c, vec3(0.170, 0.072, 0.030) * (0.6 + 0.8 * graffi), ruggine * 0.75);
		float sguscio = smoothstep(0.24, 0.12, filo) * (rotta ? 0.0 : 1.0);
		c = mix(c, vec3(0.06, 0.07, 0.10), sguscio);
		ALBEDO = rotta ? vec3(0.235, 0.215, 0.190) : c;
		METALLIC = rotta ? 0.0 : 0.25;
		ROUGHNESS = rotta ? 0.95 : 0.66;
		float corre = pow(0.5 + 0.5 * sin(alto * 7.0 - t * 4.0 + v_seme * 40.0), 5.0);
		EMISSION = c1 * sguscio * (0.18 + 1.5 * corre + 1.2 * stato.y) * (0.4 + 0.9 * graffi) + c1 * smoothstep(0.93, 1.0, filo) * (rotta ? 0.0 : 0.05 + 0.6 * stato.y);          // la brace corre nello sguscio, l'orlo resta ferro
	} else if (quale == 1) {
		ALBEDO = mix(vec3(0.012, 0.010, 0.018), c2 * 0.30, 0.35);
		ROUGHNESS = 0.55;
		SPECULAR = 0.25;
		float bordo = smoothstep(0.62, 0.88, 1.0 - nv + 0.30 * (fbm3(v_q * 3.0 + v_seme * 11.0) - 0.5));
		EMISSION = c1 * bordo * (0.32 + 0.7 * stato.y) * smoothstep(0.02, 0.2, v_dato);
	} else if (quale == 2) {
		float grande = step(0.5, v_dato), asse = abs(v_q.x);
		float vena = fbm3(v_q * vec3(1.2, 5.0, 5.0) + v_seme * 30.0);
		vec3 legno = mix(vec3(0.085, 0.030, 0.016), vec3(0.310, 0.125, 0.060), vena);
		vec3 oro = mix(vec3(0.140, 0.078, 0.026), vec3(0.460, 0.285, 0.105), vena);
		float solco = smoothstep(0.13, 0.05, asse), righe = smoothstep(0.050, 0.015, abs(asse - 0.46));
		vec3 c = mix(legno, oro, grande);
		c = mix(c, vec3(0.03, 0.012, 0.008), max(max(solco, righe * 0.8), smoothstep(0.90, 0.95, asse)));
		ALBEDO = c;
		METALLIC = 0.20 * grande;
		ROUGHNESS = mix(0.85, 0.66, grande);
		float brace = 0.55 + 0.75 * rum(vec2(atan(v_q.z, v_q.y) * 2.2 + v_seme * 20.0, t * 1.6)) + 1.3 * stato.y;
		EMISSION = c1 * c1 * solco * brace * mix(1.0, 1.5, grande) + c1 * c1 * righe * grande * 0.35;
	} else {
		// la fase dipende da dove sta la luna nel giro: chi guarda le vede crescere e calare
		float fase = v_dato;
		vec3 sole = normalize(vec3(sin(fase), 0.12, cos(fase)));
		float acceso = smoothstep(-0.06, 0.16, dot(NORMAL, sole));
		float mari = fbm3(v_q * 1.25 + v_seme * 21.0), crateri = rum3(v_q * 5.5 + v_seme * 40.0);
		float chiaro = 0.42 + 0.78 * smoothstep(0.40, 0.58, mari) + 0.24 * (crateri - 0.5);
		vec3 luna = mix(c2, vec3(0.72, 0.62, 0.44), 0.65) * 0.62;          // avorio vecchio: bianche, sembravano lampadine
		ALBEDO = mix(vec3(0.014, 0.013, 0.020), luna * chiaro * 0.45, acceso);
		ROUGHNESS = 0.9;
		SPECULAR = 0.15;
		EMISSION = luna * acceso * chiaro * (0.26 + 0.5 * stato.y) + c1 * pow(1.0 - nv, 3.0) * 0.16;
	}
}

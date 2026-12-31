shader_type spatial;
// Tegata (script/tegata.gd): la figura di chi gioca, rifatta in carta di contratto e inchiostro, alta come una torre. Il disegno sta sulle UV (così segue il corpo che si muove), fermo su
// quadretti di `quadro` metri come gli altri Esattori. `tono`: 0 inchiostro pieno, 1 carta nuda.
// `parte`: 0 carta e panni · 1 il corpo, col volto dipinto · 2 capelli · 3 ferro · 4 quello che arde (gemme, occhi)
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/esattori.gdshaderinc"
#include "res://shader/mano.gdshaderinc"

uniform int parte = 0;
uniform float tono = 0.9;
uniform vec3 carta : source_color = vec3(0.60, 0.51, 0.36);
uniform vec3 inchiostro : source_color = vec3(0.020, 0.016, 0.018);
uniform vec3 rosso : source_color = vec3(0.56, 0.020, 0.014);
uniform vec3 acceso : source_color = vec3(1.0, 0.20, 0.06);
uniform float scritto = 0.0;                                     // quanto il contratto gli è salito addosso (0…1)
uniform float preso = 0.0;                                       // quanto inchiostro ha preso (0 carta bianca, coi soli contorni; 1 com'è da finito)
uniform float arde = 0.0;                                        // quanto la carta sta bruciando (0…1)
uniform float volto = 0.0;                                       // 0 la faccia è liscia, con sopra l'impronta; 1 è quella di chi guarda
uniform sampler2D dipinto : source_color, filter_linear_mipmap;
uniform float asse = 0.186;
uniform float occhi_u = 0.049;
uniform float occhi_v = 0.179;
uniform float chiaro = 0.10;
uniform float cucita = 0.0;                                      // la bocca: una cucitura da un orecchio all'altro …
uniform float bocca = 0.0;                                       // … che si strappa: 0 chiusa, 1 aperta, 2 spalancata, con la mascella che scende
uniform float lacrime = 0.0;                                     // gli occhi piangono inchiostro
uniform float occhiata = 0.0;                                    // parte 4: gli occhi si accendono
uniform vec4 bocca_dove = vec4(1.70, 2.25, 0.17, 0.060);         // quanto sotto gli occhi, mezza larghezza, quanto salgono gli angoli (tutto in mezze distanze fra gli occhi), e quanti metri scende il mento
varying vec3 mondo;

vec2 sul_viso(vec2 uv) { return (uv - vec2(asse, occhi_v)) / occhi_u; }

void vertex() {
	if (parte == 1 && bocca > 0.0 && UV.x < 0.36 && UV.y < 0.36) {          // il mento va giù con la bocca
		vec2 f = sul_viso(UV);
		float sotto = f.y - bocca_dove.x + bocca_dove.z * f.x * f.x;
		VERTEX.y -= bocca_dove.w * bocca * smoothstep(0.0, 0.5, sotto) * (1.0 - smoothstep(1.7, 3.0, sotto)) * (1.0 - smoothstep(1.3, 2.5, abs(f.x)));
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	// quanti metri copre un'unità delle UV, fermato alle potenze di due: i quadretti non scivolano
	vec2 du = vec2(length(vec2(dFdx(UV.x), dFdy(UV.x))), length(vec2(dFdx(UV.y), dFdy(UV.y))));
	float passo = max(length(dFdx(mondo)), length(dFdy(mondo)));
	vec2 k = exp2(floor(log2(max(passo, 1e-5) / max(du, vec2(1e-7))) + 0.5)), m = UV * k, mq = (floor(m / quadro) + 0.5) * quadro, uv = mq / k;
	float fibra = rum(vec2(mq.x * 1.1, mq.y * 7.0)) * 0.6 + rum(mq * 5.0) * 0.4, lava = floor(fbm(mq * 0.32 + float(parte) * 7.3) * 5.0 + 0.5) / 5.0;
	float base = mix(1.0 - (1.0 - tono) * 0.16, tono, clamp(preso + (rum(mq * 0.22 + 5.0) - 0.5) * 0.9 * preso * (1.0 - preso) * 4.0, 0.0, 1.0));          // l'inchiostro non sale dappertutto insieme
	float t = clamp(base + (lava - 0.5) * 0.75 * (1.0 - 0.75 * abs(base * 2.0 - 1.0)), 0.0, 1.0);
	vec3 luce = vec3(0.0);
	vec3 c = mix(inchiostro, carta, t) * (0.80 + 0.32 * fibra);
	float nero = 0.0, sangue = 0.0, faccia = 0.0;
	if (parte == 1) {
		vec2 f = (uv - vec2(asse, occhi_v)) / occhi_u;
		if (UV.x < 0.36 && UV.y < 0.36) {
			faccia = volto * (1.0 - smoothstep(2.3, 3.4, length(vec2(f.x, (f.y - 0.9) * 0.8))));          // la faccia resta la cosa più chiara che ha: è lì che si guarda
			c = mix(c, carta * (1.05 + 0.25 * fibra), faccia);
			float fine = quadro / max(k.x, k.y) * 0.45;                                  // il volto è più minuto del resto: è quello che si riconosce
			vec2 uf = (floor(UV / fine) + 0.5) * fine;
			vec3 d = textureGrad(dipinto, uf, vec2(fine, 0.0), vec2(0.0, fine)).rgb;
			float l = dot(d, vec3(0.30, 0.59, 0.11)), tratti = 1.0 - smoothstep(0.035, 0.150, l), mezzi = 1.0 - smoothstep(0.12, 0.30, l);
			nero = volto * clamp(tratti + floor(mezzi * 3.0 + 0.5) / 3.0 * 0.45, 0.0, 1.0);
			vec2 ff = (uf - vec2(asse, occhi_v)) / occhi_u;
			sangue = (1.0 - volto) * mano_timbro(vec2(ff.x + 0.15, 1.35 - ff.y) / 2.35, fibra);          // la mano sulla faccia che non c'è
			// gli occhi colano: righe d'inchiostro, ognuna lunga a modo suo
			if (lacrime > 0.0) {
				float col = floor(ff.x * 8.0), lungo = (0.7 + 3.0 * h21(vec2(col, 3.0))) * lacrime;
				nero = max(nero, step(abs(abs(ff.x) - 1.0), 0.42) * step(0.40, h21(vec2(col, 8.0))) * step(0.0, ff.y) * step(ff.y, lungo + 0.15 * sin(TIME * 0.7 + col)) * volto);
			}
			// la bocca: cucita da un orecchio all'altro, poi strappata
			float w = bocca_dove.y, kb = 1.0 - ff.x * ff.x / (w * w), yb = ff.y - bocca_dove.x + bocca_dove.z * ff.x * ff.x;
			if (cucita > 0.0 && kb > 0.0) {
				float denti = abs(fract(ff.x * 2.3 + 0.5) * 2.0 - 1.0), orli = (rum(uf * 260.0) - 0.5) * 0.16;
				float su = sqrt(kb) * (0.05 + 0.42 * bocca) + orli * min(bocca * 2.0, 1.0), giu = sqrt(kb) * (0.05 + 0.95 * bocca) + orli * min(bocca * 2.0, 1.0);
				float buco = step(-su, yb) * step(yb, giu);
				float dente = max(step(yb, -su + (su + giu) * 0.36 * denti), step(giu - (su + giu) * 0.30 * (1.0 - denti), yb)) * step(0.12, bocca) * buco;
				float punti = step(abs(yb), 0.24) * step(fract(ff.x * 2.7), 0.16) * (1.0 - smoothstep(0.05, 0.25, bocca));
				nero = max(nero, max(buco * (1.0 - dente), punti) * cucita);
				c = mix(c, carta * (0.75 + 0.35 * fibra), dente * cucita);
				nero *= 1.0 - dente * cucita;
				sangue = max(sangue, cucita * bocca * 0.8 * (1.0 - buco) * step(-su - 0.16, yb) * step(yb, giu + 0.10 + 0.5 * step(0.62, h21(vec2(floor(ff.x * 9.0), 5.0)))));          // l'orlo dello strappo, e quello che cola
				luce += acceso * buco * (1.0 - dente) * smoothstep(0.42, 0.0, min(yb + su, giu - yb)) * 0.10 * min(bocca, 1.5);          // carne solo sull'orlo: in fondo è nero
			}
		}
	} else if (parte == 2) {
		float filo = rum(vec2(floor(UV.x * 90.0) * 1.7, UV.y * 7.0));
		c = mix(mix(carta * 0.9, inchiostro, preso), carta * 0.55, smoothstep(0.62, 0.95, filo)) * (0.6 + 0.7 * filo);
	} else if (parte == 3) {
		c = mix(c, carta * 0.75, smoothstep(0.66, 0.74, fbm(mq * 1.3 + 11.0)) * 0.55);          // il ferro consumato: sotto è carta anche lui
	} else if (parte == 4) {
		float bat = 0.75 + 0.25 * sin(TIME * 2.3 + mondo.y);
		c = mix(carta, rosso, preso);
		luce = acceso * bat * (1.7 + 9.0 * occhiata) * max(smoothstep(0.05, 0.6, preso), occhiata);
	}
	// il contratto gli sale addosso: colonne di segni, sempre più fitte
	if (scritto > 0.0 && parte <= 1) {
		vec2 g = mq / vec2(1.05, 1.05), i = floor(g);
		float h = h21(i + 3.0), d = segno(((floor(fract(g) * 11.0) + 0.5) / 11.0) * 1.24 - 0.12, h * 911.0);
		nero = max(nero, step(d, 0.0) * step(h, 0.25 + 0.65 * scritto) * step(fract(g.x * 0.5), 0.52) * 0.85 * step(0.35, t) * (1.0 - faccia));
	}
	c = mix(c, inchiostro, nero);
	c = mix(c, rosso * (0.75 + 0.5 * fibra), sangue);
	// dove brucia: carbone, e l'orlo che cammina
	if (arde > 0.0) {
		float n = fbm(mq * 0.42 + vec2(0.0, TIME * 0.02)) + 0.16 * faccia, soglia = 0.30 + 0.22 * arde;
		c = mix(c, vec3(0.012, 0.009, 0.008), smoothstep(soglia, soglia - 0.05, n));
		luce += acceso * smoothstep(0.030, 0.0, abs(n - soglia)) * arde * (1.6 + 1.2 * rum(mq * 2.0 + TIME * 1.5));
	}
	// il contorno, come lo farebbe un pennello
	float orlo = a_scatti(pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4), 4.0);
	c = mix(c, inchiostro * 0.6, clamp(orlo * 1.25, 0.0, 1.0) * (parte == 4 ? 0.0 : 0.92));
	ALBEDO = pochi_toni(c, vec3(mq, 1.0));
	ROUGHNESS = 1.0;
	EMISSION = luce + ALBEDO * chiaro + orlo_acceso(q);
}

void light() {
	float a = dot(NORMAL, LIGHT), l = a > 0.0 ? (0.26 + 0.74 * a) * ATTENUATION : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * 11.0 + 0.5) / 11.0;
}

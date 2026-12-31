shader_type spatial;
// Il Foglio (note/finale.md): il contratto su cui si combatte Tegata, grande quarantacinque metri. Quello che c'è scritto sta in texture/antico/foglio.png (tools/antico/foglio.py): R inchiostro,
// G rosso, B com'è la carta. Qui si aggiunge quello che gli succede: le impronte delle mani, i sigilli, gli orli che bruciano, il buco che si allarga da dove qualcuno ha detto di no.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/mano.gdshaderinc"
uniform sampler2D scrittura : filter_nearest, repeat_disable;
uniform vec3 carta : source_color = vec3(0.68, 0.56, 0.38);
uniform vec3 inchiostro : source_color = vec3(0.022, 0.017, 0.018);
uniform vec3 rosso : source_color = vec3(0.52, 0.018, 0.012);
uniform vec3 acceso : source_color = vec3(1.0, 0.22, 0.05);
uniform float lato = 45.0;
uniform vec4 impronte[10];                                       // x, z, verso, raggio col segno (negativo: la sinistra). Raggio zero: non c'è
uniform float accese = 0.0;                                      // l'incasso: quanto ardono
uniform vec4 timbri[5];                                          // x, z, quanto è fresco (1…0), che segno
uniform float orli = 0.0;                                        // quanto bruciano gli orli
uniform vec4 buco = vec4(0.0);                                   // x, z, raggio, e quanto è larga l'isola di carta che resta in mezzo (il «No»)
uniform vec4 strappo = vec4(0.0);                                // il foglio spaccato in due: x della spaccatura, mezza larghezza, quanto si è aperta (0…1), seme
uniform float lavato = 0.0;                                      // il «Sì»: le parole se ne vanno, resta l'ultima riga …
uniform vec4 firma = vec4(0.0);                                  // … con sotto l'ultima impronta: x, z, verso, quanto
varying vec3 p;

void vertex() {
	p = VERTEX;
	float d = max(max(abs(p.x), abs(p.z)) - 20.6, 0.0);          // gli orli si arricciano
	VERTEX.y += d * (0.16 + 0.22 * sin(p.x * 0.55 + p.z * 0.35)) + d * d * 0.07;
}

vec2 locale(vec2 q, vec4 h) { vec2 v = q - h.xy; float s = sin(h.z), c = cos(h.z); return vec2((v.x * c - v.y * s) * sign(h.w), v.x * s + v.y * c) / abs(h.w); }

void fragment() {
	const float passo = 0.032;
	vec2 q = (floor(p.xz / passo) + 0.5) * passo, uv = 0.5 - q / lato;
	float n1 = rum(q * 2.1), n2 = rum(q * 9.0 + 3.0), n3 = fbm(q * 0.45), orlo = lato * 0.5 - max(abs(q.x), abs(q.y));
	if (orlo < 0.15 + 0.75 * n3 + 0.35 * n1) discard;                          // strappato
	vec3 t = texture(scrittura, uv).rgb;
	float g = h21(floor(q / passo));
	t.r *= 1.0 - lavato * smoothstep(-10.3, -9.3, q.y);                        // tutto quello che sta sopra l'ultima riga
	t.g *= 1.0 - lavato * smoothstep(-10.3, -9.3, q.y);
	vec3 c = carta * (0.10 + 1.12 * t.b) * (0.93 + 0.14 * g);
	c = mix(c, inchiostro * (0.8 + 0.5 * n2), t.r);
	c = mix(c, rosso * (0.75 + 0.5 * n2), t.g);
	vec3 luce = vec3(0.0);
	float gr = n2 * 0.6 + g * 0.4, batte = 0.6 + 0.4 * sin(TIME * 11.0);
	for (int i = 0; i < 10; i++) if (abs(impronte[i].w) > 0.01) {
		vec2 l = locale(q, impronte[i]);
		if (dot(l, l) > 2.0) continue;
		float m = mano_timbro(l, gr);
		c = mix(c, rosso * (0.55 + 0.5 * n2), m * 0.92);
		luce += acceso * m * accese * (0.7 + 1.6 * batte);
	}
	for (int i = 0; i < 5; i++) if (timbri[i].z > 0.01) {
		vec2 l = (q - timbri[i].xy) / 6.4;
		float mx = max(abs(l.x), abs(l.y));
		if (mx > 1.0) continue;
		// la faccia incisa del sigillo (tools/effetti/tegata.py, `timbro`): il bordo e il segno, stampati a rovescio
		vec2 b = vec2(-l.x, l.y) * 6.4;
		float seg = min(min(abs(length(b - vec2(-1.2, 1.4)) - 2.6) - 0.55, max(abs(b.y + 2.9 - 0.12 * b.x) - 0.55, abs(b.x) - 4.4)), max(abs(b.x - 3.2 + 0.15 * b.y) - 0.52, abs(b.y - 0.8) - 3.8));
		float s = max(step(0.86, mx), step(seg, 0.0)) * step(0.24 + 0.55 * (1.0 - timbri[i].z), gr + 0.2);
		c = mix(c, rosso * (0.7 + 0.5 * n2), s * 0.9 * smoothstep(0.0, 0.25, timbri[i].z));
	}
	if (firma.w > 0.0) {
		float m = mano_timbro(locale(q, vec4(firma.xyz, 3.0)), gr) * step(1.0 - firma.w, 0.999);
		c = mix(c, rosso * 1.25, m * firma.w);
		luce += acceso * m * firma.w * 0.25;
	}
	// gli orli in fiamme: carbone, e una linea che cammina
	if (orli > 0.0) {
		float fin = orli * (2.2 + 2.6 * n3 + 0.8 * n1), d = orlo - fin;
		c = mix(c, vec3(0.012, 0.008, 0.007), smoothstep(1.3, 0.0, d));
		luce += acceso * (smoothstep(0.16, 0.0, abs(d - 0.10)) * 2.6 + step(d, 0.0) * step(0.72, rum(q * 1.3 + TIME * 0.25)) * 0.5) * orli;
	}
	if (strappo.z > 0.0) {
		// si apre da nord verso sud, a zanne; gli orli si arricciano neri e ardono
		float corre = smoothstep(0.0, 0.35, strappo.z * 1.35 - (21.0 - q.y) / 42.0 * 0.95), zig = (rum(vec2(q.y * 0.55, strappo.w)) - 0.5) * 2.6 + (n1 - 0.5) * 0.9 + 0.30 * sin(q.y * 2.7);
		float d = abs(q.x - strappo.x - zig * 0.45) - strappo.y * corre * (0.92 + 0.22 * (n2 - 0.5));
		if (corre > 0.01) {
			if (d < 0.0) discard;
			c = mix(c, vec3(0.010, 0.007, 0.006), smoothstep(1.1, 0.05, d) * corre);
			luce += (acceso * 1.9 + vec3(0.25, 0.14, 0.03)) * smoothstep(0.16, 0.02, d) * (0.65 + 0.35 * sin(TIME * 3.0 + q.y * 2.0));
		}
	}
	if (buco.z > 0.0) {
		float lon = length(q - buco.xy), d = lon + (n3 - 0.5) * 5.0 + (n1 - 0.5) * 1.4 - buco.z, isola = buco.w - lon + (n1 - 0.5) * 1.1 + (n3 - 0.5) * 0.9;
		if (max(d, isola) < 0.0) discard;          // sotto i piedi di chi ha risposto un pezzo resta
		if (isola > d) {
			c = mix(c, vec3(0.010, 0.007, 0.006), smoothstep(0.55, 0.05, isola));
			luce += (acceso * 2.2 + vec3(0.3, 0.2, 0.05)) * smoothstep(0.16, 0.02, isola);
		} else {
			c = mix(c, vec3(0.010, 0.007, 0.006), smoothstep(2.2, 0.3, d));
			luce += (acceso * 3.2 + vec3(0.5, 0.35, 0.1)) * smoothstep(0.42, 0.05, d) + acceso * smoothstep(3.0, 0.5, d) * step(0.70, n2) * 0.5;
		}
	}
	float l = sqrt(max(dot(c, vec3(0.30, 0.59, 0.11)), 1e-5)), k = floor(l * 15.0 + (g - 0.5) * 0.30 + 0.5) / 15.0;
	ALBEDO = c * clamp(k * k / (l * l), 0.0, 1.7);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	EMISSION = luce + ALBEDO * 0.05;
}

void light() {
	float a = dot(NORMAL, LIGHT), l = a > 0.0 ? (0.35 + 0.65 * a) * ATTENUATION : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * l;          // niente gradini: su un piano solo si vedrebbero i cerchi
}

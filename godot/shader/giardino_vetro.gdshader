shader_type spatial;
// I vetri della Serra dei Fiori di Vetro. `campana` = 0: le lastre, vecchie, appena verdi, coi bordi stuccati, la polvere in basso, qualcuna incrinata o bucata (UV da 0 a 1, v sale;
// UV2.x il numero della lastra). `campana` = 1: le campane sopra i fiori (tornio: v = 0 in alto).
// Non prendono luce dal motore: quello che si vede è lo specchio dei lumi, della luna e del cielo, più lo sporco. Dati della copia: vedi giardino_corpo.gdshaderinc.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/giardino.gdshaderinc"

uniform vec3 luce : source_color = vec3(1.0, 0.82, 0.56);
uniform float campana = 0.0;
uniform vec3 verso_luna = vec3(0.24, 0.47, 0.85);
varying vec3 loc;
varying vec3 mondo;
varying vec3 nm;
varying vec4 chi;
varying flat float caso;

float caso1(float q) { return fract(sin(q * 91.17) * 4375.85); }

void vertex() {
	chi = INSTANCE_CUSTOM;
	vec3 misura = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	loc = VERTEX * misura; caso = UV2.x;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = mat3(MODEL_MATRIX) * (NORMAL / misura);
}

void fragment() {
	if (chi.y > 0.0 && length(vec2(loc.x - chi.x, loc.y - chi.z)) < chi.y) discard;
	if (mi_copre(mondo, CAMERA_POSITION_WORLD)) discard;
	vec3 p = mondo - origine, v = normalize(CAMERA_POSITION_WORLD - mondo), n = normalize(nm), lucido;
	float sporco = 0.0, segno = 0.0, lastra = 1.0 - campana, k = caso + floor(p.x * 0.31 + p.z * 0.17) * 0.137;
	vec2 onda = vec2(rum(loc.xy * 1.9 + k * 31.0) - 0.5, rum(loc.yx * 2.3 + k * 17.0) - 0.5);
	n = normalize(n + vec3(onda.x, onda.y, -onda.x) * 0.16 * lastra);                                    // il vetro vecchio non è piano: i riflessi si muovono camminando
	if (dot(n, v) < 0.0) n = -n;
	if (campana < 0.5) {
		vec2 m = UV * vec2(1.05, 2.2);
		float orlo = min(min(m.x, 1.05 - m.x), min(m.y, 2.2 - m.y)), come = caso1(k + 0.3);
		if (come > 0.60) {                                                                               // rotta: un buco a punte, e le crepe che ne partono
			vec2 w = m - vec2(1.05, 2.2) * vec2(0.22 + 0.56 * caso1(k + 1.1), 0.20 + 0.60 * caso1(k + 2.3));
			float r = length(w), a = (atan(w.y, w.x) / 6.28318 + 0.5) * 11.0, i = floor(a), f = a - i, grande = 0.22 + 0.55 * (come - 0.60) / 0.40;
			float r1 = grande * (0.45 + 0.9 * caso1(k + i * 0.71)), r2 = grande * (0.45 + 0.9 * caso1(k + mod(i + 1.0, 11.0) * 0.71)), bordo = mix(r1, r2, f);
			if (come > 0.72 && r < bordo) discard;
			float crepa = smoothstep(0.012, 0.003, abs(f - 0.5 - 0.10 * sin(r * 9.0 + i)) * r * 0.55) * step(0.45, caso1(k + i * 1.3)) * smoothstep(grande * 2.6, grande, r);
			segno = max(crepa * 0.55, come > 0.72 ? smoothstep(0.022, 0.004, r - bordo) : 0.0);
		}
		float polvere = fbm(m * 2.1 + k * 9.0);
		sporco = 0.05 + 0.34 * smoothstep(0.50, 0.05, m.y + 0.35 * (polvere - 0.5)) + 0.26 * smoothstep(0.20, 0.02, orlo + 0.12 * (polvere - 0.5)) + 0.12 * smoothstep(0.55, 0.75, polvere);
		segno = max(segno, 0.45 * smoothstep(0.030, 0.012, orlo));
	} else {
		segno = 0.30 * smoothstep(0.92, 0.99, UV.y);
	}
	float taglio = 1.0 - abs(dot(n, v)), fres = 0.05 + 0.95 * pow(taglio, mix(3.0, 2.0, campana));
	vec3 l = lumi_sala(p, n, n, v, 0.10, lucido), rim = reflect(-v, n);
	float l1 = max(dot(rim, normalize(verso_luna)), 0.0);
	vec3 cielo = mix(vec3(0.090, 0.092, 0.084), vec3(0.024, 0.027, 0.029), clamp(rim.y * 1.6, 0.0, 1.0)) + vec3(0.62, 0.61, 0.56) * (0.55 * pow(l1, 26.0) + 0.45 * smoothstep(0.966, 0.985, l1));
	vec3 rifl = cielo * fres * mix(1.0, 1.5, campana) + lucido * mix(0.75, 1.1, campana) + mix(vec3(0.24, 0.27, 0.19), luce * 0.7, campana) * segno * (0.25 + 0.6 * dot(l, vec3(0.33)));
	vec3 terra = vec3(0.135, 0.112, 0.074) * (l * 0.8 + chiaror_di_fondo(n) * 1.3);
	float a = clamp(max(sporco, segno * 0.6), 0.0, 0.85), piu = clamp(max(rifl.r, max(rifl.g, rifl.b)) * 0.75, 0.0, 1.0);
	float tutta = clamp(a + piu * (1.0 - a), 0.02, 0.96);
	ALBEDO = (rifl + terra * a) / tutta;
	ALPHA = tutta;
}

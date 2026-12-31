shader_type spatial;
// La schiena della tigre: quel che si posa sul lastricato della Rocca dei Bambù senza ridipingere il terreno. I ciottoli sono quelli di sempre, ma lungo le strisce sono di pietra lavica: il velo rilegge
// l'altezza dipinta dello stesso lastricato (lo strato sette di terreno.gdshader, con lo stesso passo) e annerisce i sassi uno per uno, lasciando chiare le fughe; l'orlo è a setole, come le pennellate dei
// muri. Poi il muschio nelle fughe, il cammino lucidato al centro della strada, le foglie secche dove il vento le ammucchia.
// Nei punti (`terra` in tools/effetti/villaggio_tigre.py): COLOR.r muschio, COLOR.g la striscia (0,5 = l'orlo, un'unità = 1,6 m), COLOR.b quanto ci si cammina, COLOR.a foglie.
render_mode blend_mix, depth_draw_never, diffuse_burley;
#include "res://shader/comune.gdshaderinc"

uniform sampler2DArray strati : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float passo = 5.0;                                                // quanto è grande un riquadro del terreno (`passo` in terreno.gdshader)
uniform vec3 lavica : source_color = vec3(0.105, 0.108, 0.125);           // la pietra delle strisce
uniform vec3 lavica_lisa : source_color = vec3(0.180, 0.185, 0.215);      // …dove l'hanno lucidata i passi
uniform vec3 muschio : source_color = vec3(0.225, 0.345, 0.165);
uniform vec3 muschio_chiaro : source_color = vec3(0.335, 0.450, 0.205);
uniform vec3 muschio_fondo : source_color = vec3(0.085, 0.145, 0.085);
uniform vec3 lisa : source_color = vec3(0.640, 0.640, 0.625);             // la faccia dei sassi dove passano tutti
uniform vec3 polvere : source_color = vec3(0.430, 0.415, 0.370);
uniform vec3 foglia : source_color = vec3(0.520, 0.460, 0.200);
global uniform float notte;
global uniform float bagnato;

varying vec3 pm;

vec3 di_notte(vec3 c) { return mix(dot(c, vec3(0.34, 0.48, 0.18)) * vec3(0.98, 0.98, 1.84), c * vec3(0.90, 0.98, 1.95), 0.32); }

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 uv = pm.xz / passo;
	float sfuma = 1.0 + (1.8 + 7.0 * notte) * smoothstep(28.0, 150.0, -VERTEX.z);
	float alta = textureGrad(strati, vec3(uv, 7.0), dFdx(uv) * sfuma, dFdy(uv) * sfuma).a;            // 0 nella fuga, quasi 0,9 sul dorso della pietra
	float vicino = 1.0 - smoothstep(10.0, 34.0, -VERTEX.z), grande = fbm(pm.xz * 0.42 + 3.0), media = rum(pm.xz * 2.3 + 11.0), fine = rum(pm.xz * 17.0), grana = rum(pm.xz * 71.0);
	float fuga = smoothstep(0.46, 0.10, alta), sasso = smoothstep(0.14, 0.34, alta);

	// il cammino: i sassi chiari e lisci in mezzo alla strada
	float cammina = smoothstep(0.18, 0.80, COLOR.b + 0.50 * (grande - 0.5) + 0.16 * (media - 0.5));
	float a_c = cammina * mix(0.50 + 0.20 * (media - 0.5), 0.80, fuga);
	vec3 c_c = mix(lisa * (0.90 + 0.20 * media), polvere * (0.72 + 0.30 * fine + 0.16 * (grana - 0.5) * vicino), fuga);

	// le strisce: chi sta dentro è nero, e l'orlo segue i sassi più che la linea
	float d = (COLOR.g - 0.5) * 1.6 + 0.26 * (rum(pm.xz * 1.15 + 5.0) - 0.5) + 0.16 * (rum(pm.xz * 3.4 + 23.0) - 0.5) + 0.05 * (fine - 0.5), nera = smoothstep(-0.035, 0.035, d) * step(0.13, COLOR.g);
	float consumata = cammina * 0.55 + 0.35 * smoothstep(0.55, 0.85, media), a_s = nera * mix(0.55, 0.955, sasso) * (1.0 - 0.18 * consumata);
	vec3 c_s = mix(lavica, lavica_lisa, clamp(consumata + 0.5 * smoothstep(0.55, 0.95, alta) - 0.2, 0.0, 1.0)) * (0.72 + 0.40 * media + 0.24 * fine) * mix(0.45, 1.0, sasso); c_s *= 1.0 + 0.5 * step(0.90, grana) * vicino;

	// il muschio: prima le fughe, poi i bordi delle pietre, dove è più fitto a cuscinetti
	float cresce = 1.12 * COLOR.r + 0.95 * (grande - 0.5) + 0.42 * (media - 0.5) + 0.12 * (fine - 0.5), livello = 1.08 * smoothstep(0.04, 0.90, cresce);
	float a_m = smoothstep(livello + 0.05, livello - 0.10, alta) * smoothstep(0.04, 0.22, cresce) * smoothstep(0.0, 0.10, COLOR.r), dosso = smoothstep(0.0, 0.34, livello - alta);
	float cuscino = 0.5 * fine + 0.5 * mix(0.5, rum(pm.xz * 43.0 + 5.0), vicino);
	vec3 c_m = mix(muschio_fondo, mix(muschio, muschio_chiaro, clamp(1.35 * cuscino * dosso + 0.35 * (grande - 0.4), 0.0, 1.0)), 0.30 + 0.70 * dosso) * (0.80 + 0.40 * cuscino);

	// le foglie secche: trattini in tutte le direzioni, fitti dove si ammucchiano (quelle vere, intere, le mette lo script)
	float a_f = 0.0; vec3 c_f = foglia;
	if (COLOR.a > 0.04 && vicino > 0.02) {
		for (int i = 0; i < 2; i++) {
			vec2 q = pm.xz * (4.6 + 1.7 * float(i)) + 17.0 * float(i), cella = floor(q), o = fract(q) - 0.5; float h = h21(cella + 3.0), g = h * 19.0; o -= 0.22 * (vec2(h21(cella + 7.0), h21(cella + 13.0)) - 0.5); vec2 r = vec2(cos(g) * o.x - sin(g) * o.y, sin(g) * o.x + cos(g) * o.y);
			float larga = 0.052 * (1.0 - r.y * r.y / 0.16); float f = smoothstep(0.012, -0.012, abs(r.x) - larga) * step(abs(r.y), 0.40) * step(1.0 - 0.75 * COLOR.a, h21(cella + 29.0)); if (f > a_f) { a_f = f; c_f = foglia * mix(vec3(0.55, 0.62, 0.42), vec3(1.25, 1.12, 0.90), h21(cella + 41.0)); }
		}
		a_f *= vicino * 0.95;
	}

	// uno sull'altro: il cammino, le strisce, il muschio, le foglie
	float a = a_c; vec3 c = c_c;
	float t = a_s + a * (1.0 - a_s); c = t > 0.001 ? (c_s * a_s + c * a * (1.0 - a_s)) / t : c; a = t;
	t = a_m + a * (1.0 - a_m); c = t > 0.001 ? (c_m * a_m + c * a * (1.0 - a_m)) / t : c; a = t;
	t = a_f + a * (1.0 - a_f); c = t > 0.001 ? (c_f * a_f + c * a * (1.0 - a_f)) / t : c; a = t;
	if (a < 0.012) discard;
	ALBEDO = mix(c, di_notte(c), notte) * (1.0 - 0.30 * bagnato);
	ALPHA = a;
	ROUGHNESS = mix(mix(0.94, 0.58, a_s * sasso * (0.5 + 0.5 * consumata)), 0.40, bagnato * 0.7);
	SPECULAR = mix(0.18, 0.40, a_s * sasso);
	NORMAL = rilievo(NORMAL, VERTEX, a_m * (0.55 * dosso + 0.65 * cuscino) + a_s * alta * 0.9 + a_f * 0.4, 0.030 * vicino);
}

shader_type spatial;
// Quel che si posa sul lastricato dei villaggi senza ridipingere il terreno: muschio lungo le mura e dietro le case, cenere attorno al fuoco, il cammino consumato fra la porta e la pagoda. È un velo
// steso due millimetri sopra il terreno (`strato` in tools/effetti/borgo.py), e solo dove serve: sotto le pietre scolpite ci passa da sé. Sa dove sono i giunti perché rilegge l'altezza dipinta
// dello stesso lastricato (lo strato sette di terreno.gdshader, steso con lo stesso passo): il muschio nasce nelle fughe e solo dopo sale sulle pietre, la cenere le riempie, chi cammina ci lascia
// la sabbia e lucida i sassi. Nei punti: COLOR.r = muschio, COLOR.g = cenere, COLOR.b = quanto ci si cammina.
render_mode blend_mix, depth_draw_never, diffuse_burley;
#include "res://shader/comune.gdshaderinc"

uniform sampler2DArray strati : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float passo = 5.0;                                                // quanto è grande un riquadro del terreno (`passo` in terreno.gdshader)
// (al sole i sassi del terreno escono quasi bianchi, due volte più chiari della loro tinta: qui i colori sono scuri apposta, sennò sopra non si vede niente)
uniform vec3 muschio : source_color = vec3(0.290, 0.400, 0.115);
uniform vec3 muschio_chiaro : source_color = vec3(0.455, 0.530, 0.160);
uniform vec3 muschio_fondo : source_color = vec3(0.105, 0.165, 0.080);
uniform vec3 cenere : source_color = vec3(0.405, 0.375, 0.360);
uniform vec3 fuliggine : source_color = vec3(0.130, 0.105, 0.105);
uniform vec3 polvere : source_color = vec3(0.470, 0.370, 0.245);
uniform vec3 lisa : source_color = vec3(0.600, 0.495, 0.365);              // la faccia dei sassi dove passano tutti
uniform vec3 brace : source_color = vec3(1.0, 0.230, 0.040);
uniform float brace_accesa = 0.0;                                          // un filo di brace nella cenere, di notte (il Borgo: 1)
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
	float fuga = smoothstep(0.52, 0.10, alta);

	// il cammino: la sabbia nelle fughe, e i sassi chiari e lisci in mezzo; ai lati si perde a chiazze
	float cammina = smoothstep(0.18, 0.80, COLOR.b + 0.50 * (grande - 0.5) + 0.16 * (media - 0.5));
	float a_c = cammina * mix(0.58 + 0.24 * (media - 0.5), 0.90, fuga);
	vec3 c_c = mix(lisa * (0.90 + 0.20 * media), polvere * (0.72 + 0.30 * fine + 0.16 * (grana - 0.5) * vicino), fuga);

	// la cenere: fuliggine sulle pietre, grigia e soffice nelle fughe, a lingue
	float arsa = smoothstep(0.12, 0.92, COLOR.g + 0.62 * (grande - 0.5) + 0.26 * (media - 0.5));
	float a_f = arsa * mix(0.62 * smoothstep(0.25, 0.75, media * 0.5 + grande * 0.6 + COLOR.g * 0.30), 0.88, fuga);
	vec3 c_f = mix(fuliggine * (0.80 + 0.40 * fine), cenere * (0.58 + 0.34 * fine + 0.24 * (grana - 0.5) * vicino), fuga * (0.45 + 0.55 * media));

	// il muschio: prima le fughe, poi i bordi delle pietre, dove è più fitto a cuscinetti
	float cresce = 1.12 * COLOR.r + 0.95 * (grande - 0.5) + 0.42 * (media - 0.5) + 0.12 * (fine - 0.5), livello = 1.08 * smoothstep(0.04, 0.90, cresce);
	float a_m = smoothstep(livello + 0.05, livello - 0.10, alta) * smoothstep(0.04, 0.22, cresce) * smoothstep(0.0, 0.10, COLOR.r), dosso = smoothstep(0.0, 0.34, livello - alta);
	float cuscino = 0.5 * fine + 0.5 * mix(0.5, rum(pm.xz * 43.0 + 5.0), vicino);
	vec3 c_m = mix(muschio_fondo, mix(muschio, muschio_chiaro, clamp(1.35 * cuscino * dosso + 0.35 * (grande - 0.4), 0.0, 1.0)), 0.30 + 0.70 * dosso) * (0.80 + 0.40 * cuscino);

	// uno sull'altro: il cammino sotto, poi la cenere, poi il muschio
	float a = a_c; vec3 c = c_c;
	float t = a_f + a * (1.0 - a_f); c = t > 0.001 ? (c_f * a_f + c * a * (1.0 - a_f)) / t : c; a = t;
	t = a_m + a * (1.0 - a_m); c = t > 0.001 ? (c_m * a_m + c * a * (1.0 - a_m)) / t : c; a = t;
	if (a < 0.012) discard;
	ALBEDO = mix(c, di_notte(c), notte) * (1.0 - 0.30 * bagnato);
	ALPHA = a;
	ROUGHNESS = mix(0.94, 0.45, bagnato * 0.7);
	SPECULAR = 0.18;
	NORMAL = rilievo(NORMAL, VERTEX, a_m * (0.55 * dosso + 0.65 * cuscino) + a_f * fuga * 0.30 * fine, 0.030 * vicino);
	// sotto la cenere c'è ancora caldo
	float viva = smoothstep(0.66, 0.90, rum(pm.xz * 5.3 + 2.0)) * smoothstep(0.35, 0.05, alta) * arsa * (1.0 - a_m);
	EMISSION = brace * viva * brace_accesa * (0.55 + 0.45 * sin(TIME * 0.7 + pm.x * 1.7 + pm.z * 1.3)) * mix(0.10, 1.5, notte);
}

shader_type spatial;
// La pietra lavorata dell'Arena (parapetto, spalti, porte, podi, merli: tools/effetti/arena.py). Dai colori dei vertici: R = luce nelle pieghe,
// G = 0 sulle parti dorate, B = spigoli, A = il tono di quel blocco (negli spalti ogni concio ha il suo; altrove 1). La trama è pietra_loto.png,
// stesa coi metri del mondo: moduli uguali messi in fila non si ripetono.
render_mode diffuse_burley;
#include "res://shader/pietra_loto.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 centro = vec3(0.0);                              // il centro dell'arena, a terra
uniform vec3 colore : source_color = vec3(0.47, 0.42, 0.42);
uniform vec3 colore2 : source_color = vec3(0.36, 0.30, 0.34);    // i conci più scuri e le velature
uniform vec3 oro : source_color = vec3(0.90, 0.64, 0.25);
uniform vec3 verde : source_color = vec3(0.17, 0.25, 0.10);
uniform vec3 terra : source_color = vec3(0.43, 0.32, 0.24);      // la sabbia che si posa sui gradini e al piede
uniform float muschio = 0.6;
uniform float polvere = 0.5;
uniform float metri = 3.4;                                     // quanto copre un riquadro della trama
uniform float grande = 0.0;                                    // architravi e tetti: a meno di tanti metri dagli occhi, se coprono chi gioca, svaniscono per intero
global uniform float notte;
global uniform float bagnato;

varying vec3 pm;
varying vec3 nm;
varying float pezzo;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centro;
	nm = mat3(MODEL_MATRIX) * NORMAL;
	pezzo = fract(sin(dot(MODEL_MATRIX[3].xz - centro.xz, vec2(12.9898, 78.233))) * 43758.5);
}

void fragment() {
	if (grande > 0.0 ? mi_copre_grande(pm + centro, FRAGCOORD.xy, CAMERA_POSITION_WORLD, grande) : mi_copre(pm + centro, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec3 n = normalize(nm);
	float dist = length(VERTEX);
	float blocco = COLOR.a;
	Pietra q = pietra_tre_lati(pm + vec3(blocco, blocco * 0.7, pezzo) * 5.0, n, metri);
	vec2 larghe = chiazze(pm, 13.0), medie = chiazze(pm + 5.0, 4.7);
	// ogni concio il suo tono, poi le velature larghe e la mano di chi l'ha tagliato
	vec3 c = mix(colore2, colore, clamp(0.35 + 0.60 * blocco + (larghe.x - 0.5) * 1.5, 0.0, 1.0)) * (0.92 + 0.20 * fract(blocco * 7.3 + pezzo * 0.31));
	c = mix(c, c * vec3(1.12, 0.95, 0.88), smoothstep(0.48, 0.62, larghe.y));
	c *= clamp(1.0 + q.tono * 1.9, 0.35, 1.8);
	// gli spigoli consumati schiariscono, le pieghe tengono lo sporco
	c = mix(c, c * 1.42 + 0.03, smoothstep(0.38, 0.88, COLOR.b) * (0.40 + 0.6 * larghe.x));
	c *= mix(vec3(0.27, 0.24, 0.31), vec3(1.0), smoothstep(0.02, 0.66, COLOR.r));
	c *= 1.0 - 0.60 * q.crepa;
	// l'acqua che cola dagli orli
	float a_picco = 1.0 - abs(n.y);
	float righe = texture(trama, vec2(dot(pm.xz, normalize(vec2(n.z, -n.x) + 1e-4)) / 1.9, pm.y / 17.0 + 0.3)).r;
	c = mix(c, c * vec3(0.45, 0.42, 0.50), smoothstep(0.51, 0.64, righe) * a_picco * 0.60);
	// la sabbia: al piede di ciò che guarda l'arena, sui ripiani, e nelle fughe
	float su = smoothstep(0.55, 0.92, n.y);
	float sab = polvere * clamp(smoothstep(0.55, 0.0, pm.y + 0.5 * (medie.x - 0.5)) * 0.85 + su * smoothstep(0.90, 0.25, COLOR.r + (medie.x - 0.5) * 1.3) * 0.9, 0.0, 1.0);
	c = mix(c, terra * (0.86 + q.tono * 0.8), sab);
	// il muschio: nelle pieghe in ombra e sui ripiani, a chiazze larghe; un po' d'erba bassa nelle fughe
	float mu = smoothstep(0.51, 0.62, larghe.y) * (su * 0.75 + smoothstep(0.70, 0.25, COLOR.r) * 0.9 + smoothstep(1.2, 0.1, pm.y) * 0.5);
	mu = clamp(mu * muschio * smoothstep(0.38, 0.56, medie.y), 0.0, 1.0) * COLOR.g * smoothstep(-0.55, -0.10, n.y);      // non sotto le gronde
	c = mix(c, verde * (0.70 + 1.3 * (q.tono + 0.5)) * mix(vec3(0.9), vec3(1.5, 1.2, 0.7), medie.x), mu * 0.9);
	// l'oro, dove la foglia ha tenuto
	float al = 1.0 - COLOR.g;
	float foglia = al * smoothstep(-0.20, -0.03, q.tono + 0.10 * COLOR.b);
	c = mix(c, vec3(0.19, 0.13, 0.10) * (0.9 + q.tono), al);
	c = mix(c, oro * clamp(0.85 + q.tono * 1.5 + 0.22 * COLOR.b, 0.4, 1.3) * mix(0.50, 1.0, COLOR.r), foglia);
	ALBEDO = clamp(c, 0.0, 1.0) * (1.0 - 0.28 * bagnato * (1.0 - foglia));
	METALLIC = foglia * 0.50;
	ROUGHNESS = mix(mix(0.90, 0.34, foglia), 0.97, max(mu, sab)) * (1.0 - 0.45 * bagnato * (0.4 + 0.6 * su));
	SPECULAR = 0.28;
	vec3 nn = piega(n, q.pende, 1.10 * (1.0 - 0.6 * smoothstep(35.0, 120.0, dist)) * (1.0 - 0.6 * max(mu, sab)));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	float orlo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.34, 0.30, 0.80) * orlo * notte * 0.07 * (0.3 + 0.7 * COLOR.r)
		+ ALBEDO * rimbalzo(pm, nn, notte, bagnato) * mix(0.30, 1.0, COLOR.r) * 0.26 * (1.0 - 0.8 * foglia)      // (l'oro ha già il suo riflesso: sommato, il rilievo spariva)
		+ oro_vivo(oro, nn, normalize(CAMERA_POSITION_WORLD - pm - centro), notte) * foglia * mix(0.35, 1.0, COLOR.r) * (0.75 + q.tono);
}

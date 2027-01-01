shader_type spatial;
// Le parti sottili delle creature antiche: stoffe, carta, membrane, strisce. Due facce, e l'orlo se ne va a brandelli (UV.y = 0 dov'è attaccata, 1 all'orlo; UV.x attorno o di traverso).
// Materie e trame: creatura_antica.gdshaderinc. Non sono trasparenti: o ci sono o non ci sono (buchi e sfrangi ritagliati a quadretti), perciò fanno ombra e non si confondono con quello che hanno dietro.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shader/creatura_antica.gdshaderinc"
uniform float strappi = 0.45;                  // quanto è a brandelli l'orlo: 0 intero … 1 metà se n'è andata
uniform float buchi = 0.0;                     // tarli e bruciature in mezzo
uniform float sventola = 0.0;                  // quanto si muove, in metri, all'orlo
uniform float traspare = 0.0;                  // quanta luce (del colore `terza`) passa da dentro: la carta di una lanterna

void vertex() {
	bool ferma = dot(CUSTOM1.xyz, CUSTOM1.xyz) > 0.25;
	qui = ferma ? CUSTOM0.xyz : VERTEX;
	dritto = ferma ? CUSTOM1.xyz : NORMAL;
	dati = COLOR;
	rete = UV;
	ha_rete = 0.0;
	if (sventola > 0.0) {
		float ph = fase * 6.283, a = UV.y * UV.y * sventola;
		VERTEX += vec3(sin(TIME * 2.1 + qui.y * 5.0 + ph + UV.x * 12.0), 0.25 * sin(TIME * 2.9 + ph + UV.x * 7.0), cos(TIME * 1.7 + qui.y * 4.0 + ph + UV.x * 9.0)) * a;
	}
}

void fragment() {
	vec3 a, s; float o, l;
	vec3 q = (floor(qui * fitto) + 0.5) / 100.0;
	float lembo = fbm3(q * vec3(30.0, 6.0, 30.0) + 5.0), tarlo = fbm3(q * 24.0 + 31.0);
	if (strappi > 0.0 && rete.y > 1.0 - strappi * 1.7 * max(lembo - 0.26, 0.0) - 0.02 * strappi) discard;
	if (buchi > 0.0 && tarlo > 0.80 - 0.34 * buchi) discard;
	dipinta(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), a, s, o, l);
	// bruciata e scura attorno a dove manca
	float orlo = max(strappi > 0.0 ? smoothstep(0.10, 0.0, 1.0 - strappi * 1.7 * max(lembo - 0.26, 0.0) - rete.y) : 0.0, buchi > 0.0 ? smoothstep(0.07, 0.0, 0.80 - 0.34 * buchi - tarlo) : 0.0);
	ALBEDO = a * mix(1.0, 0.25, orlo) * (FRONT_FACING ? 1.0 : 0.45);
	EMISSION = s * (1.0 - orlo) + pow(terza.rgb, vec3(1.45)) * traspare * mix(0.6, 1.0, notte) * mix(0.12, 1.0, desta) * (0.35 + 0.65 * o) * (1.0 - 0.8 * orlo) * (FRONT_FACING ? 1.0 : 1.7);
	ROUGHNESS = 0.92;
	SPECULAR = l * 0.5;
	AO = mix(0.45, 1.0, o);
	AO_LIGHT_AFFECT = 0.5;
}

shader_type spatial;
// I petali del Fiore di Luna (funghi.gd, Fiore): pelle seccata su nervature scure, mangiata e bruciata agli orli. La luce fredda sta in fondo al fiore (`cuore`): di dentro la pelle la riceve, da fuori le passa
// attraverso in fondo al calice, fra una nervatura e l'altra, e verso le punte non arriva più. UV: x di traverso (0 … 1), y dall'attacco (0) alla punta (1); il dritto guarda in fuori.
// Colori e toni: creatura_antica.gdshaderinc (prima la pelle, terza la luce, macchia le bruciature). Due facce e ritaglio netto, come creatura_antica_orli.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shader/creatura_antica.gdshaderinc"
uniform float strappi = 0.5;                   // quanto è mangiato l'orlo
uniform float sventola = 0.0;                  // quanto si muove la punta, in metri
uniform vec3 cuore = vec3(0.0, 1.69, 0.0);     // da dove sale la luce, in metri della forma …
uniform float alta = 0.34;                     // … fin dove, come una candela …
uniform float arriva = 0.22;                   // … e a che distanza è già la metà
uniform float trapela = 7.4;                   // quanta ne passa attraverso la pelle

void vertex() {
	qui = VERTEX;
	dritto = NORMAL;
	dati = COLOR;
	rete = UV;
	ha_rete = 0.0;
	float ph = fase * 6.283, a = UV.y * UV.y * sventola;
	VERTEX += vec3(sin(TIME * 1.3 + qui.x * 9.0 + ph), 0.0, cos(TIME * 1.1 + qui.z * 9.0 + ph)) * a;
}

void fragment() {
	vec3 a, s; float o, l;
	float b = abs(rete.x * 2.0 - 1.0);
	vec3 r = qui * fitto / 100.0;
	// quanto manca all'orlo, e fin dove l'orlo non c'è più: morsi larghi, e in mezzo sfilacciature
	float margine = min(1.0 - rete.y, (1.0 - b) * 0.5);
	float morso = strappi * (0.34 * max(rum3(r * 15.0 + 5.0) - 0.50, 0.0) + 0.10 * max(rum3(r * 62.0 + 11.0) - 0.35, 0.0)) * smoothstep(0.06, 0.30, rete.y);
	if (margine < morso) discard;
	dipinta(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), a, s, o, l);
	float nitido = 1.0 - smoothstep(0.7, 1.6, length(fwidth(qui)) * fitto);
	// le nervature, a quadretti come il resto: partono insieme dall'attacco, si aprono a ventaglio, verso l'orlo si dividono in due; fra l'una e l'altra una rete sottile
	vec2 g = (floor(rete * vec2(0.50, 0.95) * fitto) + 0.5) / (vec2(0.50, 0.95) * fitto);
	float gb = abs(g.x * 2.0 - 1.0 + 0.10 * (rum3(vec3(g.y * 7.0, floor(qui.x + 9.0), 3.0)) - 0.5)), f = abs(fract(gb * 2.4 + 0.5) - 0.5), due = abs(fract(gb * 4.8 + 0.5) - 0.5);
	float vena = max(smoothstep(0.24 - 0.10 * g.y, 0.05, f), smoothstep(0.50, 0.72, g.y) * smoothstep(0.24, 0.05, due) * 0.75);
	vena = max(vena * smoothstep(1.02, 0.55, g.y), 0.55 * smoothstep(0.09, 0.02, celle(vec2(g.x * 6.0, g.y * 8.0) + floor(qui.xz * 2.0 + 9.0) * 3.7).x));
	float bruciato = smoothstep(0.110, 0.015, margine - morso + 0.05 * (rum3(floor(qui * fitto) * 0.37) - 0.5));
	a *= mix(1.0, 0.30, vena * mix(0.6, 1.0, nitido));
	a = mix(a, macchia.rgb * 0.5, bruciato * 0.92);
	// la luce del cuore: a gradini, come tutto il resto. Di dentro è satura e forte vicino al cuore: sotto una certa forza la passata finale (antico_post) prende gli azzurri per terra e li spegne
	vec3 via = qui - cuore;
	via.y -= clamp(via.y, 0.0, alta);
	float d = length(via) / arriva, quanta = pow(1.0 / (1.0 + d * d), 1.3), gradi = (rum3(floor(qui * fitto) * 0.5) - 0.5) * 0.9;
	quanta = floor(quanta * 9.0 + 0.5 + gradi) / 9.0;
	vec3 fredda = pow(terza.rgb, vec3(1.45)) * terza_com.z * mix(0.55, 1.0, notte) * desta * quanta * (1.0 - bruciato * 0.9);
	// da fuori la luce attraversa la pelle in fondo al calice, fra una nervatura e l'altra, e si vede dall'altra parte della sala (i fiori sono a tredici metri); verso le punte resta pelle secca
	EMISSION = FRONT_FACING ? fredda * mix(prima.rgb, vec3(0.50), 0.72) * trapela * quanta * (1.0 - 0.97 * vena) : fredda * 2.9 * (1.0 - 0.6 * vena);
	ALBEDO = a * (FRONT_FACING ? 1.0 : 0.18);          // di dentro si vede la luce, non la pelle: è questo che la fa sembrare profonda
	ROUGHNESS = 0.94;
	SPECULAR = l * 0.4;
	AO = mix(0.45, 1.0, o);
	AO_LIGHT_AFFECT = 0.5;
}

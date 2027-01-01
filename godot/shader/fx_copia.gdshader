shader_type spatial;
// L'immagine che una figura si lascia dietro (copia.gd): corpo, armatura e arma veri, fermi nella posa di un istante. Fatta a pennellate del suo colore
// (`scura` 0: inchiostro, e il colore nei tratti; era vetro celeste, e di giorno pareva ghiaccio) o d'ombra (`scura` 1: corpo nero, contorno acceso). `fase` 0-1 è la sua vita:
// svanendo si sfilaccia lungo `via` e si consuma a chiazze, col bordo che arde. Il fondo (fx_copia_fondo) scrive la profondità prima,
// così di una figura fatta di venti pezzi si vede solo il davanti e non gli strati uno sull'altro.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/fx_copia.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.4, 0.7, 1.0);
uniform vec3 orlo : source_color = vec3(1.0);
uniform float scura = 0.0;
uniform float forza = 1.0;

void vertex() {
	pm = VERTEX * length(MODEL_MATRIX[0].xyz);
	VERTEX += strappo(pm);
}

void fragment() {
	float f = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float contorno = pow(f, 2.4);
	float su = 0.5 + 0.5 * dot(normalize(NORMAL), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	vec3 q = pm / grossi(-VERTEX.z, VIEWPORT_SIZE.y, PROJECTION_MATRIX[1][1]);
	float n = grana_vita(q);
	float muore = soglia_vita();
	float resta = smoothstep(muore, muore + 0.04, n);
	float arde = resta * (1.0 - smoothstep(muore + 0.02, muore + 0.085, n)) * step(0.0, muore);
	float vita = 1.0 - fase * fase * 0.65;
	// i tratti cadono dall'alto in basso, ognuno col suo carico d'inchiostro; il chiaro sta solo sul contorno di sopra, e dove si consuma arde del suo colore, non di bianco
	float tratto = pn_rr(vec2((q.x + q.z) * 13.0, q.y * 2.4)) * 0.65 + pn_rr(vec2((q.x - q.z) * 27.0 + 3.0, q.y * 5.0)) * 0.35;
	float caldo = clamp(0.03 + 0.40 * su * smoothstep(0.38, 0.85, tratto) + smoothstep(0.62, 0.94, f + (tratto - 0.5) * 0.25) * (0.20 + 0.40 * su) + arde * 0.42, 0.0, 1.0);
	vec3 luce = mix(pn_brace(colore, caldo), pn_brace(orlo, 1.0), smoothstep(0.86, 1.0, caldo) * 0.35);
	vec3 buio = colore * 0.05 + pn_brace(orlo, 0.20 + 0.66 * contorno) * contorno * (0.12 + 1.10 * smoothstep(0.35, 0.80, tratto)) + pn_brace(orlo, 0.72) * arde * 0.8;          // il contorno è di setole: liscio e continuo, era vetro
	float copre = mix(0.95, 0.86, scura) * resta * mix(1.0, vita, 0.35 + 0.65 * scura);          // quello che c'è copre: trasparente era cellophane. Se ne va a strisce, non impallidendo
	ALBEDO = mix(luce * clamp(copre, 0.0, 1.0), buio * vita * resta, scura) * forza;
	ALPHA = clamp(copre, 0.0, 1.0);
}

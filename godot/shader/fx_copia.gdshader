shader_type spatial;
// L'immagine che una figura si lascia dietro (copia.gd): corpo, armatura e arma veri, fermi nella posa di un istante. Fatta di luce
// (`scura` 0: vetro colorato, contorno e pieghe accesi) o d'ombra (`scura` 1: corpo nero, contorno acceso). `fase` 0-1 è la sua vita:
// svanendo si sfilaccia lungo `via` e si consuma a chiazze, col bordo che arde. Il fondo (fx_copia_fondo) scrive la profondità prima,
// così di una figura fatta di venti pezzi si vede solo il davanti e non gli strati uno sull'altro.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_copia.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.4, 0.7, 1.0);
uniform vec3 orlo : source_color = vec3(1.0);
uniform float scura = 0.0;
uniform float forza = 1.0;

void vertex() {
	pm = VERTEX;
	VERTEX += strappo(pm);
}

void fragment() {
	float f = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float contorno = pow(f, 2.4);
	float su = 0.5 + 0.5 * dot(normalize(NORMAL), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float n = grana_vita(pm);
	float muore = soglia_vita();
	float resta = smoothstep(muore, muore + 0.07, n);
	float arde = resta * (1.0 - smoothstep(muore + 0.05, muore + 0.17, n)) * step(0.0, muore);
	float vita = 1.0 - fase * fase * 0.65;
	// copre più di metà di quello che sta dietro: di giorno un velo sommato al prato diventava bianco e basta
	vec3 luce = colore * (0.26 + 0.34 * su + 0.30 * f) + orlo * contorno * 0.95 + orlo * arde * 1.3;
	vec3 buio = colore * 0.05 + orlo * contorno * 0.85 + orlo * arde * 1.1;
	float copre = mix(0.58 + 0.30 * contorno, 0.80, scura) * resta * vita;
	ALBEDO = mix(luce * vita, buio * vita, scura) * resta * forza;
	ALPHA = clamp(copre, 0.0, 1.0);
}

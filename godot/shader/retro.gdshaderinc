// Stile «retro» (prova PSX, retro.gd): i vertici scattano su una griglia grossa dello schermo, come sulle console di
// allora (niente frazioni di pixel: i poligoni tremolano quando la visuale si muove). `retro_griglia` è un parametro
// globale (project.godot → shader_globals): 0 = spento, altrimenti le righe della griglia. Ogni shader spaziale del
// gioco chiude il suo vertex() con RETRO_VERTICE: così lo stile si accende e si spegne senza toccare i materiali.
global uniform float retro_griglia;

vec4 retro_scatto(vec4 clip, vec2 schermo) {
	if (retro_griglia < 0.5 || clip.w <= 0.0) return clip;
	vec2 g = vec2(retro_griglia * schermo.x / schermo.y, retro_griglia) * 0.5;
	vec2 ndc = floor(clip.xy / clip.w * g + 0.5) / g;
	return vec4(ndc * clip.w, clip.z, clip.w);
}
#define RETRO_VERTICE POSITION = retro_scatto(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), VIEWPORT_SIZE);

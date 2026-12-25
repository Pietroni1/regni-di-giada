shader_type spatial;
// Un rintocco: la sfera che si allarga piega quello che le sta dietro, come l'aria sopra a un colpo di cannone.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear;
uniform float forza = 1.0;
uniform vec3 colore : source_color = vec3(1.0, 0.86, 0.55);
void fragment() {
	float f = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), cresta = pow(f, 5.0) * smoothstep(1.0, 0.90, f), riga = pow(0.5 + 0.5 * sin(f * 34.0), 3.0) * pow(f, 3.0);
	vec2 v = normalize(NORMAL.xy + 1e-4) * (cresta * 0.085 + riga * 0.018) * forza;
	vec3 c = textureLod(schermo, SCREEN_UV - v, 0.0).rgb;
	ALBEDO = c + colore * (cresta * 0.55 + riga * 0.05) * forza;
	ALPHA = clamp((cresta * 3.0 + riga) * forza * 1.6, 0.0, 1.0);
}

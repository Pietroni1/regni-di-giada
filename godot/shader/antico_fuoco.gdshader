shader_type spatial;
// Le lingue di candele, ciotole e bracieri nello stile antico: prende il posto di fuoco.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Sono le pose dipinte delle torce (texture/antico/fuoco.png: otto da
// 128 x 256 pixel, dieci al secondo), su un foglio che si gira verso chi guarda. Le fiamme fredde, che sommate erano lampadine bianche, sono fuochi fatui color palude; le viola, brace.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/lume_antico.gdshaderinc"

uniform vec3 colore : source_color = vec3(1.0, 0.45, 0.1);
uniform vec3 cuore : source_color = vec3(1.0, 0.9, 0.55);
uniform vec3 punta : source_color = vec3(0.7, 0.12, 0.02);
uniform float forza = 1.6;
uniform float velocita = 1.0;
instance uniform float fase = 0.0;
global uniform sampler2D pose_fuoco : source_color, filter_nearest_mipmap, repeat_disable;
global uniform float notte;

varying flat float posa;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, MODEL_MATRIX[1].xyz)), 0.0), MODEL_MATRIX[3]);
	posa = mod(floor(TIME * 10.0 * max(velocita, 0.6) + fract(fase * 0.37) * 8.0), 8.0);
}

void fragment() {
	vec2 u = clamp(UV, vec2(0.01, 0.005), vec2(0.99, 0.995));
	u.x = fract(fase * 1.37) < 0.5 ? u.x : 1.0 - u.x;          // due lingue vicine non sono la stessa
	vec4 c = textureGrad(pose_fuoco, vec2((u.x + posa) / 8.0, u.y), dFdx(UV) * vec2(0.125, 1.0), dFdy(UV) * vec2(0.125, 1.0));
	if (c.a < 0.5) discard;
	float l = max(c.r, max(c.g, c.b)) * 0.4 + c.g * 0.6;
	vec3 lume = lume_antico(colore);
	float suo = fredda(colore);          // quanto si allontana dal fuoco di sempre
	vec3 tinta = mix(lume * 1.25 * smoothstep(0.0, 0.5, l), mix(lume, vec3(0.80, 0.78, 0.52), 0.55), smoothstep(0.50, 1.0, l) * 0.75);
	ALBEDO = mix(c.rgb, tinta, suo) * mix(0.95, 1.35, notte);
}

shader_type spatial;
// Lingua di fuoco su un quadrato sempre rivolto alla visuale (attorno all'asse verticale): più lingue sfalsate fanno un
// falò. Additiva, senza luce dinamica. `fase` sfalsa il movimento di ogni quadrato; `spettro` 1 = fiamma fredda dei
// bracieri del rito (lingue più lunghe e lente).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(1.0, 0.45, 0.1);        // il corpo della fiamma
uniform vec3 cuore : source_color = vec3(1.0, 0.9, 0.55);         // la base, più chiara
uniform vec3 punta : source_color = vec3(0.7, 0.12, 0.02);        // le punte, più scure
uniform float forza = 1.6;
uniform float velocita = 1.0;
instance uniform float fase = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], MODEL_MATRIX[1], vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, MODEL_MATRIX[1].xyz)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = vec2(UV.x - 0.5, 1.0 - UV.y);          // q.y = 0 alla base, 1 in cima
	float t = TIME * velocita + fase * 7.0;
	float n1 = fbm(vec2(q.x * 3.0 + fase * 3.0, q.y * 2.4 - t * 1.7));
	float n2 = fbm(vec2(q.x * 8.0 - fase * 5.0, q.y * 5.5 - t * 2.9));
	// la lingua ondeggia di più in cima
	float x = q.x + (n1 - 0.5) * 0.34 * q.y + sin(q.y * 6.0 + t * 3.1) * 0.035 * q.y;
	float larg = 0.40 * pow(max(1.0 - q.y, 0.0), 0.7) * (0.7 + 0.6 * n2) + 0.015;
	float corpo = smoothstep(larg, larg * 0.2, abs(x));
	float alto = smoothstep(1.0, 0.3, q.y + (n1 - 0.5) * 0.7 + (n2 - 0.5) * 0.3);
	float v = corpo * alto * smoothstep(0.0, 0.05, q.y);
	float caldo = v * (1.0 - q.y * 0.75);
	vec3 c = mix(punta, colore, smoothstep(0.05, 0.45, caldo));
	c = mix(c, cuore, smoothstep(0.45, 0.95, caldo));
	ALBEDO = c * v * forza;
	ALPHA = clamp(v, 0.0, 1.0);
}

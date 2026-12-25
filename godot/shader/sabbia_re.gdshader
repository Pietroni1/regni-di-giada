shader_type spatial;
// La sabbia che cade dalla corona e dagli orli della veste del Re del Miraggio Rosso (capi.gd `_tenda`): un velo appeso all'orlo. La riga di sopra segue la gamba, quella di
// sotto scende sempre dritta nel mondo, comunque la gamba sia piegata. UV.x = metri lungo l'orlo, UV.y = 0 all'orlo e 1 in fondo.
render_mode world_vertex_coords, unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 sabbia : source_color = vec3(1.0, 0.74, 0.40);
uniform vec3 ombra : source_color = vec3(0.80, 0.40, 0.17);
instance uniform float lunga = 0.8;                                  // metri, nel mondo
global uniform float notte;

void vertex() {
	VERTEX.y -= UV.y * lunga;
	VERTEX.xz += vec2(0.16, 0.09) * UV.y * UV.y * lunga;                // il vento la porta un po' via
}

void fragment() {
	float x = UV.x * 2.8, y = UV.y * lunga, cade = TIME * 1.9 - 0.30 * y;                     // cadendo prende velocità
	float versa = smoothstep(0.42, 0.68, rum(vec2(x * 2.6, TIME * 0.17)) * 0.75 + rum(vec2(x * 9.0, TIME * 0.4 + 7.0)) * 0.25);      // non cade dappertutto: qui di più, là niente
	// il velo: chiarori che scendono, larghi e sfumati; e dentro i grani, tanti e piccoli, ognuno con la sua strada
	float velo = rum(vec2(x * 21.0 + 0.8 * rum(vec2(x * 5.0, y * 3.0)), (y - cade) * 2.6)) * 0.65 + rum(vec2(x * 52.0, (y - cade) * 6.0 + 5.0)) * 0.35, grani = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		vec2 g = vec2(x * (74.0 + 41.0 * f) + 13.0 * f, (y - cade * (1.0 + 0.22 * f)) * (40.0 + 22.0 * f)), casa = floor(g), d = fract(g) - 0.5 - 0.5 * (vec2(h21(casa), h21(casa + 9.0)) - 0.5);
		float passo = max(fwidth(g.x), 0.001);
		grani += step(0.50, h21(casa + 3.0 + f)) * smoothstep(0.24 + passo, 0.08, length(d * vec2(1.0, 0.70))) * 0.32 / (0.32 + passo);
	}
	float resta = pow(1.0 - UV.y, 0.7) * smoothstep(0.0, 0.05, UV.y);
	ALBEDO = mix(ombra, sabbia, 0.40 + 0.40 * velo + 0.35 * grani) * mix(1.0, 0.46, notte);
	ALPHA = clamp(versa * resta * (0.42 * smoothstep(0.30, 0.80, velo) + 0.95 * grani), 0.0, 0.92);
}

shader_type spatial;
// Il luccichio degli oggetti caduti, per le armi: un velo sopra la loro materia (`material_overlay`), una banda che passa ogni tanto e un filo di luce sull'orlo, nel colore della rarità.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 raro : source_color = vec4(0.9, 0.86, 0.78, 1.0);
uniform float spinta = 1.0;
global uniform float notte;
varying vec3 dove;
varying flat float suo;

void vertex() {
	vec3 q = NODE_POSITION_WORLD;
	dove = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - q;
	suo = fract((q.x + q.z) * 0.37);
}

void fragment() {
	float guarda = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float orlo = pow(1.0 - guarda, 3.0);
	float onda = fract(TIME / 3.6 + suo) * 3.6;
	float d = dot(dove, vec3(0.30, 0.90, 0.20));
	float banda = exp(-pow((d + 0.4 - onda * 1.6) * 7.0, 2.0));
	ALBEDO = raro.rgb * spinta * (banda * (0.30 + 0.70 * orlo) + orlo * 0.16) * mix(1.0, 0.55, notte);
}

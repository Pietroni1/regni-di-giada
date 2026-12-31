shader_type spatial;
// Due nastri di luce che salgono a spirale attorno a un punto e si spengono in cima (Effetti.spirale): la mesh è una striscia sola, la strada la calcola il
// vertice (UV.x = quanto è avanti, UV.y = lato, COLOR.r = quale dei due). La testa corre, la coda si assottiglia dietro.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
uniform vec4 colore : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float fase = 0.0;
uniform float raggio = 1.0;
uniform float altezza = 3.0;
uniform float giri = 2.5;
uniform float largo = 0.07;
varying float lato;
varying float vivo;

vec3 punto(float t, float k) {
	float a = 6.2831853 * (t * giri + k * 0.5);
	float r = raggio * (1.0 - 0.6 * t);
	return vec3(cos(a) * r, altezza * t, sin(a) * r);
}

void vertex() {
	lato = UV.y * 2.0 - 1.0;
	float k = step(0.5, COLOR.r);
	float testa = fase * 1.55;
	vec3 p = punto(UV.x, k);
	vec3 qui = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 lungo = (MODELVIEW_MATRIX * vec4(punto(UV.x + 0.01, k) - p, 0.0)).xyz;
	vivo = clamp((UV.x - testa + 0.55) / 0.55, 0.0, 1.0) * (1.0 - smoothstep(testa - 0.035, testa, UV.x));
	VERTEX = qui + normalize(cross(normalize(lungo), normalize(-qui)) + vec3(0.0, 0.0001, 0.0)) * lato * largo * (0.15 + 0.85 * vivo);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float c = clamp(1.0 - abs(lato), 0.0, 1.0);
	float alone = pow(c, 1.6) * vivo;
	float cuore = pow(c, 5.0) * vivo;
	ALBEDO = colore.rgb * alone * 1.1 + mix(colore.rgb, vec3(1.0), 0.6) * cuore * 1.3;
	ALPHA = clamp(alone * 0.6 + cuore * 0.4, 0.0, 1.0) * colore.a;
}

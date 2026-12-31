shader_type spatial;
// Quello che gli vola attorno. Una MultiMesh ferma: la strada di ognuno la fa lo shader. `tipo`: 0 foglie d'oro e petali che girano su sé stessi · 1 segni, i nomi che lasciano la terra ·
// 2 polvere accesa · 3 fogli di contratto che volteggiano (in esa_fogli.gdshader). INSTANCE_CUSTOM = quattro numeri a caso
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform int tipo = 0;
uniform vec3 colore : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 colore_b : source_color = vec3(1.0, 0.2, 0.1);
uniform float forza = 1.0;
uniform vec2 raggi = vec2(9.0, 5.0);                             // da che distanza parte e dove finisce
uniform vec2 alte = vec2(0.0, 20.0);
uniform float giri = 0.6;
uniform float vita = 9.0;                                        // secondi
uniform float grande = 0.25;
uniform float fermo = 0.0;                                       // 1 = il tempo si è fermato: restano dove sono
varying vec4 mio;
varying float eta;
varying float lampo;

void vertex() {
	mio = INSTANCE_CUSTOM;
	float tempo = mix(TIME, 40.0 + 0.10 * TIME, fermo), t = fract(tempo / vita * (0.75 + 0.5 * mio.w) + mio.x);
	eta = t;
	float a = mio.y * 6.2831853 + t * giri * 6.2831853, r = mix(raggi.x, raggi.y, smoothstep(0.0, 1.0, t)) * (0.55 + 0.75 * mio.z);
	vec3 c = vec3(sin(a) * r, mix(alte.x, alte.y, t) + 1.2 * sin(tempo * 0.7 + mio.w * 30.0), cos(a) * r);
	float g = grande * (0.55 + 0.9 * mio.w) * smoothstep(0.0, 0.10, t) * smoothstep(1.0, 0.82, t);
	vec3 su, lato;
	if (tipo == 0) {
		float f = tempo * (1.2 + 2.5 * mio.z) + mio.x * 60.0;
		vec3 n = normalize(vec3(sin(f), cos(f * 0.7), sin(f * 0.43 + 2.0)));
		lato = normalize(cross(n, vec3(0.31, 0.95, 0.12)));
		su = cross(lato, n);
		lampo = pow(abs(dot(n, normalize(vec3(0.3, 0.8, 0.5)))), 6.0);
	} else {
		lato = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[0].xyz, 0.0)).xyz;
		su = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[1].xyz, 0.0)).xyz;
		lampo = 0.5 + 0.5 * sin(tempo * 3.0 + mio.x * 70.0);
	}
	VERTEX = c + (lato * VERTEX.x + su * VERTEX.y) * g * 2.0;
}

void fragment() {
	vec2 uq = (floor(UV * 18.0) + 0.5) / 18.0, p = uq * 2.0 - 1.0;          // figurine da diciotto quadretti
	vec3 c = mix(colore, colore_b, step(0.62, mio.z));
	float f;
	if (tipo == 0) {
		float l = 0.62 * (1.0 - p.y * p.y) * (0.75 + 0.25 * p.y);
		f = step(abs(p.x), l) * (0.16 + 1.5 * lampo) * (0.7 + 0.3 * step(0.08, abs(p.x)));
	} else if (tipo == 1) {
		vec2 g = (uq - 0.5) * 1.5 + 0.5;
		float d = segno(g, floor(mio.x * 911.0));
		f = step(d, 0.0) * 1.2;
		f *= 0.55 + 0.6 * lampo;
	} else {
		float r = length(p);
		f = pow(smoothstep(1.0, 0.0, r), 3.0) * (0.5 + 0.9 * lampo);
	}
	ALBEDO = c * f * forza * smoothstep(0.15, 0.7, comparsa);
	ALPHA = 1.0;
}

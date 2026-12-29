shader_type spatial;
// La gonna di Nanashi: più di mille tavolette da tomba appese a file, un nome per ognuna. Sbattono fra loro, e ogni tanto un'onda di luce le legge dal basso in alto.
// INSTANCE_CUSTOM = (caso, a che altezza sta la fila 0…1, giro 0…1, quanto pende)
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.36, 0.27, 0.165);
uniform vec3 vecchio : source_color = vec3(0.115, 0.125, 0.105);
uniform vec3 acceso : source_color = vec3(0.42, 1.0, 0.52);
uniform float forza = 1.0;
uniform float mosso = 1.0;
varying vec4 mio;
varying vec3 suo;
varying vec3 mondo;

void vertex() {
	mio = INSTANCE_CUSTOM;
	suo = VERTEX;
	float f = TIME * 1.6 + mio.x * 6.2831, raffica = 0.5 + 0.5 * sin(TIME * 0.55 + mio.z * 6.2831 + mio.y * 4.0);
	float a = mosso * (0.05 * sin(f) + 0.10 * raffica * sin(f * 1.9 + mio.z * 40.0)), b = mosso * 0.07 * sin(f * 1.3 + 2.0) * (0.4 + raffica);
	VERTEX.z += -VERTEX.y * (sin(a) + 0.02);
	VERTEX.x += VERTEX.y * sin(b);
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	vec2 sq = (floor(suo.xy * 26.0) + 0.5) / 26.0;
	float fibra = rum(vec2(sq.x * 90.0 + mio.x * 50.0, sq.y * 5.0));
	vec3 c = mix(colore, vecchio, smoothstep(0.45, 0.95, mio.x)) * (0.70 + 0.45 * fibra) * mix(0.35, 1.0, smoothstep(0.0, 0.7, COLOR.r));
	c *= mix(0.62, 1.05, smoothstep(-1.0, -0.1, suo.y));
	float cordino = 1.0 - COLOR.g;
	c = mix(c, vec3(0.45, 0.06, 0.05), cordino);
	vec2 g = vec2(sq.x / 0.19 + 0.5, (-0.25 - sq.y) / 0.19);
	float nome = 0.0;
	float vicino = smoothstep(0.42, 0.16, max(length(dFdx(g)), length(dFdy(g))));                    // da lontano i segni diventano un chiarore
	if (g.y > 0.0 && g.y < 4.0) nome = smoothstep(0.05, -0.02, segno(fract(g) * vec2(1.0, 1.15), floor(g.y) + floor(mio.x * 397.0) * 5.0));
	nome = mix(0.20 * step(0.0, g.y) * step(g.y, 4.0) * step(0.1, g.x) * step(g.x, 0.9), nome, vicino) * (1.0 - cordino);
	// l'onda che legge: sale lungo la veste, un poco storta
	float legge = pow(0.5 + 0.5 * sin(TIME * 0.9 - mio.y * 7.0 + mio.z * 6.2831 + mio.x * 0.9), 9.0), sola = step(0.965, mio.x) * (0.5 + 0.5 * sin(TIME * 2.0 + mio.z * 90.0));
	c = mix(c, vec3(0.02, 0.03, 0.03), nome);
	ALBEDO = c;
	ALBEDO = pochi_toni(ALBEDO * (0.75 + 0.35 * h31(vec3(sq, mio.x) * 9.0)), vec3(sq, mio.x) * 9.0);
	ROUGHNESS = 1.0;
	float orlo = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	EMISSION = acceso * forza * (nome * (0.04 + 2.4 * legge + 1.6 * sola) + 0.025 * legge + 0.035 * orlo) + orlo_acceso(q);
}

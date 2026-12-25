shader_type spatial;
// I registri di Hao, srotolati: nastri di stecche legate che le girano attorno come anelli. UV.x = metri lungo il nastro, UV.y = 0…1 di traverso.
render_mode diffuse_burley, cull_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.60, 0.50, 0.32);
uniform vec3 acceso : source_color = vec3(0.25, 1.0, 0.80);
uniform float forza = 1.0;
uniform float largo = 2.0;
uniform float corre = 0.6;                                       // quanto in fretta scorrono le parole
varying vec3 mondo;

void vertex() {
	VERTEX.y += 0.55 * sin(UV.x * 0.22 + TIME * 0.8) + 0.22 * sin(UV.x * 0.61 - TIME * 1.3);
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	float st = UV.x / 0.42, i = floor(st), f = fract(st);
	if (f < 0.05 && abs(abs(UV.y - 0.5) - 0.30) > 0.022) discard;                    // fra una stecca e l'altra si vede attraverso, tranne dove passa la corda
	float corda = smoothstep(0.024, 0.016, abs(abs(UV.y - 0.5) - 0.30));
	vec3 c = colore * (0.62 + 0.5 * h21(vec2(i, 3.0))) * (0.75 + 0.35 * rum(vec2(f * 30.0 + i, UV.y * 9.0))) * (0.55 + 0.45 * smoothstep(0.05, 0.25, f) * smoothstep(1.0, 0.8, f));
	c = mix(c, vec3(0.42, 0.05, 0.04), corda);
	float righe = largo / 0.42;
	vec2 g = vec2(f * 1.15 - 0.10, UV.y * righe);
	float vicino = smoothstep(0.45, 0.16, max(length(dFdx(g)), length(dFdy(g))));
	float nome = step(0.06, UV.y) * step(UV.y, 0.94) * (1.0 - corda) * smoothstep(0.05, -0.02, segno(vec2(g.x, fract(g.y) * 1.15), floor(g.y) + i * 11.0));
	nome = mix(0.16 * step(0.06, UV.y) * step(UV.y, 0.94) * (1.0 - corda), nome, vicino);
	float onda = pow(0.5 + 0.5 * sin(UV.x * 0.30 - TIME * corre * 2.0), 5.0);
	ALBEDO = mix(c, vec3(0.02, 0.03, 0.03), nome);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	EMISSION = acceso * forza * (nome * (0.22 + 3.4 * onda) + 0.03 * onda) + orlo_acceso(q);
}

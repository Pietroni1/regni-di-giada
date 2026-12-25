shader_type spatial;
// I registri di Nanashi, srotolati: strisce di carta vecchia che le girano attorno, coi nomi in colonna e gli orli mangiati. UV.x = metri lungo il nastro, UV.y = 0…1 di traverso.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.40, 0.33, 0.215);
uniform vec3 acceso : source_color = vec3(0.42, 1.0, 0.52);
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
	vec2 m = vec2(UV.x, UV.y * largo), mq = (floor(m / quadro) + 0.5) * quadro;
	float orlo_ = 0.10 * rum(vec2(mq.x * 0.9, step(0.5, UV.y) * 9.0)) + 0.16 * smoothstep(0.62, 0.80, rum(vec2(mq.x * 0.27, 4.0 + step(0.5, UV.y)))), dal_bordo = min(mq.y, largo - mq.y);
	if (dal_bordo < orlo_) discard;                                                    // gli orli strappati
	float macchia = fbm(mq * 0.55), piega = smoothstep(0.10, 0.02, abs(fract(mq.x / 3.4) - 0.5) * 3.4 * 0.5 - 0.0);
	vec3 c = colore * (0.45 + 0.75 * macchia) * (0.86 + 0.22 * h21(mq * 3.1));
	c = mix(c, vec3(0.085, 0.045, 0.022), smoothstep(0.16, 0.02, dal_bordo - orlo_) * 0.8 + smoothstep(0.62, 0.74, macchia) * 0.55);     // bruciata sui bordi, macchiata
	vec2 g = vec2(mq.x / 0.55, (mq.y - 0.28) / 0.50);
	float vicino = smoothstep(0.50, 0.18, max(length(dFdx(m)), length(dFdy(m))) / 0.55), righe = floor((largo - 0.56) / 0.50);
	float nome = step(0.0, g.y) * step(g.y, righe) * step(segno(fract(g) * vec2(1.25, 1.2) - vec2(0.12, 0.08), floor(g.y) * 3.0 + floor(g.x) * 11.0), 0.0) * step(0.12, h21(vec2(floor(g.x), 5.0)));
	nome = mix(0.14 * step(0.0, g.y) * step(g.y, righe), nome, vicino);
	float onda = pow(0.5 + 0.5 * sin(UV.x * 0.30 - TIME * corre * 2.0), 6.0), cancella = step(0.80, h21(vec2(floor(g.x), 8.0))) * step(abs(fract(g.x) - 0.5), 0.06) * step(0.0, g.y) * step(g.y, righe);
	ALBEDO = pochi_toni(mix(mix(c, vec3(0.012, 0.010, 0.010), nome), vec3(0.30, 0.012, 0.010), cancella * 0.9), vec3(mq, 1.0));           // una riga rossa su chi ha già pagato
	ROUGHNESS = 1.0;
	EMISSION = acceso * forza * nome * (0.05 + 2.2 * onda) + orlo_acceso(q);
}

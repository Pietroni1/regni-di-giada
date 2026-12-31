shader_type spatial;
// Lo stomaco del drago: il lago di metallo fuso sotto la Forgia. Croste nere che galleggiano e si toccano, più fitte dove è freddo, aperte dove è vivo; si muovono piano, e il respiro
// le fa schiarire tutte insieme da un capo all'altro.
render_mode diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/forgia.gdshaderinc"

uniform vec3 origine = vec3(0.0);
uniform float forza = 1.0;

varying vec3 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 s = mondo.xz - origine.xz;
	float fiato = respiro(mondo), t = TIME;
	vec2 corrente = vec2(0.035, 0.075) * t;
	vec2 storta = vec2(rum(s * 0.16 + 0.02 * t), rum(s * 0.16 + 9.0 - 0.02 * t)) - 0.5;
	vec2 p = s + corrente + storta * 3.2;
	float vivo = smoothstep(0.34, 0.70, rum(s * 0.075 + storta * 0.7 + 0.008 * t) * 0.65 + rum(s * 0.21 - corrente * 0.4) * 0.35);      // dove il metallo è scoperto
	vec2 mossa = vec2(rum(p * 1.5 + 1.0), rum(p * 1.5 + 8.0)) - 0.5, mossa2 = vec2(rum(p * 4.3 + 3.0), rum(p * 4.3 + 12.0)) - 0.5;          // gli orli delle zattere sono mangiati: dritti parevano le macchie di una giraffa
	vec2 g = celle(p * 0.36 + 0.16 * storta + 0.17 * mossa + 0.05 * mossa2), m = celle(p * 0.95 + 5.0 + 0.50 * mossa + 0.16 * mossa2);
	float apre = mix(0.022, 0.34, vivo * vivo);
	float grandi = smoothstep(apre, apre + 0.07, g.x), piccole = smoothstep(apre * 0.55, apre * 0.55 + 0.09, m.x);
	float crosta = grandi * mix(1.0, piccole, 0.10 + 0.90 * vivo);
	float grana = fbm(p * 2.6), fine = rum(p * 9.0);
	// il metallo: vene più chiare che corrono nel verso della corrente
	float vene = fbm(vec2(p.x * 0.9 + storta.x * 3.0, p.y * 0.34) + 2.0), fili = rum(vec2(p.x * 3.1 + storta.y * 9.0, p.y * 0.55 + storta.x * 4.0));
	float caldo = 0.36 + 0.18 * vivo + 0.70 * (vene - 0.5) + 0.30 * (fili - 0.5) + 0.10 * fiato;
	// una pelle sottile che si forma e si strappa: dove c'è, il metallo è più rosso, e si increspa
	float pelle = smoothstep(0.42, 0.62, fbm(p * 0.62 + storta * 2.4 + 4.0)), grinza = 0.5 + 0.5 * sin((p.x * 0.45 + p.y) * 7.0 + 9.0 * vene + 5.0 * storta.x);
	caldo -= pelle * (0.13 + 0.10 * grinza);
	vec3 lava = rovente(caldo) * 1.10;
	// la crosta: nera, e all'orlo ancora rossa
	float orlo = smoothstep(apre + 0.24, apre + 0.02, g.x);
	// sopra è cenere: grigia nel mezzo delle zattere, a corde che si sono arricciate raffreddandosi
	float corde = 0.5 + 0.5 * sin((p.x * 0.8 + p.y * 0.6 + 2.2 * grana + 1.6 * g.y) * 11.0), dentro = smoothstep(apre + 0.05, apre + 0.42, g.x);
	vec3 c = mix(vec3(0.030, 0.025, 0.027), vec3(0.150, 0.130, 0.132), dentro * (0.35 + 0.65 * g.y)) * (0.50 + 0.75 * grana) * (0.82 + 0.26 * corde);
	vec3 brucia = rovente(0.30 + 0.12 * fiato) * (orlo * mix(0.12, 0.42, vivo) + 0.26 * smoothstep(0.62, 0.80, grana) * vivo);
	ALBEDO = mix(vec3(0.02, 0.01, 0.01), c, crosta);
	EMISSION = mix(lava, brucia + c * vec3(1.05, 0.80, 0.78), crosta) * forza * (0.82 + 0.26 * fiato);
	ROUGHNESS = mix(0.35, 0.72 - 0.25 * fine, crosta);
	SPECULAR = 0.5;
	NORMAL = rilievo(NORMAL, VERTEX, crosta * (0.10 + 0.07 * grana + 0.02 * fine + 0.018 * corde * dentro) + (1.0 - crosta) * pelle * grinza * 0.02, 1.0);
}

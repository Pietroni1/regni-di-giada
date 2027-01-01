shader_type spatial;
// Le cose appese alle creature antiche: strisce, catene, tavolette, ossicini, radici. Ognuna dondola attorno al suo chiodo, in ritardo su chi la porta, e sono tutte un disegno solo.
// UV.y = quanti metri sta sotto il chiodo (`lungo` = 1); per le strisce, che in fondo vanno a brandelli (`strappi`), da 0 a 1 lungo la striscia, e `lungo` è quanto è lunga. UV.x = da dove comincia
// il suo dondolio. Da che parte tirano lo dice chi le muove (lanterne.gd, `_dondola`). Materie e trame: creatura_antica.gdshaderinc.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shader/creatura_antica.gdshaderinc"
uniform float lungo = 1.0;
uniform float strappi = 0.0;
uniform float aria = 0.07;                     // quanto le muove l'aria da sola, di lato per ogni metro
instance uniform vec3 tira = vec3(0.0, -1.0, 0.0);      // dov'è il basso per loro, nello spazio della figura: in ritardo su quello vero
instance uniform float apre = 0.0;             // quanto si aprono in fuori quando chi le porta gira su sé stesso

void vertex() {
	qui = VERTEX;
	dritto = NORMAL;
	dati = COLOR;
	rete = UV;
	ha_rete = 0.0;
	float ph = (fase + UV.x) * 6.283;
	vec2 fuori = VERTEX.xz / max(length(VERTEX.xz), 0.05);
	vec2 v = tira.xz * (0.75 + 0.5 * fract(UV.x * 7.3)) + fuori * apre + aria * vec2(sin(TIME * 2.3 + ph), cos(TIME * 1.9 + ph * 1.7));
	VERTEX += (normalize(vec3(v.x, tira.y, v.y)) + vec3(0.0, 1.0, 0.0)) * UV.y * lungo;
}

void fragment() {
	vec3 a, s; float o, l;
	float orlo = 0.0;
	if (strappi > 0.0) {
		vec3 r = qui * fitto / 100.0;
		float lembo = 1.0 - strappi * 1.35 * max(0.62 * rum3(r * vec3(36.0, 7.0, 36.0) + 5.0) + 0.38 * rum3(r * vec3(90.0, 22.0, 90.0) + 11.0) - 0.18, 0.0);
		if (rete.y > lembo - 0.02 * strappi) discard;
		orlo = smoothstep(0.10, 0.0, lembo - rete.y);
	}
	dipinta(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), a, s, o, l);
	ALBEDO = a * mix(1.0, 0.35, orlo) * (FRONT_FACING || strappi <= 0.0 ? 1.0 : 0.6);
	EMISSION = s * (1.0 - orlo);
	ROUGHNESS = 0.92;
	SPECULAR = l * 0.5;
	AO = mix(0.45, 1.0, o);
	AO_LIGHT_AFFECT = 0.5;
}

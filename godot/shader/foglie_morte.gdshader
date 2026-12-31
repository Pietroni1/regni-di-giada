shader_type spatial;
// Le foglie morte che il vento fa girare nella Radura delle Canne Cantanti (radura_canne.gd): scendono in tondo, larghe e lente; quando la Madre è desta il giro si stringe e corre.
// Una mesh sola per tutte: ogni foglia sa da sé dov'è. INSTANCE_CUSTOM: da che parte comincia, quanto è lontana dal mezzo, a che punto è della caduta, com'è fatta.
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

uniform float giro = 0.0;           // quanta strada ha fatto il vento
uniform float cade = 0.0;           // quanta discesa
uniform float desta = 0.0;

varying vec3 tinta;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	tinta = COLOR.rgb;
	float q = fract(d.b + cade * (0.75 + 0.5 * fract(d.a * 5.7)));              // 0 in alto, 1 a terra
	float a = d.r * 6.2832 + giro * (1.35 - 0.6 * d.g) + sin(q * 9.0 + d.a * 40.0) * 0.10;
	float r = mix(4.5, 17.0, d.g) * mix(1.0, 0.80, desta) + sin(q * 13.0 + d.r * 30.0) * 0.7;
	float alta = mix(7.5, 0.06, pow(q, 0.85)) + sin(q * 17.0 + d.g * 20.0) * 0.28 * (1.0 - q);
	float ferma = smoothstep(0.90, 0.95, q);                                    // posata: smette di frullare, poi svanisce
	float g1 = (q * 21.0 + d.a * 60.0) * (1.0 - ferma), g2 = (q * 13.0 + d.r * 50.0) * (1.0 - ferma);
	vec3 v = VERTEX * (0.75 + 0.7 * fract(d.a * 3.1)) * smoothstep(0.0, 0.06, q) * smoothstep(1.0, 0.97, q);
	mat3 m = mat3(vec3(cos(g1), 0.0, -sin(g1)), vec3(0.0, 1.0, 0.0), vec3(sin(g1), 0.0, cos(g1))) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(g2), sin(g2)), vec3(0.0, -sin(g2), cos(g2)));
	VERTEX = vec3(sin(a) * r, alta, cos(a) * r) + m * v;
	NORMAL = m * vec3(0.0, 1.0, 0.0);
}

void fragment() {
	// una foglia di bambù: lunga e a punta, con la nervatura
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y * 2.0 - 1.0);
	float orlo = 0.95 * pow(max(1.0 - p.x * p.x, 0.0), 0.75) * (0.85 - 0.25 * p.x);
	if (abs(p.y) > orlo) discard;
	ALBEDO = tinta * (abs(p.y) < 0.14 ? 0.50 : (p.y > 0.0 ? 1.0 : 0.72)) * mix(0.62, 1.0, step(abs(p.y), orlo * 0.72));      // la nervatura, una metà in ombra, l'orlo secco
	ROUGHNESS = 1.0;
}

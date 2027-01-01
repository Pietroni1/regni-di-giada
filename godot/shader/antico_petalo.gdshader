shader_type spatial;
// Un petalo che cade (Luoghi._petali, Capi._petali_che_cadono): si gira su sé stesso mentre scende, ha la tacca in punta e l'orlo che secca, e prende la luce del posto. Prima erano ovali sempre di faccia e sempre accesi:
// di notte, coriandoli bianchi.
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled, shadows_disabled;

uniform vec3 tinta : source_color = vec3(1.0);
uniform float fermo = 0.0;          // 1 = è già a terra (ArenaLoto._foglie): sta dov'è, e la tinta è la sua

varying vec2 caso;

void vertex() {
	float n = float(INSTANCE_ID);
	caso = vec2(fract(n * 0.61803 + 0.11), fract(n * 0.75488 + 0.37));
	if (fermo < 0.5) {
		float a = TIME * (1.0 + 1.9 * caso.x) * (caso.y > 0.5 ? 1.0 : -1.0) + caso.x * 40.0, b = TIME * (0.5 + 1.1 * caso.y) + caso.y * 40.0;
		mat3 gira = mat3(vec3(cos(b), 0.0, -sin(b)), vec3(0.0, 1.0, 0.0), vec3(sin(b), 0.0, cos(b))) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(a), sin(a)), vec3(0.0, -sin(a), cos(a)));
		VERTEX = gira * VERTEX;
		NORMAL = gira * vec3(0.0, 0.0, 1.0);
	}
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;          // la punta in su (-1), l'attacco in giù
	float mezzo = 0.66 * sqrt(max(0.0, 1.0 - q.y * q.y)) * mix(1.0, 0.62, smoothstep(-0.2, 1.0, q.y)), fuori = abs(q.x) / max(mezzo, 0.001);
	if (fuori > 1.0 || (q.y < -0.60 && abs(q.x) < (-0.60 - q.y) * 0.62)) discard;
	vec3 c = tinta * COLOR.rgb * mix(0.55, 1.0, smoothstep(0.95, -0.35, q.y)) * (0.72 + 0.45 * caso.y);
	c *= abs(q.x) < 0.07 && q.y > -0.3 ? 0.70 : 1.0;
	ALBEDO = mix(c, c * vec3(0.62, 0.42, 0.30), smoothstep(0.62, 1.0, fuori) * (0.35 + 0.6 * caso.x));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {          // sottile: la luce lo passa
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (0.34 + 0.66 * abs(dot(NORMAL, LIGHT)));
}

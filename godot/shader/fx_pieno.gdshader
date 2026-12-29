shader_type spatial;
// Cose vere e piccole delle anime (anime.gd): foglie d'acero, piume, frecce, maglie di catena. Il colore è quello dei vertici (tools/effetti/anime.py), con un poco di luce sua, perché si
// legga anche al buio. `rotola` 1: per le particelle, che da sé non si girano: ognuna fa le capriole a modo suo mentre cade.
render_mode cull_disabled, shadows_disabled;
uniform float luce = 0.5;
uniform float metallo = 0.0;
uniform float rotola = 0.0;
uniform vec3 tinta : source_color = vec3(1.0);
varying vec3 col;

void vertex() {
	if (rotola > 0.5) {
		float a = INSTANCE_CUSTOM.x * 1.7 + INSTANCE_CUSTOM.y * (5.0 + 3.0 * sin(INSTANCE_CUSTOM.x * 5.0)), b = INSTANCE_CUSTOM.x * 3.1 + INSTANCE_CUSTOM.y * 4.0;
		mat3 g = mat3(vec3(1, 0, 0), vec3(0, cos(a), sin(a)), vec3(0, -sin(a), cos(a))) * mat3(vec3(cos(b), sin(b), 0), vec3(-sin(b), cos(b), 0), vec3(0, 0, 1));
		VERTEX = g * VERTEX;
		NORMAL = g * NORMAL;
	}
	col = pow(COLOR.rgb, vec3(2.2)) * tinta;          // i colori dei vertici sono scritti come si vedono
}

void fragment() {
	ALBEDO = col;
	EMISSION = col * luce;
	METALLIC = metallo;
	ROUGHNESS = mix(0.75, 0.35, metallo);
}

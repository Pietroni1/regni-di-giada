shader_type spatial;
// Gigli ragno e altri fiori dei prati (Tenebra.mesh_fiori, in MultiMesh): COLOR.rgb = il colore dei petali, COLOR.a = quanto fanno luce di giorno.
// UV.x = che cosa è (0 stelo e foglie, 0.5 stami, 1 petalo), UV.y = quanto si è verso la punta. Di notte si accendono dalla punta.
render_mode cull_disabled, diffuse_burley;
global uniform float notte;

varying vec4 tinta;
varying vec3 dove;

void vertex() {
	tinta = COLOR;
	dove = MODEL_MATRIX[3].xyz;
	float su = max(VERTEX.y, 0.0);
	float vento = sin(TIME * 1.5 + dove.x * 0.7 + dove.z * 0.5) * 0.10 + sin(TIME * 3.7 + VERTEX.x * 5.0 + dove.z) * 0.025;
	VERTEX.x += vento * su;
	VERTEX.z += vento * su * 0.6;
}

void fragment() {
	float petalo = step(0.75, UV.x), stame = step(0.25, UV.x) * (1.0 - petalo);
	vec3 verde = mix(vec3(0.05, 0.13, 0.06), vec3(0.16, 0.30, 0.11), UV.y);
	vec3 chiaro = mix(tinta.rgb, vec3(1.0), mix(0.50, 0.25, notte));
	vec3 fiore = mix(chiaro, tinta.rgb, smoothstep(0.0, 0.45, UV.y)) * mix(1.0, 0.82, smoothstep(0.55, 1.0, UV.y));
	vec3 col = mix(verde, fiore, petalo);
	col = mix(col, mix(chiaro, vec3(1.0, 0.86, 0.45), step(0.85, UV.y)), stame);
	ALBEDO = col;
	BACKLIGHT = col * 0.5;
	float acceso = (petalo * (0.16 + 0.62 * UV.y) + stame * (0.35 + 1.3 * step(0.85, UV.y))) * (0.85 + 0.15 * sin(TIME * 1.1 + dove.x * 2.0));
	EMISSION = tinta.rgb * tinta.rgb * acceso * mix(tinta.a * 0.3, 0.85, notte);          // (il quadrato: più colore e meno bianco)
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

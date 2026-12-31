shader_type spatial;
// La corda dei fili di lanterne (Edifici.filo_lanterne). Da vicino un filo teso davanti agli occhi diventa una fascia nera larga come lo schermo: entro due metri e mezzo dalla visuale svanisce.
render_mode diffuse_lambert, specular_disabled;
uniform vec3 colore : source_color = vec3(0.12, 0.08, 0.05);

void fragment() {
	float d = length(VERTEX), soglia = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (smoothstep(1.3, 2.6, d) <= soglia) discard;
	ALBEDO = colore;
	ROUGHNESS = 1.0;
}

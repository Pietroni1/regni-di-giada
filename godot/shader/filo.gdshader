shader_type spatial;
// La corda dei fili di lanterne (Edifici.filo_lanterne). Da vicino un filo teso davanti agli occhi diventa una fascia nera larga come lo schermo: entro due metri e mezzo dalla visuale svanisce.
render_mode diffuse_lambert, specular_disabled;
uniform vec3 colore : source_color = vec3(0.12, 0.08, 0.05);

varying vec3 pm;
#include "traspare.gdshaderinc"

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (tr_strappo(smoothstep(2.6, 1.3, length(VERTEX)), pm * 2.0)) discard;
	ALBEDO = colore;
	ROUGHNESS = 1.0;
}

shader_type spatial;
// La corda rossa dei lacci (incontri_confine.gd, `Caccia`): tre capi ritorti, con l'ombra fra l'uno e l'altro e i fili a quadretti. Tinta unita, da vicino era un tubo di plastica.
// Il tubo (Esattori._tubo) dice dove si è: u attorno, v lungo la corda; quanto è lunga in metri lo dice `lunga`, che cambia da una corda all'altra.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.74, 0.11, 0.075);
uniform float brace = 0.10;          // un filo di luce sua: la sera una corda rossa è nera
instance uniform float lunga = 1.5;

void fragment() {
	float giro = UV.x * 3.0 + UV.y * lunga * 11.0;
	float tondo = 1.0 - abs(fract(giro) - 0.5) * 2.0;                  // 0 fra un capo e l'altro, 1 sul dorso
	float filo = h21(vec2(floor(UV.y * lunga * 70.0), floor(giro * 3.0)));
	vec3 c = colore * (0.16 + 0.28 * floor(tondo * 3.99)) * (0.78 + 0.34 * filo);
	ALBEDO = c;
	EMISSION = c * brace;
	ROUGHNESS = 1.0;
}

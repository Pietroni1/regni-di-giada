shader_type spatial;
// I fili rossi di Omote, quelli del destino (e le catene di parole): un cilindro sottile fra due punti, coi battiti che gli corrono dentro verso chi è appeso.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.05, 0.04);
uniform float forza = 1.0;
varying vec3 mondo;
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (comparsa < 0.75) discard;
	float b = pow(0.5 + 0.5 * sin(mondo.y * 1.7 + TIME * 7.0 + mondo.x * 0.9), 12.0);
	ALBEDO = mix(colore, vec3(1.0, 0.75, 0.55), b * 0.7) * forza * (0.75 + 3.0 * b);
}

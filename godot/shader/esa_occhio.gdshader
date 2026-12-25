shader_type spatial;
// Gli occhi dei tre (e il batacchio di Kotoba): luce piena, con un'iride che si stringe e si allarga.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.5, 0.2);
uniform float forza = 1.0;
varying vec3 mondo;
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (apparso(mondo) < 0.0) discard;
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(colore * 0.55, vec3(1.0), pow(f, 5.0) * 0.55);
	ALBEDO = c * forza * (1.7 + 0.35 * sin(TIME * 2.7)) * mix(0.55, 1.0, f);
}

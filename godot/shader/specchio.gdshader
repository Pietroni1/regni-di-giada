shader_type spatial;
// Lo specchio del Lago del Cielo Capovolto: acqua bassa e ferma che riflette il cielo (i colori li passa lago.gd
// dall'aria del mondo), con le stelle di notte; guardando in giù si vede il fondo, a riva sfuma e fa un filo di schiuma.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

#include "fondale.gdshaderinc"

uniform vec3 alto : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 basso : source_color = vec3(1.0, 0.85, 0.76);
uniform vec3 fondo : source_color = vec3(0.04, 0.34, 0.46);
uniform float stelle = 0.0;
global uniform float notte;

varying vec3 pm;


void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	// quasi ferma: le stesse onde dei laghi, molto più basse e lente
	vec3 n = pelo_acqua(pm.xz, TIME * 0.6, 0.04, 1.0 - smoothstep(25.0, 90.0, length(VERTEX)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - pm);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	f = clamp(0.06 + 0.94 * f, 0.0, 1.0);
	vec3 r = reflect(-v, n);
	vec3 cielo = mix(basso, alto, smoothstep(-0.02, 0.2, r.y)) * 0.92;
	cielo += stelle_riflesse(r, TIME) * stelle * notte * 2.2;
	// quanta acqua c'è sotto: a riva e attorno alle isole sfuma, con un filo di schiuma
	float sotto = max(0.0, fondale(pm));
	float riva = smoothstep(0.0, 0.14, sotto);
	float schiuma = schiuma_riva(pm.xz, sotto * 1.8, TIME) * (1.0 - smoothstep(40.0, 130.0, length(VERTEX)));
	ALBEDO = mix(fondo, vec3(0.9, 0.96, 1.0), schiuma * 0.6) * (1.0 - f * 0.8);
	EMISSION = cielo * f * 0.85;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(0.6, 0.97, f) * riva + schiuma * 0.35, 0.0, 1.0);
}

shader_type spatial;
// Stile «retro» (prova PSX): sostituto dei materiali normali con texture (i corpi dei personaggi). Texture senza
// filtro, vertici a scatti e mappatura «affine»: la texture scivola sui poligoni come sulle console di allora
// (le coordinate si interpolano dritte sullo schermo invece che in prospettiva).
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/retro.gdshaderinc"

uniform vec4 colore : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform bool ha_tex = false;
uniform float ruvido = 0.9;
uniform float affine = 1.0;
varying vec3 uv_dritta;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	float w = mix(1.0, max(clip.w, 0.001), affine * step(0.5, retro_griglia));
	uv_dritta = vec3(UV * w, w);
	RETRO_VERTICE
}

void fragment() {
	vec4 c = colore;
	if (ha_tex) c *= texture(tex, uv_dritta.xy / uv_dritta.z);
	ALBEDO = c.rgb;
	ROUGHNESS = ruvido;
}

shader_type spatial;
// Le mura dello stile antico (ramo prova-stile-hexen; `Antico`, `sale_antiche.gd`): texture da 128 pixel ogni quattro metri, senza sfumature fra un pixel e l'altro, e una luce
// che si ferma sugli stessi pixel. Tutta una stanza è una mesh sola: quale texture tocca a ogni faccia lo dice UV2.x (lo strato di texture/antico/mura.png).
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"

uniform sampler2DArray mura : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform float da_se = 1.0;          // quanto è acceso ciò che fa luce da sé (l'alfa della texture)
uniform float fermo = 0.0;          // a uno: non si apre davanti a chi gioca (i pavimenti)
uniform float grande = 0.0;         // travi, archi, soffitti: entro questi metri dalla visuale svaniscono
uniform float gradini = 20.0;       // in quanti toni si ferma la luce

varying flat float strato;
varying vec3 mondo;

void vertex() {
	strato = UV2.x;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fermo < 0.5 && (UV2.y > 0.5 ? mi_copre_grande(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD, 9.0) : mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD))) discard;
	if (abs(strato - 16.0) < 0.5 && distance(UV, vec2(1.0)) > 0.985) discard;          // il loto è tondo
	// il centro del pixel della texture: è lì che si guarda quanta luce arriva
	vec2 t = UV * 128.0, manca = floor(t) + 0.5 - t, dx = dFdx(t), dy = dFdy(t);
	float det = dx.x * dy.y - dx.y * dy.x;
	vec3 qui = VERTEX;
	if (abs(det) > 1e-7) {
		vec2 s = vec2(dy.y * manca.x - dy.x * manca.y, dx.x * manca.y - dx.y * manca.x) / det;
		vec3 salto = dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y;
		qui += salto * min(1.0, 0.05 / max(length(salto), 1e-4));
	}
	LIGHT_VERTEX = qui;
	vec4 c = texture(mura, vec3(UV, strato));
	ALBEDO = c.rgb * COLOR.rgb;
	EMISSION = c.rgb * step(0.5, c.a) * da_se * COLOR.a;
	ROUGHNESS = 1.0;
}

void light() {
	// come nelle luci cotte di allora: chi è di taglio ne prende comunque la metà
	float a = dot(NORMAL, LIGHT);
	float l = a > 0.0 ? (0.42 + 0.58 * a) * ATTENUATION : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * gradini + 0.5) / gradini;
}

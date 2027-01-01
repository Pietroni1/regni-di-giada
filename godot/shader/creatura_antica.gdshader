shader_type spatial;
// Le creature scolpite nello stile antico: tutto sta in creatura_antica.gdshaderinc (materie, trame, come si scrive una ricetta).
// Chi si piega con le ossa porta in CUSTOM0 e CUSTOM1 dov'è a figura ferma (Mostri._da_ferma): sennò il disegno gli scorrerebbe addosso.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shader/creatura_antica.gdshaderinc"

void vertex() {
	bool ferma = dot(CUSTOM1.xyz, CUSTOM1.xyz) > 0.25;
	qui = ferma ? CUSTOM0.xyz : VERTEX;
	dritto = ferma ? CUSTOM1.xyz : NORMAL;
	dati = COLOR;
	rete = UV;
	ha_rete = step(0.0001, dot(UV, UV));
}

void fragment() {
	vec3 a, s; float o, l;
	dipinta(clamp(dot(NORMAL, VIEW), 0.0, 1.0), a, s, o, l);
	ALBEDO = a;
	EMISSION = s;
	METALLIC = 0.0;
	ROUGHNESS = mix(0.90, 0.55, clamp(l * 2.5, 0.0, 1.0));
	SPECULAR = l;
	AO = mix(0.45, 1.0, o);
	AO_LIGHT_AFFECT = 0.5;
}

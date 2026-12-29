shader_type spatial;
// Il fumo ai piedi dei tre: gusci a cono, uno dentro l'altro, con le volute che salgono. Per Nanashi è inchiostro nell'acqua, per Omote il fumo dell'incendio, per Kotoba le nuvole che lo tagliano a mezza vita.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec4 colore : source_color = vec4(0.01, 0.03, 0.035, 0.9);
uniform vec3 orlo : source_color = vec3(0.15, 0.8, 0.65);
uniform float forza = 1.0;
uniform float grana = 0.35;
uniform float sale = 0.6;
uniform float denso = 0.5;                                       // da che punto del rumore comincia
varying vec3 suo;

void vertex() {
	suo = VERTEX;
	float n = rum3(VERTEX * grana * 0.7 + vec3(0.0, -TIME * sale * 0.4, 0.0)) - 0.5;
	VERTEX += NORMAL * n * 1.2 / max(grana, 0.05) * 0.35;
}

void fragment() {
	vec3 q = a_quadri(suo) * grana + vec3(0.0, -TIME * sale * grana, 0.0);
	float n = fbm3(q + 1.4 * (rum3(q * 1.6 + 5.0) - 0.5)), k = smoothstep(denso, denso + 0.22, n + 0.10 * rum3(q * 6.0));
	float bordi = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.55, UV.y) * smoothstep(0.02, 0.55, abs(dot(NORMAL, VIEW)));
	k = floor(k * 5.0 + 0.5) / 5.0;
	float a = k * bordi * colore.a * smoothstep(0.05, 0.6, comparsa);
	float filo = smoothstep(0.0, 0.35, k) * smoothstep(0.85, 0.35, k);
	ALBEDO = colore.rgb + orlo * forza * filo * 0.55;
	ALPHA = a;
}

shader_type spatial;
// Ninfee e fiori di loto (lago.gd): il colore sta nei vertici, e quanto un punto è vicino al cuore del fiore nel loro alfa. Di notte il cuore fa luce.
render_mode cull_disabled, diffuse_burley;
uniform float luce_notte = 0.55;
global uniform float notte;

varying vec4 tinta;

void vertex() { tinta = COLOR; }

void fragment() {
	ALBEDO = tinta.rgb;
	BACKLIGHT = tinta.rgb * 0.45;
	EMISSION = tinta.rgb * (0.05 + 0.6 * tinta.a) * luce_notte * notte;
	ROUGHNESS = 0.5;
	SPECULAR = 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

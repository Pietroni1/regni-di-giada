shader_type spatial;
// Il telo sfocato dietro al volto (creazione del personaggio, da vicino): mostra il posto ridisegnato in piccolo da una
// seconda visuale (soglia_luogo.gd, _sfoca) e lo scioglie come un obiettivo da ritratto — le luci forti si aprono in dischi.
// La sfocatura del motore vuole la profondità dello schermo (nel container vale zero: sfocava anche il volto) e lascia un
// alone attorno alla figura; così no, e lo sfondo costa un sedicesimo dei punti.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
uniform sampler2D sfondo : filter_linear, repeat_disable, hint_default_black;
uniform float raggio = 0.0;            // in altezze di schermo
uniform float quanto = 0.0;            // 0-1: prende il posto dello sfondo nitido (a puntini: resta un oggetto pieno, quindi copre)

void fragment() {
	float grana = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (grana >= quanto * 1.01) { discard; }
	vec2 forma = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * raggio;
	vec3 c = vec3(0.0);
	float somma = 0.0;
	for (int i = 0; i < 30; i++) {
		float f = float(i) + 0.5;
		float a = f * 2.39996323 + grana * 0.45;
		vec3 t = texture(sfondo, SCREEN_UV + vec2(cos(a), sin(a)) * sqrt(f / 30.0) * forma).rgb;
		float peso = 1.0 + 2.2 * smoothstep(0.75, 1.9, max(t.r, max(t.g, t.b)));
		c += t * peso;
		somma += peso;
	}
	ALBEDO = c / somma;
}

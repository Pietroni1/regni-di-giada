shader_type spatial;
// L'eclissi dietro la testa dell'Ombra (elmi.gd): un sole che non si vede più. In mezzo un buco vero, da cui si vede la testa; attorno un filo che brucia, rotto, e lingue di fuoco tirate col pennello,
// lunghe e corte, con la punta nera. `piena` (+15): le lingue si allungano e sull'orlo corre l'ultima goccia di sole. (Era un alone sfumato: un'aureola al neon.)
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"

instance uniform vec4 colore : source_color = vec4(0.8, 0.3, 0.95, 1.0);
instance uniform vec4 stato = vec4(0.0);
instance uniform float buco = 0.4;                          // il raggio del buco, in metà del lato
instance uniform float piena = 0.0;

// un giro di `quante` lingue attorno al buco: quanto c'è e quanto scotta
vec2 lingue(float giro, float fuori, float quante, float s, float t) {
	float u = giro * quante + s, i = mod(floor(u), quante), alta = (0.34 + 0.62 * pn_h(i + s * 7.0) * pn_h(i * 1.7 + s)) * mix(0.74, 1.0, piena) * (1.0 + 0.35 * stato.y) * (0.86 + 0.14 * sin(t * 1.3 + i * 2.4));
	float calore, c = pn_fiamma(vec2((fract(u) - 0.5) * 1.75, max(fuori, 0.0) / alta + 0.10), i * 0.37 + s, t * 0.55, 0.0, calore);
	return vec2(c, calore);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q), t = stato.x, giro = atan(q.x, -q.y) / 6.28318 + 0.5, fuori = (r - buco) / (1.0 - buco);
	if (r < buco * 0.95 || r > 1.0) discard;
	vec2 a = lingue(giro, fuori, 15.0, 0.0, t), b = lingue(giro, fuori * 1.25, 26.0, 0.5, t + 3.0);
	float passo = fwidth(r), copre = max(a.x, b.x), calore = a.x > 0.5 ? max(a.y, b.x * b.y * 0.8) : b.y;
	float rotto = smoothstep(0.16, 0.30, pn_giro(vec2(giro * 22.0, t * 0.35), 22.0)), anello = smoothstep(0.022 + passo, 0.022, abs(r - buco * 1.02)) * rotto;          // il filo di sole attorno al disco nero
	calore = max(calore, anello * (0.66 + 0.24 * stato.y)); copre = max(copre, anello);
	if (piena > 0.5) {
		float g = t * 0.35, goccia = smoothstep(0.060, 0.045, length(q - vec2(sin(g), cos(g)) * buco * 1.02));
		calore = max(calore, goccia); copre = max(copre, goccia);
	}
	copre = step(0.5, copre);
	ALBEDO = pn_brace(colore.rgb, clamp(calore, 0.0, 1.0)) * copre * 0.95;
	ALPHA = copre * 0.95;
}

shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never;
#include "comune.gdshaderinc"
// La luna del Risveglio del Mietitore (tecniche_morte.gd): una luna vecchia di sangue secco, coi mari neri e i crateri, rischiarata da sopra, e tre lingue di nebbia che le
// passano davanti come nelle stampe. Sta sempre voltata verso chi guarda: `q.xy` è il disco. (Era un disco rosa tutto uguale.)
uniform float c_e = 1.0;             // 0 non c'è, 1 c'è tutta
varying vec3 q;

void vertex() { q = normalize(VERTEX); }

void fragment() {
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (rum3(q * 11.0) > c_e * 1.1) { discard; }
	vec2 d = q.xy;
	float mari = smoothstep(0.44, 0.52, fbm(d * 1.9 + 3.4)), mano = rum(vec2(d.x * 5.0 + d.y * 3.0, d.y * 26.0)) * 0.6 + rum(d * 15.0) * 0.4;
	vec2 bu = celle(d * 3.1 + 7.0), pi = celle(d * 6.5 + 2.0);
	float cratere = step(0.62, bu.y), piccolo = step(0.55, pi.y);
	float orlo = smoothstep(0.10, 0.17, bu.x) * smoothstep(0.30, 0.20, bu.x) * cratere + smoothstep(0.12, 0.20, pi.x) * smoothstep(0.34, 0.24, pi.x) * piccolo * 0.6;
	float fondo = smoothstep(0.24, 0.34, bu.x) * cratere * 0.55 + smoothstep(0.30, 0.40, pi.x) * piccolo * 0.30;
	float luce = clamp(0.50 + 0.52 * d.y - 0.20 * d.x, 0.0, 1.0);                       // da sopra: sotto è già notte
	float t = luce * (0.34 + 0.66 * mari) * (0.66 + 0.55 * mano) * (1.0 - fondo) + orlo * 0.20 * luce;
	t = floor(clamp(t, 0.0, 1.0) * 8.0 + 0.5) / 8.0;
	vec3 c = mix(vec3(0.014, 0.0025, 0.004), vec3(0.440, 0.034, 0.016), t);
	c = mix(c, vec3(0.62, 0.135, 0.045), smoothstep(0.62, 0.95, t) * 0.55);
	c += vec3(0.46, 0.070, 0.020) * smoothstep(0.34, 0.12, nv) * smoothstep(-0.25, 0.55, d.y) * (0.35 + 0.65 * mano);          // l'orlo, acceso solo in alto
	float cola = smoothstep(0.60, 0.72, rum(vec2(d.x * 11.0, d.y * 1.3 + TIME * 0.16))) * smoothstep(0.05, -0.55, d.y);
	c = mix(c, vec3(0.120, 0.006, 0.006), cola * 0.75);
	// la nebbia: tre lingue orizzontali, piatte sotto e sfrangiate sopra, che scorrono piano una contro l'altra
	float banda = (d.y + 0.52) * 3.2, quale = floor(banda), v = fract(banda);
	float lunga = rum(vec2(d.x * 1.5 + TIME * (0.10 - 0.07 * quale) + quale * 9.0, quale * 5.0));
	float velo = smoothstep(0.03, 0.10, v) * step(v, 0.10 + smoothstep(0.40, 0.85, lunga) * 0.55 * (0.70 + 0.5 * mano)) * step(0.40, lunga) * step(0.0, quale) * step(quale, 2.0);
	c = mix(c, vec3(0.022, 0.012, 0.014), velo * 0.88);
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 0.10, nv);
}

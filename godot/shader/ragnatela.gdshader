shader_type spatial;
// Ragnatela d'angolo (arredi_prova.gd): un quarto di tela disegnato su un quadrato, con l'angolo in UV (0,0).
// Raggi dall'angolo, fili a festone fra un raggio e l'altro, orlo strappato; pochissimo colore, si vede dove passa la luce.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform vec3 colore : source_color = vec3(0.62, 0.66, 0.78);
uniform float forza = 0.5;

float h1(float x) { return fract(sin(x * 91.7) * 43758.5453); }

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = atan(p.y, p.x) / 1.5708;                      // 0..1 nel quarto
	float n = 7.0;
	float ia = floor(a * n);
	float fa = fract(a * n);
	// raggi: distanza dal raggio più vicino, in unità di superficie
	float dr = min(fa, 1.0 - fa) / n * 1.5708 * r;
	float raggi = smoothstep(0.006, 0.0015, dr);
	// festoni: fra due raggi il filo cade verso l'angolo
	float sacca = 0.055 * sin(fa * 3.1416) * (0.7 + 0.6 * h1(ia));
	float rr = (r + sacca * r) * 9.0 + h1(ia) * 0.35;
	float df = abs(fract(rr) - 0.5) / 9.0;
	float fili = smoothstep(0.0055, 0.001, df) * step(0.12, r);
	// orlo strappato e qualche buco
	float lungo = 0.78 + 0.2 * h1(ia + 3.0);
	float dentro = smoothstep(lungo, lungo - 0.05, r);
	float buco = step(0.82, h1(ia * 3.1 + floor(rr)));
	float tela = max(raggi, fili * (1.0 - buco)) * dentro;
	// un velo appena visibile fra i fili vicino all'angolo
	float velo = 0.1 * smoothstep(0.55, 0.0, r) * dentro;
	ALBEDO = colore;
	ALPHA = clamp(tela * forza + velo * forza, 0.0, 1.0);
}

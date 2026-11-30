shader_type spatial;
// Cielo dello stile «notte incantata»: una cupola che segue la visuale. Stelle su due piani che tremolano, nubi sottili
// rischiarate dall'astro, un astro grande (luna con i suoi mari e l'alone colorato, oppure un'eclissi con l'anello di
// fuoco), una galassia a spirale, un'aurora a cortine di tutti i colori e, se si vuole, guglie nere all'orizzonte.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
#include "res://shader/retro.gdshaderinc"
#include "res://shader/comune.gdshaderinc"

uniform vec3 alto : source_color = vec3(0.01, 0.02, 0.10);
uniform vec3 basso : source_color = vec3(0.08, 0.14, 0.45);
uniform vec3 nubi : source_color = vec3(0.16, 0.14, 0.45);
uniform vec3 astro : source_color = vec3(0.8, 0.88, 1.0);
uniform vec3 astro_dir = vec3(0.5, 0.42, 0.6);
uniform float tipo = 1.0;                  // 0 eclissi, 1 luna
uniform float grande = 0.2;                // raggio apparente dell'astro (radianti)
uniform float stelle = 1.0;
uniform float aurora = 0.0;
uniform float galassia = 0.0;
uniform float guglie_forza = 1.0;
varying vec3 dir;

void vertex() { dir = VERTEX;  RETRO_VERTICE }

float guglie(float az, float fitte, float seme) {
	float n = az * fitte;
	float id = floor(n);
	float f = fract(n) - 0.5;
	float chi = h21(vec2(id, seme));
	float torre = step(0.72, chi) * max(0.0, 1.0 - abs(f) * (5.0 + 6.0 * h21(vec2(id, seme + 3.0)))) * (0.4 + 0.6 * chi * chi);
	float merli = step(0.5, fract(n * 6.0)) * 0.012 * step(abs(f), 0.14) * step(0.72, chi);
	return 0.012 + 0.02 * rum(vec2(n * 1.7, seme)) + torre * 0.13 + merli;
}

float strato_stelle(vec3 d, float fitte, float soglia) {
	vec2 g = d.xz / (abs(d.y) + 0.35) * fitte;
	vec2 id = floor(g);
	float chi = h21(id);
	vec2 dove = vec2(h21(id + 7.0), h21(id + 13.0)) * 0.6 + 0.2;
	float luce = smoothstep(0.16 + 0.2 * chi, 0.0, length(fract(g) - dove));
	return step(soglia, chi) * luce * (0.55 + 0.45 * sin(TIME * (1.5 + chi * 4.0) + chi * 60.0));
}

void fragment() {
	vec3 d = normalize(dir);
	float y = d.y;
	float az = atan(d.z, d.x);
	vec3 col = mix(basso, alto, pow(smoothstep(-0.05, 0.75, y), 0.7));
	vec3 a = normalize(astro_dir);
	float ang = acos(clamp(dot(d, a), -1.0, 1.0));
	// stelle
	float st = strato_stelle(d, 55.0, 0.86) + strato_stelle(d, 120.0, 0.9) * 0.6;
	col += vec3(0.85, 0.9, 1.0) * st * stelle * smoothstep(0.02, 0.3, y);
	// galassia a spirale, alta nel cielo dalla parte opposta all'astro
	if (galassia > 0.01) {
		vec3 gc = normalize(vec3(-a.x * 0.7, 0.75, -a.z * 0.7));
		vec3 g1 = normalize(cross(gc, vec3(0.0, 1.0, 0.0)));
		vec3 g2 = cross(gc, g1);
		vec2 gp = vec2(dot(d, g1), dot(d, g2));
		float gr = length(gp);
		float ga = atan(gp.y, gp.x);
		float braccia = 0.5 + 0.5 * cos(ga * 2.0 - log(gr * 9.0 + 0.2) * 4.2 + TIME * 0.015);
		float polvere = fbm(gp * 7.0 + 3.0);
		float gi = exp(-gr * 3.4) * (0.2 + 0.8 * pow(braccia, 1.6)) * (0.5 + polvere) * step(0.0, dot(d, gc));
		col += (nubi * 2.6 + vec3(0.25, 0.3, 0.6)) * gi * galassia;
		col += vec3(1.0, 0.95, 1.0) * exp(-gr * 26.0) * galassia * step(0.0, dot(d, gc));
	}
	// aurora: cortine verticali che ondeggiano, di tutti i colori
	if (aurora > 0.01) {
		float onda = fbm(vec2(az * 1.4 + TIME * 0.02, 1.7)) * 2.0 - 1.0;
		float quota = y - 0.2 - onda * 0.13;
		float cortina = smoothstep(-0.12, 0.05, quota) * smoothstep(0.75, 0.1, quota);
		float fili = 0.45 + 0.55 * rum(vec2(az * 26.0 + onda * 3.0, TIME * 0.12));
		float fasce = 0.35 + 0.65 * smoothstep(0.3, 0.75, fbm(vec2(az * 2.6 - TIME * 0.03, 4.0)));
		vec3 tono = 0.5 + 0.5 * cos(6.2832 * (az * 0.32 + quota * 0.9 + vec3(0.0, 0.33, 0.67)));
		tono = mix(tono * tono, vec3(0.1, 0.9, 0.5), 0.25);
		col = mix(col, tono, clamp(cortina * fili * fasce * aurora * 0.85, 0.0, 0.9));
	}
	// nubi sottili, rischiarate vicino all'astro
	vec2 uv = d.xz / (max(y, 0.0) + 0.25);
	float n = fbm(uv * vec2(0.9, 2.2) + vec2(TIME * 0.01, 0.0));
	float c = smoothstep(0.52, 0.82, n) * smoothstep(0.0, 0.25, y);
	col = mix(col, nubi * (0.7 + 1.4 * exp(-ang * 2.2)), c * 0.6);
	// l'astro
	vec3 t1 = normalize(cross(a, vec3(0.0, 1.0, 0.0)));
	vec3 t2 = cross(a, t1);
	vec2 sul = vec2(dot(d, t1), dot(d, t2));
	vec2 giro = normalize(sul + 1e-5);
	float R = grande;
	if (tipo < 0.5) {
		float raggi = 0.7 + 0.6 * rum(giro * 3.0 + TIME * 0.06) + 0.3 * rum(giro * 12.0 - TIME * 0.15);
		float corona = exp(-max(ang - R, 0.0) * 7.5 / raggi);
		col = mix(col, astro * 1.5 + vec3(0.4, 0.25, 0.3) * corona, clamp(corona * 1.25, 0.0, 1.0));
		float orlo = R * (0.97 + 0.05 * rum(giro * 7.0 + 4.0));
		col = mix(col, vec3(0.02, 0.0, 0.03), smoothstep(orlo, orlo * 0.94, ang));
		col += astro * smoothstep(R * 0.16, 0.0, abs(ang - R * 1.02)) * 0.9;
	} else {
		col += astro * (exp(-max(ang - R, 0.0) * 6.5) * 0.5 + exp(-max(ang - R, 0.0) * 24.0) * 0.45);
		vec2 lp = sul / R;
		float mari = fbm(lp * 2.2 + 5.0);
		float crateri = smoothstep(0.62, 0.8, fbm(lp * 6.0 + 11.0)) * 0.22;
		vec3 luna = astro * (0.42 + 0.5 * smoothstep(0.3, 0.72, mari) - crateri) * (0.6 + 0.4 * sqrt(max(0.0, 1.0 - dot(lp, lp))));
		col = mix(col, luna, smoothstep(R, R * 0.97, ang));
	}
	// guglie nere all'orizzonte
	if (guglie_forza > 0.01) {
		float g2 = guglie(az, 34.0, 7.0) * 0.7 * guglie_forza;
		col = mix(col, mix(basso, vec3(0.0), 0.8), step(y, g2));
		float g1 = guglie(az + 0.37, 21.0, 2.0) * guglie_forza;
		col = mix(col, vec3(0.006, 0.006, 0.02), step(y, g1));
	}
	ALBEDO = col;
}

shader_type spatial;
// La Luna Prigioniera (anime.gd; la forma, coi crateri scavati: tools/effetti/anime.py). `piena`: quanto se ne vede illuminata, 0,25 la falce, 1 tutta; la luce le viene sempre di lato a chi
// guarda, così la falce si legge da ovunque. `batte` 0-1: il lampo di quando la sua luce cade.
render_mode unshaded, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.86, 0.90, 1.0);
uniform vec3 caldo : source_color = vec3(1.0, 0.95, 0.80);
uniform vec3 buio : source_color = vec3(0.10, 0.13, 0.34);
uniform float piena = 1.0;
uniform float batte = 0.0;
uniform float fase = 0.0;
uniform float forza = 1.0;
varying vec3 pm;

void vertex() { pm = VERTEX; }

void fragment() {
	float k = rum3(pm * 5.0) * 0.7 + rum3(pm * 13.0) * 0.3, muore = fase * 1.1;
	if (k < muore) discard;
	vec3 N = normalize(NORMAL), V = normalize(VIEW);
	float a = mix(2.45, 0.35, piena);
	float luce = smoothstep(-0.05, 0.30, dot(N, normalize(vec3(-sin(a), 0.30 * sin(a), cos(a)))));
	float orlo = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 2.4);
	float pelle = pow(COLOR.r, 1.6) * (0.80 + 0.20 * fbm3(pm * 7.0));
	// i crateri li disegna la luce radente: si legge la normale anche dove la luna è piena
	float rilievo_ = 0.62 + 0.38 * dot(N, normalize(vec3(-0.65, 0.55, 0.52)));
	vec3 c = mix(buio * (0.55 + 0.6 * pelle), mix(colore, caldo, 0.55 - 0.45 * COLOR.b) * pelle * rilievo_ * (0.86 + 0.42 * batte), luce);
	c += colore * orlo * (0.22 + 0.40 * batte) + caldo * batte * 0.07;
	c += colore * 1.8 * (1.0 - smoothstep(muore, muore + 0.12, k)) * step(0.001, fase);
	ALBEDO = c * forza;
}

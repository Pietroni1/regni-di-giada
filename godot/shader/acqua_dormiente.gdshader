shader_type spatial;
// L'acqua che non smette di colare dagli orli del Dormiente del Lago (capi.gd `_tenda`, come la sabbia del Re del Miraggio): fili tesi, uno ogni palmo, che cadendo si
// assottigliano, si spezzano in gocce e corrono sempre più in fretta. La riga di sopra segue l'orlo, quella di sotto scende dritta nel mondo comunque lui sia piegato.
// UV.x = metri lungo l'orlo, UV.y = 0 all'orlo e 1 in fondo.
render_mode world_vertex_coords, unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 acqua : source_color = vec3(0.60, 0.86, 0.96);
uniform vec3 fonda : source_color = vec3(0.20, 0.52, 0.62);
instance uniform float lunga = 2.0;                                  // metri, nel mondo
instance uniform float portata = 1.0;                                // quanta ne scende
global uniform float notte;

void vertex() {
	VERTEX.y -= UV.y * lunga;
}

void fragment() {
	float x = UV.x * 2.35, y = UV.y * lunga + 0.02, passo = max(fwidth(x), 0.0005), cade = 0.4518 * sqrt(y);       // da quanto sta cadendo l'acqua che si vede qui, in secondi
	float a = 0.0, vivo = 0.0;
	for (int i = 0; i < 3; i++) {
		float f = float(i), fitti = 4.6 + 4.3 * f, k = floor(x * fitti + 3.7 * f), chi = h21(vec2(k, 11.0 + f));
		float quanta = portata * smoothstep(0.40, 0.72, 0.55 * chi + 0.45 * rum(vec2(k * 7.3 + 31.0 * f, (TIME - cade) * 0.55)) + (i == 0 ? 0.12 : 0.0));      // la portata cambia, e il cambiamento scende con lei
		float d = (fract(x * fitti + 3.7 * f) - 0.5 - 0.5 * (h21(vec2(k, 3.0 + f)) - 0.5)) / fitti;
		d += (0.010 + 0.008 * y) * sin((TIME - cade) * (5.0 + 3.0 * chi) + chi * 40.0) * smoothstep(0.0, 0.8, y);                                                   // il filo ondeggia
		float largo = (0.019 - 0.004 * f) / (1.0 + 1.5 * sqrt(y)) * (0.35 + 0.65 * quanta);
		// da un certo punto in giù restano gocce: partono a intervalli uguali e cadendo si allontanano
		float ogni = 11.0 + 9.0 * chi, g = fract((TIME - cade) * ogni + chi * 7.0) - 0.5, mezza = abs(g) * 4.4 * sqrt(y) / ogni;
		float goccia = smoothstep(0.055 + 0.02 * chi + passo, 0.012, mezza), spezza = smoothstep(0.25, 0.95, y / (0.25 + 1.3 * quanta));
		float vista = max(largo, passo * 0.8);
		float filo = smoothstep(vista, vista * 0.25, abs(d)) * largo / vista * step(0.02, quanta) * mix(1.0, goccia, spezza);
		a = max(a, filo);
		vivo += filo * smoothstep(0.0, 0.5, 0.5 + d / max(vista, 0.0005)) * (0.6 + 0.4 * sin((TIME - cade) * 23.0 + chi * 9.0));                                      // il lustro, da una parte sola
	}
	float velo = portata * smoothstep(0.30, 0.02, UV.y) * smoothstep(0.50, 0.72, rum(vec2(x * 7.0, (TIME - cade) * 1.7))) * 0.30;                                     // sull'orlo è ancora un velo
	ALBEDO = mix(fonda, mix(acqua, vec3(1.0), clamp(vivo, 0.0, 1.0) * 0.8), clamp(0.35 + a, 0.0, 1.0)) * mix(1.0, 0.52, notte);
	ALPHA = clamp(max(a * 0.92, velo) * pow(1.0 - UV.y, 0.45) * smoothstep(0.0, 0.012, UV.y), 0.0, 0.92);
}

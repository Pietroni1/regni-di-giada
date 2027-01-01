shader_type spatial;
// Oggetto evocato dalle tecniche (spade, lance, artigli, ali giganti): ferro vecchio tinto della Via, scuro nelle pieghe e dipinto a tratti, con lo spigolo e le crepe
// ancora roventi. `fase` va da 0 a 1 nella vita dell'effetto: nasce in un attimo, resta, poi si sbriciola a partire da un rumore (il bordo dei buchi arde).
// (Era un velo di luce col contorno chiaro: di giorno, plastica arancione e celeste.)
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 colore2 : source_color = vec4(1.0);
uniform float fase = 0.0;
uniform float pieno = 0.35;      // quanto copre il corpo (il contorno copre sempre)
uniform float forza = 1.6;       // quanto sono roventi spigoli e crepe
uniform float grana = 5.0;       // scala del rumore, in unità del modello
uniform float entra = 0.1;
uniform float esce = 0.62;
uniform float ferro = 0.0;       // 1: è una lama (spade, pugnali, lance: Tecniche.scolpita): ferro vecchio e ruggine, la tinta solo dove scotta
uniform float scolpito = 0.0;    // 1: i colori dei vertici dicono pieghe (R), gemme (1 - G) e dove la forma si perde (A): tools/effetti/scolpisci.py
global uniform float notte;
varying vec3 pm;
varying vec4 cv;

float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rum(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	pm = VERTEX;
	cv = COLOR;
}

void fragment() {
	vec3 nn = normalize(NORMAL);
	float f = 1.0 - clamp(abs(dot(nn, normalize(VIEW))), 0.0, 1.0);
	float n = rum(pm * grana) * 0.65 + rum(pm * grana * 2.3 + 7.0) * 0.35;
	// le crepe: fili sottili dove il rumore passa per la metà, e non dappertutto
	float filo = rum(pm * grana * vec3(0.95, 0.38, 0.95) + vec3(0.0, -TIME * 0.5, 0.0));
	float crepa = (1.0 - smoothstep(0.0, 0.040, abs(filo - 0.5))) * smoothstep(0.42, 0.60, n);
	float nasce = smoothstep(0.0, entra, fase);
	float muore = smoothstep(esce, 1.0, fase) * 1.08;
	float resta = step(muore, n + 0.04);
	float arde = (1.0 - smoothstep(0.0, 0.10, n + 0.04 - muore)) * step(0.001, muore);
	// i tratti del pennello corrono lungo la lama (y), ognuno del suo tono
	float tratto = rum(pm * grana * vec3(7.0, 1.3, 7.0) + 3.0);
	float su = 0.5 + 0.5 * dot(nn, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float piega = mix(0.62, cv.r, scolpito), gemma = (1.0 - cv.g) * scolpito;
	float lume = mix(0.30, 1.0, smoothstep(0.12, 0.95, piega)) * (0.35 + 0.65 * su) * (0.50 + 0.85 * tratto);
	// lo spigolo vero: dove in poco spazio la superficie gira di colpo (il taglio, il dorso, l'orlo della guardia); nelle forme tonde è il contorno
	float gira = length(fwidth(nn)) / max(length(fwidth(pm)), 0.0001);
	float spigolo = mix(smoothstep(0.58, 0.86, f + (tratto - 0.5) * 0.30), max(smoothstep(34.0, 90.0, gira) * 0.9, smoothstep(0.86, 0.97, f)) * (0.55 + 0.60 * tratto), ferro);
	float nata = 1.0 - smoothstep(0.0, 0.16, fase);          // appena nata è tutta rovente, poi si raffredda
	// di che cosa è: la tinta della Via dall'inchiostro al filo, o ferro vecchio vero che la tinta ce l'ha solo dove scotta
	float caldo = clamp(0.06 + lume * 0.40 + spigolo * (0.26 + 0.18 * forza) + crepa * 0.50 + gemma * 0.80 + nata * 0.35, 0.0, 1.0);
	vec3 c = pn_brace(colore.rgb, caldo);
	c = mix(c, colore2.rgb * 1.15, smoothstep(0.86, 1.0, caldo) * 0.35);
	vec3 ghisa = mix(vec3(0.012, 0.010, 0.010), vec3(0.215, 0.190, 0.165), lume * lume);
	ghisa = mix(ghisa, vec3(0.230, 0.088, 0.034) * (0.25 + lume), smoothstep(0.50, 0.70, rum(pm * grana * 1.7 + 21.0)) * 0.60);      // la ruggine
	ghisa = mix(ghisa, colore.rgb * dot(ghisa, vec3(0.30, 0.59, 0.11)) * 1.7, 0.20) * mix(1.0, 0.45, notte);
	float scotta = clamp(spigolo * (0.34 + 0.16 * forza) + crepa * 0.60 + gemma * 0.80 + nata * 0.70, 0.0, 1.0);
	c = mix(c, mix(ghisa, pn_brace(colore.rgb, 0.40 + 0.60 * scotta), smoothstep(0.12, 0.55, scotta)), ferro);
	c = mix(c, pn_brace(colore.rgb, 1.0), arde);
	ALBEDO = c;
	ALPHA = clamp((mix(mix(0.66, 1.0, pieno), 1.0, ferro) + spigolo * 0.4 + crepa * 0.3 + arde) * nasce * resta, 0.0, 1.0) * colore.a * mix(1.0, cv.a, scolpito);
}

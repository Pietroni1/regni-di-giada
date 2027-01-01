shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Onda d'urto (Tecniche.onda). Una fascia ad anello che si allarga da r0 a r1 mentre `fase` va da 0 a 1:
//  - a terra (`terra` = 1) è il suolo che si alza: zolle e polvere, più alte qua e più basse là, con la brace sotto; si rompe in lingue e si sbriciola;
//  - in aria è un colpo di pennello che gira e non si chiude: poco più di mezzo giro, storto, pieno dove comincia e a setole dove finisce (col filo chiaro tutto attorno era un anello di vetro tirato col compasso).
// La mesh (Tecniche._fascia) è un nastro chiuso: UV.x = giro (0-1), UV.y = 0 dentro o in basso, 1 fuori o in cima; VERTEX.xz = direzione.
#include "res://shader/fx_pennello.gdshaderinc"
global uniform float notte;
uniform vec3 colore : source_color = vec3(1.0, 0.6, 0.2);
uniform vec3 colore2 : source_color = vec3(1.0, 0.95, 0.8);
uniform float r0 = 0.5;
uniform float r1 = 3.0;
uniform float larga = 0.6;       // quanto è larga la fascia, metri (alla massima apertura)
uniform float alto = 0.6;        // a terra: altezza della cresta; in aria: quanto è svasata lungo l'asse
uniform float terra = 0.0;
uniform float fase = 0.0;
uniform float seme = 0.0;
uniform float forza = 1.4;

void vertex() {
	float apre = 1.0 - (1.0 - fase) * (1.0 - fase);
	float r = mix(r0, r1, apre);
	float quanto = min(1.0, r / max(max(r0, r1), 0.01) + 0.25);
	vec2 dir = normalize(VERTEX.xz);
	float v = UV.y;
	if (terra > 0.5) {
		float creste = 0.45 + 0.75 * pn_giro(vec2(UV.x * 14.0, seme), 14.0);
		float sale = sin(min(fase * 5.0, 1.0) * PI * 0.5) * (1.0 - 0.55 * fase);
		// alla base sta indietro, in cima si sporge in avanti: il profilo di un'onda che si rompe
		VERTEX = vec3(dir.x * (r - larga * quanto * (1.0 - v * v)), alto * creste * sale * sin(v * PI * 0.5), dir.y * (r - larga * quanto * (1.0 - v * v)));
	} else {
		r *= 0.90 + 0.26 * pn_giro(vec2(UV.x * 5.0, seme + 31.0), 5.0);          // la mano non gira tonda
		float rr = max(0.02, r - larga * quanto * (1.0 - v));
		VERTEX = vec3(dir.x * rr, -alto * quanto * (1.0 - v) * (1.0 - v), dir.y * rr);
	}
}

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);          // (vedi fx_scia: mai pow di un numero negativo)
	float vita = smoothstep(0.0, 0.05, fase) * (1.0 - smoothstep(0.62, 1.0, fase));
	float copre, caldo;
	vec3 c;
	if (terra > 0.5) {
		// le misure sono in metri, non in giri: con quaranta zolle per giro qualunque fosse il raggio, a otto metri erano toppe di colore larghe un metro su una fascia nera
		float k = max(1.0, floor(max(r0, r1) / 1.6 + 0.5));
		float n = pn_giro(vec2(UV.x * 40.0 * k, v * 1.6 - fase * 1.8 + seme), 40.0 * k) * 0.60 + pn_giro(vec2(UV.x * 120.0 * k, v * 4.0 - fase * 3.2 + seme), 120.0 * k) * 0.40;
		float zolla = pn_giro(vec2(UV.x * 30.0 * k, seme + 3.0), 30.0 * k), manca = smoothstep(0.30, 0.46, pn_giro(vec2(UV.x * 7.0 * k, seme + 21.0), 7.0 * k));          // ogni zolla arriva dove arriva, e qua e là il suolo non si è alzato
		float alta = (0.16 + 0.95 * zolla * zolla) * (1.0 - fase * 0.40) * mix(0.25, 1.0, manca);
		copre = smoothstep(-0.03, 0.03, alta + (n - 0.5) * 0.50 - v) * smoothstep(fase * 1.15 - 0.42, fase * 1.15 - 0.36, n);              // si sbriciola
		float crepa = abs(pn_giro(vec2(UV.x * 46.0 * k + (n - 0.5) * 3.0, v * 2.4 + seme + 9.0), 46.0 * k) - 0.5);          // la brace sta solo nelle crepe, in basso
		float brace = (1.0 - smoothstep(0.03, 0.085, crepa)) * smoothstep(0.95, 0.25, v / max(alta, 0.05)) * (1.0 - 0.9 * fase) * smoothstep(0.36, 0.56, pn_giro(vec2(UV.x * 23.0 * k, seme + 11.0), 23.0 * k));
		vec3 suolo = mix(vec3(0.016, 0.012, 0.009), vec3(0.078, 0.054, 0.033), floor(n * 6.0) / 5.0) * (0.45 + 0.75 * smoothstep(0.16, 0.02, alta - v)) * mix(1.0, 0.34, notte);
		c = mix(suolo, pn_brace(colore * vec3(1.0, 0.74, 0.50), 0.24 + brace * 0.62), smoothstep(0.20, 0.55, brace));
		copre *= 0.95;
	} else {
		float giro = fract(UV.x + seme * 0.137);                                // dove il pennello si è posato, e quanto ha già corso
		float fitte = max(pn_fitte(14.0, fwidth(v)), 4.0), viva = (1.0 - giro) * (1.0 - 0.55 * fase), brucia;
		float setola = pn_setole(v * fitte + seme + pn_r(giro * 5.0 + seme) * 0.9);
		float calca = 1.02 - giro * 0.95 - abs(v - 0.66) * 0.80 - 0.95 * smoothstep(0.30, 1.0, fase) + (pn_r(giro * 9.0 + seme * 3.0) - 0.5) * 0.45;          // la mano si alza a tratti, e il colpo si asciuga da solo invece di svanire
		float fianco = smoothstep(0.02, 0.16, v) * (1.0 - smoothstep(0.90, 0.98, v));
		copre = pn_tratto(setola, pn_rr(vec2(giro * 17.0 + setola * 3.0, v * fitte)), calca, viva, brucia) * fianco * smoothstep(0.0, 0.03, giro - 0.05 * setola) * (1.0 - smoothstep(0.46, 0.66, giro + 0.30 * (0.5 - setola)));
		float filo = smoothstep(0.80, 0.88, v + 0.04 * (setola - 0.5)) * fianco * smoothstep(0.20, 0.38, pn_r(giro * 21.0 + seme + 5.0) + 0.50 * viva) * smoothstep(0.05, 0.40, viva - 0.55 * smoothstep(0.45, 1.0, fase)) * (1.0 - smoothstep(0.30, 0.52, giro + 0.25 * (0.5 - setola)));
		copre = max(copre, filo);
		caldo = max(filo * (0.45 + 0.50 * viva), copre * brucia * (0.35 + 0.65 * v));
		vita = smoothstep(0.0, 0.05, fase) * (1.0 - smoothstep(0.86, 1.0, fase));
		c = pn_brace(colore, caldo);
		copre *= 0.95;
	}
	copre = clamp(copre * vita, 0.0, 1.0);
	ALBEDO = c * copre * (0.72 + 0.2 * forza);
	ALPHA = copre * 0.92;
}

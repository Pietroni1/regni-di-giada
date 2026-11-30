shader_type spatial;
// Ciò che riempie i vuoti delle Prove. tipo 0 = lava (lago, canali, cascate): croste scure che scorrono su vene
// incandescenti; tipo 1 = abisso: buio con veli di nebbia che passano lenti; tipo 2 = stagno di notte: acqua scura
// che si increspa, le stelle e una grande luna riflesse (`centro`, `raggio`), ninfee col fiore acceso.
// Senza luce: si illumina da sé.
render_mode unshaded, cull_disabled;
#include "res://shader/retro.gdshaderinc"
#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(1.0, 0.36, 0.06);
uniform int tipo = 0;
uniform vec3 origine = vec3(0.0);
uniform vec2 scorre = vec2(0.0, 0.05);      // verso e velocità della corrente (metri al secondo, già in scala)
uniform float forza = 1.0;
uniform vec2 scala = vec2(0.16, 0.16);    // grandezza delle croste (più alto = più fitte); nelle cascate è stirata in verticale
uniform vec2 centro = vec2(0.0);           // dove si specchia la luna (coordinate locali della Prova)
uniform float raggio = 4.5;
varying vec3 pm;
varying vec3 nm;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	RETRO_VERTICE
}

void fragment() {
	vec2 uv = piano(pm, nm);
	if (tipo == 1) {
		float velo = fbm(uv * 0.07 + vec2(TIME * 0.012, -TIME * 0.008)) * fbm(uv * 0.19 - vec2(TIME * 0.02, 0.0));
		ALBEDO = colore * (0.02 + 0.5 * smoothstep(0.12, 0.5, velo));
	} else if (tipo == 2) {
		vec2 w = uv + (vec2(fbm(uv * 0.3 + TIME * 0.05), fbm(uv * 0.3 + 5.0 - TIME * 0.04)) - 0.5) * 1.6;
		float onda = fbm(w * 0.55 + vec2(TIME * 0.03, 0.0));
		vec3 col = mix(vec3(0.004, 0.014, 0.05), colore * 0.3, smoothstep(0.3, 0.85, onda));
		// le stelle nell'acqua
		vec2 gs = w * 2.2;
		float chi = h21(floor(gs));
		float stella = smoothstep(0.16, 0.0, length(fract(gs) - 0.5 - (vec2(h21(floor(gs) + 3.0), h21(floor(gs) + 8.0)) - 0.5) * 0.6)) * step(0.82, chi);
		col += vec3(0.7, 0.85, 1.0) * stella * (0.5 + 0.5 * sin(TIME * 1.7 + chi * 50.0));
		// la luna sommersa: un disco che le onde rompono in scaglie, con l'alone
		vec2 d = w - centro;
		float r = length(d);
		float scaglie = 0.55 + 0.45 * sin(d.y * 5.0 + onda * 9.0 + TIME * 0.8);
		float luna = smoothstep(raggio, raggio * 0.8, r + (onda - 0.5) * raggio * 0.5) * (0.35 + 0.65 * scaglie);
		float mari = 0.55 + 0.45 * smoothstep(0.35, 0.7, fbm(d * 0.55 + 2.0));
		col += vec3(0.78, 0.86, 1.0) * luna * mari * 0.85;
		col += colore * exp(-max(0.0, r - raggio) * 0.42) * 0.45;
		// ninfee: una foglia tonda col taglio e, in qualcuna, il fiore acceso
		vec2 gn = uv * 0.36;
		vec2 idn = floor(gn);
		float cn = h21(idn + 21.0);
		vec2 qn = fract(gn) - 0.5 - (vec2(h21(idn + 5.0), h21(idn + 13.0)) - 0.5) * 0.5;
		float foglia = smoothstep(0.22, 0.2, length(qn)) * step(0.45, cn) * step(0.035, abs(atan(qn.y, qn.x) - cn * 3.0 + 1.5) * length(qn));
		foglia *= step(raggio * 1.1, length(uv - centro));
		col = mix(col, vec3(0.03, 0.14, 0.09) * (0.7 + 0.6 * rum(uv * 6.0)), foglia);
		float fiore = smoothstep(0.065, 0.03, length(qn - vec2(0.05, 0.03))) * step(0.72, cn) * foglia;
		col += mix(vec3(1.0, 0.6, 0.9), vec3(0.7, 0.85, 1.0), fract(cn * 7.0)) * fiore * 1.6;
		ALBEDO = col * forza;
	} else {
		vec2 q = uv * scala + scorre * TIME;
		q += vec2(fbm(q * 1.7 + TIME * 0.03), fbm(q * 1.7 + 4.0 - TIME * 0.025)) * 0.55;
		vec2 c = celle(q * 2.2);
		float crosta = smoothstep(0.03, 0.3, c.x) * (0.75 + 0.25 * c.y);
		float caldo = fbm(q * 3.1 - scorre * TIME * 2.0);
		vec3 vena = mix(colore, vec3(1.0, 0.86, 0.45), smoothstep(0.45, 0.9, caldo) * (1.0 - crosta));
		vec3 scuro = colore * vec3(0.16, 0.07, 0.05) * (0.6 + 0.8 * caldo);
		ALBEDO = mix(vena * (1.5 + 0.5 * sin(TIME * 0.8 + c.y * 12.0)), scuro, crosta) * forza;
	}
}

shader_type spatial;
// Chi ha un fuoco dentro: la materia di creatura_antica con in più la luce della sua fiamma, dipinta (nessuna lampada vera: i mostri sono tanti).
//   lume       dove sta la fiamma, nelle misure della forma; `fuoco` il suo colore, `arriva` fin dove (metri). Rischiara quello che la guarda: le sbarre di dentro, il fondo di una campana (`rischiara`).
//   traspare   la pelle è sottile (carta, sudario): la luce passa dall'altra parte, a chiazza, e non passa dov'è affumicata (B) o c'è la costola (R)
//   contorno   il fuoco sta dietro: gliene si accende il filo (chi è nel fuoco e si vede solo come ombra)
//   vene       la terza materia è brace viva: crosta scura e vene accese che corrono. Vale quanto arde
//   cocci      un vaso già rotto: ogni coccio si stacca verso la sua parte di `apre` metri (fino a 1,9). UV.x = da che parte vola (giri; -1 chi sta fermo: la brace, i ferri), UV.y = quanto in alto
//   strappi, buchi   l'orlo se ne va a brandelli come in creatura_antica_orli (UV.y = 1 dove la pelle finisce)
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shader/creatura_antica.gdshaderinc"
uniform vec3 lume = vec3(0.0);
uniform vec4 fuoco : source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform float arriva = 0.7;
uniform float rischiara = 3.0;
uniform float traspare = 0.0;
uniform float contorno = 0.0;
uniform float vene = 0.0;
uniform float cocci = 0.0;
uniform float strappi = 0.0;
uniform float buchi = 0.0;
instance uniform float apre = 0.0;

void vertex() {
	qui = VERTEX;
	dritto = NORMAL;
	dati = COLOR;
	rete = UV;
	ha_rete = 0.0;
	if (cocci > 0.0) {
		// da quanti secondi vola (`apre` sale come in lanterne.gd, `_salta`): i cocci ricadono, la brace che stava in mezzo si consuma
		float s = -0.2 * log(max(1.0 - apre / 1.9, 0.005));
		VERTEX = UV.x > -0.75 ? VERTEX + vec3(vec2(sin(UV.x * 6.28318), cos(UV.x * 6.28318)) * sqrt(max(1.0 - UV.y * UV.y, 0.0)), UV.y).xzy * apre - vec3(0.0, 6.0 * s * s, 0.0) : VERTEX * clamp(1.25 - 0.8 * apre, 0.0, 1.0);
	}
}

void fragment() {
	vec3 a, s; float o, l;
	vec3 cella = floor(qui * fitto), q = (cella + 0.5) / fitto;
	float orlo = 0.0;
	if (strappi > 0.0) {
		vec3 r = qui * fitto / 100.0;                     // la forma dello strappo è liscia: a quadretti è solo la pittura
		float lembo = 1.0 - strappi * 1.35 * max(0.68 * rum3(r * vec3(26.0, 15.0, 26.0) + 5.0) + 0.32 * rum3(r * vec3(80.0, 44.0, 80.0) + 11.0) - 0.18, 0.0), tarlo = 0.80 - 0.34 * buchi - fbm3(r * 24.0 + 31.0);
		if (rete.y > lembo - 0.02 * strappi || (buchi > 0.0 && tarlo < 0.0)) discard;
		orlo = max(smoothstep(0.16, 0.0, lembo - rete.y), buchi > 0.0 ? smoothstep(0.07, 0.0, tarlo) : 0.0);
	}
	float viso = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	dipinta(viso, a, s, o, l);
	a *= mix(1.0, 0.22, orlo);
	s *= 1.0 - orlo;
	vec3 acceso = pow(fuoco.rgb, vec3(1.2));
	float vivo = mix(0.38, 1.0, notte) * mix(0.10, 1.0, desta), guizzo = 0.90 + 0.10 * sin(TIME * 11.0 + fase * 40.0) * sin(TIME * 6.3 + fase * 17.0);
	// la fiamma: cala a gradini, e guizza
	vec3 verso = lume - q, n = normalize(dritto) * (FRONT_FACING || strappi <= 0.0 ? 1.0 : -1.0);
	float d = length(verso), batte = dot(n, verso / max(d, 0.01)), cala = clamp(1.0 - d / arriva, 0.0, 1.0);
	cala = floor(cala * cala * 9.0 + h31(cella + 3.0) * 0.9) / 9.0 * guizzo;
	s += a * acceso * max(batte, 0.0) * rischiara * o * cala * vivo;
	s += mix(pow(fuoco.rgb, vec3(2.0)) * 0.55, acceso, cala) * traspare * max(-batte, 0.0) * o * o * (1.0 - 0.85 * dati.b) * (1.0 - 0.7 * orlo) * cala * vivo;
	if (contorno > 0.0) s += acceso * floor(smoothstep(0.62, 0.10, viso) * 3.0 + h31(cella + 9.0) * 0.8) / 3.0 * contorno * vivo;
	if (vene > 0.0) {
		float brace = step(dati.a, 0.5), caldo = floor(smoothstep(0.36, 0.66, fbm3(q * 9.0 + vec3(0.0, -TIME * 0.22, 0.0)) + 0.10 * sin(TIME * 5.0 + fase * 9.0)) * 4.0 + 0.5) / 4.0;
		a = mix(a, vec3(0.016, 0.009, 0.006), brace);
		s = mix(s, mix(pow(fuoco.rgb, vec3(2.4)) * 0.30, mix(acceso, pow(fuoco.rgb, vec3(0.8)), smoothstep(0.6, 1.0, caldo)), caldo) * vene * vivo, brace);
		if (cocci > 0.0) s += (1.0 - brace) * step(0.5, dati.g) * acceso * pow(1.0 - o, 1.6) * 0.7 * vivo;          // stretto fra gli altri, lo arrossa la brace che ha dietro
	}
	ALBEDO = a * (FRONT_FACING || strappi <= 0.0 ? 1.0 : 0.6);
	EMISSION = s;
	ROUGHNESS = 0.92;
	SPECULAR = l * 0.5;
	AO = mix(0.45, 1.0, o);
	AO_LIGHT_AFFECT = 0.5;
}

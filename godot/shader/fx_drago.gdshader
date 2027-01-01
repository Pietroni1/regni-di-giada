shader_type spatial;
// Il corpo del drago: come fx_spettro, ma piegato lungo la sua strada (fx_drago.gdshaderinc), con le scaglie embricate, le piastre del ventre e la cresta che arde.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shader/fx_drago.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"
uniform vec4 colore : source_color = vec4(1.0, 0.4, 0.1, 1.0);
uniform vec4 colore2 : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float fase = 0.0;
uniform float pieno = 0.6;
uniform float forza = 1.4;
uniform float esce = 0.62;
uniform float righe = 118.0;     // file di scaglie dalla testa alla coda
varying float strada;
varying vec2 pelle;

float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rum(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// 0 al centro di una scaglia, 1 sul suo orlo; quelle verso la testa coprono le altre
float scaglia(vec2 q) {
	for (int k = 0; k < 2; k++) {
		float riga = floor(q.y) - float(k);
		float x = fract(q.x + 0.5 * mod(riga, 2.0)) - 0.5;
		float d = length(vec2(x * 1.05, (q.y - riga) * 0.62));
		if (k == 1 || d < 0.62) {
			return clamp(d / 0.62, 0.0, 1.0);
		}
	}
	return 1.0;
}

void vertex() {
	pelle = UV;
	vec3 n = NORMAL;
	float u;
	VERTEX = piega(VERTEX, n, u);
	NORMAL = n;
	strada = u;
}

void fragment() {
	float n = rum(vec3(pelle.x * 7.0, pelle.y * 60.0, 3.0));
	float f = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.7);
	float su = 0.5 + 0.5 * dot(normalize(NORMAL), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float tratto = pn_rr(vec2(pelle.x * 46.0, pelle.y * 150.0));           // dipinto a tratti, come le lame evocate (fx_spettro)
	vec3 c;
	float a;
	if (pelle.x > 1.5) {
		// la cresta: fiamma, chiara in cima
		float h = pelle.x - 2.0;
		float lingua = smoothstep(0.15, 0.85, h + (rum(vec3(h * 2.0, pelle.y * 420.0, TIME * 5.0)) - 0.5) * 0.7);
		c = pn_brace(colore.rgb, 0.30 + 0.62 * lingua);
		a = 0.96 - 0.40 * smoothstep(0.6, 1.0, h);
	} else {
		float giro = abs(fract(pelle.x + 0.5) - 0.5) * 2.0;                  // 0 sul dorso, 1 sul ventre
		float s = scaglia(vec2(pelle.x * 13.0, pelle.y * righe));
		float orlo = smoothstep(0.78, 0.98, s);
		float piastra = smoothstep(0.84, 0.97, abs(fract(pelle.y * righe * 0.5) - 0.5) * 2.0);
		float ventre = smoothstep(0.70, 0.78, giro);
		float segno = mix(orlo, piastra, ventre);
		float vene = smoothstep(0.60, 0.84, rum(vec3(pelle.x * 5.0, pelle.y * 30.0 + TIME * 2.2, 1.0)));      // il fuoco gli corre sotto la pelle
		// scaglie d'inchiostro col colore nel colmo, l'orlo che scotta solo dove passa il fuoco
		float caldo = 0.05 + 0.46 * su * (1.0 - 0.55 * s) * (0.45 + 0.90 * tratto) + segno * (0.10 + 0.34 * vene) + vene * (0.12 + 0.24 * ventre) + smoothstep(0.55, 0.95, f) * 0.30;
		c = pn_brace(colore.rgb, clamp(caldo, 0.0, 1.0));
		c = mix(c, colore2.rgb * 1.1, smoothstep(0.88, 1.0, caldo) * 0.4);
		a = mix(pieno, 1.0, 0.75);
	}
	float muore = smoothstep(esce, 1.0, fase) * 1.08;
	float resta = step(muore, n + 0.04);
	float arde = (1.0 - smoothstep(0.0, 0.1, n + 0.04 - muore)) * step(0.001, muore);
	c = mix(c, pn_brace(colore.rgb, 1.0), arde);
	ALBEDO = c;
	ALPHA = clamp((a + arde) * smoothstep(0.0, 0.06, fase) * resta, 0.0, 1.0) * colore.a * (ciclo > 0.5 ? 1.0 : smoothstep(0.0, 0.012, strada));
}

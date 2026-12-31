shader_type spatial;
// Gli oggetti caduti a terra (modelli/bottino.glb, scolpiti da tools/effetti/bottino.py): tre materie a pezzo, lette dai colori dei vertici (R luce nelle pieghe, G = 0 la seconda, B spigolo,
// A = 0 la terza). Ognuna ha un colore e quattro numeri: metallo, ruvido, luce propria, trama (0 liscia · 1 tela · 2 pietra · 3 legno, cuoio, corno · 4 gemma · 5 madreperla · 6 pelo e paglia).
// Ogni tanto un luccichio attraversa l'oggetto, nel colore della sua rarità: è quello che si cerca con gli occhi nell'erba. Non dipende dalla luce: di notte è l'unica cosa che si vede da lontano.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shader/comune.gdshaderinc"
uniform vec4 prima : source_color = vec4(0.6, 0.5, 0.4, 1.0);
uniform vec4 prima_com = vec4(0.0, 0.7, 0.0, 0.0);
uniform vec4 seconda : source_color = vec4(0.8, 0.6, 0.2, 1.0);
uniform vec4 seconda_com = vec4(0.0, 0.7, 0.0, 0.0);
uniform vec4 terza : source_color = vec4(0.3, 0.2, 0.1, 1.0);
uniform vec4 terza_com = vec4(0.0, 0.7, 0.0, 0.0);
uniform float vecchio = 0.0;                   // quanto è consumata: macchie, sporco nelle pieghe, e dove è venuta via si vede `sotto` (i cofani di Yun)
uniform vec4 sotto : source_color = vec4(0.16, 0.09, 0.05, 1.0);
instance uniform vec4 raro : source_color = vec4(0.9, 0.86, 0.78, 1.0);
instance uniform float fase = 0.0;
instance uniform float spinta = 1.0;          // quanto è forte il luccichio: poco per i comuni
global uniform float notte;
varying vec3 qui;
varying vec4 dati;

void vertex() { qui = VERTEX; dati = COLOR; }

void fragment() {
	float due = 1.0 - smoothstep(0.35, 0.65, dati.g);
	float tre = 1.0 - smoothstep(0.35, 0.65, dati.a);
	vec4 com = mix(mix(prima_com, seconda_com, due), terza_com, tre);
	vec3 col = mix(mix(prima.rgb, seconda.rgb, due), terza.rgb, tre);
	int trama = int((tre > 0.5 ? terza_com.w : (due > 0.5 ? seconda_com.w : prima_com.w)) + 0.5);
	float passo = length(fwidth(qui));                      // da lontano i disegni fini si spengono, sennò friggono
	float fine_ = 1.0 - smoothstep(0.0015, 0.006, passo);
	float ombra = dati.r, vivo = 0.0, ru = com.y;
	float m = fbm3(qui * 14.0);
	vec3 c = col * (0.82 + 0.36 * m);
	float guarda = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (trama == 1) {
		c *= 1.0 - 0.16 * fine_ * (0.5 + 0.5 * sin(qui.x * 900.0) * sin((qui.y + qui.z) * 900.0));
	} else if (trama == 2) {
		float g = rum3(qui * 90.0);
		c *= mix(1.0, 0.72 + 0.56 * g, fine_); c = mix(c, c * vec3(0.80, 0.86, 0.94), smoothstep(0.5, 0.75, fbm3(qui * 6.0 + 3.0)));
	} else if (trama == 3) {
		float v = fbm3(qui * vec3(18.0, 60.0, 18.0)); c *= 0.74 + 0.52 * v; ru += 0.12 * (v - 0.5);
	} else if (trama == 4) {
		// la gemma: la luce le entra da dietro, e a ogni giro si accende una faccia diversa
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float faccia = fract(sin(dot(floor(n * 6.0 + 0.5), vec3(12.99, 78.23, 37.72))) * 4375.85);
		float dentro = pow(1.0 - guarda, 1.4);
		c = col * (0.40 + 0.70 * faccia); vivo = 0.07 + 0.24 * dentro + 0.42 * pow(faccia, 5.0) * (0.55 + 0.45 * sin(TIME * 1.7 + faccia * 40.0));
	} else if (trama == 5) {
		c = mix(col, 0.55 + 0.45 * cos(6.283 * (vec3(0.0, 0.33, 0.62) + guarda * 1.1 + qui.y * 3.0)), 0.30); vivo = 0.06;
	} else if (trama == 6) {
		float p = rum3(qui * vec3(150.0, 26.0, 150.0)); c *= mix(1.0, 0.66 + 0.68 * p, 0.35 + 0.65 * fine_);
	}
	c = mix(c, c * 1.35 + 0.05, dati.b * 0.55);                // lo spigolo consumato
	if (vecchio > 0.0) {
		float larghe = fbm3(qui * 15.0 + 7.0), fini = rum3(qui * 64.0), colate = fbm3(qui * vec3(26.0, 7.0, 26.0) + 2.0);
		c *= mix(1.0, (0.36 + 1.18 * larghe) * (0.74 + 0.52 * fini), vecchio);
		c *= mix(1.0, 0.35 + 0.65 * ombra, vecchio);
		float via = smoothstep(0.50, 0.60, 0.52 * larghe + 0.40 * colate + 0.22 * dati.b + 0.10 * (fini - 0.5));
		c = mix(c, sotto.rgb * (0.55 + 0.90 * fini), via * vecchio * (1.0 - 0.6 * tre));
	}
	ALBEDO = c * mix(0.40, 1.0, ombra);
	METALLIC = com.x;
	ROUGHNESS = clamp(ru, 0.04, 1.0);
	SPECULAR = 0.45;
	AO = mix(0.55, 1.0, ombra);
	AO_LIGHT_AFFECT = 0.5;
	// un metallo di notte non ha niente da riflettere e diventa un buco: gliene resta un poco di suo
	vec3 suo = col * (com.z * (0.86 + 0.14 * sin(TIME * 2.3 + fase * 6.283)) + vivo + com.x * 0.05);
	float onda = fract(TIME / 3.6 + fase) * 3.6;
	float dove = dot(qui, vec3(0.62, 0.70, 0.35));
	float banda = exp(-pow((dove + 0.34 - onda * 1.15) * 11.0, 2.0));
	float orlo = pow(1.0 - guarda, 3.0);
	EMISSION = suo + raro.rgb * spinta * (banda * (0.22 + 0.60 * orlo) + orlo * 0.16) * mix(1.0, 0.55, notte);
}

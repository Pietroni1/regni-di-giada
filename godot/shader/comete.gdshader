shader_type spatial;
// Braci che girano con la coda dietro, e costellazioni di braci unite da un filo: la mesh la fa comete.gd, qui sta la strada. Un disegno per figura, nessun conto nel gioco.
// La coda è una pennellata: ogni setola si asciuga per conto suo, e di rovente c'è solo l'attacco. (Erano righe di luce sommata con una stellina in cima: al neon.)
// UV: lungo il pezzo (0 testa, 1 fine della coda) e da un lato all'altro (-1..1). UV2: raggio e altezza. COLOR: r che pezzo è (0 coda, 0,5 testa o stella, 1 filo),
// g quanto del secondo colore, b un seme. CUSTOM0: giri al secondo, fase, lunghezza della coda in giri (o fase dell'altro capo del filo), larghezza.
// CUSTOM1: quanto pende l'orbita (x, z), quanto sale (o l'altezza dell'altro capo), in quanti secondi.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
uniform float forza = 1.0;
instance uniform vec4 colore : source_color = vec4(0.6, 0.85, 1.0, 1.0);
instance uniform vec4 colore2 : source_color = vec4(1.0, 0.95, 0.8, 1.0);
varying float vita;
varying float pezzo;
varying float seme;
varying vec3 tinta;

vec3 pende(vec3 p, vec2 q) {
	float a = sin(q.x), b = cos(q.x), c = sin(q.y), d = cos(q.y);
	p = vec3(p.x, p.y * b - p.z * a, p.y * a + p.z * b);
	return vec3(p.x * d - p.y * c, p.x * c + p.y * d, p.z);
}

vec3 giro(float r, float a, float y, vec2 q) {
	return pende(vec3(cos(a) * r, 0.0, sin(a) * r), q) + vec3(0.0, y, 0.0);
}

void vertex() {
	pezzo = COLOR.r;
	seme = COLOR.b;
	tinta = mix(colore.rgb, colore2.rgb, COLOR.g);
	float gps = CUSTOM0.x, fase = CUSTOM0.y, coda = CUSTOM0.z, larga = CUSTOM0.w;
	float u = UV.x, testa = TAU * (gps * TIME + fase), verso = gps < 0.0 ? -1.0 : 1.0;
	vec3 qui, poi;
	vita = 1.0;
	if (pezzo > 0.75) {                                    // un filo teso fra due stelle
		vec3 a = giro(UV2.x, testa, UV2.y, CUSTOM1.xy), b = giro(UV2.x, TAU * (gps * TIME + coda), CUSTOM1.z, CUSTOM1.xy);
		qui = mix(a, b, u);
		poi = b + (b - a);
	} else {
		float sale = CUSTOM1.z, y = UV2.y, dy = 0.0;
		float lungo = pezzo > 0.25 ? 0.0 : u;
		if (CUSTOM1.w > 0.0) {                             // sale lungo l'arma e ricomincia da sotto
			float f = fract(TIME / CUSTOM1.w + fase), dietro = coda / max(abs(gps), 0.01) / CUSTOM1.w;
			float g = f - lungo * dietro;
			vita = step(0.0, g) * smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.86, 1.0, f));
			y += sale * max(g, 0.0);
			dy = sale * dietro * 0.04;
		}
		qui = giro(UV2.x, testa - verso * TAU * coda * lungo, y, CUSTOM1.xy);
		poi = giro(UV2.x, testa - verso * TAU * coda * (lungo + 0.04), y - dy, CUSTOM1.xy);
	}
	vec3 mondo = (MODEL_MATRIX * vec4(qui, 1.0)).xyz;
	float g = length(MODEL_MATRIX[1].xyz);
	if (pezzo > 0.25 && pezzo < 0.75) {                    // la stella: un quadrato verso chi guarda, che palpita
		float palpito = 0.82 + 0.18 * sin(TIME * (2.3 + 2.0 * seme) + seme * 40.0);
		mondo += (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y) * larga * g * palpito;
	} else {
		vec3 corsa = (MODEL_MATRIX * vec4(poi, 1.0)).xyz - mondo;
		vec3 lato = cross(corsa, INV_VIEW_MATRIX[3].xyz - mondo);
		float l = length(lato);
		lato = l > 0.00001 ? lato / l : INV_VIEW_MATRIX[1].xyz;
		float grossa = pezzo > 0.75 ? 1.0 : pow(max(1.0 - u, 0.0), 0.7) * smoothstep(-0.03, 0.05, u);
		mondo += lato * UV.y * larga * g * grossa;
	}
	VERTEX = (VIEW_MATRIX * vec4(mondo, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float c, t;
	if (pezzo > 0.75) {                                    // il filo teso fra due braci
		c = smoothstep(1.0, 0.55, abs(UV.y)) * step(0.16, pn_rr(vec2(UV.x * 14.0 + seme * 30.0, TIME * 0.6)));
		t = 0.44 + 0.16 * sin(TIME * 1.7 + seme * 30.0 + UV.x * 5.0);
	} else if (pezzo > 0.25) {                             // la testa: un chicco di brace, storto
		vec2 p = UV;
		float r = length(p) * (1.0 + 0.45 * (pn_rr(p * 2.4 + seme * 60.0 + vec2(0.0, -TIME * 1.5)) - 0.5)), grande = 0.58;
		c = smoothstep(grande, grande * 0.84, r);
		t = 0.26 + 0.86 * (1.0 - r / grande);
	} else {
		float u = clamp(UV.x, 0.0, 1.0), x = UV.y, lato = abs(x);
		float setola = pn_setole(x * 2.6 + 11.0 + seme * 40.0), corre = pn_rr(vec2(x * 2.2 + seme * 9.0, u * 6.0 - TIME * 5.0));
		float finisce = 0.34 + 0.70 * setola - 0.20 * lato;
		c = smoothstep(0.0, 0.08, finisce - u) * smoothstep(1.0, 0.86, lato + 0.22 * corre);
		t = (1.0 - u / max(finisce, 0.05)) * (0.66 + 0.40 * setola) * (1.0 - 0.45 * lato) + 0.18 * (corre - 0.5);
	}
	c *= smoothstep(0.02, 0.30, vita);
	ALBEDO = pn_brace(tinta, clamp(t, 0.06, 1.0) * mix(0.6, 1.0, vita)) * c * forza;
	ALPHA = c * 0.94;
}

shader_type spatial;
// Luci che girano con la coda dietro, stelle e fili di costellazione: la mesh la fa comete.gd, qui sta la strada. Un disegno per figura, nessun conto nel gioco.
// UV: lungo il pezzo (0 testa, 1 fine della coda) e da un lato all'altro (-1..1). UV2: raggio e altezza. COLOR: r che pezzo è (0 coda, 0,5 testa o stella, 1 filo),
// g quanto del secondo colore, b un seme. CUSTOM0: giri al secondo, fase, lunghezza della coda in giri (o fase dell'altro capo del filo), larghezza.
// CUSTOM1: quanto pende l'orbita (x, z), quanto sale (o l'altezza dell'altro capo), in quanti secondi.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float forza = 1.35;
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
	float quanto, bianco;
	if (pezzo > 0.75) {
		float x = abs(UV.y);
		quanto = pow(max(1.0 - x, 0.0), 1.4) * (0.42 + 0.20 * sin(TIME * 1.7 + seme * 30.0 + UV.x * 5.0));
		bianco = quanto * 0.35;
	} else if (pezzo > 0.25) {
		vec2 p = UV;
		float r = length(p);
		float raggi = pow(max(1.0 - abs(p.x), 0.0), 3.0) * exp(-abs(p.y) * 22.0) + pow(max(1.0 - abs(p.y), 0.0), 3.0) * exp(-abs(p.x) * 22.0);
		float nucleo = 1.0 - smoothstep(0.10, 0.22, r);
		quanto = clamp(nucleo + raggi * 0.85 + 0.16 * pow(max(1.0 - r, 0.0), 2.5), 0.0, 1.0);
		bianco = clamp(nucleo + raggi * 0.45, 0.0, 1.0);
	} else {
		float x = abs(UV.y), via = pow(max(1.0 - UV.x, 0.0), 1.45);
		quanto = pow(max(1.0 - x, 0.0), 1.5) * via;
		bianco = quanto * via * (1.0 - smoothstep(0.0, 0.45, x));
	}
	quanto *= vita;
	bianco *= vita;
	vec3 c = tinta * quanto + vec3(1.0) * bianco * 0.75;
	ALBEDO = c * forza;
	ALPHA = quanto * 0.55;
}

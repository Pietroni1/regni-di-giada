shader_type spatial;
// La fiamma fredda che il Giurato ha al posto della testa (Capi._giurato): cinque lingue fuse insieme, strette dove escono dal collo mozzo e larghe dov'era l'elmo. Copre in parte
// quello che ha dietro (blend_premul_alpha) e ha l'orlo scuro e saturo: solo sommata, di giorno, era un cono bianco. Va in su anche quando lui si china a colpire.
// `fog_disabled` ci vuole: la nebbia si somma anche dove la fiamma non c'è, e di notte contro il cielo si vedeva tutto il quadrato.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shader/comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.30, 0.98, 0.80);
uniform float forza = 1.0;                    // sopra a 1 la passata finale la sbianca

const vec2 QUANTO = vec2(0.92, 1.20);          // larga e alta, in metri della scultura; il nodo sta alla base, in mezzo
// le lingue: da dove salgono, fin dove, mezza larghezza, e un numero perché ognuna vada per conto suo
const vec4 LINGUE[5] = { vec4(-0.112, 0.50, 0.052, 1.3), vec4(-0.058, 0.84, 0.070, 4.1), vec4(0.004, 1.12, 0.092, 7.7), vec4(0.064, 0.78, 0.068, 10.9), vec4(0.112, 0.46, 0.050, 14.3) };

void vertex() {
	float g = length(MODEL_MATRIX[1].xyz);
	vec3 su = normalize(mix(MODEL_MATRIX[1].xyz / g, vec3(0.0, 1.0, 0.0), 0.75)), lato = normalize(cross(su, INV_VIEW_MATRIX[2].xyz));
	VERTEX = MODEL_MATRIX[3].xyz + g * (lato * (UV.x - 0.5) * QUANTO.x + su * (1.0 - UV.y) * QUANTO.y);
	VERTEX += g * INV_VIEW_MATRIX[2].xyz * 0.24 * (1.0 - UV.y);          // in cima viene un poco verso chi guarda: quando corre la lastra gli si china sul collo, e tagliava la fiamma di netto
}

void fragment() {
	float m = (1.0 - UV.y) * QUANTO.y, x = (UV.x - 0.5) * QUANTO.x, t = TIME;
	// l'aria che sale: larga e lenta, poi fitta e svelta. In basso non sposta niente
	float a = rum(vec2(x * 4.2 + 3.0, m * 3.1 - t * 2.1)), b = rum(vec2(x * 11.0 + 9.0, m * 6.5 - t * 4.4)), k = smoothstep(0.12, 1.0, m);
	float xs = x + ((a - 0.5) * 0.30 + (b - 0.5) * 0.10) * k, su = max(m - 0.20, 0.0) / 0.33;
	float d = mix(0.080, 0.165, smoothstep(-0.02, 0.20, m)) * sqrt(max(1.0 - su * su, 0.0)) - abs(x + (b - 0.5) * 0.05 * smoothstep(0.1, 0.4, m)) - 0.09 * smoothstep(0.80, 1.05, su);          // sopra la cima finisce davvero: una larghezza zero lasciava un filo ritto
	for (int i = 0; i < 5; i++) {
		vec4 l = LINGUE[i];
		float h = l.y * (0.74 + 0.50 * rum(vec2(t * 1.1 + l.w, l.w * 3.0))), q = clamp(m / h, 0.0, 1.0);
		float via = l.x * (1.0 + 0.55 * q) * smoothstep(-0.05, 0.22, m) + 0.045 * sin(t * 3.1 + l.w * 2.0 + m * 7.0) * q;
		float e = q >= 1.0 ? -0.2 : l.z * 1.15 * pow(1.0 - q, 0.72) * smoothstep(-0.10, 0.25, q) - 0.012 * q * q - abs(xs - via), f = clamp(0.5 + 0.5 * (e - d) / 0.022, 0.0, 1.0);
		d = mix(d, e, f) + 0.022 * f * (1.0 - f);
	}
	d += (b - 0.5) * 0.030 * k;
	float corpo = smoothstep(0.0, max(0.012, fwidth(x) * 1.5), d), medio = smoothstep(0.010, 0.050, d + 0.030 * (rum(vec2(x * 24.0 + 2.0, m * 8.0 - t * 6.0)) - 0.5));
	float cuore = smoothstep(0.055, 0.135, d + 0.050 * (b - 0.5)) * (1.0 - smoothstep(0.34, 0.78, m)), vene = max(smoothstep(0.46, 0.80, rum(vec2(xs * 19.0 + 5.0, m * 2.2 - t * 2.8))), 0.8 * smoothstep(0.55, 0.85, rum(vec2(xs * 37.0 + 1.0, m * 3.4 - t * 4.1)))) * smoothstep(0.02, 0.22, m);
	vec3 c = mix(colore * vec3(0.05, 0.155, 0.27), colore * 0.86, medio);
	c = mix(c, mix(colore, vec3(0.62, 1.0, 0.90), 0.55), cuore * 0.72);
	c = mix(c, colore * vec3(0.18, 0.50, 0.70), vene * 0.70 * medio * (1.0 - 0.30 * cuore));
	float copre = corpo * mix(1.0, 0.70, smoothstep(0.6, 1.15, m));
	if (copre < 0.003) discard;
	ALBEDO = c * copre * forza;
	ALPHA = copre * 0.86;
}

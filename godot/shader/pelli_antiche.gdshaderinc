// Le pelli dipinte a mano dello stile antico (tools/antico/scolpite.py) e quello che serve a chi le usa: antico_scolpita, antico_pietra, antico_legno, antico_nastro, antico_drappo, antico_fiore.
// Nella pila: R = tono (0 nero, 0,4 la tinta della cosa, 1 lo spigolo al sole), G = dov'è l'altra cosa (lichene, terra, verderame, ruggine, legno nudo), B = rilievo, A = macchie larghe.
#include "res://shader/lume_antico.gdshaderinc"
global uniform sampler2DArray scolpite : filter_nearest_mipmap_anisotropic, repeat_enable;
const float AL_METRO = 80.0;        // i pixel della pelle
const float LATO = 256.0 / 80.0;    // … e quanti metri fa un riquadro
const float TONI = 14.0;
const int PIETRA = 0, MARMO = 1, OSSO = 2, BRONZO = 3, FERRO = 4, LEGNO = 5, MUSCHIO = 6, TELA = 7;

float a_caso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float luma(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }

// Il colore che aveva la cosa → la sua tinta antica: niente bianchi né pastelli (un marmo chiaro è osso sporco), e le tinte accese si spengono ma restano loro. `smorza`: quanto si ingrigiscono le fredde.
vec3 antica(vec3 c, float smorza) {
	float l = max(luma(c), 1e-4), m = max(max(c.r, max(c.g, c.b)), 1e-4);
	vec3 u = pow(max(c / m, vec3(0.001)), vec3(0.60));
	u /= luma(u);
	float freddo = clamp((max(u.g, u.b) - u.r) * 1.1, 0.0, 1.0), acceso = smoothstep(0.35, 1.1, max(u.r, max(u.g, u.b)) - min(u.r, min(u.g, u.b)));
	return mix(mix(u, vec3(1.0), 0.12), vec3(1.0), smorza * freddo) * 0.082 * pow(l / 0.16, 0.58) * mix(1.0, 0.78, acceso) * vec3(1.05, 0.985, 0.86);
}

// Dal tono dipinto al colore: gli scuri vanno al bruno, i chiari all'osso.
vec3 rampa(vec3 c, float t) {
	c *= t < 0.4 ? 0.10 + 0.90 * pow(t / 0.4, 1.35) : 1.0 + 1.9 * pow((t - 0.4) / 0.6, 1.2);
	c *= mix(vec3(1.06, 0.96, 0.84), vec3(1.0), smoothstep(0.0, 0.45, t));
	return mix(c, luma(c) * vec3(1.10, 1.0, 0.82), 0.35 * smoothstep(0.5, 1.0, t));
}

// Tutto si legge al centro del pixel dipinto, luce compresa: quanto è lontano quel centro, in punti dello schermo. `manca`: in metri della pelle; gx, gy: come cambiano i metri da un punto all'altro.
vec2 al_centro(vec2 manca, vec2 gx, vec2 gy) {
	float det = gx.x * gy.y - gx.y * gy.x;
	return abs(det) > 1e-12 ? vec2(gy.y * manca.x - gy.x * manca.y, gx.x * manca.y - gx.y * manca.x) / det : vec2(0.0);
}

// La luce a gradini, uguale per tutti (come nel terreno). `a`: il coseno, già con la sua correzione. (`lume_in`: uno shader con un parametro di nome `lume` si prendeva il posto di questo.)
vec3 a_gradini(vec3 lume_in, float a, float ombra, bool sole) {
	float l = smoothstep(0.02, 0.36, a) * (sole ? 0.20 + 0.80 * a : 0.38 + 0.62 * a) * ombra;          // (di taglio si spegne piano: sono cose tonde)
	float k = sole ? TONI : TONI * clamp(max(lume_in.r, max(lume_in.g, lume_in.b)) / PI, 1.0, 6.0);
	return lume_in / PI * floor(l * k + 0.5) / k;
}

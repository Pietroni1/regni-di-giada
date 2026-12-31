// Attrezzi degli shader della soglia dei Regni (soglia_luogo.gd): rumore da texture (una sola immagine ripetibile, con le
// sue mipmap: costa poco e da lontano non sfarfalla) e luce della luna «a mano» per ciò che sta anche nel riflesso del
// lago, dove non arrivano luci vere.
uniform sampler2D rumore : filter_linear_mipmap_anisotropic, repeat_enable;

const vec3 LUNA_VERSO = vec3(0.0, 0.36, -0.933);          // da dove viene la luce della luna (dietro l'anello)
const vec3 LUNA_COL = vec3(0.34, 0.45, 0.70);
const vec3 FOSCHIA = vec3(0.040, 0.070, 0.180);            // la nebbia del lago al chiaro di luna

float nb(vec2 p) { return texture(rumore, p).r; }
float al2(float x) { return x * x; }                       // (pow con la base negativa dà NaN, e il bagliore lo allarga)

float s21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

// distanza da un segmento
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// distanza (con segno) da una mandorla: due archi di raggio r coi centri a ±d sull'asse x
float mandorla(vec2 p, float r, float d) {
	p = abs(p);
	float b = sqrt(r * r - d * d);
	return ((p.y - b) * d > p.x * b) ? length(p - vec2(0.0, b)) : length(p + vec2(d, 0.0)) - r;
}

// linea sottile di mezza larghezza w attorno a d = 0, col bordo largo un pixel (px = metri per pixel)
float filo(float d, float w, float px) {
	return (1.0 - smoothstep(w, w + max(px, 0.0004), abs(d))) * clamp(w / max(px * 0.6, 0.0001), 0.0, 1.0);
}

// La visuale attraversa l'anello (0-1): la luce della luna inghiotte ogni cosa. Vale per tutto ciò che sta oltre la terrazza.
uniform float varco_aria = 0.0;
const vec3 LUCE_VARCO = vec3(0.80, 0.93, 1.16);
// Non tutto insieme: è un fronte che parte dalla luna e si allarga ai lati (prima le pagode, poi i monti, per ultimo il
// cielo in alto). `dove_guarda`: direzione dalla visuale al punto.
float sommerge(vec3 dove_guarda) {
	float dalla_luna = length(vec2(atan(dove_guarda.x, -dove_guarda.z), dove_guarda.y - 0.15));
	return smoothstep(0.0, 1.0, (varco_aria - 0.36 - 0.29 * max(dalla_luna - 0.12, 0.0)) / 0.30);
}

// Ciò che sta lontano sul lago (pinnacoli, pagode): tutto in controluce, con gli orli verso la luna accesi, e la foschia
// che cresce con la distanza e ristagna sull'acqua. n: normale, v: verso la visuale, q: posizione dal centro della terrazza.
// (Un parametro col nome di un uniform dello shader che include viene letto come l'uniform: qui niente `luce` o `regno`.)
vec3 fumo_verso(float az) { return FOSCHIA * 1.20 + vec3(0.052, 0.082, 0.150) * exp(-abs(az) * 3.6); }

vec3 da_lontano(vec3 tinta_base, vec3 n, vec3 v, vec3 dove, float quanto_dista) {
	float az = atan(-v.x, v.z);
	vec3 l = vec3(0.055, 0.085, 0.200) * (0.62 + 0.38 * n.y) + LUNA_COL * 2.6 * max(dot(n, LUNA_VERSO), 0.0);
	vec3 lato = normalize(vec3(-sin(az), 0.25, -cos(az)));                 // dove sta la luna, visto da lì
	float orlo = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.5) * smoothstep(-0.10, 0.55, dot(n, lato));
	vec3 col = tinta_base * l + LUNA_COL * orlo * 0.42;
	float alt = max(dove.y + 0.55, 0.0);
	float f = 1.0 - exp(-max(quanto_dista - 20.0, 0.0) * 0.0025);
	f = 1.0 - (1.0 - f) * (1.0 - 0.94 * exp(-alt * 0.20) * smoothstep(25.0, 90.0, quanto_dista));
	return mix(mix(col, fumo_verso(az), f), LUCE_VARCO, sommerge(-v));
}

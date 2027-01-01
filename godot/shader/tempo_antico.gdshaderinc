// Quello che serve a tutto ciò che cade o corre col vento (antico_tempo, antico_schizzi, antico_radente): i numeri a caso di ogni pezzo, la quota del terreno, il lume di chi gioca.
uniform vec3 aria = vec3(0.2);           // la tinta della nebbia di adesso, già lineare (Tenebra.aria_ora)
uniform float lampo = 0.0;
// le quote della mappa (tempo_antico.gd). Nomi lunghi apposta: una uniform che si chiama come il parametro di una funzione di fx_pennello (`passo`) gli passa davanti, senza errori
uniform sampler2D quote_mappa : filter_linear, repeat_disable;
uniform vec2 quote_da = vec2(-300.0);
uniform float quote_passo = 2.0;
uniform float quote_lato = 301.0;
uniform float quote_acqua = -1000.0;
global uniform float notte;
global uniform vec4 chi_gioca;

vec4 caso4(uint n) {
	uvec4 v = (uvec4(n) + uvec4(7u, 101u, 907u, 4099u)) * uvec4(1597334677u, 3812015801u, 2798796415u, 1979697957u);
	v = (v ^ (v >> 15u)) * 2246822519u;
	v ^= v >> 13u;
	v *= 3266489917u;
	v ^= v >> 16u;
	return vec4(v & uvec4(0xffffffu)) / 16777216.0;
}

float quota(vec2 xz) { return max(textureLod(quote_mappa, ((xz - quote_da) / quote_passo + 0.5) / quote_lato, 0.0).r, quote_acqua); }

// di notte chi gioca porta un lume: quello che gli cade attorno lo prende
vec3 lume(vec3 p) { return vec3(1.0, 0.58, 0.28) * notte * 0.20 * exp(-max(distance(p, chi_gioca.xyz) - 0.8, 0.0) * 0.62); }

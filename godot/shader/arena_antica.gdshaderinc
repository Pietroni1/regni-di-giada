// Quello che hanno in comune le pietre dell'Arena nello stile antico (antico_arena, antico_arena_pietra, antico_petalone, antico_tamburo): la lacca color sangue che si scrosta, il bronzo che era oro, il modo di
// leggere la pelle. Le pelli stanno in `scolpite` (pelli_antiche.gdshaderinc).
#include "res://shader/pelli_antiche.gdshaderinc"
const vec3 LACCA = vec3(0.1050, 0.0190, 0.0130), LACCA_CUPA = vec3(0.0400, 0.0098, 0.0080), BOLO = vec3(0.0400, 0.0230, 0.0150);          // il cremisi dopo un secolo di pioggia, in fondo alle pieghe, e il gesso bruno che ci sta sotto
const vec3 BRONZO_V = vec3(0.0720, 0.0440, 0.0200), VERDERAME = vec3(0.0290, 0.0460, 0.0345), RENA = vec3(0.1120, 0.0760, 0.0460);
const vec3 BRACE = vec3(0.80, 0.215, 0.050);

// La mezza larghezza di un petalo lungo la sua lunghezza (0 = piede, 1 = punta): la stessa sagoma di tools/effetti/arena.py.
float sagoma(float t) {
	float q = clamp(t, 0.0, 1.0);
	return (1.0 - q) * (0.562 + q * (1.611 + q * (3.322 - 1.452 * q)));
}

// Una pelle letta in metri; `quanto` la ingrandisce (le macchie larghe: 3 o 4).
vec4 pelle_a(vec2 m, int quale, vec2 gx, vec2 gy, float quanto) {
	float k = 1.0 / (LATO * quanto);
	return textureGrad(scolpite, vec3(m * k, float(quale)), gx * k, gy * k);
}

// Le righe che l'acqua lascia su ciò che è a picco: `di_lato` e `su` in metri, `px` metri per punto dello schermo.
float colature(float di_lato, float su, float px) {
	return smoothstep(0.50, 0.78, textureLod(scolpite, vec3(di_lato / 2.6, -su / 46.0, 0.0), clamp(log2(px * AL_METRO * 1.6), 0.0, 6.0)).a);
}

vec3 cuscino(vec4 w, float orlo) { return rampa(mix(vec3(0.0250, 0.0275, 0.0095), vec3(0.0460, 0.0370, 0.0130), w.g), clamp(w.r + 0.25 * (orlo - 0.6), 0.0, 1.0)); }          // il muschio

// Il bronzo: bruno, chiaro solo dove le mani e il vento lo consumano, col verderame che cola.
vec3 bronzo(vec4 k, float spigolo, float pieghe) {
	float chiaro = (k.r + 0.34 * clamp(spigolo * 1.3 - 0.2, 0.0, 1.0) * (0.5 + k.b)) * mix(0.30, 1.04, smoothstep(0.06, 0.88, pieghe));
	return rampa(mix(BRONZO_V, VERDERAME, clamp(k.g * 0.85, 0.0, 1.0)), clamp(chiaro, 0.0, 1.0));
}

// … lo stesso, steso in piano: niente spigoli, e una tinta scelta da chi lo chiama.
vec3 bronzo_di(vec4 k, vec3 tinta, float ossido) { return rampa(mix(tinta, VERDERAME, clamp(k.g * (0.45 + ossido), 0.0, 1.0)), clamp(k.r + 0.05, 0.0, 1.0)); }

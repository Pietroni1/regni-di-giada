shader_type spatial;
// Pietra squadrata nello stile antico (piedistalli, cordoli, soglie, gradini): prende il posto di pietra.gdshader (Antico.RIFATTI) coi suoi stessi parametri. I corsi si contano da un bordo all'altro di ogni
// faccia, così nessun concio resta tagliato a metà; gli spigoli sono consumati e sbeccati, in cima c'è muschio, in fondo terra.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/faccia_antica.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.42, 0.40, 0.37);
uniform float concio = 0.75;         // lato dei conci in metri
uniform vec3 origine = vec3(0.0);
global uniform float bagnato;

void fragment() {
	if (mi_copre(pm, CAMERA_POSITION_WORLD)) discard;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), n = normalize(nm);
	vec2 ux = dFdx(UV), uy = dFdy(UV), per = metri_di(px, py, ux, uy);
	if (per.x <= 0.0) per = vec2(1.0);
	vec2 m = UV * per, gx = ux * per, gy = uy * per, t = m * AL_METRO, manca = (floor(t) + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.035 / max(length(px * s.x + py * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + px * s.x + py * s.y + NORMAL * 0.03;
	bool tonda = length(dFdx(nm)) + length(dFdy(nm)) > 1e-4, piano = abs(n.y) > 0.7;
	// la faccia: quanto è grande, e quanto si è lontani dai suoi orli
	vec2 tutta = per / vec2(3.0, 2.0), f = fract((m + manca) / tutta), orli = min(f, 1.0 - f) * tutta;
	if (tonda) { tutta.x = per.x; f.x = fract((m.x + manca.x) / per.x); orli.x = 9.0; }
	// i conci
	vec2 misura = piano ? vec2(concio * 1.3) : vec2(concio, concio * 0.59), quanti = max(floor(tutta / misura + 0.5), vec2(1.0));
	float largo = max(length(gx), length(gy));
	vec2 dove = f * quanti;
	float fila = floor(dove.y);
	if (quanti.x > 1.5 && !piano) dove.x += 0.5 * mod(fila, 2.0);
	vec2 id = vec2(floor(dove.x), fila), da = fract(dove), lato = tutta / quanti, fughe = min(da, 1.0 - da) * lato;
	if (quanti.x < 1.5) fughe.x = 9.0;
	if (quanti.y < 1.5) fughe.y = 9.0;
	float dado = a_caso(id + vec2(seme * 61.0 + floor(UV.x * 3.0) * 7.0, floor(UV.y * 2.0) * 13.0));
	vec2 mc = m + manca + floor(vec2(dado, fract(dado * 17.3)) * 256.0) / AL_METRO;
	int quale = fract(dado * 7.7) > 0.40 ? MARMO : PIETRA;
	vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(quale)), gx / LATO, gy / LATO);
	float macchie = textureGrad(scolpite, vec3((m + manca) / 7.0 + seme, 1.0), gx / 7.0, gy / 7.0).a, mangiato = textureGrad(scolpite, vec3(mc / 1.6, float(PIETRA)), gx / 1.6, gy / 1.6).a;
	float orlo = min(orli.x, orli.y), fuga = smoothstep(0.030, 0.008, min(fughe.x, fughe.y) - 0.040 * smoothstep(0.50, 0.90, mangiato)) * min(1.0, 0.04 / max(largo, 0.001));
	// lo spigolo: consunto e chiaro; dove è saltato via si vede il rotto
	float sbecco = smoothstep(0.55, 0.80, mangiato) * 0.055, spigolo = smoothstep(0.030, 0.006, abs(orlo - sbecco)) * min(1.0, 0.05 / max(largo, 0.001));
	float chiaro = k.r + 0.17 * spigolo * (0.55 + 0.9 * k.b) + 0.14 * (macchie - 0.5) - 0.13 * step(orlo, sbecco - 0.006);
	float basso = piano ? 1.0 : smoothstep(0.0, 0.55, (1.0 - f.y) * tutta.y);
	vec3 tinta = antica(colore, 0.55), c = rampa(mix(tinta, vec3(0.066, 0.061, 0.032), k.g * 0.55), clamp(chiaro * mix(0.62, 1.0, basso), 0.0, 1.0)) * (0.80 + 0.40 * dado);
	c = mix(c, c * vec3(0.82, 0.66, 0.48), (1.0 - basso) * 0.8);
	float cola = piano ? 0.0 : smoothstep(0.52, 0.80, textureLod(scolpite, vec3((m.x + manca.x) / 2.6 + seme, UV.y / 9.0, 0.0), clamp(log2(largo * AL_METRO * 1.6), 0.0, 6.0)).a);
	c *= (1.0 - 0.42 * cola) * (1.0 - 0.70 * fuga);
	// il muschio: sui ripiani e al piede, a cuscini
	float su = (n.y > 0.5 ? 0.62 + 0.25 * smoothstep(0.25, 0.0, orlo) : 0.16 + 0.55 * (1.0 - basso)) + (macchie - 0.5) * 1.3 + fuga * 0.12;
	if (su > 0.92) {
		vec4 w = textureGrad(scolpite, vec3((m + manca) / LATO, float(MUSCHIO)), gx / LATO, gy / LATO);
		c = rampa(mix(vec3(0.0250, 0.0275, 0.0095), vec3(0.0460, 0.0370, 0.0130), w.g), clamp(w.r + 0.25 * (smoothstep(0.92, 1.2, su) - 0.6), 0.0, 1.0));
	} else c *= mix(0.55, 1.0, smoothstep(0.92, 0.82, su));
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	ROUGHNESS = 1.0;
	if (tonda) NORMAL = normalize(NORMAL + dFdx(NORMAL) * s.x + dFdy(NORMAL) * s.y);
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

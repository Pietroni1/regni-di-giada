shader_type spatial;
// La pietra lavorata dell'Arena (parapetto, spalti, porte, podi, merli) nello stile antico: prende il posto di arena_pietra.gdshader (Antico.RIFATTI) coi suoi stessi parametri.
// Nei colori dei vertici: R = luce nelle pieghe, G = 0 dove c'era l'oro (bronzo), B = spigoli, A = il tono di quel concio.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/arena_antica.gdshaderinc"

uniform vec3 centro = vec3(0.0);
uniform vec3 colore : source_color = vec3(0.47, 0.42, 0.42);
uniform vec3 colore2 : source_color = vec3(0.36, 0.30, 0.34);
uniform float muschio = 0.6;
uniform float polvere = 0.5;
uniform float grande = 0.0;          // architravi e tetti: a meno di tanti metri dagli occhi, se coprono chi gioca, svaniscono per intero
uniform float ottone = 0.0;          // 1 = tutto il pezzo è bronzo (il bocciolo in cima alle porte)
uniform float smalto = 0.0;          // 1 = coppi: terra smaltata, che perde lo smalto a scaglie
global uniform float notte;
global uniform float bagnato;

varying vec3 pl;
varying vec3 nl;
varying vec3 pm;
varying vec3 nm;
varying flat vec3 storta;

void vertex() {
	pl = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	nl = NORMAL;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centro;
	nm = mat3(MODEL_MATRIX) * NORMAL;
	float s = dot(floor((MODEL_MATRIX[3].xz - centro.xz) * 4.0), vec2(0.1371, 0.2917));
	storta = floor(fract(vec3(s, s * 1.73 + 0.3, s * 2.31 + 0.7)) * 256.0) / AL_METRO;
}

void fragment() {
	if (grande > 0.0 ? mi_copre_grande(pm + centro, CAMERA_POSITION_WORLD, grande) : mi_copre(pm + centro, CAMERA_POSITION_WORLD)) discard;
	vec3 n0 = normalize(nl), an = abs(n0), p = vec3(pl.x, -pl.y, pl.z), px = dFdx(p), py = dFdy(p);
	bool piano = an.y > 0.74, lat = an.x > an.z;
	float blocco = COLOR.a;
	vec2 m = piano ? p.xz : (lat ? p.zy : p.xy), gx = piano ? px.xz : (lat ? px.zy : px.xy), gy = piano ? py.xz : (lat ? py.zy : py.xy);
	m += piano ? storta.xz : (lat ? storta.zy : storta.xy);
	vec2 t = m * AL_METRO, manca = (floor(t) + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy);
	vec3 vx = dFdx(VERTEX), vy = dFdy(VERTEX);
	s *= min(1.0, 0.035 / max(length(vx * s.x + vy * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + vx * s.x + vy * s.y + NORMAL * 0.06;
	vec4 v = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	vec3 n = normalize(normalize(nm) + dFdx(nm) * s.x + dFdy(nm) * s.y), q = pm + dFdx(pm) * s.x + dFdy(pm) * s.y;
	float pieghe = v.r, spigolo = v.b, largo = max(length(gx), length(gy));
	bool oro = v.g < 0.5 || ottone > 0.5;
	// ogni concio ha il suo tono e il suo pezzo di pelle: metà sbozzati, metà levigati
	float dado = fract(blocco * 7.3 + storta.x * 3.1);
	vec2 mc = m + manca + floor(vec2(dado, fract(dado * 17.3)) * 256.0) / AL_METRO;
	int quale = oro ? BRONZO : (fract(dado * 5.7) > 0.45 ? MARMO : PIETRA);
	vec4 k = pelle_a(mc, quale, gx, gy, 1.0);
	float macchie = pelle_a(m + manca + 0.9, MARMO, gx, gy, 3.5).a, piano_ = smoothstep(0.55, 0.92, n.y);
	vec3 c;
	if (oro) c = bronzo(k, spigolo, pieghe);
	else {
		vec3 tinta = antica(mix(colore2, colore, clamp(0.35 + 0.60 * blocco + (macchie - 0.5) * 1.2, 0.0, 1.0)), 0.75) * 1.04, sotto = vec3(0.060, 0.056, 0.030);
		float quanta = 0.50;
		if (smalto > 0.5) { tinta = mix(LACCA_CUPA, LACCA * 0.72, blocco) * 1.05; sotto = antica(vec3(0.20, 0.11, 0.065), 0.5) * 0.80; quanta = 1.0; k.g = smoothstep(0.50, 0.62, k.a + 0.34 * (macchie - 0.5) + 0.22 * spigolo + 0.25 * (dado - 0.5)); }
		float chiaro = (k.r + 0.22 * clamp(spigolo * 1.25 - 0.15, 0.0, 1.0) * (0.5 + k.b) + 0.16 * (macchie - 0.5)) * mix(0.30, 1.04, smoothstep(0.06, 0.88, pieghe));
		c = rampa(mix(tinta, sotto, clamp(k.g * quanta, 0.0, 1.0)), clamp(chiaro, 0.0, 1.0)) * (0.80 + 0.36 * dado);
		c = mix(c, c * vec3(0.80, 0.66, 0.50), smoothstep(0.75, 0.25, pieghe) * 0.8);
	}
	vec2 giro = normalize(vec2(nm.z, -nm.x) + 1e-4);
	float cola = colature(dot(q.xz, giro), q.y, largo) * (1.0 - piano_);
	c *= 1.0 - 0.48 * cola;
	// la sabbia: al piede di ciò che guarda il campo e sui ripiani, dentro le fughe
	float sab = polvere * (smoothstep(0.55, 0.0, q.y + 0.8 * (macchie - 0.5)) * 0.9 + piano_ * smoothstep(0.95, 0.30, pieghe + (macchie - 0.5) * 1.6)) + 0.35 * (k.b < 0.35 ? polvere * piano_ : 0.0);
	if (!oro && sab > 0.52) c = rampa(RENA * 0.80, clamp(0.40 + 0.35 * (k.r - 0.4) + 0.30 * (sab - 0.8), 0.0, 1.0));
	else if (!oro) c *= mix(0.72, 1.0, smoothstep(0.52, 0.38, sab));
	// il muschio: nelle pieghe in ombra, a cuscini
	float su = n.y * 0.70 + smoothstep(0.8, 0.3, pieghe) * 0.34 + smoothstep(1.4, 0.0, q.y) * 0.25 + (macchie - 0.5) * 1.5 + (k.b - 0.5) * 0.12, limite = mix(1.55, 1.02, clamp(muschio, 0.0, 1.0));
	if (!oro && n.y > -0.3 && su > limite) c = cuscino(pelle_a(m + manca, MUSCHIO, gx, gy, 1.0), smoothstep(limite, limite + 0.25, su)) * mix(0.45, 1.0, pieghe);
	else if (!oro) c *= mix(0.60, 1.0, smoothstep(limite, limite - 0.10, su));
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

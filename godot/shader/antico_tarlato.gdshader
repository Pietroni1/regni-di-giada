shader_type spatial;
// Il legno morto delle terre aperte (alberi secchi, ceppi, pali, carri, ruote, casse) nello stile antico: prende il posto di tarlato.gdshader (Antico.RIFATTI) coi suoi stessi parametri. La fibra dipinta
// (tools/antico/scolpite.py, pelle `legno`) corre lungo il ramo; la scorza viene via a scaglie lunghe e sotto si vede il legno argento. Passato per il traduttore, da vicino era cartone a chiazze.
// Le UV sono metri (attorno al ramo, lungo il ramo). Nei colori dei vertici: R = luce nelle pieghe, G = 0 legno nudo (squarci, tagli), B = spigoli, A = 0 il terzo materiale (carbone, oppure corda e paglia).
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform vec3 scorza : source_color = vec3(0.385, 0.345, 0.305);
uniform vec3 nudo : source_color = vec3(0.60, 0.53, 0.43);
uniform vec3 terzo : source_color = vec3(0.10, 0.09, 0.09);
uniform float terzo_arso = 1.0;          // 1 = carbone, 0 = corda, paglia
uniform float solchi = 1.0;              // quanta scorza c'è; 0 = pali, assi, manici
uniform float muschio = 0.55;
uniform float piede = 1.7;               // fin dove sale il muschio, in metri dall'origine della forma
uniform float licheni = 0.6;
uniform float neve = 0.0;
global uniform float notte;
global uniform float bagnato;

varying vec3 ps;
varying vec3 nm;
varying vec3 pm;
varying flat vec2 storta;

void vertex() {
	ps = mat3(MODEL_MATRIX) * VERTEX;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = dot(floor(MODEL_MATRIX[3].xz * 4.0), vec2(0.1371, 0.2917));
	storta = floor(fract(vec2(s, s * 1.73 + 0.3)) * 256.0) / AL_METRO;
}

void fragment() {
	if (mi_copre(pm, CAMERA_POSITION_WORLD)) discard;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec2 m = UV + storta, gx = dFdx(UV), gy = dFdy(UV), t = m * AL_METRO, manca = (floor(t) + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.035 / max(length(px * s.x + py * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + px * s.x + py * s.y + NORMAL * 0.05;
	vec4 v = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	vec3 n = normalize(nm + dFdx(nm) * s.x + dFdy(nm) * s.y), q = ps + dFdx(ps) * s.x + dFdy(ps) * s.y;
	vec2 mc = m + manca;
	float pieghe = v.r, spigolo = v.b, altra = step(0.5, 1.0 - v.a);
	int quale = altra > 0.5 ? (terzo_arso > 0.5 ? PIETRA : TELA) : LEGNO;
	vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(quale)), gx / LATO, gy / LATO);
	float macchie = textureGrad(scolpite, vec3(mc / 9.0 + 0.3, 1.0), gx / 9.0, gy / 9.0).a, chiaro = k.r;
	vec3 c;
	if (altra > 0.5) c = antica(terzo, 0.55) * (terzo_arso > 0.5 ? 0.45 : 0.80);
	else {
		// dove la scorza se n'è andata: gli squarci scolpiti, e le scaglie dipinte
		float via = solchi > 0.0 ? smoothstep(0.40, 0.55, k.g * 0.62 + (macchie - 0.5) * 1.3 + 0.30 * spigolo) : 0.0, nuda = max(step(0.5, 1.0 - v.g), via * step(0.15, solchi));
		vec3 legno = antica(nudo, 0.55) * 0.66, pelle = antica(scorza, 0.55) * mix(0.62, 0.40, clamp(solchi, 0.0, 1.0));
		c = mix(pelle, legno, nuda);
		chiaro = mix(0.40 + (k.r - 0.40) * (1.0 + 0.5 * solchi), k.r, nuda);
		c = mix(c, vec3(0.058, 0.056, 0.031), licheni * 0.55 * (1.0 - nuda) * smoothstep(0.52, 0.64, macchie + 0.16 * (k.b - 0.5)));
	}
	chiaro += 0.20 * clamp(spigolo * 1.25 - 0.15, 0.0, 1.0) * (0.5 + k.b) + 0.16 * (macchie - 0.5);
	chiaro *= mix(0.30, 1.04, smoothstep(0.06, 0.88, pieghe));
	c = rampa(c, clamp(chiaro, 0.0, 1.0));
	c = mix(c, c * vec3(0.80, 0.66, 0.50), smoothstep(0.75, 0.25, pieghe) * 0.8);
	// il muschio: al piede, e sopra i rami coricati
	float lana = muschio * (1.0 - altra);
	if (lana > 0.02) {
		float su = n.y * 0.72 + smoothstep(piede, piede - max(0.25, piede * 0.94), q.y) * 0.62 + (macchie - 0.5) * 1.25 + (k.b - 0.5) * 0.14, limite = mix(1.30, 0.74, clamp(lana, 0.0, 1.0));
		if (su > limite) {
			vec4 w = textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO);
			c = rampa(mix(vec3(0.0250, 0.0275, 0.0095), vec3(0.0460, 0.0370, 0.0130), w.g), clamp(w.r + 0.25 * (smoothstep(limite, limite + 0.25, su) - 0.6), 0.0, 1.0)) * mix(0.45, 1.0, pieghe);
		} else c *= mix(0.55, 1.0, smoothstep(limite, limite - 0.11, su));
	}
	if (neve > 0.0) {
		float su = n.y + (k.b - 0.5) * 0.35 + (macchie - 0.5) * 0.5;
		if (su > 0.55 && pieghe > 0.20) c = vec3(0.300, 0.305, 0.300) * (0.72 + 0.50 * textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO).r);
		else c *= mix(0.60, 1.0, smoothstep(0.55, 0.43, su));
	}
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	EMISSION = c * vec3(0.62, 0.60, 0.55) * 0.16 * notte * pieghe * (0.35 + 0.65 * clamp(n.y * 0.5 + 0.5, 0.0, 1.0));          // un filo di luna: senza, di notte i rami spariscono nel cielo
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

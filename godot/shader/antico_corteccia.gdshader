shader_type spatial;
// I tronchi nello stile antico: prende il posto di corteccia.gdshader (Antico.RIFATTI). Le pelli sono dipinte (tools/antico/scolpite.py): la scorza a placche dei pini, le fasce coricate dei ciliegi, la
// fibra spaccata degli aceri. Le canne di bambù si fanno qui: fibra, nodi col collare di cera, muffa. Passati per il traduttore i tronchi erano lisci e rosa, e le canne di plastica.
// Le UV: in orizzontale quattro colonne, una per specie, e dentro la colonna il giro del fusto; in verticale la lunghezza (1 = 2,86 metri).
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

const int SCORZA = 8, CILIEGIO = 9;
const float GIRO = 2.66, LUNGO = 2.86;
global uniform float notte;
global uniform float bagnato;

varying vec3 pm;
varying vec3 nm;
varying flat vec4 pianta;          // dove sta (x, z), a che quota ha il piede, e un numero suo

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	pianta = vec4(MODEL_MATRIX[3].x, MODEL_MATRIX[3].z, MODEL_MATRIX[3].y, a_caso(floor(MODEL_MATRIX[3].xz * 4.0)));
}

void fragment() {
	int specie = int(floor(clamp(UV.x, 0.0, 0.999) * 4.0));
	if (specie == 3 ? mi_copre_canna(pm, CAMERA_POSITION_WORLD) : mi_copre_tronco(pianta.xy, pm, CAMERA_POSITION_WORLD)) discard;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	// quanti metri fa il giro: il piede è grosso, i rami sottili. Si va a ottave, sennò la pelle si stirerebbe da un anello all'altro
	float det = ux.x * uy.y - uy.x * ux.y, per = abs(det) > 1e-14 ? length(px * uy.y - py * ux.y) / abs(det) : GIRO;
	vec2 scala = vec2(GIRO * exp2(clamp(floor(log2(max(per, 0.01) / GIRO) + 0.5), -2.0, 2.0)), -LUNGO), mia = floor(fract(vec2(pianta.w, pianta.w * 37.3)) * 256.0) / AL_METRO;
	vec2 m = UV * scala + mia, gx = ux * scala, gy = uy * scala, t = m * AL_METRO, manca = (floor(t) + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy), mc = m + manca;
	s *= min(1.0, 0.035 / max(length(px * s.x + py * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + px * s.x + py * s.y + NORMAL * 0.05;
	vec3 n = normalize(nm + dFdx(nm) * s.x + dFdy(nm) * s.y);
	float alto = pm.y + dFdx(pm.y) * s.x + dFdy(pm.y) * s.y - pianta.z;
	vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(specie == 0 ? SCORZA : specie == 1 ? CILIEGIO : LEGNO)), gx / LATO, gy / LATO);
	float macchie = textureGrad(scolpite, vec3(mc / 9.0 + 0.3, 1.0), gx / 9.0, gy / 9.0).a, chiaro = k.r;
	vec3 c;
	if (specie < 3) {
		vec3 pelle = specie == 0 ? vec3(0.056, 0.045, 0.035) : specie == 1 ? vec3(0.062, 0.043, 0.035) : vec3(0.066, 0.058, 0.044);
		vec3 sotto = specie == 0 ? vec3(0.088, 0.046, 0.025) : specie == 1 ? vec3(0.098, 0.066, 0.041) : vec3(0.078, 0.060, 0.040);
		c = mix(pelle, sotto, k.g * (specie == 2 ? 0.45 : 0.75)) * (0.84 + 0.32 * fract(pianta.w * 5.7));
		chiaro += 0.20 * (macchie - 0.5);
		c = mix(c, vec3(0.066, 0.064, 0.038), 0.55 * smoothstep(0.55, 0.66, macchie + 0.16 * (k.b - 0.5)) * (1.0 - k.g));          // licheni
		c = rampa(c, clamp(chiaro, 0.0, 1.0));
		// il muschio: al piede, e sopra i rami coricati
		float su = n.y * 0.66 + smoothstep(1.5, 0.05, alto) * 0.62 + (macchie - 0.5) * 1.25 + (k.b - 0.5) * 0.16;
		if (su > 0.92) {
			vec4 w = textureGrad(scolpite, vec3(mc / LATO, float(MUSCHIO)), gx / LATO, gy / LATO);
			c = rampa(mix(vec3(0.0270, 0.0300, 0.0105), vec3(0.0500, 0.0400, 0.0140), w.g), clamp(w.r + 0.25 * (smoothstep(0.92, 1.17, su) - 0.6), 0.0, 1.0));
		} else c *= mix(0.74, 1.0, smoothstep(0.92, 0.85, su));
		c *= mix(vec3(0.66, 0.55, 0.44), vec3(1.0), smoothstep(0.02, 0.40, alto));          // la terra che schizza
	} else {
		// la canna: 48 centimetri da un nodo all'altro
		float f = fract((mc.y - mia.y) / scala.y * 6.0) * 0.477, sotto = 0.477 - f, eta = pianta.w + (macchie - 0.5) * 0.7;
		c = mix(vec3(0.058, 0.074, 0.025), vec3(0.104, 0.088, 0.033), smoothstep(0.15, 0.85, eta));
		c = mix(c, vec3(0.110, 0.078, 0.042), smoothstep(0.80, 0.88, fract(pianta.w * 7.3) + (macchie - 0.5) * 0.15));          // una su sei è secca
		chiaro = 0.43 + (k.r - 0.40) * 0.42 - 0.20 * smoothstep(0.58, 0.72, macchie);
		float cera = smoothstep(0.062, 0.030, sotto) * smoothstep(0.010, 0.014, sotto);
		c = mix(c, vec3(0.150, 0.142, 0.100), cera * (0.55 + 0.5 * (k.r - 0.4)));
		chiaro += f < 0.0126 ? 0.26 : sotto < 0.0126 ? -0.34 : f < 0.04 ? -0.07 : 0.0;
		c = rampa(c, clamp(chiaro, 0.0, 1.0)) * mix(0.62, 1.0, smoothstep(0.0, 0.55, alto));
	}
	c *= mix(0.74, 1.0, smoothstep(-0.9, 0.1, n.y));
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	EMISSION = c * vec3(0.62, 0.60, 0.55) * 0.16 * notte * (0.35 + 0.65 * clamp(n.y * 0.5 + 0.5, 0.0, 1.0));          // un filo di luna: senza, di notte i tronchi spariscono nel buio
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

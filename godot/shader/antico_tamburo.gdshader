shader_type spatial;
// I tamburi e i gong dell'Arena nello stile antico: prende il posto di tamburo.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Legno laccato che si scrosta, borchie e anelli di bronzo (G = 0) e il terzo
// materiale (A = 0): la pelle dei tamburi, unta e tirata, col loto dipinto mezzo cancellato dai colpi, o il bronzo battuto dei gong.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/arena_antica.gdshaderinc"

uniform float gong = 0.0;                 // 1 = il terzo materiale è bronzo
uniform float alto = 2.05;                // a che altezza sta il mezzo del disco
uniform vec4 lume = vec4(0.0);            // la lanterna di pietra lì accanto: dove sta (metri del pezzo) e fin dove arriva
uniform vec3 lume_colore : source_color = vec3(1.0, 0.72, 0.46);
global uniform float notte;
global uniform float bagnato;

varying vec3 pl;
varying vec3 nl;
varying vec3 mondo;

void vertex() { pl = VERTEX; nl = NORMAL; mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	if (mi_copre(mondo, CAMERA_POSITION_WORLD)) discard;
	vec3 an = abs(normalize(nl)), p = vec3(pl.x, -pl.y, pl.z), px = dFdx(p), py = dFdy(p);
	bool piano = an.y > 0.74, lat = an.x > an.z;
	vec2 m = piano ? p.xz : (lat ? p.zy : p.xy), gx = piano ? px.xz : (lat ? px.zy : px.xy), gy = piano ? py.xz : (lat ? py.zy : py.xy);
	vec2 tt = m * AL_METRO, manca = (floor(tt) + 0.5 - tt) / AL_METRO, s = al_centro(manca, gx, gy);
	vec3 vx = dFdx(VERTEX), vy = dFdy(VERTEX);
	s *= min(1.0, 0.035 / max(length(vx * s.x + vy * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + vx * s.x + vy * s.y + NORMAL * 0.05;
	vec4 v = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	vec3 n = normalize(nl + dFdx(nl) * s.x + dFdy(nl) * s.y), q = pl + dFdx(pl) * s.x + dFdy(pl) * s.y;
	vec2 mc = m + manca;
	float pieghe = v.r, macchie = pelle_a(mc + 0.7, MARMO, gx, gy, 1.3).a, buio = mix(0.30, 1.04, smoothstep(0.06, 0.88, pieghe)), pixel = max(length(gx), length(gy));
	// il legno: la vena corre per il lungo delle travi e delle doghe (che nei tamburi vanno da una pelle all'altra)
	vec2 ml = lat || piano ? mc : mc.yx, lx = lat || piano ? gx : gx.yx, ly = lat || piano ? gy : gy.yx;
	if (gong > 0.5 && !piano && abs(q.x) > 1.25) { ml = mc; lx = gx; ly = gy; }          // i montanti stanno in piedi
	vec4 k = pelle_a(ml, LEGNO, lx, ly, 1.0);
	float tiene = 0.60 + 1.0 * (macchie - 0.5) + 0.35 * (k.a - 0.5) - 0.50 * smoothstep(0.45, 0.95, v.b), crosta = smoothstep(0.05, 0.01, abs(tiene - 0.515)) * min(1.0, 0.03 / max(pixel, 0.001));
	float chiaro = k.r + 0.24 * clamp(v.b * 1.25 - 0.15, 0.0, 1.0) * (0.5 + k.b);
	vec3 c = tiene > 0.5 ? rampa(mix(LACCA_CUPA, LACCA, 0.72), clamp((0.40 + 0.7 * (chiaro - 0.4)) * buio, 0.0, 1.0)) * (1.0 + 0.5 * crosta) : mix(rampa(vec3(0.046, 0.031, 0.019), clamp(chiaro * buio, 0.0, 1.0)), BOLO * (0.5 + k.r), crosta * 0.8);
	bool terzo = v.a < 0.5;
	if (terzo) {
		vec2 d = q.xy - vec2(0.0, alto);
		float r = length(d), a = atan(d.x, d.y);
		if (gong > 0.5) {          // battuto a martello: cerchi di ammaccature; in mezzo, dove lo colpiscono, il bronzo è nudo
			vec4 b = pelle_a(mc, BRONZO, gx, gy, 1.0);
			float battuto = a_caso(vec2(floor(r * 17.0), floor(a * (2.0 + floor(r * 17.0)) * 1.1))), patina = smoothstep(0.38, 0.62, macchie + 0.35 * (r - 0.45) + 0.4 * (0.6 - pieghe));
			c = rampa(mix(BRONZO_V * mix(1.35, 1.0, smoothstep(0.10, 0.36, r)), VERDERAME, clamp(b.g * 0.5 + 0.75 * patina, 0.0, 1.0)), clamp((b.r + 0.20 * (battuto - 0.5) + 0.14 * smoothstep(0.34, 0.14, r)) * buio, 0.0, 1.0));
		} else {
			vec4 b = pelle_a(mc, MARMO, gx, gy, 1.0);
			float battuta = smoothstep(0.50, 0.12, r + 0.5 * (macchie - 0.5)), vene = smoothstep(0.50, 0.66, pelle_a(mc.yx + 0.4, PIETRA, gx.yx, gy.yx, 0.6).a);
			c = rampa(mix(vec3(0.088, 0.064, 0.039), vec3(0.046, 0.028, 0.016), clamp(0.55 * battuta + 0.5 * vene * 0.5 + 0.9 * smoothstep(0.66, 0.92, r) + 0.6 * (macchie - 0.5), 0.0, 1.0)), clamp((0.40 + 0.6 * (b.r - 0.4)) * buio, 0.0, 1.0));
			float g = 0.7853982, dipinto = 0.0, filo = 0.0;
			for (int i = 0; i < 2; i++) {
				float as = mod(a + g * (0.5 + 0.5 * float(i)), g) - g * 0.5, t = (r * cos(as) - 0.10) / (i == 0 ? 0.50 : 0.62);
				float w = 0.170 * sagoma(t) * step(0.0, t) * step(t, 1.0) - abs(r * sin(as)), dentro = step(0.0, w) * (1.0 - dipinto);
				dipinto = max(dipinto, dentro);
				filo = max(filo * (1.0 - dentro), dentro * step(w, 0.022));
			}
			float resta = step(0.46, macchie + 0.35 * (k.a - 0.5) + 0.30 * smoothstep(0.05, 0.45, r) - 0.12), anello = step(abs(r - 0.775), 0.022);
			c = mix(c, rampa(filo > 0.5 || r < 0.1 ? vec3(0.018, 0.010, 0.008) : LACCA, clamp((0.38 + 0.7 * (b.r - 0.4)) * buio, 0.0, 1.0)), max(dipinto, max(anello, step(r, 0.1))) * resta * 0.86);
		}
	}
	if (v.g < 0.5) c = bronzo(pelle_a(mc, BRONZO, gx, gy, 1.0), v.b, pieghe);
	c = mix(c, c * vec3(0.80, 0.66, 0.50), smoothstep(0.75, 0.25, pieghe) * 0.7);
	ALBEDO = c * (1.0 - 0.20 * bagnato);
	ROUGHNESS = 1.0;
	vec3 nn = normalize(mat3(MODEL_MATRIX) * n);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	if (lume.w > 0.0 && notte > 0.01) {          // la lanterna accanto luce vera non ne ha: qui il suo chiarore, a gradini come gli altri
		vec3 w = lume.xyz - q;
		float d = length(w), arriva = pow(clamp(1.0 - d / lume.w, 0.0, 1.0), 1.5) * mix(0.35, 1.0, pieghe) * (0.20 + 0.80 * clamp(dot(nn, mat3(MODEL_MATRIX) * (w / d)), 0.0, 1.0));
		EMISSION = (c + 0.003) * lume_antico(lume_colore) * floor(arriva * 20.0 + 0.5) / 20.0 * 3.4 * notte;
	}
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

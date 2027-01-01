shader_type spatial;
// Travi, pali e assi nello stile antico: prende il posto di legno.gdshader (Antico.RIFATTI) coi suoi stessi parametri. La fibra corre lungo il pezzo; le tinte accese sono lacche che si scrostano e lasciano vedere
// il legno grigio; le teste delle travi hanno gli anelli.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/faccia_antica.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.20, 0.12, 0.08);
global uniform float bagnato;

void fragment() {
	if (mi_copre(pm, CAMERA_POSITION_WORLD)) discard;
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), n = normalize(nm);
	vec2 ux = dFdx(UV), uy = dFdy(UV), per = metri_di(px, py, ux, uy);
	if (per.x <= 0.0) per = vec2(1.0);
	vec2 m = UV * per, gx = ux * per, gy = uy * per, t = m * AL_METRO, manca = (floor(t) + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy);
	s *= min(1.0, 0.035 / max(length(px * s.x + py * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + px * s.x + py * s.y + NORMAL * 0.03;
	bool tonda = length(dFdx(nm)) + length(dFdy(nm)) > 1e-4;
	vec2 tutta = per / vec2(3.0, 2.0), f = fract((m + manca) / tutta), orli = min(f, 1.0 - f) * tutta, mc = m + manca, hx = gx, hy = gy;
	if (tonda) orli.x = 9.0;
	bool testa = !tonda && max(tutta.x, tutta.y) < 0.62 && abs(tutta.x - tutta.y) < 0.25 * max(tutta.x, tutta.y);          // la testa di una trave è quasi quadrata
	if (!tonda && tutta.x > tutta.y) { mc = mc.yx; hx = hx.yx; hy = hy.yx; }          // la pelle ha la fibra in verticale
	mc += floor(vec2(seme, fract(seme * 9.1)) * 256.0) / AL_METRO + vec2(floor(UV.x * 3.0), floor(UV.y * 2.0)) * 0.7;
	vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(LEGNO)), hx / LATO, hy / LATO);
	float macchie = textureGrad(scolpite, vec3(mc / 7.0 + 0.4, 1.0), hx / 7.0, hy / 7.0).a, largo = max(length(gx), length(gy));
	vec3 tinta = antica(colore, 0.55);
	float acceso = smoothstep(0.45, 1.0, (max(colore.r, max(colore.g, colore.b)) - min(colore.r, min(colore.g, colore.b))) / max(max(colore.r, max(colore.g, colore.b)), 0.001));          // lacca?
	float chiaro = k.r, orlo = min(orli.x, orli.y);
	if (testa) {
		vec2 q = (f - vec2(0.5 + 0.10 * (seme - 0.5), 0.47)) * tutta;
		float r = length(q) * 46.0 + 1.6 * macchie, giro = abs(fract(r) - 0.5) * 2.0;
		chiaro = 0.30 + 0.20 * giro - 0.30 * smoothstep(0.06, 0.0, abs(atan(q.y, q.x) - 0.7 - 2.0 * (seme - 0.5))) * step(0.02, length(q));
	}
	chiaro += 0.16 * smoothstep(0.022, 0.004, orlo) * min(1.0, 0.03 / max(largo, 0.001)) + 0.14 * (macchie - 0.5);
	float nudo = testa ? 1.0 : clamp(k.g * 1.1 + smoothstep(0.030, 0.0, orlo) * step(0.45, k.b) - 0.10, 0.0, 1.0);
	vec3 grigio = vec3(0.062, 0.050, 0.037);
	vec3 c = rampa(mix(mix(tinta, tinta * 0.72 + grigio * 0.18, nudo), mix(tinta, grigio, nudo), acceso), clamp(chiaro, 0.0, 1.0));
	c = mix(c, c * vec3(0.70, 0.62, 0.50), smoothstep(0.45, 0.0, (1.0 - f.y) * tutta.y) * step(abs(n.y), 0.7) * 0.6);
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	ROUGHNESS = 1.0;
	if (tonda) NORMAL = normalize(NORMAL + dFdx(NORMAL) * s.x + dFdy(NORMAL) * s.y);
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

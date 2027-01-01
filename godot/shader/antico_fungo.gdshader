shader_type spatial;
// I funghi sparsi nel mondo e i cuscini di foglie del Giardino nello stile antico: prende il posto di tenebra_fungo.gdshader (Antico.RIFATTI), con gli stessi dati. COLOR.a dice che cosa è: 0,96 il gambo,
// 0,975 le lamelle, 0,992 l'orlo del cappello, 1 il cappello; sotto 0,95 un cuscino di foglie (0 solo fiori). COLOR.rgb è la tinta del posto: qui resta solo nel filo di luce fra le lamelle, di notte.
// Passati per il traduttore avevano toppe verde menta e rosse, da tuta mimetica.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/pelli_antiche.gdshaderinc"
#include "res://shader/comune.gdshaderinc"
global uniform float notte;
global uniform float bagnato;
global uniform sampler2D foglie : filter_nearest_mipmap, repeat_disable;

varying vec3 pm;
varying vec3 nm;
varying vec4 tinta;
varying flat float mio;

void vertex() {
	pm = VERTEX * length(MODEL_MATRIX[0].xyz);          // in metri, ma attaccato al fungo
	nm = NORMAL;
	tinta = COLOR;
	mio = a_caso(floor(MODEL_MATRIX[3].xz * 8.0));
}

void fragment() {
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), an = abs(nm), qx = dFdx(pm), qy = dFdy(pm);
	bool piano = an.y > max(an.x, an.z), di_lato = an.x > an.z;
	vec2 m = piano ? pm.xz : di_lato ? vec2(pm.z, -pm.y) : vec2(pm.x, -pm.y), gx = piano ? qx.xz : di_lato ? vec2(qx.z, -qx.y) : vec2(qx.x, -qx.y), gy = piano ? qy.xz : di_lato ? vec2(qy.z, -qy.y) : vec2(qy.x, -qy.y);
	m += floor(vec2(mio, fract(mio * 31.7)) * 256.0) / AL_METRO;
	vec2 t = m * AL_METRO, manca = (floor(t) + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy), mc = m + manca;
	s *= min(1.0, 0.03 / max(length(px * s.x + py * s.y), 1e-4));
	LIGHT_VERTEX = VERTEX + px * s.x + py * s.y + NORMAL * 0.02;
	vec2 uv = UV + dFdx(UV) * s.x + dFdy(UV) * s.y;
	vec3 n = normalize(nm + dFdx(nm) * s.x + dFdy(nm) * s.y), c;
	float luce = 0.0;
	if (tinta.a > 0.95) {
		bool cappello = tinta.a > 0.984, sotto = tinta.a > 0.968 && !cappello;
		vec4 k = textureGrad(scolpite, vec3(mc / LATO, float(cappello ? OSSO : LEGNO)), gx / LATO, gy / LATO);
		float giro = floor(uv.x * 46.0) / 46.0, raggi = rum(vec2(giro * 61.0, uv.y * 2.6 + mio * 9.0)), quale = fract(mio * 5.3);
		if (cappello) {
			// di cuoio: scuro in punta, sbiadito e crepato verso l'orlo, con le squame di quando è uscito da terra
			vec3 cuoio = quale < 0.55 ? vec3(0.070, 0.032, 0.020) : quale < 0.85 ? vec3(0.064, 0.046, 0.026) : vec3(0.082, 0.064, 0.043);
			c = mix(cuoio * 0.62, mix(cuoio, vec3(0.120, 0.088, 0.055), 0.50), smoothstep(0.15, 0.95, uv.y + (raggi - 0.5) * 0.45));
			float squama = step(0.66, rum(mc * 21.0)) * step(0.50, rum(mc * 7.0 + 4.0)) * smoothstep(0.98, 0.70, uv.y);
			float crepa = step(0.80, raggi) * smoothstep(0.62, 0.90, uv.y);
			c = rampa(mix(c, vec3(0.135, 0.108, 0.072), squama * 0.9), clamp(k.r + (raggi - 0.5) * 0.30 - 0.26 * crepa + 0.10 * squama, 0.0, 1.0));
			c *= mix(1.0, 0.55, smoothstep(0.93, 1.0, uv.y) * (1.0 - squama));
		} else if (sotto) {
			float lama = fract(uv.x * 30.0);
			c = rampa(vec3(0.088, 0.064, 0.040), lama < 0.5 ? 0.46 : 0.12) * mix(0.45, 1.0, smoothstep(0.15, 0.9, uv.y));
			luce = (lama < 0.5 ? 0.16 : 1.0) * smoothstep(1.0, 0.35, uv.y);
		} else {
			c = rampa(mix(vec3(0.118, 0.094, 0.062), vec3(0.060, 0.042, 0.026), k.g * 0.6), clamp(k.r + (raggi - 0.5) * 0.25, 0.0, 1.0));
			c *= mix(0.30, 1.0, smoothstep(0.02, 0.34, uv.y)) * mix(1.0, 0.55, smoothstep(0.80, 1.0, uv.y));          // la terra al piede, l'ombra sotto il cappello
		}
	} else {
		// un cuscino di foglie: le stesse carte dipinte degli alberi, e fra l'una e l'altra il buio di dentro; qualche fiore secco, a ciuffi
		vec2 u = UV * vec2(7.0, 2.2) + vec2(floor(mio * 7.0), 0.0), i = floor(u), f = clamp(fract(u), 0.02, 0.98), du = dFdx(u), dv = dFdy(u);
		vec3 h = textureLod(foglie, vec2((1.0 + f.x) * 0.5, ((1.0 + f.y) * 0.5 + 1.0) / 3.0), clamp(log2(max(length(du), length(dv)) * 128.0), 0.0, 4.0)).rgb;          // c'è o non c'è, numero della foglia, quanto è in luce
		float ciuffo = rum(i * 0.43 + mio * 17.0);
		vec3 verde = mix(vec3(0.030, 0.036, 0.014), vec3(0.058, 0.048, 0.020), clamp(ciuffo + (h.g - 0.5) * 0.8, 0.0, 1.0));
		c = h.r > 0.5 ? rampa(verde, clamp(h.b * 0.85, 0.0, 1.0)) : verde * 0.16;
		vec2 fi = mc * 9.0, fc = fract(fi) - 0.5 - (vec2(a_caso(floor(fi)), a_caso(floor(fi) + 7.0)) - 0.5) * 0.5;
		float a5 = atan(fc.y, fc.x) + a_caso(floor(fi) + 3.0) * 6.28, petali = step(length(fc), 0.17 + 0.13 * abs(cos(a5 * 2.5))) * step(0.52, rum(mc * 1.7 + 9.0)) * step(0.35, a_caso(floor(fi) + 11.0));
		vec3 fiore = mix(antica(tinta.rgb, 0.45) * 0.34, vec3(0.110, 0.080, 0.048), 0.35);
		c = mix(c, rampa(fiore, 0.25 + 0.5 * a_caso(floor(mc * AL_METRO))), petali);
		c = mix(c, vec3(0.120, 0.082, 0.032), petali * step(length(fc), 0.07));
	}
	c *= mix(0.55, 1.0, smoothstep(-0.7, 0.3, n.y + (tinta.a > 0.95 ? 0.35 : 0.0)));
	ALBEDO = c * (1.0 - 0.25 * bagnato);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	// di notte un filo di luce fra le lamelle, e sul resto un'ombra di luna
	EMISSION = antica(tinta.rgb, 0.55) * luce * 0.36 * notte * (0.82 + 0.18 * sin(TIME * 1.1 + mio * 40.0)) + c * 0.14 * notte * clamp(n.y * 0.5 + 0.6, 0.0, 1.0);
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

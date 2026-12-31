shader_type spatial;
// Attorno al Foglio. `tipo`: 0 le mani di tutti quelli che hanno firmato, che escono dall'inchiostro e si muovono piano · 1 le pile di contratti, alte come case (cubi) · 2 una firma che cammina (la mano
// ritta sulle dita: nei colori dei vertici G dice che dito è, B quanto si è lontani dalla nocca) · 3 il pugno e la mano che cala, di carta fradicia. INSTANCE_CUSTOM = quattro numeri a caso.
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/esattori.gdshaderinc"
#include "res://shader/mano.gdshaderinc"
uniform int tipo = 0;
uniform bool a_tanti = true;
uniform vec3 carta : source_color = vec3(0.54, 0.45, 0.31);
uniform vec3 inchiostro : source_color = vec3(0.020, 0.016, 0.018);
uniform vec3 acceso : source_color = vec3(1.0, 0.16, 0.05);
uniform float forza = 0.35;
uniform float cammina = 0.0;                                     // tipo 2: a che passo vanno le dita
uniform float palmo = 0.0;                                       // tipo 3: quanto è rosso il palmo
uniform float giu = 0.0;                                         // tipo 0: 0…1, si ritirano nell'inchiostro (il «No»: nessuno ha più niente da firmare)
varying vec3 suo;
varying vec3 nsuo;
varying vec3 mondo;
varying vec4 mio;

void vertex() {
	mio = a_tanti ? INSTANCE_CUSTOM : vec4(0.37, 0.5, 0.5, 0.5);
	suo = VERTEX;
	nsuo = NORMAL;
	if (tipo == 0) {
		float q = max(VERTEX.z + 1.2, 0.0), f = TIME * (0.35 + 0.4 * mio.x) + mio.y * 40.0;          // il polso sta fermo, le dita cercano
		VERTEX.x += q * q * 0.055 * sin(f);
		VERTEX.y += q * q * 0.075 * sin(f * 0.73 + 1.0) - smoothstep(0.4, 1.6, VERTEX.z) * 0.18 * (0.5 + 0.5 * sin(f * 1.9));
		if (giu > 0.0) VERTEX -= inverse(mat3(MODEL_MATRIX)) * vec3(0.0, smoothstep(0.0, 1.0, clamp(giu * 1.7 - 0.7 * mio.w, 0.0, 1.0)) * 13.0, 0.0);
	} else if (tipo == 2) {
		float dito = floor(COLOR.g * 5.0), t = COLOR.b, f = TIME * 9.0 * cammina + dito * 2.4 + (dito > 3.5 ? 1.2 : 0.0);
		VERTEX.y -= t * t * 0.30 * max(sin(f), 0.0) * step(0.05, cammina);
		VERTEX.z += t * t * 0.20 * cos(f) * step(0.05, cammina);
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	float scala = length(MODEL_MATRIX[0].xyz);
	vec3 sq = a_quadri(suo * scala) / scala, n = normalize(nsuo), luce = vec3(0.0);
	float pieghe = a_scatti(COLOR.r, 7.0), gr = h31(floor(suo * scala / quadro));
	vec3 c;
	if (tipo == 1) {
		// una pila: fogli su fogli, qualcuno sporge, qualcuno è firmato
		float alto = floor((suo.y + 0.5) * length(MODEL_MATRIX[1].xyz) / 0.16), h = h21(vec2(alto, floor(mio.x * 90.0)));
		if (abs(nsuo.y) < 0.5) {
			c = carta * mix(0.18, 0.95, h * h) * (0.8 + 0.3 * gr);
			c = mix(c, vec3(0.30, 0.012, 0.010), step(0.965, h));
		} else {
			vec2 u = suo.xz + 0.5;
			c = carta * (0.7 + 0.3 * rum(u * 7.0));
			c = mix(c, inchiostro, step(0.5, fract(u.x * 9.0)) * step(0.35, h21(floor(u * vec2(18.0, 40.0)) + mio.x * 9.0)) * step(0.12, u.x) * step(u.x, 0.88) * step(0.12, u.y) * step(u.y, 0.86));
		}
	} else if (tipo == 3) {
		// il polso non finisce: si scioglie in inchiostro
		float via = sq.z + 1.02 + 0.55 * (fbm3(sq * 3.0 + vec3(0.0, TIME * 0.6, 0.0)) - 0.5);
		if (via < 0.0) discard;
		float fib = rum3(sq * vec3(3.0, 9.0, 3.0)), bagna = smoothstep(0.35, 0.75, fbm3(sq * 1.6 + 3.0));
		c = mix(carta, inchiostro, bagna * 0.75) * mix(0.25, 1.05, pieghe) * (0.75 + 0.4 * fib);
		c = mix(inchiostro, c, smoothstep(0.02, 0.55, via));
		c = mix(c, vec3(0.50, 0.016, 0.012), palmo * smoothstep(0.10, 0.45, n.y) * smoothstep(-0.62, -0.45, sq.z) * (0.6 + 0.5 * fib));
	} else {
		// inchiostro denso: nero, lucido dove prende luce, rosso sotto le unghie
		c = inchiostro * (0.8 + 0.5 * gr);
		luce += vec3(0.16, 0.13, 0.13) * a_scatti(pow(clamp(dot(NORMAL, normalize(VIEW + vec3(-0.35, 0.55, 0.0))), 0.0, 1.0), 9.0), 3.0);
		float vena = smoothstep(0.045, 0.0, abs(fbm3(sq * 2.1 + mio.y * 30.0) - 0.47));
		luce += acceso * vena * forza * (tipo == 2 ? 1.6 : 0.35 + 0.65 * step(0.8, mio.z));
		if (tipo == 2) luce += acceso * smoothstep(0.80, 1.0, COLOR.b) * 0.9;
	}
	float orlo = a_scatti(pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.6), 4.0);
	ALBEDO = pochi_toni(c, sq * scala);
	ROUGHNESS = 1.0;
	EMISSION = luce + (tipo == 1 ? vec3(0.0) : vec3(0.30, 0.060, 0.045) * orlo * (tipo == 0 ? 0.35 : 0.7)) + ALBEDO * 0.05 + orlo_acceso(q);
}

void light() {
	float a = dot(NORMAL, LIGHT), l = a > 0.0 ? (0.30 + 0.70 * a) * ATTENUATION : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * 11.0 + 0.5) / 11.0;
}

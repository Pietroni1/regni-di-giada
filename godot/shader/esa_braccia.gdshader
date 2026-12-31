shader_type spatial;
// Le braccia sulla schiena di Tegata (script/tegata.gd): tutti quelli che hanno firmato, aperti a ventaglio dietro di lui contro la luna. Una MultiMesh ferma di mani (`mano_affiora`): l'avambraccio lo
// allunga e lo piega lo shader. Si aprono una alla volta (`quante`), si muovono a scatti come pupazzi, e quando lui colpisce si chinano tutte insieme (`colpo`).
// INSTANCE_CUSTOM = (posto nel ventaglio 0…1, quando si apre 0…1, caso, caso). La forma: z verso le dita (da −1,53 a 1,61), y il palmo.
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec3 carta : source_color = vec3(0.56, 0.47, 0.33);
uniform vec3 inchiostro : source_color = vec3(0.020, 0.016, 0.018);
uniform vec3 rosso : source_color = vec3(0.56, 0.016, 0.012);
uniform vec3 acceso : source_color = vec3(1.0, 0.13, 0.04);
uniform float quante = 0.0;                                      // 0…1: quante se ne sono aperte
uniform float preso = 0.0;                                       // quanto inchiostro hanno preso, come il corpo
uniform float colpo = 0.0;                                       // 0…1: si chinano in avanti
uniform float apre = 0.0;                                        // 0…1: si spalancano (il respiro)
uniform float cadono = 0.0;                                      // 0…1: il «No»: si staccano una alla volta
uniform float mano_m = 4.6;                                      // quanti metri è un metro della forma
uniform vec3 radice = vec3(0.0, 25.0, -2.6);                     // da dove spuntano, nel gigante
varying vec3 suo;
varying vec3 mondo;
varying vec4 mio;
varying float cresce;

void vertex() {
	mio = INSTANCE_CUSTOM;
	suo = VERTEX;
	float ora = floor(TIME * 9.0) / 9.0, u = mio.x * 2.0 - 1.0, lato = u < 0.0 ? -1.0 : 1.0, strato = floor(mio.w * 3.0);
	cresce = smoothstep(mio.y * 0.86, mio.y * 0.86 + 0.14, quante) * (1.0 - smoothstep(mio.z * 0.9, mio.z * 0.9 + 0.1, cadono));
	float q = max(VERTEX.z + 0.5, 0.0), f = ora * (0.8 + 0.7 * mio.z) + mio.w * 40.0;          // le dita cercano
	VERTEX.y += q * q * 0.10 * sin(f) - smoothstep(0.4, 1.6, VERTEX.z) * 0.20 * (0.5 + 0.5 * sin(f * 1.9));
	float m = mano_m * (0.80 + 0.45 * mio.z) * cresce, lungo = (9.5 + 6.5 * mio.w + 2.2 * strato) * cresce, tutto = lungo + 2.4 * m;
	float s = VERTEX.z < -0.75 ? (VERTEX.z + 1.53) / 0.78 * lungo : lungo + (VERTEX.z + 0.75) * m;
	float teta = u * (1.95 + 0.35 * apre) + 0.10 * sin(ora * 0.6 + mio.z * 30.0) + 0.05 * sin(ora * 2.3 + mio.w * 50.0), curva = -lato * (0.85 + 0.6 * mio.z) * (1.0 - 0.75 * apre) + 0.001;
	float fi = teta + curva * s / max(tutto, 0.001), r = tutto / curva;
	vec2 p = vec2(cos(teta) - cos(fi), sin(fi) - sin(teta)) * r, t = vec2(sin(fi), cos(fi)), b = vec2(t.y, -t.x);
	float grosso = VERTEX.z < -0.75 ? mix(1.55, 1.0, (VERTEX.z + 1.53) / 0.78) : 1.0;
	vec3 v = vec3(p + b * VERTEX.x * lato * m * grosso, VERTEX.y * m * grosso - 0.9 * strato);
	float g = colpo * (0.95 + 0.5 * mio.z);                          // tutta la rosa si china: gira attorno alle spalle
	v.yz = vec2(v.y * cos(g) - v.z * sin(g), v.y * sin(g) + v.z * cos(g));
	v.y -= cadono > 0.0 ? smoothstep(mio.z * 0.9 - 0.08, mio.z * 0.9 + 0.1, cadono) * 30.0 : 0.0;
	VERTEX = radice + vec3(lato * 1.7, 0.0, 0.0) + v;
	vec3 n = vec3(b * NORMAL.x * lato + t * NORMAL.z, NORMAL.y);
	n.yz = vec2(n.y * cos(g) - n.z * sin(g), n.y * sin(g) + n.z * cos(g));
	NORMAL = normalize(n);
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ap = apparso(mondo);
	if (ap < 0.0 || cresce < 0.02) discard;
	vec3 sq = floor(suo * 26.0) / 26.0;
	float gr = h31(sq * 26.0 + floor(mio.x * 90.0)), fib = rum3(sq * vec3(3.0, 9.0, 3.0) + mio.z * 9.0), pieghe = a_scatti(COLOR.r, 7.0);
	float palmo = smoothstep(0.02, 0.10, suo.y) * smoothstep(-0.72, -0.45, suo.z);
	vec3 c = mix(carta, inchiostro, clamp(preso * 1.05 + (rum3(sq * 2.0 + mio.w * 20.0) - 0.5) * 0.5, 0.0, 1.0)) * mix(0.30, 1.05, pieghe) * (0.75 + 0.4 * fib);
	// il palmo: rosso di timbro, consumato, con le sue linee; ogni mano il suo tono
	float linee = min(abs(length(suo.xz - vec2(-0.55, -0.42)) - 0.46), min(abs(suo.z - 0.30 + 0.35 * suo.x * suo.x + 0.10 * suo.x), abs(suo.z - 0.12 + 0.55 * suo.x)));
	float vero = palmo * step(0.24, fib * 0.75 + gr * 0.45) * smoothstep(0.012, 0.045, linee), tinta = 0.38 + 0.80 * mio.z;
	c = mix(c, rosso * tinta * (0.55 + 0.75 * fib) * mix(0.35, 1.1, pieghe), vero);
	c *= 1.0 - 0.90 * a_scatti(pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2), 4.0);          // il contorno, a pennello: così una mano si stacca dall'altra
	ALBEDO = pochi_toni(c, sq);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.12 + acceso * vero * (0.03 + 0.11 * preso) * tinta * mix(0.3, 1.0, pieghe) * (0.75 + 0.25 * sin(TIME * 2.0 + mio.w * 40.0)) + orlo_acceso(ap);
}

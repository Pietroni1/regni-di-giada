// La strada del drago (Tecniche.Drago): la stessa formula di `punto()` in tecniche.gd. Il corpo (forme_luce: drago_corpo) nasce diritto lungo -Y, da 0 (collo)
// a -1 (coda), e qui si piega: ogni anello va al suo posto lungo la strada.
uniform float testa = 0.0;       // a che punto della strada è la testa
uniform float lungo = 0.6;       // quanta strada occupa il corpo
uniform float grosso = 1.0;
uniform float raggio = 3.0;
uniform float alto = 11.0;
uniform float giri = 2.0;
uniform float ciclo = 0.0;       // 1: gira in tondo senza fine
uniform float serpe = 0.0;       // quanto ondeggia di lato (metri)
uniform float serpe_f = 9.0;

vec3 punto(float u) {
	float a = 6.2831853 * u * (ciclo > 0.5 ? 1.0 : giri);
	float r = raggio * (ciclo > 0.5 ? 1.0 : 1.0 - 0.6 * clamp(u, 0.0, 1.0)) + sin(6.2831853 * u * serpe_f) * serpe;
	float y = ciclo > 0.5 ? alto + sin(a * 2.0) * 0.4 : alto * u - 0.4;
	return vec3(cos(a) * r, y + cos(6.2831853 * u * serpe_f * 0.7) * serpe * 0.6, sin(a) * r);
}

// v: punto del corpo diritto; torna il punto piegato, gira la normale, dice in `u` a che punto della strada sta
vec3 piega(vec3 v, inout vec3 n, out float u) {
	u = testa + v.y * lungo;
	vec3 p = punto(u);
	vec3 y = normalize(punto(u + 0.004) - p);
	vec3 z = normalize(vec3(0.0, 1.0, 0.0) - y * y.y);
	vec3 x = cross(y, z);
	n = normalize(x * n.x + y * n.y + z * n.z);
	return p + (x * v.x + z * v.z) * grosso;
}

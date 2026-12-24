shader_type spatial;
// Roccia spezzata (rocce_rotte.gd): facce scure con gli strati di traverso, spigoli appena rotti più chiari, terra attaccata al
// piede, crepe; nelle tecniche che la accendono le crepe ardono e si spengono (`acceso`, uno per pezzo).
render_mode diffuse_burley;

uniform vec3 vene : source_color = vec3(0.0);
uniform float spigoli = 1.0;                      // 0: la forma non ha i colori dei vertici
uniform vec3 misura = vec3(0.8, 1.7, 0.4);         // quanto è fitto il disegno lungo i tre assi: le lastre sono larghe e alte uno, il resto è in metri
instance uniform float acceso = 1.0;
instance uniform float seme = 0.0;

varying vec3 po;

float rh(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rn(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(rh(i), rh(i + vec3(1, 0, 0)), f.x), mix(rh(i + vec3(0, 1, 0)), rh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(rh(i + vec3(0, 0, 1)), rh(i + vec3(1, 0, 1)), f.x), mix(rh(i + vec3(0, 1, 1)), rh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	po = VERTEX * misura + vec3(seme * 13.7, seme * 5.1, seme * 9.3);
}

void fragment() {
	float strati = rn(vec3(po.x * 1.3, po.y * 7.0 + po.x * 2.0, po.z * 2.0));
	float grana = rn(po * 8.0) * 0.6 + rn(po * 24.0) * 0.4;
	vec3 c = mix(vec3(0.105, 0.098, 0.112), vec3(0.37, 0.345, 0.335), strati * 0.55 + grana * 0.45);
	float orlo = smoothstep(0.80, 1.0, COLOR.r + (grana - 0.5) * 0.30) * spigoli;
	c = mix(c, vec3(0.66, 0.62, 0.56), orlo * 0.60);
	float terra = smoothstep(0.36, 0.04, COLOR.g + (grana - 0.5) * 0.25) * spigoli;
	c = mix(c, vec3(0.155, 0.105, 0.070) * (0.7 + 0.6 * grana), terra * 0.9);
	// le crepe corrono dal piede verso la cima, con qualche ramo di traverso (rumore stirato: chiuse ad anello sembravano occhi)
	float storta = (grana - 0.5) * 0.5;
	float lungo = abs(rn(vec3(po.x * 4.6 + storta, po.y * 0.95, po.z * 4.6) + 7.3) - 0.5);
	float ramo = abs(rn(vec3(po.x * 1.5, po.y * 3.4 + po.x * 1.8 + storta, po.z * 1.5) + 2.9) - 0.5);
	float crepa = max(1.0 - smoothstep(0.0, 0.055, lungo), (1.0 - smoothstep(0.0, 0.030, ramo)) * 0.55 * smoothstep(0.35, 0.10, lungo));
	c *= 1.0 - crepa * 0.55;
	ALBEDO = c;
	EMISSION = vene * (crepa * 3.0 + (1.0 - smoothstep(0.0, 0.17, lungo)) * 0.26) * (1.0 - COLOR.g * 0.55 * spigoli) * acceso;
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
	// il rilievo della grana, senza immagini
	vec3 n = normalize(NORMAL), dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, n), r2 = cross(n, dx);
	float det = dot(dx, r1), alto = grana * 0.030 + strati * 0.020 - crepa * 0.030;
	NORMAL = normalize(abs(det) * n - sign(det) * (dFdx(alto) * r1 + dFdy(alto) * r2));
}

// La vita di una copia (copia.gd), uguale per il fondo e per il colore: si sfilaccia lungo `via` e si consuma a chiazze.
uniform vec3 via = vec3(0.0);
uniform float fase = 0.0;
varying vec3 pm;

float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rum(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 strappo(vec3 p) { return via * fase * fase * (0.25 + 1.5 * rum(p * 5.0)); }

float grana_vita(vec3 p) { return rum(p * 7.0) * 0.6 + rum(p * 17.0 + 5.0) * 0.4; }

float soglia_vita() { return smoothstep(0.35, 1.0, fase) * 1.1 - 0.06; }

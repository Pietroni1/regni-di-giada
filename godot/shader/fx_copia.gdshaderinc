// La vita di una copia (copia.gd), uguale per il fondo e per il colore: si sfilaccia lungo `via` e si consuma a chiazze.
uniform vec3 via = vec3(0.0);
uniform float fase = 0.0;
varying vec3 pm;          // dove siamo sulla figura, in metri

// Quante volte vanno ingranditi segni e chiazze perché a schermo restino macchie: da lontano una copia è alta sessanta punti, e chiazze larghe due dita erano puntini
// bianchi e blu, cioè una retinatura. `z` metri da chi guarda, `alto` righe dello schermo, `lente` PROJECTION_MATRIX[1][1]. A raddoppi: il disegno non scorre.
float grossi(float z, float alto, float lente) { return exp2(max(0.0, ceil(log2(max(z, 0.01) * 110.0 / (alto * lente))))); }

float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rum(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 strappo(vec3 p) { return via * fase * fase * (0.25 + 1.5 * rum(p * 5.0)); }

// si consuma a strisce che cadono, come l'inchiostro che si asciuga (a chiazze tonde era vetro bollato)
float grana_vita(vec3 p) { return rum(p * vec3(12.0, 2.1, 12.0)) * 0.60 + rum(p * vec3(29.0, 5.5, 29.0) + 5.0) * 0.40; }

float soglia_vita() { return smoothstep(0.08, 0.95, fase) * 0.95 - 0.04; }

shader_type spatial;
// Schegge d'obelisco (Tenebra._mesh_schegge): pietra nera sfaldata, e nella crepa la brace di chi ci stava dentro, nel colore dell'istanza. Di giorno cova, di notte si vede da lontano.
// UV.x: attorno, una unità per faccia; UV.y: i metri da terra.
#include "res://shader/comune.gdshaderinc"
global uniform float notte;
varying vec3 tinta;

void vertex() {
	tinta = COLOR.rgb;
}

// Una crepa che sale storta da terra e si chiude in cima: 1 nel mezzo, 0 fuori.
float crepa(float a, float y, float dove, float seme) {
	float storta = a - dove - 0.30 * sin(y * 2.7 + seme) - 0.13 * sin(y * 7.9 + seme * 2.3);
	float larga = 0.19 * smoothstep(2.3, 0.0, y) + 0.015;
	return smoothstep(larga, larga * 0.3, abs(storta));
}

void fragment() {
	float a = UV.x, y = UV.y;
	float falda = rum(vec2(a * 1.3, y * 5.0 + a * 0.8));
	float grana = rum(vec2(a * 9.0, y * 21.0));
	vec3 pietra = mix(vec3(0.026, 0.023, 0.027), vec3(0.150, 0.134, 0.132), falda * falda * 0.75 + grana * 0.25);
	pietra = mix(pietra, vec3(0.050, 0.060, 0.026), smoothstep(0.45, 0.05, y) * smoothstep(0.35, 0.7, grana));        // il muschio al piede
	float viva = max(crepa(a, y, 1.45, 0.0), max(crepa(a, y, 3.70, 1.9), crepa(a, y, 6.05, 4.1)) * smoothstep(1.5, 0.5, y));
	float cova = 0.72 + 0.28 * sin(TIME * 1.1 + y * 1.6 + tinta.g * 7.0);
	ALBEDO = mix(pietra, tinta * 0.10, viva);
	ROUGHNESS = 0.75;
	EMISSION = mix(tinta, vec3(1.0, 0.86, 0.62), 0.10 * viva * viva) * viva * cova * mix(0.16, 0.40, notte);       // bassa: più forte di così la passata finale la fa bianca
}

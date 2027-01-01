// Scatole e cilindri di Godot (Edifici.scatola, Edifici.cilindro) nello stile antico: la pelle si stende faccia per faccia, in metri dal suo angolo, perciò segue il pezzo comunque sia girato e anche
// dopo che Edifici.fondi l'ha unito agli altri. Le coordinate vengono dalle UV delle scatole (tre facce per due) e dei cilindri (il giro, e metà altezza).
#include "res://shader/pelli_antiche.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

varying vec3 pm;
varying vec3 nm;
varying flat float seme;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = mat3(MODEL_MATRIX) * NORMAL;
	seme = a_caso(floor(MODEL_MATRIX[3].xz * 8.0) + floor(MODEL_MATRIX[3].y * 8.0));
}

// Quanti metri fa un'unità di UV, nelle due direzioni: P è affine nelle UV, e dalle differenze fra un punto dello schermo e l'altro si ricava senza approssimare. Arrotondato al centimetro, sta fermo.
vec2 metri_di(vec3 px, vec3 py, vec2 ux, vec2 uy) {
	float det = ux.x * uy.y - uy.x * ux.y;
	if (abs(det) < 1e-14) return vec2(0.0);
	return round(vec2(length(px * uy.y - py * ux.y), length(py * ux.x - px * uy.x)) / abs(det) * 100.0) / 100.0;
}

shader_type spatial;
// L'aria della Forgia: quello che si accende attorno ai fuochi. Quadrati additivi, un mucchio solo per tipo (MultiMesh, colore per copia); a due passi dagli occhi svaniscono, sennò con la
// visuale contro un muro una torcia riempiva lo schermo.
//  tipo 0 alone: la luce nell'aria attorno a un lume, in piedi, rivolto a chi guarda
//  tipo 1 raggio: polvere accesa lungo l'asse y della copia, che gira attorno al suo asse; stretto in cima, largo e quasi spento in fondo
//  tipo 2 schizzi: dove il metallo cade nella vasca; gocce che saltano ad arco e si spengono, e un fumo basso rischiarato da sotto
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"

uniform int tipo = 0;
uniform float forza = 1.0;
varying flat float seme;          // piatto: serve da seme ai numeri a caso, e interpolato cambiava di un niente fra una riga e l'altra (le gocce venivano a righe)
varying vec3 mondo;

void vertex() {
	seme = fract(float(INSTANCE_ID) * 0.6180 + 0.27) * 23.0;
	float sx = length(MODEL_MATRIX[0].xyz);
	vec3 asse = tipo == 1 ? normalize(MODEL_MATRIX[1].xyz) : vec3(0.0, 1.0, 0.0), guarda = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 lato = tipo == 1 ? normalize(cross(asse, guarda) + vec3(0.0001, 0.0, 0.0)) : normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	mat4 m = mat4(vec4(lato * sx, 0.0), MODEL_MATRIX[1], vec4(cross(lato, asse), 0.0), MODEL_MATRIX[3]);
	mondo = (m * vec4(VERTEX, 1.0)).xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

void fragment() {
	vec3 colore = COLOR.rgb;
	float v = 0.0, da_me = distance(mondo, CAMERA_POSITION_WORLD);
	if (tipo == 0) {
		float r = length(UV - 0.5) * 2.0;
		v = pow(max(0.0, 1.0 - r), 2.2) * (0.88 + 0.12 * sin(TIME * 5.0 + seme * 7.0) * sin(TIME * 3.1 + seme)) * smoothstep(1.5, 4.6, da_me);
	} else if (tipo == 1) {
		float giu = UV.y, x = (UV.x - 0.5) * 2.0 / mix(0.50, 1.0, giu);
		float polvere = fbm(vec2(x * 1.3 + seme, giu * 3.0 + TIME * 0.03)), velo = fbm(vec2(x * 3.1 - seme, giu * 1.1 - TIME * 0.02)), grani = smoothstep(0.80, 0.94, rum(vec2(x * 23.0 + seme, giu * 61.0 - TIME * 0.35)));
		v = exp(-x * x * 5.0) * smoothstep(1.0, 0.72, abs(UV.x - 0.5) * 2.0) * smoothstep(0.0, 0.10, giu) * smoothstep(1.0, 0.35, giu) * mix(1.0, 0.35, giu) * (0.30 + 0.75 * polvere * velo * 2.2 + 0.35 * grani) * smoothstep(0.8, 3.5, da_me);
	} else {
		vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);          // metri, più o meno: largo due, alto uno
		float gocce = 0.0, calde = 0.0;
		for (int i = 0; i < 15; i++) {
			float k = float(i), a = h21(vec2(k, seme)), b = h21(vec2(k + 7.0, seme)), giro = TIME * mix(1.0, 1.7, b) + a * 9.0, f = fract(giro), chi = floor(giro);
			float vx = (h21(vec2(chi, k + seme)) - 0.5) * 1.9, vy = mix(0.9, 2.3, h21(vec2(chi + 3.0, k + seme * 1.7)));
			vec2 ora = vec2(vx * f, 0.10 + vy * f - 2.15 * f * f), prima = ora - vec2(vx, vy - 4.3 * f) * 0.040, d = p - prima, l = ora - prima;
			float t = clamp(dot(d, l) / max(dot(l, l), 0.00001), 0.0, 1.0), riga = smoothstep(0.018, 0.004, length(d - l * t)) * (0.35 + 0.65 * t) * smoothstep(1.0, 0.45, f) * step(0.04, ora.y);
			gocce = max(gocce, riga); calde = max(calde, riga * (1.0 - f));
		}
		float sale = p.y, storto = p.x + 0.35 * (rum(vec2(sale * 1.6 - TIME * 0.5, seme)) - 0.5) * sale, fumo = fbm(vec2(storto * 2.0 + seme, sale * 1.5 - TIME * 0.42)) * exp(-pow(storto / mix(0.34, 0.75, sale), 2.0)) * smoothstep(1.0, 0.15, sale) * smoothstep(0.0, 0.08, sale);
		colore = mix(colore, vec3(1.0, 0.92, 0.70), calde * 0.7); v = gocce * 1.5 + smoothstep(0.18, 0.75, fumo) * 0.26; v *= smoothstep(1.0, 2.6, da_me);
	}
	ALBEDO = colore * v * forza * COLOR.a;
}

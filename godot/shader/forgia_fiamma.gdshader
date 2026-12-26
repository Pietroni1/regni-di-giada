shader_type spatial;
// Il fuoco dei lumi della Forgia: nasce largo dai carboni, sale in tre lingue che si staccano e si rincorrono. Un quadrato in piedi, rivolto a chi guarda, additivo; il colore è della copia
// (MultiMesh). Il piede del quadrato sta in mezzo ai carboni: davanti restano le sbarre e gli artigli.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"

uniform float forza = 1.0;
uniform float vicino = 1.6;                                  // da quanti metri in giù svanisce
varying float seme;
varying float vicina;       // a due passi dagli occhi una fiamma riempie lo schermo: lì svanisce

void vertex() {
	seme = fract(float(INSTANCE_ID) * 0.6180 + 0.13) * 19.0;
	vicina = smoothstep(vicino, vicino * 2.1, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD));
	float sx = length(MODEL_MATRIX[0].xyz), sz = length(MODEL_MATRIX[2].xyz);
	vec3 lato = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lato * sx, 0.0), MODEL_MATRIX[1], vec4(cross(lato, vec3(0.0, 1.0, 0.0)) * sz, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float t = TIME + seme;
	// l'aria calda lo piega: poco al piede, molto in cima
	q.x += ((rum(vec2(q.y * 2.3 - t * 1.9, seme)) - 0.5) * 0.85 + (rum(vec2(q.y * 5.5 - t * 3.4, seme + 7.0)) - 0.5) * 0.34) * smoothstep(0.05, 0.9, q.y);
	float corpo = 0.0, cuore = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i), alta = (i == 1 ? 0.92 : 0.62) * (0.62 + 0.50 * rum(vec2(t * (1.5 + 0.35 * k), seme + k * 5.0)));
		float y = q.y / alta, x = q.x - (k - 1.0) * 0.40 * (1.0 - 0.45 * y) - 0.10 * sin(t * 1.3 + k * 2.1);
		// gonfia appena sopra il piede, poi a punta
		float larga = (i == 1 ? 0.42 : 0.31) * pow(max(1.0 - y, 0.0), 0.72) * smoothstep(-0.30, 0.22, y);
		float d = 1.0 - abs(x) / max(larga, 0.001);
		corpo = max(corpo, smoothstep(0.0, 0.42, d) * step(y, 1.0)); cuore = max(cuore, smoothstep(0.28, 1.0, d) * smoothstep(0.85, 0.10, y));
	}
	// i fili dentro la fiamma
	float vena = fbm(vec2(q.x * 3.4 + seme, q.y * 2.1 - t * 2.4));
	corpo *= smoothstep(0.06, 0.48, vena + 0.66 - 0.66 * q.y); cuore *= 0.72 + 0.56 * vena;
	float piede = smoothstep(0.0, 0.10, q.y), v = (0.55 * corpo + 0.95 * cuore) * piede;
	// il colore della copia è scritto come si vede (sRGB): qui torna lineare. L'orlo è cupo, il corpo pieno, il cuore quasi bianco
	vec3 pieno = pow(COLOR.rgb, vec3(2.2)), c = mix(pieno * pieno, pieno, clamp(corpo * 0.8 + 0.1, 0.0, 1.0));
	c = mix(c, pow(pieno, vec3(0.42)), cuore * 0.80);
	ALBEDO = c * v * 1.70 * forza * COLOR.a * vicina;
}

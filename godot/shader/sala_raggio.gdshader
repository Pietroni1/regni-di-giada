shader_type spatial;
// Il raggio che scende da un buco della volta nelle sale scolpite della Cripta (`sale_cripta.gd`): uno per sala, largo e tenue. Nasce sfumato, si allarga scendendo e si perde prima di toccare
// terra (la pozza sul pavimento la fa la mappa `chiarore`). Niente righe: dentro c'è solo il pulviscolo, granelli veri che girano piano.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shader/comune.gdshaderinc"

uniform int tipo = 0;               // 1: l'alone attorno a un lume (quando chi guarda gli passa accanto si spegne: non è nebbia)
uniform float forza = 0.22;
uniform float granelli = 1.0;
uniform float piede = -1000.0;      // la quota della terra, dove il raggio arriva fino in fondo (all'aperto): lì si sfuma, sennò se ne vede il taglio
varying float seme;
varying flat vec2 misura;           // metri: largo, alto
varying float da_terra;             // metri sopra il pavimento

void vertex() {
	seme = float(INSTANCE_ID) * 0.731 + 0.17;
	float sx = length(MODEL_MATRIX[0].xyz), sz = length(MODEL_MATRIX[2].xyz);
	misura = vec2(sx, length(MODEL_MATRIX[1].xyz));
	vec3 lato = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	da_terra = (MODEL_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0)).y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lato * sx, 0.0), MODEL_MATRIX[1], vec4(cross(lato, vec3(0.0, 1.0, 0.0)) * sz, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float y = 1.0 - UV.y, lontano = length(VERTEX);
	if (tipo == 1) {
		float r = length(UV - 0.5) * 2.0;
		ALBEDO = COLOR.rgb * COLOR.a * forza * pow(max(0.0, 1.0 - r), 2.4) * (0.88 + 0.12 * sin(TIME * 5.0 + seme * 7.0) * sin(TIME * 3.1 + seme)) * smoothstep(1.6, 6.0, lontano) * (da_terra < -0.6 ? 1.0 : smoothstep(0.0, 0.8, da_terra));       // (dove tocca terra si sfuma: tagliato, si vedeva la riga)
	} else {
	float x = (UV.x - 0.5) / mix(0.5, 0.26, y);
	float qui = max(1.0 - x * x, 0.0);
	qui *= qui * smoothstep(1.0, 0.70, y) * smoothstep(0.02, 0.42, y) * (0.55 + 0.45 * y) * smoothstep(piede, piede + 1.5, da_terra);
	float aria = 0.86 + 0.55 * (fbm(vec2(x * 0.9 + seme * 5.0 + TIME * 0.012, y * 1.6 - TIME * 0.018)) - 0.5);
	float v = qui * aria * forza;
	// il pulviscolo
	vec2 m = vec2((UV.x - 0.5) * misura.x, y * misura.y);
	float punti = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = float(i), lato = 0.46 + 0.38 * k;
		vec2 g = (m + vec2(0.35 * sin(TIME * 0.09 + k * 2.0), TIME * (0.045 + 0.03 * k)) + k * 7.3 + seme * 3.0) / lato, casa = floor(g);
		float a = h21(casa + 1.7), b = h21(casa + 9.1);
		vec2 o = vec2(0.5) + 0.27 * vec2(cos(TIME * (0.21 + 0.2 * a) + a * 6.28), sin(TIME * (0.17 + 0.2 * b) + b * 6.28));
		float r = (0.010 + 0.008 * a) + 0.0009 * lontano;
		punti += smoothstep(r, r * 0.25, length(fract(g) - o) * lato) * step(0.38, b) * (0.35 + 0.65 * abs(sin(TIME * (0.3 + a) + b * 9.0)));
	}
	v += punti * qui * granelli * smoothstep(34.0, 9.0, lontano);
	v += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0 * step(0.002, v);          // (niente gradini nello sfumato)
	ALBEDO = COLOR.rgb * max(v, 0.0) * COLOR.a;
	}
}

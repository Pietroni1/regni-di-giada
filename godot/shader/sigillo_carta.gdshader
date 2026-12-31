shader_type spatial;
// Un foglio di carta incollato sui cofani del Custode Yun (cofano.gd): uno per ogni Prova finita in tempo. Segue la pelle del cofano, col segno a pennello e il timbro rosso; quando i cofani si
// possono aprire il segno arde; quando se ne sceglie uno, il foglio brucia dal basso. I segni sono tratti scelti a caso, non caratteri veri (gli stessi di talismano.gdshader).
render_mode cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"

uniform float lungo = 4.0;                        // quante volte è più lungo che largo
instance uniform float seme = 0.0;
instance uniform float acceso = 0.0;              // 0 carta e inchiostro · 1 il segno arde
instance uniform float brucia = 0.0;              // 0 intero · 1 non c'è più
instance uniform float posa = 1.0;                // 0 → 1: arriva da davanti e si stende
instance uniform vec4 colore : source_color = vec4(1.0, 0.7, 0.3, 1.0);

float tratto(vec2 p, vec2 a, vec2 b, float largo) {          // una pennellata: grossa dove comincia, sottile dove finisce
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	float l = largo * (1.0 - 0.62 * h) * (0.85 + 0.3 * sin(h * 9.0));
	return 1.0 - smoothstep(l * 0.72, l, length(pa - ba * h));
}

void vertex() {
	// prima si attacca in cima, poi si stende fino in fondo
	float v = UV.y, su = 1.0 - smoothstep(0.0, 1.0, posa * 1.6 - 0.6 * v);
	VERTEX += vec3(0.0, 0.05 * su * v, 0.10 * su * (0.25 + v));
	// la coda sventola appena
	VERTEX.z += 0.0022 * smoothstep(0.72, 1.0, v) * (0.5 + 0.5 * sin(TIME * 2.1 + seme * 40.0));
}

void fragment() {
	vec2 u = vec2(UV.x - 0.5, UV.y * lungo);          // in larghezze di foglio
	float mio = seme * 91.0;
	float fibre = rum(vec2(u.x * 9.0, u.y * 46.0) + mio) * 0.6 + rum(u * 34.0 + mio) * 0.4;
	float bordo = min(0.5 - abs(u.x), min(u.y, lungo - u.y));
	float fuoco = brucia * 1.35;
	float resta = (1.0 - UV.y) * 0.85 + (rum(u * 3.4 + mio) - 0.5) * 0.32 + (rum(u * 13.0 + mio) - 0.5) * 0.10 + 0.12 - fuoco + step(fuoco, 0.001);
	if (resta < 0.0 || bordo < 0.010 + 0.03 * rum(u * 8.0 + mio)) discard;
	vec3 carta = mix(vec3(0.22, 0.155, 0.075), vec3(0.42, 0.325, 0.185), fibre);          // carta vecchia: bianca sembrava un adesivo
	carta *= 0.78 + 0.22 * smoothstep(0.0, 0.16, bordo);
	carta *= mix(vec3(1.0), vec3(0.34, 0.22, 0.15), acceso);          // controluce: la carta si scurisce e il segno ci brucia dentro
	float cornice = smoothstep(0.022, 0.010, abs(bordo - 0.085)) * step(0.35, rum(u * 11.0 + mio) + 0.2);
	vec2 q = u - vec2(0.0, lungo - 0.52);
	float quadro = max(abs(q.x), abs(q.y));
	float timbro = (1.0 - smoothstep(0.22, 0.24, quadro)) * (1.0 - smoothstep(0.04, 0.02, abs(abs(q.x) - abs(q.y) * 0.4 - 0.04)) * step(quadro, 0.17));
	vec3 col = mix(carta, vec3(0.55, 0.045, 0.03), clamp(cornice * 0.7 + timbro * 0.88, 0.0, 1.0));
	float segno = 0.0;
	int quanti = int(clamp(floor((lungo - 1.0) / 0.95), 1.0, 4.0));
	for (int g = 0; g < quanti; g++) {
		vec2 c = u - vec2(0.0, 0.62 + float(g) * 0.95);
		for (int i = 0; i < 4; i++) {
			float k = mio + float(g) * 17.0 + float(i) * 3.7;
			vec2 a = vec2(h21(vec2(k, 1.0)) - 0.5, h21(vec2(k, 2.0)) - 0.5);
			vec2 d = i < 2 ? vec2(0.55, 0.10) * (float(i) * 1.0 - 0.5) * 2.0 : vec2(0.12, 0.62);
			vec2 da = a * vec2(0.34, 0.52) - d * 0.5, ad = da + d + (vec2(h21(vec2(k, 3.0)), h21(vec2(k, 4.0))) - 0.5) * 0.24;
			segno = max(segno, tratto(c, clamp(da, vec2(-0.33), vec2(0.33)), clamp(ad, vec2(-0.33), vec2(0.36)), 0.085));
		}
	}
	segno *= 0.72 + 0.28 * smoothstep(0.25, 0.45, fibre);
	col = mix(col, vec3(0.03, 0.022, 0.02), segno * 0.92);
	float nero = (1.0 - smoothstep(0.05, 0.22, resta)) * step(0.001, fuoco);
	col = mix(col, vec3(0.03, 0.02, 0.015), nero * 0.92);
	float filo = (1.0 - smoothstep(0.0, 0.055, resta)) * step(0.001, fuoco);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	float batte = 0.75 + 0.25 * sin(TIME * 2.4 + seme * 9.0);
	EMISSION = colore.rgb * (segno + 0.10) * acceso * batte * 2.0 * (1.0 - nero) + carta * 0.05 * (1.0 - nero) + mix(vec3(1.0, 0.30, 0.05), colore.rgb, 0.35) * filo * 3.0;
}

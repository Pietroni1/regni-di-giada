shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Onda d'urto (Tecniche.onda). Una fascia ad anello che si allarga da r0 a r1 mentre `fase` va da 0 a 1:
//  - a terra (`terra` = 1) è una cresta che si alza dal suolo, più alta qua e più bassa là, e si rompe in lingue: un'onda, non una riga;
//  - in aria è un anello d'aria largo e morbido, con le striature che scappano in fuori.
// La mesh (Tecniche._fascia) è un nastro chiuso: UV.x = giro (0-1), UV.y = 0 dentro o in basso, 1 fuori o in cima; VERTEX.xz = direzione.
uniform vec3 colore : source_color = vec3(1.0, 0.6, 0.2);
uniform vec3 colore2 : source_color = vec3(1.0, 0.95, 0.8);
uniform float r0 = 0.5;
uniform float r1 = 3.0;
uniform float larga = 0.6;       // quanto è larga la fascia, metri (alla massima apertura)
uniform float alto = 0.6;        // a terra: altezza della cresta; in aria: quanto è svasata lungo l'asse
uniform float terra = 0.0;
uniform float fase = 0.0;
uniform float seme = 0.0;
uniform float forza = 1.4;

float caso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// rumore che si richiude attorno all'anello: `giro` caselle in un giro
float rumore(vec2 p, float giro) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, giro), b = mod(i.x + 1.0, giro);
	return mix(mix(caso(vec2(a, i.y)), caso(vec2(b, i.y)), f.x), mix(caso(vec2(a, i.y + 1.0)), caso(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float apre = 1.0 - (1.0 - fase) * (1.0 - fase);
	float r = mix(r0, r1, apre);
	float quanto = min(1.0, r / max(max(r0, r1), 0.01) + 0.25);
	vec2 dir = normalize(VERTEX.xz);
	float v = UV.y;
	if (terra > 0.5) {
		float creste = 0.45 + 0.75 * rumore(vec2(UV.x * 14.0, seme), 14.0);
		float sale = sin(min(fase * 5.0, 1.0) * PI * 0.5) * (1.0 - 0.55 * fase);
		// alla base sta indietro, in cima si sporge in avanti: il profilo di un'onda che si rompe
		VERTEX = vec3(dir.x * (r - larga * quanto * (1.0 - v * v)), alto * creste * sale * sin(v * PI * 0.5), dir.y * (r - larga * quanto * (1.0 - v * v)));
	} else {
		float rr = max(0.02, r - larga * quanto * (1.0 - v));
		VERTEX = vec3(dir.x * rr, -alto * quanto * (1.0 - v) * (1.0 - v), dir.y * rr);
	}
}

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);          // (vedi fx_scia: mai pow di un numero negativo)
	float vita = smoothstep(0.0, 0.05, fase) * (1.0 - smoothstep(0.5, 1.0, fase));
	float a, chiaro;
	if (terra > 0.5) {
		float n = rumore(vec2(UV.x * 30.0, v * 2.2 - fase * 2.6 + seme), 30.0) * 0.6 + rumore(vec2(UV.x * 64.0, v * 4.0 - fase * 4.5 + seme), 64.0) * 0.4;
		a = smoothstep(0.98, 0.45, v + (1.0 - n) * 0.62) * smoothstep(0.0, 0.10, v);
		a *= smoothstep(fase * 1.15 - 0.35, fase * 1.15, n + 0.2);              // si sbriciola
		chiaro = smoothstep(0.35, 0.95, v) * n * 1.5;
	} else {
		float strie = rumore(vec2(UV.x * 70.0, v * 1.4 - fase * 2.0 + seme), 70.0) * 0.55 + rumore(vec2(UV.x * 22.0, v * 1.0 + seme), 22.0) * 0.45;
		float bordo = pow(v, 2.4) * (1.0 - smoothstep(0.9, 1.0, v));
		a = bordo * smoothstep(0.18 + 0.4 * fase, 0.75, strie + 0.25 * v) * 1.25;
		chiaro = pow(v, 6.0) * (0.4 + strie);
	}
	a = clamp(a * vita, 0.0, 1.0);
	vec3 c = mix(colore, colore2, clamp(chiaro, 0.0, 1.0));
	ALBEDO = c * a * forza;
	ALPHA = a * 0.55;
}

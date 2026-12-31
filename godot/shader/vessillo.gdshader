shader_type spatial;
// Il telo degli stendardi delle casate (vessillo.gd): appeso alla traversa, onde calcolate in metri come in drappo.gdshader, e in mezzo lo stemma preso dalla tavola texture/stemmi.png
// (tools/godot/stemmi.py). Due tinte sole: il campo e la figura. In cima e in fondo una fascia a denti, al grado dieci la frangia d'oro. In sella (`corsa`) il telo si distende all'indietro.
// Sta fuori dalla traduzione nello stile antico (Antico.FUORI): lo stemma dev'essere nitido. I toni spenti e la trama grossa se li fa da sé.
render_mode cull_disabled, diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform sampler2D tavola : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec3 campo = vec3(0.35, 0.02, 0.015);        // (lineari: li converte Vessillo)
instance uniform vec3 segno = vec3(0.68, 0.38, 0.05);
instance uniform vec2 stemma = vec2(0.0, 0.0);                // figura, scudo
instance uniform float frangia = 0.0;                         // 1 = al grado dieci
instance uniform float corsa = 0.0;                           // 0 fermo … 1 al galoppo
instance uniform float nasce = 1.0;                           // 0 arrotolato … 1 steso
global uniform float notte;

// quanto è grande la figura dentro ogni scudo, e di quanto sale (tools/godot/stemmi.py, GRANDI; stemma.gd)
const vec2 GRANDI[8] = vec2[8](vec2(0.70, 0.0), vec2(0.66, 0.0), vec2(0.56, 0.0), vec2(0.62, 0.0), vec2(0.68, 0.0), vec2(0.66, 0.0), vec2(0.62, 0.03), vec2(0.58, 0.0));

varying vec3 mondo;
varying flat vec2 misura;
varying flat float seme;

float mossa(vec2 m, float q, float s, float t) {
	float libero = q * (0.30 + 0.70 * q) * clamp(misura.y * 0.42, 0.30, 1.6) * (1.0 + 0.8 * corsa);
	float z = sin(m.x * 2.1 + t + s * 6.0) * 0.20 + sin(m.y * 1.7 + t * 1.6 + m.x * 0.9) * 0.15 + sin(m.y * 3.8 + t * 2.7 + s * 3.0) * 0.05 * (1.0 + 2.0 * corsa);
	return z * libero + sin(m.x * 9.0 + s * 9.0 + sin(m.y * 1.3 + s) * 0.8) * 0.030 * (1.0 - 0.45 * q);
}

void vertex() {
	misura = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	seme = fract(dot(NODE_POSITION_WORLD, vec3(0.137, 0.271, 0.093))) * (1.0 - step(0.001, corsa));          // (in sella il posto cambia: niente seme, sennò il telo salta)
	float q = UV.y * nasce;
	vec2 m = vec2(VERTEX.x * misura.x, -q * misura.y);
	float t = TIME * (0.9 + 0.35 * seme) * (1.0 + 1.5 * corsa);
	const float e = 0.05;
	float z = mossa(m, q, seme, t), zx = mossa(m + vec2(e, 0.0), q, seme, t) - z, zy = mossa(m - vec2(0.0, e), q + e / misura.y, seme, t) - z;
	// al galoppo il telo si alza e va all'indietro (-z): ruota attorno alla traversa, più in fondo che in cima
	float a = corsa * (0.75 + 0.25 * sin(TIME * 2.3)) * 1.05 * (0.35 + 0.65 * q), c = cos(a), s = sin(a), giu = -q * misura.y;
	vec3 p = vec3(m.x, giu * c - z * s, z * c + giu * s);
	VERTEX = vec3(p.x / misura.x, p.y / misura.y, p.z);
	NORMAL = normalize(vec3(-zx / e * misura.x, (zy / e * c + s) * misura.y, c));
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cella(vec2 e, float colonna, float riga, vec2 dx, vec2 dy) {          // e: da -1 a 1 dentro la cella, y in giù
	vec2 p = clamp(e * 0.5 + 0.5, vec2(0.008), vec2(0.992));
	vec2 g = vec2(0.5 / 8.0, 0.5 / 5.0);
	return textureGrad(tavola, (vec2(colonna, riga) + p) / vec2(8.0, 5.0), dx * g, dy * g).a * step(max(abs(e.x), abs(e.y)), 1.0);
}

void fragment() {
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec2 uv = vec2(FRONT_FACING ? UV.x : 1.0 - UV.x, UV.y * nasce);          // dal rovescio lo stemma si legge lo stesso: è cucito su tutte e due le facce
	vec2 m = uv * misura, liscia = m;
	float px = clamp(misura.x / 60.0, 0.007, 0.022);                         // dipinta a quadretti come le stoffe dei villaggi, sessanta per il largo; da lontano, dove friggerebbero, no
	if (length(fwidth(m)) < px * 1.2) { m = (floor(m / px) + 0.5) * px; uv = m / misura; }
	float lato = min(uv.x, 1.0 - uv.x) * misura.x;
	float coda = 1.0 - 0.115 * (1.0 - abs(uv.x - 0.5) * 2.0);          // due code
	float sotto = (coda - uv.y) * misura.y;
	float fili = frangia > 0.5 ? 0.085 * (0.72 + 0.28 * rum(vec2(m.x * 160.0, 3.0))) : 0.0;
	if (sotto < 0.0 || (UV.y > 0.999 && nasce < 0.99)) discard;
	bool in_frangia = sotto < fili;
	if (in_frangia && rum(vec2(m.x * 210.0, 7.0)) < 0.30) discard;
	// la stoffa: trama grossa, qualche macchia, il fondo appena sporco
	float trama = 0.80 + 0.20 * rum(m * vec2(70.0, 150.0)) - 0.10 * step(0.5, fract(m.y * 42.0)) * 0.5;
	float macchie = 0.80 + 0.36 * fbm(m * vec2(2.3, 1.4) + seme * 20.0);
	vec3 a = campo * trama * macchie, b = segno * trama * (0.90 + 0.18 * macchie);
	vec3 col = a;
	float ricamo = 0.0;
	// lo stemma
	float r = misura.x * 0.405;
	vec2 e = (m - vec2(misura.x * 0.5, misura.x * 0.40 + misura.y * 0.135)) / r;
	vec2 dx = dFdx(liscia) / r, dy = dFdy(liscia) / r;
	int sc = int(stemma.y + 0.5), fi = int(stemma.x + 0.5);
	float dentro = cella(e, float(sc), 4.0, dx, dy);
	float cornice = cella(e, float(sc), 3.0, dx, dy);
	float k = GRANDI[sc].x;
	vec2 f = (e + vec2(0.0, GRANDI[sc].y * 2.0)) / k;
	float figura = cella(f, float(fi % 8), float(fi / 8), dx / k, dy / k);
	col = mix(col, a * 0.52, dentro * 0.85);
	ricamo = max(cornice, figura);
	// le fasce a denti, in cima e in fondo, e il filo lungo i bordi
	float passo = misura.x / 7.0, dente = abs(fract(m.x / passo) - 0.5) * 2.0;
	float h1 = misura.y * 0.030, h2 = misura.y * 0.072;
	float su = max(step(m.y, h1), step(m.y - h1, (h2 - h1) * dente) * step(h1, m.y));
	float giu_ = sotto - fili;
	float fondo = max(step(giu_, h1 * 0.8), step(giu_ - h1 * 0.8, (h2 - h1) * dente) * step(h1 * 0.8, giu_));
	float largo = misura.x * 0.030;
	float filo = smoothstep(0.004, 0.0, abs(lato - largo * 1.5) - largo * 0.5);
	ricamo = clamp(max(ricamo, max(max(su, fondo), filo * step(h2, m.y))), 0.0, 1.0);
	col = mix(col, b, ricamo);
	// il rilievo del ricamo: un filo di luce sopra e d'ombra sotto
	col *= 1.0 + 0.16 * ricamo * (rum(m * vec2(190.0, 60.0)) - 0.5);
	col *= mix(1.0, 0.70, smoothstep(0.62, 1.0, uv.y) * rum(m * 6.0 + 4.0));
	col *= 1.0 - 0.35 * smoothstep(0.020, 0.0, lato);
	if (in_frangia) { col = vec3(0.62, 0.36, 0.07) * (0.65 + 0.5 * rum(vec2(m.x * 210.0, 1.0))); ricamo = 1.0; }
	// il fumo delle torce e la pioggia di anni
	float sporco = smoothstep(0.48, 0.78, fbm(m * vec2(3.4, 2.1) + seme * 9.0 + 4.0));
	col = mix(col, vec3(0.045, 0.030, 0.020), 0.42 * sporco) * vec3(0.76, 0.70, 0.62);
	ALBEDO = col;
	METALLIC = 0.22 * ricamo * step(0.3, segno.r - segno.b);
	ROUGHNESS = mix(0.94, 0.62, ricamo);
	SPECULAR = 0.18;
	BACKLIGHT = col * 0.40;
	EMISSION = col * (0.03 + 0.07 * notte);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

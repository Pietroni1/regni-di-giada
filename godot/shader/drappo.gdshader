shader_type spatial;
// Teli al vento (Drappo): stendardi di villaggi, torri e pagode, drappi laceri delle rovine. Un quadrato suddiviso, legato in alto e scalato alle sue misure:
// onde e pieghe si calcolano in metri. `logoro` lo mangia: strisce in fondo, buchi, strappi, orli sfilacciati, colore spento.
render_mode cull_disabled, diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

instance uniform vec3 colore = vec3(0.14, 0.006, 0.01);       // (lineare: lo converte Drappo.crea)
instance uniform float logoro = 0.0;                          // 0 nuovo … 1 a brandelli
instance uniform float segno = 0.0;                           // 0 niente, 1 loto nel disco, 2 il trono a cinque lame, -1 uno straccio: nemmeno il gallone
uniform vec3 filo : source_color = vec3(0.80, 0.60, 0.24);
global uniform float notte;

varying vec3 mondo;
varying flat vec2 misura;
varying flat float seme;

float mossa(vec2 m, float q, float s, float t) {
	float libero = q * (0.30 + 0.70 * q) * clamp(misura.y * 0.35, 0.35, 1.6);
	float z = sin(m.x * 1.9 + t + s * 6.0) * 0.20 + sin(m.y * 1.5 + t * 1.6 + m.x * 0.8) * 0.15 + sin(m.y * 3.4 + t * 2.7 + s * 3.0) * 0.05;
	return z * libero + sin(m.x * 8.5 + s * 9.0 + sin(m.y * 1.3 + s) * 0.8) * 0.045 * (1.0 - 0.45 * q);
}

void vertex() {
	misura = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	seme = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.137, 0.271, 0.093)));
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 m = VERTEX.xy * misura;
	float t = TIME * (0.9 + 0.35 * seme);
	float z = mossa(m, UV.y, seme, t);
	const float e = 0.05;
	float zx = mossa(m + vec2(e, 0.0), UV.y, seme, t) - z, zy = mossa(m - vec2(0.0, e), UV.y + e / misura.y, seme, t) - z;
	VERTEX.z += z;
	NORMAL = normalize(vec3(-zx / e * misura.x, zy / e * misura.y, 1.0));
}

// Il trono visto di fronte, cinque lame su un seggio, alto r: la distanza dal bordo (la stessa formula di capo_sedeva.gdshader).
float insegna(vec2 p, float r) {
	const vec4 L[3] = vec4[3](vec4(0.0, 0.0, 1.0, 0.135), vec4(0.295, 0.105, 0.74, 0.105), vec4(0.530, 0.244, 0.52, 0.088));
	vec2 q = vec2(abs(p.x), p.y) / r;
	float d = max(q.x - 0.70, abs(q.y + 0.115) - 0.050);
	for (int i = 0; i < 3; i++) {
		vec2 o = q - vec2(L[i].x, 0.0), g = vec2(o.x * cos(L[i].y) - o.y * sin(L[i].y), o.x * sin(L[i].y) + o.y * cos(L[i].y));
		float k = clamp((g.y / L[i].z - 0.60) / 0.40, 0.0, 1.0);
		d = min(d, max(abs(g.x) - L[i].w * sqrt(1.0 - pow(k, 1.6)), max(-g.y, g.y - L[i].z)));
	}
	return d * r;
}

void fragment() {
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec2 m = UV * misura;                                      // metri dall'angolo in alto
	float lato = min(UV.x, 1.0 - UV.x) * misura.x;
	// l'orlo di sotto: a due code quando è intero, a strisce lunghe quando è logoro
	float strisce = rum(vec2(m.x * 5.5 + seme * 50.0, 1.0)) * 0.7 + rum(vec2(m.x * 17.0 + seme * 20.0, 4.0)) * 0.3;
	float fondo = 1.0 - 0.13 * (1.0 - abs(UV.x - 0.5) * 2.0) * (1.0 - logoro) - logoro * (0.03 + 0.75 * strisce * strisce);
	float sotto = (fondo - UV.y) * misura.y;                   // metri che mancano all'orlo
	if (sotto < 0.10 * logoro * rum(vec2(m.x * 95.0, seme * 10.0))) discard;
	if (logoro > 0.05) {
		float buco = rum(m * vec2(5.0, 3.2) + seme * 40.0) * 0.65 + rum(m * 13.0) * 0.35;
		float strappo = abs(rum(vec2(m.x * 3.1 + seme * 30.0, m.y * 0.25)) - 0.5);
		if (buco > mix(1.25, 0.74, logoro * (0.3 + 0.7 * UV.y)) || (strappo < 0.014 * logoro && UV.y > 0.22)) discard;
		if (lato < logoro * 0.08 * rum(vec2(m.y * 6.0, UV.x > 0.5 ? 3.0 : 9.0) + seme * 10.0)) discard;
	}
	// la stoffa: trama fitta, colore che va e viene, il fondo sporco di terra
	float trama = 0.84 + 0.16 * rum(m * vec2(46.0, 110.0));
	float macchie = 0.66 + 0.62 * fbm(m * vec2(1.7, 0.9) + seme * 20.0);
	vec3 c = colore * trama * mix(1.0, macchie, 0.45 + 0.55 * logoro);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 0.95, 0.85), 0.35 * logoro);
	c *= mix(1.0, 0.5, smoothstep(0.45, 1.0, UV.y) * logoro);
	// il gallone d'oro lungo i bordi e il ricamo in mezzo
	float d = min(lato, min(m.y, sotto + logoro * 9.0));
	float largo = min(0.09, misura.x * 0.09);
	float ricamo = smoothstep(0.010, 0.0, abs(d - largo) - largo * 0.32) + smoothstep(0.008, 0.0, abs(d - largo * 1.75) - 0.004) * 0.8;
	if (segno > 0.5) {
		vec2 e = (m - vec2(misura.x * 0.5, misura.x * 0.62)) / (misura.x * 0.30);
		float r = length(e), a = atan(e.x, -e.y);
		float anello = smoothstep(0.05, 0.0, abs(r - 0.94) - 0.05);
		if (segno < 1.5) {
			float petalo = 0.40 + 0.32 * pow(abs(cos(a * 4.0)), 0.7);
			ricamo += anello + smoothstep(0.04, 0.0, abs(r - petalo) - 0.035) + smoothstep(0.17, 0.12, r);
		} else {
			// le Vestigia: l'insegna del re, il suo trono a cinque lame (la stessa del velluto che ha addosso)
			ricamo += smoothstep(0.02, -0.02, insegna(vec2(e.x, 0.95 - e.y), 1.75));
		}
	}
	ricamo = clamp(ricamo, 0.0, 1.0) * mix(1.0, 0.35 + 0.35 * rum(m * 9.0), logoro) * step(-0.5, segno);
	c = mix(c, filo * filo * (0.7 + 0.6 * rum(m * vec2(150.0, 40.0))), ricamo);
	ALBEDO = c;
	METALLIC = 0.35 * ricamo;
	ROUGHNESS = mix(0.92, 0.5, ricamo);
	SPECULAR = 0.2;
	BACKLIGHT = colore * 0.55;
	EMISSION = c * 0.10 * notte;                               // un filo di colore anche dove la luna non arriva
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

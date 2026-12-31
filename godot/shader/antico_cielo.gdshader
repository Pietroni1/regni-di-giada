shader_type spatial;
// Il cielo nello stile antico: prende il posto di tenebra_cielo.gdshader. Lo stesso cielo (astri, monti, guglie: cielo.gdshaderinc) guardato a quadretti di un terzo di grado, e sopra due
// strati di nubi piatte che scorrono a velocità diverse, come nei cieli di allora. I toni si fermano su scalini retinati a quadretti di cielo.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"

uniform float nubi_antiche = 1.0;        // quanto coprono i due strati
uniform float buio_nubi = 0.40;          // quanto sono scure rispetto al cielo dietro
uniform sampler2DArray cielo_antico : filter_nearest, repeat_enable;     // non usata se manca: le nubi si calcolano
varying vec3 dir;

void vertex() { dir = VERTEX; }

float retino(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.x + i.y * 4]) + 0.5) / 16.0 - 0.5;
}

// una falda di nubi stesa in alto: `q` in pixel della falda
float falda(vec2 q) {
	vec2 p = q / 64.0;
	float g = fbm(p) * 0.60 + (1.0 - abs(2.0 * rum(p * 2.3 + 4.0) - 1.0)) * 0.28 + rum(p * 7.0) * 0.12;
	return g;
}

// Le tende dell'aurora, dove la notte ne ha una sua (sopra il Borgo sulla neve): tre strisce che ondeggiano, l'orlo di sotto netto e i raggi che salgono e si spengono.
vec3 tende(vec3 q, float t) {
	vec2 g = normalize(q.xz + 1e-5);
	float el = asin(clamp(q.y, -1.0, 1.0));
	vec3 r = vec3(0.0);
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float o = fbm(g * (1.7 + 0.6 * f) + vec2(t * 0.020 * (1.0 + 0.5 * f), 3.1 + f * 7.7));
		float pieghe = rum(g * (13.0 + 5.0 * f) + vec2(o * 7.0 + t * 0.06, f * 5.0));
		float lungo = 0.20 + 0.42 * rum(g * 7.0 + vec2(f * 3.0, -t * 0.05));
		float h = (el - 0.34 - 0.20 * f - (o - 0.5) * 0.70 - (pieghe - 0.5) * 0.09) / lungo;
		float raggi = 0.30 + 0.70 * rum(g * 52.0 + vec2(f * 9.0 + t * 0.10, o * 5.0));
		float dove = 0.12 + 0.88 * smoothstep(0.28, 0.54, fbm(g * 1.25 + vec2(f * 4.3 + 0.6, t * 0.012)));
		float su = smoothstep(-0.03, 0.03, h) * exp(-max(h, 0.0) * 2.3) * raggi + smoothstep(0.07, 0.0, abs(h - 0.03)) * 0.55;
		// tinte piene: la passata finale porta verso la terra i verdi e gli azzurri smorti, e lascia stare solo quelli accesi
		vec3 tono = mix(vec3(0.02, 0.95, 0.30), vec3(0.0, 0.50, 0.95), smoothstep(0.15, 0.62, h));
		tono = mix(tono, vec3(0.55, 0.03, 0.85), smoothstep(0.55, 1.20, h));
		r += tono * su * dove * (1.0 - 0.22 * f);
	}
	return r;
}

void fragment() {
	vec3 d = normalize(dir);
	float az = atan(d.z, d.x), el = asin(clamp(d.y, -1.0, 1.0));
	// quadretti di un terzo di grado, più larghi verso lo zenit (sennò lassù diventano spilli)
	float righe = 540.0, giro = floor(1080.0 * clamp(cos(floor(el / 0.26) * 0.26), 0.12, 1.0));
	vec2 g = vec2(az / 6.2831853 * giro, el / 3.14159265 * righe), i = floor(g);
	vec2 c = (i + 0.5) / vec2(giro, righe) * vec2(6.2831853, 3.14159265);
	vec3 q = vec3(cos(c.x) * cos(c.y), sin(c.y), sin(c.x) * cos(c.y));
	vec3 col = cielo(q);
	float t = floor(TIME * 8.0) / 8.0;
	float accesa = smoothstep(0.30, 0.55, aurora) * step(0.5, astro_forza);          // quando è notte serena le nubi si fanno da parte
	vec3 velo = accesa > 0.0 && q.y > 0.0 ? tende(q, t) * accesa * (1.0 - 0.80 * coperto) * 0.75 : vec3(0.0);
	col = col * mix(vec3(1.0), vec3(0.42, 0.50, 0.80), accesa) + velo;          // sotto l'aurora la notte è più fonda
	if (q.y > 0.0) {
		vec3 nubi_qui = nubi * mix(vec3(1.0), vec3(0.16, 0.24, 0.36), accesa);          // davanti all'aurora sono sagome scure, con l'orlo preso dalla sua luce: grigie la macchiavano
		vec2 piano = q.xz / (q.y + 0.13) * 88.0;
		float lato = clamp(dot(normalize(vec3(q.x, 0.0, q.z) + 1e-4), normalize(vec3(mix(sole_dir, astro_dir, step(0.5, astro_forza)).xz, 0.0).xzy + 1e-4)), 0.0, 1.0);
		vec3 lume = mix(sole_col * 0.55, astro * 0.30, step(0.5, astro_forza));
		float su = smoothstep(0.02, 0.22, q.y), chiuso = 0.12 * coperto - 0.190 * accesa * (1.0 - coperto);
		// la falda alta: larga, lenta, appena più scura del cielo
		vec2 a = floor(piano * 0.6 + vec2(t * 1.6, t * 0.5));
		float n1 = falda(a) + chiuso;
		col = mix(col, nubi_qui * (0.55 + 0.35 * lato), step(0.50, n1) * su * 0.55 * (1.0 - accesa) * nubi_antiche);
		// la falda bassa: nera e veloce, con l'orlo acceso dalla parte dell'astro
		vec2 b = floor(piano + vec2(t * 5.0, t * 2.2));
		float n2 = falda(b + 311.0) + chiuso, orlo = falda(b + 311.0 + vec2(2.0, 3.0)) + chiuso;
		float dentro = step(0.545, n2);
		vec3 nera = nubi_qui * (buio_nubi + 0.30 * smoothstep(0.545, 0.75, n2));
		nera += ((nubi_qui + lume) * lato * 0.55 + velo * 0.45) * step(orlo, 0.545);
		col = mix(col, nera, dentro * su * (0.72 + 0.28 * coperto) * nubi_antiche);
	}
	// verso l'orizzonte, la foschia di terra
	col = mix(col, foschia, smoothstep(0.10, -0.03, q.y) * 0.55);
	float l = max(sqrt(max(col.r, max(col.g, col.b))), 0.004);
	float s = max(floor(l * 26.0 + retino(i) * 0.85 + 0.5), 0.0) / 26.0;
	ALBEDO = col * (s * s) / (l * l);
}

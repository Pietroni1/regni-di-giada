shader_type spatial;
// Le strisce di carta scritte appese al bavaglio degli obelischi (una MultiMesh: in `custom` larghezza e lunghezza in metri, seme; asse z = verso fuori, y = in su). Pendono e si muovono al vento;
// quando la pietra canta si tendono tutte all'infuori, come se dentro qualcuno soffiasse; quando il bavaglio salta prendono fuoco dal basso.
// Con `modo` 1 sono fiocchi di cenere che cadono all'insù, con 2 gocce che lasciano la roccia e salgono: le stesse striscioline, un disegno solo.
render_mode diffuse_burley, cull_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/obelisco_volo.gdshaderinc"

uniform vec3 voce : source_color = vec3(0.54, 0.23, 0.75);
uniform vec3 carta : source_color = vec3(0.80, 0.74, 0.58);
uniform vec3 inchiostro : source_color = vec3(0.07, 0.04, 0.05);
uniform float scritte = 1.0;         // 0: sono stracci
uniform int modo = 0;
global uniform float notte;
varying flat vec3 mia;               // larghezza, lunghezza, seme
varying float salita;                // cenere e gocce: a che punto è del suo viaggio (0-1)

void vertex() {
	mia = INSTANCE_CUSTOM.xyz;
	float s = mia.z, t = UV.y, canta = vita.y;
	if (modo > 0) {
		float dura = modo == 1 ? mix(5.0, 9.0, fract(s * 7.3)) : mix(2.6, 4.2, fract(s * 7.3)), u = fract(TIME / dura + s * 13.0), fine_ = vita.x > 0.0 ? smoothstep(1.6, 0.2, vita.x) : 1.0;
		salita = u;
		vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y) * mia.xy;
		vec3 su;
		mat3 m;
		if (modo == 1) {
			su = vec3(0.30 * sin(u * 9.0 + s * 40.0) * u, 6.2 * u + 0.25 * sin(u * 21.0 + s * 9.0) * u, 0.45 * u + 0.25 * cos(u * 7.0 + s * 23.0) * u);
			m = obe_gira(normalize(vec3(sin(s * 91.0), 0.4, cos(s * 57.0))), TIME * (0.8 + 1.6 * fract(s * 3.7)) + s * 30.0);
			q *= smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.65, u) * fine_;
		} else {
			float va = smoothstep(0.30, 0.31, u) * (u - 0.30);                                 // prima si gonfia sulla roccia, poi se ne va
			su = vec3(0.0, 9.5 * va * va + 0.9 * va, 0.02 * sin(TIME * 3.0 + s * 40.0) * step(u, 0.3));
			vec3 occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
			vec3 z = normalize(vec3(occhio.x, 0.0, occhio.z) + 1e-4);
			m = mat3(normalize(cross(vec3(0.0, 1.0, 0.0), z)), vec3(0.0, 1.0, 0.0), z);
			q *= vec2(1.0, 0.55 + 1.6 * va) * smoothstep(0.0, 0.25, u) * smoothstep(1.0, 0.80, u) * fine_;
		}
		VERTEX = m * vec3(q, 0.0) + su;
		NORMAL = m * vec3(0.0, 0.0, 1.0);
	} else {
	float teso = smoothstep(0.02, 0.22, canta - 0.25 * s) * smoothstep(2.3, 1.1, canta) + 0.35 * exp(-posto.z * 5.0);
	float via = max(rotture.x, 0.0);
	// l'angolo dalla verticale: un filo di vento, o quasi dritta in fuori
	float a = 0.16 + 0.10 * sin(TIME * 1.1 + s * 30.0) + teso * (1.25 - 0.25 * s);
	float trema = mix(0.030, 0.055, teso) * sin(TIME * mix(2.6, 31.0, teso) + t * mix(4.0, 11.0, teso) + s * 40.0) * t;
	vec3 fuori = vec3(0.0, -cos(a), sin(a)), di_piatto = vec3(0.0, sin(a), cos(a));
	vec3 p = fuori * t * mia.y + di_piatto * (trema + 0.05 * t * t * sin(TIME * 0.8 + s * 17.0) * (1.0 - teso));
	p.x += (UV.x - 0.5) * mia.x + 0.03 * t * t * sin(TIME * 1.7 + s * 23.0) * (1.0 - teso);
	p += vec3(0.8 * (s - 0.5), 1.1, 1.9) * via - vec3(0.0, 3.2, 0.0) * via * via;
	VERTEX = p;
	NORMAL = normalize(di_piatto + vec3(0.0, 0.0, 0.001));
	}
}

void fragment() {
	if (modo == 1) {                                                                               // un fiocco: l'orlo smangiato, ancora acceso
		vec2 q = UV * 2.0 - 1.0;
		float d = length(q) + 0.55 * (rum(q * 2.6 + mia.z * 60.0) - 0.5) + 0.3 * (rum(q * 7.0 + mia.z * 20.0) - 0.5), acceso = smoothstep(0.72, 0.30, salita) * smoothstep(0.35, 0.65, fract(mia.z * 5.1));
		if (d > 0.72) discard;
		ALBEDO = mix(vec3(0.30, 0.29, 0.31), vec3(0.09), rum(q * 3.0 + mia.z * 9.0));
		EMISSION = mix(voce, vec3(1.0, 0.45, 0.15), 0.35) * smoothstep(0.50, 0.72, d) * acceso * 2.2 * posto.w + ALBEDO * 0.10 * (1.0 - notte);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else if (modo == 2) {                                                                        // una goccia, con la coda in basso perché va in su
		vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
		float mezza = 0.86 * sqrt(max(1.0 - pow((q.y - 0.64) / 0.36, 2.0), 0.0)) * step(0.64, q.y) + 0.86 * pow(clamp(q.y / 0.64, 0.0, 1.0), 1.5) * step(q.y, 0.64), x = q.x / max(mezza, 0.01);
		if (abs(x) > 1.0) discard;
		float orlo_g = x * x, lume = smoothstep(0.30, 0.08, length((q - vec2(-0.30, 0.74)) * vec2(1.0, 1.6)));
		ALBEDO = vec3(0.05, 0.08, 0.10);
		EMISSION = mix(vec3(0.34, 0.44, 0.52), vec3(0.03, 0.05, 0.13), notte) * (0.25 + 0.9 * orlo_g * orlo_g) + mix(vec3(0.9), vec3(0.45, 0.55, 0.9), notte) * lume + voce * 0.25 * posto.w * (1.0 - orlo_g);
		ROUGHNESS = 0.08;
		SPECULAR = 0.7;
	} else {
	float s = mia.z, resta = 1.0 - max(rotture.x, 0.0) / (0.55 + 0.35 * s) * 1.15;
	float orlo = UV.y + 0.16 * (fbm(vec2(UV.x * 5.0, UV.y * 9.0) + s * 20.0) - 0.5) - resta;
	if (orlo > 0.0 || vita.x > 1.2) discard;
	if (UV.y > 0.965 - 0.05 * rum(vec2(UV.x * 9.0, s * 30.0))) discard;                            // il fondo strappato
	if (scritte < 0.5) {                                                                           // uno straccio: gli orli sfilacciati, il fondo a brandelli
		float lato = abs(UV.x - 0.5) * 2.0;
		if (lato > 0.52 + 0.34 * rum(vec2(UV.y * 5.0 + s * 9.0, UV.x > 0.5 ? 3.0 : 7.0)) + 0.22 * rum(vec2(UV.y * 31.0, UV.x > 0.5 ? 1.0 : 9.0)) - 0.25 * UV.y || UV.y > 0.70 + 0.30 * rum(vec2(UV.x * 5.5 + s * 40.0, 2.0))) discard;
	}
	float macchia = fbm(vec2(UV.x * 2.0, UV.y * 5.0) + s * 50.0);
	vec3 c = carta * (0.80 + 0.30 * macchia) * (0.94 + 0.10 * rum(vec2(UV.x * 40.0, UV.y * 90.0)));
	c = mix(c, c * vec3(0.72, 0.62, 0.50), smoothstep(0.55, 0.75, macchia) * 0.6);
	if (scritte < 0.5) c *= (0.72 + 0.42 * rum(vec2(UV.x * 4.0 + s * 7.0, UV.y * 1.6))) * mix(1.0, 0.55, smoothstep(0.45, 0.95, UV.y + 0.3 * (macchia - 0.5)));
	// una colonna di segni inventati, a pennello (come in nastro.gdshader): non sono una scrittura vera
	float rapporto = mia.x / mia.y;
	vec2 q = vec2((UV.x - 0.5) / 0.68 + 0.5, (UV.y - 0.10) / (rapporto * 0.80));
	float quale = floor(q.y) + floor(s * 40.0) * 13.0, d = 9.0;
	vec2 g = vec2(q.x, fract(q.y) * 1.18 - 0.02);
	for (int k = 0; k < 5; k++) {
		vec3 a = vec3(h21(vec2(quale, float(k))), h21(vec2(quale + 7.0, float(k) + 3.0)), h21(vec2(quale + 3.0, float(k) + 9.0)));
		vec2 da = vec2(mix(0.06, 0.34, a.x), mix(0.10, 0.90, a.y)), fino = k < 3 ? vec2(mix(0.66, 0.94, a.z), da.y + 0.08 * (a.x - 0.5)) : vec2(da.x + 0.5 * a.z + 0.10 * (a.x - 0.5), mix(0.70, 0.98, a.z));
		if (k > 2) da = vec2(fino.x + 0.06 * (a.y - 0.5), mix(0.04, 0.30, a.y));
		vec2 v = fino - da;
		float t = clamp(dot(g - da, v) / dot(v, v), 0.0, 1.0);
		d = min(d, length(g - da - v * t) - mix(0.060, 0.032, t));
	}
	float segno = scritte * smoothstep(0.03, -0.03, d) * step(0.10, UV.y) * step(UV.y, 0.90) * step(0.0, g.y) * step(g.y, 1.0);
	c = mix(c, inchiostro, segno * 0.92);
	float brucia = rotture.x > 0.0 ? smoothstep(-0.10, 0.0, orlo) : 0.0, nera = rotture.x > 0.0 ? smoothstep(-0.22, -0.04, orlo) : 0.0;
	c = mix(c, vec3(0.03, 0.02, 0.02), nera * 0.9);
	float canto = obe_onda(3.2) * step(vita.x, 0.0);
	ALBEDO = c;
	EMISSION = voce * (segno * (0.25 + 2.6 * canto) + 0.25 * canto) * posto.w + vec3(1.0, 0.42, 0.10) * brucia * 5.0;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = vec3(0.35, 0.30, 0.20);
	}
}

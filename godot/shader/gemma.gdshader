shader_type spatial;
// Pietre dei completi. Quelle tagliate (completi.py `gemma`: nella seconda UV c'è il posto sulla pietra, 10 + x e y, da −1 a
// 1) hanno le faccette vive e la luce sul fondo: ogni faccetta guarda un punto diverso del fondo, e girandoci attorno si
// accendono a turno. Il resto della parte «gemma» (occhi, feritoie, lame, grani lisci) è luce piena che pulsa piano.
// Intensità bassa: col bagliore (glow) fanno un alone leggero, non un faro; troppa e il colore diventa bianco.
render_mode diffuse_burley, cull_disabled;

#include "res://shader/panno.gdshaderinc"
uniform vec3 colore : source_color = vec3(1.0, 0.5, 0.1);
uniform float forza = 1.6;
uniform bool appesa = false;          // pietre dei completi: possono stare su una stoffa sciolta

void vertex() {
	if (appesa) { panno(VERTEX, NORMAL, COLOR.g * 1.5, NODE_POSITION_WORLD); }
}

void fragment() {
	float battito = 0.86 + 0.14 * sin(TIME * 2.2 + NODE_POSITION_WORLD.x * 3.0);
	METALLIC = 0.0;
	if (UV2.x > 5.0) {
		vec2 q = vec2(UV2.x - 10.0, 1.0 - UV2.y);
		vec2 qx = dFdx(q);
		vec2 qy = dFdy(q);
		float vicino = 1.0 - smoothstep(0.10, 0.34, max(length(qx), length(qy)));      // da lontano le faccette sfarfallano
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 n = cross(dx, dy);
		n = length(n) > 1e-12 ? normalize(n) : NORMAL;
		n = dot(n, VIEW) < 0.0 ? -n : n;
		NORMAL = normalize(mix(NORMAL, n, vicino));
		float det = qx.x * qy.y - qx.y * qy.x;
		det = abs(det) < 1e-9 ? 1e-9 : det;
		vec3 t = normalize((dx * qy.y - dy * qx.y) / det + vec3(1e-9));
		vec3 b = normalize((dy * qx.x - dx * qy.x) / det + vec3(1e-9));
		vec2 sguardo = vec2(dot(VIEW, t), dot(VIEW, b));
		vec2 p = q * 0.8 - sguardo * 0.55 + vec2(dot(n, t), dot(n, b)) * 0.75;
		float r = length(p + vec2(0.0, 0.22));
		float cuore = 1.0 - smoothstep(0.0, 1.05, r);
		// il fondo è tagliato anche lui: spicchi alternati, che si accendono secondo da dove si guarda
		float a = atan(p.y, p.x) * 8.0 / TAU;
		float k = floor(a);
		float lampo = 0.5 + 0.5 * sin(k * 2.4 + dot(sguardo, vec2(9.0, 7.0)) * (mod(k, 2.0) * 2.0 - 1.0) + r * 4.0);
		float dentro = mix(0.42, (0.10 + 0.90 * cuore) * (0.35 + 0.85 * lampo), vicino);
		ALBEDO = colore * colore * 0.45;
		EMISSION = (colore * colore * 0.12 + colore * dentro) * forza * battito;
		EMISSION += mix(colore, vec3(1.0), 0.55) * pow(cuore, 3.0) * lampo * 0.55 * vicino;
		EMISSION += colore * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0) * 0.35;
		ROUGHNESS = 0.07;
		SPECULAR = 0.9;
	} else {
		float bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		ALBEDO = colore * 0.5;
		EMISSION = colore * forza * battito * (0.58 + 0.55 * bordo);
		ROUGHNESS = 0.12;
		SPECULAR = 0.8;
	}
}

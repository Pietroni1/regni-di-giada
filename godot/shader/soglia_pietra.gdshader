shader_type spatial;
// Pietra lavorata della soglia: cordolo, gradini, passerella, colonnine e lanterne. Macchie, scalpellate, muschio sulle
// facce in su, umido scuro e lucido vicino all'acqua. Coordinate relative a `origine` (la scena sta a 3000 m).
render_mode fog_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/soglia_comune.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.30, 0.32, 0.40);
uniform vec3 origine = vec3(3000.0, 0.0, 0.0);
uniform float conci = 0.0;             // > 0: quanti blocchi attorno al centro (cordolo)
uniform float muschio = 1.0;
uniform float bagna = -0.25;           // quota sotto la quale è fradicia
uniform float lucida = 1.0;            // quanto specchia il cielo di taglio (la passerella poco: si confondeva con l'acqua)
uniform float lumi = 0.0;              // chiarore caldo delle otto lanterne della passerella (niente luci vere)
varying vec3 pl;
varying vec3 nl;

void vertex() {
	pl = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origine;
	nl = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = abs(nl);
	vec2 u = a.y > max(a.x, a.z) ? pl.xz : (a.x > a.z ? pl.zy + 7.3 : pl.xy + 3.1);
	float n1 = nb(u * 0.13 + 0.17), n2 = nb(u * 0.55 + 0.41), n3 = nb(u * 2.3 + 0.7);
	vec3 c = colore * (0.55 + 0.80 * (n1 * 0.35 + n2 * 0.35 + n3 * 0.30));
	c = mix(c, c * vec3(0.62, 0.70, 0.84), smoothstep(0.5, 0.7, n1));
	float h = n2 * 0.010 + n3 * 0.006;
	float ombra = 1.0;
	if (conci > 0.0) {
		float r = length(pl.xz);
		float x = (atan(pl.x, -pl.z) / 6.2831853 + 0.5) * conci;
		float d = min(fract(x), 1.0 - fract(x)) * 6.2831853 * r / conci;
		float giunto = 1.0 - smoothstep(0.006, 0.020, d);
		c *= 0.86 + 0.30 * s21(vec2(floor(x), 3.0));
		ombra *= 1.0 - 0.75 * giunto;
		h -= giunto * 0.02;
	}
	float mus = smoothstep(0.42, 0.68, n1 * 0.5 + n2 * 0.5 + 0.12 * nl.y) * smoothstep(-0.2, 0.7, nl.y) * muschio;
	c = mix(c, mix(vec3(0.020, 0.048, 0.030), vec3(0.075, 0.140, 0.060), n3), mus * 0.75);
	float um = smoothstep(bagna + 0.22, bagna - 0.05, pl.y + (n2 - 0.5) * 0.12);
	c *= mix(0.62, 0.30, um);
	ALBEDO = c * ombra;
	ROUGHNESS = mix(0.80 - 0.12 * n1, 0.62, um);
	SPECULAR = mix(0.26, 0.05, um) * lucida;
	if (lumi > 0.0) {
		float z = -10.2 - 4.0 * clamp(round((-10.2 - pl.z) / 4.0), 0.0, 3.0);          // la coppia di lanterne più vicina
		vec3 caldo = vec3(0.0);
		for (int i = 0; i < 2; i++) {
			vec3 l = vec3(i == 0 ? -1.95 : 1.95, 0.77, z) - pl;
			float d2 = dot(l, l);
			caldo += vec3(1.0, 0.54, 0.24) * max(dot(nl, l) / sqrt(d2), 0.0) / (0.15 + d2);
		}
		EMISSION = c * ombra * caldo * lumi;
	}
	NORMAL = rilievo(NORMAL, VERTEX, h, 1.0);
	AO = ombra;
}

shader_type spatial;
// Un volto vero (la testa dei personaggi, quella di chi gioca) rifatto in porcellana e alto tre metri: smalto chiaro, labbra e palpebre dipinte, crepe riempite d'oro da cui esce la luce.
render_mode diffuse_burley, cull_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform sampler2D dipinto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rilievo_t : hint_normal, filter_linear_mipmap;
uniform vec3 smalto : source_color = vec3(0.9, 0.87, 0.86);
uniform vec3 labbra : source_color = vec3(0.55, 0.01, 0.02);
uniform vec3 ombra : source_color = vec3(0.5, 0.02, 0.03);
uniform vec3 acceso : source_color = vec3(1.0, 0.42, 0.10);
uniform float crepe = 1.0;
uniform float lacrime = 0.0;                                     // Hao: l'inchiostro che le cola dagli occhi
uniform float misura = 13.0;
uniform float asse = 0.186;
uniform float occhi_u = 0.049;
uniform float occhi_v = 0.179;
varying vec3 suo;
varying vec3 nsuo;
varying vec3 mondo;
void vertex() {
	suo = VERTEX * misura;
	nsuo = NORMAL;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	vec3 t = texture(dipinto, UV).rgb;
	float l = dot(t, vec3(0.30, 0.59, 0.11)), rossa = clamp((t.r - 0.5 * (t.g + t.b)) * 4.0 - 0.55, 0.0, 1.0);
	vec3 c = smalto * mix(0.80, 1.06, smoothstep(0.04, 0.42, l));
	vec2 v = vec2(abs(UV.x - asse), UV.y);
	// le palpebre: un'ombra lunga che sale verso la tempia
	float oc = length((v - vec2(occhi_u + 0.004, occhi_v - 0.004)) * vec2(1.0, 1.7) + vec2(0.0, 0.35) * (v.x - occhi_u)), pal = smoothstep(0.034, 0.012, oc);
	c = mix(c, ombra, pal * 0.92);
	float bocca = smoothstep(0.050, 0.040, length((UV - vec2(asse, occhi_v + 0.074)) * vec2(1.70, 3.4)));
	c = mix(c, labbra, bocca * smoothstep(0.10, 0.45, rossa + 0.35));
	float met = 0.0, ruvida = 0.17;
	// i capelli tirati indietro: lacca nera dalle tempie alla nuca, a ciocche
	vec3 pc = suo / misura;
	float nuca = smoothstep(-0.004, 0.004, max(pc.y - 0.205 + 0.35 * abs(pc.x) - 0.2 * pc.z, 0.018 + 0.10 * (pc.y - 0.12) - pc.z) + 0.0025 * sin(pc.y * 420.0)) * smoothstep(0.020, 0.045, pc.y);
	c = mix(c, vec3(0.012, 0.011, 0.015) * (0.7 + 0.6 * rum(vec2(atan(pc.x, pc.y - 0.1) * 60.0, 1.0))), nuca * (1.0 - smoothstep(0.066, 0.072, abs(pc.x)) * step(0.055, pc.y) * step(pc.y, 0.135) * step(-0.045, pc.z)));
	vec3 luce = vec3(0.0);
	float media = fbm3(suo * 1.1);
	vec2 ce = celle(piano(suo, nsuo) * 0.62 + media * 1.1 + 3.0);
	float vera = smoothstep(0.50, 0.58, rum3(suo * 0.46 + 23.0)) * crepe, largo = 0.026 + fwidth(ce.x) * 0.8, filo = smoothstep(largo, largo * 0.35, ce.x) * vera * (1.0 - nuca);
	c = mix(c, vec3(0.95, 0.60, 0.20), filo);
	met = filo * 0.85;
	luce += acceso * smoothstep(largo * 0.5, 0.0, ce.x) * vera * (1.0 - nuca) * (2.0 + 1.2 * sin(TIME * 1.1 + suo.y));
	if (lacrime > 0.0) {
		float x = v.x - occhi_u + 0.006 * sin(UV.y * 90.0 + step(asse, UV.x) * 2.0), giu = UV.y - occhi_v;
		float riga = smoothstep(0.0055, 0.0030, abs(x) + 0.010 * max(giu - 0.07, 0.0)) * step(0.004, giu) * smoothstep(0.125, 0.105, giu);
		c = mix(c, vec3(0.006, 0.02, 0.02), riga * lacrime);
		luce += acceso * riga * 0.10;
	}
	NORMAL_MAP = texture(rilievo_t, UV).rgb;
	NORMAL_MAP_DEPTH = 0.75;
	float orlo = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = c;
	METALLIC = met;
	ROUGHNESS = ruvida;
	SPECULAR = 0.55;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.08;
	EMISSION = luce + c * 0.025 + mix(vec3(1.0), acceso, 0.5) * orlo * 0.22 + orlo_acceso(q);
}

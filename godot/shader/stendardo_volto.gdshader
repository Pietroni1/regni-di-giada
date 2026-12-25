shader_type spatial;
// Le bandiere del Generale Senza Volto: sei teli, ognuno del colore che portava addosso chi ci ha perso la faccia (il sesto è di tela grezza: aspetta). Sopra, la sua
// insegna: un volto vuoto sotto la falce di luna. Il telo è un quadrato appeso per il bordo alto; chi lo porta lo tiene a piombo (Capi.Stendardo).
render_mode cull_disabled, diffuse_burley;
#include "res://shader/comune.gdshaderinc"

instance uniform vec4 tinta = vec4(0.6, 0.1, 0.07, 0.3);      // un Color (Godot lo rende lineare da sé); a = il seme di questo telo: strappi e ondeggiare
uniform vec3 filo : source_color = vec3(0.92, 0.70, 0.30);
uniform vec3 bianco : source_color = vec3(0.90, 0.84, 0.72);
uniform vec2 misura = vec2(0.27, 0.66);
global uniform float notte;

float mossa(vec2 m, float t) {
	float q = -m.y / misura.y, s = tinta.a * 40.0;
	return (sin(m.y * 9.0 + t * 3.1 + s) * 0.55 + sin(m.y * 5.0 + m.x * 7.0 + t * 1.9 + s * 1.7) * 0.45) * 0.050 * q * (0.35 + 0.65 * q) + 0.010 * sin(m.x * 46.0 + s + m.y * 4.0) * (1.0 - 0.35 * q);
}

void vertex() {
	vec2 m = VERTEX.xy * misura;
	const float e = 0.012;
	float z = mossa(m, TIME), zx = mossa(m + vec2(e, 0.0), TIME) - z, zy = mossa(m - vec2(0.0, e), TIME) - z;
	VERTEX.z += z;
	NORMAL = normalize(vec3(-zx / e * misura.x, zy / e * misura.y, 1.0));
}

void fragment() {
	vec2 m = vec2(UV.x - 0.5, UV.y) * misura;
	float seme = tinta.a * 57.0, lato = misura.x * 0.5 - abs(m.x);
	// in fondo si sfilaccia a strisce, e qualche colpo l'ha già preso
	float strisce = rum(vec2(m.x * 26.0 + seme, 1.0)) * 0.65 + rum(vec2(m.x * 90.0 + seme, 4.0)) * 0.35;
	float sotto = misura.y * (1.0 - 0.34 * strisce * strisce) - m.y;
	if (sotto < 0.012 * rum(vec2(m.x * 420.0, seme))) discard;
	float buco = rum(m * vec2(17.0, 11.0) + seme) * 0.65 + rum(m * 47.0 + seme) * 0.35;
	if (buco > mix(1.10, 0.80, UV.y)) discard;
	if (lato < 0.010 * smoothstep(0.45, 1.0, UV.y) * rum(vec2(m.y * 40.0, m.x > 0.0 ? 3.0 : 9.0) + seme)) discard;
	float trama = 0.86 + 0.14 * rum(m * vec2(240.0, 520.0)), macchie = 0.70 + 0.55 * fbm(m * vec2(9.0, 5.0) + seme);
	vec3 c = tinta.rgb * trama * macchie * mix(1.0, 0.55, smoothstep(0.55, 1.0, UV.y) * 0.8);
	// l'insegna: il volto vuoto, la falce sopra, e il gallone
	vec2 p = m - vec2(0.0, 0.235);
	float w = fwidth(m.x) + 0.0006, ovale = (length(p / vec2(0.056, 0.076)) - 1.0) * 0.062;
	float volto = smoothstep(w, -w, ovale), giro = smoothstep(w, -w, abs(ovale - 0.0085) - 0.0024);
	vec2 l = p + vec2(0.0, 0.080);
	float falce = smoothstep(w, -w, max(length(l + vec2(0.0, 0.020)) - 0.070, 0.0640 - length(l + vec2(0.0, 0.034))));
	float consumo = 0.55 + 0.45 * smoothstep(0.25, 0.55, rum(m * 60.0 + seme));
	c = mix(c, bianco * trama * (0.75 + 0.3 * macchie), volto * consumo * 0.95);
	float oro = max(giro, max(falce, smoothstep(w, -w, abs(lato - 0.0150) - 0.0028))) * consumo;
	c = mix(c, filo * (0.7 + 0.5 * rum(m * vec2(700.0, 180.0))), oro * 0.92);
	ALBEDO = c;
	METALLIC = 0.30 * oro;
	ROUGHNESS = mix(0.92, 0.50, oro);
	SPECULAR = 0.2;
	BACKLIGHT = tinta.rgb * 0.5;
	EMISSION = c * 0.07 * notte;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

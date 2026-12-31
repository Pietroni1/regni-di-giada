shader_type spatial;
// Il lago della soglia: uno specchio nero e azzurro che riflette davvero la scena. L'immagine capovolta arriva da un
// SubViewport con la visuale specchiata sotto il pelo dell'acqua (soglia_luogo.gd): si legge a (x, 1 − y) dello schermo,
// spostata dalle onde. Con l'acqua vista di taglio un'onda sposta il riflesso soprattutto in verticale: da qui le lunghe
// strisce di luce. In qualità bassa (specchio = 0) restano i colori del cielo.
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shader/soglia_comune.gdshaderinc"

uniform sampler2D riflesso : filter_linear, repeat_disable, hint_default_black;
uniform float specchio = 1.0;
uniform sampler2D onde : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float varco = 0.0;
uniform vec3 regno : source_color = vec3(0.4, 0.6, 1.0);
uniform float regno_forza = 0.0;
varying vec3 pl;
varying flat vec3 occhio;

void vertex() {
	pl = VERTEX;
	occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec2 on(vec2 p) { return texture(onde, p).rg * 2.0 - 1.0; }

void fragment() {
	vec3 v = pl - occhio;
	float dist = length(v);
	v /= dist;
	float taglio = clamp(-v.y, 0.001, 1.0);
	float t = TIME;
	vec2 p = pl.xz;
	vec2 w = on(p / 17.0 + t * vec2(0.006, 0.010)) * 1.0 + on(p.yx / 7.3 + t * vec2(-0.013, 0.007)) * 0.85;
	float fini = 1.0 - smoothstep(18.0, 70.0, dist);
	w += on(p / 2.6 + t * vec2(0.027, -0.022)) * 0.65 * fini;
	// chiazze di calma piatta e chiazze increspate dalla brezza
	float brezza = smoothstep(0.40, 0.66, nb(p * 0.011 + t * vec2(0.0013, 0.0007)));
	float forza = mix(0.012, 0.060, brezza);
	vec2 s = w * forza;
	float fuoco = 0.5 * PROJECTION_MATRIX[1][1];
	float aspetto = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	uv += vec2(s.x * 2.0 * taglio * aspetto * 1.6, -s.y * 1.9) * fuoco;
	vec3 r;
	if (specchio > 0.5) {
		// il riflesso si allunga in verticale: sette campioni lungo la colonna, sfalsati da un pixel all'altro
		float passo = (0.0035 + 0.020 * brezza) * fuoco;
		float grana = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
		r = vec3(0.0);
		float somma = 0.0;
		for (int k = -3; k <= 3; k++) {
			float fk = (float(k) + grana) / 3.0;
			float peso = 1.0 - 0.75 * abs(fk);
			vec2 q = clamp(uv + vec2(0.0, fk * passo * 1.6), vec2(0.002), vec2(0.998));
			r += texture(riflesso, q).rgb * peso;
			somma += peso;
		}
		r /= somma;
	} else {
		float az = abs(atan(v.x, -v.z)), el = max(asin(taglio) + s.y * 1.9, 0.0);
		r = mix(vec3(0.055, 0.095, 0.230), vec3(0.008, 0.013, 0.062), smoothstep(0.0, 0.30, el));
		r += vec3(0.30, 0.40, 0.58) * exp(-al2(az / 0.17)) * (0.45 + 0.75 * smoothstep(0.35, 0.65, nb(p * vec2(0.05, 0.36) + s)));
	}
	// sotto lo specchio: acqua profonda, blu notte
	vec3 fondo = vec3(0.0025, 0.0080, 0.0280) + vec3(0.003, 0.012, 0.022) * nb(p * 0.02);
	float f = 0.36 + 0.60 * pow(1.0 - taglio, 6.0);
	vec3 c = mix(fondo, r, f);
	// luccichio: scaglie di luce verso la luna
	float scaglie = smoothstep(0.30, 0.75, on(p / 1.35 + t * vec2(0.05, 0.03)).y * on(p / 0.83 - t * vec2(0.04, 0.06)).x * 3.0 + brezza * 0.10);
	c += LUNA_COL * scaglie * exp(-al2(atan(v.x, -v.z) / 0.30)) * 0.55 * fini;
	// lontano il lago si scioglie nella foschia
	vec3 fumo = mix(FOSCHIA * 1.55, regno * 0.40, regno_forza * 0.30) + vec3(0.085, 0.125, 0.205) * exp(-abs(atan(v.x, -v.z)) * 4.5) * 0.8;
	c = mix(c, fumo, smoothstep(45.0, 260.0, dist) * 0.88);
	c = mix(c, LUCE_VARCO * 1.15, sommerge(v) * smoothstep(40.0, 150.0, dist));          // il varco: l'acqua lontana sbianca col cielo, quella vicina dopo
	c = mix(c, vec3(1.15, 1.35, 1.65), smoothstep(0.55, 1.0, varco) * 0.8);
	ALBEDO = c;
}

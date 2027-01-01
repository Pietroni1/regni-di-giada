shader_type spatial;
// Le lanterne di carta da festa (ArenaLoto._lanterne): stecche di canna, carta di riso tirata sopra, una fiamma dentro. La carta è chiara dove la fiamma le sta dietro e chi guarda la prende di petto, e cade nella
// brace verso gli orli e sotto i cerchi; sopra c'è un segno a pennello. Erano palline accese tutte dello stesso colore. Nei punti: COLOR.r = 0 carta, 0,5 legno, 1 nappa; UV = il giro e quanto si è in basso.
// Chi sta in una MultiMesh porta la tinta della sua carta nei numeri suoi (INSTANCE_CUSTOM, già lineare). w = quale segno (0 il loto dell'Arena, 1 la luna, 2 gli artigli della Tigre, 3 la piuma della Fenice:
// gli stessi di Cantiere.insegna) più un numero a caso fra 0 e 1; sotto zero la lanterna è spenta.
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
#include "res://shader/pelli_antiche.gdshaderinc"
global uniform float notte;
global uniform float bagnato;

varying vec4 sua;
varying vec3 pl;

void vertex() {
	sua = INSTANCE_CUSTOM;
	pl = VERTEX;
	float w = TIME * 0.83 + MODEL_MATRIX[3].x * 0.31 + fract(abs(sua.w)) * 2.0, a = 0.075 * sin(w) + 0.030 * sin(w * 2.3 + 1.0), b = 0.050 * sin(w * 0.77 + 2.0), ca = cos(a), sa = sin(a), cb = cos(b), sb = sin(b);
	mat3 r = mat3(vec3(ca, sa, 0.0), vec3(-sa, ca, 0.0), vec3(0.0, 0.0, 1.0)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cb, sb), vec3(0.0, -sb, cb));
	VERTEX = r * VERTEX; NORMAL = r * NORMAL;
}

void fragment() {
	int parte = int(COLOR.r * 2.0 + 0.5), quale = int(abs(sua.w));
	float caso = fract(abs(sua.w));
	vec2 m = vec2(UV.x * 3.2, -pl.y) + floor(caso * vec2(91.0, 37.0)), gx = dFdx(vec2(UV.x * 3.2, -pl.y)), gy = dFdy(vec2(UV.x * 3.2, -pl.y));
	if (length(gx) + length(gy) > 1.0) { gx = vec2(0.02, 0.0); gy = vec2(0.0, 0.02); }          // dove il giro ricomincia
	float faccia = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), t = UV.y, passo = length(vec2(dFdx(UV.y), dFdy(UV.y)));
	vec3 c = vec3(0.03), luce = vec3(0.0);
	if (parte == 0) {
		vec4 k = textureGrad(scolpite, vec3(m / LATO, float(TELA)), gx * 2.4 / LATO, gy * 2.4 / LATO);          // più sfocata del dovuto: la trama a due quadretti faceva puntini
		float giro_ = t * 11.0, stecca = mix(smoothstep(0.34, 0.47, abs(fract(giro_) - 0.5)), 0.19, smoothstep(0.20, 0.40, passo * 11.0)), cucita = step(abs(fract(UV.x * 4.0 + 0.5) - 0.5), 0.022);
		float dietro = exp(-pow((t - 0.57) / 0.33, 2.0)), chiara = (0.16 + 0.84 * dietro) * mix(0.20, 1.0, faccia * faccia) * (1.0 - 0.72 * stecca) * (1.0 - 0.5 * cucita) * (0.62 + 0.95 * k.r);
		// il segno a pennello, su due facce: il cerchio aperto e i tre petali
		vec2 q = vec2((fract(UV.x * 2.0) - 0.5) * 1.62, (t - 0.50) * 0.95);
		float r = length(q), an = atan(q.x, -q.y), segno = 0.0, cerchio = step(abs(r - 0.27), 0.030 + 0.016 * sin(an * 2.0 + 1.0)) * step(0.35, abs(an - 2.4));
		if (quale == 0) {
			segno = cerchio;
			for (int i = -1; i < 2; i++) { float d = an - float(i) * 0.80, l = r / 0.21; segno = max(segno, step(abs(d) * l, 0.34 * (1.0 - l) * (0.4 + 2.2 * l)) * step(0.16, l)); }
		} else if (quale == 1) {          // la luna: un disco a cui ne manca uno
			segno = step(r, 0.285) * step(0.235, length(q - vec2(0.115, -0.050)));
		} else if (quale == 2) {          // tre graffi
			for (int i = -1; i < 2; i++) { float l = (q.y + 0.05 * float(i)) / 0.33, x = q.x - 0.165 * float(i) + 0.13 * l + 0.05 * l * l; segno = max(segno, step(abs(x), 0.052 * (1.0 - l * l) * (1.15 - 0.45 * l))); }
		} else {                          // la piuma: la canna e le barbe
			float l = (q.y + 0.02) / 0.35, x = q.x - 0.09 * l * l, largo = 0.175 * sqrt(max(0.0, 1.0 - l * l)) * (1.0 - 0.25 * l);
			segno = max(step(abs(x), 0.016) * step(abs(l), 1.12), step(abs(x), largo) * step(0.34, fract((q.y * 1.15 - abs(x) * 0.95) * 11.0)) * step(l, 0.72));
		}
		chiara *= 1.0 - 0.80 * segno * step(0.30, k.a);
		chiara *= 0.93 + 0.07 * sin(TIME * 7.0 + caso * 40.0) * sin(TIME * 4.3 + caso * 17.0);
		chiara = floor(chiara * 16.0 + 0.5) / 16.0;
		luce = mix(sua.rgb * vec3(0.52, 0.30, 0.22), sua.rgb, smoothstep(0.10, 0.75, chiara)) * chiara * mix(0.34, 1.15, notte) * step(0.0, sua.w);
		c = mix(vec3(luma(sua.rgb)), sua.rgb, 0.75) * 0.16 * (0.5 + k.r) * (1.0 - 0.6 * segno);
	} else if (parte == 1) {
		vec4 k = textureGrad(scolpite, vec3(m.yx / LATO, float(LEGNO)), gx.yx / LATO, gy.yx / LATO);
		c = rampa(vec3(0.030, 0.016, 0.011), clamp(k.r, 0.0, 1.0));
	} else {          // la nappa: fili di seta scura, i capi non arrivano tutti in fondo
		float filo = a_caso(vec2(floor(UV.x * 17.0), floor(caso * 91.0)));
		if (t > 0.72 + 0.28 * filo || abs(fract(UV.x * 17.0) - 0.5) > mix(0.55, 0.28, t)) discard;
		c = vec3(0.060, 0.013, 0.010) * (0.55 + 0.9 * filo) * mix(1.25, 0.6, t);
	}
	ALBEDO = c * (1.0 - 0.25 * bagnato);
	EMISSION = luce;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

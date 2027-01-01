shader_type spatial;
// Le mura dello stile antico (`Antico`, `sale_antiche.gd`, `cantiere.gd`). Tutta una stanza è una mesh sola: quale disegno tocca a ogni faccia lo dice UV2.x (lo strato di texture/antico/mura.png).
// Due grane: il disegno ha 128 quadretti ogni quattro metri, e da solo, a due passi, erano mattonelle da tre centimetri; sopra ci va la pelle della sua materia (scolpite.png: vena del legno, scheggiature, ruggine,
// trama della tela), a ottanta al metro. Il passaggio fra un quadretto e l'altro cade dove lo spinge la pelle, perciò l'orlo di un disegno è scheggiato e non a scala. La luce si ferma sulla grana fine.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
global uniform sampler2DArray scolpite : filter_nearest_mipmap_anisotropic, repeat_enable;

uniform sampler2DArray mura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int pelle[64];               // per ogni strato, la pelle della sua materia: il suo numero più uno, negativo se la vena corre di traverso, zero se non ne ha
uniform float da_se = 1.0;          // quanto è acceso ciò che fa luce da sé (l'alfa della texture)
uniform float fermo = 0.0;          // a uno: non si apre davanti a chi gioca (i pavimenti)
uniform float grande = 0.0;         // travi, archi, soffitti: entro questi metri dalla visuale svaniscono
uniform float gradini = 20.0;       // in quanti toni si ferma la luce
uniform float loto = 16.0;          // lo strato che è un quarto di disco (il loto della Cripta); i villaggi non ne hanno: -9
uniform float fronde = -9.0;        // lo strato ritagliato (le foglie dei villaggi): lì l'alfa non è luce, dice dove c'è qualcosa
uniform float rete = -9.0;          // un altro ritagliato: le reti da pesca
uniform float ritagli = 1e6;        // da questo strato in poi sono tutti ritagliati (in fondo alla tavola dei villaggi: neve, rami, orme)
uniform float tinge = 0.0;          // a uno la tinta del pezzo colora anche quello che fa luce (le lanterne di carta rosse)
uniform float fredda = 0.0;         // a uno una tinta fredda non si mescola all'ambra delle carte accese (verrebbe verde): la sostituisce
uniform float chiaro = 1.0;         // all'aperto (i villaggi): di giorno le materie sono più chiare di così, sennò sotto il cielo coperto le assi nere sono solo nere
uniform float di_giorno = 1.0;      // all'aperto (i villaggi): quanto resta acceso di giorno ciò che fa luce da sé
uniform float fini = 0.0;           // a uno le luci forti si fermano in più toni: sul bianco della neve l'orlo di ogni cerchio era una riga
global uniform float notte;

varying flat float strato;
varying vec3 mondo;

void vertex() {
	strato = UV2.x;
	if (UV2.y > 1.5) {
		// una stoffa o una carta appesa (villaggio_antico.gd): quello che avanza da due è quanto è lontana da dove è legata. Si muove a scatti, dieci volte al secondo, come il fuoco
		float d = UV2.y - 2.0, t = floor(TIME * 10.0) * 0.1; vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += (vec3(0.16, 0.0, 0.10) * sin(t * 1.5 + m.x * 0.9 + m.z * 0.7 - d * 1.9) + NORMAL * 0.24 * (0.4 + sin(t * 0.9 + m.x * 0.35 + m.z * 0.5) * 0.6)) * d * min(d, 1.6) * 0.62;
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fermo < 0.5 && (UV2.y > 0.5 && UV2.y < 1.5 ? mi_copre_grande(mondo, CAMERA_POSITION_WORLD, 9.0) : mi_copre(mondo, CAMERA_POSITION_WORLD))) discard;
	if (abs(strato - loto) < 0.5 && distance(UV, vec2(1.0)) > 0.985) discard;          // il loto è tondo
	// il centro del quadretto fine: è lì che si guarda quanta luce arriva
	vec2 t = UV * 320.0, manca = floor(t) + 0.5 - t, dx = dFdx(t), dy = dFdy(t);
	float det = dx.x * dy.y - dx.y * dy.x;
	vec3 qui = VERTEX;
	if (abs(det) > 1e-7) {
		vec2 s = vec2(dy.y * manca.x - dy.x * manca.y, dx.x * manca.y - dx.y * manca.x) / det;
		vec3 salto = dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y;
		qui += salto * min(1.0, 0.02 / max(length(salto), 1e-4));
	}
	LIGHT_VERTEX = qui;
	// la pelle della materia, e il disegno letto al centro dello stesso quadretto: fra due quadretti del disegno si passa in fretta, e dove vuole la pelle
	vec2 centro = (floor(t) + 0.5) / 320.0, gx = dx / 320.0, gy = dy / 320.0;
	int quale = pelle[int(strato + 0.5)];
	vec4 k = vec4(0.40, 0.0, 0.5, 0.5);
	if (quale != 0) k = textureGrad(scolpite, vec3((quale > 0 ? centro : centro.yx) * 1.25 + strato * 0.37, float(abs(quale) - 1)), (quale > 0 ? gx : gx.yx) * 1.25, (quale > 0 ? gy : gy.yx) * 1.25);
	vec2 q = centro * 128.0 - 0.5 + vec2(k.r - 0.40, 0.40 - k.r) * 1.3, f = fract(q);
	q = (floor(q) + smoothstep(0.22, 0.78, f) + 0.5) / 128.0;
	vec4 c = textureGrad(mura, vec3(q, strato), gx * 0.5, gy * 0.5);          // un livello più nitido di quello che sceglierebbe la scheda: fra quadretti mescolati, da dieci metri il selciato si scioglieva
	if (abs(strato - fronde) < 0.5 || abs(strato - rete) < 0.5 || strato > ritagli - 0.5) { if (c.a < 0.5) discard; c.a = 0.0; }
	c.rgb *= 1.0 + (k.r - 0.40) * (c.a > 0.5 ? 0.5 : 1.7);
	bool gela = fredda > 0.5 && c.a > 0.5 && COLOR.b > COLOR.r * 1.3;
	if (gela) c.rgb = vec3(max(c.r, max(c.g, c.b)));
	ALBEDO = c.rgb * COLOR.rgb * mix(chiaro, 1.0, notte);
	EMISSION = c.rgb * mix(vec3(1.0), COLOR.rgb, tinge) * step(0.5, c.a) * da_se * COLOR.a * mix(di_giorno, 1.0, notte);
	ROUGHNESS = 1.0;
}

void light() {
	// come nelle luci cotte di allora: chi è di taglio ne prende comunque la metà
	float a = dot(NORMAL, LIGHT);
	float l = a > 0.0 ? (0.42 + 0.58 * a) * ATTENUATION : 0.0;
	float k = gradini * mix(1.0, clamp(max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) / PI, 1.0, 6.0), fini);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * k + 0.5) / k;
}

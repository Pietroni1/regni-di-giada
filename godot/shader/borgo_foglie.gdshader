shader_type spatial;
// Le chiome dei villaggi: foglie piccole e vere, a cinque punte, a ciuffi in una MultiMesh (tools/effetti/villaggio_fenice.py, `ciuffo` e `chioma`; le mette `Villaggio.sciame`). Nei punti c'è
// scritto quello che c'è nelle altre forme del villaggio (borgo.gdshader): COLOR.a = la materia (undici è foglia, il resto è il rametto), COLOR.r = pieghe, COLOR.g = quanto la foglia sta al sole
// dentro il suo ciuffo, COLOR.b = quanto è libera di muoversi, UV = di traverso (-1…1) e per il lungo (0…1), UV2.y = un numero a caso per foglia. E ogni ciuffo porta i suoi quattro numeri
// (INSTANCE_CUSTOM): x = la luce dei lumi che gli arriva, z = quanto sta all'aperto (0 = in fondo alla chioma), w = la tinta, da 0 a 1 lungo le quattro qui sotto (uno pieno: verde).
// Una faccia sola per foglia, disegnata dalle due parti: quando il sole è dietro la foglia si accende.
render_mode cull_disabled, diffuse_burley;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 tinta_0 : source_color = vec3(0.475, 0.060, 0.085);        // vino
uniform vec3 tinta_1 : source_color = vec3(0.815, 0.150, 0.075);        // vermiglio
uniform vec3 tinta_2 : source_color = vec3(0.925, 0.395, 0.095);        // arancio
uniform vec3 tinta_3 : source_color = vec3(0.950, 0.660, 0.200);        // oro
uniform vec3 tinta_verde : source_color = vec3(0.455, 0.560, 0.165);
uniform vec3 ramo : source_color = vec3(0.330, 0.225, 0.165);
uniform vec3 lume_colore : source_color = vec3(1.0, 0.700, 0.400);
uniform float lume_forza = 3.0;
uniform float passa_sole = 0.62;        // quanta luce attraversa la foglia
uniform float vento = 1.0;
global uniform float notte;
global uniform float bagnato;

vec2 venatura(vec2 uv) { return uv * 64.0 - 12.0; }

varying flat vec3 porta;                // luce dei lumi, all'aperto, tinta
varying float respiro;

void vertex() {
	porta = INSTANCE_CUSTOM.xzw;
	vec3 qui = MODEL_MATRIX[3].xyz;
	// il ciuffo ondeggia sul suo rametto, piano; la foglia trema per conto suo, e le raffiche passano da un lato all'altro della chioma
	float raffica = 0.55 + 0.45 * sin(TIME * 0.42 - dot(qui.xz, vec2(0.21, 0.13))), w = TIME * 1.15 + dot(qui, vec3(1.7, 0.9, 1.3));
	VERTEX += vec3(sin(w), 0.25 * sin(w * 1.7), cos(w * 0.83)) * 0.060 * max(VERTEX.y, 0.0) * raffica * vento;
	VERTEX += NORMAL * COLOR.b * 0.011 * sin(TIME * (3.6 + 2.0 * UV2.y) + UV2.y * 40.0 + w) * raffica * vento;
	respiro = 0.94 + 0.06 * sin(TIME * 2.3 + qui.x) * sin(TIME * 5.1 + qui.z);
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec2 g = venatura(UV);
	float caso = UV2.y, sole = COLOR.g, pieghe = COLOR.r * porta.y, vicino = 1.0 - smoothstep(5.0, 18.0, -VERTEX.z);
	// la normale è quella della nuvola di foglie, non della singola faccia: da sotto e da sopra la chioma prende la stessa luce, e non sfarfalla
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c, dietro = vec3(0.0);
	if (int(COLOR.a * 15.0 + 0.5) == 11) {
		float t = clamp(porta.z + 0.20 * (caso - 0.5) + 0.10 * (sole - 0.5), 0.0, 1.0);
		c = mix(tinta_0, tinta_1, smoothstep(0.02, 0.28, t)); c = mix(c, tinta_2, smoothstep(0.32, 0.60, t)); c = mix(c, tinta_3, smoothstep(0.64, 0.92, t));
		if (porta.z > 0.985 || fract(caso * 17.31 + porta.z * 9.0) < 0.055) c = mix(tinta_verde, tinta_3, 0.45 * fract(caso * 5.7));
		c *= 0.82 + 0.36 * fract(caso * 11.7);
		// la nervatura e le quattro che vanno alle altre punte; l'orlo un poco più cupo, la punta che si accartoccia
		float x = abs(g.x), px = fwidth(g.x) + 1e-4, r = min(min(x, abs(x - (g.y - 0.10) * 0.72)), abs(g.y - 0.10 - x * 0.28)), nervo = smoothstep(0.022 + px, 0.0, r) * smoothstep(0.02, 0.16, g.y) * min(1.0, 0.05 / px);
		c = mix(c, c * 1.30 + vec3(0.035, 0.022, 0.006), nervo * 0.55 * vicino); c *= mix(1.0, 0.80 + 0.30 * rum(g * 6.0 + caso * 30.0), vicino); c *= 1.0 - 0.22 * smoothstep(0.45, 1.05, length(vec2(g.x * 1.25, g.y - 0.42)) * 1.35);
		dietro = c * vec3(1.05, 0.86, 0.62) * passa_sole * (0.45 + 0.55 * porta.y);
		ROUGHNESS = mix(0.74, 0.42, bagnato * 0.8); SPECULAR = 0.22;
	} else {
		c = ramo * (0.75 + 0.5 * rum(vec2(g.x * 60.0, g.y * 9.0))); ROUGHNESS = 0.92; SPECULAR = 0.15;
	}
	c *= mix(vec3(0.44, 0.27, 0.31), vec3(1.0), smoothstep(0.10, 0.82, pieghe));
	ALBEDO = c * (1.0 - 0.20 * bagnato);
	BACKLIGHT = dietro;
	// di notte: la luce del nido, che sale da sotto, e un filo di luna sul resto (le stesse regole di borgo.gdshader)
	float n_ = smoothstep(0.2, 0.7, notte), l = clamp(porta.x * (0.65 + 0.35 * sole), 0.0, 1.0), bordo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	vec3 toccata = mix(c, vec3(dot(c, vec3(0.34, 0.48, 0.18))) * vec3(1.16, 1.0, 0.84), 0.22) + 0.010;
	EMISSION = toccata * lume_colore * (l * l * 0.55 + l * 0.45) * lume_forza * mix(0.05, respiro, n_) + vec3(0.30, 0.40, 0.85) * bordo * notte * 0.10 * pieghe;
}

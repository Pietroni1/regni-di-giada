shader_type spatial;
// Le ossa nello stile antico (i teschi sulle armi, le tecniche del Negromante): prende il posto di osso.gdshader (Antico.RIFATTI) coi suoi stessi parametri. La pelle d'osso dipinta, venature e crepe nere, a tre
// millimetri il pixel sulle armi e più larga sulle ossa grandi; nelle pieghe la terra, sugli spigoli l'avorio lucidato dalle mani. (Passando dal traduttore un teschio d'elsa era fatto di dodici quadri.)
// COLOR: R quanta luce arriva nelle pieghe, G = 0 il fuoco dentro, B gli spigoli.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform vec3 osso : source_color = vec3(0.80, 0.72, 0.55);
uniform vec3 sporco : source_color = vec3(0.17, 0.115, 0.07);
uniform vec3 fuoco : source_color = vec3(0.55, 1.0, 0.35);
uniform float arde = 2.4;                 // quanto brucia dentro (0: spento)
uniform float orbite = 1.0;               // 0: G non dice niente (le ossa cucite sulle armature: antiche.py)
uniform float vita = 1.0;                 // 1 intero … 0 disfatto in polvere
uniform float spettro = 0.0;              // 1: l'anima di un osso: annerito dal fuoco, con la brace che gli corre nelle crepe

varying vec3 pos;
varying vec3 metri;
varying vec3 nor;
varying flat float grande;

void vertex() {
	pos = VERTEX;
	nor = NORMAL;
	grande = clamp(length(MODEL_MATRIX[0].xyz), 1.0, 9.0);
	metri = VERTEX * grande;
}

void fragment() {
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), a = abs(nor);
	float fitta = mix(3.8, 1.4, smoothstep(1.0, 4.0, grande)), lato = a.y > max(a.x, a.z) ? 0.0 : (a.x > a.z ? 1.0 : 2.0);          // (la scala del pennello va con la stazza dell'osso)
	vec2 m0 = lato < 0.5 ? metri.xz : (lato < 1.5 ? metri.zy : metri.xy), gx = dFdx(m0), gy = dFdy(m0);
	if (length(gx) + length(gy) > 0.2 * grande) { gx = vec2(0.002, 0.0); gy = vec2(0.0, 0.002); }          // dove si passa da una faccia all'altra
	vec2 tt = m0 * fitta * AL_METRO, manca = (floor(tt) + 0.5 - tt) / (fitta * AL_METRO), s = al_centro(manca, gx, gy), m = m0 + manca + lato * vec2(0.37, 0.19);
	s *= min(1.0, 0.012 * grande / max(length(px * s.x + py * s.y), 1e-5));
	vec2 f = vec2(fitta) / LATO;
	vec4 k = textureGrad(scolpite, vec3(m * f, float(OSSO)), gx * f, gy * f);
	float macchie = textureGrad(scolpite, vec3(m.yx * f * 1.6 + 0.3, float(MARMO)), gx.yx * f, gy.yx * f).a, luce_qui = smoothstep(0.10, 1.0, COLOR.r);
	vec3 dentro_i_quadri = pos + (dFdx(pos) * s.x + dFdy(pos) * s.y);
	float soglia = vita * 1.15 - (rum3(dentro_i_quadri * 34.0) * 0.72 + k.r * 0.50 - 0.06);
	if (vita < 0.999 && soglia < 0.0) { discard; }

	// dal tono al colore: le pieghe vanno alla terra, gli spigoli all'avorio
	float t = 0.16 + 0.27 * luce_qui + (k.r - 0.40) * 0.95 + 0.26 * (macchie - 0.5) + 0.26 * smoothstep(0.35, 0.85, COLOR.b) * (0.4 + k.b);
	vec3 base = mix(antica(osso, 0.5) * 0.90, antica(sporco, 0.5), clamp(0.72 * smoothstep(0.62, 0.20, luce_qui + 0.5 * (k.r - 0.40)) + 0.55 * smoothstep(0.50, 0.72, macchie * 0.6 + k.g * 0.4), 0.0, 0.9));
	float crepa = smoothstep(0.26, 0.10, k.r);
	t = mix(t, 0.04, crepa * 0.8);
	if (vita < 0.999) t = mix(t, 0.06, smoothstep(0.16, 0.0, soglia));                                      // dove si sbriciola è già cenere

	// nelle orbite la brace sta in fondo: sull'orlo è nera, in mezzo scotta
	float dentro = (1.0 - smoothstep(0.2, 0.6, COLOR.g)) * orbite;
	float guizza = 0.5 * pn_rr(dentro_i_quadri.xy * 60.0 * vec2(1.0, 0.6) - vec2(0.0, TIME * 2.6)) + 0.5 * pn_rr(dentro_i_quadri.zy * 130.0 - vec2(0.0, TIME * 4.2));
	float cova = dentro * dentro * min(arde, 1.0) * clamp(0.18 + 0.20 * min(arde, 3.4) * (0.55 + 0.90 * guizza), 0.0, 1.0);
	vec3 luce = pn_brace(fuoco, cova) * step(0.02, cova);
	if (spettro > 0.0) {
		vec4 c = textureGrad(scolpite, vec3(m * f * 0.62, float(FERRO)), gx * f * 0.62, gy * f * 0.62);
		float viva = smoothstep(0.30, 0.75, pn_rr(dentro_i_quadri.xy * 5.0 + dentro_i_quadri.zz * 3.0 - vec2(0.0, TIME * 0.7)));
		float ardono = spettro * max(smoothstep(0.31, 0.14, c.r) * (0.38 + 0.62 * viva), 0.34 * viva * smoothstep(0.42, 0.60, c.r));
		luce = max(luce, pn_brace(fuoco, ardono) * smoothstep(0.16, 0.34, ardono));
		base *= 1.0 - 0.62 * spettro;
		t -= 0.10 * spettro;
	}
	ALBEDO = mix(rampa(base, clamp(t, 0.0, 1.0)), vec3(0.010, 0.007, 0.005), max(dentro, 0.0));
	EMISSION = luce;
	ROUGHNESS = 1.0;
	LIGHT_VERTEX = VERTEX + px * s.x + py * s.y + NORMAL * 0.012 * grande;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

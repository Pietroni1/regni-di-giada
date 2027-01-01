shader_type spatial;
// Fumo e polvere delle tecniche, dei corpi e dei posti (Equip.mat_fumo, Equip.fumo_basso): sbuffi dipinti a quadretti, quattro disegni in un foglio (tools/effetti/fumo.py), colmo in luce e
// pancia in ombra. Invecchiando non diventano trasparenti: si allargano e si strappano dall'orlo in dentro. Il colore è quello della particella, e di notte si spegne con tutto il resto.
// `alto`: a che altezza dal suolo sta il nodo delle particelle, per il fumo che striscia: si dirada prima di toccare terra, sennò il cartello che entra nel suolo si vede tagliato dritto.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D foglio : filter_nearest, repeat_disable, hint_default_black;
uniform float alto = 1000.0;
uniform float sfuma = 0.22;
global uniform float notte;

varying float v_su;
varying float v_fase;
varying flat vec3 v_disegno;          // casella del foglio, e da che parte è voltato

void vertex() {
	float caso = fract(float(INSTANCE_ID) * 0.61803 + fract(NODE_POSITION_WORLD.x * 7.31 + NODE_POSITION_WORLD.z * 3.17));
	v_disegno = vec3(step(0.5, fract(caso * 2.0)), step(0.5, caso), step(0.5, fract(caso * 7.0)) * 2.0 - 1.0);
	v_fase = INSTANCE_CUSTOM.y;
	float giro = sin(INSTANCE_CUSTOM.x) * 0.45 + (fract(caso * 13.0) - 0.5) * 0.5;       // appena storto: la luce deve restare in alto
	float c = cos(giro), s = sin(giro);
	// la misura della particella (zero finché non è nata: non si vede), che cresce con l'età
	vec2 q = mat2(vec2(c, -s), vec2(s, c)) * VERTEX.xy * length(MODEL_MATRIX[1].xyz) * vec2(1.12, 0.80) * mix(0.80, 1.35, v_fase);          // più larghi che alti
	vec3 qui = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	v_su = qui.y - NODE_POSITION_WORLD.y + alto;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = qui;
}

void fragment() {
	vec2 u = vec2(0.5 + (UV.x - 0.5) * v_disegno.z, UV.y);
	vec2 d = textureLod(foglio, (clamp(u, 0.008, 0.992) + v_disegno.xy) * 0.5, 0.0).rg;
	vec3 tinta = pow(COLOR.rgb, vec3(2.2)) + 0.004;          // arriva com'è dipinta: presa così com'è, la polvere era bianca
	float lu = dot(tinta, vec3(0.30, 0.59, 0.11));
	float freddo = smoothstep(0.0, 0.5, (max(tinta.g, tinta.b) - tinta.r) / max(max(tinta.g, tinta.b), 0.001));
	tinta = mix(vec3(lu), tinta, mix(0.86, 0.26, freddo));          // è fuliggine, non luce colorata: viola pieno, era una macchia di tempera; la polvere invece resta terra
	tinta = mix(tinta, lu * vec3(1.34, 0.95, 0.52), 0.80 * (1.0 - smoothstep(0.05, 0.40, 1.0 - min(tinta.r, min(tinta.g, tinta.b)) / max(max(tinta.r, max(tinta.g, tinta.b)), 0.001))));          // il grigio è polvere di strada
	tinta *= clamp(lu, mix(0.030, 0.062, notte), 0.115) / max(lu, 0.001);          // più scuro di così non si vede più il disegno (di notte era un buco nero), più chiaro è panna montata
	float soglia = 0.26 + 0.70 * smoothstep(0.10, 1.0, v_fase);          // strappati già alla nascita: interi, da lontano erano palle di pietra
	ALBEDO = tinta * (0.20 + 1.30 * d.r * d.r + 0.25 * d.r) * mix(1.0, 0.42, notte);
	ALPHA = smoothstep(soglia - 0.02, soglia + 0.05, d.g) * clamp(COLOR.a * 1.25, 0.0, 0.94) * smoothstep(0.0, sfuma, v_su);
}

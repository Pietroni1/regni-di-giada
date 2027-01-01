shader_type spatial;
// Le chiome nello stile antico: prende il posto di chioma.gdshader (Antico.RIFATTI) coi suoi stessi parametri. La fronda è dipinta foglia per foglia in foglie.png (tools/antico/foglie.py), e qui si legge così
// com'è, un punto del dipinto ogni sei-otto millimetri: fermandola sui quadretti da tre centimetri di tutto il resto, di una foglia restavano due o tre quadri, cioè coriandoli.
// Da lontano si leggono le misure ridotte del dipinto: la fronda diventa una macchia coi suoi vuoti, piena quanto prima. Una lettura sola per punto: fra i bambù una vista è quasi tutta fronde.
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;

#include "res://shader/traspare.gdshaderinc"

uniform float soglia = 0.42;
uniform vec3 tinta_notte : source_color = vec3(0.6, 0.85, 1.0);
uniform float forza_notte = 0.3;
uniform float luce_notte = 0.0;
uniform float cenere = 0.0;
global uniform float notte;
global uniform sampler2D foglie : filter_nearest_mipmap, repeat_disable;

varying vec3 tinta;
varying vec3 mondo;

void vertex() {
	tinta = COLOR.rgb;
	vec3 pi = MODEL_MATRIX[3].xyz;
	float hh = max(0.0, VERTEX.y) / 6.0;
	float sw = sin(TIME * 1.2 + pi.x * 0.21 + pi.z * 0.17) * 0.16 + sin(TIME * 3.3 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * 0.05;
	VERTEX.x += sw * hh;
	VERTEX.z += sw * 0.6 * hh;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 rampa(vec3 buio, vec3 mezzo, vec3 chiaro, float b) {
	return b < 0.45 ? mix(buio, mezzo, b / 0.45) : mix(mezzo, chiaro, min((b - 0.45) / 0.50, 1.0));
}

void fragment() {
	vec2 uv = clamp(UV, 0.001, 0.999);
	ivec2 q = ivec2(uv * 2.0);
	int specie = q.x + q.y * 2;             // 0 ciliegio, 1 pino, 2 acero, 3 foglie lunghe
	float livello = floor(clamp(0.5 * log2(max(length(dFdx(UV)) * length(dFdy(UV)) * 65536.0, 1e-6)) + 0.15, 0.0, 5.0));
	vec3 t = textureLod(foglie, vec2(uv.x, (uv.y + 1.0) / 3.0), livello).rgb;          // c'è o non c'è · numero della foglia · quanto è in luce
	float id = t.g, b = t.b;
	// le carte viste di taglio se ne vanno, foglia per foglia: allungato a strisce, il dipinto pareva un'asse rossa (non nella passata delle ombre del sole, che guarda dritta davanti a sé)
	float di_faccia = PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), normalize(VERTEX)));
	if (t.r < 0.5 - 0.02 * livello || di_faccia < 0.13 + 0.19 * fract(id * 5.0) || mi_copre_foglie(mondo, CAMERA_POSITION_WORLD, 4.6, id, specie == 3 ? 0.0 : 0.2)) discard;
	vec3 col, secca;
	if (specie == 0) { col = rampa(vec3(0.030, 0.004, 0.004), vec3(0.142, 0.016, 0.013), vec3(0.345, 0.054, 0.036), b); secca = vec3(0.36, 0.17, 0.13); }
	else if (specie == 1) { col = rampa(vec3(0.010, 0.015, 0.009), vec3(0.046, 0.058, 0.026), vec3(0.175, 0.185, 0.075), b); secca = vec3(0.20, 0.115, 0.050); }
	else if (specie == 2) { col = rampa(vec3(0.036, 0.009, 0.005), vec3(0.185, 0.044, 0.016), vec3(0.400, 0.138, 0.036), b); secca = vec3(0.235, 0.180, 0.055); }
	else { col = rampa(vec3(0.015, 0.020, 0.008), vec3(0.078, 0.090, 0.030), vec3(0.260, 0.255, 0.092), b); secca = vec3(0.23, 0.145, 0.055); }
	if (id > 0.90) col = secca * (0.25 + b);                                              // le foglie secche
	if (id < 0.03) col = vec3(0.050, 0.033, 0.021) * (0.5 + 2.0 * b);                     // i rametti
	col *= tinta;
	float grigio = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(col, vec3(1.06, 1.0, 0.92) * grigio, cenere);
	vec3 velo = mix(vec3(1.0), tinta_notte, 0.35);                                        // le tinte di notte delle mappe erano fatte per il vestito di prima: smeraldo e rosa
	col = mix(col, mix(col, vec3(grigio), 0.35) * velo, notte * forza_notte);
	ALBEDO = col;
	EMISSION = col * velo * (0.06 + 0.09 * id) * luce_notte * notte;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// le normali escono dal mezzo del ciuffo, da tutt'e due le facce della carta: il ciuffo ha un lato in luce e uno in ombra; e ogni foglia è voltata un po' a modo suo
	if (!FRONT_FACING) NORMAL = -NORMAL;
	LIGHT_VERTEX = VERTEX + NORMAL * 0.30;                                                // l'ombra si legge appena fuori dal ciuffo, sennò le carte si fanno ombra da sé e la luce si sbriciola
	NORMAL = normalize(NORMAL + vec3(fract(id * 37.7) - 0.5, fract(id * 91.3) - 0.5, 0.0) * 0.9 * (1.0 - livello * 0.2));
}

void light() {
	// la foglia è sottile: presa da dietro lascia passare un po' di luce
	float a = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (a > 0.0 ? 0.30 + 0.70 * a : 0.30 + 0.16 * a);
}

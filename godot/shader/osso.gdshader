shader_type spatial;
#include "comune.gdshaderinc"
// Le ossa (tools/effetti/ossa.py): avorio vecchio, bruno, a tratti lunghi come venature; crepe nere, terra nelle cavità, macchie di chi è stato sotto, gli spigoli consumati. In fondo alle orbite, quello che arde.
// Il disegno è misurato in metri veri: lo scheletro alto come una casa ha tante crepe quante ne servono (ingrandito con la forma, era plastica liscia).
// COLOR: R quanta luce arriva nelle pieghe, G = 0 il fuoco dentro, B gli spigoli.

uniform vec3 osso : source_color = vec3(0.80, 0.72, 0.55);
uniform vec3 sporco : source_color = vec3(0.17, 0.115, 0.07);
uniform vec3 fuoco : source_color = vec3(0.55, 1.0, 0.35);
uniform float arde = 2.4;                 // quanto brucia dentro (0: spento)
uniform float orbite = 1.0;               // 0: G non dice niente (le ossa cucite sulle armature: antiche.py)
uniform float vita = 1.0;                 // 1 intero … 0 disfatto in polvere
uniform float spettro = 0.0;              // 1: l'anima di un osso: annerito dal fuoco, con la brace che gli corre nelle crepe (era un osso di vetro verde, acceso sugli orli)

varying vec3 pos;
varying vec3 metri;

void vertex() {
	pos = VERTEX;
	metri = VERTEX * clamp(length(MODEL_MATRIX[0].xyz), 1.0, 9.0);
}

void fragment() {
	// la venatura corre lungo l'osso; a gradini, come la darebbe un pennello mezzo asciutto
	float vena = rum3(vec3(metri.x * 46.0, metri.y * 7.0, metri.z * 46.0)) * 0.60 + rum3(vec3(metri.x * 105.0, metri.y * 17.0, metri.z * 105.0) + 7.0) * 0.40;
	float largo = fbm3(metri * 7.0 + 2.0);
	float tono = smoothstep(0.10, 1.0, COLOR.r) * 0.72 + (vena - 0.5) * 0.62 + (largo - 0.5) * 0.55;
	tono = floor(clamp(tono, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
	vec3 c = mix(sporco * 0.55, osso * 0.60, tono);
	c = mix(c, osso * 0.92, smoothstep(0.40, 0.85, COLOR.b + (vena - 0.5) * 0.5) * 0.60);                     // gli spigoli, dove la mano l'ha lucidato
	c = mix(c, sporco * (0.35 + 0.5 * vena), smoothstep(0.56, 0.66, fbm3(metri * 3.4 + 4.0)) * 0.75);          // le macchie di chi è stato sotto terra
	float f = abs(fbm3(metri * vec3(9.0, 5.0, 9.0) + 3.0) - 0.5);
	float crepa = (1.0 - smoothstep(0.006, 0.026, f)) * smoothstep(0.40, 0.56, largo + 0.10 * spettro);
	float dentro = (1.0 - smoothstep(0.2, 0.6, COLOR.g)) * orbite;
	float guizza = 0.75 + 0.25 * sin(TIME * 9.0 + pos.x * 30.0) * sin(TIME * 5.3 + pos.y * 21.0);
	if (vita < 0.999 && rum3(pos * 34.0) > vita * 1.15) { discard; }
	c *= mix(1.0, 0.42 + 0.50 * smoothstep(0.35, 0.95, COLOR.r), spettro);
	ALBEDO = mix(c, vec3(0.018, 0.012, 0.008), max(dentro, crepa * 0.88));
	ROUGHNESS = 1.0;
	SPECULAR = 0.06;
	// nelle orbite la brace sta in fondo: attorno è rossa di buio, in mezzo scotta
	EMISSION = fuoco * (dentro * dentro * arde * guizza * (0.35 + 0.65 * vena) + spettro * 1.15 * crepa * (0.45 + 0.55 * guizza));
}

shader_type spatial;
#include "comune.gdshaderinc"
// Le ossa (tools/effetti/ossa.py): avorio vecchio sulle creste, terra nelle cavità, e quello che arde in fondo alle orbite.
// COLOR: R quanta luce arriva nelle pieghe, G = 0 il fuoco dentro, B gli spigoli.

uniform vec3 osso : source_color = vec3(0.80, 0.72, 0.55);
uniform vec3 sporco : source_color = vec3(0.17, 0.115, 0.07);
uniform vec3 fuoco : source_color = vec3(0.55, 1.0, 0.35);
uniform float arde = 2.4;                 // quanto brucia dentro (0: spento)
uniform float orbite = 1.0;               // 0: G non dice niente (le ossa cucite sulle armature: antiche.py)
uniform float vita = 1.0;                 // 1 intero … 0 disfatto in polvere
uniform float spettro = 0.0;              // 1: non è osso, è la sua anima (accesa sugli orli)

varying vec3 pos;

void vertex() { pos = VERTEX; }

void fragment() {
	float n = fbm3(pos * 26.0);
	float luce = smoothstep(0.12, 0.92, COLOR.r + 0.30 * (n - 0.5));
	vec3 c = mix(sporco, osso, luce) * (0.72 + 0.46 * n);
	c = mix(c, osso * 1.15, smoothstep(0.35, 0.85, COLOR.b) * 0.5);
	c = mix(c, sporco * 0.6, smoothstep(0.62, 0.70, fbm3(pos * 9.0 + 4.0)) * 0.6);          // le macchie di chi è stato sotto terra
	float dentro = (1.0 - smoothstep(0.2, 0.6, COLOR.g)) * orbite;
	float guizza = 0.75 + 0.25 * sin(TIME * 9.0 + pos.x * 30.0) * sin(TIME * 5.3 + pos.y * 21.0);
	float orlo = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	if (vita < 0.999 && rum3(pos * 34.0) > vita * 1.15) { discard; }
	ALBEDO = mix(c, vec3(0.02), dentro);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	EMISSION = fuoco * (dentro * arde * guizza + spettro * (0.25 + 1.6 * orlo));
}

shader_type spatial;
// Le cose che fanno luce nei villaggi: carta delle finestre, lanterne di carta, fiammelle delle lanterne di pietra.
// Di giorno sono quasi spente; al tramonto si accendono (uniforme globale `notte`, messa da tenebra.gd) e di notte
// tremolano appena, ognuna per conto suo.
uniform vec3 colore : source_color = vec3(1.0, 0.8, 0.5);
uniform float acceso = 2.0;         // quanta luce di notte
uniform float spento = 0.2;         // quanta di giorno
uniform float tremolio = 0.1;
global uniform float notte;
varying vec3 pm;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// una lanterna attaccata alla visuale riempirebbe lo schermo: entro due metri e mezzo svanisce
	if (smoothstep(1.3, 2.6, length(VERTEX)) <= fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) discard;
	vec2 chi = floor(pm.xz * 0.45);
	float fase = fract(sin(dot(chi, vec2(12.99, 78.23))) * 43758.5) * 6.28;
	float f = 1.0 + tremolio * sin(TIME * 4.3 + fase) * sin(TIME * 1.7 + fase * 2.0);
	float n = smoothstep(0.2, 0.7, notte);
	ALBEDO = colore * mix(1.0, 0.6, n);
	ROUGHNESS = 0.9;
	EMISSION = colore * mix(spento, acceso * f, n);
}

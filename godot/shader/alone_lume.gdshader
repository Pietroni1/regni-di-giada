shader_type spatial;
// L'alone tondo e morbido attorno a una fiammella (candele, lanterne): un quadrato sempre rivolto a chi guarda, tirato di un quarto verso la visuale così non
// taglia la pietra che ha dietro. Additivo e basso: di giorno si vede appena. La grandezza è la scala del nodo.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 colore : source_color = vec3(1.0, 0.55, 0.22);
uniform float forza = 0.42;
uniform float nicchia = 0.0;        // 1 = il lume sta in una nicchia: si vede dalla parte aperta (+z del nodo) e si spegne prima di guardarla di taglio.
                                    // Tirato verso chi guarda, da dietro bucava la pietra e di lato sbordava sul fianco
global uniform float notte;
varying float fase;
varying float visto;

void vertex() {
	float largo = length(MODEL_MATRIX[0].xyz);
	vec4 centro = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	centro.xyz -= normalize(centro.xyz) * largo * 0.25;
	MODELVIEW_MATRIX = mat4(vec4(largo, 0.0, 0.0, 0.0), vec4(0.0, largo, 0.0, 0.0), vec4(0.0, 0.0, largo, 0.0), centro);
	fase = fract(dot(MODEL_MATRIX[3].xz, vec2(0.731, 0.317))) * 6.28;
	visto = mix(1.0, smoothstep(0.35, 0.80, dot(normalize(MODEL_MATRIX[2].xyz), normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz))), nicchia);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	float trema = 0.90 + 0.06 * sin(TIME * 8.3 + fase) + 0.04 * sin(TIME * 21.0 + fase * 2.0);
	ALBEDO = colore * a * forza * trema * visto * mix(0.22, 1.0, notte);
	ALPHA = clamp(a, 0.0, 1.0);
}

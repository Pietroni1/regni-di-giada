shader_type spatial;
// Acqua dei laghi nel mondo dei regni: onde leggere che scorrono, il riflesso del cielo di adesso (i colori li passa
// Tenebra), il fondale che si intravede vicino a riva e un filo di schiuma che va e viene. La trasparenza segue quanta
// acqua c'è sotto ogni punto: la riva sfuma, invece del taglio netto fra il piano dell'acqua e il terreno.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

#include "fondale.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.10, 0.33, 0.42);
uniform vec3 alto : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 basso : source_color = vec3(0.8, 0.86, 0.92);
uniform float stelle = 0.0;
global uniform float notte;

varying vec3 pm;

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float vicino = 1.0 - smoothstep(30.0, 120.0, length(VERTEX));          // da lontano niente dettagli minuti (sfarfallano)
	vec3 n = pelo_acqua(pm.xz, TIME, mix(0.05, 0.16, vicino), vicino);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fondo = max(0.0, fondale(pm));
	vec3 v = normalize(CAMERA_POSITION_WORLD - pm);
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	vec3 r = reflect(-v, n);
	vec3 cielo = mix(basso, alto, smoothstep(0.05, 0.75, r.y));
	cielo = mix(cielo, vec3(dot(cielo, vec3(0.3, 0.59, 0.11))), 0.3);
	float schiuma = schiuma_riva(pm.xz, fondo, TIME) * vicino;
	vec3 bassa = mix(colore, vec3(0.16, 0.60, 0.56) * (0.25 + dot(colore, vec3(1.3))), 0.65);
	vec3 corpo = mix(bassa, colore, smoothstep(0.05, 1.6, fondo));
	ALBEDO = mix(corpo * (1.0 - f * 0.6), vec3(0.92, 0.97, 1.0), schiuma * 0.8);
	// di notte un blu suo (sennò il largo diventa un buco nero: un blu senza un po' di verde la passata finale lo schiaccia), più
	// vivo sul fianco delle onde rivolto a chi guarda, e le stelle nel riflesso
	float cresta = clamp(0.5 + dot(n.xz, v.xz) * 4.0, 0.0, 1.0);
	vec3 largo = mix(vec3(0.010, 0.046, 0.094), vec3(0.030, 0.108, 0.180), cresta);
	vec3 luce = cielo * f * 0.5 + mix(corpo * 0.10, largo, smoothstep(0.2, 1.8, fondo)) * notte + stelle_riflesse(r, TIME) * stelle * notte * vicino * (0.25 + f) * 0.8;
	EMISSION = luce * (1.0 - schiuma);
	ROUGHNESS = mix(0.07, 0.6, schiuma);
	SPECULAR = 0.6;
	float densa = mix(0.38, 0.94, smoothstep(0.02, 1.1, fondo));
	ALPHA = clamp(max(mix(densa, 1.0, f * 0.6) * smoothstep(0.0, 0.12, fondo), schiuma * 0.85), 0.0, 1.0);
}

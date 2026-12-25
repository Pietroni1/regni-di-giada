shader_type spatial;
// Il nucleo degli obelischi: la voce prigioniera. Cristallo vero, non un cono di luce: una faccia chiara e una scura, vene e bolle che stanno dentro (si guardano in profondità, lungo lo sguardo), un filo che arde.
// Trema sempre; a ogni colpo sobbalza; quando la pietra muore scoppia nelle sue schegge (UV2.x), che cadono e si spengono. Dai vertici: B = quanto si è sull'orlo, A = 0 sulle facce di rottura.
render_mode diffuse_burley, depth_draw_always;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/obelisco_volo.gdshaderinc"

uniform vec3 voce : source_color = vec3(0.54, 0.23, 0.75);
uniform vec3 centro = vec3(0.0, 2.0, 0.0);
uniform vec4 schegge[24];
uniform float battito = 0.0;         // il cuore dell'abisso si gonfia a ogni battito (il ritmo è quello di obelischi.gd)
global uniform float notte;
varying vec3 suo;
varying vec3 occhio;                 // da dove si guarda, nello spazio del cristallo
varying vec3 nm;
varying flat float morta;

void vertex() {
	suo = VERTEX;
	nm = NORMAL;
	int k = int(UV2.x + 0.5);
	float s = fract(float(k) * 0.618 + 0.21), colpo = posto.z;
	// vibra: su e giù come una corda, più in fretta e più largo quanto più è ferita
	float ampia = 0.006 + 0.016 * vita.z, veloce = 34.0 + 30.0 * vita.z;
	vec3 mosso = vec3(sin(TIME * veloce + VERTEX.y * 6.0), 0.4 * sin(TIME * veloce * 0.7), cos(TIME * veloce * 1.13 + VERTEX.y * 5.0)) * ampia;
	mosso.y += 0.05 * sin(TIME * 1.3) + 0.16 * exp(-colpo * 6.0) * sin(colpo * 26.0);
	morta = 0.0;
	if (vita.x >= 0.0) {
		float t = vita.x;
		vec3 c = schegge[k].xyz, d = normalize(c - centro + vec3(sin(s * 91.0), 0.5, cos(s * 57.0)) * 0.55);
		vec3 v = d * mix(2.6, 5.2, fract(s * 7.7)) + vec3(0.0, 1.6 + 2.0 * s, 0.0);
		float base = 0.05 + 0.05 * s, cade = (v.y + sqrt(v.y * v.y + 2.0 * GRAVITA * max(c.y - base, 0.05))) / GRAVITA, f = min(t, cade);
		vec3 ora = c + v * f - vec3(0.0, 0.5 * GRAVITA * f * f, 0.0);
		ora.y += dot(ora.xz, posto.xy) * smoothstep(0.0, cade, t);
		mat3 m = obe_gira(normalize(vec3(sin(s * 31.0), 0.3, cos(s * 77.0))), (7.0 + 9.0 * s) * f);
		VERTEX = m * (VERTEX - c) * 0.92 + ora;
		NORMAL = m * NORMAL;
		morta = t;
	} else {
		VERTEX = centro + (VERTEX - centro) * (1.0 + battito * clamp(posto.w - 0.7, 0.0, 1.2)) + mosso + obe_culla(VERTEX.y);
	}
	occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

// La voce a colore pieno: un rosa pallido, moltiplicato per sé, torna rosa vivo.
vec3 piena(vec3 c) {
	return c * c / max(max(c.r, max(c.g, c.b)), 0.05);
}

void fragment() {
	vec3 v = normalize(suo - occhio), n = normalize(nm), dietro = refract(v, n, 0.72), pieno = piena(voce), fondo = piena(pieno) * 0.22;
	float taglio = 1.0 - COLOR.a, mia = h31(floor(n * 6.0 + 0.5) + 3.0), faccia = clamp(-dot(n, v), 0.0, 1.0), sfuma = pow(1.0 - faccia, 2.2);
	// le facce: chi guarda in su da una parte è chiara, chi le volta le spalle è scura, e ognuna ci mette del suo. È questo che lo fa cristallo, anche a mezzogiorno
	float valore = smoothstep(-0.50, 0.90, dot(n, vec3(-0.46, 0.62, 0.635)) + 0.75 * (mia - 0.5));
	// dentro: vene e bolle in tre fette sempre più in fondo…
	float vene = 0.0, bolle = 0.0;
	for (int i = 0; i < 3; i++) {
		vec3 p = suo + dietro * (0.03 + 0.055 * float(i));
		vene += smoothstep(0.075, 0.0, abs(rum3(p * vec3(9.0, 3.6, 9.0) + float(i) * 7.0) - 0.5)) * (1.0 - 0.25 * float(i));
		bolle += smoothstep(0.80, 0.88, rum3(p * 21.0 + 5.0));
	}
	// … e un filo che arde lungo l'asse: si vede storto, spezzato da ogni faccia per cui lo si guarda. Il bianco sta solo lì, in un punto
	vec2 o = suo.xz - centro.xz - 0.045 * vec2(sin(suo.y * 5.0 + TIME * 0.7), cos(suo.y * 4.1 + TIME * 0.5));
	float quanto = max(-dot(o, dietro.xz) / max(dot(dietro.xz, dietro.xz), 1e-4), 0.0), d = length(o + dietro.xz * quanto);
	float filo = exp(-d * d / 0.0042) * exp(-quanto * 1.1), punto = exp(-d * d / 0.0011) * exp(-pow((suo.y + dietro.y * quanto - centro.y) / 0.085, 2.0)) * step(quanto, 1.2);
	float onda = obe_onda(suo.y), lampo = exp(-posto.z * 7.0), forza = posto.w;
	vec3 c = mix(fondo, pieno, 0.92 * valore) * (0.80 + 0.45 * vene) + pieno * bolle * 0.10;
	c += mix(pieno, voce, 0.45) * filo * 0.95;
	c += mix(pieno, voce, 0.40) * smoothstep(0.90, 1.0, COLOR.b) * smoothstep(0.42, 0.72, rum3(suo * 8.0 + mia * 9.0)) * (0.15 + 0.75 * valore);      // gli spigoli prendono luce, ma a tratti
	c = mix(c, fondo, sfuma * 0.75);                                                                // all'orlo è più scuro, e ci si vede attraverso
	c = mix(c, pieno * 0.5 + 0.05 * rum3(suo * 40.0), taglio * 0.6);
	float accesa = vita.x < 0.0 ? forza * (mix(0.45, 1.25, notte) + 1.4 * onda + 1.1 * lampo) : 2.0 * exp(-morta * 2.2) + 0.35 * exp(-morta * 0.25);
	ALBEDO = mix(fondo, pieno, 0.10 + 0.50 * valore) * 0.55;
	EMISSION = c * accesa + vec3(1.0, 0.96, 0.92) * punto * accesa * 1.6 * (1.0 - taglio);
	ALPHA = clamp(1.0 - 0.55 * sfuma + 0.5 * filo, 0.0, 1.0);
	ROUGHNESS = 0.10;
	SPECULAR = 0.65;
}

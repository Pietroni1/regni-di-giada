shader_type spatial;
// La voce prigioniera degli obelischi nello stile antico: prende il posto di obelisco_cuore.gdshader (Antico.RIFATTI), stesso tremito e stesso scoppio. Una scheggia di vetro nero, sfaldata, e sotto la pelle la brace
// che cammina: vene che salgono, si spengono, riprendono; quando la pietra canta o è colpita arde tutta. Era un cristallo al neon.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/obelisco_volo.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"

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

void fragment() {
	vec3 n = normalize(nm), an = abs(n), gx3 = dFdx(suo), gy3 = dFdy(suo);
	bool di_lato = an.x > an.z;
	vec2 m = an.y > 0.8 ? suo.xz : (di_lato ? suo.zy : suo.xy), gx = an.y > 0.8 ? gx3.xz : (di_lato ? gx3.zy : gx3.xy), gy = an.y > 0.8 ? gy3.xz : (di_lato ? gy3.zy : gy3.xy);
	vec2 t = m * AL_METRO, s = al_centro((floor(t) + 0.5 - t) / AL_METRO, gx, gy);
	vec3 q = suo + gx3 * s.x + gy3 * s.y, guarda = normalize(q - occhio);
	float mia = h31(floor(n * 6.0 + 0.5) + 3.0), davanti = clamp(-dot(n, guarda), 0.0, 1.0);
	float onda = obe_onda(q.y), lampo = exp(-posto.z * 7.0);
	float accesa = vita.x < 0.0 ? posto.w * (mix(0.66, 1.0, notte) + 0.9 * onda + 0.8 * lampo) : 1.5 * exp(-morta * 2.2) + 0.35 * exp(-morta * 0.25);
	// la brace si guarda attraverso il nero, un poco più in fondo della pelle: le vene salgono piano
	vec3 f = q + refract(guarda, n, 0.72) * 0.07;
	float sale = TIME * 0.22, filo = abs(rum3(vec3(f.x * 7.0, f.y * 2.4 - sale, f.z * 7.0)) - 0.5), ramo = abs(rum3(vec3(f.x * 15.0 + 4.0, f.y * 5.0 - sale * 1.6, f.z * 15.0)) - 0.5);
	float vena = max(smoothstep(0.052, 0.0, filo), 0.80 * smoothstep(0.034, 0.0, ramo)), covo = rum3(vec3(f.x * 3.1, f.y * 1.5 - sale * 0.6, f.z * 3.1) + 20.0);
	float calda = clamp(vena * (0.35 + 0.95 * covo) * (0.35 + 0.75 * davanti) * (0.75 + 0.5 * accesa), 0.0, 1.0);          // fili sottili: larghi, sul nero, erano le macchie di un leopardo
	float fondo_ = smoothstep(0.30, 0.95, covo) * davanti * davanti * (0.45 + 0.55 * max(smoothstep(0.20, 0.0, filo), smoothstep(0.14, 0.0, ramo)));          // e dietro il nero, la brace che cova
	float orlo = smoothstep(0.95, 1.0, COLOR.b) * smoothstep(0.52, 0.70, rum3(q * 14.0 + mia * 9.0)), falda = floor((0.35 + 0.65 * mia) * 5.0) / 5.0, rotta_ = 1.0 - COLOR.a;
	vec3 v = mix(lume_antico(voce), voce * vec3(0.62, 0.50, 0.44), 0.18);
	ALBEDO = mix(vec3(0.010, 0.009, 0.010) + vec3(0.030, 0.026, 0.024) * falda, vec3(0.082, 0.071, 0.058), orlo * 0.7) + 0.03 * rotta_ * rum3(q * 40.0);
	EMISSION = (pn_brace(v, calda * 0.80) * smoothstep(0.08, 0.40, calda) * 1.15 + v * vec3(0.30, 0.22, 0.20) * fondo_ * (0.5 + 0.8 * accesa)) * accesa * (1.0 - 0.6 * rotta_) + v * orlo * 0.05 * accesa;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

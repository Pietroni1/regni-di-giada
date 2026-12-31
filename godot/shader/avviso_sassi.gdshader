shader_type spatial;
// Le pietre degli avvisi (avviso_terra.gd): denti di terra che spuntano lungo l'orlo e sassi che si staccano dentro. Tutto il movimento è qui: salgono con l'attesa, tremano quando manca poco,
// saltano in aria col colpo, ricadono e rientrano.
render_mode shadows_disabled;

#include "res://shader/comune.gdshaderinc"

uniform vec3 pietra : source_color = vec3(0.34, 0.31, 0.29);
instance uniform vec4 stato = vec4(0.0, 0.0, 0.0, 0.0);          // fase (0-1), secondi dopo il colpo, tipo (0 pericolo, 1 riparo, 2 pozza), quanto rientrano (1 = sotto terra)
instance uniform vec4 colore : source_color = vec4(1.0, 0.20, 0.04, 1.0);

varying vec3 v_q;
varying float v_bordo;
varying float v_sotto;          // quanto è vicino a terra: lì la luce delle crepe lo prende
varying float v_seme;

mat3 gira(vec3 a, float x) {
	float s = sin(x), c = cos(x), o = 1.0 - c;
	return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s),
			vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s),
			vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c));
}

void vertex() {
	float fase = stato.x, t = stato.y;
	float s = INSTANCE_CUSTOM.x, misura = INSTANCE_CUSTOM.z, dopo = INSTANCE_CUSTOM.w;
	bool dente = INSTANCE_CUSTOM.y > 0.5;
	float a1 = fract(s * 91.7), a2 = fract(s * 37.3), a3 = fract(s * 13.9);
	vec3 f = dente ? vec3(0.52 + 0.3 * a1, 1.25 + 0.75 * a2, 0.34 + 0.2 * a3) : vec3(1.05, 0.55 + 0.35 * a1, 0.75 + 0.4 * a2);
	vec3 v = VERTEX * f * misura;
	vec3 n = normalize(NORMAL / f);
	vec3 asse = normalize(vec3(a1 - 0.5, a2 - 0.5 + 0.2, a3 - 0.5) + vec3(0.001));
	float su, tilt;
	vec3 dove = vec3(0.0);
	float trema = fase * fase * step(t, 0.0) * 0.012;
	if (dente) {
		// spuntano di poco appena c'è l'avviso, poi crescono fino al colpo
		su = 0.52 * smoothstep(0.0, 0.09 + 0.06 * dopo, fase) + 0.48 * smoothstep(0.1 + 0.3 * dopo, 1.0, fase);
		tilt = (a1 - 0.5) * 0.5 + 0.10 + 0.34 * su;                  // si piegano in fuori (z del nodo = verso fuori)
		v = gira(vec3(0.0, 1.0, 0.0), (a2 - 0.5) * 1.4) * v;
		v = gira(vec3(1.0, 0.0, 0.0), tilt) * v;
		n = gira(vec3(1.0, 0.0, 0.0), tilt) * (gira(vec3(0.0, 1.0, 0.0), (a2 - 0.5) * 1.4) * n);
		dove.y = misura * f.y * (mix(-1.15, 0.42, su) - 1.6 * stato.w);
	} else {
		su = smoothstep(0.35 + 0.3 * dopo, 1.0, fase);
		mat3 m = gira(asse, s * 30.0 + su * 3.0 * (a1 - 0.5) + fase * a2);
		v = m * v;
		n = m * n;
		dove.y = mix(-misura * 0.9, 0.06 + 0.42 * a3 * su, step(0.001, su) * min(su * 3.0, 1.0)) - 1.6 * misura * stato.w;
	}
	// il colpo: in aria, e giù
	if (t > 0.0) {
		float v0 = (dente ? 2.4 : 3.6) + 3.2 * a3;
		float cade = v0 / 7.5;                                       // quando tocca di nuovo terra
		float tt = min(t, cade);
		dove.y = max(dove.y + v0 * tt - 7.5 * tt * tt, misura * 0.18 - misura * 2.2 * smoothstep(cade + 0.15, cade + 0.55, t));
		dove.z += (0.8 + 2.0 * a1) * tt;
		dove.x += (a2 - 0.5) * 1.6 * tt;
		mat3 m = gira(asse, tt * (6.0 + 9.0 * a1));
		v = m * v;
		n = m * n;
	}
	dove.x += sin(TIME * 61.0 + s * 90.0) * trema;
	dove.y += sin(TIME * 53.0 + s * 50.0) * trema;
	v_q = VERTEX * 1.6 + s * 17.0;
	v_bordo = UV.x;
	v_seme = s;
	VERTEX = v + dove;
	v_sotto = 1.0 - smoothstep(0.0, 0.30, VERTEX.y);
	NORMAL = n;
}

void fragment() {
	float g = fbm3(v_q * 1.7), grana = rum3(v_q * 9.0);
	vec3 c = pietra * (0.42 + 0.85 * g) * (0.80 + 0.40 * grana) * (0.70 + 0.65 * fract(v_seme * 31.7));
	c = mix(c, pietra * 2.0, smoothstep(0.35, 1.0, v_bordo + (grana - 0.5) * 0.5) * 0.6);
	float spento = exp(-max(stato.y, 0.0) * 2.6);
	float caldo = (0.35 + 0.65 * stato.x) * spento;
	if (stato.z > 1.5) c *= 0.45;                                   // attorno a una pozza sono carbone
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
	float giu = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float sotto = clamp(0.5 - 0.6 * giu, 0.0, 1.0) * (0.25 + 0.75 * v_sotto);
	float vena = smoothstep(0.03, 0.0, abs(rum3(v_q * 0.9 + 5.0) - 0.5)) * v_sotto;
	EMISSION = colore.rgb * caldo * (sotto * sotto * 1.1 + vena * 2.4);
}

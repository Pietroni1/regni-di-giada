shader_type spatial;
// L'acqua che cade in su nello stile antico: prende il posto di fonte_filo.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Gocce scure e pesanti che salgono, chiare solo dove guardano il cielo (`pelo` = 0: tubi, con
// UV.y lungo il filo e COLOR.r la fase di ognuno), e il pelo della vasca, nero, coi cerchi che si stringono e la luna che ci si specchia (`pelo` = 1: un disco). Prima erano tubi al neon.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform float pelo = 0.0;
uniform float svelta = 0.32;
global uniform float notte;

const float SU = 2.83;          // dal pelo della vasca al centro della luna (luogo_giardino.gd: ALTA - PELO)
varying float pieno;
varying vec3 pm;
varying vec3 dal_mezzo;

float goccia(float v, float fase, float t) { return pow(0.5 + 0.5 * sin(6.2832 * (v * (5.0 + 2.0 * fase) - t * svelta * (1.6 + 0.5 * fase) + fase * 7.0)), 3.5); }

void vertex() {
	pieno = 1.0;
	if (pelo < 0.5) {
		float v = UV.y, capi = smoothstep(0.0, 0.06, v) * smoothstep(1.0, 0.93, v);
		pieno = goccia(v, COLOR.r, TIME);
		VERTEX += NORMAL * (0.038 * pieno + 0.010 * sin(v * 40.0 - TIME * 3.0) * (1.0 - pieno)) * mix(1.6, 1.0, capi);
		VERTEX.xz += 0.018 * vec2(sin(v * 9.0 - TIME * 1.3 + COLOR.r * 9.0), cos(v * 8.0 - TIME * 1.1 + COLOR.r * 5.0)) * capi;
	}
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dal_mezzo = pm - MODEL_MATRIX[3].xyz;
}

void fragment() {
	ALBEDO = vec3(0.012, 0.013, 0.010);
	ROUGHNESS = 1.0;
	vec3 cielo_chiuso = mix(vec3(0.270, 0.245, 0.210), vec3(0.050, 0.050, 0.058), notte), osso = vec3(0.50, 0.45, 0.335);
	if (pelo < 0.5) {
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float su = floor(clamp(n.y * 0.62 + 0.38 + 0.25 * (pieno - 0.5), 0.0, 1.0) * 6.0 + 0.5) / 6.0, orlo = step(0.34, dot(normalize(NORMAL), VIEW));
		EMISSION = mix(vec3(0.014, 0.015, 0.011), cielo_chiuso * 0.36, su * su) * mix(0.30, 1.0, orlo) + vec3(0.07, 0.065, 0.055) * step(0.97, su) * orlo + osso * notte * (0.06 + 0.34 * smoothstep(0.25, 1.0, UV.y)) * su * orlo;
		ALPHA = mix(0.50, 0.92, pieno);
	} else {
		vec2 t = pm.xz * 48.0, s = al_centro((floor(t) + 0.5 - t) / 48.0, dFdx(pm.xz), dFdy(pm.xz));
		vec3 q = dal_mezzo + dFdx(dal_mezzo) * s.x + dFdy(dal_mezzo) * s.y;
		float r = length(q.xz), tt = floor(TIME * 10.0) / 10.0, o = cos(r * 15.0 + tt * 2.6) * smoothstep(2.2, 0.3, r), k = 0.0;          // i cerchi vanno verso il mezzo
		for (int j = 0; j < 8; j++) {
			float d = distance(q.xz, vec2(sin(float(j) * 0.7854), cos(float(j) * 0.7854)) * 1.62);
			k += cos(d * 24.0 + tt * 3.4 + float(j)) * smoothstep(0.75, 0.05, d);
		}
		vec2 fuori = q.xz / max(r, 0.01);
		vec3 n = normalize(vec3(fuori.x * 0.10 * o + 0.05 * k, 1.0, fuori.y * 0.10 * o - 0.05 * k)), v = normalize(CAMERA_POSITION_WORLD - pm), d = reflect(-v, n);
		float f = 0.08 + 0.75 * pow(1.0 - clamp(v.y, 0.0, 1.0), 2.3), rotto = smoothstep(0.38, 0.62, rum(q.xz * 3.1 + vec2(tt * 0.35, -tt * 0.2)));          // i cerchi si vedono a tratti
		// radente ci si specchiano i monti e gli alberi, scuri; il cielo solo più su: tutta di cielo era una lastra di latta
		vec3 su = mix(mix(vec3(0.046, 0.037, 0.027), vec3(0.009, 0.009, 0.011), notte), cielo_chiuso * vec3(0.52, 0.50, 0.44), smoothstep(0.17, 0.60, d.y + 0.06 * (rotto - 0.5)));
		// la luna là sopra, capovolta nell'acqua e spezzata dai cerchi
		vec3 oc = q - vec3(0.0, SU, 0.0);
		float b = dot(oc, d), e = b * b - dot(oc, oc) + 1.04;
		if (e > 0.0 && b < 0.0) su = mix(vec3(0.060, 0.058, 0.048), osso * 1.15 * (0.55 + 0.45 * sqrt(e)), notte);
		EMISSION = vec3(0.008, 0.010, 0.007) + su * clamp(f + (0.13 * step(0.86, o) - 0.06 * step(o, -0.86) + 0.10 * step(0.80, k)) * rotto, 0.0, 0.9);
		ALPHA = 0.97;
	}
}

shader_type spatial;
// L'acqua del Giardino della Luna Sommersa: ferma nelle vasche (COLOR.g = 0; COLOR.b quanto è lontana dal mezzo) e quella che trabocca (COLOR.g = 1; UV di lato, e in giù).
// La luce viene da sotto: è la scheggia di luna che ci sta dentro.
render_mode blend_mix, cull_disabled, depth_draw_always;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/giardino.gdshaderinc"

uniform vec3 luce : source_color = vec3(0.84, 0.86, 0.92);
uniform vec3 acqua : source_color = vec3(0.16, 0.20, 0.17);
uniform vec4 gocce[4];                 // dove l'acqua cade nella vasca (metri della pianta, x e z; z del vettore = quanto): da lì si allargano gli anelli
uniform vec4 sommersa = vec4(0.0);     // la luna in fondo allo stagno: centro (metri della pianta), raggio (0 = non c'è), quanto sta sotto
uniform vec3 verso_luna = vec3(0.24, 0.47, 0.85);
uniform sampler2D pelle_luna : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 mondo;
varying float cade;

// La luna rotta, vista attraverso l'acqua: i pezzi, le conche, e la luce che esce dagli spacchi.
vec3 luna_sotto(vec2 p, vec3 v, float h, out float quanto) {
	vec2 q = p - v.xz / max(v.y, 0.22) * sommersa.w * 0.55 + (h - 0.4) * 0.55 - sommersa.xy;
	float r = length(q) / sommersa.z;
	vec2 pz = celle(q * 0.30 + 0.4 * vec2(rum(q * 0.5), rum(q * 0.5 + 9.0)) + 5.1);
	vec4 t = texture(pelle_luna, q / 7.5);
	float dentro = smoothstep(1.0, 0.90, r + 0.10 * (rum(q * 0.9) - 0.5)), spacco = smoothstep(0.20, 0.02, pz.x);
	quanto = dentro;
	return (mix(vec3(0.055, 0.085, 0.130), vec3(0.300, 0.365, 0.415), smoothstep(0.15, 0.85, t.b)) * (0.45 + 0.40 * pz.y) * mix(1.0, 0.45, r) + luce * spacco * 0.36) * dentro + luce * 0.09 * smoothstep(1.7, 0.7, r);
}

float onde(vec2 p) {
	float h = 0.5 * rum(p * 2.6 + vec2(TIME * 0.25, -TIME * 0.18)) + 0.3 * rum(p * 5.7 - vec2(TIME * 0.40, TIME * 0.22));
	for (int i = 0; i < 4; i++) {
		if (gocce[i].z <= 0.0) continue;
		float r = length(p - gocce[i].xy);
		h += gocce[i].z * 0.30 * sin(r * 15.0 - TIME * 7.0) * exp(-r * 1.5);
	}
	return h;
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cade = sommersa.z > 0.0 ? 0.0 : COLOR.g;       // il piano dello stagno non ha colori nei vertici: per Godot sono tutti bianchi, e pareva acqua che cade
	if (cade > 0.5) VERTEX += NORMAL * 0.035 * sin(UV.y * 9.0 - TIME * 6.0 + UV.x * 5.0) * smoothstep(0.05, 0.4, UV.y);
}

void fragment() {
	vec2 p = mondo.xz - origine.xz;
	vec3 v = normalize(CAMERA_POSITION_WORLD - mondo), lucido;
	if (cade < 0.5) {
		float h = onde(p), e = 0.03, vicino = 1.0 - smoothstep(0.02, 0.09, length(fwidth(p)));
		vec3 n = normalize(vec3(-(onde(p + vec2(e, 0.0)) - h) / e * 0.16 * vicino, 1.0, -(onde(p + vec2(0.0, e)) - h) / e * 0.16 * vicino));
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 l = lumi_sala(mondo - origine, n, n, v, 0.12, lucido);
		float taglio = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0), dentro = exp(-COLOR.b * 2.1);
		ALBEDO = acqua * 0.6;
		EMISSION = acqua * (l * 0.7 + chiaror_di_fondo(n) * 1.2) + luce * (0.34 * dentro + 0.03) * (0.45 + 0.9 * h) + lucido * 0.9 + notte * taglio * 0.35;
		ALPHA = mix(0.70, 0.95, taglio);
		if (sommersa.z > 0.0) {
			// lo stagno: sotto c'è la luna caduta, sopra ci si specchia il cielo
			float quanto; vec3 sotto = luna_sotto(p, v, h, quanto), rim = reflect(-v, n), nw = normalize(vec3(n.x * 0.5, 1.0, n.z * 0.5));
			// ci si specchia: la luna, rotta in strisce dalle onde larghe, il cielo, e i pini della riva di là
			vec2 ol = p * vec2(0.55, 0.62) + TIME * vec2(0.045, 0.03);
			rim = normalize(rim + vec3(rum(ol) - 0.5, rum(ol * 2.7 + 5.0) - 0.5, rum(ol + 13.0) - 0.5) * vec3(0.10, 0.17, 0.10) + vec3(0.0, 0.16 * (rum(p * 1.9 - TIME * 0.10) - 0.5), 0.0));
			float fres = 0.05 + 0.75 * pow(1.0 - clamp(dot(nw, v), 0.0, 1.0), 2.6);
			vec3 vl = normalize(verso_luna), lx_ = normalize(cross(vec3(0.0, 1.0, 0.0), vl)), ly_ = cross(vl, lx_);
			float l1 = max(dot(rim, vl), 0.0), macchie = texture(pelle_luna, vec2(dot(rim, lx_), dot(rim, ly_)) * 1.5 + 0.3).b;
			vec3 cielo = mix(vec3(0.105, 0.108, 0.098), vec3(0.026, 0.029, 0.031), smoothstep(0.0, 0.55, rim.y)) + vec3(0.72, 0.71, 0.66) * ((0.10 + 0.34 * macchie) * smoothstep(0.957, 0.968, l1) + 0.13 * pow(l1, 18.0));
			float gira_ = atan(rim.x, rim.z) * 11.0, punta = abs(fract(gira_) - 0.5) * 2.0, alti = 0.10 + 0.24 * h21(vec2(floor(gira_), 3.0)) * (1.0 - punta) + 0.10 * rum(vec2(gira_ * 0.5, 1.0));
			cielo = mix(vec3(0.010, 0.012, 0.010), cielo, smoothstep(alti - 0.012, alti + 0.012, rim.y));
			EMISSION = sotto * (1.0 - fres) * (0.62 + 0.45 * h) + acqua * (l * 0.22 + 0.06) + cielo * fres + lucido * 0.6;
			ALBEDO = vec3(0.012, 0.015, 0.012); ALPHA = 1.0;
		}
		ROUGHNESS = 0.08;
		SPECULAR = sommersa.z > 0.0 ? 0.0 : 0.6;
	} else {
		float x = abs(UV.x * 2.0 - 1.0), giu = UV.y * 1.6;
		float s = rum(vec2(UV.x * 17.0 + 0.6 * sin(giu * 3.0), giu * 2.2 - TIME * 2.6)) * 0.62 + rum(vec2(UV.x * 41.0, giu * 5.0 - TIME * 4.1)) * 0.38;
		float orlo = 1.0 - smoothstep(0.62, 1.0, x + 0.35 * (s - 0.5) * smoothstep(0.0, 0.5, UV.y));
		float velo = smoothstep(0.34, 0.78, s + 0.30 * smoothstep(0.35, 0.0, UV.y));
		lumi_sala(mondo - origine, vec3(0.0, 1.0, 0.0), normalize(v + vec3(0.0, 0.3, 0.0)), v, 0.3, lucido);
		ALBEDO = vec3(0.26, 0.28, 0.28);
		EMISSION = luce * (0.03 + 0.34 * velo * velo) * mix(1.0, 0.75, UV.y) + luce * 0.20 * smoothstep(0.80, 1.0, UV.y) * s;
		ALPHA = orlo * clamp(0.20 + 0.68 * velo + 0.30 * smoothstep(0.85, 1.0, UV.y), 0.0, 0.92);
		ROUGHNESS = 0.25;
	}
}

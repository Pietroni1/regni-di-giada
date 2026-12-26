shader_type spatial;
// Il Corteo dei Perduti (corteo.gd). INSTANCE_CUSTOM: ritardo, mezza strada in metri, seme, misura. Ognuno esce dalla terra, attraversa, sparisce; la veste resta indietro e
// si sfrangia, la lanterna dondola. `tempo` in secondi dall'inizio del corteo.
render_mode blend_mix, depth_draw_always, cull_disabled, shadows_disabled, specular_disabled;
#include "res://shader/comune.gdshaderinc"

const float VELOCE = 11.5;                                  // come in corteo.gd
instance uniform vec4 colore : source_color = vec4(0.36, 1.0, 0.58, 1.0);
instance uniform float tempo = 0.0;

varying vec3 v_q;
varying float v_che;
varying float v_vita;                                       // 0 non c'è ancora, 1 intero, poi si disfa
varying float v_seme;

float strada(float t, float lunga) { return -lunga + t * VELOCE; }

vec3 passo(float z, float s) { return vec3(0.34 * sin(z * 0.75 + s * 20.0), 0.05 * sin(z * 2.4 + s * 9.0), z); }

void vertex() {
	float t = tempo - INSTANCE_CUSTOM.x, lunga = INSTANCE_CUSTOM.y, s = INSTANCE_CUSTOM.z, m = INSTANCE_CUSTOM.w;
	float dura = lunga * 2.0 / VELOCE;
	v_seme = s;
	v_che = UV2.x;
	v_q = VERTEX;
	float su = smoothstep(0.0, 0.17, t), via = smoothstep(dura * 0.80, dura + 0.12, t);
	v_vita = su * (1.0 - via);
	vec3 p = VERTEX * m;
	if (UV2.x > 3.5) {
		// il filo segue la strada già fatta: resta teso un momento anche dopo che chi lo tirava è sparito
		float testa = strada(clamp(t, 0.0, dura), lunga), coda = mix(-lunga, testa, smoothstep(0.45, 1.25, t / dura));
		float z = mix(testa, coda, UV.x);
		vec3 qui = passo(z, s) + vec3(0.0, (1.02 - 0.30 * sin(UV.x * PI)) * m + 0.05 * sin(z * 3.0 - tempo * 9.0), 0.0);
		vec3 poi = passo(z + 0.1, s) + vec3(0.0, (1.02 - 0.30 * sin(UV.x * PI)) * m, 0.0);
		vec3 occhio = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
		vec3 lato = normalize(cross(poi - qui, occhio - qui));
		VERTEX = qui + lato * UV.y * 0.021 * step(0.0, t);
		NORMAL = vec3(0.0, 1.0, 0.0);
		v_vita = step(0.0, t) * (1.0 - smoothstep(dura * 0.95, dura * 1.35, t));
	} else {
		float basso = clamp(1.0 - VERTEX.y / 1.25, 0.0, 1.0);
		if (UV2.x > 1.5) {                                  // la lanterna dondola attorno alle mani; non tutti ce l'hanno
			float d = 0.28 * sin(tempo * 6.5 + s * 30.0);
			vec3 q = VERTEX - vec3(0.0, 1.06, 0.47);
			q.yz = vec2(q.y * cos(d) - q.z * sin(d), q.y * sin(d) + q.z * cos(d));
			p = (q * (fract(s * 7.0) > 0.35 ? 1.25 : 0.0) + vec3(0.0, 1.06, 0.47)) * m;
		} else {
			p.z -= basso * basso * 0.62 * m;                // la veste resta indietro
			p.x += basso * 0.10 * sin(tempo * 8.0 + VERTEX.y * 4.0 + s * 20.0 + atan(VERTEX.x, VERTEX.z) * 2.0);
			p.z += basso * 0.10 * cos(tempo * 7.0 + VERTEX.y * 5.0 + s * 11.0);
		}
		float z = strada(clamp(t, 0.0, dura + 0.15), lunga);
		p.y += -2.1 * m * (1.0 - su) * (1.0 - su) + 0.55 * via * via;      // esce dalla terra; in fondo si alza e si perde
		p.xz *= 1.0 + 0.30 * via;
		const float china = 0.13;                                 // cammina piegato in avanti
		p.z += p.y * sin(china);
		VERTEX = p + passo(z, s);
	}
	if (t < 0.0) VERTEX = vec3(0.0, -50.0, 0.0);
}

void fragment() {
	vec3 c = colore.rgb;
	if (v_che > 3.5) {
		float corre = pow(0.5 + 0.5 * sin(UV.x * 40.0 + tempo * 22.0), 6.0), lato = 1.0 - abs(UV.y);
		ALBEDO = vec3(0.0);
		EMISSION = mix(c, vec3(1.0), 0.12 + 0.4 * corre) * (0.85 + 1.5 * corre);
		ALPHA = v_vita * smoothstep(0.0, 0.5, lato) * (1.0 - 0.55 * UV.x);
	} else {
		float n = fbm3(vec3(v_q.x * 5.0, v_q.y * 2.6 - tempo * 0.9, v_q.z * 5.0) + v_seme * 17.0);
		float orlo = clamp(1.0 - v_q.y / 0.72, 0.0, 1.0);
		float buchi = n - (orlo * orlo * 0.62 + (1.0 - v_vita) * 0.95) - 0.10;
		if (v_che < 1.5 && buchi < 0.0 || v_vita < 0.02) discard;
		float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4);
		float arde = (1.0 - smoothstep(0.0, 0.085, buchi)) * step(v_che, 1.5);
		if (v_che > 2.5) {
			ALBEDO = vec3(0.0);
			EMISSION = mix(c, vec3(1.0, 1.0, 0.86), 0.55) * (2.4 + 0.8 * sin(tempo * 23.0 + v_seme * 40.0));
		} else if (v_che > 1.5) {
			ALBEDO = vec3(0.05, 0.06, 0.055);
			EMISSION = c * fr * 0.4;
		} else {
			// la veste: quasi nera, la luce della lanterna sul davanti, il contorno freddo
			float luce = exp(-length(v_q - vec3(0.0, 0.85, 0.55)) * 3.4);
			float buio = smoothstep(0.35, 0.95, v_che);
			ALBEDO = mix(vec3(0.006, 0.013, 0.010) * (0.4 + 1.2 * n), vec3(0.0), buio);
			EMISSION = (c * (0.70 * fr * fr + 0.10 * fr + 0.50 * luce + 0.012 * n + 0.10 * orlo * n) + mix(c, vec3(1.0), 0.2) * arde * 1.1) * (1.0 - buio);
			// due braci in fondo al cappuccio
			float occhi = 1.0 - smoothstep(0.010, 0.024, length(vec2(abs(v_q.x) - 0.040, (v_q.y - 1.735) * 1.3)));
			EMISSION += mix(c, vec3(1.0), 0.45) * occhi * buio * 3.2;
		}
		ROUGHNESS = 0.95;
		ALPHA = clamp(v_vita * 1.6, 0.0, 1.0) * (v_che > 1.5 ? 1.0 : mix(0.96, 0.62, orlo));
	}
}

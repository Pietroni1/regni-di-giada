shader_type spatial;
// Il Corteo dei Perduti (corteo.gd). INSTANCE_CUSTOM: ritardo, mezza strada in metri, seme, misura. Ognuno esce dalla terra, attraversa, sparisce; la veste resta indietro e
// si sfrangia, la lanterna dondola. `tempo` in secondi dall'inizio del corteo.
render_mode blend_mix, depth_draw_always, cull_disabled, shadows_disabled, specular_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"
global uniform float notte;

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

// Il sudario è lino vecchio a pieghe, dipinto a tratti lunghi dall'alto in basso; la luce è solo quella della lanterna che hanno in mano, e quella dell'orlo che si consuma.
// (Erano sagome di vetro verde col contorno bianco.)
void fragment() {
	vec3 c = colore.rgb;
	if (v_che > 3.5) {
		float corre = pow(0.5 + 0.5 * sin(UV.x * 40.0 + tempo * 22.0), 9.0), lato = 1.0 - abs(UV.y);
		ALBEDO = vec3(0.23, 0.19, 0.13) * (0.45 + 0.7 * step(0.5, fract(UV.x * 46.0 + UV.y * 0.5))) * mix(1.0, 0.5, notte);          // corda ritorta
		EMISSION = pn_brace(c, 0.74) * corre;
		ALPHA = v_vita * smoothstep(0.0, 0.4, lato) * (1.0 - 0.55 * UV.x);
	} else {
		float n = fbm3(vec3(v_q.x * 5.0, v_q.y * 2.6 - tempo * 0.9, v_q.z * 5.0) + v_seme * 17.0);
		float orlo = clamp(1.0 - v_q.y / 0.72, 0.0, 1.0);
		float buchi = n - (orlo * orlo * 0.62 + (1.0 - v_vita) * 0.95) - 0.10;
		if (v_che < 1.5 && buchi < 0.0 || v_vita < 0.02) discard;
		float arde = (1.0 - smoothstep(0.0, 0.085, buchi)) * step(v_che, 1.5);
		if (v_che > 2.5) {
			ALBEDO = vec3(0.0);
			// carta unta con dietro la fiamma: calda in basso, del suo colore in alto
			EMISSION = pn_brace(mix(c, vec3(0.90, 0.42, 0.12), 0.45), clamp(0.40 + 0.34 * (1.0 - smoothstep(0.90, 1.10, v_q.y)) + 0.16 * (pn_r(tempo * 11.0 + v_seme * 40.0) - 0.5), 0.0, 0.80));
		} else if (v_che > 1.5) {
			ALBEDO = vec3(0.060, 0.050, 0.042);          // ferro
			EMISSION = vec3(0.0);
		} else {
			float buio = smoothstep(0.35, 0.95, v_che), a = UV.x * 6.2831853;
			float piega = 0.5 + 0.5 * (0.65 * sin(a * 7.0 + 0.8 * sin(a * 2.0)) + 0.35 * sin(a * 13.0 + 1.1));
			float tratto = pn_rr(vec2(UV.x * 84.0, v_q.y * 4.0 + v_seme * 40.0)) * 0.65 + pn_rr(vec2(UV.x * 190.0, v_q.y * 9.0)) * 0.35;
			float tono = floor((0.12 + 0.88 * piega * piega) * (0.30 + 0.95 * tratto) * 7.0 + 0.5) / 7.0;
			vec3 lino = mix(vec3(0.022, 0.022, 0.018), vec3(0.430, 0.390, 0.285), tono);
			lino = mix(lino, c * dot(lino, vec3(0.30, 0.59, 0.11)) * 1.5, 0.30 + 0.45 * orlo);          // muffa, verso terra
			ALBEDO = lino * (1.0 - buio) * mix(0.62, 1.0, notte);
			// la lanterna fa luce sul davanti: sulle maniche e sul petto, non attorno alla sagoma
			float luce = exp(-length(v_q - vec3(0.0, 0.85, 0.55)) * 4.2) * (0.35 + 0.9 * tono);
			EMISSION = (pn_brace(c, 0.24 + 0.50 * luce) * smoothstep(0.02, 0.24, luce) + pn_brace(c, 0.30 + 0.50 * arde) * smoothstep(0.05, 0.35, arde)) * (1.0 - buio);
			// due braci in fondo al cappuccio
			float occhi = 1.0 - smoothstep(0.012, 0.024, length(vec2(abs(v_q.x) - 0.040, (v_q.y - 1.735) * 1.3)));
			EMISSION += pn_brace(c, 0.86) * occhi * buio * 1.3;
		}
		ROUGHNESS = 0.95;
		ALPHA = clamp(v_vita * 1.6, 0.0, 1.0);
	}
}

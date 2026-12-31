shader_type spatial;
#include "res://shader/traspare.gdshaderinc"
// Le rupi scolpite che chiudono le mappe lontane (tools/effetti/rocce.py): la roccia dipinta del terreno di quella mappa, proiettata dai tre lati.
// Nei colori dei vertici: R = luce nelle pieghe, G = 0 dove il materiale è un altro (il cappello dei camini, i tetti delle torri), B = spigoli.

uniform sampler2DArray strati : filter_linear_mipmap_anisotropic, repeat_enable;          // le texture del terreno (terreno.gdshader)
uniform sampler2DArray strati_notte : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D variazione : filter_linear_mipmap, repeat_enable;
uniform float tono = 1.45;          // come il terreno
uniform float passo = 11.0;         // metri di roccia per riquadro: più largo che a terra, queste sono alte trenta metri
uniform float alta = 0.55;          // < 1 stira i blocchi verso l'alto
uniform vec2 centro = vec2(0.0);
uniform vec3 tinta = vec3(1.0);
uniform float grigio = 0.0;
uniform float piatto = 0.0;         // muratura: quanto si calma il disegno della roccia (le pietre sono già scolpite)
uniform vec3 altro = vec3(1.0);     // il secondo materiale: quanto se ne cambia il colore
uniform float verde = 0.0;          // quanto si copre di muschio e d'erba sui ripiani …
uniform float strato_verde = 0.0;   // … e con quale strato del terreno
uniform float righe = 0.0;          // strati di colore, come l'arenaria
uniform vec3 tinta_notte = vec3(1.0);         // e un filo del colore di quel cielo (nella Selva, sotto una luna verde, i pilastri in ombra erano blu)
uniform float spenta = 0.0;         // quanto colore perde di notte: la roccia blu sotto la luna, coi colori della passata finale, diventava elettrica
global uniform float notte;
global uniform float bagnato;

varying vec3 pm;
varying vec3 nm;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec4 strato(vec2 uv, float i, vec2 dx, vec2 dy) {
	if (notte < 0.01) return textureGrad(strati, vec3(uv, i), dx, dy);
	if (notte > 0.99) return textureGrad(strati_notte, vec3(uv, i), dx, dy);
	return mix(textureGrad(strati, vec3(uv, i), dx, dy), textureGrad(strati_notte, vec3(uv, i), dx, dy), notte);
}

// la roccia dipinta vista dai tre lati
vec4 tre_lati(vec3 l, vec3 dx, vec3 dy, vec3 w) {
	vec4 r = vec4(0.0);
	if (w.x > 0.02) r += strato(l.zy, 5.0, dx.zy, dy.zy) * w.x;
	if (w.z > 0.02) r += strato(l.xy + 0.37, 5.0, dx.xy, dy.xy) * w.z;
	if (w.y > 0.02) r += strato(l.xz + 0.71, 5.0, dx.xz, dy.xz) * w.y;
	return r / max(0.94, step(0.02, w.x) * w.x + step(0.02, w.y) * w.y + step(0.02, w.z) * w.z);
}

vec3 rilievo(vec3 n, vec3 pos, float h, float forza) {
	vec3 dpx = dFdx(pos), dpy = dFdy(pos);
	float dhx = dFdx(h), dhy = dFdy(h);
	vec3 r1 = cross(dpy, n), r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 q = abs(det) * n - forza * sign(det) * (dhx * r1 + dhy * r2);
	return dot(q, q) > 1e-12 ? normalize(q) : n;
}

void fragment() {
	if (mi_copre(pm, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	vec3 n = normalize(nm);
	vec3 l = vec3(pm.x - centro.x, -pm.y * alta, pm.z - centro.y) / passo;
	float dist = length(VERTEX);
	float sfuma = 1.0 + (1.2 + 4.0 * notte) * smoothstep(40.0, 220.0, dist);          // da lontano, più calma: di notte era una grana di puntini
	vec3 dx = dFdx(l) * sfuma, dy = dFdy(l) * sfuma;
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec4 r = tre_lati(l, dx, dy, w);
	// da vicino, blocchi larghi undici metri sono sfocati: ci si posa sopra la stessa roccia molto più fitta, solo come chiari e scuri
	float accanto = 1.0 - smoothstep(6.0, 20.0, dist);
	if (accanto > 0.01) {
		vec4 f = tre_lati(l * 4.3 + 0.19, dx * 4.3, dy * 4.3, w);
		// divisa per sé stessa sfocata (32 punti) e senza il muschio (`nuda`): contro la media del riquadro il muschio, in grigio, faceva una mimetica
		float media = dot(tre_lati(l * 4.3 + 0.19, vec3(1.0, 0.0, 1.0) / 32.0, vec3(0.0, 1.0, 0.0) / 32.0, w).rgb, vec3(0.3, 0.59, 0.11));
		float nuda = 1.0 - smoothstep(0.01, 0.07, f.g - max(f.r, f.b));
		r.rgb *= mix(1.0, clamp(dot(f.rgb, vec3(0.3, 0.59, 0.11)) / max(media, 0.01), 0.55, 1.5), accanto * 0.75 * (1.0 - piatto) * nuda);
		r.a += (f.a - 0.5) * 0.24 * accanto;
	}
	vec3 col = mix(r.rgb, vec3(dot(r.rgb, vec3(0.3, 0.59, 0.11))) * vec3(1.02, 1.0, 0.97) * 0.55 + 0.22, piatto);
	col = pow(col, vec3(tono));
	// canaloni e colature: larghi pochi metri, alti dieci volte tanto
	float cola = texture(variazione, vec2((abs(n.x) > abs(n.z) ? l.z : l.x) * passo / 23.0, pm.y / 190.0)).g;
	float chiazze = texture(variazione, vec2(l.x + l.z, l.y * 1.4) * passo / 61.0).r;
	col *= clamp(0.62 + 0.76 * cola, 0.6, 1.35) * (0.80 + 0.40 * chiazze);
	if (righe > 0.0) {
		float y = pm.y * 0.052 + (chiazze - 0.5) * 0.16;
		vec3 riga = mix(vec3(0.74, 0.62, 0.62), vec3(1.30, 1.10, 0.86), texture(variazione, vec2(0.31, y)).b);
		col *= mix(vec3(1.0), riga, righe * (1.0 - 0.55 * notte));          // (di notte il contrasto della passata finale le raddoppiava)
	}
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), grigio) * tinta;
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(1.02, 1.0, 1.04), spenta * notte) * mix(vec3(1.0), tinta_notte, notte);
	col *= mix(altro, vec3(1.0), COLOR.g);
	col *= mix(0.26, 1.08, smoothstep(0.0, 1.0, COLOR.r));
	col = mix(col, col * 1.55 + 0.012, clamp(COLOR.b, 0.0, 1.0) * 0.55);
	if (verde > 0.0) {
		// l'erba dove si posa la terra: sui ripiani, e a barba giù dai bordi
		float su = smoothstep(0.46, 0.78, n.y + (r.a - 0.5) * 0.30 + (chiazze - 0.5) * 0.35) * verde * COLOR.g;
		if (su > 0.01) {
			vec3 e = pow(strato(l.xz * passo / 5.0, strato_verde, dx.xz * passo / 5.0, dy.xz * passo / 5.0).rgb, vec3(tono));
			col = mix(col, mix(e, vec3(dot(e, vec3(0.3, 0.59, 0.11))), grigio) * mix(0.45, 1.0, COLOR.r), su);
		}
	}
	ALBEDO = col * (1.0 - 0.22 * bagnato);
	// l'aria della notte davanti ai monti lontani (come il terreno): quelli in ombra di luna erano neri pieni
	EMISSION = vec3(0.010, 0.030, 0.072) * tinta_notte * tinta_notte * notte * smoothstep(60.0, 260.0, dist);
	NORMAL = rilievo(NORMAL, VERTEX, r.a, 0.16 * (1.0 - piatto) * (1.0 - smoothstep(60.0, 200.0, dist)));
	ROUGHNESS = 0.93 - 0.35 * bagnato;
	SPECULAR = 0.2 + 0.2 * bagnato;
}

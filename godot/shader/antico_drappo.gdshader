shader_type spatial;
// Teli al vento (Drappo) nello stile antico: prende il posto di drappo.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Tela tinta che ha preso anni di sole e di pioggia, con le onde del mare (seigaiha) tessute
// tono su tono, il gallone e l'insegna cuciti a filo d'oro vecchio. `logoro` lo mangia: strisce in fondo, buchi, strappi.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

instance uniform vec3 colore = vec3(0.14, 0.006, 0.01);       // (lineare: lo converte Drappo.crea)
instance uniform float logoro = 0.0;                          // 0 nuovo … 1 a brandelli
instance uniform float segno = 0.0;                           // 0 niente, 1 loto nel disco, 2 il trono a cinque lame, -1 uno straccio: nemmeno il gallone
uniform vec3 filo : source_color = vec3(0.80, 0.60, 0.24);
global uniform float bagnato;

varying vec3 mondo;
varying flat vec2 misura;
varying flat float seme;
varying float gonfio;

float mossa(vec2 m, float q, float s, float t) {
	float libero = q * (0.30 + 0.70 * q) * clamp(misura.y * 0.35, 0.35, 1.6);
	float z = sin(m.x * 1.9 + t + s * 6.0) * 0.20 + sin(m.y * 1.5 + t * 1.6 + m.x * 0.8) * 0.15 + sin(m.y * 3.4 + t * 2.7 + s * 3.0) * 0.05;
	return z * libero + sin(m.x * 8.5 + s * 9.0 + sin(m.y * 1.3 + s) * 0.8) * 0.045 * (1.0 - 0.45 * q);
}

void vertex() {
	misura = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	seme = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.137, 0.271, 0.093)));
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 m = VERTEX.xy * misura;
	float t = TIME * (0.9 + 0.35 * seme);
	float z = mossa(m, UV.y, seme, t);
	const float e = 0.05;
	float zx = mossa(m + vec2(e, 0.0), UV.y, seme, t) - z, zy = mossa(m - vec2(0.0, e), UV.y + e / misura.y, seme, t) - z;
	VERTEX.z += z;
	gonfio = z;
	NORMAL = normalize(vec3(-zx / e * misura.x, zy / e * misura.y, 1.0));
}

// Il trono visto di fronte, cinque lame su un seggio, alto r: la distanza dal bordo (la stessa formula di capo_sedeva.gdshader).
float insegna(vec2 p, float r) {
	const vec4 L[3] = vec4[3](vec4(0.0, 0.0, 1.0, 0.135), vec4(0.295, 0.105, 0.74, 0.105), vec4(0.530, 0.244, 0.52, 0.088));
	vec2 q = vec2(abs(p.x), p.y) / r;
	float d = max(q.x - 0.70, abs(q.y + 0.115) - 0.050);
	for (int i = 0; i < 3; i++) {
		vec2 o = q - vec2(L[i].x, 0.0), g = vec2(o.x * cos(L[i].y) - o.y * sin(L[i].y), o.x * sin(L[i].y) + o.y * cos(L[i].y));
		float k = clamp((g.y / L[i].z - 0.60) / 0.40, 0.0, 1.0);
		d = min(d, max(abs(g.x) - L[i].w * sqrt(1.0 - pow(k, 1.6)), max(-g.y, g.y - L[i].z)));
	}
	return d * r;
}

// Le onde del mare: file di cerchi, ognuna coperta a metà da quella sotto. Quanto si è lontani dal centro del cerchio che sta davanti, in raggi.
float onde(vec2 p) {
	float j = floor((p.y + 1.0) * 2.0);
	for (int i = 0; i < 4; i++) {
		float x = mod(p.x + mod(j, 2.0), 2.0) - 1.0, r = length(vec2(x, p.y - j * 0.5));
		if (r < 1.0) return r;
		j -= 1.0;
	}
	return 1.0;
}

void fragment() {
	if (mi_copre(mondo, CAMERA_POSITION_WORLD)) discard;
	vec2 m = UV * misura, gx = dFdx(m), gy = dFdy(m), t = m * AL_METRO, id = floor(t), manca = (id + 0.5 - t) / AL_METRO, s = al_centro(manca, gx, gy), u = (m + manca) / misura;
	m += manca;                                                // metri dall'angolo in alto
	s *= min(1.0, 0.035 / max(length(dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y), 1e-4));
	float lato = min(u.x, 1.0 - u.x) * misura.x, fine = min(1.0, 0.02 / max(max(length(gx), length(gy)), 0.0001));
	// l'orlo di sotto: a due code quando è intero, a strisce lunghe quando è logoro
	float strisce = rum(vec2(m.x * 5.5 + seme * 50.0, 1.0)) * 0.7 + rum(vec2(m.x * 17.0 + seme * 20.0, 4.0)) * 0.3;
	float fondo = 1.0 - 0.13 * (1.0 - abs(u.x - 0.5) * 2.0) * (1.0 - logoro) - logoro * (0.03 + 0.75 * strisce * strisce);
	float sotto = (fondo - u.y) * misura.y;                    // metri che mancano all'orlo
	if (sotto < (0.015 + 0.11 * logoro) * a_caso(vec2(id.x, seme * 10.0))) discard;
	if (logoro > 0.05) {
		float buco = rum(m * vec2(5.0, 3.2) + seme * 40.0) * 0.65 + rum(m * 13.0) * 0.35;
		float strappo = abs(rum(vec2(m.x * 3.1 + seme * 30.0, m.y * 0.25)) - 0.5);
		if (buco > mix(1.25, 0.74, logoro * (0.3 + 0.7 * u.y)) || (strappo < 0.014 * logoro && u.y > 0.22)) discard;
		if (lato < logoro * 0.08 * rum(vec2(m.y * 6.0, u.x > 0.5 ? 3.0 : 9.0) + seme * 10.0)) discard;
	}
	vec2 ms = m + floor(vec2(seme, fract(seme * 7.3)) * 256.0) / AL_METRO;
	vec4 k = textureGrad(scolpite, vec3(ms / LATO, float(TELA)), gx / LATO, gy / LATO);
	float macchie = textureGrad(scolpite, vec3(ms / 9.0 + 0.2, 1.0), gx / 9.0, gy / 9.0).a;
	vec3 tinta = antica(colore, 0.35), oro = antica(filo, 0.5) * 0.95;
	// le pieghe fanno ombra, il sole ha stinto in alto e dove gonfia, la pioggia ha portato giù la tinta
	float chiaro = 0.06 + k.r * 0.90 + (FRONT_FACING ? gonfio : -gonfio) * 0.55 + 0.16 * (macchie - 0.5);
	if (segno > 0.5 && segno < 1.5) {
		float r = onde(m / 0.115);
		chiaro += (step(0.5, fract(r * 3.0 - 0.15)) - 0.5) * 0.085 * fine;
	}
	vec3 c = rampa(mix(tinta, tinta * 0.45 + luma(tinta) * 0.72, clamp(k.g * (0.30 + 0.45 * logoro) + 0.25 * smoothstep(0.55, 0.9, macchie), 0.0, 1.0)), clamp(chiaro, 0.0, 1.0));
	// il gallone lungo i bordi e il ricamo in mezzo
	float d = min(lato, min(m.y, sotto + logoro * 9.0)), largo = min(0.09, misura.x * 0.09);
	float ricamo = max(step(abs(d - largo), largo * 0.32), step(abs(d - largo * 1.9), 0.007) * 0.8);
	if (segno > 0.5) {
		vec2 e = (m - vec2(misura.x * 0.5, misura.x * 0.62)) / (misura.x * 0.30);
		float r = length(e), a = atan(e.x, -e.y);
		if (segno < 1.5) {
			float petalo = 0.40 + 0.32 * pow(abs(cos(a * 4.0)), 0.7);
			ricamo = max(ricamo, max(step(abs(r - 0.94), 0.075), max(step(abs(r - petalo), 0.050), step(r, 0.145))));
		} else ricamo = max(ricamo, step(insegna(vec2(e.x, 0.95 - e.y), 1.75), 0.0));
	}
	// i fili d'oro: punti di traverso, e dove si sono staccati resta l'ombra della tinta
	ricamo *= step(-0.5, segno) * step(0.34 + 0.34 * logoro, macchie * 0.7 + k.r * 0.45 + 0.20);
	float punto = mod(id.x + id.y, 3.0) < 1.0 ? 0.24 : 0.46;
	c = mix(c, rampa(oro, clamp(mix(0.40, punto, fine) + 0.35 * (chiaro - 0.4), 0.0, 1.0)), ricamo);
	c = mix(c, c * vec3(0.62, 0.50, 0.37), smoothstep(0.55, 1.0, u.y + 0.30 * (macchie - 0.5)) * (0.35 + 0.45 * logoro));
	ALBEDO = c * (1.0 - 0.28 * bagnato);
	ROUGHNESS = 1.0;
	LIGHT_VERTEX = VERTEX + dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y;
	NORMAL = normalize(NORMAL + dFdx(NORMAL) * s.x + dFdy(NORMAL) * s.y);
}

void light() {          // la luce che viene da dietro ci passa per metà
	float a = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, max(a, -a * 0.55), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

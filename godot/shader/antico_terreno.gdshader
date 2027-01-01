shader_type spatial;
// Il terreno nello stile antico: prende il posto di terreno.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Texture da 256 pixel ogni cinque metri (texture/antico/terreno.png), un
// materiale solo per ogni pixel (dove due si toccano vince il più alto: niente sfumature), la luce letta al centro del pixel e ferma su pochi toni.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/roccia_antica.gdshaderinc"

uniform sampler2D pesi_a : filter_linear, repeat_disable;   // secco, bosco, sabbia, terra
uniform sampler2D pesi_b : filter_linear, repeat_disable;   // roccia, neve, lastricato
uniform float neve = 0.0;            // 1 = il sesto strato è neve (regni e Arena; nella Distesa e nelle Vestigia è arenaria)
uniform sampler2D variazione : filter_linear_mipmap, repeat_enable;
global uniform float notte;
global uniform float bagnato;
uniform float meta = 300.0;
uniform float passo = 5.0;
uniform vec2 centro = vec2(0.0);
uniform vec3 tinta = vec3(1.0);
uniform float grigio = 0.0;
uniform float pelo = -1000.0;
const float N = 256.0;              // pixel per riquadro
const float TONI = 14.0;            // in quanti toni si ferma la luce

varying vec3 pm;
varying vec3 nm;

float caso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(nm);
	vec3 l3 = vec3(pm.x - centro.x, -pm.y, pm.z - centro.y) / passo;
	float dist = length(VERTEX);
	// una parete si guarda di lato, il resto dall'alto
	bool parete = n.y < 0.70;
	bool dx_ = abs(n.x) > abs(n.z);
	vec2 uv = parete ? (dx_ ? l3.zy : l3.xy + 0.37) : l3.xz;
	vec2 gx = parete ? (dx_ ? dFdx(l3).zy : dFdx(l3).xy) : dFdx(l3).xz, gy = parete ? (dx_ ? dFdy(l3).zy : dFdy(l3).xy) : dFdy(l3).xz;
	// il centro del pixel della texture: lì si legge tutto, luce compresa
	vec2 t = uv * N, manca = (floor(t) + 0.5 - t) / N;
	float det = gx.x * gy.y - gx.y * gy.x;
	vec3 qui = VERTEX, dove = pm;
	if (abs(det) > 1e-12) {
		vec2 s = vec2(gy.y * manca.x - gy.x * manca.y, gx.x * manca.y - gx.y * manca.x) / det;
		vec3 salto = dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y;
		s *= min(1.0, 0.07 / max(length(salto), 1e-4));
		qui += dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y;
		dove += dFdx(pm) * s.x + dFdy(pm) * s.y;
	}
	LIGHT_VERTEX = qui;
	vec2 lp = dove.xz - centro, id = floor(t);
	vec2 uvm = (lp + meta) / (2.0 * meta);
	vec4 a = texture(pesi_a, uvm), b = texture(pesi_b, uvm);
	float tot = a.r + a.g + a.b + a.a + b.r + b.g + b.b;
	float pesi[8] = float[8](max(0.0, 1.0 - tot), a.r, a.g, a.b, a.a, b.r, b.g, b.b);
	// dove un pixel del dipinto ne copre tanti dello schermo (i pendii, la visuale bassa) si vedrebbe il quadretto: lì si dipinge anche il minuto, quasi cinque volte più fitto, e i bordi si sfrangiano con lui
	float presso = smoothstep(1.8, 4.5, 1.0 / max(N * sqrt(length(gx) * length(gy)), 1e-5)), minuto = 1.0;
	vec2 mosso = vec2(0.0);
	if (presso > 0.0) {
		int suo = parete ? 5 : 0;
		float piu = parete ? 0.5 : pesi[0];
		for (int i = 1; i < 8; i++) if (pesi[i] > piu) { piu = pesi[i]; suo = i; }
		float media = max(ra_luce(textureLod(strati_antichi, vec3(0.5, 0.5, float(suo)), 12.0).rgb), 1e-3);
		vec2 f = uv * 4.7 + 0.31, fx = gx * 4.7, fy = gy * 4.7;
		float m1 = log2(ra_luce(textureGrad(strati_antichi, vec3(f, float(suo)), fx, fy).rgb) / media + 0.05);
		float m2 = log2(ra_luce(textureGrad(strati_antichi, vec3(f.yx * vec2(-1.0, 1.0) + 0.47, float(suo)), fx.yx * vec2(-1.0, 1.0), fy.yx * vec2(-1.0, 1.0)).rgb) / media + 0.05);
		mosso = clamp(vec2(m1, m2) * 0.55, -1.3, 1.3) / N * presso;
		minuto = mix(1.0, exp2(clamp(m1 * 0.55, -0.9, 0.8)), presso);
	}
	// la roccia: da vicino quella da toccare, da lontano quella dei versanti
	float lungi = smoothstep(32.0, 88.0, dist);
	vec4 rocciosa = vec4(0.0);
	if (parete || b.r > 0.02 || (b.g > 0.02 && dove.y > 40.0)) {
		float quale = texture(variazione, vec2((dx_ ? lp.y : lp.x) / 173.0, dove.y / 131.0)).r - 0.055;
		rocciosa = ra_roccia(((t + manca * N) / N + mosso) * passo, gx * passo, gy * passo, quale, lungi);
	}
	vec3 v1 = texture(variazione, lp / 97.0).rgb, v2 = texture(variazione, lp / 31.0).rgb;
	// la neve vecchia: dove il vento l'ha portata via affiora la terra bagnata (i bordi li frastaglia l'altezza dei due riquadri)
	float scoperta = neve > 0.5 && b.g > 0.05 && dove.y < 40.0 ? smoothstep(0.545, 0.640, v2.r * 0.55 + v1.b * 0.45) * 1.15 : 0.0;
	vec4 meglio = vec4(0.0);
	float vince = -1.0;
	int chi = 0;
	for (int i = 0; i < 8; i++) {
		float w = pesi[i];
		if (parete && i != 5) w *= 0.02;
		if (parete && i == 5) w = max(w, 0.5);
		if (i == 6 && dove.y > 40.0) w *= smoothstep(0.10, 0.45, rocciosa.a) * 1.3 - 0.2;          // la neve dei monti è vecchia: resta sulle mensole
		if (i == 1) w = max(w, scoperta * b.g);
		if (i == 6) w *= 1.0 - 0.60 * scoperta;
		if (w < 0.03) continue;
		vec4 c = textureGrad(strati_antichi, vec3(uv + mosso, float(i)), gx, gy);
		w *= 0.35 + c.a;
		if (w > vince) { vince = w; meglio = i == 5 ? vec4(rocciosa.rgb, c.a) : c; chi = i; }
	}
	vec3 col = meglio.rgb * minuto;
	if (chi == 6) col *= dove.y > 40.0 ? vec3(0.46, 0.43, 0.40) : neve > 0.5 ? mix(vec3(0.72, 0.68, 0.64), vec3(0.58), notte) : vec3(1.0);          // neve vecchia: al sole, da lontano, era un ritaglio di carta, e di notte chiara come di giorno
	else if (chi != 7 && scoperta * b.g > 0.0) col *= mix(vec3(1.0), vec3(0.62, 0.50, 0.40), b.g);          // (terra gelata, erba morta)
	// toni che cambiano a chiazze larghe decine di metri, a scalini coi bordi a pixel: rompono il riquadro che si ripete
	float macchia = v1.r * 0.6 + v2.g * 0.4;
	if (chi != 5) macchia = floor(macchia * 9.0 + (caso(id) - 0.5) * 0.9) / 9.0;
	col *= 0.62 + 0.82 * macchia;
	if (chi != 5 && chi != 7) col = mix(col, col * vec3(1.12, 0.94, 0.72), step(0.56, v2.b + (caso(id + 3.0) - 0.5) * 0.10) * 0.8);      // l'erba bruciata, la terra più rossa
	// le costole e i canaloni dei monti: prendono la luce davvero, e in fondo sono scuri
	float erta = smoothstep(0.93, 0.74, n.y);
	if (erta > 0.01) {
		float sporge;
		vec3 piega = ra_piega(variazione, dove, n, 15.0, sporge);
		NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, piega, erta), 0.0)).xyz);
		col *= mix(1.0, 0.50 + 0.66 * sporge, erta);
	}
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), grigio) * mix(vec3(1.0), tinta, 0.6);
	float riva = step(dove.y - pelo, 0.10 + 0.22 * meglio.a) * step(pelo, dove.y + 0.6);
	ALBEDO = col * (1.0 - 0.25 * bagnato) * (1.0 - 0.45 * riva);
	ROUGHNESS = 1.0;
}

void light() {
	// come nelle luci cotte di allora: chi è di taglio ne prende comunque un po'
	float a = dot(NORMAL, LIGHT);
	float l = a > 0.0 ? (LIGHT_IS_DIRECTIONAL ? 0.25 + 0.75 * a : 0.42 + 0.58 * a) * ATTENUATION : 0.0;
	float k = LIGHT_IS_DIRECTIONAL ? TONI : TONI * clamp(max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) / PI, 1.0, 6.0);          // una luce forte ha più toni: attorno ai lumi, sulla neve, si vedevano i cerchi
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * k + 0.5) / k;
}

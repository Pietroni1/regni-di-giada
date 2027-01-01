shader_type spatial;
// Il terreno nello stile antico: prende il posto di terreno.gdshader (Antico.RIFATTI) coi suoi stessi parametri. Texture da 128 pixel ogni cinque metri (texture/antico/terreno.png), un
// materiale solo per ogni pixel (dove due si toccano vince il più alto: niente sfumature), la luce letta al centro del pixel e ferma su pochi toni.
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D pesi_a : filter_linear, repeat_disable;   // secco, bosco, sabbia, terra
uniform sampler2D pesi_b : filter_linear, repeat_disable;   // roccia, neve, lastricato
uniform sampler2DArray strati_antichi : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D variazione : filter_linear_mipmap, repeat_enable;
global uniform float notte;
global uniform float bagnato;
uniform float meta = 300.0;
uniform float passo = 5.0;
uniform vec2 centro = vec2(0.0);
uniform vec3 tinta = vec3(1.0);
uniform float grigio = 0.0;
uniform float confine = 100000.0;
uniform float quadro = 0.0;
uniform float pelo = -1000.0;
const float N = 128.0;              // pixel per riquadro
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
	float dal_centro = mix(length(lp), max(abs(lp.x), abs(lp.y)), quadro);
	// i monti e le cose lontane hanno blocchi più larghi (quattro volte, il pixel resta netto): da vicino a lontano si passa a pixel sparsi, senza sfumare
	float lungi = max(smoothstep(34.0, 80.0, dist), smoothstep(confine - 5.0, confine + 9.0, dal_centro));
	bool largo = lungi > caso(id + 0.5);
	vec2 uv_r = largo ? uv * 0.25 + 0.21 : uv, rx = largo ? gx * 0.25 : gx, ry = largo ? gy * 0.25 : gy;
	if (parete) { uv_r.y *= 0.62; rx.y *= 0.62; ry.y *= 0.62; }
	vec4 meglio = vec4(0.0);
	float vince = -1.0;
	int chi = 0;
	for (int i = 0; i < 8; i++) {
		float w = pesi[i];
		if (parete && i != 5) w *= 0.02;
		if (parete && i == 5) w = max(w, 0.5);
		// la neve dei monti è vecchia: resta nei canaloni, a strisce che scendono (intera, da lontano erano buchi chiari nella montagna)
		if (i == 6 && dove.y > 40.0) w *= 1.9 * texture(variazione, vec2((lp.x + lp.y * 0.6) / 19.0, dove.y / 120.0)).g - 0.35;
		if (w < 0.03) continue;
		vec4 c = i == 5 ? textureGrad(strati_antichi, vec3(uv_r, 5.0), rx, ry) : textureGrad(strati_antichi, vec3(uv, float(i)), gx, gy);
		w *= 0.35 + c.a;
		if (w > vince) { vince = w; meglio = c; chi = i; }
	}
	vec3 col = meglio.rgb * (chi == 6 && dove.y > 40.0 ? vec3(0.46, 0.43, 0.40) : vec3(1.0));
	// toni che cambiano a chiazze larghe decine di metri, a scalini coi bordi a pixel: rompono il riquadro che si ripete
	vec3 v1 = texture(variazione, lp / 97.0).rgb, v2 = texture(variazione, lp / 31.0).rgb;
	float macchia = floor((v1.r * 0.6 + v2.g * 0.4) * 9.0 + (caso(id) - 0.5) * 0.9) / 9.0;
	col *= 0.62 + 0.82 * macchia;
	if (chi != 5 && chi != 7) col = mix(col, col * vec3(1.12, 0.94, 0.72), step(0.56, v2.b + (caso(id + 3.0) - 0.5) * 0.10) * 0.8);      // l'erba bruciata, la terra più rossa
	// i canaloni sulle pareti
	if (parete) col *= 0.66 + 0.62 * floor(texture(variazione, vec2((dx_ ? lp.y : lp.x) / 41.0, dove.y / 260.0)).g * 7.0) / 7.0;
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

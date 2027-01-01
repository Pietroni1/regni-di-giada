shader_type spatial;
// Le rupi, i massi, le isole sospese e le rovine scolpite (rupi.glb) nello stile antico: prende il posto di rupe.gdshader (Antico.RIFATTI) coi suoi stessi parametri. È la pietra dei monti
// (roccia_antica.gdshaderinc), letta dal lato verso cui guarda la faccia, e sui ripiani l'erba del posto. Nei colori dei vertici: R = luce nelle pieghe, G = 0 dove il materiale è un altro, B = spigoli.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/traspare.gdshaderinc"
#include "res://shader/roccia_antica.gdshaderinc"

uniform sampler2D variazione : filter_linear_mipmap, repeat_enable;
uniform vec2 centro = vec2(0.0);
uniform vec3 tinta = vec3(1.0);
uniform float grigio = 0.0;
uniform float piatto = 0.0;         // muratura: quanto si calma il disegno della roccia (le pietre sono già scolpite)
uniform vec3 altro = vec3(1.0);     // il secondo materiale: quanto se ne cambia il colore
uniform float verde = 0.0;          // quanto si copre d'erba e di muschio sui ripiani …
uniform float strato_verde = 0.0;   // … e con quale strato del terreno
uniform float passo = 11.0;         // sotto i cinque metri è un masso: la stessa pietra dei versanti, rimpicciolita quattro volte (quella da parete, su una cosa alta un metro, erano quadrettoni)
global uniform float bagnato;
const float AL_METRO = 25.6;        // i pixel della pietra, come a terra; il doppio sui massi
const float TONI = 14.0;

varying vec3 pm;
varying vec3 nm;

float caso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	if (mi_copre(pm, CAMERA_POSITION_WORLD)) discard;
	vec3 n = normalize(nm), p = vec3(pm.x - centro.x, -pm.y, pm.z - centro.y), an = abs(n);
	float dist = length(VERTEX);
	// da che lato la si guarda
	bool piano = n.y > 0.72 || n.y < -0.80, di_lato = an.x > an.z;
	vec2 m = piano ? p.xz : (di_lato ? p.zy : p.xy + 1.85);
	vec3 px = dFdx(p), py = dFdy(p);
	vec2 gx = piano ? px.xz : (di_lato ? px.zy : px.xy), gy = piano ? py.xz : (di_lato ? py.zy : py.xy);
	// tutto si legge al centro del pixel della pietra, luce compresa (come nel terreno)
	bool masso = passo < 5.0;
	float fitti = masso ? AL_METRO * 2.0 : AL_METRO;
	vec2 t = m * fitti, id = floor(t), manca = (id + 0.5 - t) / fitti, s = vec2(0.0);
	float det = gx.x * gy.y - gx.y * gy.x;
	if (abs(det) > 1e-12) {
		s = vec2(gy.y * manca.x - gy.x * manca.y, gx.x * manca.y - gx.y * manca.x) / det;
		s *= min(1.0, 0.07 / max(length(dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y), 1e-4));
	}
	LIGHT_VERTEX = VERTEX + dFdx(VERTEX) * s.x + dFdy(VERTEX) * s.y;
	vec3 dove = pm + dFdx(pm) * s.x + dFdy(pm) * s.y;
	vec4 v = clamp(COLOR + dFdx(COLOR) * s.x + dFdy(COLOR) * s.y, 0.0, 1.0);
	n = normalize(n + dFdx(n) * s.x + dFdy(n) * s.y);

	float lungi = smoothstep(32.0, 88.0, dist);
	float quale = texture(variazione, m / vec2(61.0, 47.0)).r - 0.055;
	vec4 r = masso ? ra_versante((m + manca) * 4.0 + 7.0, gx * 4.0, gy * 4.0, quale) * vec4(vec3(0.64), 1.0) : ra_roccia(m + manca, gx, gy, quale, lungi);
	vec3 col = mix(r.rgb, vec3(0.070, 0.058, 0.044) * (0.72 + 0.28 * ra_luce(r.rgb) / RA_MEDIA[int(rupe_strato)]), piatto);
	// colature: larghe un paio di metri, alte dieci volte tanto
	float cola = texture(variazione, vec2((di_lato ? p.z : p.x) / 29.0, p.y / 230.0)).g, chiazze = texture(variazione, vec2(p.x + p.z, p.y * 1.4) / 61.0).r;
	col *= (0.58 + 0.80 * cola) * (0.74 + 0.52 * chiazze);
	col *= mix(altro, vec3(1.0), step(0.5, v.g));
	// lo scavo e gli spigoli consumati
	col *= mix(0.20, 1.16, smoothstep(0.05, 0.95, v.r));
	col = mix(col, col * 1.55 + 0.008, clamp(v.b, 0.0, 1.0) * (masso ? 0.30 : 0.55));
	// l'erba e il muschio: sui ripiani, a barba giù dagli orli, mai sotto
	if (verde > 0.0) {
		float su = n.y * 0.92 + (chiazze - 0.5) * 0.62 + (r.a - 0.5) * 0.18 + (caso(id) - 0.5) * 0.05;
		float limite = mix(1.15, 0.60, verde);
		if (v.g > 0.5 && su > limite) {
			vec2 e = p.xz / 5.0;
			col = textureGrad(strati_antichi, vec3(e, strato_verde), dFdx(e), dFdy(e)).rgb * mix(0.42, 1.0, v.r) * (0.70 + 0.55 * chiazze);
		} else if (su > limite - 0.07) col *= 0.52;          // la sua ombra
	}
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), grigio) * mix(vec3(1.0), tinta, 0.6);
	ALBEDO = col * (1.0 - 0.25 * bagnato);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	// come il terreno: chi è di taglio ne prende comunque un po', e la luce si ferma su pochi toni
	float a = dot(NORMAL, LIGHT);
	float l = a > 0.0 ? (LIGHT_IS_DIRECTIONAL ? 0.25 + 0.75 * a : 0.42 + 0.58 * a) * ATTENUATION : 0.0;
	float k = LIGHT_IS_DIRECTIONAL ? TONI : TONI * clamp(max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) / PI, 1.0, 6.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * k + 0.5) / k;
}

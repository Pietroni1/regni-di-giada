shader_type spatial;
// Roccia spezzata (rocce_rotte.gd): le lastre che escono dal suolo, i massi che volano, le schegge. La pietra dipinta di tutti gli altri (pelli_antiche) in metri veri, terra attaccata al piede, spigoli appena
// rotti; nelle tecniche che la accendono le crepe sono spaccature a spigoli con la brace in fondo (`acceso`, uno per pezzo). Prima il disegno era rumore sfumato e le crepe strisce rosse al neon.
render_mode diffuse_lambert, specular_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"
uniform vec3 vene : source_color = vec3(0.0);
uniform float spigoli = 1.0;                      // 0: la forma non ha i colori dei vertici
instance uniform float acceso = 1.0;
instance uniform float seme = 0.0;
global uniform float notte;
varying vec3 po;          // in metri
varying vec3 no;
varying flat float grande;          // 1 le lastre alte un uomo, di più i massi grossi come case: le loro spaccature sono più larghe e più lontane, non più fitte

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	po = VERTEX * sc + vec3(seme * 13.7, seme * 5.1, seme * 9.3);
	no = NORMAL / max(sc, vec3(0.001));
	grande = clamp(min(sc.x, min(sc.y, sc.z)) * 0.55, 1.0, 3.2);
}

// Le spaccature: quanto si è lontani dal confine fra due pezzi, in metri circa; `chi`, un numero per ogni spaccatura.
float spacca(vec2 p, out float chi) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0, n1 = 0.0, n2 = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = vec2(float(x), float(y)), q = i + c;
		float h = pn_hh(q), d = length(c + vec2(h, pn_hh(q + 17.0)) * 0.9 + 0.05 - f);
		if (d < d1) { d2 = d1; n2 = n1; d1 = d; n1 = h; } else if (d < d2) { d2 = d; n2 = h; }
	}
	chi = fract((n1 + n2) * 7.31);
	return d2 - d1;
}

void fragment() {
	vec3 a = abs(no);
	int faccia = a.x > a.y && a.x > a.z ? 0 : (a.y > a.z ? 1 : 2);
	vec3 px = dFdx(po), py = dFdy(po);
	vec2 m = faccia == 0 ? po.zy : (faccia == 1 ? po.xz : po.xy), mx = faccia == 0 ? px.zy : (faccia == 1 ? px.xz : px.xy), my = faccia == 0 ? py.zy : (faccia == 1 ? py.xz : py.xy);
	vec2 q = m / LATO * 1.5;
	vec4 k = textureGrad(scolpite, vec3(q, float(PIETRA)), mx / LATO * 0.75, my / LATO * 0.75);
	float mosso = pn_rr(m * 9.0);
	float t = 0.42 + (k.r - 0.40) * 1.15 + (k.a - 0.5) * 0.25;
	vec3 base = mix(vec3(0.098, 0.080, 0.064), vec3(0.074, 0.058, 0.040), smoothstep(0.3, 0.7, k.g));
	t += 0.26 * smoothstep(0.84, 1.0, COLOR.r + (mosso - 0.5) * 0.40) * spigoli;
	float terra = smoothstep(0.40, 0.06, COLOR.g + (mosso - 0.5) * 0.30) * spigoli;
	base = mix(base, vec3(0.060, 0.036, 0.021), terra * 0.85);
	t -= 0.10 * terra;
	// le spaccature, che si vedono anche spente
	float chi, passo = max(0.7 * (abs(mx.x) + abs(my.x) + abs(mx.y) + abs(my.y)), 0.0005);
	float d = spacca((vec2(m.x * 1.9, m.y * 1.25) + (vec2(mosso, pn_rr(m * 9.0 + 31.0)) - 0.5) * 0.30) / grande, chi) * 0.55 * grande;
	float conta = step(0.38, chi), largo = (0.012 + 0.050 * pn_rr(m * 3.1 / grande + 5.0)) * conta * (0.35 + 0.65 * grande);          // non tutte sono aperte, e dove sono aperte lo sono più o meno
	float crepa = smoothstep(largo + passo, largo * 0.4, d) * conta;
	t = mix(t, 0.05, crepa * 0.85);
	ALBEDO = rampa(base, clamp(t, 0.0, 1.0));
	EMISSION = ALBEDO * mix(0.06, 0.20, notte);
	float vivo = step(0.001, max(vene.r, max(vene.g, vene.b)));
	if (vivo > 0.5) {
		// arde al piede, dov'è appena uscita dal fuoco, e verso la cima è già spenta
		float caldo = (1.0 - smoothstep(0.15, 0.95, COLOR.g + (k.a - 0.5) * 0.5) * spigoli) * acceso;
		float fondo = smoothstep(largo * 1.05 + passo * 0.5, 0.0, d) * conta;
		float ardore = fondo * (0.45 + 0.75 * pn_rr(m * 14.0 + vec2(0.0, -TIME * 0.6))) * caldo;
		float lecca = smoothstep(0.16, 0.0, d) * conta * caldo * 0.16;          // la pietra accanto, che ne prende la luce
		EMISSION += pn_brace(vene, clamp(ardore, 0.0, 1.0)) * smoothstep(0.10, 0.24, ardore) * 1.25 + pn_brace(vene, 0.68) * lecca * (0.3 + k.r);
	}
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

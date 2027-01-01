shader_type spatial;
// L'acqua ferma in una conca grande quanto un tavolo (la campana a testa in giù del santuario del Lago, santuario_lago.gd): uno specchio scuro, col cielo di adesso (glielo passa lago.gd, Tenebra.copia_cielo).
// Di notte ci sta dentro la luna, dovunque sia quella vera. Ogni tanto ci cade una goccia, e i cerchi vanno dal mezzo all'orlo.
render_mode cull_back, diffuse_lambert, specular_disabled;
#define NUBI_ANTICHE

#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform float conca_raggio = 1.0;
global uniform float notte;

varying vec3 pm;
varying vec3 dal_mezzo;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dal_mezzo = pm - MODEL_MATRIX[3].xyz;
}

void fragment() {
	if (mi_copre_grande(pm, CAMERA_POSITION_WORLD, 9.0)) discard;          // come la conca: sennò, aperto il bronzo, l'acqua restava sospesa a mezz'aria
	vec2 t = pm.xz * 48.0, s = al_centro((floor(t) + 0.5 - t) / 48.0, dFdx(pm.xz), dFdy(pm.xz));
	vec3 q = dal_mezzo + dFdx(dal_mezzo) * s.x + dFdy(dal_mezzo) * s.y;
	float tt = floor(TIME * 10.0) / 10.0, l = length(q.xz), r = l / conca_raggio;
	float passa = fract(tt / 6.0) * 2.4, o = sin((l - passa) * 26.0) * smoothstep(0.30, 0.0, abs(l - passa)) * smoothstep(2.0, 0.2, passa);
	vec2 fuori = q.xz / max(l, 0.01);
	vec3 n = normalize(vec3(fuori.x * 0.20 * o + 0.022 * sin(q.z * 7.0 + tt), 1.0, fuori.y * 0.20 * o + 0.022 * cos(q.x * 6.0 - tt * 0.8)));
	vec3 v = normalize(CAMERA_POSITION_WORLD - pm), d = reflect(-v, n);
	d = normalize(vec3(d.x, max(d.y, 0.05), d.z));
	float f = 0.20 + 0.72 * pow(1.0 - clamp(v.y, 0.0, 1.0), 1.8);
	vec3 col = vec3(0.010, 0.012, 0.010) + cielo(d) * f;
	// la luna, appena sotto il pelo: osso, coi mari, e l'orlo che trema coi cerchi
	vec2 m = (q.xz + n.xz * 0.9) / (conca_raggio * 0.66);
	float lm = length(m), mari = smoothstep(0.44, 0.60, 0.64 * rum(m * 2.1 + 3.0) + 0.36 * rum(m * 5.7 + 9.0)), pelle = textureLod(scolpite, vec3(m * 0.55, float(PIETRA)), 1.0).r;
	vec3 luna = mix(vec3(0.66, 0.60, 0.455), vec3(0.27, 0.240, 0.180), mari) * (0.62 + 0.80 * pelle) * mix(1.0, 0.62, smoothstep(0.55, 1.0, lm));
	col = mix(col, luna * 0.95, notte * (1.0 - smoothstep(0.96, 1.0, lm)) * 0.92);
	col *= 1.0 - 0.70 * smoothstep(0.86, 1.0, r);                     // sotto il labbro è buio
	ALBEDO = vec3(0.012, 0.013, 0.010);
	ROUGHNESS = 1.0;
	EMISSION = col;
}

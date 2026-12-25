shader_type spatial;
// Un volto vero (la testa dei personaggi, quella di chi gioca) imbiancato e dipinto come a teatro, alto tre metri. `trucco` 1: le righe rosse del demone (Omote) · 2: la dama di corte, coi denti neri, le
// ciglia rifatte in cima alla fronte e l'inchiostro che le cola dagli occhi (Nanashi). Dalle crepe esce la brace.
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform sampler2D dipinto : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rilievo_t : hint_normal, filter_linear_mipmap;
uniform vec3 smalto : source_color = vec3(0.62, 0.57, 0.49);
uniform vec3 labbra : source_color = vec3(0.30, 0.012, 0.012);
uniform vec3 ombra : source_color = vec3(0.33, 0.012, 0.012);
uniform vec3 acceso : source_color = vec3(1.0, 0.42, 0.10);
uniform float crepe = 1.0;
uniform int trucco = 1;
uniform float misura = 13.0;
uniform float asse = 0.186;
uniform float occhi_u = 0.049;
uniform float occhi_v = 0.179;
varying vec3 suo;
varying vec3 nsuo;
varying vec3 mondo;
void vertex() {
	suo = VERTEX * misura;
	nsuo = NORMAL;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float q = apparso(mondo);
	if (q < 0.0) discard;
	vec3 sq = a_quadri(suo);
	vec2 uv = a_quadri_uv(UV, vec2(quadro / misura * 0.62));
	vec3 t = textureGrad(dipinto, uv, vec2(quadro / misura * 0.62, 0.0), vec2(0.0, quadro / misura * 0.62)).rgb;
	float l = dot(t, vec3(0.30, 0.59, 0.11)), media = fbm3(sq * 1.1), gr = h31(sq * 5.1);
	vec3 c = smalto * mix(0.42, 1.10, smoothstep(0.04, 0.40, l)) * (0.80 + 0.32 * media) * (0.93 + 0.12 * gr);
	vec2 v = vec2(abs(uv.x - asse), uv.y - occhi_v), e = vec2(occhi_u, 0.0);
	float cavo = smoothstep(0.040, 0.012, length((v - e) * vec2(1.0, 1.5)));
	c = mix(c, vec3(0.020, 0.010, 0.012), cavo * 0.88);
	float bocca = smoothstep(0.044, 0.036, length(vec2(v.x, v.y - 0.074) * vec2(1.7, 3.4)));
	if (trucco == 1) {
		// tratti larghi, grossi in partenza e che muoiono verso l'esterno
		float d = tratto(v, vec2(0.016, -0.016), vec2(0.050, -0.040), vec2(0.088, -0.070), 0.0085, 0.0022);
		d = min(d, tratto(v, vec2(0.026, 0.024), vec2(0.066, 0.026), vec2(0.100, -0.004), 0.0075, 0.0018));
		d = min(d, tratto(v, vec2(0.020, 0.044), vec2(0.052, 0.066), vec2(0.066, 0.108), 0.0070, 0.0015));
		d = min(d, tratto(v, vec2(0.004, -0.045), vec2(0.018, -0.070), vec2(0.040, -0.096), 0.0060, 0.0015));
		d = min(d, tratto(v, vec2(0.012, 0.104), vec2(0.026, 0.112), vec2(0.036, 0.100), 0.0050, 0.0012));
		c = mix(c, ombra * (0.75 + 0.5 * media), smoothstep(0.0022, -0.0012, d) * 0.96);
	} else {
		c = mix(c, vec3(0.03, 0.03, 0.03), smoothstep(0.020, 0.010, length((v - vec2(0.040, -0.074)) * vec2(0.75, 1.6))) * 0.85);
		float x = v.x - occhi_u + 0.005 * sin(uv.y * 90.0 + step(asse, uv.x) * 2.0), giu = v.y;
		for (int k = -1; k <= 1; k++) {
			float lungo = 0.075 + 0.040 * h21(vec2(float(k), step(asse, uv.x)));
			c = mix(c, vec3(0.008, 0.010, 0.009), smoothstep(0.0036, 0.0022, abs(x - 0.010 * float(k)) + 0.012 * max(giu - lungo * 0.6, 0.0)) * step(0.002, giu) * step(giu, lungo));
		}
	}
	c = mix(c, labbra, bocca);
	// i capelli tirati indietro: dalle tempie alla nuca
	vec3 pc = sq / misura;
	float nuca = step(0.0, max(pc.y - 0.205 + 0.35 * abs(pc.x) - 0.2 * pc.z, 0.024 + 0.10 * (pc.y - 0.12) - pc.z)) * step(0.030, pc.y) * (1.0 - step(0.076, abs(pc.x)) * step(0.055, pc.y) * step(pc.y, 0.130));
	c = mix(c, vec3(0.020, 0.018, 0.018) * (0.5 + rum(vec2(atan(pc.x, pc.y - 0.1) * 60.0, 1.0))), nuca);
	vec2 ce = celle(piano(sq, nsuo) * 0.62 + media * 1.1 + 3.0);
	float vera = smoothstep(0.52, 0.60, rum3(sq * 0.46 + 23.0)) * crepe * (1.0 - nuca), largo = 0.022 + quadro * 0.16;
	c = mix(c, vec3(0.03, 0.018, 0.014), smoothstep(largo, largo * 0.5, ce.x) * vera);
	NORMAL_MAP = texture(rilievo_t, UV).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	float orlo = a_scatti(pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0), 4.0);
	ALBEDO = pochi_toni(c, sq);
	ROUGHNESS = 1.0;
	EMISSION = acceso * smoothstep(largo * 0.6, 0.0, ce.x) * vera * (1.3 + 0.8 * sin(TIME * 1.1 + suo.y)) + ALBEDO * 0.04 + acceso * orlo * 0.07 + orlo_acceso(q);
}
void light() {
	float a = dot(NORMAL, LIGHT), l = a > 0.0 ? (0.25 + 0.75 * a) * ATTENUATION : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * floor(l * 14.0 + 0.5) / 14.0;
}

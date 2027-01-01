// La roccia dipinta dello stile antico (tools/antico/roccia.py), una sola per i monti, le rupi e i massi: da vicino la pietra da toccare (`strati_antichi`, strato 5: cinque metri a riquadro, quaranta
// millimetri a pixel), da lontano quella dei versanti (`rupe`: quaranta metri, otto centimetri a pixel), che da vicino resta come chiari e scuri larghi. Si passa dall'una all'altra sfumando: a pixel sparsi era un retino.
uniform sampler2DArray strati_antichi : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray rupe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rupe_strato = 0.0;          // 0 spaccata, 1 col muschio, 2 a strati
const float RA_MEDIA[3] = { 0.052, 0.025, 0.0475 };          // la luce media di ognuna (roccia.py)

float ra_luce(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }

// i versanti: due posture dello stesso riquadro, e dove si incontrano vince la più chiara (il taglio cade sugli spigoli della pietra, e il riquadro non si riconosce più)
vec4 ra_versante(vec2 m, vec2 dx, vec2 dy, float quale) {
	vec2 u = m / 40.0, du = dx / 40.0, dv = dy / 40.0;
	vec4 a = textureGrad(rupe, vec3(u, rupe_strato), du, dv);
	vec2 gira = vec2(-0.83, 0.83);
	vec4 b = textureGrad(rupe, vec3(u * gira + vec2(0.37, 0.21), rupe_strato), du * gira, dv * gira);
	return quale + (ra_luce(b.rgb) - ra_luce(a.rgb)) * 3.0 > 0.5 ? b : a;
}

// `m` = metri lungo la parete e in giù; `lungi` = 0 da vicino, 1 da lontano. Torna il colore, e nell'alfa dove la roccia fa da mensola (terra, erba, neve)
vec4 ra_roccia(vec2 m, vec2 dx, vec2 dy, float quale, float lungi) {
	vec4 v = ra_versante(m, dx, dy, quale);
	if (lungi > 0.99) return v;
	vec3 t = textureGrad(strati_antichi, vec3(m / 5.0, 5.0), dx / 5.0, dy / 5.0).rgb;
	t *= clamp(0.45 + 0.55 * ra_luce(v.rgb) / RA_MEDIA[int(rupe_strato)], 0.55, 1.45);
	return vec4(mix(t, v.rgb, lungi), v.a);
}

// costole e canaloni larghi decine di metri, uguali da qualunque lato li si guardi: quanto sporge lì la montagna (0-1)
float ra_costole(sampler2D rumore, vec3 p) {
	float a = textureLod(rumore, vec2((p.x + 0.55 * p.z) / 210.0, p.y / 560.0 + 0.3), 0.0).b, b = textureLod(rumore, vec2((p.z - 0.55 * p.x) / 190.0 + 0.5, p.y / 610.0), 0.0).b;
	return 1.0 - 0.5 * (abs(a - 0.5) + abs(b - 0.5)) * 5.0;
}

// la normale del versante coi suoi canaloni, e in `cavo` quanto si è in fondo
vec3 ra_piega(sampler2D rumore, vec3 p, vec3 n, float alte, out float sporge) {
	const float D = 2.5;
	float h = ra_costole(rumore, p);
	vec3 g = vec3(ra_costole(rumore, p + vec3(D, 0.0, 0.0)) - h, ra_costole(rumore, p + vec3(0.0, D, 0.0)) - h, ra_costole(rumore, p + vec3(0.0, 0.0, D)) - h) * alte / D;
	sporge = h;
	return normalize(n - (g - n * dot(g, n)));
}

shader_type spatial;
// Bestie dei mostri (mostri.glb): vedi bestia.gdshaderinc.
render_mode diffuse_burley;

#include "res://shader/bestia.gdshaderinc"

uniform float bordo = 0.25;        // luce di contorno dipinta (stile illustrato)
uniform vec3 bordo_col : source_color = vec3(1.0, 0.92, 0.8);
uniform float luna = 0.0;          // di notte la luna orla d'azzurro le punte del pelo (manti scuri scolpiti: contro luce sarebbero una macchia nera)

void fragment() {
	vec3 alb, emi;
	float rough, metal, alto;
	mantello(UV, UV2, alb, emi, rough, metal, alto);
	if (scolpita > 0.5) NORMAL = rilievo(NORMAL, VERTEX, alto, 0.0045 * pennello * (1.0 - 0.75 * giada));
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = alb;
	EMISSION = emi + bordo_col * alb * fr * (bordo + 0.45 * giada);          // la giada ai bordi è traslucida
	if (luna > 0.0 && scolpita > 0.5) {
		float cielo = smoothstep(-0.45, 0.80, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);          // viene dall'alto: il dorso più dei fianchi, la pancia niente
		EMISSION += vec3(0.10, 0.17, 0.40) * luna * notte * cielo * smoothstep(0.55, 1.0, ciocca.w + (alto - 0.5) * 0.3) * (0.30 + 0.70 * sqrt(fr));
	}
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = mix(0.2, 0.45, giada);
}

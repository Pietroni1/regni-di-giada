shader_type spatial;
// Le quattro zampe da drago attorno a chi si è scelto (segno_bersaglio.gd): ferro laccato nero, rovente in punta. Dove stanno lo dicono i parametri.
render_mode shadows_disabled, cull_disabled;

#include "res://shader/comune.gdshaderinc"

instance uniform vec4 stato = vec4(0.0, 1.5, 1.0, 1.0);          // giro, raggio, misura, luce
instance uniform vec4 quote = vec4(0.0);          // quanto è alto il suolo sotto ogni zampa
instance uniform vec4 colore : source_color = vec4(1.0, 0.27, 0.05, 1.0);

varying vec3 v_p;
varying vec3 v_dove;

void vertex() {
	int z = int(UV.x + 0.5);
	float a = stato.x + float(z) * TAU * 0.25;
	float s = sin(a), c = cos(a);
	vec3 p = VERTEX * stato.z;
	float r = stato.y + p.z;
	v_p = VERTEX + float(z) * 3.7;
	VERTEX = vec3(s * r + c * p.x, p.y + quote[z], c * r - s * p.x);
	NORMAL = vec3(s * NORMAL.z + c * NORMAL.x, NORMAL.y, c * NORMAL.z - s * NORMAL.x);
}

void fragment() {
	float grana = rum3(v_p * 26.0), macchia = fbm3(v_p * 6.0);
	float dorso = COLOR.r, taglio = COLOR.b, terra = COLOR.g, su = UV.y;
	// lacca nera consumata sugli spigoli, sotto c'è il ferro
	vec3 lacca = mix(vec3(0.018, 0.014, 0.016), vec3(0.060, 0.030, 0.028), macchia);
	float consumo = smoothstep(0.62, 0.95, taglio + (grana - 0.5) * 0.5) * 0.8;
	vec3 ferro = vec3(0.34, 0.33, 0.34) * (0.7 + 0.5 * grana);
	vec3 col = mix(lacca, ferro, consumo);
	col = mix(col, vec3(0.115, 0.092, 0.070) * (0.5 + 0.9 * grana), terra);
	ALBEDO = col;
	METALLIC = mix(mix(0.1, 0.9, consumo), 0.0, terra);
	ROUGHNESS = mix(mix(0.24, 0.42, macchia), 0.95, terra);
	SPECULAR = 0.55;
	// il ferro è rovente dalla punta in giù: si raffredda verso terra a chiazze, e una vena resta accesa lungo il dorso e il taglio. Così si legge anche di giorno, e di schiena
	float respiro = 0.82 + 0.18 * sin(TIME * 3.1 - su * 7.0 + v_p.x * 2.0);
	float rovente = smoothstep(0.34, 0.92, su + (macchia - 0.5) * 0.55 + (grana - 0.5) * 0.12);
	float vena = max(smoothstep(0.52, 0.82, dorso), smoothstep(0.62, 0.88, taglio) * 0.8) * smoothstep(0.02, 0.16, su) * (0.35 + 0.65 * smoothstep(0.35, 0.6, macchia));
	float caldo = max(rovente, vena * 0.72) * (1.0 - terra);
	ALBEDO *= 1.0 - 0.7 * caldo;
	METALLIC *= 1.0 - caldo;
	vec3 fuoco = mix(colore.rgb * colore.rgb * 0.5, colore.rgb, smoothstep(0.05, 0.55, caldo));
	fuoco = mix(fuoco, mix(colore.rgb, vec3(1.0, 0.70, 0.28), 0.55), smoothstep(0.62, 1.0, caldo * respiro));
	float sotto = terra * smoothstep(0.2, -0.6, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * 0.6;
	EMISSION = (fuoco * smoothstep(0.02, 0.5, caldo) * respiro * 1.9 + colore.rgb * sotto) * stato.w;
}

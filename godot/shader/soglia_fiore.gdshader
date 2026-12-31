shader_type spatial;
// Fiori di ciliegio a cinque petali del ramo in primo piano: chiari in punta, rosa verso il cuore, stami d'oro.
// In controluce la luna li attraversa. COLOR.r = dal cuore (0) alla punta (1), COLOR.g = 1 sugli stami.
render_mode cull_disabled, fog_disabled, diffuse_lambert_wrap;
varying flat float caso;
varying float cuore;
varying float stame;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	caso = fract(sin(dot(floor(o * 19.0), vec3(12.99, 78.23, 37.7))) * 4375.85);
	cuore = COLOR.r;
	stame = COLOR.g;
	// il ramo dondola appena, di più in fondo ai fili che pendono (la mesh è larga 1, il fiore un decimo)
	float t = TIME;
	vec3 spinta = vec3(sin(t * 1.1 + o.x * 0.9 + o.z), sin(t * 1.7 + o.x * 1.3) * 0.6, cos(t * 0.9 + o.z * 1.1)) * 0.012 * (1.0 + max(4.8 - o.y, 0.0) * 1.2);
	VERTEX = (inverse(MODEL_MATRIX) * vec4((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + spinta, 1.0)).xyz;
}

void fragment() {
	vec3 c = mix(vec3(0.86, 0.26, 0.42), vec3(1.0, 0.80, 0.86), smoothstep(0.10, 0.75, cuore + (caso - 0.5) * 0.25));
	c = mix(c, vec3(1.0, 0.93, 0.95), smoothstep(0.75, 1.0, cuore) * 0.6);
	c = mix(c, vec3(0.98, 0.78, 0.36), stame);
	ALBEDO = c * vec3(0.74, 0.62, 0.68) * (0.80 + 0.20 * caso);
	ROUGHNESS = 0.75;
	SPECULAR = 0.15;
	BACKLIGHT = c * vec3(0.62, 0.42, 0.50);
	EMISSION = c * vec3(0.030, 0.022, 0.032);
}

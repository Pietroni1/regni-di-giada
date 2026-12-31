shader_type canvas_item;
// Il buio della conta di Tegata (incursione_tegata.gd): spento tutto, tranne un poco di chiaro attorno a chi gioca. Quando si volta, restano i suoi occhi.
uniform float quanto = 0.0;                    // 0…1
uniform vec2 schermo = vec2(1280.0, 720.0);
uniform vec2 io = vec2(640.0, 400.0);          // dove sta chi gioca, in punti
uniform float chiaro = 210.0;                  // quanto è larga la sua luce
uniform vec4 occhi = vec4(-1000.0);            // i due occhi (x, y, x, y)
uniform float guarda = 0.0;                    // 0…1: si è voltato

float caso(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void fragment() {
	vec2 p = floor(UV * schermo / 4.0) * 4.0 + 2.0;          // a quadretti, come tutto
	float g = caso(p), d = length((p - io) * vec2(1.0, 1.25)) / chiaro;
	float luce = (1.0 - smoothstep(0.35, 1.0, d + (g - 0.5) * 0.12)) * mix(0.72, 0.30, guarda);
	float da = min(length(p - occhi.xy), length(p - occhi.zw));
	float k = schermo.y / 720.0, vede = guarda * (1.0 - smoothstep(34.0 * k, 190.0 * k, da + (g - 0.5) * 16.0 * k));
	float a = quanto * 0.965 * (1.0 - max(luce, vede));
	vec3 c = mix(vec3(0.004, 0.002, 0.003), vec3(0.10, 0.004, 0.002), guarda * (0.35 + 0.25 * g) * smoothstep(0.25, 0.75, length(UV - 0.5)));
	a = floor(a * 18.0 + g) / 18.0;
	// gli occhi: due braci, e l'alone che trema
	float occhio = 1.0 - smoothstep(3.0 * k, 7.0 * k, da), alone = exp(-da / (26.0 * k)) * (0.75 + 0.25 * sin(TIME * 31.0));
	c = mix(c, vec3(1.0, 0.16, 0.04), clamp((occhio + alone * 0.9) * guarda, 0.0, 1.0));
	c = mix(c, vec3(1.0, 0.86, 0.62), (1.0 - smoothstep(0.0, 3.5 * k, da)) * guarda);
	COLOR = vec4(c, max(a, clamp(occhio + alone * 0.55, 0.0, 1.0) * guarda));
}

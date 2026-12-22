shader_type spatial;
// Lo specchio del Lago del Cielo Capovolto: acqua bassa e ferma che riflette il cielo (i colori li passa lago.gd
// dall'aria del mondo), con le stelle di notte; guardando in giù si vede il fondo, a riva sfuma e fa un filo di schiuma.
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 alto : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 basso : source_color = vec3(1.0, 0.85, 0.76);
uniform vec3 fondo : source_color = vec3(0.04, 0.34, 0.46);
uniform float stelle = 0.0;
uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;
global uniform float notte;

varying vec3 pm;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float onda(vec2 p, float t) { return sin(p.x * 0.7 + t * 0.6) * 0.5 + sin(p.y * 1.1 - t * 0.5) * 0.3 + sin((p.x + p.y) * 1.9 + t * 0.9) * 0.2; }

void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float e = 0.2;
	float h = onda(pm.xz, TIME), hx = onda(pm.xz + vec2(e, 0.0), TIME), hz = onda(pm.xz + vec2(0.0, e), TIME);
	float h2 = onda(pm.zx * 2.7 + 11.0, TIME * 1.3), h2x = onda((pm.zx + vec2(0.0, e)) * 2.7 + 11.0, TIME * 1.3), h2z = onda((pm.zx + vec2(e, 0.0)) * 2.7 + 11.0, TIME * 1.3);
	vec3 n = normalize(vec3((h - hx) * 0.12 + (h2 - h2x) * 0.05, 1.0, (h - hz) * 0.12 + (h2 - h2z) * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - pm);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	f = clamp(0.06 + 0.94 * f, 0.0, 1.0);
	vec3 r = reflect(-v, n);
	vec3 cielo = mix(basso, alto, smoothstep(-0.02, 0.2, r.y)) * 0.92;
	// le stelle capovolte: puntini fissi nel riflesso, che tremolano appena
	vec2 su = r.xz / (abs(r.y) + 0.22) * 22.0;
	vec2 cella = floor(su);
	float c = h21(cella);
	vec2 dentro = fract(su) - 0.5 - (vec2(h21(cella + 3.1), h21(cella + 7.7)) - 0.5) * 0.6;
	float stella = step(0.93, c) * smoothstep(0.16, 0.0, length(dentro)) * (0.6 + 0.4 * sin(TIME * (1.0 + c * 3.0) + c * 40.0));
	cielo += vec3(0.85, 0.92, 1.0) * stella * stelle * notte * 2.2;
	// quanta acqua c'è fra il pelo e il fondo lungo lo sguardo
	float z = textureLod(profondita, SCREEN_UV, 0.0).r;
	vec4 dietro = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float spessore = max(0.0, -dietro.z / dietro.w + VERTEX.z);
	float riva = smoothstep(0.0, 0.22, spessore);
	float schiuma = (1.0 - smoothstep(0.02, 0.16, spessore)) * (0.5 + 0.5 * sin(pm.x * 3.0 + pm.z * 2.3 + TIME * 1.4));
	ALBEDO = mix(fondo, vec3(0.9, 0.96, 1.0), schiuma * 0.6) * (1.0 - f * 0.8);
	EMISSION = cielo * f * 0.85;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(0.6, 0.97, f) * riva + schiuma * 0.35, 0.0, 1.0);
}

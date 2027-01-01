shader_type spatial;
// Il fuoco dello stile antico: otto pose da 128 x 256 pixel (tools/antico/fiamme.py), dieci al secondo, un foglio che si gira verso chi guarda. Il colore dell'istanza è quello della fiamma (alfa a zero: quello del fuoco).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D pose : source_color, filter_nearest_mipmap, repeat_disable;
uniform float forza = 1.5;
uniform float cuore = 0.8;                      // quanto è chiaro il mezzo di una fiamma tinta
varying flat float seme;
varying flat vec4 tinta;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz, verso = CAMERA_POSITION_WORLD - p;
	vec3 z = normalize(vec3(verso.x, 0.0, verso.z)), x = cross(vec3(0.0, 1.0, 0.0), z);
	float s = length(MODEL_MATRIX[1].xyz);
	seme = fract(dot(p.xz, vec2(0.137, 0.291)));
	tinta = COLOR;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + x * VERTEX.x * s * 0.5 + vec3(0.0, (VERTEX.y + 0.5) * s, 0.0), 1.0);
	if (length(verso + vec3(0.0, -s * 0.5, 0.0)) < 1.1 + s * 0.8) POSITION = vec4(2.0, 2.0, 2.0, 1.0);          // una torcia a un passo dagli occhi riempiva lo schermo di mattoni arancioni
}

void fragment() {
	float k = mod(floor(TIME * 10.0 + seme * 8.0), 8.0);
	vec4 c = texture(pose, vec2((clamp(UV.x, 0.01, 0.99) + k) / 8.0, clamp(UV.y, 0.005, 0.995)));
	if (c.a < 0.5) discard;
	float l = max(c.r, max(c.g, c.b)) * 0.4 + c.g * 0.6;
	vec3 suo = mix(tinta.rgb * 1.2 * smoothstep(0.0, 0.5, l), mix(tinta.rgb, vec3(1.0), 0.30), smoothstep(0.55, 1.0, l) * cuore);
	ALBEDO = mix(c.rgb, suo, tinta.a) * forza;
}

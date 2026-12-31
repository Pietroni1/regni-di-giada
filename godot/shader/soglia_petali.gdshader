shader_type spatial;
// Petali nell'aria, senza particelle: ogni petalo è una copia della stessa mesh e la sua strada la calcola lo shader.
// modo 0: cadono piano dal ramo e attraversano la terrazza, in un volume che si ripete.
// modo 1: lo sbuffo di quando la figura cambia: salgono girando attorno a lei (`parte` da 0 a 1).
// INSTANCE_CUSTOM: tre numeri a caso e la taglia.
render_mode cull_disabled, fog_disabled, diffuse_lambert_wrap;
uniform float modo = 0.0;
uniform float parte = 0.0;
uniform vec3 scatola = vec3(16.0, 6.5, 15.0);        // volume in cui cadono (metri), centrato sul nodo
uniform vec3 colore : source_color = vec3(1.0, 0.66, 0.77);
uniform float luce = 0.10;
varying float cuore;
varying float caso;

mat3 attorno(vec3 a, float g) {
	float s = sin(g), c = cos(g), o = 1.0 - c;
	return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s),
			vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s),
			vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c));
}

void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	caso = k.x;
	cuore = COLOR.r;
	float t = TIME;
	vec3 asse = normalize(vec3(k.y - 0.5, k.z - 0.4, k.x - 0.5) + 0.001);
	vec3 pos;
	float viva = 1.0;
	mat3 giro;
	if (modo < 0.5) {
		vec3 v = vec3(-0.28 - 0.16 * k.y, -0.32 - 0.20 * k.x, 0.10 + 0.10 * k.z);
		vec3 q = fract(k.xyz + v * t / scatola);
		viva = smoothstep(0.0, 0.10, q.y) * smoothstep(1.0, 0.90, q.y) * smoothstep(0.0, 0.05, q.x) * smoothstep(1.0, 0.95, q.x);
		pos = (q - 0.5) * scatola;
		pos.x += sin(t * (0.7 + k.y) + k.z * 30.0) * 0.28;
		pos.z += cos(t * (0.6 + k.x) + k.y * 30.0) * 0.22;
		giro = attorno(asse, t * (1.1 + 1.9 * k.z) + k.x * 40.0);
	} else {
		float f = clamp(parte * 1.25 - k.x * 0.25, 0.0, 1.0);
		float e = 1.0 - pow(1.0 - f, 2.6);
		float ang = k.y * 6.2831853 + e * (3.2 + 2.6 * k.z);
		float r = mix(0.15, 0.75 + 1.15 * k.z, e);
		pos = vec3(sin(ang) * r, mix(-0.9, -0.5 + 2.9 * k.x, e) - f * f * 0.6, cos(ang) * r);
		viva = smoothstep(0.0, 0.10, f) * (1.0 - smoothstep(0.55, 1.0, f));
		giro = attorno(asse, e * 9.0 + k.x * 40.0);
	}
	viva *= smoothstep(0.7, 2.4, distance((MODEL_MATRIX * vec4(pos, 1.0)).xyz, CAMERA_POSITION_WORLD));          // addosso alla visuale un petalo sarebbe una macchia
	VERTEX = giro * (VERTEX * k.w * viva) + pos;
	NORMAL = giro * NORMAL;
}

void fragment() {
	vec3 c = mix(colore * mix(vec3(0.95), colore, 0.80), mix(colore, vec3(1.0), 0.28), smoothstep(0.05, 0.85, cuore));
	ALBEDO = c * (0.85 + 0.15 * caso);
	ROUGHNESS = 0.8;
	SPECULAR = 0.12;
	BACKLIGHT = c * 0.6;
	EMISSION = c * luce;
}

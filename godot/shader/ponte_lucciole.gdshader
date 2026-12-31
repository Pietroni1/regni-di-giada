shader_type spatial;
// Le lucciole della Passerella (luogo_ponte.gd). All'imbrunire arrivano dal bosco una alla volta e si infilano nei cestini di vimini appesi ai salici; lì dormono, e il respiro è uno solo per tutte. Quando qualcuno sale sul
// ponte escono in fila e gli fanno strada, ognuna col suo passo e il suo lampo; quando se ne va tornano a letto. La strada la fa tutta la scheda: il gioco dice solo quanto è notte, quanto sono sveglie e dove sta chi passa.
// Il posto dell'istanza è il suo posto nel letto. INSTANCE_CUSTOM: x quando si muove rispetto alle altre (0-1), y il suo numero, z quanto gira larga (metri), w a che altezza; w negativa: è il chiarore del cestino, sta fermo.
render_mode unshaded, blend_add, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;

uniform vec3 fa_strada_a = vec3(0.0);       // il petto di chi passa, un poco più avanti (nel mondo)
uniform float sveglie : hint_range(0.0, 1.0) = 0.0;
uniform float venute : hint_range(0.0, 1.0) = 0.0;
uniform float respiro = 1.0;
uniform vec3 coda : source_color = vec3(0.86, 1.0, 0.36);
uniform vec3 alone : source_color = vec3(0.36, 0.80, 0.14);
varying float viva;
varying float cestino;
varying float ali;

void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	vec3 letto = MODEL_MATRIX[3].xyz, c = letto;
	float g = 0.085, su = 0.0;
	cestino = step(k.w, -0.5);
	ali = 0.0;
	if (cestino > 0.5) {
		g = 0.62;
		viva = venute * (1.0 - smoothstep(0.1, 0.8, sveglie)) * respiro * 0.34;
	} else {
		float parte = smoothstep(k.x * 0.62, k.x * 0.62 + 0.38, sveglie), arriva = smoothstep(k.x * 0.70, k.x * 0.70 + 0.30, venute);
		float w = TIME * (0.55 + 0.75 * fract(k.y * 7.3)) * (fract(k.y * 3.7) > 0.5 ? 1.0 : -1.0) + k.y * 40.0;
		vec3 giro = fa_strada_a + vec3(cos(w) * k.z, k.w - 1.0 + 0.22 * sin(w * 1.9 + k.y * 9.0), sin(w) * k.z * 0.72);
		giro += vec3(sin(TIME * 1.7 + k.y * 60.0), 0.6 * sin(TIME * 2.3 + k.y * 31.0), cos(TIME * 1.9 + k.y * 47.0)) * 0.12;
		// da dove arrivano: dal bosco, basse sull'acqua
		vec3 bosco = letto + vec3(cos(k.y * 50.0) * 9.0, -0.4 + 2.2 * fract(k.y * 5.1), sin(k.y * 50.0) * 9.0);
		c = mix(mix(bosco, letto, arriva) + vec3(0.0, sin(arriva * PI) * 0.8, 0.0), giro, parte);
		c.y += sin(parte * PI) * (0.25 + 0.5 * fract(k.y * 11.0));
		float vola = max(parte, 1.0 - arriva);
		float lampo = smoothstep(0.20, 0.85, 0.5 + 0.5 * sin(TIME * (1.9 + 1.6 * fract(k.y * 2.9)) + k.y * 70.0));
		viva = smoothstep(0.0, 0.10, arriva) * mix(0.42 + 0.58 * respiro, 0.16 + 1.05 * lampo, vola);
		ali = vola * (0.5 + 0.5 * sin(TIME * 55.0 + k.y * 20.0));
		g = mix(0.055, 0.115, vola);
	}
	float d = distance(c, CAMERA_POSITION_WORLD);
	viva *= smoothstep(0.7, 2.2, d);                                       // troppo vicino alla visuale un granello diventerebbe una palla
	g *= 1.0 + 0.035 * d;                                                  // e da lontano deve restare un punto, non sparire
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * g, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * g, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), vec4(c, 1.0));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q), a = max(0.0, 1.0 - r);
	if (cestino > 0.5) {
		ALBEDO = alone * a * a * viva;
	} else {
		// la coda accesa, il chiarore, e due ali che si vedono solo a tratti
		float punta = smoothstep(0.34, 0.06, length(q * vec2(1.25, 0.9) + vec2(0.0, 0.10)));
		float ala = smoothstep(1.0, 0.4, length((vec2(abs(q.x), q.y) - vec2(0.34, 0.26)) * mat2(vec2(2.1, -1.6), vec2(2.4, 5.2))));
		ALBEDO = (alone * a * a * 0.85 + coda * punta * 1.7 + coda * ala * ali * 0.16) * viva;
	}
}

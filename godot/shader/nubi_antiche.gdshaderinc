// Le nubi del cielo antico, dipinte (i fogli li fa tools/effetti/nubi.py): due falde alte che scorrono e, in fondo all'orizzonte, i cumuli in piedi. Il foglio dice dove c'è nube e da che
// parte pende; la luce è quella vera del cielo in quel momento. (Calcolate a soglie, erano una carta geografica; a retino, puntini.) Lo include cielo.gdshaderinc, se c'è NUBI_ANTICHE.
uniform sampler2D nubi_falda : filter_nearest_mipmap, repeat_enable;
uniform sampler2D nubi_banco : filter_nearest, repeat_enable;
uniform float nubi_antiche = 1.0;          // quanto coprono

vec2 sul_piano(vec3 d) { return d.xz / (max(d.y, 0.0) + 0.13) * 150.0; }

// una falda alta: `quota` = quanto cielo copre, `toni` = da quanto è scura all'ombra a quanto è chiara in luce
vec3 una_falda(vec3 col, vec4 n, float quota, vec2 verso, vec3 tinta, vec3 lume, vec3 velo, float vicino, vec2 toni, float quanto) {
	float s = 1.0 - quota, colmo = smoothstep(s, s + 0.50, n.r);
	float luce = clamp(0.50 - dot((n.gb - 0.5) * 2.0, verso) * 0.62, 0.0, 1.0);
	float tono = max(mix(toni.x, toni.y, luce) * (1.0 - 0.42 * colmo) + (n.a - 0.5) * 0.20, 0.05);
	vec3 nube = tinta * tono + lume * (0.05 + 0.50 * vicino) * luce * (1.0 - 0.60 * colmo) + velo * (0.9 - 0.75 * colmo);
	nube += vec3(0.8, 0.86, 1.0) * lampo * (0.3 + 0.9 * luce);
	return mix(col, nube, smoothstep(s - 0.03, s + 0.07, n.r) * quanto);
}

// Le tende dell'aurora, dove la notte ne ha una sua (sopra il Borgo sulla neve): tre strisce che ondeggiano, l'orlo di sotto netto e i raggi che salgono e si spengono.
vec3 tende(vec3 q, float t) {
	vec2 g = normalize(q.xz + 1e-5);
	float el = asin(clamp(q.y, -1.0, 1.0));
	vec3 r = vec3(0.0);
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float o = fbm(g * (1.7 + 0.6 * f) + vec2(t * 0.020 * (1.0 + 0.5 * f), 3.1 + f * 7.7));
		float pieghe = rum(g * (13.0 + 5.0 * f) + vec2(o * 7.0 + t * 0.06, f * 5.0));
		float lungo = 0.20 + 0.42 * rum(g * 7.0 + vec2(f * 3.0, -t * 0.05));
		float h = (el - 0.34 - 0.20 * f - (o - 0.5) * 0.70 - (pieghe - 0.5) * 0.09) / lungo;
		float raggi = 0.30 + 0.70 * rum(g * 52.0 + vec2(f * 9.0 + t * 0.10, o * 5.0));
		float dove = 0.12 + 0.88 * smoothstep(0.28, 0.54, fbm(g * 1.25 + vec2(f * 4.3 + 0.6, t * 0.012)));
		float su = smoothstep(-0.03, 0.03, h) * exp(-max(h, 0.0) * 2.3) * raggi + smoothstep(0.07, 0.0, abs(h - 0.03)) * 0.55;
		// tinte piene: la passata finale porta verso la terra i verdi e gli azzurri smorti, e lascia stare solo quelli accesi
		vec3 tono = mix(vec3(0.02, 0.95, 0.30), vec3(0.0, 0.50, 0.95), smoothstep(0.15, 0.62, h));
		tono = mix(tono, vec3(0.55, 0.03, 0.85), smoothstep(0.55, 1.20, h));
		r += tono * su * dove * (1.0 - 0.22 * f);
	}
	return r;
}

vec3 nubi_dipinte(vec3 d, vec3 col, float ang, float ang_s) {
	float y = d.y, t = floor(TIME * 8.0) / 8.0, notte_qui = step(0.5, astro_forza);
	vec3 a = normalize(astro_dir), s = normalize(sole_dir), l = mix(s, a, notte_qui);
	// l'aurora: le nubi si fanno da parte, e davanti a lei sono sagome scure con l'orlo preso dalla sua luce
	float accesa = smoothstep(0.30, 0.55, aurora) * notte_qui;
	vec3 velo = accesa > 0.0 && y > 0.0 ? tende(d, t) * accesa * (1.0 - 0.80 * coperto) * 0.75 : vec3(0.0);
	col = col * mix(vec3(1.0), vec3(0.42, 0.50, 0.80), accesa) + velo;
	if (y < -0.05) return col;
	vec3 tinta = nubi * mix(vec3(1.0), vec3(0.16, 0.24, 0.36), accesa);
	float chiusa = coperto - accesa * (1.0 - coperto) * 0.55, tramonto = orizzonte_forza * (1.0 - coperto);
	vec3 calda = sole_col * mix(vec3(1.0), basso / max(max(basso.r, basso.g), max(basso.b, 0.01)), 0.55);          // la luce passa per l'aria di quel posto: bianca, faceva le nubi di gesso
	vec3 lume = mix(mix(calda * 0.62 * sole_forza, astro * 0.34, notte_qui), orizzonte * 0.90, tramonto * 0.7) * (1.0 - 0.55 * coperto);
	float vicino = exp(-mix(ang_s, ang, notte_qui) * 1.7);
	vec3 chiarore = chiaro_di_luna(ang) * 0.60;          // davanti al cielo della notte, lontano dalla luna, erano strisce di fumo nero
	if (y > 0.0) {
		vec2 p = sul_piano(d), verso = normalize(l.xz + 1e-4);
		float lod = log2(max(0.0019 / (y + 0.13) * 150.0, 1.0)), su = smoothstep(0.03, 0.26, y) * nubi_antiche;
		vec3 sera = orizzonte * tramonto * 0.50 * exp(-y * 2.0);
		vec3 c1 = una_falda(col, textureLod(nubi_falda, (p * 0.62 + vec2(t * 2.7, t * 0.85)) / 1024.0, lod), 0.46 + 0.40 * chiusa, verso, tinta, lume + sera, velo * 0.5 + chiarore, vicino, vec2(0.70, 1.15), 0.60 * su * (1.0 - 0.6 * accesa));
		col = una_falda(c1, textureLod(nubi_falda, (p + 311.0 + vec2(t * 8.5, t * 3.7)) / 1024.0, lod), 0.36 + 0.56 * chiusa, verso, tinta, lume + sera, velo * 0.5 + chiarore, vicino, vec2(0.34, 1.25), 0.94 * su);
	}
	// i cumuli in fondo: di fianco, coi piedi persi nella foschia
	float az = atan(d.z, d.x), el = degrees(asin(clamp(y, -1.0, 1.0)));
	vec2 uv = vec2(az / 6.2831853 + t * 0.00022, (42.0 - el) / 45.0);
	if (uv.y > 0.0 && uv.y < 1.0) {
		vec4 n = textureLod(nubi_banco, uv, 0.0);
		vec2 g = (n.gb - 0.5) * 2.0;
		float az_l = atan(l.z, l.x), controluce = cos(az - az_l);
		float luce = clamp(n.a * (0.55 + 0.35 * l.y) + g.x * sin(az - az_l) * 0.42 - g.y * l.y * 0.22 + 0.06, 0.0, 1.0);
		vec3 nube = tinta * mix(0.30, 1.45, pow(luce, 1.25)) * (1.0 - 0.22 * max(controluce, 0.0) - 0.25 * coperto) + lume * luce * luce * (0.10 + 0.35 * vicino + 0.14 * max(-controluce, 0.0)) + chiarore * 0.8 + velo * 0.3 * luce;
		nube = mix(nube, orizzonte * (0.16 + 0.95 * luce), tramonto * 0.62 * (0.4 + 0.6 * max(controluce, 0.0)));
		nube += vec3(0.8, 0.86, 1.0) * lampo * (0.15 + 0.7 * luce);
		vec3 aria = mix(mix(basso, foschia, 0.45), orizzonte, tramonto * 0.5) + chiarore * 0.5;
		nube = mix(nube, aria, pow(clamp((10.0 - el) / 12.0, 0.0, 1.0), 1.3) * 0.80);
		col = mix(col, nube, step(0.55 - 0.53 * max(chiusa, -0.6), n.r) * 0.96 * smoothstep(0.5, 6.5, el + (n.a - 0.5) * 5.0) * nubi_antiche);
	}
	return col;
}

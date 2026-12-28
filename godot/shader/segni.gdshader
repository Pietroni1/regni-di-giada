shader_type spatial;
// I segni che i colpi base lasciano sui nemici (segni.gd): scintille, crepe, marchi, braci, semi di loto, stelle, petali. Cinque figure in una mesh sola; dove sta ognuna lo
// decide il vertice. Corpi pieni, non luce sommata: si contano a mezzogiorno sulla sabbia come nel buio di una Prova. COLOR.r·8 = quale figura, COLOR.g = quanto è accesa lì
// (punte, vene), COLOR.b = quanto è scura (radici, piedi).
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 colore : source_color = vec3(0.3, 0.6, 1.0);
uniform vec3 cuore : source_color = vec3(0.95, 0.98, 1.0);
uniform vec3 scuro : source_color = vec3(0.05, 0.12, 0.5);
uniform int modo = 0;                     // 0 girano attorno al petto · 1 corona sopra la testa · 2 piantati nel corpo · 5 a ventaglio, un'ala (il lampo di chi gioca)
uniform float misura = 0.42;              // quanto è lunga una figura, in metri
uniform float giro = 1.5;                 // radianti al secondo
uniform float pende = 0.35;               // quanto si inclinano verso il nemico
uniform float trema = 0.0;                // le scintille: la figura si spezza e si rifà di continuo
uniform float fiamma = 0.0;               // le braci: la punta ondeggia e sale
uniform float vene = 0.0;                 // la roccia: crepe roventi che le corrono dentro
uniform float forza = 1.15;               // luminosità (sopra 1 accende il bagliore)
instance uniform vec4 nati = vec4(0.0);          // i primi quattro: 0 non c'è, 1 al suo posto, sopra 1 è appena arrivato
instance uniform float taglia = 1.0;            // figure più grandi su chi è grosso
instance uniform vec4 corpo = vec4(0.0, 0.0, 2.0, 0.6);          // il quinto · quanto è pieno (cinque segni: è ora di farli scoppiare) · altezza della testa · raggio

varying float v_cuore;
varying float v_scuro;
varying float v_nuovo;
varying float v_pieno;
varying vec3 v_p;

float caso(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rum(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	int i = int(COLOR.r * 8.0 + 0.5);
	float q = i < 4 ? nati[i] : corpo.x;
	float pieno = corpo.y, h = corpo.z, r = corpo.w, a = float(i) * TAU * 0.2;
	float giri = TIME * giro * (1.0 + 0.8 * pieno);
	vec3 v = VERTEX;
	v_p = VERTEX + vec3(float(i) * 3.1);
	if (trema > 0.0) {
		float scatto = floor(TIME * 14.0 + float(i) * 2.7);
		v.x += (caso(scatto + floor(v.y * 9.0) * 3.1) - 0.5) * trema;
		v.z += (caso(scatto * 1.7 + floor(v.y * 9.0) * 5.3) - 0.5) * trema;
	}
	if (fiamma > 0.0) {
		float su = clamp(v.y + 0.4, 0.0, 1.0);
		v.x += sin(TIME * 11.0 + float(i) * 2.0 - v.y * 7.0) * su * su * fiamma;
		v.y += su * fiamma * 0.8 * (0.5 + 0.5 * sin(TIME * 17.0 + float(i) * 4.1));
	}
	float m = misura * taglia;
	vec3 p, x, y;
	if (modo == 1) {
		float g = a + giri * 0.6;
		p = vec3(sin(g) * r * 0.95, h + 0.30 + 0.05 * sin(TIME * 2.3 + a * 2.0), cos(g) * r * 0.95);
		float s = TIME * 1.8 + a;
		x = vec3(cos(s), 0.0, -sin(s));
		y = vec3(0.0, 1.0, 0.0);
	} else if (modo == 2) {
		float g = a * 2.0 + 0.5;
		vec3 via = vec3(sin(g), 0.0, cos(g));
		p = via * r * (0.80 + 0.05 * pieno * sin(TIME * 43.0 + a * 7.0)) + vec3(0.0, h * (0.36 + 0.105 * float(i)), 0.0);
		x = vec3(cos(g), 0.0, -sin(g));
		y = normalize(via + vec3(0.0, 0.55, 0.0));
	} else if (modo == 5) {
		float k = float(i) * 0.25, th = radians(mix(-22.0, 76.0, k)) + 0.05 * sin(TIME * 4.0 - k * 2.4);
		vec3 via = vec3(cos(th), sin(th), 0.0);
		float lunga = 1.0 - 0.95 * (k - 0.52) * (k - 0.52);
		q *= lunga;
		p = via * (r + m * 0.5 * lunga + 0.03 * sin(TIME * 5.0 + k * 3.0));
		x = vec3(sin(th), -cos(th), 0.0);
		y = via;
	} else {
		float g = a + giri;
		vec3 via = vec3(sin(g), 0.0, cos(g));
		p = via * r * (1.0 - 0.16 * pieno) + vec3(0.0, h * 0.60 + 0.05 * h * sin(giri * 0.8 + a * 2.0), 0.0);
		x = vec3(cos(g), 0.0, -sin(g));
		y = normalize(vec3(0.0, 1.0, 0.0) - via * pende);
	}
	mat3 b = mat3(x, y, cross(x, y));
	VERTEX = p + b * (v * m * q * (1.0 + 0.10 * pieno * sin(TIME * 9.0)));
	NORMAL = normalize(b * NORMAL);
	v_cuore = COLOR.g;
	v_scuro = COLOR.b;
	v_nuovo = clamp(q - 1.0, 0.0, 1.0);
	v_pieno = pieno;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float su = 0.5 + 0.5 * dot(n, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float orlo = pow(1.0 - abs(dot(n, normalize(VIEW))), 2.0);
	vec3 c = mix(scuro, colore, clamp(0.12 + 0.95 * su - v_scuro, 0.0, 1.0));
	float acceso = v_cuore * v_cuore + orlo * 0.30;
	if (vene > 0.0) {
		c *= 0.75 + 0.5 * rum(v_p * 17.0);
		acceso = max(v_cuore * v_cuore * 0.5, smoothstep(0.075, 0.0, abs(rum(v_p * 5.5) - 0.5)) * vene);
	}
	c = mix(c, cuore, clamp(acceso, 0.0, 1.0));
	float batte = 1.0 + v_pieno * (0.12 + 0.22 * sin(TIME * 9.0));
	ALBEDO = c * forza * batte + colore * v_nuovo * 0.9;
}

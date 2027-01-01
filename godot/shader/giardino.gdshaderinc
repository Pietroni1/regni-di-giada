// Il Giardino della Luna Sommersa: quello che hanno in comune le sue materie (giardino, giardino_foglie, giardino_pavimento, giardino_pino). Serve comune.gdshaderinc prima di questo.
// I lumi sono schegge di luna, e non sono luci vere: sale_giardino.gd dà a ogni materiale quelli della sua stanza, e ogni superficie se li somma da sé (come nella Forgia).

uniform int quanti_lumi = 0;
uniform vec4 lumi_dove[24];         // dove (metri della pianta); w = quanto è forte
uniform vec4 lumi_come[24];         // il colore (lineare); a = fin dove arriva
uniform vec3 origine = vec3(0.0);   // dove comincia la pianta nel mondo
uniform vec3 notte : source_color = vec3(0.50, 0.53, 0.62);   // il filo di luce che resta fra un lume e l'altro (al buio la passata finale manda tutto a nero)
uniform float fondo = 0.34;

// Una scheggia di luna non tremola come una fiamma: respira piano, ognuna col suo tempo.
float respira(float seme) {
	return 0.90 + 0.10 * sin(TIME * (0.45 + 0.40 * seme) + seme * 40.0);
}

// Quanto rischiarano il punto p (metri della pianta) con la normale n; v = verso chi guarda. `lucido`: lo specchio dei lumi sulla superficie (normale ns).
vec3 lumi_sala(vec3 p, vec3 n, vec3 ns, vec3 v, float ruvido, out vec3 lucido) {
	vec3 l = vec3(0.0);
	float punta = mix(130.0, 12.0, ruvido);
	lucido = vec3(0.0);
	for (int i = 0; i < quanti_lumi; i++) {
		vec3 a = lumi_dove[i].xyz - p;
		float d2 = dot(a, a), fino = lumi_come[i].a;
		if (d2 > fino * fino) continue;
		float d = sqrt(d2), q = 1.0 - d / fino, f = lumi_dove[i].w * q * q * respira(fract(float(i) * 0.371));
		a /= max(d, 0.001);
		l += lumi_come[i].rgb * f * max(dot(n, a) * 0.80 + 0.20, 0.0) * 1.5 / (1.0 + 0.30 * d2);
		lucido += lumi_come[i].rgb * f * pow(max(dot(ns, normalize(a + v)), 0.0), punta) / (1.0 + 0.06 * d2);
	}
	return l;
}

// Il chiarore di fondo: gira attorno, più dal cielo che da terra.
vec3 chiaror_di_fondo(vec3 n) {
	return notte * fondo * (0.42 + 0.58 * clamp(n.y * 0.6 + 0.4 + 0.18 * n.x, 0.0, 1.0));
}

// Una pelle dipinta (rosso e verde = pendenza, blu = tono, trasparenza = quello che distingue) stesa sui tre piani: p in metri, n la normale liscia, passo = metri della pelle.
// Escono tono e segno; `gira` è lo spostamento da dare alla normale.
vec2 stesa(sampler2D pelle, vec3 p, vec3 n, float passo, out vec3 gira) {
	vec3 a = pow(abs(n), vec3(5.0));
	a /= a.x + a.y + a.z;
	vec4 q; vec2 che = vec2(0.0);
	gira = vec3(0.0);
	if (a.z > 0.04) { q = texture(pelle, vec2(p.x, -p.y) / passo); q.xy = (q.xy - 0.5) * 2.8; che += a.z * q.zw; gira += a.z * vec3(q.x, q.y, 0.0); }
	if (a.x > 0.04) { q = texture(pelle, vec2(p.z, -p.y) / passo + vec2(0.37, 0.11)); q.xy = (q.xy - 0.5) * 2.8; che += a.x * q.zw; gira += a.x * vec3(0.0, q.y, q.x); }
	if (a.y > 0.04) { q = texture(pelle, vec2(p.x, p.z) / passo + vec2(0.13, 0.57)); q.xy = (q.xy - 0.5) * 2.8; che += a.y * q.zw; gira += a.y * vec3(q.x, 0.0, -q.y); }
	return che;
}

// Un petalo vero: tondo, con l'unghia in basso e la tacca in cima, ritagliato nella sua foglia di quattro punti (UV: (0,5 0) l'attacco, (1 0,44) e (0 0,44) i fianchi, (0,5 1) la punta).
// `q` esce fra -1 e 1 (di lato, e per il lungo). Di lontano, quando è alto quattro punti dello schermo, resta la sagoma intera.
bool fuori_dal_petalo(vec2 uv, out vec2 q) {
	q = vec2((uv.x - 0.5) * 2.0 / 0.76, (uv.y - 0.46) / (uv.y < 0.46 ? 0.300 : 0.364));
	float r = length(q) + 0.13 * exp(-q.x * q.x / 0.045) * smoothstep(0.2, 1.0, q.y) + 0.10 * abs(q.x) * smoothstep(0.0, -1.0, q.y);
	return r > 1.0 && fwidth(uv.y) < 0.24;
}

// Dove vanno i due versi delle UV sulla superficie (nello spazio della visuale): per dare la conca a un petalo piatto.
void versi_uv(vec3 vertice, vec2 uv, out vec3 di_lato, out vec3 in_lungo) {
	vec3 e1 = dFdx(vertice), e2 = dFdy(vertice);
	vec2 u1 = dFdx(uv), u2 = dFdy(uv);
	float verso = u1.x * u2.y - u2.x * u1.y < 0.0 ? -1.0 : 1.0;
	di_lato = normalize((e1 * u2.y - e2 * u1.y) * verso + vec3(1e-6));
	in_lungo = normalize((e2 * u1.x - e1 * u2.x) * verso + vec3(1e-6));
}

shader_type spatial;
// Oggetto spettrale delle tecniche (spade, pugni, lance, petali giganti fatti di luce): corpo velato nel colore della
// tecnica, contorno acceso, venature d'energia che scorrono. `fase` va da 0 a 1 nella vita dell'effetto: nasce in un
// attimo, resta, poi si sbriciola a partire da un rumore (il bordo dei buchi arde).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 colore : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 colore2 : source_color = vec4(1.0);
uniform float fase = 0.0;
uniform float pieno = 0.35;      // quanto è opaco il corpo (il contorno lo è sempre)
uniform float forza = 1.6;       // luminosità (sopra 1 accende il bagliore)
uniform float grana = 5.0;       // scala del rumore, in unità del modello
uniform float entra = 0.1;
uniform float esce = 0.62;
uniform float scolpito = 0.0;    // 1: i colori dei vertici dicono pieghe (R), gemme (1 - G) e dove la forma si perde (A): tools/effetti/scolpisci.py
varying vec3 pm;

float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float rum(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { pm = VERTEX; }

void fragment() {
	float f = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.7);
	float n = rum(pm * grana) * 0.65 + rum(pm * grana * 2.3 + 7.0) * 0.35;
	float vene;
	if (scolpito > 0.5) {
		// sulle forme scolpite la luce corre in fili sottili (a chiazze cancellava il rilievo)
		float filo = rum(pm * grana * vec3(0.95, 0.38, 0.95) + vec3(0.0, -TIME * 1.4, 0.0));
		vene = (1.0 - smoothstep(0.0, 0.075, abs(filo - 0.5))) * 0.85;
	} else {
		vene = smoothstep(0.52, 0.6, rum(pm * grana * 0.8 + vec3(0.0, -TIME * 1.4, 0.0)));
	}
	float nasce = smoothstep(0.0, entra, fase);
	float muore = smoothstep(esce, 1.0, fase) * 1.08;
	float resta = step(muore, n + 0.04);
	float arde = (1.0 - smoothstep(0.0, 0.1, n + 0.04 - muore)) * step(0.001, muore);
	// il corpo resta del suo colore (velato), la luce sta nel contorno e nelle venature
	vec3 c = mix(colore.rgb * (0.7 + 0.3 * forza), colore2.rgb * forza, clamp(f * 0.9 + vene * 0.55, 0.0, 1.0));
	float gemma = (1.0 - COLOR.g) * scolpito;
	// il volume: più chiaro dove guarda il cielo, più scuro e saturo dentro le pieghe
	float su = 0.5 + 0.5 * dot(normalize(NORMAL), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	vec3 ombra = colore.rgb * colore.rgb * 0.42;
	c = mix(c, mix(ombra, c * (0.55 + 0.5 * su * su), smoothstep(0.15, 0.95, COLOR.r * (0.45 + 0.55 * su))), scolpito);
	c = mix(c, colore2.rgb * forza * 1.15, gemma);
	c += colore2.rgb * arde * 1.6;
	ALBEDO = c;
	ALPHA = clamp((max(pieno, gemma) + (1.0 - pieno) * (f * 0.9 + vene * 0.45) + arde) * nasce * resta, 0.0, 1.0) * colore.a * mix(1.0, COLOR.a, scolpito);
}

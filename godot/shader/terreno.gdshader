shader_type spatial;
// Terreno dipinto: i pesi dei materiali arrivano da due texture esportate dal server (dati/terreno.bin), i colori da
// texture dipinte ripetibili (texture/terreno.png, generate da tools/godot/texture_terreno.py): costa pochi campionamenti
// al posto del rumore calcolato punto per punto. L'altezza (alfa) fa incastrare i materiali ai confini e dà il rilievo.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D pesi_a : filter_linear, repeat_disable;   // secco, bosco, sabbia, terra
uniform sampler2D pesi_b : filter_linear, repeat_disable;   // roccia, neve, lastricato
// (senza `source_color`: le texture sono state dipinte e tarate a vista col motore Compatibilità; con Forward+ la
// conversione piena da sRGB dava un terreno scuro e marrone, nessuna conversione uno slavato: `tono` sta nel mezzo)
uniform sampler2DArray strati : filter_linear_mipmap_anisotropic, repeat_enable;   // 0 prato … 7 lastricato
uniform sampler2DArray strati_notte : filter_linear_mipmap_anisotropic, repeat_enable;   // gli stessi, ridipinti per la notte
global uniform float notte;         // 0 giorno … 1 notte (tenebra.gd): le due pile sfumano l'una nell'altra
global uniform float bagnato;       // 0 asciutto … 1 pioggia: terreno più scuro e lucido
uniform sampler2D variazione : filter_linear_mipmap, repeat_enable;
uniform float tono = 1.45;          // esponente applicato ai colori delle texture (2.2 = conversione piena da sRGB)
uniform float meta = 300.0;
uniform float passo = 5.0;          // metri coperti da un riquadro di texture
uniform vec2 centro = vec2(0.0);    // centro dei pesi (mappe lontane: il centro della mappa; tiene piccoli i numeri)
uniform vec3 tinta = vec3(1.0);     // colore sopra le texture (mappe: la cenere delle Vestigia)
uniform float grigio = 0.0;         // quanto colore si toglie alle texture prima della tinta
uniform float pelo = -1000.0;       // quota dell'acqua: a riva la terra è bagnata, più scura e lucida

varying vec3 pm;   // posizione nel mondo

vec3 rilievo(vec3 n, vec3 pos, float h, float forza) {
	vec3 dpx = dFdx(pos), dpy = dFdy(pos);
	float dhx = dFdx(h), dhy = dFdy(h);
	vec3 r1 = cross(dpy, n), r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * n - forza * grad);
}

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 lp = pm.xz - centro;
	vec2 uvm = (lp + meta) / (2.0 * meta);
	vec4 a = texture(pesi_a, uvm);
	vec4 b = texture(pesi_b, uvm);
	vec3 var = texture(variazione, lp / 97.0).rgb;
	vec2 uv = lp / passo;
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	float tot = a.r + a.g + a.b + a.a + b.r + b.g + b.b;
	float pesi[8] = float[8](max(0.0, 1.0 - tot), a.r, a.g, a.b, a.a, b.r, b.g, b.b);
	// si campionano solo i materiali presenti in quel punto (di solito uno o due)
	vec3 col = vec3(0.0);
	float somma = 0.0, alt = 0.0;
	for (int i = 0; i < 8; i++) {
		if (pesi[i] > 0.02) {
			// si campiona una pila sola quando è giorno pieno o notte piena, tutte e due solo all'alba e al tramonto
			vec4 t;
			if (notte < 0.01) t = textureGrad(strati, vec3(uv, float(i)), dx, dy);
			else if (notte > 0.99) t = textureGrad(strati_notte, vec3(uv, float(i)), dx, dy);
			else t = mix(textureGrad(strati, vec3(uv, float(i)), dx, dy), textureGrad(strati_notte, vec3(uv, float(i)), dx, dy), notte);
			// incastro: dove due materiali si incontrano vince quello più «alto» (ciuffi d'erba sopra la terra, lastre sopra l'erba)
			float w = pesi[i] * (0.35 + t.a) * pesi[i];
			col += t.rgb * w;
			alt += t.a * w;
			somma += w;
		}
	}
	col /= max(somma, 1e-4);
	// di notte i puntini molto chiari e saturi delle texture (spore, crepe di brace, schegge, fiorellini) fanno un filo di luce
	float cmax = max(col.r, max(col.g, col.b)), cmin = min(col.r, min(col.g, col.b));
	float acceso = smoothstep(0.72, 0.95, cmax) * smoothstep(0.4, 0.68, (cmax - cmin) / max(cmax, 0.001)) * notte;
	col = pow(col, vec3(tono));
	EMISSION = col * acceso * 1.5;
	alt /= max(somma, 1e-4);
	// toni che cambiano lentamente su decine di metri: rompono la ripetizione dei riquadri
	col *= 0.78 + 0.44 * var.r;
	col = mix(col, col * vec3(1.12, 1.04, 0.82), (var.g - 0.5) * 0.7 * pesi[0]);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), grigio) * tinta;
	float riva = 1.0 - smoothstep(0.02, 0.34 + 0.12 * alt, pm.y - pelo);
	ALBEDO = col * (1.0 - 0.22 * bagnato) * (1.0 - 0.38 * riva);
	float lontano = smoothstep(30.0, 110.0, length(VERTEX));
	NORMAL = rilievo(NORMAL, VERTEX, alt, 0.05 * (1.0 - lontano));
	float acqua = max(bagnato, riva);
	ROUGHNESS = mix(0.95, 0.75, b.b) * (1.0 - 0.45 * acqua);
	SPECULAR = 0.22 + 0.25 * acqua;
}

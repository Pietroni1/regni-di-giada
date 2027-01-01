shader_type spatial;
// La terra che si apre dove sta per cadere un colpo (avviso_terra.gd). L'orlo è una spaccatura nera a schegge, con la brace in fondo e le crepe che scappano fuori: c'è tutta subito e dice fin
// dove. Dentro la terra si brucia: il fuoco corre sotto le zolle dal centro e arriva all'orlo nell'istante del colpo (quanto manca si legge da lì), le zolle diventano carbone e si alzano di
// taglio. Poi una vampata, e si raffredda una zolla alla volta. Il buio copre e la brace sta solo in fondo alle fessure: con l'orlo e le crepe tutte accese era un disco di lava al neon.
// Di giorno si legge dal nero, al buio dalla brace. La pelle è stesa sul terreno, non è un disco piatto.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://shader/comune.gdshaderinc"
#include "res://shader/fx_pennello.gdshaderinc"

instance uniform vec4 stato = vec4(0.0, 5.0, 0.0, 0.0);          // fase (0-1 si aspetta il colpo, 1-2 dopo), raggio in metri, tipo (0 pericolo, 1 riparo, 2 pozza), seme
instance uniform vec4 colore : source_color = vec4(1.0, 0.20, 0.04, 1.0);

varying vec2 v_p;

void vertex() {
	v_p = VERTEX.xz * stato.y;                                      // la pelle è disegnata in frazioni di raggio
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = v * (1.0 - min(0.15 / max(length(v), 0.5), 0.15));      // un palmo verso chi guarda: fra un vertice e l'altro il terreno la mangerebbe
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float fase = stato.x, R = stato.y, s = stato.w * 37.0;
	vec2 p = v_p;
	float m = length(p), dopo = max(fase - 1.0, 0.0), prima = min(fase, 1.0);          // dopo: 0-1 da quando è arrivato il colpo
	bool riparo = stato.z > 0.5 && stato.z < 1.5, pozza = stato.z > 1.5;

	// le zolle: placche storte di un metro scarso. x = quanto manca alla crepa, y = quale zolla
	vec2 w = vec2(rum(p * 1.25 + s), rum(p * 1.25 + s + 31.0)) - 0.5, q = (p + w * 0.80) * (pozza ? 1.7 : 1.15) + s;
	if (pozza) q += vec2(sin(TIME * 0.21 + s), cos(TIME * 0.17 + s)) * 0.5;
	vec2 c1 = celle(q);
	float rialzo = clamp((celle(q + vec2(0.06, 0.045)).x - c1.x) * 8.0, -1.0, 1.0), grana = rum(p * 5.0 + s), larga_g = rum(p * 1.7 + s * 3.0);

	// l'orlo: schegge dritte di mezzo metro, una storta dall'altra (un cerchio liscio era un cerchio disegnato). er = metri dall'orlo, negativo dentro
	float quante = floor(6.2832 * R / 0.62 + 0.5), giro = (atan(p.y, p.x) / 6.2832 + 0.5) * quante, i = floor(giro), f = giro - i, dopo_i = mod(i + 1.0, quante);
	float er = m - R - (mix(h21(vec2(i, s)), h21(vec2(dopo_i, s)), f) - 0.5) * min(0.34, R * 0.14), scheggia = h21(vec2(i, s + 3.0));
	float largo = mix(0.050, 0.120, scheggia) * mix(1.0, smoothstep(0.0, 0.22, f) * smoothstep(1.0, 0.78, f), step(0.62, scheggia));
	float spacco = step(abs(er), largo);
	// da ogni spigolo una crepa che scappa fuori, e si assottiglia
	float j = f < 0.5 ? i : dopo_i, lungo = mix(-0.25, 0.95, h21(vec2(j, s + 21.0))) * min(1.0, R * 0.3), di_lato = min(f, 1.0 - f) * 0.62 + 0.05 * sin(er * 8.0 + j * 2.0);
	float fuga = step(0.0, er) * step(er, lungo) * step(abs(di_lato), 0.060 * (1.0 - er / max(lungo, 0.01)) + 0.012);
	float nasce = smoothstep(0.0, 0.07, fase);

	float dentro = riparo ? step(0.0, er) : 1.0 - step(0.0, er);                       // dove il colpo farà male
	float lontano = riparo ? 1.0 - smoothstep(6.0, 18.0, er + 5.0 * (larga_g - 0.5)) : 1.0;

	// fin dove è arrivato il fuoco: positivo = già acceso, in metri
	float onda = (rum(p * 0.75 + s) - 0.5) * 1.1, oltre = riparo ? er - mix(17.0, 0.0, pow(prima, 0.85)) + onda : pow(prima, 0.85) * (R + 0.2) - m + onda;
	float caldo = pozza ? 1.0 : smoothstep(-0.1, 0.9, oltre), cresta = pozza ? 0.0 : exp(-oltre * oltre * 1.6) * (1.0 - step(1.0, fase)), raffredda = exp(-dopo * 3.2);
	float temp = pozza ? 0.52 + 0.20 * sin(TIME * 1.7 + c1.y * 20.0) : (0.16 + caldo * (0.34 + 0.22 * prima * prima) + cresta * 0.34 + smoothstep(0.86, 1.0, prima) * 0.22 * caldo) * raffredda;
	float vita = 1.0 - smoothstep(0.42 + 0.42 * c1.y, 0.52 + 0.42 * c1.y, dopo);       // dopo il colpo il carbone se ne va una zolla alla volta
	if (pozza) { temp *= smoothstep(0.0, 0.1, fase) * (1.0 - smoothstep(0.88, 1.0, fase)); vita = 1.0 - smoothstep(0.90 + 0.06 * c1.y, 0.94 + 0.06 * c1.y, fase); }

	// le fessure: si allargano col caldo; il nero è largo, la brace è solo in fondo, e si rompe lungo la crepa
	float largo_f = (0.050 + 0.050 * grana + 0.075 * caldo) * (pozza ? 1.5 : 1.0) * mix(1.0, 0.70, smoothstep(0.3, 1.0, m / R));
	float crepa = step(c1.x, largo_f), fondo = step(c1.x, largo_f * 0.52), viva = smoothstep(0.24, 0.50, rum(p * 2.3 + s + 9.0));
	float area = dentro * lontano * nasce * vita;

	// il carbone: una zolla più scura, una meno; l'orlo di quelle alzate prende luce da una parte sola; cenere a chiazze
	vec3 terra = mix(vec3(0.050, 0.030, 0.018), vec3(0.016, 0.012, 0.011), caldo) * (0.55 + 0.95 * c1.y) * (0.70 + 0.60 * grana);
	terra = mix(terra, vec3(0.110, 0.092, 0.076), smoothstep(0.60, 0.70, larga_g * 0.7 + 0.3 * grana) * 0.42 * caldo);
	float labbro = step(largo_f, c1.x) * step(c1.x, largo_f + 0.10) * smoothstep(0.10, 0.60, rialzo);
	terra = mix(terra, vec3(0.170, 0.125, 0.085), labbro * 0.55) * (1.0 - 0.55 * max(-rialzo, 0.0) * smoothstep(0.34, 0.05, c1.x));
	float copre = pozza ? 0.90 : mix(0.46, 0.80, caldo) + 0.12 * (c1.y - 0.5);
	vec3 rosso = riparo ? vec3(1.0, 0.115, 0.012) : colore.rgb;
	terra += pow(rosso, vec3(1.2)) * smoothstep(0.30, 0.04, c1.x) * temp * temp * 0.20;          // il rosso che sale sui fianchi delle zolle
	vec3 c = terra * copre;
	float a = copre;
	c = mix(c, vec3(0.006, 0.004, 0.003), crepa); a = max(a, crepa * 0.96);
	c = mix(c, pn_brace(rosso, temp * (0.55 + 0.55 * viva)), fondo * step(0.14, temp * (0.4 + viva)));
	c *= area; a *= area;

	// la vampata del colpo: lingue strappate che corrono in fuori, non una luce piena
	float vampa = step(1.0, fase) * smoothstep(0.26, 0.0, dopo) * dentro * lontano, raggi_ = floor(quante * 0.5), corre = (riparo ? er : m) * 0.55 - dopo * 7.0;
	float lingua = pn_giro(vec2(giro * raggi_ / quante, corre), raggi_) * 0.62 + pn_giro(vec2(giro * raggi_ * 2.0 / quante + 3.0, corre * 1.7), raggi_ * 2.0) * 0.38, resta = lingua - 1.0 + 0.66 * vampa;
	float lingue = step(0.0, resta) * step(0.001, vampa);
	c = mix(c, pn_brace(rosso, min(0.42 + 2.0 * resta, 0.90)), lingue); a = max(a, lingue);

	// la spaccatura dell'orlo, sopra a tutto
	float ardente = step(0.36, h21(vec2(i, s + 9.0))), t_orlo = (0.46 + 0.20 * prima + 0.10 * sin(TIME * 5.0 + i * 2.1)) * raffredda, v_orlo = nasce * (pozza ? vita : 1.0 - smoothstep(0.55, 0.9, dopo));
	float nero = max(spacco, fuga) * v_orlo;
	c = mix(c, vec3(0.006, 0.004, 0.003), nero); a = max(a, nero * 0.96);
	float filo = step(abs(er), largo * 0.50) * ardente * v_orlo;
	c = mix(c, pn_brace(colore.rgb, t_orlo), filo); a = max(a, filo);
	if (riparo) {          // dentro si è al sicuro: un velo di muschio di giada a chiazze, appena
		float m_ = (1.0 - step(0.0, er)) * smoothstep(0.52, 0.62, larga_g * 0.6 + 0.4 * grana) * nasce * (1.0 - dopo) * 0.30;
		c += colore.rgb * 0.22 * m_; a = max(a, m_);
	}

	ALBEDO = c * colore.a;
	ALPHA = clamp(a * colore.a, 0.0, 0.97);
}

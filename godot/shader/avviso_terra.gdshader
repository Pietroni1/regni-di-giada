shader_type spatial;
// La terra che si apre dove sta per cadere un colpo (avviso_terra.gd). L'orlo è una spaccatura accesa: c'è tutta subito e dice fin dove. Dentro il fuoco corre nelle crepe dal centro e
// arriva all'orlo nell'istante del colpo: quanto manca si legge da lì. Poi una vampa, e tutto si raffredda. La pelle è stesa sul terreno (non è un disco piatto) e scurisce oltre a far luce:
// così si legge anche di giorno, sulla sabbia e sulla neve.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

#include "res://shader/comune.gdshaderinc"

global uniform float notte;
instance uniform vec4 stato = vec4(0.0, 5.0, 0.0, 0.0);          // fase (0-1 si aspetta il colpo, 1-2 dopo), raggio in metri, tipo (0 pericolo, 1 riparo, 2 pozza), seme
instance uniform vec4 colore : source_color = vec4(1.0, 0.20, 0.04, 1.0);

varying vec2 v_p;

void vertex() {
	v_p = VERTEX.xz * stato.y;                                      // la pelle è disegnata in frazioni di raggio
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = v * (1.0 - min(0.15 / max(length(v), 0.5), 0.15));      // un palmo verso chi guarda: fra un vertice e l'altro il terreno la mangerebbe
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// Dalla brace alla fiamma: rosso cupo, il suo colore, chiaro (mai bianco: lo farebbe da sola la passata finale).
vec3 brace(vec3 c, float t) {
	return mix(mix(c * c * 0.35, c, smoothstep(0.0, 0.5, t)), mix(c, vec3(1.0, 0.62, 0.20), 0.62) * 1.15, smoothstep(0.55, 1.0, t));
}

void fragment() {
	float fase = stato.x, R = stato.y, s = stato.w * 37.0;
	vec2 p = v_p;
	float m = length(p), d = m / R;
	float dopo = max(fase - 1.0, 0.0);                              // 0-1 dopo il colpo
	float prima = min(fase, 1.0);
	bool riparo = stato.z > 0.5 && stato.z < 1.5, pozza = stato.z > 1.5;

	// le crepe: placche storte di un metro scarso, e fili più sottili dentro
	vec2 w = vec2(rum(p * 1.25 + s), rum(p * 1.25 + s + 31.0)) - 0.5;
	vec2 q = (p + w * 0.85) * (pozza ? 1.5 : 1.08) + s;
	if (pozza) q += vec2(sin(TIME * 0.21 + s), cos(TIME * 0.17 + s)) * 0.5;
	vec2 c1 = celle(q);
	float rialzo = clamp((celle(q + vec2(0.05, 0.035)).x - c1.x) * 9.0, -1.0, 1.0);          // le zolle si inclinano: un fianco in ombra, l'altro no
	float e2 = abs(rum(q * 2.9 + 5.3) - 0.5) * 2.0;
	float grana = rum(p * 6.0 + s);
	float ang = atan(p.y, p.x);

	// l'orlo: una linea storta che gira tutt'attorno, larga una spanna, interrotta qua e là. rum gira su un cerchio, così non c'è cucitura
	vec2 giro = vec2(cos(ang), sin(ang)) * R;
	float storto = (rum(giro * 1.1 + s) - 0.5) * 0.30 + (rum(giro * 3.7 + s) - 0.5) * 0.12;
	float er = m - R - storto * min(1.0, R * 0.25);                  // metri dall'orlo: negativo dentro
	float px = fwidth(m) * 1.2;
	float vivo = 0.22 + 0.78 * smoothstep(0.28, 0.62, rum(giro * 1.9 + s + 11.0));
	float largo = 0.014 + 0.062 * rum(giro * 2.6 + s + 3.0) * vivo;
	float orlo = (1.0 - smoothstep(largo, largo + 0.05 + px, abs(er))) * vivo;
	float nasce = smoothstep(0.0, 0.07, fase);

	float dentro = riparo ? smoothstep(-0.05, 0.15, er) : 1.0 - smoothstep(-0.12, 0.02, er);          // dove il colpo farà male
	float lontano = riparo ? 1.0 - smoothstep(6.0, 18.0, er) : 1.0;

	// fin dove è arrivato il fuoco
	float onda = (rum(p * 0.75 + s) - 0.5) * 0.9;
	float fronte = riparo ? mix(17.0, 0.0, pow(prima, 0.85)) : pow(prima, 0.85) * (R + 0.2);
	float oltre = riparo ? er - fronte + onda : fronte - m + onda;    // metri dietro il fronte: positivo = già acceso
	float caldo = pozza ? 1.0 : smoothstep(-0.1, 0.9, oltre);
	float cresta = pozza ? 0.0 : exp(-oltre * oltre * 2.2) * (1.0 - step(1.0, fase));
	float temp = pozza ? 0.62 + 0.3 * sin(TIME * 1.7 + c1.y * 20.0) * 0.5 : caldo * (0.42 + 0.35 * prima * prima) + cresta * 0.55;
	temp = min(temp + smoothstep(0.88, 1.0, prima) * 0.16 * caldo, riparo ? 0.74 : 0.92);            // l'attimo prima si schiarisce tutto (fuori da un riparo di meno: è mezzo schermo)
	float raffredda = exp(-dopo * 3.2);
	temp *= pozza ? 1.0 : raffredda;
	float vita = 1.0 - smoothstep(0.55, 1.0, dopo);
	if (pozza) { temp *= smoothstep(0.0, 0.1, fase) * (1.0 - smoothstep(0.88, 1.0, fase)); vita = 1.0 - smoothstep(0.94, 1.0, fase); }

	float spessa = (0.035 + 0.05 * grana + 0.05 * caldo) * (pozza ? 1.9 : 1.0) * mix(1.0, 0.55, smoothstep(0.3, 1.0, d));
	float crepa = 1.0 - smoothstep(spessa * 0.45, spessa + fwidth(c1.x) * 1.2, c1.x);
	float filo = (1.0 - smoothstep(0.0, 0.05 + fwidth(e2), e2)) * caldo * 0.5 * smoothstep(0.42, 0.62, grana);
	float alone = exp(-c1.x * (pozza ? 5.0 : 8.5 + 5.0 * notte * (riparo ? 1.0 : 1.0 - prima * prima)));

	float area = dentro * lontano * nasce;
	vec3 fuoco = brace(colore.rgb, temp);
	vec3 rosso = riparo ? vec3(1.0, 0.20, 0.04) : colore.rgb;
	if (riparo) fuoco = brace(rosso, temp);
	vec3 luce = fuoco * (crepa * (0.25 + 1.15 * temp) + filo * temp * 0.9 + alone * temp * 0.34) * area;
	float buio = (crepa * 0.80 + filo * 0.35 + alone * 0.18) * area * vita;            // la fessura è nera prima di accendersi
	if (pozza) { buio = max(buio, area * vita * (0.80 + 0.15 * grana) * smoothstep(0.03, 0.22, c1.x)); }          // la crosta spenta
	// il fondo: un velo del colore del pericolo, che si carica dove il fuoco è già passato
	float velo = area * vita * raffredda * (0.05 + 0.10 * caldo) * (0.5 + 1.0 * grana) * (riparo ? 0.8 : 1.0) * (1.0 - 0.6 * notte);          // al buio ne basta meno: sennò è un disco rosso
	luce += rosso * velo * 0.9;
	buio = max(buio, velo * 1.15);
	// le zolle: ognuna un poco più scura o più chiara delle vicine, col fianco in ombra
	if (!pozza) buio = max(buio, area * vita * (0.10 + 0.26 * c1.y + 0.34 * max(rialzo, 0.0)) * (0.55 + 0.45 * caldo));
	if (riparo) luce += colore.rgb * (1.0 - smoothstep(-0.1, 0.05, er)) * 0.045 * (1.0 - 0.62 * notte) * (0.6 + 0.8 * grana) * nasce * vita;          // dentro si è al sicuro

	// l'orlo acceso, con un alone che cade dalla parte del pericolo
	float t_orlo = (0.40 + 0.28 * prima) * raffredda;
	vec3 co = brace(colore.rgb, t_orlo);
	float sfuma = exp(-max(-er, 0.0) * 2.2) * exp(-max(er, 0.0) * 16.0);
	luce += (co * orlo * 1.5 + colore.rgb * sfuma * 0.34 * (0.35 + 0.65 * vivo)) * nasce * vita * raffredda;
	float fosso = (1.0 - smoothstep(largo + 0.02, largo + 0.16, abs(er))) * (0.5 + 0.5 * vivo);          // il labbro della spaccatura
	buio = max(buio, (orlo * 0.6 + fosso * 0.62 + sfuma * 0.16) * nasce * vita);

	// la vampa del colpo: corre dal centro verso fuori (o tutta fuori dal riparo) e lascia le crepe roventi
	float vampa = step(1.0, fase) * exp(-dopo * 11.0) * dentro * lontano;
	luce += mix(rosso, vec3(1.0, 0.56, 0.16), 0.45) * vampa * (0.30 + 0.75 * alone);

	ALBEDO = luce * colore.a;
	ALPHA = clamp(buio * colore.a, 0.0, 0.95);
}

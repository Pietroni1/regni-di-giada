shader_type spatial;
// Emblema delle ali e dei cancelli delle Prove: un disco di ferro battuto con l'anello spezzato, il rombo e le tacche incisi e
// accesi nel colore dell'ala (lo stesso segno degli stendardi). Solo linee di luce: il disco pieno di colore, da lontano, era un
// bottone. Si mette su un cilindro coricato: il disegno si legge dalle UV delle due facce tonde (le parti ferme delle stanze si
// fondono in una mesh sola, Edifici.fondi: posizioni e verso del pezzo non ci sono più), e `su` dice qual è l'alto nel suo piano.
#include "res://shader/comune.gdshaderinc"
#include "res://shader/traspare.gdshaderinc"

uniform vec3 colore : source_color = vec3(0.6, 0.3, 0.9);
uniform vec2 su = vec2(0.0, -1.0);          // l'alto del mondo nel piano (x, z) del cilindro
uniform float forza = 1.9;

varying vec3 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// una linea spessa `s`, mai più sottile di un punto dello schermo: da lontano il segno resta intero e non sfarfalla
float linea(float d, float s, float px) {
	return 1.0 - smoothstep(max(s, px * 0.6), max(s, px * 0.6) + px * 1.2, abs(d));
}

void fragment() {
	if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
	// faccia di sopra: centro (0,25 0,75); di sotto: (0,75 0,75), con la z rovesciata; il fianco sta nella metà alta delle UV
	vec2 p = UV.x < 0.5 ? vec2(UV.x * 4.0 - 1.0, (UV.y - 0.5) * 4.0 - 1.0) : vec2((UV.x - 0.5) * 4.0 - 1.0, (1.0 - UV.y) * 4.0 - 1.0);
	vec2 q = UV.y < 0.5 ? vec2(0.0, 1.0) : vec2(p.x * su.y - p.y * su.x, dot(p, su));
	float r = length(q);
	float px = max(fwidth(q.x) + fwidth(q.y), 0.0001) * 0.7;
	float ang = atan(q.x, q.y);                                       // 0 in alto
	float anello = linea(r - 0.64, 0.042, px) * smoothstep(0.24, 0.24 + px * 1.5, abs(ang));
	float rombo = abs(q.x) * 1.3 + abs(q.y);
	float segno = max(anello, linea(rombo - 0.42, 0.036, px));
	segno = max(segno, 1.0 - smoothstep(0.15, 0.15 + px * 1.5, rombo));
	float fetta = abs(fract(ang / 6.28318 * 8.0) - 0.5) / 8.0 * 6.28318 * r;    // le otto tacche fra l'anello e l'orlo
	segno = max(segno, linea(fetta, 0.02, px) * step(0.74, r) * step(r, 0.85));
	float alone = 0.16 * exp(-abs(r - 0.64) * 9.0) + 0.20 * exp(-rombo * 4.0);
	float battuto = 0.62 + 0.55 * fbm(q * 7.0 + colore.rg * 9.0);
	float orlo = smoothstep(0.90, 0.93, r);
	ALBEDO = mix(vec3(0.075, 0.065, 0.085) * battuto, vec3(0.42, 0.30, 0.13) * battuto, orlo);
	METALLIC = 0.55;
	ROUGHNESS = 0.42 + 0.2 * battuto;
	// l'incisione ha un respiro lentissimo: è viva, non è un'insegna
	EMISSION = colore * (segno * (0.88 + 0.12 * sin(TIME * 0.9 + mondo.x)) + alone * (1.0 - segno)) * forza * (1.0 - orlo);
}

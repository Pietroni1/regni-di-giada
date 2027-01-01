shader_type spatial;
// Il cielo nello stile antico: prende il posto di tenebra_cielo.gdshader. Lo stesso cielo (astri, monti, guglie: cielo.gdshaderinc) guardato a quadretti di un quinto di grado, con le nubi
// dipinte (nubi_antiche.gdshaderinc). I toni sono tanti e li sposta la mano del pennello: mai a retino, che l'autore ha bocciato, e mai a campiture piatte con l'orlo.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
#define NUBI_ANTICHE
#include "res://shader/comune.gdshaderinc"
#include "res://shader/cielo.gdshaderinc"

varying vec3 dir;

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	float az = atan(d.z, d.x), el = asin(clamp(d.y, -1.0, 1.0));
	// quadretti di un quinto di grado, più larghi verso lo zenit (sennò lassù diventano spilli)
	float righe = 900.0, giro = floor(1800.0 * clamp(cos(floor(el / 0.26) * 0.26), 0.12, 1.0));
	vec2 c = (floor(vec2(az / 6.2831853 * giro, el / 3.14159265 * righe)) + 0.5) / vec2(giro, righe) * vec2(6.2831853, 3.14159265);
	vec3 q = vec3(cos(c.x) * cos(c.y), sin(c.y), sin(c.x) * cos(c.y));
	vec3 col = cielo(q);
	// verso l'orizzonte, la foschia di terra
	col = mix(col, foschia, smoothstep(0.10, -0.03, q.y) * 0.55);
	// la mano di colore: i toni si spostano lungo le stesse pennellate delle nubi
	float mano = textureLod(nubi_falda, sul_piano(q) * 0.62 / 1024.0, 0.0).a - 0.5, l = max(sqrt(max(col.r, max(col.g, col.b))), 0.004);
	float toni = mix(44.0, 150.0, smoothstep(0.55, 1.0, foschia_forza));          // con la nebbia fitta il cielo è quasi d'un tono solo: a scalini larghi la mano di colore ci faceva le macchie
	float s = max(floor(l * toni + 0.5 + mano), 0.0) / toni;
	ALBEDO = col * (s * s) / (l * l);
}

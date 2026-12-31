// Stoffa sciolta: mantelli, sopravvesti, stole, code di sciarpa, nappe, talismani e capelli lunghi si alzano col vento
// della corsa e ondeggiano. Niente simulazione: ogni vertice sa quanti metri di stoffa ci sono fra lui e la cucitura
// (`metri` = verde del colore dei vertici × 1,5, scritto da tools/blender/completi.py, `Sarto.sciolto`) e si comporta
// come il punto di un pendolo piegato dal vento. Orli di metallo, pietre e carta appesi allo stesso pezzo usano la stessa
// funzione con la stessa libertà e restano attaccati.
// `spinta` la manda Personaggio._soffia a ogni personaggio, nello spazio del modello (fronte = +Z): x e z = direzione e
// forza del vento (0 fermo, 1 corsa, fino a 1,3 negli scatti), y = fase delle onde della corsa, già accumulata.
instance uniform vec3 spinta = vec3(0.0);

// qui: posizione del personaggio nel mondo (NODE_POSITION_WORLD si legge solo dentro vertex()): sfasa chi sta accanto
void panno(inout vec3 v, inout vec3 n, float metri, vec3 qui) {
	if (metri > 0.006) {
		float f = min(length(spinta.xz), 1.3);
		vec2 dir = f > 0.001 ? spinta.xz / f : vec2(0.0, -1.0);
		// il corpo sta in mezzo: dietro la stoffa non può venire avanti, davanti non può andare indietro (ci sono le gambe)
		float davanti = smoothstep(-0.07, 0.07, v.z);
		float libero = mix(smoothstep(-0.2, 0.3, -dir.y), smoothstep(-0.2, 0.3, dir.y), davanti);
		float ang = f * libero * (0.55 + 0.45 * min(metri / 0.9, 1.0)) * 0.98;
		vec3 w = vec3(dir.x, 0.0, dir.y);
		float s = sin(ang), c = cos(ang);
		// verso esterno del telo, prima e dopo essersi alzato
		vec3 fuori = normalize(vec3(v.x * 0.6, 0.0, v.z + (davanti > 0.5 ? 0.04 : -0.04)));
		vec3 o = fuori * c + vec3(0.0, s, 0.0);
		// onde: lente da fermo (respiro dell'aria), fitte e larghe in corsa, che scendono verso l'orlo
		float dove = dot(qui, vec3(0.71, 0.0, 1.31));
		float p1 = metri * 4.6 - TIME * 1.7 + v.x * 3.0 + dove;
		float p2 = metri * 6.4 - spinta.y + v.x * 4.2;
		float p3 = metri * 13.0 - spinta.y * 1.7 - v.x * 7.0;
		float largo = metri * 0.022 * (1.0 - min(f, 1.0));
		float mosso = metri * 0.088 * min(f, 1.0) * (0.3 + 0.7 * libero);
		float onda = largo * sin(p1) + mosso * (sin(p2) + 0.4 * sin(p3));
		float pende = largo * 4.6 * cos(p1) + mosso * (6.4 * cos(p2) + 5.2 * cos(p3));      // pendenza lungo il telo, per la luce
		v += w * (metri * s) + vec3(0.0, metri * (1.0 - c), 0.0) + o * onda;
		// la normale gira con il telo (attorno all'asse orizzontale di traverso al vento) e si piega sulle onde
		vec3 k = cross(vec3(0.0, -1.0, 0.0), w);
		vec3 g = n * c + cross(k, n) * s + k * dot(k, n) * (1.0 - c);
		vec3 giu = w * s - vec3(0.0, c, 0.0);
		n = normalize(g - giu * pende * (dot(g, o) > 0.0 ? 1.0 : -1.0));
	}
}

// La pietra dell'Arena del Loto Cremisi (texture/pietra_loto.png, tools/godot/texture_arena.py) stesa sulle facce: la usano il pavimento
// (arena.gdshader), i petali (petalo.gdshader) e le pietre lavorate (arena_pietra.gdshader). La texture non ha un colore suo: dice dov'è più
// scura o più chiara (R), quanto pende (G, B) e dove è crepata (A). Il rilievo viene dalle pendenze, non dalle derivate dello schermo:
// resta fermo e liscio anche da lontano, perché i livelli sfumati lo spianano da soli.
uniform sampler2D trama : filter_linear_mipmap_anisotropic, repeat_enable;

struct Pietra {
	float tono;      // -0,5 … 0,5: 0 è il colore della pietra
	float crepa;     // 1 in fondo alle crepe
	vec3 pende;      // la pendenza, con gli assi del mondo
};

// La stessa trama proiettata dai tre lati. `p` metri, `n` normale, `metri` quanto copre un riquadro.
Pietra pietra_tre_lati(vec3 p, vec3 n, float metri) {
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 l = p / metri, dx = dFdx(p) / metri, dy = dFdy(p) / metri;
	Pietra r = Pietra(0.0, 0.0, vec3(0.0));
	if (w.x > 0.02) {
		vec4 t = textureGrad(trama, l.zy, dx.zy, dy.zy);
		r.tono += (t.r - 0.5) * w.x; r.crepa += (1.0 - t.a) * w.x; r.pende += vec3(0.0, t.b - 0.5, t.g - 0.5) * w.x;
	}
	if (w.z > 0.02) {
		vec4 t = textureGrad(trama, l.xy + 0.37, dx.xy, dy.xy);
		r.tono += (t.r - 0.5) * w.z; r.crepa += (1.0 - t.a) * w.z; r.pende += vec3(t.g - 0.5, t.b - 0.5, 0.0) * w.z;
	}
	if (w.y > 0.02) {
		vec4 t = textureGrad(trama, l.xz + 0.71, dx.xz, dy.xz);
		r.tono += (t.r - 0.5) * w.y; r.crepa += (1.0 - t.a) * w.y; r.pende += vec3(t.g - 0.5, 0.0, t.b - 0.5) * w.y;
	}
	return r;
}

// Chiazze larghe (la stessa trama, letta molto grande): dove c'è muschio, dove il colore è andato via. Rende due numeri sfasati fra loro, media 0,5.
vec2 chiazze(vec3 p, float metri_) {
	vec2 q = (p.xz + p.y * vec2(0.71, -0.53)) / metri_;
	return vec2(texture(trama, q).r, texture(trama, q.yx * 0.61 + 0.43).r);
}

// La normale (del mondo) inclinata secondo una pendenza.
vec3 piega(vec3 n, vec3 pende, float quanto) {
	return normalize(n - quanto * (pende - n * dot(pende, n)));
}

// La mezza larghezza di un petalo lungo la sua lunghezza (0 = piede, 1 = punta): la stessa sagoma di tools/effetti/arena.py (SAGOMA), in formula.
float sagoma(float t) {
	float q = clamp(t, 0.0, 1.0);
	return (1.0 - q) * (0.562 + q * (1.611 + q * (3.322 - 1.452 * q)));
}

// L'oro ha bisogno di qualcosa da riflettere, e qui non c'è (il cielo è una cupola dipinta, `reflected_light` è spento): un cielo finto, chiaro in alto, con
// una fascia viva all'orizzonte e la terra scura sotto. `n` e `occhio` con gli assi del mondo; `occhio` va dalla superficie a chi guarda.
vec3 oro_vivo(vec3 oro_, vec3 n, vec3 occhio, float buio) {
	vec3 r = reflect(-occhio, n);
	float cielo = smoothstep(-0.05, 0.90, r.y) * 0.80 + exp(-pow((r.y - 0.06) / 0.13, 2.0)) * 0.30;
	float lampo = pow(clamp(dot(r, normalize(vec3(0.35, 0.72, 0.60))), 0.0, 1.0), 22.0);
	vec3 giorno = vec3(1.0, 0.95, 0.86) * cielo + vec3(1.0, 0.92, 0.74) * lampo * 1.5;
	vec3 sera = vec3(0.34, 0.24, 0.52) * cielo * 0.42 + vec3(1.0, 0.46, 0.20) * smoothstep(0.25, -0.55, r.y) * 0.16 + vec3(1.0, 0.62, 0.60) * lampo * 0.7;
	return oro_ * mix(oro_, vec3(1.0), 0.16) * mix(giorno, sera, buio) * 0.92;
}

// Di giorno il campo, largo e pieno di sole, rimanda luce calda su chi gli sta attorno: petali e gradinate, che al sole danno le spalle, senza questa
// erano spenti e violacei. `p` metri dal centro, `n` normale del mondo; `buio` 1 di notte, `pioggia` 1 col bagnato.
vec3 rimbalzo(vec3 p, vec3 n, float buio, float pioggia) {
	float f = clamp(dot(n, normalize(vec3(-p.x, -0.30 * length(p.xz), -p.z))) * 0.62 + 0.38, 0.0, 1.0);
	return vec3(1.0, 0.80, 0.62) * f * f * (1.0 - buio) * (1.0 - 0.7 * pioggia);
}

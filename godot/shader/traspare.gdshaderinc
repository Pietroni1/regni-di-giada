// Ciò che sta fra la visuale e chi gioca si apre: un foro tondo sullo schermo, col bordo a puntini, largo quanto basta a vedere sé
// stessi e chi si ha addosso. Lo usano pilastri e muri delle Prove, alberi, pietre e legni. Nel fragment():
//     if (mi_copre(mondo, FRAGCOORD.xy, CAMERA_POSITION_WORLD)) discard;
// I due valori li mette gioco.gd a ogni fotogramma (`_visuale`); fuori dal gioco sono zero e non si apre niente.
global uniform vec4 chi_gioca;      // petto di chi gioca (xyz) e raggio del foro (w; 0 = spento)
global uniform vec3 da_dove;        // la visuale: la passata delle ombre guarda da un'altra parte, e le ombre restano intere

bool puntini(float q, vec2 pixel) {
	return q > 0.004 + 0.99 * fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

// `occhi`: entro questa distanza dalla visuale svanisce comunque (una fronda proprio davanti agli occhi)
bool mi_copre_da(vec3 p, vec2 pixel, vec3 visuale, float occhi) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec3 v = chi_gioca.xyz - visuale;
	float l = max(length(v), 0.01);
	vec3 d = v / l, a = p - visuale;
	float t = dot(a, d) / l;                                     // 0 = alla visuale, 1 = a chi gioca
	float r = length(a - d * (t * l)) / max(t, 0.02);            // lo scarto di lato, portato alla distanza di chi gioca
	float q = smoothstep(chi_gioca.w, chi_gioca.w * 0.70, r) * smoothstep(0.93, 0.85, t) * step(0.0, t);
	return puntini(max(q, smoothstep(occhi, occhi * 0.5, length(a))), pixel);
}

bool mi_copre(vec3 p, vec2 pixel, vec3 visuale) {
	return mi_copre_da(p, pixel, visuale, 1.7);
}

// Per le cose grandi (architravi, tetti, petali dell'Arena), che a due metri dagli occhi riempiono lo schermo e il foro non basta: quello che sta fra la
// visuale e chi gioca, a meno di `quanto` metri dalla visuale, svanisce per intero. Ciò che sta accanto a chi gioca, o più in là, resta com'è.
bool mi_copre_grande(vec3 p, vec2 pixel, vec3 visuale, float quanto) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec3 v = chi_gioca.xyz - visuale, a = p - visuale;
	float t = dot(a, v) / max(dot(v, v), 0.01);
	return puntini(smoothstep(quanto, quanto * 0.55, length(a)) * smoothstep(0.85, 0.60, t), pixel) || mi_copre(p, pixel, visuale);
}

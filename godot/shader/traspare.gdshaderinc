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

// Per le foglie: fra i bambù la visuale sta dentro le chiome, e il foro tondo mostra chi gioca ma non chi gli sta attorno. Qui si apre tutto quello che copre il cerchio di terra attorno a lui (`lotta.w` metri: pochi
// per chi cammina, tanti per chi combatte) e quello attorno a chi sta colpendo: dove va a cadere, all'altezza della vita, lo sguardo che passa di qui? Se cade nel cerchio, la foglia non c'è. Di lato, dietro e in
// alto il bosco resta com'è, e le ombre anche. Niente puntini: le foglie si diradano una per una (`foglia`: il numero di quella, da 0 a 1), sennò il bordo è una siepe potata.
global uniform vec4 lotta;          // il nemico scelto (xyz; y sotto -900: nessuno) e quanto è largo il cerchio

bool mi_copre_foglie(vec3 p, vec3 visuale, float occhi, float foglia, float resta) {          // `resta`: quante ne rimangono comunque nel cerchio della lotta (fra gli aceri una su cinque, sennò sono tronchi spogli)
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec3 v = chi_gioca.xyz - visuale, a = p - visuale;
	float l = max(length(v), 0.01), t = dot(a, v) / (l * l);
	float q = smoothstep(chi_gioca.w, chi_gioca.w * 0.70, length(a - v * t) / max(t, 0.02)) * smoothstep(0.93, 0.85, t) * step(0.0, t);       // il foro di tutti, su chi gioca
	q = max(q, smoothstep(occhi, occhi * 0.5, length(a)));
	if (a.y < -0.01) {
		vec2 avanti = normalize(v.xz + vec2(0.0001, 0.0));                               // il cerchio sta un poco più in là: chi arriva di fronte si vede prima di chi è alle spalle
		t = v.y / a.y;                                                                   // oltre 1: la terra viene dopo la foglia
		if (t > 1.0) q = max(q, smoothstep(lotta.w * 1.55, lotta.w * 0.95, length(a.xz * t - v.xz - avanti * lotta.w * 0.3)) * (1.0 - resta));
		t = (lotta.y - visuale.y) / a.y;
		if (lotta.y > -900.0 && t > 1.0) q = max(q, smoothstep(5.0, 3.0, length(visuale.xz + a.xz * t - lotta.xz)));
	}
	float sorte = fract(foglia * 7.0 + dot(floor(p * 1.1), vec3(0.37, 0.71, 0.53)));
	return q * mix(1.3, 1.0, step(0.01, resta)) > 0.004 + 0.99 * sorte;                    // 1,3: le ultime se ne vanno prima, sennò ne restano poche appese a niente
}

// Per canne e tronchi: dritti e alti, il foro ne lasciava i mozziconi per aria. Una canna, o un albero, c'è tutto o non c'è: si guarda la pianta dall'alto, e se ne va chi sta davanti a chi gioca, davanti al nemico
// scelto o addosso alla visuale. Il passaggio è stretto (pochi decimetri), sennò un tronco fermo a metà strada resta a puntini.
float in_mezzo(vec2 a, vec2 v, float largo) {
	float t = dot(a, v) / max(dot(v, v), 0.01);
	return smoothstep(largo, largo * 0.87, length(a - v * t) / max(t, 0.02)) * smoothstep(0.93, 0.89, t) * step(0.0, t);
}
bool mi_copre_canna(vec3 p, vec2 pixel, vec3 visuale) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec2 a = p.xz - visuale.xz;
	float q = max(in_mezzo(a, chi_gioca.xz - visuale.xz, chi_gioca.w), smoothstep(3.3, 2.9, length(a)));
	if (lotta.y > -900.0) q = max(q, in_mezzo(a, lotta.xz - visuale.xz, 1.7));
	return puntini(q, pixel);
}
// `piede`: dove sta l'albero (`MODEL_MATRIX[3].xz`)
bool mi_copre_tronco(vec2 piede, vec3 p, vec2 pixel, vec3 visuale) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec2 a = piede - visuale.xz;
	float q = max(in_mezzo(a, chi_gioca.xz - visuale.xz, 2.1), smoothstep(3.9, 3.5, length(a)));
	if (lotta.y > -900.0) q = max(q, in_mezzo(a, lotta.xz - visuale.xz, 1.7));
	return puntini(q, pixel) || mi_copre(p, pixel, visuale);
}

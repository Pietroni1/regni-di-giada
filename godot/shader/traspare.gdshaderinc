// Ciò che sta fra la visuale e chi gioca si apre: uno strappo sullo schermo, largo quanto basta a vedere sé stessi e chi si ha
// addosso. Lo usano pilastri e muri delle Prove, alberi, pietre e legni. Nel fragment():
//     if (mi_copre(mondo, CAMERA_POSITION_WORLD)) discard;
// I due valori li mette gioco.gd a ogni fotogramma (`_visuale`); fuori dal gioco sono zero e non si apre niente.
global uniform vec4 chi_gioca;      // petto di chi gioca (xyz) e raggio del foro (w; 0 = spento)
global uniform vec3 da_dove;        // la visuale: la passata delle ombre guarda da un'altra parte, e le ombre restano intere

// Il bordo è uno strappo, non un retino (i puntini sono fra le cose bocciate): la cosa si mangia a brani, con una grana ferma su di lei, in metri del mondo. Così quando la visuale gira lo strappo scorre sul muro e non
// ribolle. La grana si calcola solo sul bordo.
float tr_caso(vec3 c) {
	return fract(sin(dot(c, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
float tr_grana(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(tr_caso(i), tr_caso(i + vec3(1.0, 0.0, 0.0)), f.x), mix(tr_caso(i + vec3(0.0, 1.0, 0.0)), tr_caso(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(tr_caso(i + vec3(0.0, 0.0, 1.0)), tr_caso(i + vec3(1.0, 0.0, 1.0)), f.x), mix(tr_caso(i + vec3(0.0, 1.0, 1.0)), tr_caso(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
bool tr_strappo(float q, vec3 p) {          // q: quanto se ne va, da 0 a 1; p: dove, in metri
	if (q <= 0.004) return false;
	if (q >= 0.996) return true;
	return q > clamp((tr_grana(p * 1.7 + 5.3) * 0.62 + tr_grana(p * 6.1 + 17.0) * 0.38 - 0.16) * 1.47, 0.004, 0.996);
}

// `occhi`: entro questa distanza dalla visuale svanisce comunque (una fronda proprio davanti agli occhi)
bool mi_copre_da(vec3 p, vec3 visuale, float occhi) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec3 v = chi_gioca.xyz - visuale;
	float l = max(length(v), 0.01);
	vec3 d = v / l, a = p - visuale;
	float t = dot(a, d) / l;                                     // 0 = alla visuale, 1 = a chi gioca
	float r = length(a - d * (t * l)) / max(t, 0.02);            // lo scarto di lato, portato alla distanza di chi gioca
	float q = smoothstep(chi_gioca.w * 1.15, chi_gioca.w * 0.70, r) * smoothstep(0.93, 0.85, t) * step(0.0, t);
	return tr_strappo(max(q, smoothstep(occhi, occhi * 0.5, length(a))), p);
}

bool mi_copre(vec3 p, vec3 visuale) {
	return mi_copre_da(p, visuale, 1.7);
}

// Per le cose grandi (architravi, tetti, petali dell'Arena), che a due metri dagli occhi riempiono lo schermo e il foro non basta: quello che sta fra la
// visuale e chi gioca, a meno di `quanto` metri dalla visuale, svanisce per intero. Ciò che sta accanto a chi gioca, o più in là, resta com'è.
bool mi_copre_grande(vec3 p, vec3 visuale, float quanto) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec3 v = chi_gioca.xyz - visuale, a = p - visuale;
	float t = dot(a, v) / max(dot(v, v), 0.01);
	return tr_strappo(smoothstep(quanto, quanto * 0.55, length(a)) * smoothstep(0.85, 0.60, t), p) || mi_copre(p, visuale);
}

// Per le foglie: fra i bambù la visuale sta dentro le chiome, e il foro tondo mostra chi gioca ma non chi gli sta attorno. Qui si apre tutto quello che copre il cerchio di terra attorno a lui (`lotta.w` metri: pochi
// per chi cammina, tanti per chi combatte) e quello attorno a chi sta colpendo: dove va a cadere, all'altezza della vita, lo sguardo che passa di qui? Se cade nel cerchio, la foglia non c'è. Di lato, dietro e in
// alto il bosco resta com'è, e le ombre anche. Se ne vanno a ciuffi, coll'orlo sfrangiato
// foglia per foglia (`foglia`: il numero di quella, da 0 a 1): una per una e sparse, da lontano erano un retino di puntini; a taglio netto, una siepe potata.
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
	q *= mix(1.3, 1.0, step(0.01, resta));                                                 // 1,3: le ultime se ne vanno prima, sennò ne restano poche appese a niente
	if (q <= 0.004) return false;
	if (q >= 0.996) return true;
	float sorte = tr_grana(p * 1.35 + 3.1) * 0.60 + tr_grana(p * 4.3 + 11.0) * 0.18 + fract(foglia * 7.0) * 0.22;
	return q > clamp((sorte - 0.5) * 1.75 + 0.5, 0.004, 0.996);
}

// Per canne e tronchi: dritti e alti, il foro ne lasciava i mozziconi per aria. Una canna, o un albero, c'è tutto o non c'è: si guarda la pianta dall'alto, e se ne va chi sta davanti a chi gioca, davanti al nemico
// scelto o addosso alla visuale. Il passaggio è stretto (pochi decimetri), sennò un tronco fermo a metà strada resta a brandelli.
float in_mezzo(vec2 a, vec2 v, float largo) {
	float t = dot(a, v) / max(dot(v, v), 0.01);
	return smoothstep(largo, largo * 0.87, length(a - v * t) / max(t, 0.02)) * smoothstep(0.93, 0.89, t) * step(0.0, t);
}
bool mi_copre_canna(vec3 p, vec3 visuale) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec2 a = p.xz - visuale.xz;
	float q = max(in_mezzo(a, chi_gioca.xz - visuale.xz, chi_gioca.w), smoothstep(3.3, 2.9, length(a)));
	if (lotta.y > -900.0) q = max(q, in_mezzo(a, lotta.xz - visuale.xz, 1.7));
	return tr_strappo(q, p);
}
// `piede`: dove sta l'albero (`MODEL_MATRIX[3].xz`)
bool mi_copre_tronco(vec2 piede, vec3 p, vec3 visuale) {
	if (chi_gioca.w <= 0.0 || distance(visuale, da_dove) > 0.3) return false;
	vec2 a = piede - visuale.xz;
	float q = max(in_mezzo(a, chi_gioca.xz - visuale.xz, 2.1), smoothstep(3.9, 3.5, length(a)));
	if (lotta.y > -900.0) q = max(q, in_mezzo(a, lotta.xz - visuale.xz, 1.7));
	return tr_strappo(q, p) || mi_copre(p, visuale);
}

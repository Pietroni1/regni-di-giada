// Come si rompe un obelisco. La mesh è una sola, già tagliata nei suoi pezzi (tools/effetti/spacca.py: UV2.x = il numero del pezzo); qui ogni pezzo va da casa sua al posto dove si ferma,
// in funzione dei secondi passati dalla rottura che lo stacca: niente fisica, niente nodi. Coi secondi che tornano indietro la pietra si ricompone. La stessa mossa è scritta anche in
// obelischi.py (`rompi`), per guardarla senza accendere il gioco: se si cambia qui, si cambia anche là.
const int PEZZI = 24;
const float GRAVITA = 11.5;
uniform vec4 perni[PEZZI];              // il centro del pezzo; w: quale rottura lo stacca (1-4; 5 = cade solo quando la pietra muore), 0 = resta in piedi, -1 = sta per terra da solo e segue il pendio
uniform vec4 arrivi[PEZZI];             // dove si ferma il centro; w: secondi di volo
uniform vec4 giri[PEZZI];               // asse e angolo dell'ultima posa
uniform float sospesi[PEZZI];           // di quanti metri sale chi non cade: la cima, che resta a girare sul moncone finché la voce è viva. Meno di zero: è un petalo, si apre di tanti radianti sul suo perno
uniform float liberi[PEZZI];            // di quanti metri dondola, da ferma, una parte che niente tiene su
uniform vec4 culla = vec4(0.0);         // la pietra sta in bilico sulla punta: quanto pende (x, z) e quanto oscilla per ogni metro in su, e quanto in fretta
uniform float culla_da = 0.86;          // da che altezza in su
instance uniform vec4 rotture = vec4(-1.0);                     // secondi passati da ognuna delle quattro rotture (meno di zero: non ancora)
instance uniform vec4 vita = vec4(-1.0, 99.0, 0.0, 0.0);        // secondi dalla morte, secondi dall'ultimo canto, quanto è ferita (0-1), giro della cima sospesa
instance uniform vec4 posto = vec4(0.0, 0.0, 9.0, 1.0);         // pendenza del terreno (x, z), secondi dall'ultimo colpo, quanto è forte la voce adesso

mat3 obe_gira(vec3 a, float x) {
	float s = sin(x), c = cos(x), o = 1.0 - c;
	return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s),
			vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s),
			vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c));
}

vec3 obe_culla(float y) {
	return vec3(culla.x + culla.z * sin(TIME * culla.w), 0.0, culla.y + 0.7 * culla.z * cos(TIME * culla.w * 0.73 + 1.0)) * max(y - culla_da, 0.0);
}

// Porta il punto p (e la normale n) del pezzo k dov'è adesso. Rende quanto è lontano da casa: 0 al suo posto, 0,3 sospeso, 1 a terra.
float obe_vola(int k, inout vec3 p, inout vec3 n) {
	if (k <= 0) return 0.0;
	vec4 pe = perni[k];
	if (pe.w < 0.0) {
		p.y += dot(pe.xz, posto.xy);
		return 0.0;
	}
	float t = pe.w > 4.5 ? vita.x : rotture[int(pe.w + 0.5) - 1], via = 0.0, fermo = 1.0;
	vec3 c = pe.xyz, bilico = obe_culla(p.y);
	mat3 m = mat3(1.0);
	if (sospesi[k] < 0.0) {
		// un petalo: si apre di scatto, passa oltre, torna; e respira piano
		float q = t > 0.0 ? 1.0 - exp(-3.4 * t) * cos(5.5 * t) : 0.0;
		vec3 asse = normalize(vec3(pe.z, 0.0, -pe.x));
		float apre = -sospesi[k] * q + 0.012 * sin(TIME * 0.8 + float(k) * 1.9);
		t = vita.x;
		if (t > 0.0) fermo = 1.0 - min(t / arrivi[k].w, 1.0);
		m = obe_gira(asse, apre * fermo);
	} else if (sospesi[k] > 0.0) {
		float q = smoothstep(0.0, 1.0, t / 1.1);
		c.y += q * (sospesi[k] + 0.06 * sin(TIME * 0.9));
		m = obe_gira(vec3(0.0, 1.0, 0.0), vita.w * q) * obe_gira(vec3(0.8, 0.0, 0.6), q * 0.05 * sin(TIME * 0.63));
		via = 0.3 * q;
		t = vita.x;
	}
	if (liberi[k] > 0.0) {
		float resta = t > 0.0 ? max(1.0 - 4.0 * t, 0.0) : 1.0, s = float(k);
		c.y += resta * liberi[k] * sin(TIME * (0.62 + 0.09 * s) + s * 1.7);
		m = obe_gira(normalize(vec3(sin(s * 2.1), 0.25, cos(s * 2.1))), resta * liberi[k] * 0.55 * sin(TIME * (0.47 + 0.05 * s) + s * 2.3)) * m;
	}
	if (t > 0.0) {
		float d = arrivi[k].w, f = min(t / d, 1.0), dopo = clamp((t - d) / 0.28, 0.0, 1.0);
		vec3 a = arrivi[k].xyz;
		a.y += dot(a.xz, posto.xy);
		c = mix(c, a, f);
		c.y += 0.5 * GRAVITA * d * d * f * (1.0 - f) + 0.30 * dopo * (1.0 - dopo);              // la parabola, e un rimbalzo piccolo
		mat3 prima = sospesi[k] > 0.0 ? obe_gira(vec3(0.0, 1.0, 0.0), vita.w * (1.0 - f)) : sospesi[k] < 0.0 ? m : mat3(1.0);
		m = obe_gira(giri[k].xyz, giri[k].w * (f + 0.05 * sin(PI * dopo) * (1.0 - dopo))) * prima;
		via = max(via, f);
		bilico *= 1.0 - f;
	}
	p = m * (p - pe.xyz) + c + bilico;
	n = m * n;
	return via;
}

// L'onda del canto: sale per la gola dal basso, in poco meno di un secondo. y: metri da terra, nella pietra ancora intera.
float obe_onda(float y) {
	float t = vita.y;
	if (t > 2.4) return 0.0;
	float d = (y + 0.4 - 7.6 * t) / (0.45 + 0.35 * t);
	return exp(-d * d) * smoothstep(2.4, 1.2, t) + 0.35 * smoothstep(0.0, 0.5, t) * smoothstep(2.4, 0.7, t) * step(y + 0.4, 7.6 * t);
}

// Quando muore la luce se ne va dal basso in alto.
float obe_spenta(float y) {
	return vita.x < 0.0 ? 1.0 : smoothstep(vita.x * 6.5 - 1.6, vita.x * 6.5, y) * exp(-vita.x * 0.8);
}

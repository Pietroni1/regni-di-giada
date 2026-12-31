// La Forgia del Drago Addormentato: quello che hanno in comune le sue materie (forgia, forgia_pavimento, forgia_lava). Serve comune.gdshaderinc prima di questo.

// Le scaglie dei muri: gli stessi numeri con cui le ha posate tools/effetti/sale_forgia.py (passo in alto, quanto scende la punta, quanto è tonda)
const float SC_ALTO = 0.86, SC_PUNTA = 0.60, SC_TONDA = 1.8;

// Il drago dorme e respira: un respiro ogni sette secondi e mezzo, che attraversa la sala da un capo all'altro (due secondi di ritardo). 0 = vuoto, 1 = pieno.
float respiro(vec3 m) {
	float s = 0.5 + 0.5 * sin(TIME * 0.8378 - m.z * 0.045 - m.x * 0.018);
	return s * s * (3.0 - 2.0 * s);
}

// Dove il drago respira. Non dappertutto: due-quattro macchie per parete, larghe quattro-sei metri, ognuna col suo tempo (da sei secondi e mezzo a undici); fra l'una e l'altra le
// scaglie sono chiuse e fredde. (Con la luce attorno a ogni scaglia, di lontano si leggeva una rete.) s = metri lungo la parete (x + z della pianta: vale per tutti i lati, e il
// pavimento che ci si specchia usa la stessa formula) e in alto. x = quanto (1 in mezzo, 0 fuori), y = il suo fiato.
vec2 fiati(vec2 s) {
	vec2 m = vec2(0.0, 0.5);
	float c = floor(s.x / 8.5);
	for (float k = -1.0; k < 1.5; k += 1.0) {
		float i = c + k, a = h21(vec2(i, 3.1)), b = h21(vec2(i, 7.7)), d = h21(vec2(i, 11.3));
		if (d < 0.20) continue;
		float e = length((s - vec2((i + 0.25 + 0.5 * a) * 8.5, mix(1.3, 5.2, b))) * vec2(1.0, 0.90)) / mix(1.8, 3.3, d) + 0.60 * (rum(s * 0.85 + i * 3.0) - 0.5);
		float q = smoothstep(1.05, 0.10, e);
		if (q > m.x) m = vec2(q, 0.5 + 0.5 * sin(TIME * mix(0.57, 0.96, b) + a * 6.2832));
	}
	return m;
}

// Il battito del Cuore, lento: due colpi vicini, poi un lungo silenzio (tre secondi e mezzo in tutto).
float battito() {
	float f = fract(TIME / 3.5) * 3.5;
	return exp(-pow((f - 0.30) / 0.16, 2.0)) + 0.62 * exp(-pow((f - 0.78) / 0.20, 2.0));
}

// Il colore di ciò che scotta: da spento (0) al bianco dorato (1), passando dal rosso cupo e dall'arancio.
vec3 rovente(float t) {
	t = clamp(t, 0.0, 1.0);
	vec3 c = mix(vec3(0.10, 0.006, 0.002), vec3(0.62, 0.070, 0.008), smoothstep(0.02, 0.34, t));
	c = mix(c, vec3(1.05, 0.29, 0.026), smoothstep(0.30, 0.62, t));
	c = mix(c, vec3(1.32, 0.66, 0.135), smoothstep(0.58, 0.84, t));
	return mix(c, vec3(1.50, 1.10, 0.50), smoothstep(0.82, 1.0, t)) * smoothstep(0.0, 0.10, t);
}

// I colori che prende l'acciaio vicino al fuoco: paglia, porpora, viola, blu.
vec3 rinvenuto(vec3 base, float t) {
	vec3 c = mix(base, vec3(0.34, 0.235, 0.105), smoothstep(0.22, 0.40, t));
	c = mix(c, vec3(0.255, 0.085, 0.090), smoothstep(0.40, 0.54, t));
	c = mix(c, vec3(0.145, 0.070, 0.230), smoothstep(0.52, 0.66, t));
	return mix(c, vec3(0.045, 0.105, 0.300), smoothstep(0.66, 0.86, t));
}

// Un lume finto, dipinto nel materiale: quanto rischiara il punto p con la normale n (tutt'e due nelle coordinate del pezzo, in metri).
float lume(vec3 p, vec3 n, vec3 dove, float portata) {
	vec3 a = dove - p;
	float d = length(a), q = clamp(1.0 - d / portata, 0.0, 1.0);
	return max(dot(n, a / max(d, 0.001)) * 0.88 + 0.12, 0.0) * q * q * 2.4 / (0.55 + d * d);
}
// Lo stesso per una cosa lunga e in piedi (una colata): fra le quote y0 e y1.
float lume_lungo(vec3 p, vec3 n, vec3 piede, float y0, float y1, float portata) {
	return lume(p, n, vec3(piede.x, clamp(p.y, y0, y1), piede.z), portata);
}

float tremola(float seme) {
	return 0.90 + 0.06 * sin(TIME * 7.3 + seme * 17.0) + 0.04 * sin(TIME * 12.9 + seme * 41.0);
}

// I lumi delle sale, per chi non ne porta uno suo: il pavimento, gli arredi, gli ostacoli. Torce, colate, crogioli, il focolare, la luna: li mette sale_forgia.gd, una fila per ala.
uniform int quanti_lumi = 0;
uniform vec4 lumi_dove[64];         // dove (metri della pianta); w = quanto è forte
uniform vec4 lumi_come[64];         // il colore (lineare); a = fin dove arriva

// Quanto rischiarano il punto p (metri della pianta) con la normale n; v = verso chi guarda. `lucido` è lo specchio dei lumi sulla superficie (normale ns): lungo e sfumato, come sulla pietra unta.
vec3 lumi_sala(vec3 p, vec3 n, vec3 ns, vec3 v, float ruvido, out vec3 lucido) {
	vec3 l = vec3(0.0);
	float punta = mix(120.0, 14.0, ruvido);
	lucido = vec3(0.0);
	for (int i = 0; i < quanti_lumi; i++) {
		vec3 a = lumi_dove[i].xyz - p;
		float d2 = dot(a, a), fino = lumi_come[i].a;
		if (d2 > fino * fino) continue;
		float d = sqrt(d2), q = 1.0 - d / fino, f = lumi_dove[i].w * q * q * tremola(fract(float(i) * 0.371));
		a /= max(d, 0.001);
		l += lumi_come[i].rgb * f * max(dot(n, a) * 0.86 + 0.14, 0.0) * 1.5 / (1.0 + 0.30 * d2);
		lucido += lumi_come[i].rgb * f * pow(max(dot(ns, normalize(a + v)), 0.0), punta);
	}
	return l;
}

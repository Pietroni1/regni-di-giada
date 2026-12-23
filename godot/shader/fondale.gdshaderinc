// Quanta acqua c'è sopra il terreno in un punto, dalla griglia delle altezze (la passa Mondo.passa_quote), e le onde da
// una texture di rilievo che scorre. Non si usa la profondità della scena: dove non è disponibile vale zero e la riva
// tornava un taglio netto.
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform vec2 quote_origine = vec2(-300.0);      // angolo della griglia (metri)
uniform float quote_passo = 2.0;                // metri fra due campioni
uniform float quote_lato = 301.0;               // campioni per lato
uniform sampler2D onde : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

float fondale(vec3 p) {
	vec2 q = ((p.xz - quote_origine) / quote_passo + 0.5) / quote_lato;
	vec2 dentro = step(vec2(0.0), q) * step(q, vec2(1.0));
	return mix(20.0, p.y - texture(altezze, q).r, dentro.x * dentro.y);
}

vec2 increspatura(vec2 uv) { return texture(onde, uv).rg * 2.0 - 1.0; }

// tre strati di onde che si incrociano; `fini` = quanto contano le increspature minute (0 da lontano)
vec3 pelo_acqua(vec2 p, float t, float forza, float fini) {
	p -= quote_origine;          // numeri piccoli anche nelle mappe lontane (a 10000 m dall'origine il rumore si sgrana)
	vec2 w = increspatura(p / 13.0 + t * vec2(0.011, 0.016)) + increspatura(p.yx / 7.1 + t * vec2(-0.019, 0.008)) * 0.8;
	w += increspatura(p / 2.7 + t * vec2(0.035, -0.028)) * 0.55 * fini;
	return normalize(vec3(w.x * forza, 1.0, w.y * forza));
}

float f21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float macchie(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(f21(i), f21(i + vec2(1.0, 0.0)), f.x), mix(f21(i + vec2(0.0, 1.0)), f21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// la schiuma: una riga a riva che avanza e si ritira, rotta dalle macchie, e una seconda più rada poco più in là
float schiuma_riva(vec2 p, float acqua, float t) {
	p -= quote_origine;
	float grana = macchie(p * 1.9 + t * 0.12) * 0.55 + macchie(p * 6.1 - t * 0.2) * 0.45;
	float marea = 0.085 + 0.045 * sin(t * 0.8 + macchie(p * 0.15) * 12.0);
	float riga = smoothstep(marea + 0.05, marea - 0.03, acqua) * smoothstep(0.0, 0.03, acqua);
	float seconda = smoothstep(0.06, 0.0, abs(acqua - marea * 2.7)) * 0.6;
	return max(riga * smoothstep(0.28, 0.62, grana), seconda * smoothstep(0.48, 0.72, grana));
}

// le stelle capovolte: puntini fissi nel riflesso, che tremolano appena
vec3 stelle_riflesse(vec3 r, float t) {
	vec2 su = r.xz / (abs(r.y) + 0.22) * 22.0;
	vec2 cella = floor(su);
	float c = f21(cella);
	vec2 dentro = fract(su) - 0.5 - (vec2(f21(cella + 3.1), f21(cella + 7.7)) - 0.5) * 0.6;
	return vec3(0.85, 0.92, 1.0) * step(0.93, c) * smoothstep(0.16, 0.0, length(dentro)) * (0.6 + 0.4 * sin(t * (1.0 + c * 3.0) + c * 40.0));
}

// Quello che hanno in comune le auree di classe (fx_aura) e quelle che si scelgono (fx_aura_scelte): come nascono, come arrivano le lingue della vampata, il fuoco fatto col pennello e di che colore è.
// I numeri di chi le porta li manda aura_via.gd (`_segna`), gli stessi per tutte.
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"

uniform vec3 colore : source_color = vec3(1.0, 0.3, 0.1);          // quello che arde, col colore della sua classe
uniform float scelta = 0.0;                                         // 1: il colore l'ha scelto chi gioca, e i suoi tre gradi li ha già fatti AuraVia._gradi
uniform vec3 mezzo : source_color = vec3(0.6, 0.2, 0.05);
uniform vec3 rovente : source_color = vec3(1.0, 0.7, 0.3);
global uniform float notte;
instance uniform vec4 stato = vec4(0.0);          // il suo tempo, quanto è preso a combattere, e di quanto resta indietro quando si corre
instance uniform vec2 pende = vec2(0.0);           // il suolo sotto: di quanto sale andando a destra e avanti (le lingue escono da lì, non da un piano)
instance uniform float nata = 1.0;                // 0 ancora nel petto, 1 al suo posto
instance uniform float vampa = 0.0;               // appena accesa: un giro di lingue vere divampa da terra e si allarga, 1 → 0

float sboccia(float x) { x = clamp(x, 0.0, 1.0) - 1.0; return 1.0 + 2.2 * x * x * x + 1.2 * x * x; }          // va un poco oltre e torna

// Quanto scotta → colore. I colori di classe passano da pn_brace, che ne fa otto in tutto il gioco; quelli scelti da chi gioca lì dentro si confonderebbero (la brace diventa sangue, la giada osso vecchio).
vec3 au_brace(float calore_) {
	if (scelta < 0.5) return pn_brace(colore, calore_);
	float q = floor(clamp(calore_, 0.0, 1.0) * 7.0 + 0.5) / 7.0;
	vec3 nero = mezzo * 0.05 + vec3(0.009, 0.007, 0.006), tizzone = mezzo * 0.30;
	return q < 0.35 ? mix(nero, tizzone, q / 0.35) : q < 0.7 ? mix(tizzone, mezzo, (q - 0.35) / 0.35) : mix(mezzo, rovente, (q - 0.7) / 0.3);
}

// Una lingua della vampata, `k` quale delle quattordici e `uv2y` quale delle sue quattro: dove sta il suo punto, il suo seme e da quanto è partita.
vec3 au_vampata(float k, float uv2y, vec2 uv, vec3 occhio, out float s, out float via) {
	via = 1.0 - vampa;
	s = k * 2.7 + 1.3 + uv2y * 31.0;
	float an = (k + 1.1 * pn_h(s)) / 14.0 * 6.28318 + via * 0.7, alta = (0.38 + 1.15 * pn_h(s + 2.0) * pn_h(s + 2.0)) * smoothstep(0.0, 0.16, via) * smoothstep(1.0, 0.45, via) * step(0.001, vampa);
	vec3 f4 = vec3(sin(an), 0.0, cos(an)), p = f4 * (0.45 + 1.35 * sqrt(via) + 0.60 * pn_h(s + 5.0)), lato = cross(vec3(0.0, 1.0, 0.0), occhio - p);
	lato /= max(length(lato), 0.001);
	return p + lato * (uv.x * alta * 0.25) + vec3(0.0, uv.y * alta - 0.05 + dot(p.xz, pende), 0.0) + f4 * 0.35 * uv.y * uv.y * alta;
}

// Il fuoco: `cosa_` 1 la fiamma che resta indietro, 2 una lingua che sale da terra, 4 della vampata, 5 su un oggetto. `preso`: quanto si combatte (nella vampata, da quanto è partita). `nera_`: 1 è inchiostro.
// Falso: lì non c'è niente.
bool au_fuoco(int cosa_, vec2 uv, float seme_, float tempo, float preso, float nera_, out vec3 luce) {
	// quella che resta indietro si sfila: lungo il giro gli strappi corrono via, e sono righe e non campiture
	float v = uv.y, righe = pn_rr(vec2(uv.x * 5.5 + seme_, v * 2.2 - tempo * 2.6)) * 0.6 + pn_rr(vec2(uv.x * 13.0 - seme_, v * 4.0 - tempo * 4.4)) * 0.4;
	float x = uv.x * 1.06 / (cosa_ == 1 || cosa_ == 5 ? 1.0 : cosa_ == 2 ? mix(0.34, 0.78, smoothstep(0.02, 0.42, v)) - 0.34 * v : 0.80 - 0.34 * v);
	float calore, c = pn_fiamma(vec2(x, v), seme_ * 0.37, tempo * (cosa_ == 2 ? 0.62 : 1.0), cosa_ == 4 ? 0.9 * preso * preso : 0.24 * (1.0 - preso), calore);
	luce = vec3(0.0);
	if (c < 0.5 || (cosa_ == 1 && righe < 0.30 + 0.36 * v) || (cosa_ == 2 && righe < 0.34 - 0.20 * v)) return false;          // (il velo nero è fatto di fili: pieno, sul pendio erano pilastri)
	if ((cosa_ == 2 || cosa_ == 4) && pn_rr(vec2(uv.x * 3.4 + seme_, v * 7.0 - tempo * 0.9)) > 0.10 + (cosa_ == 4 ? 1.7 : 3.0) * v) return false;          // al piede è a brandelli: tagliato dritto era una tenda, tondo un pallone

	// il fuoco d'ombra è inchiostro: il colore gli sta solo sull'orlo e in qualche filo
	float acceso = calore * (0.66 + 0.62 * righe) - 0.10 * v + (cosa_ >= 4 ? 0.46 * pow(1.0 - v, 2.0) * smoothstep(0.35, 0.75, righe) - 0.16 * v : 0.0), buio = 0.04 + 0.62 * smoothstep(0.60, 0.82, righe) * smoothstep(0.22, 0.5, calore) + 0.55 * smoothstep(0.92, 0.55, c);
	calore = mix(acceso, buio, nera_);
	calore = clamp(calore * (0.92 + 0.30 * (cosa_ == 4 ? 0.0 : preso)), 0.0, 1.0);
	if (cosa_ == 1) calore = mix(0.06, min(calore, 0.78), smoothstep(0.44, 0.60, righe));          // (fili neri e fili accesi: tutta d'un verde, era un nastro di plastica)
	luce = nera_ > 0.5 && calore < 0.22 ? vec3(0.0035, 0.0028, 0.0045) : au_brace(calore) * mix(1.05, 0.80, nera_);
	return true;
}

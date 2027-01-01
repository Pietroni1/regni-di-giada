shader_type spatial;
// Le stoffe dei morti velati e degli stendardi (1 gennaio): come creatura_antica_orli.gdshader (due facce, l'orlo se ne va a brandelli), e in più pendono. Chi sta sospeso si muove per quello che gli resta
// indietro: il client (Ombre.Sciolta) dice di quanto, un pezzo per volta (`tira`), e ogni punto lo segue quanto è sciolto.
//   UV.x  0 legato … 1 in fondo: segue `tira` tutto       UV.y  0 stoffa intera … 1 qui lo strappo se l'è presa
//   UV.x da 2 a 3: non è stoffa, è quello che cola (sabbia, acqua, spore): granelli che scendono; lì UV.y è quanto sono radi (0 fitti … 1 niente)
// Ossa, corde, maschere hanno (0, 0): stanno nella stessa mesh, ferme e intere. Materie e trame: creatura_antica.gdshaderinc.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shader/creatura_antica.gdshaderinc"
uniform float strappi = 0.45;                  // quanto è a brandelli: 0 intero … 1 metà se n'è andata
uniform float sventola = 0.02;                 // quanto trema in fondo, in metri
uniform float svelto = 1.0;                    // … e quanto in fretta: 1 nell'aria, 0.4 come sott'acqua, 3 nel vento
uniform float marcio = 0.0;                    // quanto annerisce verso il fondo: dove la stoffa ha toccato terra, acqua, cenere
uniform float cade = 0.8;                      // metri al secondo di quello che cola
uniform float lune = 0.0;                      // le fasi della luna ricamate in giro all'orlo (Lian): quante, a che altezza, quanto grandi
uniform float lune_su = 0.24;
uniform float lune_grandi = 0.060;
uniform vec3 stemma = vec3(0.0);                // lo stemma dipinto sul telo degli stendardi: dov'è il suo mezzo (x, y) e quanto è grande; 0 niente
uniform float rovescio = 0.45;                 // quanta luce prende il dentro: una veste è buia, un telo no
uniform vec3 arde : source_color = vec3(0.0);  // la brace che corre ancora negli orli bruciati, quando la figura è sveglia
instance uniform vec3 tira = vec3(0.0);        // di quanto è rimasto indietro chi è sciolto del tutto, in metri della forma
varying flat float cola;

void vertex() {
	qui = VERTEX;
	dritto = NORMAL;
	dati = COLOR;
	rete = UV;
	ha_rete = 0.0;
	cola = step(1.5, UV.x);
	float pende = UV.x - 2.0 * cola, t = TIME * svelto, ph = fase * 6.283;
	VERTEX += tira * pende + vec3(sin(t * 2.1 + qui.y * 5.0 + qui.z * 6.0 + ph), 0.3 * sin(t * 2.9 + qui.x * 7.0 + ph), cos(t * 1.7 + qui.y * 4.0 + qui.x * 6.0 + ph)) * sventola * pende;
}

void fragment() {
	vec3 a, s; float o, l, orlo = 0.0, brucia = 0.0;
	if (cola > 0.5) {
		vec2 c = floor(qui.xz * fitto);
		if (h31(vec3(c.x, floor((qui.y + TIME * cade * (0.7 + 0.6 * h21(c))) * fitto), c.y)) < rete.y) discard;
	} else if (rete.y > 0.0) {
		// la forma dello strappo è liscia, come in creatura_antica_orli: lingue lunghe in giù, e in punta ancora sfilacciate
		vec3 r = qui * fitto / 100.0;
		float fine = 1.0 - strappi * 1.25 * max(0.62 * rum3(r * vec3(26.0, 4.0, 26.0) + 5.0) + 0.38 * rum3(r * vec3(70.0, 22.0, 70.0) + 11.0) - 0.16, 0.0) - 0.02 * strappi;
		if (rete.y > fine) discard;
		orlo = smoothstep(0.10, 0.0, fine - rete.y);          // bruciata e scura attorno a dove manca
		brucia = step(fine - rete.y, 0.07) * step(0.42, h31(floor(qui * fitto) + floor(TIME * 4.0 + fase * 7.0))) * smoothstep(0.35, 0.60, rum3(qui * 5.0 + vec3(0.0, -TIME * 0.5, fase * 9.0)));
	}
	dipinta(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), a, s, o, l);
	if (lune > 0.0 && cola < 0.5 && dati.g > 0.5 && dati.a > 0.5) {
		vec3 q = (floor(qui * fitto) + 0.5) / fitto;
		float giro = atan(q.x, q.z + 0.1) / 6.28318 * lune, quale = floor(giro), r = lune_grandi;
		vec2 p = vec2((fract(giro) - 0.5) * 6.28318 / lune * length(vec2(q.x, q.z + 0.1)), q.y - lune_su);
		float eta = fract((quale + 0.5) / lune), bordo = sqrt(max(r * r - p.y * p.y, 0.0)) * cos(eta * 6.28318), filo = length(p);          // nuova davanti, piena dietro
		bool chiara = filo < r && (eta < 0.5 ? p.x > bordo : p.x < -bordo);
		if ((chiara || abs(filo - r) < 0.006) && h31(floor(qui * fitto) + 3.0) > 0.16) a = mix(a, terra(seconda.rgb) * mix(0.14, 1.0, o) * (0.55 + 0.35 * h31(floor(qui * fitto * 0.5))), chiara ? 0.85 : 0.5);
	}
	if (stemma.z > 0.0 && dati.g > 0.5 && dati.a > 0.5) {
		// la ruota delle nove lame, una per capitano, attorno a un posto vuoto: la tinta è rimasta dove la tela non si piega
		vec2 p = ((floor(qui.xy * fitto) + 0.5) / fitto - stemma.xy) / stemma.z;
		float r = length(p), lato = abs(r * sin((fract(atan(p.x, p.y) / 6.28318 * 9.0 + 0.5) - 0.5) * 6.28318 / 9.0));
		bool lama = r > 0.34 && lato < min(0.078, (1.0 - r) * 0.42) || abs(r - 0.52) < 0.030 && lato < 0.130 || abs(r - 0.21) < 0.045;
		if (lama && fbm3(qui * vec3(9.0, 6.0, 9.0) + 2.0) + 0.16 * (h31(floor(qui * fitto) + 3.0) - 0.5) < 0.64) a = mix(a, terra(seconda.rgb) * mix(0.14, 1.0, o) * (0.50 + 0.45 * h31(floor(qui * fitto * 0.5) + 5.0)), 0.82);
	}
	if (marcio > 0.0 && cola < 0.5) orlo = max(orlo, marcio * smoothstep(0.10, 0.95, rete.x + 0.5 * (fbm3((floor(qui * fitto) + 0.5) / 100.0 * vec3(19.0, 8.0, 19.0)) - 0.5)));
	ALBEDO = a * mix(1.0, 0.25, orlo) * (FRONT_FACING ? 1.0 : rovescio);
	EMISSION = s * (1.0 - orlo) * mix(1.0, 0.30, cola) + arde * brucia * desta * mix(0.55, 1.0, notte);          // quello che è già caduto si raffredda
	ROUGHNESS = 0.92;
	SPECULAR = l * 0.5;
	AO = mix(0.45, 1.0, o);
	AO_LIGHT_AFFECT = 0.5;
}

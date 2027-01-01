shader_type spatial;
// Il Micelio e il Fiore di Luna (funghi.gd): la materia delle creature antiche, più le spaccature che si aprono quando si destano o colpiscono. UV: di quanto si sposta quel punto, di lato e in alto,
// in metri della forma (lo scrive tools/effetti/creature_funghi.py: le labbra vanno in fuori, la brace in fondo resta dov'è). Dove la terza materia fa luce è brace: carbone a grumi, col fuoco nelle
// fessure fra l'uno e l'altro, più larghe dove R dice che scotta di più. Il legno attorno è già carbone anche lui: nero, a quadrelli, e quando lui si desta il fuoco ci corre dentro (carbone).
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shader/creatura_antica.gdshaderinc"
uniform vec3 orlo = vec3(1.15, 0.55, 0.40);    // di che tinta è la brace dove si sta spegnendo (moltiplica il suo colore)
const float CROSTA = 15.0;                     // quanti grumi di carbone al metro
uniform float cova = 0.0;                      // 0 grumi di carbone; verso 1 una luce sola, più viva in mezzo: dietro una fessura stretta due crepe accese sembrano due occhi
uniform float carbone = 1.0;                   // 1 il legno che brucia da dentro; 0 la pelle: niente quadrelli, solo un riflesso sulla sua grana
uniform float cerchi = 0.0;                    // le stagioni del fungo laccato: fasce attorno all'asse (y) della forma, quante al metro; dove B è alto il fungo è giovane, pallido come la seconda materia, a 1 è legno nudo e osso
instance uniform float apre = 0.0;             // 0 chiuse … 1 aperte (un po' di più nel colpo)
varying float vicino;                          // quanto si è vicini a una spaccatura

void vertex() {
	qui = VERTEX;
	dritto = NORMAL;
	dati = COLOR;
	rete = vec2(0.0);
	ha_rete = 0.0;
	VERTEX.xy += UV * apre;
	vicino = min(length(UV) * 32.0, 1.0);
}

void fragment() {
	vec3 a, s; float o, l;
	dipinta(clamp(dot(NORMAL, VIEW), 0.0, 1.0), a, s, o, l);
	float brace = step(dati.a, 0.5) * step(0.01, terza_com.z);
	if (brace > 0.5) {
		vec2 u = (floor(piano(qui, normalize(dritto)) * fitto * 1.5) + 0.5) / (fitto * 1.5);
		float uguale = max(cova, smoothstep(0.7, 1.6, length(fwidth(qui)) * fitto));          // anche da lontano i grumi non si contano più
		float viva = mix(smoothstep(0.06 + 0.40 * dati.r, 0.0, celle(u * CROSTA + 3.7).x), 0.78, uguale) * (0.30 + 0.85 * dati.r) + 0.30 * smoothstep(0.55, 1.0, dati.r) * rum3(floor(qui * fitto * 1.5) * 0.31);
		viva = floor(clamp(viva, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
		s *= mix(orlo, vec3(1.0), viva) * (0.04 + 1.20 * viva * viva);
		a *= mix(0.25, 1.0, viva);
	}
	float bordo = (1.0 - brace) * vicino * vicino * step(0.01, terza_com.z);
	if (bordo > 0.01) {
		vec2 u = (floor(piano(qui, normalize(dritto)) * fitto * 1.5) + 0.5) / (fitto * 1.5);
		float corre = smoothstep(0.16, 0.03, celle(u * CROSTA * 0.9 + 9.1).x) * smoothstep(0.15, 0.9, bordo) * carbone;
		s += pow(terza.rgb, vec3(1.45)) * terza_com.z * apre * mix(0.55, 1.0, notte) * mix(orlo, vec3(1.0), 0.3) * (0.55 * corre + 1.6 * bordo * a);
		a *= mix(1.0, 0.28, bordo * carbone);
	}
	if (cerchi > 0.0 && dati.g > 0.5 && dati.a > 0.5) {
		vec3 q = (floor(qui * fitto) + 0.5) / fitto;
		float f = fract(length(q.xz) * cerchi + 1.6 * rum3(q * 2.6) + 0.20 * rum3(q * 14.0));
		a *= mix(0.40, 1.25, f) * mix(0.35, 1.0, step(0.14, f));
		float fibra = 0.55 * rum3(q * vec3(44.0, 7.0, 44.0)) + 0.45 * rum3(q * 15.0);
		a = mix(a, seconda.rgb * mix(0.27, 0.46, smoothstep(0.88, 0.98, dati.b)) * (0.28 + 1.15 * fibra) * (0.22 + 0.78 * o), smoothstep(0.45, 0.75, dati.b + 0.25 * (rum3(q * 11.0) - 0.5)));
	}
	ALBEDO = a * mix(1.0, mix(0.10, 1.0, desta), brace);          // chi dorme ha in fondo solo carbone
	EMISSION = s;
	METALLIC = 0.0;
	ROUGHNESS = mix(0.90, 0.55, clamp(l * 2.5, 0.0, 1.0));
	SPECULAR = l;
	AO = mix(0.45, 1.0, o);
	AO_LIGHT_AFFECT = 0.5;
}

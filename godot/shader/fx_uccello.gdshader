shader_type spatial;
// Gli uccelli delle anime (anime.gd; le forme: tools/effetti/anime.py): l'airone di luce e le gru di carta. Becco verso +z, ali lungo x: si piegano alla spalla e al polso, come nei corvi
// (corvo.gdshader), e la punta arriva sempre un attimo dopo. `carta` 1: facce piane, carta stampata a onde sull'orlo delle ali, e il rosso di dietro. `plana` 0-1: ali ferme.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shader/comune.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.92, 0.95, 1.0);
uniform vec3 scuro : source_color = vec3(0.20, 0.28, 0.46);
uniform vec3 acceso : source_color = vec3(0.62, 0.82, 1.0);
uniform float carta = 0.0;
uniform float battito = 9.0;
uniform float ampiezza = 0.55;
uniform float plana = 0.0;
uniform float spalla = 0.09;
uniform float polso = 0.52;
uniform float inizio = 0.0;
uniform float fase = 0.0;
varying vec3 pm;

void vertex() {
	vec3 v = VERTEX, n = NORMAL;
	pm = v;
	float w = TIME * battito + inizio, l = abs(v.x) - spalla, lato = sign(v.x);
	if (l > 0.0) {
		float a1 = mix((sin(w) + 0.22) * ampiezza, 0.14, plana), a2 = mix(sin(w - 1.1) * ampiezza * 0.9 - 0.10, 0.02, plana) + a1;
		if (carta > 0.5) a2 = a1;
		float dentro = min(l, polso), fuori = max(l - polso, 0.0), a = l > polso ? a2 : a1;
		v.x = lato * (spalla + cos(a1) * dentro + cos(a2) * fuori) - lato * sin(a) * v.y;
		v.y = sin(a1) * dentro + sin(a2) * fuori + cos(a) * v.y;
		n = vec3(n.x * cos(a) - lato * n.y * sin(a), n.y * cos(a) + lato * n.x * sin(a), n.z);
	}
	v.y -= sin(w - 0.4) * 0.05 * (1.0 - plana);
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	float k = rum3(pm * 9.0) * 0.65 + rum3(pm * 23.0) * 0.35, muore = fase * 1.1;
	if (k < muore) discard;
	vec3 N = normalize(NORMAL);
	float su = 0.5 + 0.5 * dot(N, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
	float orlo = pow(1.0 - clamp(abs(dot(N, normalize(VIEW))), 0.0, 1.0), 2.2);
	vec3 c;
	if (carta > 0.5) {
		c = mix(colore, scuro, step(0.5, COLOR.b));
		// le onde stampate, dall'orlo dietro delle ali fino a un terzo
		vec2 q = vec2(pm.x * 9.0, pm.z * 13.0 + 20.0);
		float s = 9.0;
		for (int r = 0; r < 2; r++) {
			float riga = floor(q.y) - float(r);
			vec2 d = vec2(fract(q.x + 0.5 * mod(riga, 2.0)) - 0.5, (q.y - riga) * 0.55);
			if (length(d) < 0.56) { s = length(d); break; }
		}
		float onde = step(0.30, abs(pm.x)) * step(pm.z, -0.05 - 0.05 * abs(pm.x)) * step(COLOR.b, 0.5);
		c = mix(c, scuro, onde * (1.0 - smoothstep(0.035, 0.06, abs(fract(s * 5.4) - 0.5) * 0.36)));
		c *= (0.46 + 0.50 * COLOR.r) * (0.72 + 0.42 * su);
		c += acceso * orlo * 0.10;
	} else {
		c = mix(colore, scuro, clamp(COLOR.b, 0.0, 1.0)) * (0.40 + 0.60 * COLOR.r) * (0.58 + 0.55 * su);
		c = mix(c, vec3(1.0, 0.70, 0.24), step(0.66, pm.z));                  // il becco
		c += acceso * (orlo * 0.75 + 0.10);
		c = mix(c, vec3(1.0, 0.86, 0.30) * 1.5, step(COLOR.g, 0.5));
	}
	c += acceso * 1.7 * (1.0 - smoothstep(muore, muore + 0.12, k)) * step(0.001, fase);
	ALBEDO = c;
}

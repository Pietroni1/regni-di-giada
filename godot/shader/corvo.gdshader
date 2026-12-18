shader_type spatial;
// Uccelli e pipistrelli d'ambiente (corvi.gd): sagome scure che battono le ali. Con `orbita` girano da soli attorno al
// centro dell'istanza (INSTANCE_CUSTOM: fase, raggio, velocità col verso, sali-scendi): niente conti sul processore.
// UV.x = quanto il vertice sta verso la punta dell'ala. `solo_notte`: i pipistrelli escono col buio (uniforme `notte`).
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 colore : source_color = vec3(0.03, 0.03, 0.04);
uniform bool orbita = true;
uniform float battito = 9.0;
uniform float ampiezza = 0.32;
uniform bool solo_notte = false;
uniform float fase_libera = 0.0;
global uniform float notte;

void vertex() {
	float fase = orbita ? INSTANCE_CUSTOM.x : fase_libera;
	float b = sin(TIME * battito * (0.8 + 0.4 * fract(fase * 7.0)) + fase * 40.0);
	float plana = orbita ? smoothstep(0.5, 0.85, sin(TIME * 0.33 + fase * 20.0)) : 0.0;     // ogni tanto planano ad ali ferme
	vec3 v = VERTEX;
	v.y += UV.x * mix(b * ampiezza, ampiezza * 0.3, plana);
	v.x *= 1.0 - UV.x * 0.18 * abs(b) * (1.0 - plana);
	if (solo_notte) v *= smoothstep(0.35, 0.7, notte);
	if (orbita) {
		float raggio = INSTANCE_CUSTOM.y;
		float vel = INSTANCE_CUSTOM.z;
		float a = TIME * vel + fase * 6.2832;
		vec3 avanti = vec3(-sin(a), 0.0, cos(a)) * sign(vel);
		vec3 lato = vec3(avanti.z, 0.0, -avanti.x);
		float su = sin(TIME * 0.4 + fase * 11.0) * INSTANCE_CUSTOM.w;
		// in virata si inclinano verso il centro
		vec3 alto = normalize(vec3(0.0, 1.0, 0.0) - vec3(cos(a), 0.0, sin(a)) * 0.35);
		v = lato * v.x + alto * v.y + avanti * v.z + vec3(cos(a) * raggio, su, sin(a) * raggio);
	}
	VERTEX = v;
}

void fragment() {
	ALBEDO = colore;
}

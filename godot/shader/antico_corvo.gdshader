shader_type spatial;
// I corvi nello stile antico: prende il posto di corvo.gdshader (Antico.RIFATTI) coi suoi stessi parametri e lo stesso volo. Le penne sono dipinte una per una, nere, col lustro freddo solo dove
// piglia la luce; gli orli di quelli che combattono covano. (Passando dal traduttore erano sagome grigie e piatte.)
// Corvi e pipistrelli (corvi.gd, forme di tools/effetti/corvi.py). Con `orbita` girano da soli attorno al centro dell'istanza (INSTANCE_CUSTOM: fase, raggio,
// velocità col verso, sali-scendi): niente conti sul processore. Le ali si piegano in due punti, alla spalla e al polso, e la punta arriva sempre un attimo dopo.
// Con `posato` l'uccello sta fermo e gira la testa a scatti, come fanno i corvi. `solo_notte`: i pipistrelli escono col buio (uniforme `notte`).
render_mode cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled;
#include "res://shader/fx_pennello.gdshaderinc"
#include "res://shader/pelli_antiche.gdshaderinc"
uniform vec3 colore : source_color = vec3(0.13, 0.13, 0.16);
uniform vec3 riflesso : source_color = vec3(0.30, 0.38, 0.62);      // il lustro delle penne, di striscio
uniform bool orbita = true;
uniform bool posato = false;
uniform float battito = 9.0;
uniform float ampiezza = 0.62;                                      // radianti alla spalla
uniform float traspare = 0.0;                                       // la membrana dei pipistrelli contro la luna
uniform bool solo_notte = false;
uniform float fase_libera = 0.0;
uniform vec3 acceso : source_color = vec3(0.0);                     // quelli che combattono (anime.gd): gli orli delle penne ardono, sennò al buio di una cripta un corvo nero non c'è
global uniform float notte;
const float SPALLA = 0.05, POLSO = 0.34;                            // metri dal mezzo del corpo, e dalla spalla

float sorte(float k, float s) { return fract(sin(k * 12.9898 + s * 78.233) * 43758.5453); }

varying vec3 posto;          // dove sta il punto nel corvo fermo, in metri

void vertex() {
	vec3 v = VERTEX, n = NORMAL;
	posto = VERTEX;
	if (posato) {
		float s = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.137, 0.271, 0.093)));
		float t = TIME * (0.45 + 0.3 * s) + s * 37.0, k = floor(t), f = smoothstep(0.0, 0.14, fract(t));
		float a = (mix(sorte(k, s), sorte(k + 1.0, s), f) * 2.0 - 1.0) * 1.15 * smoothstep(0.235, 0.300, v.y);
		float china = (mix(sorte(k, s + 0.4), sorte(k + 1.0, s + 0.4), f) - 0.6) * 0.5 * smoothstep(0.235, 0.300, v.y);
		vec3 q = v - vec3(0.0, 0.285, 0.098);
		q.yz = vec2(q.y * cos(china) - q.z * sin(china), q.y * sin(china) + q.z * cos(china));
		q.xz = vec2(q.x * cos(a) + q.z * sin(a), q.z * cos(a) - q.x * sin(a));
		v = mix(v, q + vec3(0.0, 0.285, 0.098), step(0.2351, v.y));
		n.xz = vec2(n.x * cos(a) + n.z * sin(a), n.z * cos(a) - n.x * sin(a));
	} else {
		float fase = orbita ? INSTANCE_CUSTOM.x : fase_libera;
		float w = TIME * battito * (0.8 + 0.4 * fract(fase * 7.0)) + fase * 40.0;
		float plana = orbita ? smoothstep(0.5, 0.85, sin(TIME * 0.33 + fase * 20.0)) : 0.0;     // ogni tanto planano ad ali ferme
		float l = abs(v.x) - SPALLA, lato = sign(v.x);
		if (l > 0.0) {
			float a1 = mix((sin(w) + 0.25) * ampiezza, 0.20, plana), a2 = mix(sin(w - 1.15) * ampiezza * 0.9 - 0.12, -0.05, plana) + a1;
			float dentro = min(l, POLSO), fuori = max(l - POLSO, 0.0), a = l > POLSO ? a2 : a1;
			v.x = lato * (SPALLA + cos(a1) * dentro + cos(a2) * fuori) - lato * sin(a) * v.y;
			v.y = sin(a1) * dentro + sin(a2) * fuori + cos(a) * v.y;
			n = vec3(n.x * cos(a) - lato * n.y * sin(a), n.y * cos(a) + lato * n.x * sin(a), n.z);
		}
		v.y -= sin(w - 0.4) * 0.035 * (1.0 - plana);                                            // il corpo sale quando l'ala scende
		if (solo_notte) v *= smoothstep(0.35, 0.7, notte);
		if (orbita) {
			float raggio = INSTANCE_CUSTOM.y, vel = INSTANCE_CUSTOM.z, a = TIME * vel + fase * 6.2832;
			vec3 avanti = vec3(-sin(a), 0.0, cos(a)) * sign(vel), su = normalize(vec3(0.0, 1.0, 0.0) - vec3(cos(a), 0.0, sin(a)) * 0.35);          // in virata si inclinano verso il centro
			vec3 fianco = normalize(cross(su, avanti));
			v = fianco * v.x + su * v.y + avanti * v.z + vec3(cos(a) * raggio, sin(TIME * 0.4 + fase * 11.0) * INSTANCE_CUSTOM.w, sin(a) * raggio);
			n = fianco * n.x + su * n.y + avanti * n.z;
		}
	}
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	float ala = abs(posto.x) - SPALLA, striscio = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), passo = fwidth(posto.x) + fwidth(posto.z), vicino = 1.0 - smoothstep(0.006, 0.020, passo);
	// le penne lunghe corrono verso la coda, aperte a ventaglio in punta; sul corpo sono squame
	float penna = ala > 0.0 ? (ala + posto.z * 0.45 * smoothstep(0.05, 0.5, ala)) * 17.0 : posto.x * 46.0, quale = floor(penna), d = abs(fract(penna) - 0.5) * 2.0;
	float file = posto.z * (ala > 0.0 ? 9.0 : 21.0) + pn_h(quale + 3.0) * 0.5, scala = fract(file), tono = 0.40 + 0.34 * (pn_h(quale + 9.0) - 0.5);
	tono -= vicino * (0.34 * smoothstep(0.62, 0.98, d) + 0.26 * smoothstep(0.26, 0.0, scala));
	tono += vicino * 0.20 * smoothstep(0.24, 0.05, d) + 0.30 * striscio * striscio - 0.34 * (1.0 - COLOR.r);
	float becco = 1.0 - COLOR.g;
	vec3 base = mix(colore * 0.62, riflesso * 0.34, clamp(0.9 * striscio * striscio * (0.7 + 0.3 * pn_h(quale + floor(file))), 0.0, 0.7));
	ALBEDO = mix(rampa(base, clamp(tono, 0.0, 1.0)), vec3(0.34, 0.25, 0.13), becco);
	float arde = max(acceso.r, max(acceso.g, acceso.b)), cova = step(0.001, arde) * max(smoothstep(0.52, 0.92, striscio), vicino * smoothstep(0.80, 0.98, d) * smoothstep(0.42, 0.75, pn_rr(vec2(quale * 1.7, file * 1.4 - TIME * 1.1))));
	EMISSION = ALBEDO * 0.16 * notte + vec3(0.9, 0.62, 0.30) * becco * 0.35 * notte + pn_brace(acceso / max(arde, 0.001), cova * 0.66) * smoothstep(0.24, 0.44, cova) * min(arde * 2.4, 1.0) + acceso * 1.6 * becco;
	BACKLIGHT = colore * traspare;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += a_gradini(LIGHT_COLOR, dot(NORMAL, LIGHT), ATTENUATION, LIGHT_IS_DIRECTIONAL);
}

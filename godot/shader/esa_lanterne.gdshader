shader_type spatial;
// Le lanterne di carta che salgono quando si suona la campana del villaggio (campana.gd): a ogni rintocco ne parte un gruppo. Una MultiMesh ferma: la strada la fa lo shader.
// INSTANCE_CUSTOM = (caso, quando parte in secondi / 100, caso, caso). La forma è un sacchetto di carta aperto sotto, alto uno, con la bocca nell'origine.
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shader/esattori.gdshaderinc"
uniform vec3 carta : source_color = vec3(0.74, 0.40, 0.17);
uniform vec3 fiamma : source_color = vec3(1.0, 0.42, 0.10);
uniform float ora = 0.0;                                         // secondi dal primo rintocco
uniform float dura = 46.0;
uniform float grande = 1.0;
varying float eta;
varying vec4 mio;
varying vec3 forma_v;

void vertex() {
	mio = INSTANCE_CUSTOM;
	eta = ora - mio.y * 100.0;
	float t = max(eta, 0.0), nasce = smoothstep(0.0, 1.4, eta), muore = 1.0 - smoothstep(0.80, 1.0, t / dura);
	forma_v = VERTEX;
	float a = mio.x * 6.2831853;
	vec3 vento = vec3(0.55, 0.0, 0.30) * (0.6 + 0.8 * mio.w);
	vec3 p = vec3(0.0, 0.25 + t * (0.50 + 0.45 * mio.z) + 0.045 * t * t, 0.0) + vento * t * smoothstep(4.0, 18.0, t);          // si staccano da terra piano, all'altezza di chi guarda
	p += vec3(sin(t * 0.7 + a * 3.0), 0.0, cos(t * 0.55 + a * 5.0)) * 0.55 * smoothstep(0.5, 4.0, t);
	float g = grande * (0.75 + 0.5 * mio.w) * nasce * muore * step(0.0, eta), gira = a + t * 0.25, pende = 0.10 * sin(t * 1.1 + a);
	vec3 v = VERTEX * g;
	v.xz = vec2(v.x * cos(gira) - v.z * sin(gira), v.x * sin(gira) + v.z * cos(gira));
	v.x += v.y * pende;
	// quelle che passano a un palmo dall'occhio si fanno piccole: una sola copriva tutto lo schermo
	v *= smoothstep(2.0, 5.5, distance((MODEL_MATRIX * vec4(p + vec3(0.0, 0.4, 0.0), 1.0)).xyz, CAMERA_POSITION_WORLD));
	VERTEX = p + v;
	NORMAL.xz = vec2(NORMAL.x * cos(gira) - NORMAL.z * sin(gira), NORMAL.x * sin(gira) + NORMAL.z * cos(gira));
}

void fragment() {
	if (eta < 0.0) discard;
	vec2 pt = floor(vec2(atan(forma_v.x, forma_v.z) * 5.1, forma_v.y * 18.0));
	float basso = 1.0 - clamp(forma_v.y, 0.0, 1.0), trema = 0.82 + 0.18 * sin(TIME * 9.0 + mio.x * 50.0) * sin(TIME * 5.3 + mio.w * 40.0), h = h21(pt + mio.x * 60.0);
	float stecca = step(0.90, abs(fract(atan(forma_v.x, forma_v.z) * 1.2732) * 2.0 - 1.0));          // le canne che la tengono aperta
	vec3 c = mix(carta * (0.80 + 0.30 * h), vec3(0.12, 0.06, 0.03), stecca * 0.8);
	ALBEDO = pochi_toni(c, vec3(pt, mio.x));
	ROUGHNESS = 1.0;
	EMISSION = pochi_toni(fiamma * (0.24 + 1.15 * basso * basso) * trema * (1.0 - 0.75 * stecca), vec3(pt, mio.z)) * (FRONT_FACING ? 1.0 : 1.7);
}

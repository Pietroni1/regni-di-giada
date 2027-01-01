shader_type spatial;
// Il fuoco che sta dentro le creature antiche: le otto pose di quello dei villaggi (antico_fiamma.gdshader) coi due colori della specie, tutte le lingue in un disegno solo. Restano ritte anche quando chi le
// porta si rovescia, e si piegano dove le spinge il vento (`piega`). I quattro angoli di una lingua stanno tutti sulla sua base: UV dice quale angolo è, UV2 quanto è alta e da dove parte.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D pose : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec4 orlo : source_color = vec4(0.50, 0.10, 0.02, 1.0);
uniform vec4 cuore : source_color = vec4(1.0, 0.75, 0.30, 1.0);
uniform float forza = 1.2;
uniform float dietro = 0.0;                    // quanto sta dietro al mezzo della figura da qualunque parte la si guardi, in metri: quello che ha davanti ci si staglia
global uniform float notte;
instance uniform float desta = 1.0;            // 0: spento
instance uniform float fase = 0.0;
instance uniform float alto = 1.0;             // quanto divampa
instance uniform vec3 piega = vec3(0.0);       // dove va a finire la cima, in metri, nello spazio del mondo
varying flat float seme;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, verso = CAMERA_POSITION_WORLD - p;
	vec3 z = normalize(vec3(verso.x, 0.0, verso.z + 0.0001));
	float grande = length(MODEL_MATRIX[1].xyz), s = max(grande * UV2.x * alto * clamp(desta, 0.0, 1.0), 0.001), su = 1.0 - UV.y;
	vec3 cima = vec3(0.0, s, 0.0) + piega;
	float lunga = length(cima), larga = s * 0.5 / pow(max(alto, 0.5), 0.3) * sqrt(lunga / s);          // soffiata lontano si allarga, se no diventa uno stelo
	vec3 x = normalize(cross(cima / lunga, normalize(verso)) + cross(vec3(0.0, 1.0, 0.0), z) * 0.06);     // di traverso alla fiamma, da qualunque parte tiri (e se viene dritta verso chi guarda, in orizzontale)
	seme = fract(UV2.y + fase);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p - z * dietro * grande + x * (UV.x - 0.5) * larga + cima * su, 1.0);
}

void fragment() {
	float k = mod(floor(TIME * 10.0 + seme * 8.0), 8.0);
	vec4 c = texture(pose, vec2((clamp(UV.x, 0.01, 0.99) + k) / 8.0, clamp(UV.y, 0.005, 0.995)));
	if (c.a < 0.5) discard;
	float l = floor((max(c.r, max(c.g, c.b)) * 0.4 + c.g * 0.6) * 6.0 + 0.5) / 6.0;
	ALBEDO = mix(orlo.rgb * (0.35 + 0.65 * smoothstep(0.0, 0.5, l)), cuore.rgb, smoothstep(0.45, 0.95, l)) * forza * mix(0.72, 1.0, notte);          // di giorno non abbaglia
}

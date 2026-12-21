shader_type spatial;
// Creature importate (modelli di terzi con le loro texture): il materiale del gioco sopra le texture del modello.
//   · colore un po' più pieno e contrastato, come il resto del gioco («dipinto»); `grigio` toglie il colore del modello
//     e lascia solo la `tinta` (il Colosso: roccia nera al posto del muschio);
//   · «accesi»: le parti di un certo colore nella texture (vene e gemma del golem, occhi del lupo, pelle di ghiaccio)
//     fanno luce nel colore `accesi_col`; di giorno poco, di notte di più (uniforme globale `notte`);
//   · «crepe»: gli incavi scuri della texture ardono (lava fra le pietre), col respiro lento;
//   · un filo di luce di taglio sul bordo, di notte, così la sagoma si stacca dal buio.
render_mode diffuse_burley;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float grigio = 0.0;
uniform float dipinto = 0.35;
uniform float ruvido = 0.82;
uniform float rilievo_forza = 1.0;

uniform vec3 accesi_tono = vec3(0.0, 1.0, 1.0);     // il colore da cercare nella texture (solo la tonalità conta)
uniform float accesi_soglia = 0.75;                 // quanto deve somigliargli (1 = identico)
uniform float accesi_sat = 0.25;                    // saturazione minima
uniform vec3 accesi_col : source_color = vec3(0.3, 1.0, 0.9);
uniform float accesi_giorno = 0.0;
uniform float accesi_notte = 0.0;

uniform vec3 crepe_col : source_color = vec3(1.0, 0.35, 0.08);
uniform float crepe_forza = 0.0;
uniform float crepe_buio = 0.16;                    // sotto questa luminosità la texture è «incavo»

uniform vec3 bordo_col : source_color = vec3(0.45, 0.6, 1.0);
uniform float bordo = 0.0;

global uniform float notte;

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	float lum = dot(t, vec3(0.299, 0.587, 0.114));
	vec3 croma = t - vec3(lum);
	float sat = length(croma);
	// le parti «accese»: stessa tonalità del colore cercato e abbastanza sature
	vec3 tono = accesi_tono - vec3(dot(accesi_tono, vec3(0.299, 0.587, 0.114)));
	float simile = dot(normalize(croma + vec3(1e-5)), normalize(tono + vec3(1e-5)));
	float acceso = smoothstep(accesi_soglia, min(accesi_soglia + 0.14, 1.0), simile) * smoothstep(accesi_sat, accesi_sat + 0.12, sat);
	// il colore del modello, più pieno; `grigio` lo riduce alla sola luce e ombra
	vec3 c = vec3(lum) + croma * (1.0 + dipinto * 0.8);
	c = mix(c, vec3(lum), grigio);
	c = mix(c, smoothstep(vec3(0.0), vec3(1.0), c), dipinto);
	c *= tinta;
	float incavo = smoothstep(crepe_buio, crepe_buio * 0.35, lum);
	ALBEDO = c * (1.0 - 0.6 * acceso * step(0.001, accesi_giorno + accesi_notte));
	NORMAL_MAP = texture(normale_tex, UV).rgb;
	NORMAL_MAP_DEPTH = rilievo_forza;
	ROUGHNESS = ruvido;
	METALLIC = 0.0;
	SPECULAR = 0.35;
	float n = smoothstep(0.15, 0.75, notte);
	float respiro = 0.78 + 0.22 * sin(TIME * 1.7 + UV.x * 9.0 + UV.y * 7.0);
	vec3 luce = accesi_col * acceso * mix(accesi_giorno, accesi_notte, n) * (0.85 + 0.15 * sin(TIME * 2.3 + UV.y * 20.0));
	luce += crepe_col * incavo * crepe_forza * respiro;
	float taglio = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	luce += bordo_col * taglio * bordo * n;
	EMISSION = luce;
}

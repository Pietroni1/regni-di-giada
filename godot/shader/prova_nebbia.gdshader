shader_type fog;
// La nebbia bassa delle Prove del Sigillo (nebbia volumetrica di Forward+): un volume a scatola per stanza, nel colore
// dell'ala. Fitta al suolo e rada a mezza altezza, a banchi che si spostano piano; sfuma ai bordi della scatola così
// due stanze vicine non fanno uno scalino. Sopra la lava e sopra l'abisso (`sale` > 0) sale più in alto e ha luce sua.
uniform sampler3D rumore : filter_linear, repeat_enable;
uniform vec3 colore : source_color = vec3(0.4, 0.45, 0.7);
uniform vec3 luce : source_color = vec3(0.0);
uniform float densita = 0.6;
uniform float spessore = 1.5;              // metri dal pavimento a cui si è già diradata
uniform float base = 0.0;                  // quota del pavimento (o del fluido)
uniform float sale = 0.0;                  // 0 = striscia; 1 = colonne che salgono (vapori, calore)
uniform float bordo = 0.08;                // quanta parte della scatola serve a sfumare
uniform float grana = 0.075;               // quanto sono piccoli i banchi (1 / metri): troppo piccoli si vedono a blocchi
uniform float contrasto = 0.75;            // 0 = velo uniforme, 1 = banchi netti

void fog() {
	float su = WORLD_POSITION.y - base;
	vec3 p = WORLD_POSITION * vec3(grana, grana * 1.6, grana) + vec3(TIME * 0.011, -TIME * 0.02 * sale, TIME * 0.008);
	float n = texture(rumore, p).r * 0.6 + texture(rumore, p * 2.1 + 0.37).r * 0.4;
	float banchi = mix(0.55, smoothstep(0.3, 0.7, n), contrasto);
	float strato = smoothstep(spessore * (1.0 + 2.2 * sale * banchi), 0.0, su) * step(-0.3, su);
	vec3 e = min(UVW, 1.0 - UVW);
	float orlo = smoothstep(0.0, bordo, min(e.x, e.z));
	DENSITY = densita * strato * (0.1 + 1.15 * banchi) * orlo;
	ALBEDO = colore;
	EMISSION = luce * (0.6 + 0.6 * banchi);
}

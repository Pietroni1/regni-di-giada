shader_type fog;
// Nebbia bassa che striscia sul terreno (nebbia volumetrica di Forward+): banchi che si muovono col vento, spessi un
// paio di metri sopra il suolo, più fitti negli avvallamenti. La quota del terreno arriva da una texture (le altezze
// esportate dal server); quanto ce n'è lo decide tenebra.gd secondo l'ora e il tempo (di notte e all'alba, con la nebbia).
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler3D rumore : filter_linear, repeat_enable;
uniform vec2 origine = vec2(-300.0);       // angolo della griglia delle altezze (metri)
uniform float passo = 2.0;                 // metri fra due campioni
uniform float lato = 301.0;                // campioni per lato
uniform float densita = 0.0;
uniform float spessore = 2.6;              // metri sopra il terreno
uniform vec3 qui = vec3(0.0, -10000.0, 0.0);  // chi gioca: attorno a lui i banchi si aprono, sennò la visuale (otto metri alle spalle)
                                           // lo guarda attraverso la nebbia
uniform float pelo = -1000.0;               // quota dell'acqua
uniform float quota_base = 6.0;            // sotto questa quota la nebbia ristagna di più (conche e rive)
uniform vec3 colore : source_color = vec3(0.6, 0.7, 0.9);
uniform vec3 luce : source_color = vec3(0.0);

void fog() {
	vec2 uv = ((WORLD_POSITION.xz - origine) / passo + 0.5) / lato;
	float h = max(texture(altezze, uv).r, pelo);          // sui laghi i banchi poggiano sull'acqua, non sul fondale
	float su = WORLD_POSITION.y - h;
	vec3 p = WORLD_POSITION * vec3(0.022, 0.07, 0.022) + vec3(TIME * 0.012, TIME * 0.004, TIME * 0.007);
	float n = texture(rumore, p).r * 0.65 + texture(rumore, p * 2.3 + 0.37).r * 0.35;
	float banchi = smoothstep(0.38, 0.72, n);
	float conca = 1.0 + 1.2 * smoothstep(quota_base + 4.0, quota_base - 2.0, h);
	// verso l'alto si dirada piano: quando finiva di colpo, in lontananza il tetto dei banchi era una riga dritta
	float alta = spessore * conca;
	float strato = exp(-max(su, 0.0) / (alta * 0.42)) * smoothstep(alta * 3.4, alta * 1.4, su) * step(-1.5, su);
	float dentro = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float aperto = mix(0.22, 1.0, smoothstep(5.0, 13.0, distance(WORLD_POSITION.xz, qui.xz)));
	DENSITY = densita * banchi * strato * conca * dentro * aperto;
	ALBEDO = colore;
	EMISSION = luce;
}

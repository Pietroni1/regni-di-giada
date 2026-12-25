class_name Antico
extends RefCounted
## Lo stile antico (ramo `prova-stile-hexen`): la Cripta come l'avrebbero disegnata i giochi di spade e stregoni della fine degli anni Novanta. È un campione, per capire se piace:
## regole, mostri, visuale e comandi sono quelli di sempre. Tutto qui è nostro: texture dipinte da `tools/antico/dipingi.py`, stanze costruite da `sale_antiche.gd`.
##
## `modo`: 0 com'è oggi · 1 antico nitido · 2 com'era nel 1997 (poche righe, 256 colori). In gioco lo cambia F8 (`gioco.gd`), e vale solo dentro la Cripta.
##
## Personaggi, mostri ed effetti non hanno modelli nuovi: `traduci` riscrive al volo i loro shader. Il disegno di ogni shader si guarda solo al centro dei «pixel» (tre centimetri di
## mondo, qualunque sia la taglia della texture), i colori si fermano su pochi toni, il lucido sparisce. Tolto lo stile, torna il codice di prima.

const POCHI := 0.45                    # quanto sono semplici i corpi (1 = come oggi)
const CHIARORE := Color(1.0, 0.86, 0.70)   # la luce che tocca solo le figure (Tenebra._schiarisci_figure): di spalle, senza, erano sagome nere
const FORZA_CHIARORE := 0.5
const PIXEL := 34.0                    # pixel al metro sulle figure (sulle mura sono 32)
## Gli shader che nella Cripta non si vedono, o che non vanno toccati.
const FUORI := ["antico", "esa_", "soglia_", "tenebra_post", "tenebra_cielo", "terreno", "approdo", "borgo", "rupe", "arena", "loto", "petalo", "specchio", "tetto", "intonaco", "acqua",
		"cascata", "sala_", "prova_", "forgia", "nebbia_bassa", "corteccia", "stendardo_volto", "fumo_basso", "velo_luoghi", "sabbia_re", "traspare"]

static var modo := 1
static var _mura: TextureLayered
static var _materie := {}
static var _prima := {}                # percorso dello shader → il suo codice vero
static var _tenuti := {}               # gli stessi shader tenuti in memoria: lasciati andare, il gioco li ricaricherebbe dal disco col codice vecchio


## Lo stile è acceso in questa Prova? (il campione è solo la Cripta)
static func qui(prova: String) -> bool:
	return modo > 0 and prova == "cripta"


static func mura() -> TextureLayered:
	if _mura == null:
		_mura = load("res://texture/antico/mura.png")
	return _mura


## La materia delle mura; `fermo` per i pavimenti (non si aprono davanti a chi gioca).
static func materia(fermo := false) -> ShaderMaterial:
	var k := "fermo" if fermo else "muro"
	if not _materie.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/antico.gdshader")
		m.set_shader_parameter("mura", mura())
		m.set_shader_parameter("fermo", 1.0 if fermo else 0.0)
		_materie[k] = m
	return _materie[k]


static func acqua() -> ShaderMaterial:
	if not _materie.has("acqua"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/antico_acqua.gdshader")
		m.set_shader_parameter("mura", mura())
		_materie["acqua"] = m
	return _materie["acqua"]


static func fiamma() -> ShaderMaterial:
	if not _materie.has("fiamma"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/antico_fiamma.gdshader")
		m.set_shader_parameter("pose", load("res://texture/antico/fuoco.png"))
		_materie["fiamma"] = m
	return _materie["fiamma"]


## L'aria: buio pesto lontano dalle torce, un filo di luce fredda perché il nero non mangi tutto.
static func ambiente() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.006, 0.005, 0.005)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.60, 0.66)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = true
	e.fog_light_color = Color(0.012, 0.010, 0.010)
	e.fog_density = 0.013
	e.fog_sky_affect = 1.0
	return e


## La passata finale sullo stesso velo di quella di oggi (`Tenebra._post`): chi la mette dà il materiale, qui gli si cambia lo shader.
static func passata(m: ShaderMaterial, acceso: bool) -> void:
	var s: Shader = load("res://shader/antico_post.gdshader" if acceso else "res://shader/tenebra_post.gdshader")
	if m.shader != s:
		m.shader = s
	if acceso:
		m.set_shader_parameter("cubo", load("res://texture/antico/cubo.png"))
		m.set_shader_parameter("modo", float(modo))


## Una figura con pochi poligoni: Godot tiene già le versioni leggere di ogni modello per quando è lontano; qui le usa anche da vicino.
static func figura(corpo: Node3D, acceso := true) -> void:
	for n in corpo.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).lod_bias = POCHI if acceso else 1.0


## In gioco: le figure nascono e si rifanno di continuo (equipaggiamento, rinforzi), perciò si guardano a ogni giro.
static func segui(ents: Dictionary, acceso: bool) -> void:
	for e: Entita in ents.values():
		if is_instance_valid(e) and e.corpo != null and bool(e.corpo.get_meta("antico", false)) != acceso:
			e.corpo.set_meta("antico", acceso)
			figura(e.corpo, acceso)


# ------------------------------------------------------------------ gli shader delle figure e degli effetti
## Accende o spegne la traduzione su tutti gli shader del gioco: i materiali restano gli stessi, coi loro parametri.
static func traduci_tutti(acceso: bool) -> void:
	if not acceso:
		for f in _prima:
			(_tenuti[f] as Shader).code = _prima[f]
		_prima.clear()
		_tenuti.clear()
		return
	for f in ResourceLoader.list_directory("res://shader"):
		if not f.ends_with(".gdshader") or FUORI.any(func(x: String) -> bool: return f.begins_with(x)):
			continue
		var via := "res://shader/" + f
		if _prima.has(via):
			continue
		var s: Shader = load(via)
		if s == null or s.get_mode() != Shader.MODE_SPATIAL:
			continue
		var nuovo := traduci(s.code)
		if nuovo != "":
			_prima[via] = s.code
			_tenuti[via] = s
			s.code = nuovo


static func _senza_note(c: String) -> String:
	var r := RegEx.create_from_string("(?<!:)//[^\\n]*")
	return r.sub(c, "", true)


## Le inclusioni messe per esteso (i dati da fermare sui pixel possono stare lì).
static func _per_esteso(c: String) -> String:
	var r := RegEx.create_from_string("#include\\s+\"([^\"]+)\"")
	var giri := 0
	while giri < 40:
		var m := r.search(c)
		if m == null:
			return c
		var i: ShaderInclude = load(m.get_string(1) if m.get_string(1).begins_with("res://") else "res://shader/" + m.get_string(1))
		c = c.substr(0, m.get_start()) + _senza_note(i.code) + "\n" + c.substr(m.get_end())
		giri += 1
	return c


## Le texture lette al centro di un quadretto vanno lette già ridotte alla sua misura, sennò ne esce un pixel a caso fra mille.
static func _texture_ridotte(corpo: String) -> String:
	var r := RegEx.create_from_string("\\btexture\\s*\\(")
	var da := 0
	while true:
		var m := r.search(corpo, da)
		if m == null:
			return corpo
		var livello := 1
		var i := m.get_end()
		while i < corpo.length() and livello > 0:
			livello += int(corpo[i] == "(") - int(corpo[i] == ")")
			i += 1
		var dentro := corpo.substr(m.get_end(), i - 1 - m.get_end())
		var nuovo := "textureGrad(" + dentro + ", vec2(1.0 / max(a_grana, 64.0), 0.0), vec2(0.0, 1.0 / max(a_grana, 64.0)))"
		corpo = corpo.substr(0, m.get_start()) + nuovo + corpo.substr(i)
		da = m.get_start() + 12
	return corpo


static func traduci(codice: String) -> String:
	var c := _per_esteso(_senza_note(codice))
	# il finto rilievo vive delle differenze fra pixel vicini dello schermo: su un disegno fermo a quadretti diventa rumore
	c = RegEx.create_from_string("(vec3\\s+rilievo\\s*\\(\\s*vec3\\s+(\\w+)[^)]*\\)\\s*\\{)").sub(c, "$1\n\tif (true) { return $2; }", true)
	var testa := RegEx.create_from_string("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{").search(c)
	if testa == null:
		return ""
	var da := testa.get_end()
	var livello := 1
	var fine := da
	while fine < c.length() and livello > 0:
		var q := c[fine]
		if q == "{":
			livello += 1
		elif q == "}":
			livello -= 1
		fine += 1
	var corpo := c.substr(da, fine - 1 - da)
	# i dati che arrivano dal vertice, coi loro tipi
	var dati := {"UV": "vec2", "UV2": "vec2", "COLOR": "vec4", "VERTEX": "vec3"}
	for m in RegEx.create_from_string("(?m)^\\s*varying\\s+(?:smooth\\s+)?(float|vec2|vec3|vec4)\\s+([^;]+);").search_all(c):
		for nome in m.get_string(2).split(","):
			dati[nome.strip_edges()] = m.get_string(1)
	var prima := "\n\tvec2 a_u = UV, a_dx = dFdx(a_u), a_dy = dFdy(a_u), a_s = vec2(0.0);\n\tfloat a_det = a_dx.x * a_dy.y - a_dx.y * a_dy.x, a_grana = 0.0;\n"
	prima += "\tif (abs(a_det) > 1e-12) {\n\t\ta_grana = exp2(clamp(floor(log2(sqrt(length(cross(dFdx(VERTEX), dFdy(VERTEX))) / abs(a_det)) * %.1f) + 0.5), 2.0, 11.0));\n" % PIXEL
	prima += "\t\tvec2 a_m = (floor(a_u * a_grana) + 0.5) / a_grana - a_u;\n\t\ta_s = vec2(a_dy.y * a_m.x - a_dy.x * a_m.y, a_dx.x * a_m.y - a_dx.y * a_m.x) / a_det;\n"
	prima += "\t\tfloat a_l = length(dFdx(VERTEX) * a_s.x + dFdy(VERTEX) * a_s.y);\n\t\ta_s *= min(1.0, 0.06 / max(a_l, 1e-4));\n\t}\n"
	for nome: String in dati:
		if RegEx.create_from_string("\\b" + nome + "\\s*(?:\\.[xyzwrgba]+\\s*)?[-+*/]?=(?!=)").search(corpo) != null:
			continue                                                  # lo riscrive lui: si lascia stare
		var usa := RegEx.create_from_string("(?<![\\w.])" + nome + "\\b")
		if nome != "VERTEX" and usa.search(corpo) == null:
			continue
		corpo = usa.sub(corpo, "a_" + nome, true)
		prima += "\t%s a_%s = %s + dFdx(%s) * a_s.x + dFdy(%s) * a_s.y;\n" % [dati[nome], nome, nome, nome, nome]
	corpo = _texture_ridotte(corpo)
	var piatto := c.contains("unshaded")
	var dopo := "\n\t{\n\t\tfloat a_g = fract(sin(dot(floor(a_u * max(a_grana, 1.0)), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;\n"
	dopo += "\t\tfloat a_l = sqrt(max(dot(max(ALBEDO, vec3(0.0)), vec3(0.30, 0.59, 0.11)), 1e-5));\n"
	dopo += "\t\tfloat a_q = (floor(a_l * 13.0 + a_g * %s + 0.5)) / 13.0;\n\t\tALBEDO *= clamp(a_q * a_q / (a_l * a_l), 0.0, 1.6);\n" % ("0.0" if piatto else "0.3")
	if not piatto:
		dopo += "\t\tLIGHT_VERTEX = a_VERTEX;\n\t\tROUGHNESS = 1.0;\n\t\tSPECULAR = 0.12;\n\t\tMETALLIC *= 0.25;\n"
	dopo += "\t}\n"
	return c.substr(0, da) + prima + corpo + dopo + c.substr(fine - 1)

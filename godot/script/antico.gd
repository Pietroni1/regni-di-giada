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
const FORZA_CHIARORE := 0.95
const PIXEL := 34.0                    # pixel al metro sulle figure (sulle mura sono 32)
const PIXEL_MONDO := 32.0              # e su ciò che non ha una venatura sua: terreno, rocce, intonaco
## Gli shader che non si toccano: quelli già scritti in questo stile, le nebbie, il cielo e l'aria delle schermate prima del gioco.
const FUORI := ["antico", "fioritura", "bottino", "sasso_levato", "avviso_sassi", "lanterna_bottino", "creatura_antica", "fx_", "comete", "alone_arma", "esa_", "soglia_cielo", "soglia_luce", "soglia_foschia", "soglia_lucciole", "soglia_petali", "soglia_specchio", "soglia_sfocato", "tenebra_post", "nebbia_bassa", "velo_luoghi", "fumo", "vessillo"]

## Le tavolozze dello stile antico, al posto di quelle di Tenebra: il giorno è un cielo pesante color ruggine, la notte è nera e bruna, con le torce. Ogni posto ha la sua terra.
## (`Tenebra` mescola giorno, notte, alba e tempo come sempre: qui cambiano solo i colori. Quello che manca viene da "sangue".)
const GIORNO := {
	"sangue": {"alto": Color(0.20, 0.15, 0.13), "basso": Color(0.60, 0.42, 0.28), "nubi": Color(0.42, 0.30, 0.23), "nebbia": Color(0.36, 0.27, 0.20), "densita": 0.0046,
		"sole": Color(1.0, 0.80, 0.58), "sole_e": 1.55, "amb": Color(0.66, 0.56, 0.50), "amb_e": 0.62},
	"borgo": {"densita": 0.0036},
	"gelo": {"alto": Color(0.24, 0.25, 0.28), "basso": Color(0.56, 0.54, 0.52), "nubi": Color(0.38, 0.38, 0.40), "nebbia": Color(0.42, 0.42, 0.43), "sole": Color(0.96, 0.90, 0.82), "amb": Color(0.58, 0.60, 0.66)},
	"aurora": {"alto": Color(0.22, 0.24, 0.29), "basso": Color(0.58, 0.56, 0.55), "nubi": Color(0.38, 0.39, 0.42), "nebbia": Color(0.46, 0.47, 0.49), "sole": Color(0.98, 0.92, 0.84), "amb": Color(0.60, 0.63, 0.70)},
	"giardino": {"alto": Color(0.16, 0.16, 0.14), "basso": Color(0.44, 0.42, 0.28)},
	"selva": {"alto": Color(0.14, 0.15, 0.09), "basso": Color(0.46, 0.44, 0.22), "nubi": Color(0.27, 0.27, 0.15), "nebbia": Color(0.25, 0.26, 0.15), "densita": 0.0066, "sole": Color(1.0, 0.90, 0.62), "amb": Color(0.55, 0.58, 0.46)},
	"distesa": {"alto": Color(0.24, 0.11, 0.07), "basso": Color(0.72, 0.36, 0.16), "nubi": Color(0.46, 0.21, 0.12), "nebbia": Color(0.46, 0.24, 0.13), "densita": 0.0050, "sole": Color(1.0, 0.72, 0.44), "sole_e": 1.65, "amb": Color(0.72, 0.52, 0.42)},
	"lago": {"alto": Color(0.17, 0.19, 0.20), "basso": Color(0.50, 0.50, 0.44), "nubi": Color(0.32, 0.33, 0.33), "nebbia": Color(0.32, 0.34, 0.33), "sole": Color(0.98, 0.90, 0.76), "amb": Color(0.56, 0.60, 0.62)},
	"vestigia": {"guglie": 1.0, "alto": Color(0.17, 0.15, 0.17), "basso": Color(0.48, 0.42, 0.41), "nubi": Color(0.31, 0.27, 0.29), "nebbia": Color(0.31, 0.28, 0.29), "densita": 0.0058, "sole": Color(0.98, 0.84, 0.70), "amb": Color(0.58, 0.55, 0.60)},
	"arena": {"alto": Color(0.170, 0.155, 0.155), "basso": Color(0.60, 0.42, 0.29), "nubi": Color(0.40, 0.315, 0.27), "nebbia": Color(0.34, 0.26, 0.21), "densita": 0.0026, "sole_e": 1.70, "amb": Color(0.70, 0.62, 0.58), "amb_e": 0.70},
}
const NOTTE := {
	"sangue": {"alto": Color(0.012, 0.010, 0.014), "basso": Color(0.085, 0.056, 0.050), "nubi": Color(0.105, 0.072, 0.066), "astro": Color(0.96, 0.80, 0.62), "tipo": 1.0, "grande": 0.17,
		"stelle": 0.35, "aurora": 0.0, "galassia": 0.0, "guglie": 0.8, "nebbia": Color(0.050, 0.040, 0.044), "densita": 0.0078,
		"sole": Color(0.74, 0.71, 0.74), "sole_e": 0.95, "amb": Color(0.52, 0.48, 0.55), "amb_e": 0.74},
	"borgo": {"densita": 0.0055, "guglie": 0.0},
	"gelo": {"alto": Color(0.010, 0.013, 0.020), "basso": Color(0.080, 0.088, 0.106), "nubi": Color(0.092, 0.096, 0.115), "astro": Color(0.84, 0.90, 0.98), "grande": 0.10, "guglie": 0.0, "aurora": 0.25,
		"nebbia": Color(0.055, 0.062, 0.078), "sole": Color(0.72, 0.80, 0.94), "sole_e": 0.80, "amb": Color(0.48, 0.52, 0.64)},
	"aurora": {"alto": Color(0.008, 0.016, 0.022), "basso": Color(0.065, 0.095, 0.105), "nubi": Color(0.080, 0.096, 0.110), "astro": Color(0.86, 0.92, 0.96), "grande": 0.08, "guglie": 0.0, "aurora": 0.55,
		"nebbia": Color(0.055, 0.068, 0.080), "densita": 0.0050, "sole": Color(0.76, 0.84, 0.94), "sole_e": 0.85, "amb": Color(0.50, 0.56, 0.66), "amb_e": 0.65},
	"giardino": {"alto": Color(0.008, 0.012, 0.012), "basso": Color(0.058, 0.078, 0.060), "nubi": Color(0.070, 0.084, 0.070), "astro": Color(0.90, 0.92, 0.76), "grande": 0.26, "guglie": 0.0,
		"nebbia": Color(0.040, 0.050, 0.042), "sole": Color(0.74, 0.80, 0.76), "sole_e": 0.95, "amb": Color(0.46, 0.52, 0.50), "amb_e": 0.80},
	"selva": {"alto": Color(0.006, 0.012, 0.007), "basso": Color(0.052, 0.078, 0.036), "nubi": Color(0.058, 0.078, 0.042), "astro": Color(0.72, 0.88, 0.44), "grande": 0.24, "guglie": 0.0,
		"nebbia": Color(0.034, 0.048, 0.026), "densita": 0.0090, "sole": Color(0.70, 0.80, 0.62), "sole_e": 0.78, "amb": Color(0.42, 0.50, 0.42)},
	"distesa": {"alto": Color(0.026, 0.007, 0.006), "basso": Color(0.200, 0.055, 0.028), "nubi": Color(0.170, 0.050, 0.032), "astro": Color(1.0, 0.24, 0.10), "tipo": 0.0, "grande": 0.18, "guglie": 0.0,
		"nebbia": Color(0.090, 0.034, 0.022), "densita": 0.0070, "sole": Color(0.96, 0.62, 0.50), "sole_e": 0.85, "amb": Color(0.62, 0.44, 0.42), "amb_e": 0.62},
	"lago": {"alto": Color(0.008, 0.012, 0.018), "basso": Color(0.056, 0.080, 0.092), "nubi": Color(0.070, 0.086, 0.098), "astro": Color(0.92, 0.94, 0.90), "grande": 0.12, "stelle": 0.9, "aurora": 0.2, "galassia": 0.35, "guglie": 0.0,
		"nebbia": Color(0.040, 0.052, 0.060), "densita": 0.0052, "sole": Color(0.72, 0.80, 0.90), "sole_e": 0.85, "amb": Color(0.46, 0.53, 0.62)},
	"vestigia": {"alto": Color(0.016, 0.013, 0.020), "basso": Color(0.110, 0.088, 0.106), "nubi": Color(0.120, 0.098, 0.112), "astro": Color(0.92, 0.86, 0.82), "grande": 0.27, "guglie": 1.0,
		"nebbia": Color(0.066, 0.056, 0.066), "densita": 0.0076, "sole": Color(0.78, 0.76, 0.86), "sole_e": 0.90, "amb": Color(0.52, 0.49, 0.58)},
	"arena": {"alto": Color(0.0115, 0.0100, 0.0098), "basso": Color(0.112, 0.046, 0.034), "nubi": Color(0.086, 0.058, 0.049), "astro": Color(1.0, 0.34, 0.22), "grande": 0.23, "guglie": 0.0,
		"nebbia": Color(0.052, 0.036, 0.032), "densita": 0.0042, "sole": Color(0.94, 0.80, 0.74), "sole_e": 1.05, "amb": Color(0.57, 0.50, 0.52), "amb_e": 0.84},
}
## La terra verso cui scendono i colori freddi nella passata finale (antico_post.gdshader), posto per posto.
const TINTE := {"sangue": Color(1.0, 0.92, 0.80), "gelo": Color(0.96, 0.98, 1.02), "aurora": Color(0.96, 0.99, 1.04), "selva": Color(0.94, 1.0, 0.76), "distesa": Color(1.08, 0.90, 0.76),
	"lago": Color(0.92, 1.0, 1.0), "vestigia": Color(1.0, 0.96, 0.98), "arena": Color(1.04, 0.92, 0.83), "giardino": Color(0.95, 1.0, 0.86)}
const QUANTA_TERRA := 0.74
## Le tinte che la mappa dà alle sue piante, quando il rosa o la menta di prima stonano (le altre tengono quelle di shared/mappe.js).
const PIANTE := {"arena": {"ciliegio": [Color(0.92, 0.84, 0.66), Color(0.74, 0.62, 0.48), Color(1.0, 0.92, 0.74)]}}

static var modo := 1
static var _mura: TextureLayered
static var _materie := {}
static var _prima := {}                # percorso dello shader → il suo codice vero
static var _tenuti := {}               # gli stessi shader tenuti in memoria: lasciati andare, il gioco li ricaricherebbe dal disco col codice vecchio


## Lo stile è acceso?
static func acceso() -> bool:
	return modo > 0


## Da dove viene il chiarore delle figure: dall'alto e di lato rispetto a chi guarda. Dritto dalla visuale appiattiva tutto: mantelli e corazze erano ritagli di carta.
static func verso_chiarore(cam: Camera3D) -> Basis:
	var d := -cam.global_basis.z
	return Basis(Vector3.UP, atan2(-d.x, -d.z) + 0.85) * Basis(Vector3.RIGHT, -0.75)


## Le Prove che hanno le stanze costruite in questo stile (sale_antiche.gd).
static func qui(prova: String) -> bool:
	return modo > 0 and prova in SaleAntiche.PROVE


## La tavolozza di un posto: quella di "sangue" con sopra la sua. Restituisce `o` coi colori cambiati.
static func tavolozza(o: Dictionary, nome: String, notte: bool) -> Dictionary:
	if modo == 0:
		return o
	var tutte: Dictionary = NOTTE if notte else GIORNO
	for k in tutte.sangue:
		o[k] = tutte.sangue[k]
	var sua: Dictionary = tutte.get(nome, {})
	for k in sua:
		o[k] = sua[k]
	return o


## Il terreno antico: gli stessi nomi di Mondo.strati_da («t3», «m5»), i riquadri di texture/antico/terreno.png (otto per riga, due righe).
static var _terreni := {}
static func terreno(nomi: Array) -> Texture2DArray:
	var chiave := ",".join(nomi)
	if not _terreni.has(chiave):
		var atl := Mondo.leggi_immagine("res://texture/antico/terreno.png")
		var l := atl.get_height() / 2
		var lista: Array[Image] = []
		for n in nomi:
			var im := atl.get_region(Rect2i(int(String(n).substr(1)) * l, l if String(n).begins_with("m") else 0, l, l))
			im.generate_mipmaps()
			lista.append(im)
		var t := Texture2DArray.new()
		t.create_from_images(lista)
		_terreni[chiave] = t
	return _terreni[chiave]


static var _rupe: TextureLayered = null
## La roccia dei versanti vista da lontano (tools/antico/roccia.py): uno strato a pietra, quaranta metri a riquadro. 0 spaccata, 1 col muschio (Selva), 2 a strati (Distesa).
static func rupe() -> TextureLayered:
	if _rupe == null:
		_rupe = load("res://texture/antico/rupe.png")
	return _rupe


static func mura() -> TextureLayered:
	if _mura == null:
		_mura = load("res://texture/antico/mura.png")
	return _mura


## La materia delle mura; `fermo` per i pavimenti (non si aprono davanti a chi gioca).
## La pelle (pelli_antiche.gdshaderinc) di ogni strato delle due tavole: il suo numero più uno, negativo se la vena corre di traverso, 0 se non ne ha.
const PELLI := {
	"mura": {1: ["MURO", "ALTO", "ZOCCOLO", "FREGIO", "MASCHERA", "ARDESIA", "RUNE", "LASTRE", "ROTTE", "BORDO", "EMBLEMA", "TERRA", "SCACCHI", "BOCCA"],
		3: ["TESCHI", "OSSARIO", "OSSO"], 4: ["BRONZO", "TESORO", "SIGILLO", "ORO"], 5: ["FERRO"], 6: ["LACCA", "SOFFITTO", "FUSTO", "PORTONE"], -6: ["ASSITO", "TRAVE", "FUSTO_L"], 8: ["CARTA", "TELA"]},
	"villaggio": {1: ["PIETRA", "SECCO", "ZOCCOLO", "CALCE", "TEGOLE", "COLMO", "TIGRE", "LASTRE", "CIOTTOLI", "TERRA", "FREGIO", "MATTONE", "BRACE", "GRAFFI", "ROSSE", "CENERE", "FORNACE", "LINGUE", "SCAGLIE", "GRANITO", "CARBONE"],
		2: ["GHIACCIO"], 3: ["TESCHI", "OSSO"], 4: ["BRONZO", "RAME", "FENICE", "DRAGO", "PIUME", "ONDE"], 5: ["FERRO"],
		6: ["RITTE", "PORTONE", "CANNE", "PAGLIA", "LACCA", "PAGLIONE", "CEPPI", "FINESTRA_BUIA", "GRATICCI"], -6: ["ASSI", "TELAIO", "TRAVE", "SCAFFALE", "FASCIAME", "PONTILE"],
		8: ["STENDARDI", "TELE", "TENDONE", "CARTE", "CORDA", "DRAPPI", "DRAPPI_ARSI", "VELA", "BANDIERE"], 9: ["CORTECCIA"]},
}


static func _pelli(tavola: String, script: Script) -> PackedInt32Array:
	var nomi := script.get_script_constant_map()
	var r := PackedInt32Array()
	r.resize(64)
	for quale: int in PELLI[tavola]:
		for n: String in PELLI[tavola][quale]:
			r[int(nomi[n])] = quale
	return r


static func materia(fermo := false) -> ShaderMaterial:
	var k := "fermo" if fermo else "muro"
	if not _materie.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/antico.gdshader")
		m.set_shader_parameter("mura", mura())
		m.set_shader_parameter("pelle", _pelli("mura", load("res://script/sale_antiche.gd")))
		m.set_shader_parameter("fermo", 1.0 if fermo else 0.0)
		_materie[k] = m
	return _materie[k]


## La materia dei villaggi (texture/antico/villaggio.png, tools/antico/villaggio.py): le stesse regole delle mura, trentadue materie di fuori. `fermo` per quello che sta per terra.
static func villaggio(fermo := false, fredda := false) -> ShaderMaterial:
	var k := ("borgo_fermo" if fermo else "borgo") + ("_neve" if fredda else "")
	if not _materie.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/antico.gdshader")
		m.set_shader_parameter("mura", load("res://texture/antico/villaggio.png"))
		m.set_shader_parameter("pelle", _pelli("villaggio", load("res://script/cantiere.gd")))
		m.set_shader_parameter("fermo", 1.0 if fermo else 0.0)
		m.set_shader_parameter("di_giorno", 0.30)
		m.set_shader_parameter("chiaro", 1.35)
		m.set_shader_parameter("loto", -9.0)
		m.set_shader_parameter("tinge", 1.0)
		m.set_shader_parameter("fronde", float(Cantiere.FOGLIE))
		m.set_shader_parameter("rete", float(Cantiere.RETE))
		m.set_shader_parameter("ritagli", float(Cantiere.ORLO))
		m.set_shader_parameter("fredda", 1.0 if fredda else 0.0)
		m.set_shader_parameter("fini", 1.0 if fredda else 0.0)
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
		m.set_shader_parameter("quanta_terra", QUANTA_TERRA)
		m.set_shader_parameter("cubo", load("res://texture/antico/cubo.png"))
		m.set_shader_parameter("modo", float(modo))


## Una figura con pochi poligoni: Godot tiene già le versioni leggere di ogni modello per quando è lontano; qui le usa anche da vicino.
static func figura(corpo: Node3D, acceso := true) -> void:
	if corpo.has_meta("colosso"):
		return                                     # gli Esattori e le loro cose hanno già le forme giuste (figure_esattori.gd)
	for n in corpo.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).lod_bias = POCHI if acceso else 1.0


## In gioco: le figure nascono e si rifanno di continuo (equipaggiamento, rinforzi), perciò si guardano a ogni giro.
static func segui(ents: Dictionary, acceso: bool) -> void:
	for e: Entita in ents.values():
		if is_instance_valid(e) and e.corpo != null and bool(e.corpo.get_meta("antico", false)) != acceso:
			e.corpo.set_meta("antico", acceso)
			figura(e.corpo, acceso)


# ------------------------------------------------------------------ gli shader di tutto il gioco
## Gli shader che hanno una versione antica scritta apposta: stessi parametri, codice loro.
const RIFATTI := {"terreno.gdshader": "antico_terreno", "tenebra_cielo.gdshader": "antico_cielo", "acqua.gdshader": "antico_lago", "soglia_passata.gdshader": "antico_soglia", "chioma.gdshader": "antico_chioma",
	"specchio.gdshader": "antico_specchio", "rupe.gdshader": "antico_rupe", "scolpita.gdshader": "antico_scolpita", "tarlato.gdshader": "antico_tarlato", "corteccia.gdshader": "antico_corteccia", "tenebra_fungo.gdshader": "antico_fungo",
	"pietra.gdshader": "antico_pietra", "legno.gdshader": "antico_legno", "nastro.gdshader": "antico_nastro", "drappo.gdshader": "antico_drappo", "fiore_notte.gdshader": "antico_fiore", "loto.gdshader": "antico_loto",
	"arma.gdshader": "antico_arma", "osso.gdshader": "antico_osso", "fuoco.gdshader": "antico_fuoco", "fatuo.gdshader": "antico_fatuo", "alone_lume.gdshader": "antico_alone",
	"borgo.gdshader": "antico_borgo", "fonte_luna.gdshader": "antico_luna", "fonte_filo.gdshader": "antico_filo",
	"arena.gdshader": "antico_arena", "arena_pietra.gdshader": "antico_arena_pietra", "petalo.gdshader": "antico_petalone", "tamburo.gdshader": "antico_tamburo", "corvo.gdshader": "antico_corvo", "falena.gdshader": "antico_falena",
	"obelisco_guscio.gdshader": "antico_obelisco", "obelisco_cuore.gdshader": "antico_voce", "obelisco_carte.gdshader": "antico_carte",
	"luna_foro.gdshader": "antico_luna_foro", "capo_giurato_fiamma.gdshader": "antico_giurato_fiamma"}

## Quello che ad alcuni shader si cambia in più, alla fine del disegno (`a0_lu` è la luminosità): i ciliegi sono rosso sangue, i bambù spenti, i selciati chiari si scuriscono, ciò che
## di notte virava al blu resta di terra.
const RITOCCHI := {
	"roccia": "ALBEDO = mix(vec3(a0_lu), ALBEDO, 0.60) * vec3(0.84, 0.78, 0.68);",
	"tetto": "ALBEDO = mix(vec3(a0_lu), ALBEDO, 0.72) * 0.86;",
	"intonaco": "ALBEDO *= vec3(0.72, 0.66, 0.58);",
	# i lumi più forti diventavano quadrati bianchi: si fermano al colore del fuoco
	"lume": "float a0_e = max(EMISSION.r, max(EMISSION.g, EMISSION.b)); EMISSION *= min(1.0, 1.15 / max(a0_e, 0.001)); EMISSION *= mix(vec3(1.0), vec3(1.0, 0.86, 0.66), smoothstep(0.6, 1.1, a0_e));",
	# l'acqua che cade: nera fra un filo e l'altro, grigia, e chiara solo dove si rompe (era un lenzuolo celeste)
	"cascata": "float a0_w = smoothstep(0.30, 0.74, fili + 0.12 * UV.y); ALBEDO = mix(vec3(0.050, 0.058, 0.054), mix(vec3(0.190, 0.205, 0.185), vec3(0.480, 0.480, 0.415), smoothstep(0.55, 1.0, a0_w)), smoothstep(0.0, 0.55, a0_w)) * mix(1.0, 0.46, notte); ALPHA = clamp(a * 1.05, 0.0, 0.96);",
	# il viola dei giuramenti e del cielo che ha dentro, e la pietra lilla: chiarore di luna vecchia sopra pietra di terra
	"capo_sedeva": "float a0_m = max(EMISSION.r, max(EMISSION.g, EMISSION.b)), a0_v = smoothstep(0.02, 0.22, (EMISSION.b - EMISSION.g) / max(a0_m, 0.001)); EMISSION = mix(EMISSION, min(a0_m * 0.40, 0.27) * vec3(0.70, 0.53, 0.29), a0_v); ALBEDO = mix(ALBEDO, a0_lu * vec3(1.08, 0.99, 0.84), smoothstep(-0.10, 0.10, (ALBEDO.b - ALBEDO.r) / max(a0_lu, 0.001)));",
	# la lama e le crepe alla menta: il lume del legno marcio, che si ferma prima del bianco; l'ardesia azzurra è pietra di tempio
	"capo_giurato": "float a0_m = max(EMISSION.r, max(EMISSION.g, EMISSION.b)), a0_v = smoothstep(0.05, 0.35, (max(EMISSION.g, EMISSION.b) - EMISSION.r) / max(a0_m, 0.001)); EMISSION = mix(EMISSION, min(a0_m, 0.80) * vec3(0.40, 0.45, 0.19), a0_v); ALBEDO = mix(ALBEDO, a0_lu * vec3(1.04, 1.0, 0.86), 0.80 * smoothstep(-0.05, 0.25, (max(ALBEDO.g, ALBEDO.b) - ALBEDO.r) / max(a0_lu, 0.001)));",
	# il Colosso: un'argilla sola, bruna e affumicata, che si stacca dal nero delle pieghe; lo smalto è vetro di bottiglia scuro. Arancione e verde a chiazze era una tuta mimetica, e i soldati fusi dentro non si leggevano
	"capo_colosso": "if (dentro < 0.5) { ALBEDO = o.mat == 5 ? a0_lu * vec3(1.02, 0.92, 0.58) * 0.92 + vec3(0.006, 0.005, 0.003) : mix(ALBEDO, a0_lu * vec3(1.34, 0.96, 0.66), 0.62); ALBEDO *= mix(0.30, 1.0, smoothstep(0.08, 0.75, pieghe)) * mix(0.70, 1.22, smoothstep(0.30, 0.85, spigolo)) * mix(0.72, 1.04, smoothstep(0.30, 0.62, grande)); }",
	# la Madre: il vuoto fra le canne è buio, con in fondo il lume del legno marcio (era menta al neon); il bambù è paglia e verde di fosso
	"capo_madre": "float a0_m = max(EMISSION.r, max(EMISSION.g, EMISSION.b)), a0_v = smoothstep(0.05, 0.40, (EMISSION.g - EMISSION.r) / max(a0_m, 0.001)); EMISSION = mix(EMISSION, min(a0_m * 0.62, 0.55) * vec3(0.62, 0.64, 0.16), a0_v); ALBEDO = mix(ALBEDO, a0_lu * vec3(1.10, 1.03, 0.56), 0.55 * smoothstep(0.0, 0.25, (ALBEDO.g - ALBEDO.r) / max(a0_lu, 0.001)));",
	# le creature importate: via il filo di luce viola o menta sui profili, e le vene accese sono brace di legno marcio
	"creatura": "EMISSION = max(EMISSION - bordo_col * taglio * bordo * n, vec3(0.0)); float a0_m = max(EMISSION.r, max(EMISSION.g, EMISSION.b)), a0_v = smoothstep(0.05, 0.35, (max(EMISSION.g, EMISSION.b) - min(EMISSION.r, EMISSION.g)) / max(a0_m, 0.001)); EMISSION = mix(EMISSION, min(a0_m * 0.5, 0.6) * mix(vec3(0.40, 0.45, 0.17), vec3(0.78, 0.24, 0.06), step(EMISSION.g, EMISSION.r)), a0_v);",
	# il Dormiente: pietra di riva e panno di pietra, non turchese; il muschio è scuro e vecchio, l'acqua dentro gli occhi un cielo spento
	"capo_dormiente": "{ float a0_f = smoothstep(0.02, 0.30, (max(ALBEDO.g, ALBEDO.b) - ALBEDO.r) / max(a0_lu, 0.001)); vec3 a0_t = mat == 1 || mat == 5 || mat == 6 ? vec3(0.90, 1.05, 0.52) * 0.74 : (mat == 11 ? vec3(0.86, 1.01, 0.88) * 0.74 : vec3(1.02, 1.0, 0.84) * 0.88); ALBEDO = mix(ALBEDO, a0_lu * a0_t, mat == 1 || mat == 5 || mat == 6 ? 0.72 : 0.35 + 0.55 * a0_f); ALBEDO *= mix(0.42, 1.0, smoothstep(0.05, 0.70, pieghe)) * mix(0.80, 1.16, smoothstep(0.30, 0.85, spigolo)); float a0_m = max(EMISSION.r, max(EMISSION.g, EMISSION.b)), a0_v = smoothstep(0.05, 0.35, (max(EMISSION.g, EMISSION.b) - EMISSION.r) / max(a0_m, 0.001)); EMISSION = mix(EMISSION, min(a0_m * 0.6, 0.7) * vec3(0.62, 0.66, 0.50), a0_v); }",
	# l'acqua che gli cola dagli orli: fili grigi di grondaia, chiari solo dove prendono la luce
	"acqua_dormiente": "ALBEDO = mix(vec3(0.085, 0.100, 0.092), vec3(0.460, 0.470, 0.415), clamp(a * 0.45 + vivo * 0.55, 0.0, 1.0)) * mix(1.0, 0.45, notte);",
	# le stoffe che pendono (mantelli, vesti): poche pieghe larghe che nascono alla cucitura, il solco nero da una parte e la cresta consunta dall'altra, e in fondo il fango della strada. Chi gioca le ha davanti tutto il tempo
	"stoffa": "if (usa_orlo && cuoio < 0.5 && a_COLOR.g > 0.01) { float a0_m = a_COLOR.g * 1.5, a0_c = smoothstep(0.03, 0.40, a0_m), a0_x = a_pl.x + a_pl.z * 0.55 * sign(a_pl.x); float a0_p = a0_x / (1.0 + 0.30 * a0_m) * 7.0 + (rum(vec2(a0_x * 4.0, a0_m * 1.6)) - 0.5) * 1.6 * a0_c + 20.0, a0_f = fract(a0_p); float a0_r = smoothstep(0.0, 0.40, a0_f) * (1.0 - 0.58 * smoothstep(0.40, 1.0, a0_f)); ALBEDO *= mix(1.0, mix(0.34, 1.45, a0_r), a0_c * (0.55 + 0.45 * h21(vec2(floor(a0_p), 3.0)))) * (1.0 + 0.28 * a0_c * a0_r * step(0.66, rum(vec2(a0_x * 24.0, a0_m * 4.0)))); float a0_s1 = smoothstep(0.30, 0.03, 1.0 - a_UV2.y + (rum(a_pl.xy * 9.0) - 0.5) * 0.24) * smoothstep(0.35, 0.90, a0_m); ALBEDO = mix(ALBEDO, a0_lu * vec3(0.44, 0.34, 0.25) + vec3(0.010, 0.008, 0.006), a0_s1 * 0.78); }",
}
## Chi nelle UV tiene dei dati (la casella della parte, la curvatura) e non una venatura: lì i quadretti si posano sul corpo a riposo, dov'è scritto in questo dato del vertice.
## Con le UV, uguali su tutta la parte, ogni pixel ne pescava uno a caso: il pelo scuro era pieno di puntini.
const SUL_CORPO := {"bestia": "pl", "destriero": "rp", "destriero_finimenti": "rp"}
## Le figure alte cinque metri: a 32 quadretti per metro le chiazze di muschio e di smalto erano una tuta mimetica.
const FITTI := {"capo_colosso": 2.5, "capo_dormiente": 2.5, "capo_madre": 2.0, "capo_sedeva": 2.0}
## La grana a pixel di ciò che era a tinta liscia (Edifici._materia_piana): una pietra grigia stesa sul mondo dai tre lati.
static var _lisci: Array[StandardMaterial3D] = []
static var _grana: ImageTexture
static func grana(m: StandardMaterial3D) -> void:
	_lisci.append(m)
	_da_grana(m, acceso())


static func _da_grana(m: StandardMaterial3D, si: bool) -> void:
	if si and _grana == null:
		var im := Mondo.leggi_immagine("res://texture/antico/grana.png")
		im.generate_mipmaps()
		_grana = ImageTexture.create_from_image(im)
	m.albedo_texture = _grana if si else null
	m.uv1_triplanar = si
	m.uv1_world_triplanar = si
	m.uv1_scale = Vector3.ONE * 0.25
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC if si else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.metallic_specular = 0.1 if si else 0.5


## Accende o spegne lo stile su tutti gli shader del gioco: i materiali restano gli stessi, coi loro parametri.
static func traduci_tutti(acceso: bool) -> void:
	# le ombre morbide di Godot sono un retino di puntini: qui l'orlo è netto, e costa anche meno
	var ombre := RenderingServer.SHADOW_QUALITY_HARD if acceso else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	RenderingServer.directional_soft_shadow_filter_set_quality(ombre)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD if acceso else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	for m in _lisci:
		_da_grana(m, acceso)
	if not acceso:
		for f in _prima:
			(_tenuti[f] as Shader).code = _prima[f]
		_prima.clear()
		_tenuti.clear()
		return
	if not _prima.is_empty():
		return
	for f in ResourceLoader.list_directory("res://shader"):
		if not f.ends_with(".gdshader") or FUORI.any(func(x: String) -> bool: return f.begins_with(x)):
			continue
		var via := "res://shader/" + f
		var s: Shader = load(via)
		if s == null or (s.get_mode() != Shader.MODE_SPATIAL and not RIFATTI.has(f)):
			continue
		var nuovo := (load("res://shader/%s.gdshader" % RIFATTI[f]) as Shader).code if RIFATTI.has(f) else traduci(s.code, String(RITOCCHI.get(f.get_basename(), "")), String(SUL_CORPO.get(f.get_basename(), "")), float(FITTI.get(f.get_basename(), 1.0)))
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


## Dove finisce la parentesi che si apre appena prima di `da`.
static func _chiusa(c: String, da: int, apre := "(", chiude := ")") -> int:
	var livello := 1
	var i := da
	while i < c.length() and livello > 0:
		livello += int(c[i] == apre) - int(c[i] == chiude)
		i += 1
	return i


## Le variabili del fragment scritte una volta sola: nome → da che cosa vengono. Servono a `_disteso`.
static func _locali(corpo: String) -> Dictionary:
	var out := {}
	var volte := {}
	for m in RegEx.create_from_string("(?<![\\w.])(\\w+)(?:\\s*\\.\\s*[xyzwrgba]+)?\\s*(?:[-+*/]=|=(?!=))").search_all(corpo):
		volte[m.get_string(1)] = int(volte.get(m.get_string(1), 0)) + 1
	for m in RegEx.create_from_string("(?<![\\w.])(?:const\\s+)?(?:float|vec2|vec3|vec4|mat2|mat3)\\s+(?=\\w+\\s*[=,;])").search_all(corpo):
		var i := m.get_end()
		while true:                                     # «float a = …, b = …;»: una alla volta
			var j := i
			while j < corpo.length() and corpo[j].is_valid_identifier() or (j < corpo.length() and corpo[j].is_valid_int()):
				j += 1
			var nome := corpo.substr(i, j - i)
			while j < corpo.length() and corpo[j] in [" ", "\t", "\n"]:
				j += 1
			var valore := ""
			if j < corpo.length() and corpo[j] == "=":
				var da := j + 1
				j = da
				var livello := 0
				while j < corpo.length() and not (livello == 0 and corpo[j] in [",", ";"]):
					livello += int(corpo[j] in ["(", "["]) - int(corpo[j] in [")", "]"])
					j += 1
				valore = corpo.substr(da, j - da).strip_edges()
			if nome != "":
				out[nome] = valore if int(volte.get(nome, 0)) == 1 and not out.has(nome) else ""
			if j >= corpo.length() or corpo[j] != ",":
				break
			i = j + 1
			while i < corpo.length() and corpo[i] in [" ", "\t", "\n"]:
				i += 1
	return out


## Un'espressione senza variabili del fragment: al loro posto, quello che c'è scritto dentro. Vuota se non si può (allora si lascia com'è).
static func _disteso(e: String, locali: Dictionary, giri := 0) -> String:
	if giri > 6 or e.length() > 1600:
		return ""
	var r := RegEx.create_from_string("(?<![\\w.])([A-Za-z_]\\w*)")
	var out := ""
	var da := 0
	var toccata := false
	for m in r.search_all(e):
		var n := m.get_string(1)
		if not locali.has(n):
			continue
		if String(locali[n]) == "":
			return ""
		out += e.substr(da, m.get_start() - da) + "(" + String(locali[n]) + ")"
		da = m.get_end()
		toccata = true
	out += e.substr(da)
	return _disteso(out, locali, giri + 1) if toccata else out


## Quanto cambia una cosa da un punto all'altro dello schermo (dFdx, dFdy, fwidth) va misurato sul disegno di prima: su quello fermo a quadretti fa zero dentro il quadretto e salta
## sul bordo. E niente di più piccolo di un quadretto si deve vedere: `a0_k` dice quante volte il quadretto è più grande del punto dello schermo.
## Così anche le texture si leggono già ridotte alla misura giusta, da vicino e da lontano. I pezzi già sistemati si mettono via con un segnaposto.
static func _misure(corpo: String, via: Array) -> String:
	var locali := _locali(corpo)
	var r := RegEx.create_from_string("(?<![\\w.])(dFdx|dFdy|fwidth|texture)\\s*\\(")
	var da := 0
	while true:
		var m := r.search(corpo, da)
		if m == null:
			return corpo
		var fine := _chiusa(corpo, m.get_end())
		var dentro := corpo.substr(m.get_end(), fine - 1 - m.get_end())
		var che := m.get_string(1)
		if che == "texture":
			var v := dentro.find(",")
			var coord := dentro.substr(v + 1).strip_edges()
			var u := _disteso(coord, locali)
			# la coordinata di una pila ha tre numeri, ma lo strato non sfuma
			var pila := coord.begins_with("vec3(") or u.begins_with("vec3(")
			if u != "":
				via.append("(dFdx(%s)%s * a0_k)" % [u, ".xy" if pila else ""])
				via.append("(dFdy(%s)%s * a0_k)" % [u, ".xy" if pila else ""])
				corpo = corpo.substr(0, m.get_start()) + "textureGrad(" + dentro + ", \u00a7%d\u00a7, \u00a7%d\u00a7)" % [via.size() - 2, via.size() - 1] + corpo.substr(fine)
			else:
				corpo = corpo.substr(0, m.get_start()) + "textureGrad(" + dentro + ", vec2(1.0 / max(a0_grana, 64.0), 0.0), vec2(0.0, 1.0 / max(a0_grana, 64.0)))" + corpo.substr(fine)
			da = m.get_start() + 12
		else:
			var u := _disteso(dentro, locali)
			if u != "":
				via.append("(%s(%s) * a0_k)" % [che, u])
				corpo = corpo.substr(0, m.get_start()) + "\u00a7%d\u00a7" % (via.size() - 1) + corpo.substr(fine)
				da = m.get_start() + 3
			else:
				da = m.get_end()
	return corpo


static func traduci(codice: String, ritocco := "", sul_corpo := "", fitto := 1.0) -> String:
	var c := _per_esteso(_senza_note(codice))
	# la notte dei villaggi (`di_notte(colore)`) la fa la passata finale: qui torna il colore com'è. Il nome è riservato: una `di_notte` che riceve altro restituirebbe quello (nel Giardino era la normale: colonne iridate)
	c = RegEx.create_from_string("(vec3\\s+di_notte\\s*\\(\\s*vec3\\s+(\\w+)\\s*\\)\\s*\\{)").sub(c, "$1 if (true) return $2; ", true)
	# il finto rilievo vive delle differenze fra pixel vicini dello schermo: su un disegno fermo a quadretti diventa rumore
	c = RegEx.create_from_string("(vec3\\s+rilievo\\s*\\(\\s*vec3\\s+(\\w+)[^)]*\\)\\s*\\{)").sub(c, "$1\n\tif (true) { return $2; }", true)
	# la luna azzurra del vestito di prima: un filo sui profili e un velo sulle facce rivolte in su. Fra torce e ruggine era un contorno lilla, e a quadretti sgranava
	c = RegEx.create_from_string("vec3\\(0\\.3[0-4], 0\\.(?:30|40|42|44), 0\\.8[05]?\\d?\\)").sub(c, "vec3(0.12, 0.105, 0.095)", true)
	c = RegEx.create_from_string("vec3\\((?:0\\.46, 0\\.60|0\\.62, 0\\.74), 1\\.0\\)").sub(c, "vec3(0.74, 0.69, 0.64)", true)
	var testa := RegEx.create_from_string("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{").search(c)
	if testa == null:
		return ""
	var da := testa.get_end()
	var fine := _chiusa(c, da, "{", "}")
	var corpo := c.substr(da, fine - 1 - da)
	# i dati che arrivano dal vertice, coi loro tipi
	var dati := {"UV": "vec2", "UV2": "vec2", "COLOR": "vec4", "VERTEX": "vec3"}
	for m in RegEx.create_from_string("(?m)^\\s*varying\\s+(?:smooth\\s+)?(float|vec2|vec3|vec4)\\s+([^;]+);").search_all(c):
		for nome in m.get_string(2).split(","):
			dati[nome.strip_edges()] = m.get_string(1)
	var con_uv := sul_corpo == "" and RegEx.create_from_string("(?<![\\w.])UV\\b").search(corpo) != null
	var prima := "\n\tfloat a0_grana = 0.0, a0_k = 1.0, a0_punto = sqrt(length(cross(dFdx(VERTEX), dFdy(VERTEX))));\n"
	if con_uv:
		prima += "\tvec2 a0_u = UV;\n"
	else:                                      # chi non ha una venatura sua si ferma sui quadretti del mondo, dal lato da cui lo si guarda
		prima += "\tvec3 a0_pw = " + (sul_corpo if sul_corpo != "" else "(INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz") + ", a0_nw = abs(cross(dFdx(a0_pw), dFdy(a0_pw)));\n"
		prima += "\tvec2 a0_u = a0_nw.y > max(a0_nw.x, a0_nw.z) ? a0_pw.xz : (a0_nw.x > a0_nw.z ? a0_pw.zy : a0_pw.xy);\n"
	prima += "\tvec2 a0_dx = dFdx(a0_u), a0_dy = dFdy(a0_u), a0_s = vec2(0.0), a0_gg = vec2(1.0);\n\tfloat a0_det = a0_dx.x * a0_dy.y - a0_dx.y * a0_dy.x;\n"
	prima += "\tif (abs(a0_det) > 1e-12) {\n\t\ta0_grana = %s;\n" % ("exp2(clamp(floor(log2(a0_punto / sqrt(abs(a0_det)) * %.1f) + 0.5), 2.0, 11.0))" % PIXEL if con_uv else "%.1f" % (PIXEL_MONDO * fitto))
	if con_uv:
		# dove la venatura è tirata molto più da una parte che dall'altra (anelli, strisce, corde) i quadretti si restringono da quella parte: sennò su un'onda d'urto erano mattoni di mezzo metro
		prima += "\t\tvec3 a0_pu = (dFdx(VERTEX) * a0_dy.y - dFdy(VERTEX) * a0_dx.y) / a0_det, a0_pv = (dFdy(VERTEX) * a0_dx.x - dFdx(VERTEX) * a0_dy.x) / a0_det;\n"
		prima += "\t\ta0_gg.x = exp2(floor(0.25 * log2(max(dot(a0_pu, a0_pu), 1e-8) / max(dot(a0_pv, a0_pv), 1e-8)) + 0.5)); a0_gg.y = 1.0 / a0_gg.x;\n"
	prima += "\t\ta0_gg *= a0_grana;\n"
	prima += "\t\tvec2 a0_m = (floor(a0_u * a0_gg) + 0.5) / a0_gg - a0_u;\n\t\ta0_s = vec2(a0_dy.y * a0_m.x - a0_dy.x * a0_m.y, a0_dx.x * a0_m.y - a0_dx.y * a0_m.x) / a0_det;\n"
	prima += "\t\tfloat a0_l = length(dFdx(VERTEX) * a0_s.x + dFdy(VERTEX) * a0_s.y);\n\t\ta0_s *= min(1.0, 0.06 / max(a0_l, 1e-4));\n"
	prima += "\t\ta0_k = max(1.0, 0.9 / (a0_grana * sqrt(abs(a0_det))));\n\t}\n"
	var via: Array = []
	corpo = _misure(corpo, via)
	for nome: String in dati:
		if RegEx.create_from_string("\\b" + nome + "\\s*(?:\\.[xyzwrgba]+\\s*)?[-+*/]?=(?!=)").search(corpo) != null:
			continue                                                  # lo riscrive lui: si lascia stare
		var usa := RegEx.create_from_string("(?<![\\w.])" + nome + "\\b")
		if nome != "VERTEX" and usa.search(corpo) == null:
			continue
		corpo = usa.sub(corpo, "a_" + nome, true)
		prima += "\t%s a_%s = %s + dFdx(%s) * a0_s.x + dFdy(%s) * a0_s.y;\n" % [dati[nome], nome, nome, nome, nome]
	for i in range(via.size() - 1, -1, -1):
		corpo = corpo.replace("\u00a7%d\u00a7" % i, via[i])
	var piatto := c.contains("unshaded")
	var toni := "48.0" if c.contains("blend_add") else "13.0"          # la luce che si somma sul buio, a tredici toni, era a gradini: aloni a cipolla, raggi a strisce
	var dopo := "\n\t{\n\t\tfloat a0_lu = dot(max(ALBEDO, vec3(0.0)), vec3(0.30, 0.59, 0.11));\n\t\t" + ritocco + "\n\t\tfloat a0_g = fract(sin(dot(floor(a0_u * max(a0_gg, vec2(1.0))), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;\n"
	dopo += "\t\tfloat a0_l = sqrt(max(dot(max(ALBEDO, vec3(0.0)), vec3(0.30, 0.59, 0.11)), 1e-5));\n"
	dopo += "\t\tfloat a0_q = (floor(a0_l * %s + a0_g * %s + 0.5)) / %s;\n\t\tALBEDO *= clamp(a0_q * a0_q / (a0_l * a0_l), 0.0, 1.6);\n" % [toni, "0.0" if piatto else "0.3 * min(1.0, 2.0 / a0_k + 0.0)" if con_uv else "0.3", toni]
	if not piatto:
		dopo += "\t\tLIGHT_VERTEX = a_VERTEX;\n\t\tROUGHNESS = 1.0;\n\t\tSPECULAR = 0.12;\n\t\tMETALLIC *= 0.25;\n"
	dopo += "\t}\n"
	return c.substr(0, da) + prima + corpo + dopo + c.substr(fine - 1)

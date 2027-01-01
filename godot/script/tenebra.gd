class_name Tenebra
extends Node
## L'aria del mondo: cielo, luce, nebbia e passata finale, che cambiano con l'ora, la zona e il tempo che fa.
##  - di giorno il mondo ha i suoi colori (cielo azzurro, sole, appena un po' di colore in più: «fiabesco a colori
##    accesi»); di notte è la «notte incantata» nata sul ramo `prova-dark-fantasy`: i grigi prendono la tinta della notte
##    della zona (`tenebra_post`), lune enormi, galassie, aurore, funghi e cristalli che brillano, lucciole;
##  - il cielo è una cupola (`tenebra_cielo`) che fa tutte le ore: sole, nubi, alba e tramonto, stelle e astri;
##  - l'ora e il tempo li tiene cielo.gd (li manda il server); qui si mescolano le tavolozze: GIORNO[zona] → NOTTE della
##    zona (`TAVOLOZZE`), il caldo dell'alba e del tramonto, poi il meteo (cielo coperto, nebbia, sabbia, lampi);
##  - dentro le Prove del Sigillo l'ambiente resta il loro: qui solo la passata finale.
## Impostazioni.stile: 2 giorno e notte come nel mondo (di base), 0 sempre giorno, 1 sempre notte (con i completi scuri
## `<classe>_t` e il velo sui personaggi della prova di stile). Le zone passano una nell'altra in un paio di secondi.

const Forme := preload("res://script/forme_armi.gd")

## ombra/mezzo/luce: tavolozza della passata finale; alto/basso/nubi/astro: cielo; tipo 0 eclissi, 1 luna.
## Terza stesura, «notte incantata» (l'autore ha mandato una ventina di immagini di spunto: notti blu e viola, lune
## enormi e colorate, galassie, aurore sulla neve, selciati violacei, acqua, funghi e fiori che brillano; «deve essere
## originale ma con effetti ad alta risoluzione, texture in questo stile»). ombra/mezzo/luce: la tinta che prendono i
## grigi; alto/basso/nubi/astro: cielo; tipo 0 eclissi, 1 luna; grande: raggio dell'astro; aurora, galassia, guglie 0-1.
const TAVOLOZZE := {
	"sangue": {"ombra": Color(0.01, 0.012, 0.07), "mezzo": Color(0.30, 0.24, 0.66), "luce": Color(0.82, 0.86, 1.0),
		"alto": Color(0.008, 0.015, 0.09), "basso": Color(0.07, 0.13, 0.46), "nubi": Color(0.16, 0.14, 0.46), "astro": Color(0.74, 0.84, 1.0), "tipo": 1.0,
		"grande": 0.15, "stelle": 1.0, "aurora": 0.0, "galassia": 0.75, "guglie": 0.7,
		"nebbia": Color(0.05, 0.08, 0.3), "densita": 0.0042, "sole": Color(0.82, 0.88, 1.0), "sole_e": 0.85, "amb": Color(0.5, 0.55, 0.85), "amb_e": 0.62,
		"forza": 0.62, "soglia": 0.36, "colore": 1.3},
	"borgo": {"ombra": Color(0.015, 0.012, 0.07), "mezzo": Color(0.34, 0.25, 0.62), "luce": Color(1.0, 0.86, 0.7),
		"densita": 0.003, "forza": 0.5},
	"gelo": {"ombra": Color(0.0, 0.02, 0.09), "mezzo": Color(0.2, 0.4, 0.8), "luce": Color(0.85, 0.95, 1.0),
		"alto": Color(0.01, 0.02, 0.1), "basso": Color(0.5, 0.25, 0.55), "nubi": Color(0.2, 0.25, 0.55), "astro": Color(0.9, 0.95, 1.0), "tipo": 1.0,
		"grande": 0.09, "stelle": 1.0, "aurora": 1.0, "galassia": 0.0, "guglie": 0.0,
		"nebbia": Color(0.1, 0.2, 0.45), "densita": 0.0045, "sole": Color(0.8, 0.9, 1.0), "sole_e": 0.9, "amb": Color(0.5, 0.65, 0.9), "amb_e": 0.7,
		"forza": 0.66, "soglia": 0.34, "colore": 1.45},
	# il Borgo dell'Aurora: la neve resta chiara (poca tinta, poco colore in più), cielo pieno di cortine
	"aurora": {"ombra": Color(0.01, 0.03, 0.10), "mezzo": Color(0.46, 0.58, 0.86), "luce": Color(0.96, 0.98, 1.0),
		"alto": Color(0.008, 0.02, 0.09), "basso": Color(0.08, 0.26, 0.40), "nubi": Color(0.15, 0.25, 0.5), "astro": Color(0.92, 0.96, 1.0), "tipo": 1.0,
		"grande": 0.07, "stelle": 1.0, "aurora": 1.0, "galassia": 0.35, "guglie": 0.0,
		"nebbia": Color(0.10, 0.2, 0.42), "densita": 0.0034, "sole": Color(0.86, 0.92, 1.0), "sole_e": 0.9, "amb": Color(0.56, 0.68, 0.9), "amb_e": 0.7,
		"forza": 0.36, "soglia": 0.34, "colore": 1.08},
	# il Giardino della Luna Sommersa (Prova all'aperto): luna enorme e galassia sopra le siepi
	"giardino": {"ombra": Color(0.01, 0.015, 0.07), "mezzo": Color(0.3, 0.3, 0.7), "luce": Color(0.9, 0.9, 1.0),
		"alto": Color(0.008, 0.012, 0.08), "basso": Color(0.09, 0.1, 0.4), "nubi": Color(0.2, 0.16, 0.5), "astro": Color(0.86, 0.9, 1.0), "tipo": 1.0,
		"grande": 0.24, "stelle": 1.0, "aurora": 0.0, "galassia": 1.0, "guglie": 0.0,
		"nebbia": Color(0.05, 0.07, 0.26), "densita": 0.005, "sole": Color(0.78, 0.84, 1.0), "sole_e": 0.9, "amb": Color(0.5, 0.56, 0.85), "amb_e": 0.95,
		"forza": 0.45, "soglia": 0.27, "colore": 1.02},
	"selva": {"ombra": Color(0.0, 0.02, 0.05), "mezzo": Color(0.12, 0.3, 0.45), "luce": Color(0.75, 1.0, 0.9),
		"alto": Color(0.0, 0.03, 0.07), "basso": Color(0.05, 0.36, 0.36), "nubi": Color(0.05, 0.25, 0.2), "astro": Color(0.4, 1.0, 0.5), "tipo": 1.0,
		"grande": 0.24, "stelle": 0.8, "aurora": 0.0, "galassia": 0.0, "guglie": 0.0,
		"nebbia": Color(0.03, 0.17, 0.2), "densita": 0.0062, "sole": Color(0.85, 0.92, 1.0), "sole_e": 1.0, "amb": Color(0.5, 0.62, 0.82), "amb_e": 0.9,
		"forza": 0.5, "soglia": 0.25, "colore": 1.05},
	"distesa": {"ombra": Color(0.05, 0.0, 0.05), "mezzo": Color(0.42, 0.16, 0.6), "luce": Color(1.0, 0.7, 0.6),
		"alto": Color(0.07, 0.01, 0.14), "basso": Color(0.5, 0.05, 0.2), "nubi": Color(0.3, 0.08, 0.34), "astro": Color(1.0, 0.16, 0.1), "tipo": 0.0,
		"grande": 0.17, "stelle": 0.8, "aurora": 0.0, "galassia": 0.35, "guglie": 0.0,
		"nebbia": Color(0.27, 0.07, 0.21), "densita": 0.005, "sole": Color(1.0, 0.85, 0.85), "sole_e": 1.15, "amb": Color(0.82, 0.58, 0.76), "amb_e": 0.95,
		"forza": 0.5, "soglia": 0.25, "colore": 1.0},
	# Lago del Cielo Capovolto: la notte più limpida del gioco, galassia e aurora sopra lo specchio
	"lago": {"ombra": Color(0.01, 0.02, 0.08), "mezzo": Color(0.2, 0.36, 0.72), "luce": Color(0.9, 0.96, 1.0),
		"alto": Color(0.01, 0.02, 0.1), "basso": Color(0.1, 0.24, 0.52), "nubi": Color(0.16, 0.24, 0.5), "astro": Color(0.94, 0.97, 1.0), "tipo": 1.0,
		"grande": 0.1, "stelle": 1.0, "aurora": 0.7, "galassia": 1.0, "guglie": 0.0,
		"nebbia": Color(0.08, 0.16, 0.38), "densita": 0.0028, "sole": Color(0.84, 0.9, 1.0), "sole_e": 1.0, "amb": Color(0.52, 0.64, 0.92), "amb_e": 0.9,
		"forza": 0.34, "soglia": 0.26, "colore": 1.15},
	# Vestigia del Trono Vuoto: notte di cenere, luna pallida enorme e bassa, guglie nere all'orizzonte
	"vestigia": {"ombra": Color(0.03, 0.03, 0.08), "mezzo": Color(0.34, 0.3, 0.55), "luce": Color(0.94, 0.9, 1.0),
		"alto": Color(0.03, 0.03, 0.1), "basso": Color(0.3, 0.24, 0.46), "nubi": Color(0.26, 0.22, 0.38), "astro": Color(0.9, 0.86, 1.0), "tipo": 1.0,
		"grande": 0.26, "stelle": 1.0, "aurora": 0.0, "galassia": 0.3, "guglie": 1.0,
		"nebbia": Color(0.17, 0.15, 0.3), "densita": 0.0048, "sole": Color(0.84, 0.84, 1.0), "sole_e": 1.15, "amb": Color(0.58, 0.56, 0.8), "amb_e": 1.2,
		"forza": 0.4, "soglia": 0.2, "colore": 1.0},
	# Arena del Loto: cremisi e oro su un blu-viola profondo. Il rosso lo portano la luna, le vene dei petali e i bracieri; pietra e ombre restano fredde.
	# (`ombra` blu e contrasto basso: la passata finale non schiaccia le ombre sul nero. `alto` e `basso` stanno bassi: il blu lontano dalla luna lo mette già `chiaro_di_luna`)
	"arena": {"ombra": Color(0.042, 0.036, 0.135), "mezzo": Color(0.225, 0.20, 0.50), "luce": Color(1.0, 0.87, 0.88),
		"alto": Color(0.024, 0.028, 0.118), "basso": Color(0.133, 0.093, 0.276), "nubi": Color(0.16, 0.105, 0.27), "astro": Color(1.0, 0.44, 0.50), "tipo": 1.0,
		"grande": 0.22, "stelle": 1.0, "aurora": 0.0, "galassia": 0.0, "guglie": 0.0,
		"nebbia": Color(0.115, 0.088, 0.275), "densita": 0.0036, "sole": Color(1.0, 0.88, 0.90), "sole_e": 1.2, "amb": Color(0.56, 0.55, 0.88), "amb_e": 1.15,
		"forza": 0.36, "soglia": 0.22, "colore": 1.12, "contrasto": 1.15, "scuro": 0.90},
	# dentro le Prove l'ambiente resta il loro (ogni ala ha il suo tema): solo più colore e contorni
	# (le Prove al chiuso sono buie con pozze di luce: soglia bassa e poco contrasto, sennò i muri in ombra diventano neri)
	"cripta": {"ombra": Color(0.012, 0.0, 0.05), "mezzo": Color(0.32, 0.24, 0.6), "luce": Color(1.0, 0.9, 0.95), "forza": 0.22, "soglia": 0.15, "colore": 1.4, "contrasto": 1.12, "scuro": 0.95},
	"forgia": {"ombra": Color(0.05, 0.0, 0.02), "mezzo": Color(0.55, 0.2, 0.2), "luce": Color(1.0, 0.85, 0.6), "forza": 0.2, "soglia": 0.16, "colore": 1.4, "contrasto": 1.12, "scuro": 0.95},
}
## Di giorno, zona per zona (quello che manca viene da "sangue"; ombra/mezzo/luce e l'astro restano quelli della notte:
## di giorno la tinta non si applica, `forza` 0). Le mappe lontane prendono cielo, nebbia e sole dal loro `tema`, e da qui quello che il tema non dice.
const GIORNO := {
	"sangue": {"alto": Color(0.15, 0.36, 0.78), "basso": Color(0.70, 0.81, 0.93), "nubi": Color(1.0, 0.98, 0.95),
		"nebbia": Color(0.60, 0.71, 0.86), "densita": 0.0016, "sole": Color(1.0, 0.94, 0.82), "sole_e": 1.15, "amb": Color(0.62, 0.72, 0.92), "amb_e": 0.6,
		"stelle": 0.0, "aurora": 0.0, "galassia": 0.0, "guglie": 0.0,
		"forza": 0.0, "soglia": 0.36, "colore": 1.12, "contrasto": 1.05, "scuro": 1.0, "fondo": 0.0, "bordi": 0.16, "nitidezza": 0.22,
		"glow": 0.7, "bloom": 0.05, "glow_soglia": 1.1},
	"borgo": {"amb": Color(0.68, 0.74, 0.9)},
	"gelo": {"alto": Color(0.22, 0.42, 0.76), "basso": Color(0.80, 0.87, 0.95), "nebbia": Color(0.74, 0.82, 0.92), "densita": 0.0024,
		"sole": Color(0.96, 0.96, 0.92), "amb": Color(0.66, 0.76, 0.95), "colore": 1.06},
	"aurora": {"alto": Color(0.20, 0.44, 0.80), "basso": Color(0.84, 0.90, 0.97), "nebbia": Color(0.80, 0.87, 0.95), "densita": 0.0022,
		"sole": Color(1.0, 0.97, 0.9), "sole_e": 1.05, "amb": Color(0.7, 0.8, 0.97), "amb_e": 0.62, "colore": 1.04},
	# l'Arena: sole caldo, aria pulita, colori accesi. L'ombra è quasi neutra: azzurra, faceva blu le gradinate, che al sole danno le spalle
	"arena": {"nubi": Color(1.0, 1.0, 1.0), "amb": Color(0.80, 0.82, 0.93), "amb_e": 0.62, "colore": 1.24, "contrasto": 1.10, "soglia": 0.34},
}
## Le catene di monti dipinte in fondo al cielo (tenebra_cielo.gdshader), dietro a quelle vere: quanto sono alte e di che forma
## (0 pilastri, 1 tavolati, 2 creste, 3 monti innevati). Le stesse di giorno e di notte: cambia solo l'aria.
const MONTI := {"selva": [1.0, 0.0], "arena": [0.9, 0.0], "distesa": [0.85, 1.0], "vestigia": [1.0, 2.0], "lago": [1.0, 3.0]}
## I valori che servono a dipingere il cielo altrove (cielo.gdshaderinc): li copia `copia_cielo`.
const VALORI_CIELO := ["alto", "basso", "nubi", "astro", "astro_dir", "astro_forza", "tipo", "grande", "sole_dir", "sole_col", "sole_forza", "orizzonte",
	"orizzonte_forza", "coperto", "lampo", "foschia", "foschia_forza", "stelle", "aurora", "galassia", "guglie_forza", "monti", "monti_forma", "aria_monti", "velo_cielo"]
static var volta: ShaderMaterial        # la cupola di adesso
const CHIAVI_COLORE := ["ombra", "mezzo", "luce", "alto", "basso", "nubi", "astro", "nebbia", "sole", "amb"]
const CHIAVI_NUMERO := ["tipo", "densita", "sole_e", "amb_e", "forza", "soglia", "colore", "grande", "stelle", "aurora", "galassia", "guglie",
	"contrasto", "scuro", "fondo", "bordi", "nitidezza", "glow", "bloom", "glow_soglia"]
## Quello che le tavolozze della notte non dicono (passata finale e bagliore).
const NOTTE_BASE := {"contrasto": 1.25, "scuro": 0.82, "fondo": 1.0, "bordi": 0.5, "nitidezza": 0.4, "glow": 1.0, "bloom": 0.12, "glow_soglia": 0.95}
## Valori in più che non stanno nelle tavolozze: li calcola `_meta_valori` dall'ora e dal tempo.
const CHIAVI_CIELO := ["astro_forza", "sole_forza", "orizzonte_forza", "coperto", "luce_ombra"]

var gioco
var env: Environment                 # l'ambiente all'aperto di questo stile (uno solo: cambia colore con la zona)
var _strato: CanvasLayer
var _post: ShaderMaterial
var _cupola: MeshInstance3D
var _cielo: ShaderMaterial
var _cristalli: Node3D
var _lucciole: GPUParticles3D
var _acqua_base = null             # colore dell'acqua della grafica di sempre
var _acque: Array = []               # i materiali dell'acqua del mondo (cercati una volta)
var _prova := ""                     # dentro una Prova del Sigillo: quale
var _giorno_mappe: Dictionary = {}   # tavolozze di giorno delle mappe lontane, ricavate dal loro tema
var _luce_base: Transform3D          # dov'era il sole della scena (le Prove all'aperto tengono quello)
var _seminato := false
var _notte_ora := 0.0                # l'ultima `notte` messa agli shader
static var buio := 0.0              # la stessa, per chi non ha il nodo sotto mano (fuochi: di giorno fanno meno luce)
static var chi := Vector3.INF        # dov'è chi gioca (gioco.gd, a ogni fotogramma): per chi gli si scosta, come i fuochi fatui
static var cielo_alto := Color(0.3, 0.55, 0.85)     # i colori del cielo di adesso, per chi li riflette (lago.gd)
static var cielo_basso := Color(1.0, 0.85, 0.76)
static var cielo_stelle := 0.0
var _nebbia: FogVolume               # nebbia bassa del mondo dei regni (shader/nebbia_bassa.gdshader)
static var aria_ora := Vector3(0.2, 0.2, 0.2)          # la tinta che ha adesso la nebbia in fondo, lineare: la prendono anche la pioggia e la polvere (tempo_antico.gd)
var _lume_mio: OmniLight3D           # il lume del viandante: una luce calda attorno a chi gioca, di notte e nelle Prove
var _mat_nebbia: ShaderMaterial
var _nebbia_mappa: FogVolume          # i banchi bassi delle mappe lontane (Selva, Distesa, Arena)
var _mat_mappe: Dictionary = {}       # id della mappa → materiale con le sue altezze
var _rumore_nebbia: NoiseTexture3D
const BANCHI_MAPPE := {"selva": 1.5, "distesa": 0.55, "arena": 0.42, "vestigia": 0.85, "lago": 0.35}     # quanta nebbia bassa, rispetto al mondo dei regni
const VELO_MAPPE := {"arena": 0.3}      # di giorno: quanto velo d'aria, rispetto al mondo dei regni (nell'arena si combatte a cinquanta metri: dev'essere pulita)
const BASSA := {"arena": Color(0.60, 0.50, 0.44)}      # di notte la nebbia a terra va verso questo colore: dove la luna è rossa, col bianco azzurro di tutte le altre faceva lilla
var _t_luci := 0.0
var _ora: Dictionary = {}
var _meta := "sangue"
var _zona := ""
var _dentro := false
var _conta := 0.0
var _t_meta := 0.0
var _meta_v := {}
static var _veli: Dictionary = {}    # colore → materiale del velo dei personaggi
var _giro := 0                       # a ogni fotogramma si guarda un'entità (i modelli si rifanno quando cambia l'equipaggiamento)
var _velati := false

## Colore del contorno acceso: per classe ai giocatori, rosso ai nemici, oro spento ai PNG.
const ACCENTI := {"lama": Color(0.35, 0.62, 1.0), "ombra": Color(0.72, 0.28, 1.0), "mietitore": Color(1.0, 0.16, 0.08), "negromante": Color(0.45, 1.0, 0.28)}


## La prova di stile «sempre notte»: completi scuri `<classe>_t`, velo e occhi accesi sui personaggi.
static func scuro() -> bool:
	return Impostazioni.stile == 1


func _ready() -> void:
	_strato = CanvasLayer.new()
	_strato.layer = -1                       # sopra il 3D, sotto tutta l'interfaccia
	add_child(_strato)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = preload("res://shader/tenebra_post.gdshader")
	r.material = _post
	_strato.add_child(r)
	_cupola = MeshInstance3D.new()
	var sfera := SphereMesh.new()
	sfera.radius = 1.0
	sfera.height = 2.0
	sfera.radial_segments = 48
	sfera.rings = 24
	_cupola.mesh = sfera
	_cielo = ShaderMaterial.new()
	_cielo.shader = preload("res://shader/tenebra_cielo.gdshader")
	_cielo.set_shader_parameter("nubi_falda", preload("res://texture/nubi_falda.png"))          # le nubi dipinte dello stile antico
	_cielo.set_shader_parameter("nubi_banco", preload("res://texture/nubi_banco.png"))
	_cielo.set_shader_parameter("monti_falda", preload("res://texture/antico/monti.png"))          # e i monti in fondo (monti_antichi.gdshaderinc)
	volta = _cielo
	_cupola.material_override = _cielo
	_cupola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cupola.extra_cull_margin = 16384.0
	add_child(_cupola)
	_ora = _copia(TAVOLOZZE.sangue)
	for c in CHIAVI_CIELO:
		_ora[c] = 0.0
	_ora["orizzonte"] = Color(1.0, 0.5, 0.25)
	_ora["sole_disco"] = Color(1.0, 0.95, 0.85)


## La tavolozza della notte di una zona, completa (quello che manca viene da "sangue").
func _copia(t: Dictionary) -> Dictionary:
	var o := (TAVOLOZZE.sangue as Dictionary).duplicate()
	for k in NOTTE_BASE:
		o[k] = NOTTE_BASE[k]
	for k in t:
		o[k] = t[k]
	return o


## La tavolozza del giorno di una zona: parte da quella della notte (per le chiavi che di giorno non contano),
## poi "sangue" di giorno, poi la sua. Le mappe lontane: cielo, nebbia e sole del tema (shared/mappe.js).
func _copia_giorno(nome: String, notte: Dictionary) -> Dictionary:
	var o := notte.duplicate()
	for k in GIORNO.sangue:
		o[k] = GIORNO.sangue[k]
	var sua: Dictionary = GIORNO.get(nome, {})
	if Mappe.definizioni().has(nome):
		if not _giorno_mappe.has(nome):
			var tema: Dictionary = Mappe.definizioni()[nome].get("tema", {})
			var g := {}
			if tema.has("cielo"):
				g["alto"] = Color(String(tema.cielo))
				g["basso"] = Color(String(tema.orizzonte))
				g["nebbia"] = Color(String(tema.nebbia))
				g["densita"] = float(tema.densita)
				g["sole"] = Color(String(tema.sole))
				g["sole_e"] = float(tema.luce)
				g["amb"] = Color(String(tema.orizzonte)).lerp(Color(0.62, 0.72, 0.92), 0.5)
			g.merge(sua, true)
			_giorno_mappe[nome] = g
		sua = _giorno_mappe[nome]
	for k in sua:
		o[k] = sua[k]
	return o


## L'ambiente all'aperto: quello della scena, senza cielo vero (c'è la cupola) e con la luce d'ambiente a colore fisso.
func _prepara_env(base: Environment) -> void:
	env = base.duplicate() as Environment
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_aerial_perspective = 0.0
	env.fog_sun_scatter = 0.0
	env.fog_sky_affect = 0.0
	env.fog_light_energy = 1.0
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.0
	env.adjustment_saturation = 1.0
	# nebbia volumetrica (Forward+): fasci di luce fra gli alberi, aloni attorno alle lanterne, banchi bassi sul terreno
	env.volumetric_fog_enabled = Impostazioni.qualita >= 1
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_detail_spread = 2.2
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_ambient_inject = 0.35
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true


## Chiamata da Gioco._ambiente dopo che ha scelto l'ambiente di sempre: zona = "" mondo aperto, id di una mappa lontana,
## oppure "cripta" (dentro una Prova: `prova` dice quale).
func zona(z: String, dentro: bool, prova: String, we: WorldEnvironment, base: Environment) -> void:
	_zona = z
	_prova = prova if dentro else ""
	_dentro = dentro and not Cripta.all_aperto(prova)      # una Prova all'aperto (il giardino) ha cielo, luna e lucciole
	Antico.passata(_post, Antico.acceso())
	_mostra()
	if _dentro:
		_meta = prova if TAVOLOZZE.has(prova) else "cripta"
		return
	if env == null:
		_prepara_env(base)
	we.environment = env
	if dentro:
		_meta = prova if TAVOLOZZE.has(prova) else "sangue"
	else:
		_meta = z if TAVOLOZZE.has(z) else _zona_aperta()
	_conta = 0.0


func _mostra() -> void:
	_cupola.visible = not _dentro
	if not _seminato and gioco != null and gioco.mondo != null:
		_seminato = true
		_semina_cristalli()
		_semina_funghi()
		_crea_nebbia()
	if scuro() != _velati and not scuro():
		_togli_veli()


## Nel mondo aperto la tavolozza segue il luogo: villaggi caldi, Altopiano di ghiaccio, il resto viola e blu.
func _zona_aperta() -> String:
	if gioco == null or gioco.me == null:
		return "sangue"
	var n: String = gioco.nome_zona()
	if n.contains("Aurora"):
		return "aurora"
	if n.contains("Altopiano"):
		return "gelo"
	for kid in Dati.KINGDOMS:
		if n == String(Dati.KINGDOMS[kid].villageName):
			return "borgo"
	return "sangue"


## Dove devono arrivare i valori adesso: giorno → notte della zona secondo l'ora, il caldo dell'alba e del tramonto,
## poi il tempo che fa. Dentro una Prova: la sua tavolozza e basta.
func _meta_valori() -> Dictionary:
	var notte := _copia(TAVOLOZZE[_meta])
	# col motore pieno (Forward+) le notti tarate sul vecchio motore venivano troppo chiare: meno luce e nebbia più cupa
	notte["sole_e"] = float(notte.sole_e) * 0.78
	notte["amb_e"] = float(notte.amb_e) * 0.72
	notte["nebbia"] = (notte.nebbia as Color) * 0.6
	Antico.tavolozza(notte, _meta, true)
	var c: Cielo = gioco.cielo if gioco != null else null
	var v := {}
	if _prova != "" or c == null:
		v = notte
		v["astro_forza"] = 1.0
		v["sole_forza"] = 0.0
		v["orizzonte_forza"] = 0.0
		v["coperto"] = 0.0
		v["luce_ombra"] = 1.0
		v["orizzonte"] = Color(1.0, 0.5, 0.25)
		v["sole_disco"] = Color(1.0, 0.95, 0.85)
		return v
	var n := c.notte()
	var giorno := Antico.tavolozza(_copia_giorno(_meta, notte), _meta, false)
	for k in CHIAVI_COLORE:
		v[k] = (giorno[k] as Color).lerp(notte[k], n)
	for k in CHIAVI_NUMERO:
		v[k] = lerpf(float(giorno[k]), float(notte[k]), n)
	v["tipo"] = notte.tipo
	v["grande"] = notte.grande
	# alba e tramonto: orizzonte caldo, sole arancio, nubi rosate
	var cr := c.crepuscolo()
	var caldo := Color(1.0, 0.62, 0.5) if c.mattina() else Color(1.0, 0.48, 0.22)
	v["orizzonte"] = caldo
	v["orizzonte_forza"] = cr * 0.9
	v["alto"] = (v.alto as Color).lerp(Color(0.15, 0.075, 0.085) if Antico.acceso() else Color(0.2, 0.2, 0.5), cr * 0.45)
	v["nubi"] = (v.nubi as Color).lerp(Color(0.66, 0.33, 0.20) if Antico.acceso() else Color(1.0, 0.62, 0.52), cr * 0.6)
	v["nebbia"] = (v.nebbia as Color).lerp(caldo.lerp(v.nebbia, 0.45), cr * 0.55)
	v["sole"] = (v.sole as Color).lerp(Color(1.0, 0.62, 0.36), cr * 0.85)
	v["amb"] = (v.amb as Color).lerp(Color(0.82, 0.64, 0.56) if Antico.acceso() else Color(0.85, 0.66, 0.72), cr * 0.4)
	v["amb_e"] = float(v.amb_e) + cr * 0.14
	v["sole_disco"] = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.55, 0.25), cr)
	v["astro_forza"] = smoothstep(0.35, 0.9, n)
	v["sole_forza"] = 1.0 - smoothstep(0.25, 0.75, n)
	# a metà del crepuscolo la luce passa dal sole alla luna: lì è debole e le ombre svaniscono
	var netta := absf(2.0 * n - 1.0)
	v["luce_ombra"] = smoothstep(0.0, 0.5, netta)
	v["sole_e"] = float(v.sole_e) * (0.3 + 0.7 * pow(netta, 0.7))
	# il tempo che fa
	var cop := float(c.m.nubi)
	var chiuso := smoothstep(0.3, 1.0, cop)
	var grigio := Color(0.46, 0.5, 0.56).lerp(Color(0.035, 0.045, 0.09), n)
	var grigio_basso := Color(0.6, 0.63, 0.67).lerp(Color(0.09, 0.11, 0.2), n)
	v["alto"] = (v.alto as Color).lerp(grigio, chiuso * 0.9)
	v["basso"] = (v.basso as Color).lerp(grigio_basso, chiuso * 0.85)
	v["nubi"] = (v.nubi as Color).lerp(grigio_basso.lightened(0.15), chiuso * 0.6)
	v["nebbia"] = (v.nebbia as Color).lerp(grigio_basso, chiuso * 0.7)
	# la nebbia fitta è chiara: perla di giorno, del colore della luna che la attraversa di notte. Coi colori della zona
	# (azzurro, blu) diventava un muro scuro anche alle nove del mattino
	var fitta := clampf((float(c.m.nebbia) - 4.0) / 13.0, 0.0, 1.0)
	v["nebbia"] = (v.nebbia as Color).lerp(Color(0.82, 0.82, 0.81).lerp(Color(0.14, 0.17, 0.26), n), 0.65 * fitta)
	var sabbia := float(c.m.sabbia)
	if sabbia > 0.01:
		var rossa := Color(0.78, 0.4, 0.24).lerp(Color(0.22, 0.05, 0.1), n)
		if Antico.acceso():          # ruggine anche di notte: cremisi, il cielo restava viola sopra una terra bruna
			rossa = Color(0.70, 0.39, 0.23).lerp(Color(0.205, 0.088, 0.050), n)
		v["nebbia"] = (v.nebbia as Color).lerp(rossa, sabbia * 0.85)
		v["basso"] = (v.basso as Color).lerp(rossa, sabbia * 0.7)
		v["alto"] = (v.alto as Color).lerp(rossa.darkened(0.35), sabbia * 0.5)
	var cenere := float(c.m.get("cenere", 0.0))
	if cenere > 0.01:
		var cinerea := Color(0.5, 0.48, 0.5).lerp(Color(0.12, 0.11, 0.16), n)
		v["nebbia"] = (v.nebbia as Color).lerp(cinerea, cenere * 0.7)
		v["basso"] = (v.basso as Color).lerp(cinerea, cenere * 0.5)
	v["coperto"] = cop
	# il tetto: a trenta metri si deve ancora vedere la sagoma di chi ti viene addosso (di notte l'aria è già più densa di
	# suo, e a questa si somma la nebbia vera di `_nebbia_volumetrica`); la tempesta di sabbia può di più
	v["densita"] = minf(float(v.densita) * float(c.m.nebbia), lerpf(0.0125, 0.0105, n) + 0.009 * sabbia)
	v["sole_e"] = float(v.sole_e) * float(c.m.luce)
	v["amb_e"] = float(v.amb_e) * lerpf(1.0, float(c.m.luce), 0.45 * (1.0 - n)) + 0.1 * n * chiuso      # di notte il maltempo non deve spegnere tutto
	v["stelle"] = float(v.stelle) * (1.0 - chiuso)
	v["galassia"] = float(v.galassia) * (1.0 - chiuso)
	v["aurora"] = float(v.aurora) * (1.0 - chiuso * 0.85)
	v["astro_forza"] = float(v.astro_forza) * (1.0 - chiuso * 0.75)
	v["sole_forza"] = float(v.sole_forza) * (1.0 - chiuso * 0.9)
	v["orizzonte_forza"] = float(v.orizzonte_forza) * (1.0 - chiuso * 0.6)
	v["colore"] = float(v.colore) * (1.0 - 0.1 * chiuso)
	return v


## Passa a un altro materiale il cielo di adesso, com'è dipinto sulla volta.
static func copia_cielo(m: ShaderMaterial) -> void:
	if volta == null:
		return
	for k in VALORI_CIELO:
		var v = volta.get_shader_parameter(k)
		if v != null:
			m.set_shader_parameter(k, v)
	if m.get_shader_parameter("nubi_falda") == null:          # i fogli delle nubi e dei monti dipinti, per chi li riflette (acqua_antica.gdshaderinc)
		for k: String in ["nubi_falda", "nubi_banco", "monti_falda"]:
			m.set_shader_parameter(k, volta.get_shader_parameter(k))


func _process(dt: float) -> void:
	if scuro():
		_vela_un_po()
	elif _velati:
		_togli_veli()
	if gioco != null and gioco.cam != null:
		_cupola.global_position = gioco.cam.global_position
		_cupola.scale = Vector3.ONE * gioco.cam.far * 0.88
		if _lucciole == null:
			_crea_lucciole()
		_lucciole.global_position = gioco.me.global_position + Vector3(0, 1.6, 0) if gioco.me != null else gioco.cam.global_position
	if not _dentro and _zona == "" and _prova == "":
		_conta -= dt
		if _conta <= 0.0:
			_conta = 0.4
			_meta = _zona_aperta()
	# il lume del viandante: di notte chi gioca porta con sé un cerchio di luce calda (nella nebbia fa alone). Sta un passo
	# verso la visuale: si gioca vedendo le figure di spalle, e col lume sopra la testa erano sagome nere
	if gioco != null and gioco.me != null:
		if _lume_mio == null:
			_lume_mio = OmniLight3D.new()
			_lume_mio.light_color = Color(1.0, 0.74, 0.46)
			_lume_mio.omni_range = 11.0
			_lume_mio.omni_attenuation = 1.3
			_lume_mio.shadow_enabled = false
			_lume_mio.light_volumetric_fog_energy = 0.6
			add_child(_lume_mio)
		var verso: Vector3 = gioco.cam.global_position - gioco.me.global_position if gioco.cam != null else Vector3.ZERO
		verso.y = 0.0
		verso = verso.limit_length(1.0) * 1.9
		_lume_mio.global_position = gioco.me.global_position + Vector3(0, 2.9, 0) + verso + verso.cross(Vector3.UP) * 0.35
		_lume_mio.light_energy = 0.85 * smoothstep(0.3, 0.8, _notte_ora) * (0.75 if _dentro else 1.0)
		if Antico.acceso():          # una torcia: più forte, più larga, e trema a scatti
			_lume_mio.omni_range = 14.0
			_lume_mio.light_energy *= 1.75 * (0.90 + 0.14 * fposmod(sin(floorf(Time.get_ticks_msec() / 100.0) * 12.9898) * 43758.5453, 1.0))
		_lume_mio.visible = _lume_mio.light_energy > 0.02
	_schiarisci_figure()
	# le luci dei villaggi (lanterne di pietra) quasi spente di giorno e piene di notte; le falene solo di notte
	_t_luci -= dt
	if _t_luci <= 0.0:
		_t_luci = 0.3
		var quanto := lerpf(0.1, 1.0, smoothstep(0.2, 0.7, _notte_ora))
		for l in get_tree().get_nodes_in_group("luci_notte"):
			(l as Light3D).light_energy = float(l.get_meta("energia", 1.0)) * quanto
		for f in get_tree().get_nodes_in_group("falene"):
			(f as GPUParticles3D).emitting = _notte_ora > 0.6
		# le nebbie dei luoghi (tempio, rive): rade di giorno, fitte di notte e al crepuscolo
		var cr: float = gioco.cielo.crepuscolo() if (gioco != null and gioco.cielo != null) else 0.0
		for v in get_tree().get_nodes_in_group("nebbie_notte"):
			var fv := v as FogVolume
			fv.visible = Impostazioni.qualita >= 1
			(fv.material as FogMaterial).density = float(fv.get_meta("densita", 0.05)) * clampf(0.2 + 0.8 * _notte_ora + 0.05 * cr, 0.0, 1.0)
	_t_meta -= dt
	if _t_meta <= 0.0 or Cielo.subito or _meta_v.is_empty():      # dove si va cambia piano: basta guardarlo dieci volte al secondo
		_t_meta = 0.1
		_meta_v = _meta_valori()
	var meta := _meta_v
	var k := 1.0 if Cielo.subito else 1.0 - exp(-dt * 1.6)
	for c in CHIAVI_COLORE + ["orizzonte", "sole_disco"]:
		_ora[c] = (_ora[c] as Color).lerp(meta[c], k)
	for c in CHIAVI_NUMERO + CHIAVI_CIELO:
		_ora[c] = lerpf(float(_ora[c]), float(meta[c]), k)
	_ora["tipo"] = meta.tipo                    # luna o eclissi: non si sfuma
	_applica_valori()


## Le luci delle figure: di notte personaggi e mostri controluna erano sagome nere e di vesti, corazze e volti non restava
## niente. Una luce tenue, color luna, viene da sopra la spalla di chi guarda; un'altra, più viva, da dietro la figura e
## dall'alto, e ne disegna il contorno (spalle, elmi, lame) anche quando la pietra o la stoffa sono nere. Toccano SOLO
## loro (livello FIGURE): terreno, case e nebbia non le vedono, così la notte resta notte. Il livello si dà a ogni figura
## appena nasce, e poi a una per fotogramma, a turno: armi, auree e capi si rifanno quando cambia l'equipaggiamento.
const FIGURE := 1 << 9
var _luce_figure: DirectionalLight3D
var _controluce: DirectionalLight3D
var _giro_f := 0
func _schiarisci_figure() -> void:
	if gioco == null or gioco.me == null or gioco.cam == null:
		return
	if _luce_figure == null:
		_luce_figure = _luce_di_figura(Color(0.74, 0.83, 1.0), 0.6)
		_controluce = _luce_di_figura(Color(0.55, 0.76, 1.0), 1.0)
	var quanta := smoothstep(0.35, 0.9, _notte_ora) * (0.6 if _dentro else 1.0)
	_luce_figure.light_energy = 0.8 * quanta
	_controluce.light_energy = 1.7 * quanta
	var antico := _dentro and Antico.qui(_prova)          # nelle stanze antiche è il chiarore delle torce, a qualunque ora
	_luce_figure.light_color = Antico.CHIARORE if Antico.acceso() else Color(0.74, 0.83, 1.0)
	_controluce.light_color = Color(0.92, 0.80, 0.70) if Antico.acceso() else Color(0.55, 0.76, 1.0)
	if Antico.acceso():
		# un filo di luce c'è anche di giorno: chi dava le spalle al sole era una sagoma nera
		_luce_figure.light_energy = lerpf(0.36, 0.74, quanta)
		_controluce.light_energy *= 0.42
	if antico:
		_luce_figure.light_energy = Antico.FORZA_CHIARORE
		_controluce.light_energy = 0.45
	_luce_figure.visible = quanta > 0.05 or Antico.acceso()
	_controluce.visible = quanta > 0.05 or antico
	if not _luce_figure.visible:
		return
	_luce_figure.global_basis = Antico.verso_chiarore(gioco.cam) if Antico.acceso() else gioco.cam.global_basis * Basis.from_euler(Vector3(-0.35, 0.5, 0.0))
	_controluce.global_basis = gioco.cam.global_basis * Basis.from_euler(Vector3(-0.55, PI - 0.55, 0.0))
	var nuove := 0
	for e: Entita in gioco.ents.values():
		if e.corpo != null and e.tipo != "d" and not e.corpo.has_meta("figura"):
			_e_figura(e)
			nuove += 1
			if nuove >= 12:                  # entrando in un villaggio ne arrivano decine insieme
				break
	_giro_f += 1
	if _giro_f % 4 == 0:                     # un fotogramma su quattro tocca a chi gioca, gli altri a turno
		_e_figura(gioco.me)
	elif not gioco.ents.is_empty():
		_e_figura(gioco.ents.values()[(_giro_f - _giro_f / 4) % gioco.ents.size()])


func _e_figura(e: Entita) -> void:
	if e == null or e.corpo == null or e.tipo == "d":
		return
	e.corpo.set_meta("figura", true)
	if e.corpo.has_meta("esattore"):
		return                                     # i colossi hanno le loro luci
	for n in e.corpo.find_children("*", "GeometryInstance3D", true, false):          # anche i MultiMesh: le serpi, le raggiere dei boss
		(n as GeometryInstance3D).layers |= FIGURE


func _luce_di_figura(colore: Color, lucido: float) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_cull_mask = FIGURE
	l.light_color = colore
	l.light_specular = lucido
	l.light_volumetric_fog_energy = 0.0
	l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	l.shadow_enabled = false
	add_child(l)
	return l


func _applica_valori() -> void:
	var c: Cielo = gioco.cielo if gioco != null else null
	var lampo := c.lampo if c != null else 0.0
	for k in ["ombra", "mezzo", "luce"]:
		_post.set_shader_parameter(k, _ora[k])
	for k in ["forza", "soglia", "colore", "contrasto", "scuro", "fondo", "bordi", "nitidezza"]:
		_post.set_shader_parameter(k, float(_ora[k]))
	_post.set_shader_parameter("tiene_caldo", 0.0 if _dentro else 1.0)
	if Antico.acceso():
		_post.set_shader_parameter("terra", Antico.TINTE.get(_meta, Antico.TINTE.sangue))
	for k in ["alto", "basso", "nubi", "astro", "orizzonte"]:
		_cielo.set_shader_parameter(k, _ora[k])
	cielo_alto = _ora.alto
	cielo_basso = _ora.basso
	cielo_stelle = float(_ora.stelle)
	for k in ["tipo", "grande", "stelle", "aurora", "galassia", "astro_forza", "sole_forza", "orizzonte_forza", "coperto"]:
		_cielo.set_shader_parameter(k, float(_ora[k]))
	_cielo.set_shader_parameter("sole_col", _ora.sole_disco)
	_cielo.set_shader_parameter("guglie_forza", float(_ora.guglie))
	var in_fondo: Array = MONTI.get(_meta, [0.0, 0.0])
	_cielo.set_shader_parameter("monti", float(in_fondo[0]))
	_cielo.set_shader_parameter("monti_forma", float(in_fondo[1]))
	_cielo.set_shader_parameter("lampo", lampo)
	# di notte l'aria lontana prende il colore del cielo basso (con un filo di verde, sennò la passata finale lo schiaccia sul nero):
	# con la nebbia quasi nera i monti in fondo erano un muro nero sopra i banchi bassi
	var buia := 1.0 if (_prova != "" or c == null) else c.notte()
	var aria: Color = (_ora.nebbia as Color).lerp(_ora.basso, 0.55 * buia)
	aria.g += 0.04 * buia
	# con la nebbia fitta anche il cielo si vela, soprattutto verso l'orizzonte
	_cielo.set_shader_parameter("foschia", aria)
	var velata := clampf((float(_ora.densita) - 0.0055) / 0.012, 0.0, 1.0)
	var maltempo := 0.0
	if Antico.acceso() and c != null:          # (di notte la densità ha un tetto basso: con la pioggia i monti velati erano chiari sotto un cielo nero)
		maltempo = 1.0 - exp(-0.55 * maxf(float(c.m.nebbia) - 1.0, 0.0))
		velata = maxf(velata, maltempo)
	var sabbia := float(c.m.sabbia) if c != null else 0.0          # una tempesta di sabbia si mangia il cielo
	var banchi := clampf((float(c.m.nebbia) - 1.0) / 16.0, 0.0, 1.0) * (1.0 - sabbia) if c != null else 0.0          # la nebbia vera: i banchi bassi fanno più chiaro, e anche lei sale
	_cielo.set_shader_parameter("foschia_forza", velata * (1.0 + 0.9 * sabbia * maltempo + 0.7 * banchi * maltempo))
	_vela_il_cielo(aria, maltempo, banchi, buia)
	# la notte per gli shader (terreno che sfuma fra le due pile, funghi e cristalli che si accendono)
	var n := buia
	RenderingServer.global_shader_parameter_set(&"notte", n)
	_notte_ora = n
	buio = n
	_lucciole_e_acqua(n, c)
	if _dentro or env == null:
		return
	env.background_color = _ora.basso
	env.fog_light_color = aria
	env.fog_density = float(_ora.densita)
	# (nello stile antico no: l'aria lontana prenderebbe il cielo azzurro di prima, quello della scena, e sotto un cielo di ruggine i monti in fondo venivano lilla, sempre più in alto)
	env.fog_aerial_perspective = 0.0 if Antico.acceso() else 0.35 * (1.0 - n)
	env.ambient_light_color = _ora.amb
	env.ambient_light_energy = float(_ora.amb_e) + lampo * 1.6
	env.glow_intensity = float(_ora.glow)
	env.glow_bloom = float(_ora.bloom)
	env.glow_hdr_threshold = float(_ora.glow_soglia)
	env.ssao_enabled = Impostazioni.qualita >= 2        # l'occlusione ambientale solo in qualità Alta
	_nebbia_volumetrica(n, c)
	_vela_il_cielo(aria, maltempo, banchi, buia)          # (di nuovo: adesso la nebbia è quella di quest'ora)
	var sole: DirectionalLight3D = get_tree().current_scene.get_node_or_null("Sole") if get_tree().current_scene != null else null
	if sole == null:
		return
	if _luce_base == Transform3D():
		_luce_base = sole.global_transform
	sole.light_color = _ora.sole
	sole.light_energy = float(_ora.sole_e)
	sole.shadow_opacity = float(_ora.luce_ombra)
	if _prova != "" or c == null:
		# una Prova all'aperto: la luce della scena e l'astro dalla sua parte, basso sull'orizzonte
		sole.global_transform = _luce_base
		var verso: Vector3 = _luce_base.basis.z
		_cielo.set_shader_parameter("astro_dir", Vector3(verso.x, 0.0, verso.z).normalized() + Vector3(0, 0.36, 0))
		return
	var dl := c.dir_luce()
	sole.global_transform = Transform3D(Basis.looking_at(-dl, Vector3.UP), _luce_base.origin)
	_cielo.set_shader_parameter("astro_dir", c.dir_luna())
	_cielo.set_shader_parameter("sole_dir", c.dir_sole())


## Quanto e di che tinta la nebbia vela il cielo, e con quale aria davanti stanno i monti dipinti. (Il cielo non prende la nebbia di Godot: senza, sotto la pioggia la terra era chiara e il cielo nero.)
func _vela_il_cielo(aria: Color, maltempo: float, banchi: float, buia: float) -> void:
	var a := _aria_dei_monti(aria)
	_cielo.set_shader_parameter("aria_monti", a)
	# quella che si stende sul cielo: di notte, col tempo brutto, i banchi bassi hanno un chiarore loro, e la passata finale ingrigisce i verdi smorti (nella Selva i pilastri velati erano grigi sotto
	# un cielo verde bottiglia)
	a *= lerpf(1.0, 1.35 + 2.3 * maltempo + 2.7 * banchi, buia)
	var verde := clampf((a.y - maxf(a.x, a.z)) / maxf(a.y, 0.0001), 0.0, 1.0)
	_cielo.set_shader_parameter("velo_cielo", a.lerp(Vector3.ONE * (a.x * 0.2126 + a.y * 0.7152 + a.z * 0.0722), maltempo * buia * (0.16 + 1.1 * verde)))


## L'aria che hanno davanti i monti veri: la foschia, e sopra il chiarore che ci mette la nebbia volumetrica. I monti dipinti stanno nel cielo, dove la nebbia non arriva: senza, di notte,
## restavano verdi dietro a rilievi color malva, e sembravano alberi.
func _aria_dei_monti(aria: Color) -> Vector3:
	var a := aria.srgb_to_linear()
	var davanti := Vector3(a.r, a.g, a.b)
	aria_ora = davanti
	if env == null or not env.volumetric_fog_enabled:
		return davanti
	var passa := exp(-env.volumetric_fog_density * env.volumetric_fog_length)
	var resta := (1.0 - passa) * (1.0 - passa)          # (Godot pesa il chiarore due volte: la nebbia rada ne mette poco)
	var suo := env.volumetric_fog_emission.srgb_to_linear() * env.volumetric_fog_emission_energy
	var tinta := env.volumetric_fog_albedo.srgb_to_linear()
	var amb := env.ambient_light_color.srgb_to_linear() * (env.ambient_light_energy * env.volumetric_fog_ambient_inject)
	var sole := (_ora.sole as Color).srgb_to_linear() * (float(_ora.sole_e) * lerpf(0.8, 2.2, _notte_ora) * 0.226) if Antico.acceso() else Color.BLACK          # il sole che la attraversa (0,226: la fase a 0,2)
	aria_ora = davanti * passa + Vector3(suo.r + tinta.r * (amb.r + sole.r), suo.g + tinta.g * (amb.g + sole.g), suo.b + tinta.b * (amb.b + sole.b)) * resta
	return aria_ora


## La nebbia volumetrica: un velo leggero dappertutto (dà i fasci di luce del sole e della luna e gli aloni delle
## lanterne) e i banchi bassi sul terreno, che crescono di notte, all'alba e al tramonto e con la nebbia o la pioggia.
func _nebbia_volumetrica(n: float, c: Cielo) -> void:
	var accesa := Impostazioni.qualita >= 1
	env.volumetric_fog_enabled = accesa
	if not accesa:
		if _nebbia != null:
			_nebbia.visible = false
		return
	var cr := c.crepuscolo() if (c != null and _prova == "") else 0.0
	var tempo_nebbia := clampf((float(c.m.nebbia) - 1.0) / 16.0, 0.0, 1.0) if c != null else 0.0
	var pioggia := float(c.m.pioggia) if c != null else 0.0
	var velo := lerpf(0.003, 0.0055, n) + cr * 0.004 + tempo_nebbia * lerpf(0.005, 0.0035, n) + pioggia * 0.004
	if not _dentro and _prova == "":
		velo *= lerpf(float(VELO_MAPPE.get(_zona, 1.0)), 1.0, n)
	env.volumetric_fog_density = velo
	var col: Color = _ora.nebbia
	# (di giorno il velo prende il colore del sole di quel posto: bianco azzurro, coi cieli bruni dello stile antico i monti in fondo venivano lilla)
	env.volumetric_fog_albedo = col.lerp((_ora.sole as Color) * 0.86 if Antico.acceso() else Color(0.8, 0.82, 0.9), 0.5 * (1.0 - n))
	# di notte la nebbia ha un chiarore suo (la luna che la attraversa): senza, diventava un sipario nero
	# (anche di giorno: col sole basso la nebbia all'ombra di un monte restava blu scuro)
	env.volumetric_fog_emission = col.lerp(_ora.astro, 0.3 * n)
	env.volumetric_fog_emission_energy = lerpf(0.42 + 0.35 * tempo_nebbia, 0.55, n)
	env.volumetric_fog_ambient_inject = 0.9
	var sole: DirectionalLight3D = get_tree().current_scene.get_node_or_null("Sole") if get_tree().current_scene != null else null
	if sole != null:
		sole.light_volumetric_fog_energy = lerpf(0.8, 2.2, n) + cr * 1.2      # la luna e il sole basso disegnano i fasci
	if _nebbia == null:
		return
	_nebbia.visible = not _dentro and _zona == "" and _prova == ""
	# (con la nebbia i banchi crescono di poco: a mezzo metro di densità per metro non si vedeva più nemmeno chi gioca)
	var banchi := lerpf(0.02, 0.15, n) + cr * 0.09 * (1.0 - 0.5 * tempo_nebbia) + tempo_nebbia * lerpf(0.16, 0.08, n) + pioggia * 0.1
	# nelle mappe lontane gli stessi banchi, con le altezze della mappa (la Selva ne ha di più, la Distesa di meno)
	var mat := _mat_nebbia
	var in_mappa := not _dentro and _prova == "" and BANCHI_MAPPE.has(_zona)
	if in_mappa:
		mat = _materiale_mappa(_zona)
		banchi *= float(BANCHI_MAPPE[_zona])
	if _nebbia_mappa != null:
		_nebbia_mappa.visible = in_mappa and mat != null
		if _nebbia_mappa.visible:
			_nebbia_mappa.material = mat
	if mat == null:
		return
	mat.set_shader_parameter("densita", banchi)
	if gioco != null and gioco.me != null:
		mat.set_shader_parameter("qui", gioco.me.global_position)
	mat.set_shader_parameter("spessore", 2.4 + tempo_nebbia * 1.6 + cr * 0.8)
	mat.set_shader_parameter("colore", col.lerp((_ora.sole as Color).lerp(BASSA.get(_zona, Color(0.82, 0.86, 0.95)), n) * 0.92 if Antico.acceso() else Color(0.82, 0.86, 0.95), 0.45))
	mat.set_shader_parameter("luce", col.lerp(_ora.astro, 0.35 * n) * lerpf(0.4 + 0.35 * tempo_nebbia, 0.7, n))


## Il materiale dei banchi bassi di una mappa lontana (si fa la prima volta che ci si entra).
func _materiale_mappa(id: String) -> ShaderMaterial:
	if _mat_mappe.has(id):
		return _mat_mappe[id]
	var defs := Mappe.definizioni()
	var arr := Mappe.griglia(id)
	if not defs.has(id) or arr.is_empty() or _rumore_nebbia == null:
		return null
	var g: Dictionary = defs[id].griglia
	var lato := int(g.lato)
	var im := Image.create_from_data(lato, lato, false, Image.FORMAT_RF, arr.to_byte_array())
	var basso := INF
	for v in arr:
		basso = minf(basso, v)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/nebbia_bassa.gdshader")
	m.set_shader_parameter("altezze", ImageTexture.create_from_image(im))
	m.set_shader_parameter("rumore", _rumore_nebbia)
	m.set_shader_parameter("origine", Vector2(float(g.x0), float(g.z0)))
	m.set_shader_parameter("passo", float(g.passo))
	m.set_shader_parameter("lato", float(lato))
	m.set_shader_parameter("quota_base", basso + 5.0)
	if (defs[id].get("terreno", {}) as Dictionary).has("acqua"):
		m.set_shader_parameter("pelo", float(defs[id].terreno.acqua))
	_mat_mappe[id] = m
	if _nebbia_mappa == null:
		_nebbia_mappa = FogVolume.new()
		_nebbia_mappa.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
		_nebbia_mappa.visible = false
		add_child(_nebbia_mappa)
	return m


## I banchi bassi del mondo dei regni: un volume grande quanto il mondo, la quota del terreno da una texture.
func _crea_nebbia() -> void:
	if Dati.lato_h <= 0 or gioco == null or gioco.mondo == null:
		return
	var im := Image.create_from_data(Dati.lato_h, Dati.lato_h, false, Image.FORMAT_RF, Dati.altezze.to_byte_array())
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.045
	fn.fractal_octaves = 3
	var rumore := NoiseTexture3D.new()
	rumore.width = 48
	rumore.height = 48
	rumore.depth = 48
	rumore.seamless = true
	rumore.noise = fn
	_rumore_nebbia = rumore
	_mat_nebbia = ShaderMaterial.new()
	_mat_nebbia.shader = preload("res://shader/nebbia_bassa.gdshader")
	_mat_nebbia.set_shader_parameter("altezze", ImageTexture.create_from_image(im))
	_mat_nebbia.set_shader_parameter("rumore", rumore)
	_mat_nebbia.set_shader_parameter("origine", Vector2(-Dati.meta, -Dati.meta))
	_mat_nebbia.set_shader_parameter("pelo", -0.05)          # l'acqua dei laghi (Mondo._acqua)
	_mat_nebbia.set_shader_parameter("passo", Dati.passo_h)
	_mat_nebbia.set_shader_parameter("lato", float(Dati.lato_h))
	_nebbia = FogVolume.new()
	_nebbia.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	_nebbia.material = _mat_nebbia
	gioco.mondo.add_child(_nebbia)


## Lucciole solo di notte e col bel tempo; l'acqua di notte è più blu e più viva.
func _lucciole_e_acqua(n: float, c: Cielo) -> void:
	if _lucciole != null:
		var maltempo := (float(c.m.pioggia) + float(c.m.neve) + float(c.m.sabbia)) if c != null else 0.0
		var si := n > 0.55 and maltempo < 0.15 and not _dentro
		_lucciole.emitting = si
		_lucciole.visible = not _dentro and (si or n > 0.3)
	if gioco == null or gioco.mondo == null:
		return
	if _acque.is_empty():
		for nodo in gioco.mondo.find_children("*", "MeshInstance3D", false, false):
			var m := (nodo as MeshInstance3D).material_override as ShaderMaterial
			if m != null and m.shader != null and m.shader.resource_path.ends_with("acqua.gdshader"):
				if _acqua_base == null:
					_acqua_base = m.get_shader_parameter("colore")
				_acque.append(m)
		if _acqua_base == null:
			_acqua_base = Color(0.10, 0.33, 0.42)
	for m in _acque:
		(m as ShaderMaterial).set_shader_parameter("colore", (_acqua_base as Color).lerp(Color(0.045, 0.085, 0.085) if Antico.acceso() else Color(0.05, 0.2, 0.72), n))
		(m as ShaderMaterial).set_shader_parameter("alto", cielo_alto)
		(m as ShaderMaterial).set_shader_parameter("basso", cielo_basso)
		(m as ShaderMaterial).set_shader_parameter("stelle", cielo_stelle)
		if Antico.acceso():          # l'acqua antica rovescia il cielo intero: nubi, luna, monti
			copia_cielo(m)
			(m as ShaderMaterial).set_shader_parameter("intero", 1.0 if Impostazioni.qualita >= 1 else 0.0)


# ------------------------------------------------------------------ personaggi
static func _velo(colore: Color, forza: float, bordo: float, appesa := false) -> ShaderMaterial:
	var chiave := "%s:%.2f:%.2f:%s" % [colore.to_html(false), forza, bordo, appesa]
	if not _veli.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/tenebra_velo.gdshader")
		m.set_shader_parameter("accento", colore)
		m.set_shader_parameter("velo", forza)
		m.set_shader_parameter("bordo", bordo)
		m.set_shader_parameter("appesa", appesa)
		_veli[chiave] = m
	return _veli[chiave]


## Le parti che fanno luce (aloni, rune, fiamme, scie) non si velano: sono materiali senza ombreggiatura o additivi.
static func _fa_luce(mi: MeshInstance3D) -> bool:
	var m: Material = mi.material_override
	if m == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
		m = mi.get_active_material(0)
	if m is ShaderMaterial:
		var sh: Shader = (m as ShaderMaterial).shader
		return sh == null or sh.code.contains("unshaded") or sh.code.contains("blend_add")
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or b.blend_mode == BaseMaterial3D.BLEND_MODE_ADD or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	return false


## Mette il velo alle mesh del modello che ancora non l'hanno (e non fanno luce).
static func vela_corpo(corpo: Node3D, colore: Color, forza: float, bordo: float) -> void:
	if Antico.acceso():
		return                                     # qui la grana è già nella pittura e il contorno lo fa il controluce vero: il velo era rumore sopra il rumore, e ogni pezzo si disegnava due volte
	var velo := _velo(colore, forza, bordo)
	var stoffe: Array[MeshInstance3D] = []
	if corpo is Personaggio:
		stoffe = (corpo as Personaggio)._stoffe
	for n in corpo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("ten"):
			continue
		mi.set_meta("ten", true)
		if mi.material_overlay == null and not _fa_luce(mi):
			# mantelli e vesti sciolte si muovono: il velo deve seguirle
			mi.material_overlay = _velo(colore, forza, bordo, true) if stoffe.has(mi) else velo
			mi.set_meta("ten_velo", true)


## Stile acceso e modello con il completo dark fantasy della classe (`<classe>_t`, fatto in Blender)?
static func ha_modelli(modello: String, classe: String) -> bool:
	return scuro() and (Dati.indice.get("modelli", {}).get(modello, {}).get("capi", []) as Array).has(classe + "_t")


## I colori dei completi nello stile: stoffe quasi nere, metalli bruniti, un solo colore d'accento per classe.
## Le chiavi sono le parti dei completi (personaggio.gd: stoffa, stoffa2, fascia, regno, piastre, lamelle, bordo, cuoio…).
static func colori(classe: String, regno: Color) -> Dictionary:
	var r := regno.darkened(0.6)
	var base := _colori_classe(classe, r)
	base["gemma"] = ACCENTI.get(classe, Color(0.6, 0.7, 1.0))      # feritoie, occhi e pietre: luce nel colore della classe
	if not base.has("carta"):
		base["carta"] = Color(0.5, 0.46, 0.38)
	return base


static func _colori_classe(classe: String, r: Color) -> Dictionary:
	match classe:
		"lama":
			return {"stoffa": Color(0.06, 0.07, 0.12), "stoffa2": Color(0.04, 0.04, 0.06), "fascia": Color(0.16, 0.24, 0.42), "regno": r,
				"piastre": Color(0.12, 0.13, 0.17), "lamelle": Color(0.09, 0.1, 0.15), "bordo": Color(0.26, 0.28, 0.34), "cuoio": Color(0.07, 0.06, 0.06)}
		"ombra":
			return {"stoffa": Color(0.045, 0.04, 0.055), "stoffa2": Color(0.035, 0.035, 0.045), "fascia": Color(0.36, 0.04, 0.07), "regno": Color(0.3, 0.03, 0.05),
				"piastre": Color(0.1, 0.1, 0.12), "lamelle": Color(0.09, 0.09, 0.11), "bordo": Color(0.22, 0.2, 0.22), "cuoio": Color(0.06, 0.045, 0.04)}
		"mietitore":
			return {"stoffa": Color(0.1, 0.07, 0.05), "stoffa2": Color(0.09, 0.065, 0.05), "fascia": Color(0.42, 0.18, 0.06), "regno": r,
				"piastre": Color(0.22, 0.15, 0.08), "bordo": Color(0.26, 0.18, 0.09), "grani": Color(0.45, 0.42, 0.36), "cuoio": Color(0.07, 0.05, 0.04)}
		"negromante":
			return {"stoffa": Color(0.05, 0.06, 0.13), "stoffa2": Color(0.04, 0.045, 0.09), "fascia": Color(0.4, 0.5, 0.65), "regno": r,
				"piastre": Color(0.16, 0.2, 0.26), "bordo": Color(0.45, 0.5, 0.6), "carta": Color(0.5, 0.48, 0.42), "cuoio": Color(0.06, 0.05, 0.06)}
	return {"stoffa": Color(0.06, 0.06, 0.08), "stoffa2": Color(0.04, 0.04, 0.05), "fascia": Color(0.3, 0.3, 0.35), "regno": r}


## Un'entità per fotogramma: alle sue mesh ancora senza velo si mette quello del suo colore.
func _vela_un_po() -> void:
	if gioco == null or gioco.me == null:
		return
	var tutte: Array = gioco.ents.values()
	tutte.append(gioco.me)                   # il proprio personaggio non sta fra le entità
	_giro = (_giro + 1) % tutte.size()
	var e: Entita = tutte[_giro]
	if e == null or e.corpo == null or e.tipo == "d":
		return
	var colore := Color(0.85, 0.7, 0.4)
	var forza := 0.16
	var bordo := 0.3
	if e.tipo == "p":
		colore = ACCENTI.get(String(e.info.get("cls", "")), Color(0.6, 0.7, 1.0))
		forza = 0.18
		bordo = 0.42
	elif e.tipo == "m":
		colore = Color(1.0, 0.16, 0.1)
		forza = 0.22
		bordo = 0.5
	# prima il trucco (copricapo, occhi, mantello), così le parti nuove prendono il velo nello stesso giro
	if e.corpo.scheletro != null and not e.corpo.has_meta("ten_trucco") and (e.tipo == "p" or e.tipo == "m"):
		e.corpo.set_meta("ten_trucco", true)
		if e.tipo == "p":
			# chi ha il completo modellato non prende copricapo e mantello fatti da codice
			if not ha_modelli(e.corpo.modello, String(e.info.get("cls", ""))):
				trucca(e.corpo, String(e.info.get("cls", "")), colore)
		elif e.corpo.scheletro.find_bone("head") >= 0 and e.corpo.scheletro.find_bone("hand_R") >= 0:
			occhi(e.corpo, Color(1.0, 0.12, 0.05))          # i nemici in forma d'uomo: occhi di brace
	vela_corpo(e.corpo, colore, forza, bordo)
	if OS.get_cmdline_user_args().has("--ten_debug"):
		var si := 0
		var tot := 0
		for n in e.corpo.find_children("*", "MeshInstance3D", true, false):
			tot += 1
			si += int((n as MeshInstance3D).has_meta("ten_velo"))
		print("VELO ", e.nome, " ", e.tipo, " ", si, "/", tot)
	_velati = true


func _togli_veli() -> void:
	_velati = false
	if gioco == null:
		return
	var tutte: Array = gioco.ents.values()
	tutte.append(gioco.me)
	for e: Entita in tutte:
		if e == null or e.corpo == null:
			continue
		togli_trucco(e.corpo)
		for n in e.corpo.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.has_meta("ten_velo"):
				mi.material_overlay = null
				mi.remove_meta("ten_velo")
			if mi.has_meta("ten"):
				mi.remove_meta("ten")
			if mi.has_meta("velo"):                  # quello messo da parte da chi è lontano (Personaggio._da_lontano)
				mi.remove_meta("velo")


# ------------------------------------------------------------------ trucco dei personaggi
## Il cambio d'aspetto dello stile: sopra i completi di sempre ogni classe prende un copricapo che le nasconde il volto,
## occhi accesi e un mantello lacero. Tutto da codice, agganciato alle ossa «head» e «chest» (gli stessi strumenti degli
## accessori dei banditi in mostri.gd); si toglie spegnendo lo stile. Figure di genere, niente di copiato:
##   Lama     cavaliere: elmo chiuso d'acciaio nero con la feritoia accesa, cresta e due corna all'indietro, lungo mantello;
##   Ombra    sicario: cappuccio, bavaglio cremisi, occhi rossi, mantellina a brandelli e due code di sciarpa;
##   Mietitore   pellegrino: largo cappello a cono con le strisce di carta appese, occhi di brace, due stole sulla schiena;
##   Mistico  veggente: cappuccio a punta, occhi pallidi, anello spezzato dietro la testa, mantello lungo fino ai piedi.
static func trucca(p: Personaggio, classe: String, accento: Color) -> void:
	if p == null or p.scheletro == null or p.scheletro.find_bone("head") < 0:
		return
	var t := Mostri._testa(p)
	var ba: BoneAttachment3D = t[0]
	var c: Vector3 = t[1]
	var r: float = t[2]
	var nodi: Array = [ba]
	var nero := Forme.acciaio(Color(0.06, 0.065, 0.085), 0.42)
	var panno := Mostri._stoffa(Color(0.05, 0.045, 0.06))
	var lume := Forme.luce(accento, 3.0)
	match classe:
		"lama":
			Mostri._sfera(r * 1.17, c + Vector3(0, 0.012, 0.0), nero, ba, Vector3(1.0, 1.1, 1.08))
			# visiera a becco e feritoia accesa
			Mostri._cil(0.0, r * 0.62, 0.2, c + Vector3(0, -0.035, r * 1.02), nero, ba, Vector3(1.75, 0, 0), 4)
			_luce_box(ba, Vector3(0.13, 0.014, 0.02), c + Vector3(0, 0.022, r * 1.2), lume)
			# cresta alta e due corna che piegano all'indietro
			Mostri._cil(0.0, 0.034, 0.42, c + Vector3(0, r * 1.62, -0.06), nero, ba, Vector3(-0.42, 0, 0), 4)
			for sx in [-1.0, 1.0]:
				Mostri._cil(0.0, 0.058, 0.3, c + Vector3(sx * r * 1.3, r * 0.72, -0.07), nero, ba, Vector3(-0.75, 0, -sx * 0.95), 5)
			# gorgiera
			Mostri._cil(r * 1.1, r * 1.3, 0.07, c + Vector3(0, -r * 1.02, 0), nero, ba, Vector3.ZERO, 10)
			nodi.append(_mantello(p, Color(0.035, 0.045, 0.1), accento.darkened(0.45), [1.0, 1.22, 1.3, 1.16, 1.28, 0.95], 0.46, 0.2))
		"ombra":
			Mostri._sfera(r * 1.22, c + Vector3(0, 0.025, -0.03), panno, ba, Vector3(1.0, 1.06, 1.1))
			Mostri._cil(0.0, r * 0.9, 0.16, c + Vector3(0, r * 1.05, -r * 0.75), panno, ba, Vector3(-1.1, 0, 0), 6)         # la punta del cappuccio ricade dietro
			var bav := Mostri._cil(r * 1.06, r * 1.0, 0.1, c + Vector3(0, -0.08, 0.006), Mostri._stoffa(Color(0.32, 0.03, 0.05)), ba, Vector3.ZERO, 16)
			bav.scale = Vector3(1.0, 1.0, 1.07)
			_occhi_su(ba, c, r, lume)
			nodi.append(_mantello(p, Color(0.05, 0.04, 0.06), Color(0.4, 0.04, 0.06), [0.42, 0.62, 0.5, 0.66, 0.44], 0.36, 0.26))
			nodi.append(_mantello(p, Color(0.42, 0.04, 0.06), Color(0.2, 0.02, 0.03), [1.0, 0.82], 0.1, 0.34, 0.07))        # code della sciarpa
		"mietitore":
			var paglia := Forme.opaco(Color(0.11, 0.085, 0.06), 0.95)
			# (niente velo sul cappello: visto dall'alto il contorno acceso lo prenderebbe tutto)
			Mostri._cil(0.02, 0.36, 0.17, c + Vector3(0, r * 0.98, 0), paglia, ba, Vector3.ZERO, 14).set_meta("ten", true)
			Mostri._cil(0.36, 0.37, 0.012, c + Vector3(0, r * 0.98 - 0.09, 0), paglia, ba, Vector3.ZERO, 14).set_meta("ten", true)
			# il volto in ombra sotto la tesa e le strisce di carta appese
			Mostri._sfera(r * 1.06, c + Vector3(0, 0.02, -0.004), Forme.opaco(Color(0.02, 0.02, 0.025), 1.0), ba, Vector3(1.0, 0.9, 1.0), true)
			for i in range(5):
				var ang := -1.1 + i * 0.55
				var carta := MeshInstance3D.new()
				carta.mesh = Mostri._striscia(0.05, 0.2 + 0.05 * (i % 2))
				carta.material_override = Mostri._nastro(Color(0.62, 0.56, 0.42), accento.darkened(0.2), 0.03, 0.0, 0.0, 0.0)
				carta.position = c + Vector3(sin(ang) * 0.33, r * 0.98 - 0.09, cos(ang) * 0.33)
				carta.rotation.y = ang
				ba.add_child(carta)
			_occhi_su(ba, c, r, lume)
			nodi.append(_mantello(p, Color(0.1, 0.07, 0.05), accento.darkened(0.5), [0.95, 0.0, 0.0, 1.05], 0.34, 0.2, 0.09))
		"negromante":
			Mostri._sfera(r * 1.22, c + Vector3(0, 0.025, -0.03), Mostri._stoffa(Color(0.04, 0.05, 0.11)), ba, Vector3(1.0, 1.08, 1.1))
			Mostri._cil(0.0, r * 0.95, 0.4, c + Vector3(0, r * 1.5, -0.085), Mostri._stoffa(Color(0.04, 0.05, 0.11)), ba, Vector3(-0.38, 0, 0), 8)
			_occhi_su(ba, c, r, lume)
			# l'anello spezzato dietro la testa
			for k in range(7):
				var a2 := -2.2 + k * 0.73
				if k == 3:
					continue
				var tac := _luce_box(ba, Vector3(0.1, 0.012, 0.012), c + Vector3(sin(a2) * 0.3, 0.06 + cos(a2) * 0.3, -r * 1.55), Forme.luce(accento, 2.0))
				tac.rotation.z = -a2
			nodi.append(_mantello(p, Color(0.035, 0.045, 0.11), accento.darkened(0.3), [1.25, 1.42, 1.5, 1.38, 1.48, 1.2], 0.5, 0.2))
		_:
			_occhi_su(ba, c, r, lume)
	p.set_meta("ten_nodi", nodi)


## Solo gli occhi accesi (nemici in forma d'uomo).
static func occhi(p: Personaggio, colore: Color) -> void:
	var t := Mostri._testa(p)
	_occhi_su(t[0], t[1], t[2], Forme.luce(colore, 3.0))
	p.set_meta("ten_nodi", [t[0]])


static func _occhi_su(ba: Node3D, c: Vector3, r: float, lume: Material) -> void:
	for sx in [-1.0, 1.0]:
		var o := Mostri._sfera(0.013, c + Vector3(sx * 0.033, 0.012, r * 0.9), lume, ba, Vector3(1.25, 0.8, 0.6))
		o.set_meta("ten", true)              # fanno luce: niente velo


static func _luce_box(gen: Node3D, dim: Vector3, pos: Vector3, lume: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dim
	mi.mesh = b
	mi.material_override = lume
	mi.position = pos
	mi.set_meta("ten", true)
	gen.add_child(mi)
	return mi


## Mantello a brandelli sulla schiena: strisce di lunghezze diverse appese alle spalle, che ondeggiano (nastro.gdshader).
## lunghe: una lunghezza per striscia (0 = niente striscia in quel posto); larga: da spalla a spalla; dietro: quanto sta
## scostato dalla schiena.
static func _mantello(p: Personaggio, colore: Color, orlo: Color, lunghe: Array, larga: float, dietro: float, striscia := 0.0) -> Node3D:
	var ps := Mostri._osso(p, "chest")
	var n := lunghe.size()
	var w := striscia if striscia > 0.0 else larga / float(n) * 1.25
	for i in range(n):
		var lung := float(lunghe[i])
		if lung <= 0.0:
			continue
		var x := (float(i) / float(maxi(1, n - 1)) - 0.5) * larga if n > 1 else 0.0
		var f := MeshInstance3D.new()
		f.mesh = Mostri._striscia(w, lung)
		f.material_override = Mostri._nastro(colore.lightened(0.02 * (i % 3)), orlo, 0.07 + 0.02 * (i % 2), 0.0, 0.0, 1.0)
		f.position = Vector3(x, 0.2 - absf(x) * 0.25, -dietro + absf(x) * 0.12)
		f.rotation = Vector3(0.14, x * 0.9, -x * 0.35)
		ps.add_child(f)
	return ps


static func togli_trucco(p: Personaggio) -> void:
	if p == null or not p.has_meta("ten_trucco"):
		return
	for n in p.get_meta("ten_nodi", []):
		if is_instance_valid(n):
			(n as Node).queue_free()
	p.remove_meta("ten_trucco")
	if p.has_meta("ten_nodi"):
		p.remove_meta("ten_nodi")


# ------------------------------------------------------------------ funghi, fiori, lucciole, acqua
static var _funghi: ArrayMesh


## Cinque funghi da un piede solo, storti: il gambo d'osso con la borsa al piede e l'anello strappato, le lamelle di sotto che salgono verso il gambo, il cappello a ombrello con la punta, l'orlo ondulato e
## uno strappo per uno. L'alfa dei vertici dice che cosa è (0,96 il gambo, 0,975 il sotto, 1 il cappello, 0,992 il suo orlo: tenebra_fungo.gdshader, antico_fungo.gdshader); le UV: il giro, e quanto si è
## lontani dall'asse (nel gambo quanto si è in alto). Da lontano bastano sei lati e meno giri.
static func _mesh_funghi() -> ArrayMesh:
	if _funghi != null:
		return _funghi
	const LATI := 12
	# [quanto su dal piede al cappello (0-1), quanto su o giù dal cappello, raggio, quanto ondeggia, che cosa è, se resta da lontano] per ogni giro; una fila per ogni superficie liscia, dal basso o da dentro (il verso dice qual è il davanti)
	const FORME := [
		[[0.0, 0.0, 0.062, 0.0, 0.96, true], [0.13, 0.0, 0.066, 0.0, 0.96, false], [0.22, 0.0, 0.036, 0.0, 0.96, false], [0.66, 0.0, 0.029, 0.0, 0.96, true], [1.0, 0.012, 0.036, 0.0, 0.96, true]],
		[[0.70, 0.0, 0.060, 0.5, 0.96, true], [0.74, 0.0, 0.030, 0.0, 0.96, true]],
		[[1.0, 0.010, 0.030, 0.0, 0.975, true], [1.0, -0.014, 0.112, 0.5, 0.975, false], [1.0, -0.036, 0.186, 1.0, 0.975, true]],
		[[1.0, -0.036, 0.186, 1.0, 0.992, true], [1.0, -0.022, 0.199, 1.0, 0.992, false], [1.0, 0.000, 0.196, 1.0, 0.992, false], [1.0, 0.040, 0.166, 0.7, 1.0, true], [1.0, 0.084, 0.112, 0.4, 1.0, false],
			[1.0, 0.116, 0.062, 0.2, 1.0, true], [1.0, 0.146, 0.026, 0.0, 1.0, false], [1.0, 0.156, 0.0, 0.0, 1.0, true]]]
	var dove := PackedVector3Array()
	var verso := PackedVector3Array()
	var che := PackedColorArray()
	var rete := PackedVector2Array()
	var vicini := PackedInt32Array()
	var lontani := PackedInt32Array()
	for f: Array in [[0.0, 0.0, 1.0, 0.10, 0.4], [0.21, 0.09, 0.66, 0.26, 1.2], [-0.15, 0.19, 0.50, 0.30, 3.0], [-0.17, -0.12, 0.74, 0.20, 4.2], [0.10, -0.20, 0.36, 0.34, 5.5]]:
		var k: float = f[2]
		var alto := 0.34 * k
		var via := Vector3(cos(f[4]), 0, sin(f[4])) * (f[3] as float) * alto       # il gambo si piega in fuori
		var piede := Vector3(f[0], 0.0, f[1]) * 0.75 - Vector3(0, 0.03, 0)
		var testa := piede + Vector3(0, alto, 0) + via
		var dritto := (Vector3.UP + via / alto * 0.8).normalized()
		var x := dritto.cross(Vector3.BACK).normalized()
		var z := x.cross(dritto)
		for giri: Array in FORME:
			var base := dove.size()
			for g: Array in giri:
				var t: float = g[0]
				var mezzo := piede.lerp(testa, t) - via * 0.55 * t * (1.0 - t) + dritto * (g[1] as float) * k
				for i in range(LATI + 1):
					var a := TAU * (i % LATI) / LATI
					var onda := sin(a * 3.0 + (f[4] as float) * 2.0) * 0.6 + sin(a * 2.0 - (f[4] as float)) * 0.5
					var strappo := 0.24 if i % LATI == int((f[4] as float) * 1.9) else 0.0
					var r := (g[2] as float) * k * (1.0 + (g[3] as float) * (0.075 * onda - strappo))
					dove.append(mezzo + (x * cos(a) + z * sin(a)) * r + dritto * (g[3] as float) * 0.014 * k * sin(a * 2.0 + (f[4] as float) * 3.0))
					che.append(Color(1, 1, 1, g[4]))
					rete.append(Vector2(float(i) / LATI + (f[4] as float), (g[2] as float) / 0.2 if (g[4] as float) > 0.965 else t))
			# le normali: il verso fra i vicini, lungo il giro e da un giro all'altro
			for g in range(giri.size()):
				for i in range(LATI + 1):
					var su := dove[base + mini(g + 1, giri.size() - 1) * (LATI + 1) + i] - dove[base + maxi(g - 1, 0) * (LATI + 1) + i]
					var riga := base + (g if (giri[g][2] as float) > 0.0 else g - 1) * (LATI + 1)
					var giro := dove[riga + (i + 1) % LATI] - dove[riga + (i + LATI - 1) % LATI]
					verso.append(su.cross(giro).normalized())
			for lungi in [false, true]:
				var righe := range(giri.size()).filter(func(g: int) -> bool: return not lungi or giri[g][5])
				var passo := 2 if lungi else 1
				for q in range(righe.size() - 1):
					for i in range(0, LATI, passo):
						var a: int = base + (righe[q] as int) * (LATI + 1) + i
						var b: int = base + (righe[q + 1] as int) * (LATI + 1) + i
						for v: int in ([a, b + passo, a + passo] if (giri[righe[q + 1]][2] as float) == 0.0 else [a, b, a + passo, a + passo, b, b + passo]):
							(lontani if lungi else vicini).append(v)
	var p := []
	p.resize(Mesh.ARRAY_MAX)
	p[Mesh.ARRAY_VERTEX] = dove
	p[Mesh.ARRAY_NORMAL] = verso
	p[Mesh.ARRAY_COLOR] = che
	p[Mesh.ARRAY_TEX_UV] = rete
	p[Mesh.ARRAY_INDEX] = vicini
	_funghi = ArrayMesh.new()
	_funghi.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p, [], {0.011: lontani})
	return _funghi


static func mesh_cespo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LATI := 12
	const GIRI := 5
	var base := 0
	for f in [[0.0, 0.0, 1.0], [0.5, 0.2, 0.7], [-0.4, 0.35, 0.6], [0.1, -0.45, 0.65]]:
		var r := 0.55 * float(f[2])
		for j in range(GIRI + 1):
			var su := float(j) / GIRI * PI * 0.5
			for i in range(LATI + 1):
				var a := TAU * (i % LATI) / LATI
				# bozzi di foglie: il contorno liscio di una mezza palla si vedeva
				var bozzo := 1.0 + 0.10 * sin(a * 5.0 + j * 2.1 + float(f[0]) * 9.0) * cos(su) + 0.07 * sin(a * 3.0 - j * 1.7 + float(f[1]) * 7.0)
				st.set_uv(Vector2(float(i) / LATI, float(j) / GIRI))
				st.add_vertex(Vector3(float(f[0]) + cos(a) * cos(su) * r * bozzo, sin(su) * r * 0.92 * bozzo, float(f[1]) + sin(a) * cos(su) * r * bozzo))
		for j in range(GIRI):
			for i in range(LATI):
				var q := base + j * (LATI + 1) + i
				for v in [q, q + LATI + 1, q + 1, q + 1, q + LATI + 1, q + LATI + 2]:
					st.add_index(v)
		base += (GIRI + 1) * (LATI + 1)
	st.generate_normals()
	return st.commit()


static var _fiori: ArrayMesh
static var _mat_fiori: ShaderMaterial


## I fiori dei prati: un ciuffo di gigli ragno (sei petali stretti che si arricciano all'indietro e gli stami lunghi in su), con le foglie a nastro ai piedi.
## Nella tradizione orientale segnano i sentieri di chi se n'è andato: per questo nelle Vestigia sono rossi.
static func mesh_fiori() -> ArrayMesh:
	if _fiori != null:
		return _fiori
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quanti := [0]                   # (in un elenco: una funzione al volo si porta dietro una copia dei numeri, non il numero)
	# una lista di sezioni (punto, mezza larghezza, direzione di lato, verso il dentro): una striscia piegata a V
	var striscia := func(sezioni: Array, che: float) -> void:
		var da: int = quanti[0]
		for k in range(sezioni.size()):
			var t := float(k) / (sezioni.size() - 1)
			var p: Vector3 = sezioni[k][0]
			var w: float = sezioni[k][1]
			for u in [-1.0, 0.0, 1.0]:
				st.set_uv(Vector2(che, t))
				st.add_vertex(p + (sezioni[k][2] as Vector3) * u * w + (sezioni[k][3] as Vector3) * absf(u) * w * 0.35)
		quanti[0] = da + sezioni.size() * 3
		for k in range(sezioni.size() - 1):
			for i in range(2):
				var q := da + k * 3 + i
				for v in [q, q + 3, q + 1, q + 1, q + 3, q + 4]:
					st.add_index(v)
	for f in [[0.02, 0.03, 0.62, 1.0, 0.0], [0.30, 0.12, 0.47, 0.82, 1.1], [-0.27, 0.20, 0.52, 0.88, 2.3], [0.10, -0.32, 0.42, 0.78, 3.9], [-0.20, -0.22, 0.34, 0.66, 5.2]]:
		var piede := Vector3(float(f[0]) * 0.55, -0.03, float(f[1]) * 0.55)
		var cima := Vector3(float(f[0]), float(f[2]), float(f[1]))
		var g: float = f[3]
		var asse := (cima - Vector3(float(f[0]) * 0.55, 0, float(f[1]) * 0.55)).normalized()
		striscia.call([[piede, 0.016, Vector3(1, 0, 0), Vector3(0, 0, 1)], [piede.lerp(cima, 0.5) + Vector3(0, 0.03, 0), 0.013, Vector3(1, 0, 0), Vector3(0, 0, 1)], [cima, 0.012, Vector3(1, 0, 0), Vector3(0, 0, 1)]], 0.0)
		for k in range(6):
			var a := TAU * k / 6.0 + float(f[4])
			var fuori := Vector3(sin(a), 0, cos(a))
			var lato := Vector3(fuori.z, 0, -fuori.x)
			var p := cima
			var sez: Array = []
			for j in range(5):
				var t := j / 4.0
				# sale, si apre e si arriccia all'indietro
				var verso := 0.55 + 2.55 * t * t
				var avanti := fuori * sin(verso) + asse * cos(verso)
				if j > 0:
					p += avanti * 0.27 * g / 4.0 * (1.25 - 0.4 * t)
				sez.append([p, 0.030 * g * pow(sin(PI * (0.12 + 0.86 * t)), 0.8), lato, asse * sin(verso) - fuori * cos(verso)])
			striscia.call(sez, 1.0)
			# uno stame per petalo: esce fra due petali e si piega in su
			var b := a + PI / 6.0
			var fs := Vector3(sin(b), 0, cos(b))
			var ls := Vector3(fs.z, 0, -fs.x)
			striscia.call([[cima, 0.004, ls, Vector3.ZERO], [cima + (fs * 0.13 + asse * 0.05) * g, 0.004, ls, Vector3.ZERO], [cima + (fs * 0.20 + asse * 0.17) * g, 0.008, ls, Vector3.ZERO]], 0.5)
	for k in range(9):
		var a := TAU * k / 9.0 + 0.4 * sin(k * 2.3)
		var fuori := Vector3(sin(a), 0, cos(a))
		var lato := Vector3(fuori.z, 0, -fuori.x)
		var l := 0.30 + 0.12 * sin(k * 1.9)
		striscia.call([[fuori * 0.05 + Vector3(0, -0.03, 0), 0.020, lato, Vector3.UP], [fuori * 0.18 + Vector3(0, l * 0.75, 0), 0.024, lato, Vector3.UP], [fuori * 0.38 + Vector3(0, l * 0.80, 0), 0.016, lato, Vector3.UP],
			[fuori * 0.52 + Vector3(0, l * 0.45, 0), 0.002, lato, Vector3.UP]], 0.0)
	st.generate_normals()
	_fiori = st.commit()
	return _fiori


static func materia_fiori() -> ShaderMaterial:
	if _mat_fiori == null:
		_mat_fiori = ShaderMaterial.new()
		_mat_fiori.shader = load("res://shader/fiore_notte.gdshader")
	return _mat_fiori


## Funghi ai piedi di un albero su tre e gigli accanto ai cespugli (tronchi e cespugli sono già ostacoli o non intralciano): luci basse e rade lungo il bosco.
func _semina_funghi() -> void:
	var veg: Dictionary = Dati.gioco.get("vegetazione", {})
	var funghi: Array = []
	var cespi: Array = []
	var luci: Array[Color] = [Color(0.24, 0.78, 0.52), Color(0.52, 0.78, 0.26), Color(0.92, 0.52, 0.16)]
	var fiori: Array[Color] = [Color(0.72, 0.62, 0.46), Color(0.66, 0.24, 0.09), Color(0.44, 0.30, 0.50)]
	var n := 0
	for specie in veg:
		if String(specie) == "roccia":
			continue
		for e in veg[specie]:
			n += 1
			var ang := float(n) * 2.399
			if String(specie) == "cespuglio":
				if n % 2 == 0:
					var x := float(e[0]) + cos(ang) * 1.9
					var z := float(e[2]) + sin(ang) * 1.9
					var k := 0.95 + 0.55 * fposmod(float(n) * 0.618, 1.0)
					var cf: Color = fiori[n % 3]
					cespi.append([Transform3D(Basis(Vector3.UP, ang).scaled(Vector3.ONE * k), Vector3(x, Dati.altezza(x, z) - 0.03, z)), Color(cf.r, cf.g, cf.b, 0.0)])
			elif n % 3 == 0:
				var x2 := float(e[0]) + cos(ang) * 0.85
				var z2 := float(e[2]) + sin(ang) * 0.85
				var k2 := 0.9 + 1.1 * fposmod(float(n) * 0.618, 1.0)
				var cl: Color = luci[n % 3]
				funghi.append([Transform3D(Basis(Vector3.UP, ang).scaled(Vector3.ONE * k2), Vector3(x2, Dati.altezza(x2, z2) - 0.02, z2)), Color(cl.r, cl.g, cl.b, 1.0)])
	Mondo.sciame(_cristalli, _mesh_funghi(), _mat_luce("fungo"), funghi, false, 70.0)
	Mondo.sciame(_cristalli, mesh_fiori(), materia_fiori(), cespi, false, 80.0)


## Dentro una Prova: grappoli di funghi luminosi lungo i muri delle stanze, nel colore dell'ala, tirato verso
## l'ambra (turchesi, erano dischi di plastica). Stanno entro mezzo metro dal muro, dove non si cammina; un solo MultiMesh per Prova.
static func arreda_prova(cripta: Cripta) -> void:
	if cripta == null or cripta.has_node("FunghiTenebra"):
		return
	if int(cripta._T.stile) == 1:
		return                  # nella Forgia niente funghi: lì ci sono scorie e braci (arredi_prova.gd)
	var voci: Array = []
	var n := 0
	for st in cripta._stanze:
		var r: Array = st.r
		var x1 := float(r[0])
		var z1 := float(r[1])
		var x2 := float(r[2])
		var z2 := float(r[3])
		if String(st.get("tipo", "")) in ["ponte", "passerella", "cancello"]:
			continue
		var col: Color = cripta._colore_stanza(st).lerp(Color(0.80, 0.58, 0.20), 0.60)
		var giro := 2.0 * ((x2 - x1) + (z2 - z1))
		for k in range(int(giro / 7.0)):
			n += 1
			var t := fposmod(float(n) * 0.6180339, 1.0) * giro
			var p := Vector2.ZERO
			var lx := x2 - x1
			var lz := z2 - z1
			if t < lx:
				p = Vector2(x1 + t, z1 + 0.3)
			elif t < lx + lz:
				p = Vector2(x2 - 0.3, z1 + (t - lx))
			elif t < 2.0 * lx + lz:
				p = Vector2(x2 - (t - lx - lz), z2 - 0.3)
			else:
				p = Vector2(x1 + 0.3, z2 - (t - 2.0 * lx - lz))
			if cripta.calpestabile(cripta.origine.x + p.x, cripta.origine.y + p.y, 0.5):
				continue                       # in mezzo a un varco: lì si passa
			var k2 := 1.0 + 1.4 * fposmod(float(n) * 0.37, 1.0)
			voci.append([Transform3D(Basis(Vector3.UP, float(n) * 2.4).scaled(Vector3.ONE * k2), Vector3(p.x, 0.0, p.y)), Color(col.r, col.g, col.b, 1.0)])
	if voci.is_empty() or cripta._sale.funghi(cripta, voci):
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mesh_funghi()
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, voci[i][0])
		mm.set_instance_color(i, voci[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.name = "FunghiTenebra"
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shader/tenebra_fungo.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cripta.add_child(mi)


## Lucciole attorno a chi gioca: una sessantina di puntini che salgono piano.
func _crea_lucciole() -> void:
	_lucciole = GPUParticles3D.new()
	_lucciole.amount = 70
	_lucciole.lifetime = 7.0
	_lucciole.preprocess = 7.0
	_lucciole.local_coords = false
	_lucciole.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 2.2, 24)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 80.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.45
	pm.gravity = Vector3(0, 0.03, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	var sfuma := Gradient.new()
	# s'accendono e si spengono due volte nella loro vita, dal giallo al verde marcio
	sfuma.set_color(0, Color(0.86, 0.78, 0.16, 0.0))
	sfuma.set_color(1, Color(0.42, 0.66, 0.20, 0.0))
	for k in [[0.18, Color(0.88, 0.80, 0.18, 1.0)], [0.42, Color(0.78, 0.80, 0.20, 0.7)], [0.52, Color(0.66, 0.76, 0.20, 0.10)], [0.66, Color(0.58, 0.76, 0.22, 1.0)], [0.84, Color(0.46, 0.70, 0.22, 0.8)]]:
		sfuma.add_point(k[0], k[1])
	var gt := GradientTexture1D.new()
	gt.gradient = sfuma
	pm.color_ramp = gt
	_lucciole.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.085, 0.085)
	q.material = Equip.mat_lucciola()          # chicchi di brace verde: col cuore bianco e l'alone erano lampadine
	_lucciole.draw_pass_1 = q
	add_child(_lucciole)


# ------------------------------------------------------------------ le luci della notte nelle mappe lontane
## Che cosa si accende di notte in ogni mappa: funghi ai piedi di un fusto ogni `ogni`, cespi fioriti accanto ai
## cespugli, cristalli accanto a una roccia ogni `rocce`; `chioma`: tinta, forza e luce propria delle foglie di notte.
const LUCI_MAPPE := {
	"selva": {"funghi": [Color(0.34, 0.80, 0.30), Color(0.24, 0.76, 0.52), Color(0.60, 0.78, 0.22)], "ogni": 6,
		"fiori": [Color(0.60, 0.68, 0.28), Color(0.72, 0.64, 0.46)], "cristalli": [Color(0.46, 0.84, 0.16)], "rocce": 2,
		"chioma": [Color(0.4, 0.95, 0.85), 0.5, 0.04]},
	"distesa": {"funghi": [Color(0.95, 0.36, 0.10), Color(0.85, 0.20, 0.08)], "ogni": 2,
		"fiori": [Color(0.84, 0.24, 0.07), Color(0.88, 0.44, 0.11), Color(0.58, 0.09, 0.08)],
		"cristalli": [Color(1.0, 0.34, 0.06), Color(0.92, 0.14, 0.05)], "rocce": 2,
		"chioma": [Color(1.0, 0.45, 0.6), 0.55, 0.08]},
	"lago": {"funghi": [Color(0.42, 0.74, 0.78), Color(0.76, 0.68, 0.50)], "ogni": 4, "ciuffi": 2,
		"fiori": [Color(0.74, 0.50, 0.48), Color(0.68, 0.70, 0.64), Color(0.78, 0.62, 0.32)], "cristalli": [Color(0.38, 0.74, 0.84)], "rocce": 2,
		"chioma": [Color(1.0, 0.7, 0.95), 0.45, 0.12], "verdi": [Color(0.42, 0.86, 0.96), 0.5, 0.05]},          # verdi: pini e cespugli (col rosa dei ciliegi erano grigi)
	"vestigia": {"funghi": [Color(0.54, 0.42, 0.84), Color(0.42, 0.48, 0.80)], "ogni": 3, "ciuffi": 4,
		"fiori": [Color(0.90, 0.09, 0.10), Color(0.82, 0.07, 0.12), Color(0.90, 0.14, 0.09), Color(0.74, 0.68, 0.66)], "cristalli": [Color(0.52, 0.40, 0.86)], "rocce": 3,
		"chioma": [Color(0.55, 0.5, 0.75), 0.5, 0.03]},
	"arena": {"funghi": [Color(0.90, 0.20, 0.14), Color(0.80, 0.36, 0.14)], "ogni": 4, "ciuffi": 3,
		"fiori": [Color(0.86, 0.12, 0.12), Color(0.78, 0.32, 0.26)], "cristalli": [Color(0.95, 0.12, 0.08)], "rocce": 5,
		"chioma": [Color(1.0, 0.62, 0.46), 0.45, 0.05], "verdi": [Color(0.72, 0.66, 0.60), 0.5, 0.03]},
}
static var _mat_luci: Dictionary = {}


static func _mat_luce(quale: String) -> ShaderMaterial:
	if not _mat_luci.has(quale):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/tenebra_%s.gdshader" % quale)
		_mat_luci[quale] = m
	return _mat_luci[quale]


## Chiamata da terra_lontana.gd dopo aver piantato la vegetazione (`veg`: specie → [[x, y, z, …], …]).
## Funghi, gigli e schegge stanno accanto a fusti, cespugli e rocce (già ostacoli o che non intralciano).
static func luci_mappa(radice: Node3D, id: String, veg: Dictionary, _centro: Vector2) -> void:
	var t: Dictionary = LUCI_MAPPE.get(id, {})
	if t.is_empty():
		return
	var funghi: Array = []
	var cespi: Array = []
	var cristalli: Array = []
	var acqua := float((Dati.gioco.MAPPE[id].terreno as Dictionary).get("acqua", -1000.0)) + 0.12
	var n := 0
	for specie in veg:
		for e in veg[specie]:
			n += 1
			var ang := float(n) * 2.399
			var chi := fposmod(float(n) * 0.618, 1.0)
			var px := float(e[0])
			var pz := float(e[2])
			if String(specie) == "roccia":
				if n % int(t.rocce) == 0:
					var x := px + cos(ang) * 1.3
					var z := pz + sin(ang) * 1.3
					var cc: Color = t.cristalli[n % (t.cristalli as Array).size()]
					cristalli.append([Transform3D(Basis(Vector3.UP, ang).scaled(Vector3.ONE * (0.6 + 1.0 * chi)), Vector3(x, Mappe.altezza(x, z) - 0.15, z)), cc])
			elif String(specie) == "cespuglio":
				# i ciuffi di gigli attorno al cespuglio, fuori dalle sue foglie (a un metro dal centro ci stavano dentro)
				for k in range(int(t.get("ciuffi", 1))):
					var a2 := ang + k * 2.2
					var lungi := 1.75 + 0.55 * fposmod(chi + k * 0.37, 1.0) + 0.45 * k
					var x2 := px + cos(a2) * lungi
					var z2 := pz + sin(a2) * lungi
					var y2 := Mappe.altezza(x2, z2)
					if y2 < acqua:
						continue
					var cf: Color = t.fiori[(n + k) % (t.fiori as Array).size()]
					cespi.append([Transform3D(Basis(Vector3.UP, a2).scaled(Vector3.ONE * (0.95 + 0.55 * fposmod(chi + k * 0.618, 1.0))), Vector3(x2, y2 - 0.03, z2)), Color(cf.r, cf.g, cf.b, 0.0)])
			elif n % int(t.ogni) == 0:
				var x3 := px + cos(ang) * 0.8
				var z3 := pz + sin(ang) * 0.8
				var cl: Color = t.funghi[n % (t.funghi as Array).size()]
				funghi.append([Transform3D(Basis(Vector3.UP, ang).scaled(Vector3.ONE * (0.9 + 1.2 * chi)), Vector3(x3, Mappe.altezza(x3, z3) - 0.02, z3)), Color(cl.r, cl.g, cl.b, 1.0)])
	Mondo.sciame(radice, _mesh_funghi(), _mat_luce("fungo"), funghi, false, 70.0)
	Mondo.sciame(radice, mesh_fiori(), materia_fiori(), cespi, false, 80.0)
	Mondo.sciame(radice, _mesh_schegge(), _mat_luce("cristallo"), cristalli, false, 150.0)


# ------------------------------------------------------------------ schegge
static var _schegge: ArrayMesh


## Quello che resta dove è caduto un pezzo d'obelisco: schegge di pietra nera sfaldata, a facce piatte, con la punta spezzata di sbieco, e i calcinacci attorno. Nella crepa cova ancora la
## voce che c'era dentro (tenebra_cristallo.gdshader). UV: x gira attorno, una unità per faccia; y i metri da terra.
static func _mesh_schegge() -> ArrayMesh:
	if _schegge != null:
		return _schegge
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const LATI := 5
	var n := 0
	# [x, z, altezza, mezza larghezza, quanto pende, verso dove]
	for f: Array in [[0.0, 0.0, 2.35, 0.36, 0.16, 0.6], [0.42, 0.16, 1.25, 0.24, 0.46, 0.35], [-0.34, 0.26, 0.92, 0.22, 0.60, 2.5], [0.08, -0.44, 0.70, 0.20, 0.52, 4.6],
			[-0.66, -0.30, 0.26, 0.17, 0.9, 3.6], [0.80, -0.26, 0.20, 0.15, 1.0, 5.9], [0.36, 0.72, 0.18, 0.13, 0.9, 1.2]]:
		n += 1
		var alto: float = f[2]
		var largo: float = f[3]
		var via := Vector3(cos(f[5]), 0, sin(f[5])) * (f[4] as float)
		var giri := []
		for g: Vector2 in [Vector2(0.0, 1.05), Vector2(0.16, 1.14), Vector2(0.52, 0.86), Vector2(0.84, 0.52)]:
			var giro := []
			for i in range(LATI):
				var a := TAU * i / LATI + 0.35 * sin(i * 2.7 + n)
				var r := largo * g.y * (1.0 + 0.16 * sin(i * 5.1 + n * 3.0 + g.x * 9.0))
				var y := g.x * alto
				if g.x > 0.8:
					y += largo * 0.75 * cos(a - n * 1.7)                     # dove si è spezzata, il taglio è di sbieco
				giro.append(Vector3(f[0], -0.12, f[1]) + Vector3(cos(a) * r, y, sin(a) * r * 0.70) + via * alto * g.x * (0.6 + 0.4 * g.x))
			giri.append(giro)
		var punta := Vector3(f[0], -0.12 + alto, f[1]) + via * alto * 0.95 + Vector3(cos(n * 1.7), 0.35, sin(n * 1.7) * 0.7) * largo * 0.22
		for g in range(giri.size()):
			for i in range(LATI):
				var i2 := (i + 1) % LATI
				var quattro := [giri[g][i], giri[g + 1][i], giri[g + 1][i2], giri[g][i2]] if g < giri.size() - 1 else [giri[g][i], punta, giri[g][i2]]
				var lungo := [float(i), float(i), i + 1.0, i + 1.0] if g < giri.size() - 1 else [float(i), i + 0.5, i + 1.0]
				for j: int in ([0, 1, 2, 0, 2, 3] if g < giri.size() - 1 else [0, 1, 2]):
					st.set_uv(Vector2(lungo[j] + n * 0.37, (quattro[j] as Vector3).y))
					st.add_vertex(quattro[j])
	st.generate_normals()
	_schegge = st.commit()
	return _schegge


## Un gruppo di schegge accanto a una roccia su tre del mondo aperto. La brace ha il colore di chi abita lì vicino, fredda sull'Altopiano; le più grandi di notte fanno luce.
func _semina_cristalli() -> void:
	_cristalli = Node3D.new()
	_cristalli.name = "Cristalli"
	gioco.mondo.add_child(_cristalli)
	var rocce: Array = Dati.gioco.get("vegetazione", {}).get("roccia", [])
	var voci: Array = []
	var centro: Dictionary = Dati.costanti.CENTER
	const BRACI := {"fenice": Color(1.0, 0.36, 0.07), "tigre": Color(0.95, 0.17, 0.06), "drago": Color(0.20, 0.82, 0.50)}
	for i in range(0, rocce.size(), 3):
		var e: Array = rocce[i]
		var ang := float(i) * 2.399
		var x := float(e[0]) + cos(ang) * 1.3
		var z := float(e[2]) + sin(ang) * 1.3
		var col := Color(0.30, 0.62, 0.95)
		if Vector2(x - float(centro.x), z - float(centro.z)).length() > 110.0:
			var vicino := INF
			for kid: String in BRACI:
				var v: Dictionary = Dati.gioco.villaggi[kid]
				var d := Vector2(x - float(v.x), z - float(v.z)).length()
				if d < vicino:
					vicino = d
					col = BRACI[kid]
		var s := 0.7 + 1.1 * fposmod(float(i) * 0.618, 1.0)
		var dove := Vector3(x, Dati.altezza(x, z) - 0.15, z)
		voci.append([Transform3D(Basis(Vector3.UP, ang).scaled(Vector3.ONE * s), dove), col])
		if s > 1.0:
			var luce := Edifici.luce_notte(dove + Vector3(cos(ang), 0.0, sin(ang)) * 1.3 + Vector3(0, 1.0, 0), col, 0.7, 6.5, _cristalli)       # di lato: dentro la pietra faceva una macchia tonda
			luce.light_color = col.lerp(Color.WHITE, 0.12)
			luce.light_specular = 0.0
	Mondo.sciame(_cristalli, _mesh_schegge(), _mat_luce("cristallo"), voci, false, 150.0)

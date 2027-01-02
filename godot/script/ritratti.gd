class_name Ritratti
extends Node
## Ritratti veri di un personaggio, per i riquadri della creazione (acconciature, barbe, volti pronti, segni, trucco, e il
## busto con l'armatura di ogni grado): una figura sola in un piccolo mondo a parte, fotografata una richiesta per volta.
##   var r := Ritratti.new(); add_child(r)
##   r.chiedi({"cls": "lama", "kd": "drago", "sx": "m"}, asp, "capelli", func(t: Texture2D): …)
##   r.svuota()                    dimentica le richieste ancora in coda (si è cambiata scheda); non quelle dei busti
## Viste: "volto" (di fronte, stretta) · "capelli" (tre quarti, larga) · "barba" (tre quarti, bassa) · "segni" (di fronte) ·
## "busto" (dal mento alla vita, con l'armatura che c'è in `info`; il volto resta fuori e non serve rifarlo se cambia).
## Gli occhi di una figura stanno a 2,13 m da terra, la cima della testa a 2,35.

const LATO := 176                                  # punti dell'immagine
const VISTE := {                                   # quota guardata, metri inquadrati in altezza, giro della figura
	"volto": [2.085, 0.30, 0.24],
	"segni": [2.105, 0.345, 0.0],
	"barba": [2.055, 0.37, 0.38],
	"capelli": [2.125, 0.56, 0.62],
	"busto": [1.585, 0.92, 0.42],
	"intero": [1.34, 2.95, 0.42],          # tutta la figura, vestita com'è in `info` (i completi del Guardaroba)
}

static var _fatti := {}                            # ritratti già fatti (chiave: corpo, aspetto e vista)

var _vp: SubViewport
var _cam: Camera3D
var _telo: ColorRect
var _p: Personaggio = null
var _chi := ""                                     # classe, regno e corpo della figura di adesso
var _coda: Array = []
var _adesso := {}                                  # la richiesta che si sta disegnando
var _posa_tra := 0


func _init() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(LATO, LATO)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_CLEAR_COLOR
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.92, 0.78, 0.66)
	amb.ambient_light_energy = 0.50
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.tonemap_white = 1.6
	_cam = Camera3D.new()
	_cam.fov = 16.0
	_cam.near = 0.2
	_cam.far = 12.0
	_cam.environment = amb
	_vp.add_child(_cam)
	# luce calda di tre quarti, e alle spalle la brace di taglio
	for l in [[Vector3(-32, -36, 0), Color(1.0, 0.93, 0.82), 1.25], [Vector3(-22, 152, 0), Color(1.0, 0.50, 0.26), 1.3]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		_vp.add_child(s)
	# la stessa passata delle schermate: il blu delle stoffe scende nel sangue e nel nero, come sulla figura grande
	var sopra := CanvasLayer.new()
	var telo := ColorRect.new()
	telo.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/antico_soglia.gdshader")
	m.set_shader_parameter("bordi", 0.0)
	telo.material = m
	sopra.add_child(telo)
	_telo = telo
	_vp.add_child(sopra)


func svuota(vista := "") -> void:
	_coda = _coda.filter(func(r: Dictionary) -> bool: return r.vista != vista if vista != "" else r.vista == "busto")


## Butta i ritratti tenuti da parte (si entra nel mondo: non servono più).
static func dimentica() -> void:
	_fatti.clear()


## `su` riceve la texture (subito, se quel ritratto è già stato fatto).
func chiedi(info: Dictionary, asp: Dictionary, vista: String, su: Callable) -> void:
	var chi := "%s|%s|%s" % [info.get("cls"), info.get("kd"), info.get("sx")]
	if vista == "busto":
		chi += "|%s" % info.get("b")
	elif vista == "intero":
		chi = JSON.stringify(info)
	var k := chi + "|" + vista + "|" + (JSON.stringify(asp) if vista != "busto" else str(asp.get("pel")))
	if _fatti.has(k):
		su.call(_fatti[k])
		return
	_coda.append({"k": k, "chi": chi, "info": info.duplicate(), "asp": asp.duplicate(true), "vista": vista, "su": su})


## Un passo a fotogramma: si mette in posa e si chiede il disegno, al fotogramma dopo si prende l'immagine.
func _process(_dt: float) -> void:
	if _posa_tra > 0:                                 # la figura nuova prende la posa da ferma
		_posa_tra -= 1
		if _posa_tra == 0:
			_p.process_mode = Node.PROCESS_MODE_DISABLED        # e lì resta: i ritratti sono tutti uguali
		return
	if not _adesso.is_empty():
		_prendi(_adesso)
		_adesso = {}
	if _coda.is_empty():
		return
	if _chi != _coda[0].chi:
		_nuova_figura(_coda[0])
		return
	_adesso = _coda.pop_front()
	_in_posa(_adesso)


func _nuova_figura(r: Dictionary) -> void:
	_chi = r.chi
	if _p != null:
		_p.queue_free()
	# senza armatura (tranne per i busti) e senza copricapo: si devono vedere testa e collo
	_p = Entita.figura_giocatore(r.info if r.vista == "intero" else {"cls": r.info.cls, "kd": r.info.kd, "sx": r.info.sx, "asp": r.asp, "b": r.info.get("b") if r.vista == "busto" else null, "w": null, "h": null, "f": null})
	_p.da_ritoccare = true
	_vp.add_child(_p)
	_p.muovi(0.0, 0.1)
	_posa_tra = 3


func _in_posa(r: Dictionary) -> void:
	if r.vista != "intero":
		_p.metti_testa(Aspetto.stile(r.asp), Aspetto.tinta(r.asp), Color(0.15, 0.15, 0.2), Stile.regno(String(r.info.kd)))
		Aspetto.applica(_p, r.asp, String(r.info.sx) == "f")
	_telo.visible = r.vista != "intero"                # nel gioco la figura accanto non ce l'ha
	var v: Array = VISTE.get(r.vista, VISTE.volto)
	_p.rotation.y = v[2]
	_cam.position = Vector3(0, v[0] + 0.02, float(v[1]) * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)))
	_cam.look_at(Vector3(0, v[0], 0))
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _prendi(r: Dictionary) -> void:
	var im := _vp.get_texture().get_image()
	if im == null or im.is_empty():
		return
	var t := ImageTexture.create_from_image(im)
	if _fatti.size() > 260:
		_fatti.clear()
	_fatti[r.k] = t
	if (r.su as Callable).is_valid():
		r.su.call(t)

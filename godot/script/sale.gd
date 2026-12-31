class_name Sale
extends RefCounted
## Come si veste una Prova del Sigillo con forme scolpite, dove prima c'erano scatole e cilindri (Blocco 35).
## `Cripta` compone la pianta (muri, varchi, ostacoli, porte, tesoro) e a ogni pezzo chiede prima qui: chi risponde `true` l'ha già messo lui, sennò si fa com'era.
## Una Prova ha una classe sua (`sale_cripta.gd`, `sale_forgia.gd`…) che riscrive solo le funzioni dei pezzi che ha scolpito, e un file di forme
## (`modelli/sale_ID.glb`, lo scrive `tools/effetti/sale_ID.py`). Una Prova senza la sua classe resta com'è.
##
## - `metti`: i pezzi che si ripetono. Quelli uguali di una stanza diventano un disegno solo (un MultiMesh per forma, materia e stanza: `chiudi`, alla fine).
## - `nodo`: i pezzi che si muovono (un coperchio, una leva) o che ci sono una volta sola e meritano i loro livelli di dettaglio.
## Le coordinate sono quelle della pianta, y = 0 il pavimento. Il telaio `t` di un muro (centro, direzione, normale verso la stanza) si usa con `c._pm`, `c._yaw_muro`:
## un pezzo da muro ha il dietro sul piano z = 0 e il davanti verso +z.
## Dove si può camminare lo decide il server: qui non si sposta e non si allarga niente che ingombri il passo.

var file := ""                       # le forme della Prova (modelli/sale_ID.glb)
var materie: Dictionary = {}         # nome → parametri di scolpita.gdshader (con "legno": true quelli di tarlato.gdshader)

var _forme: Dictionary = {}
var _fatte: Dictionary = {}          # nome → ShaderMaterial
var _fila: Dictionary = {}           # stanza → { "forma|materia": [Transform3D, …] }


static func per(id: String) -> Sale:
	var f := "res://script/sale_%s.gd" % id
	return (load(f) as GDScript).new() as Sale if ResourceLoader.exists(f) else null


func forma(nome: String) -> Mesh:
	if _forme.is_empty() and ResourceLoader.exists(file):
		var tutte := (load(file) as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme.get(nome)


func materia(nome: String) -> ShaderMaterial:
	if not _fatte.has(nome):
		var ricetta: Dictionary = materie[nome]
		var m := ShaderMaterial.new()
		m.shader = Scolpiti.LEGNO if ricetta.get("legno", false) else Scolpiti.PIETRA
		for p in ricetta:
			if p != "legno":
				m.set_shader_parameter(p, ricetta[p])
		_fatte[nome] = m
	return _fatte[nome]


## Dove, girato di quanto attorno alla verticale, grande quanto (un numero, o un Vector3 per stirarlo).
static func a(dove: Vector3, giro := 0.0, misura: Variant = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro) * Basis.from_scale(misura if misura is Vector3 else Vector3.ONE * float(misura)), dove)


## Un pezzo che si ripete. `stanza`: di chi è (vuoto = quella che si sta costruendo): fuori vista sparisce con lei.
func metti(c: Cripta, nome: String, di_che: String, dove: Transform3D, stanza := "") -> void:
	var s := stanza if stanza != "" else c._chiave
	if not _fila.has(s):
		_fila[s] = {}
	var k := nome + "|" + di_che
	if not (_fila[s] as Dictionary).has(k):
		_fila[s][k] = []
	(_fila[s][k] as Array).append(dove)


## Un pezzo da solo, con i suoi livelli di dettaglio; `Edifici.fondi` non lo tocca (ha uno script).
func nodo(nome: String, di_che: String, genitore: Node3D, dove: Transform3D, vista := Cripta.VISTA) -> Statue:
	var q := Statue.new()
	q.name = nome
	q.mesh = forma(nome)
	q.material_override = materia(di_che)
	q.transform = dove
	q.visibility_range_end = vista
	genitore.add_child(q, true)
	return q


## Alla fine: i mucchi dei pezzi messi con `metti`.
func chiudi(c: Cripta) -> void:
	for s in _fila:
		for k in _fila[s]:
			var chi: PackedStringArray = String(k).split("|")
			var tutti: Array = _fila[s][k]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = forma(chi[0])
			mm.instance_count = tutti.size()
			for i in range(tutti.size()):
				mm.set_instance_transform(i, tutti[i])
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%s" % [chi[0], s]
			mi.multimesh = mm
			mi.material_override = materia(chi[1])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = Cripta.VISTA
			c._radice(String(s)).add_child(mi, true)
	_fila.clear()


# ------------------------------------------------------------------ i pezzi: chi li ha scolpiti li riscrive e risponde true
## Un muro intero (con pilastrini e campate); il telaio è già fra quelli lungo i quali si mettono gli arredi.
func muro(_c: Cripta, _t: Dictionary) -> bool:
	return false


func pilastrino(_c: Cripta, _t: Dictionary, _al: float) -> bool:
	return false


## Quello che sta fra due pilastrini, larghi `larga`; `k` il numero della campata.
func campata(_c: Cripta, _t: Dictionary, _al: float, _larga: float, _k: int) -> bool:
	return false


func torcia(_c: Cripta, _t: Dictionary, _al: float, _colore: Color) -> bool:
	return false


func stendardo(_c: Cripta, _t: Dictionary, _al: float, _colore: Color) -> bool:
	return false


func nicchia(_c: Cripta, _t: Dictionary, _al: float, _grande: bool) -> bool:
	return false


func radici(_c: Cripta, _t: Dictionary, _al: float) -> bool:
	return false


func catene(_c: Cripta, _t: Dictionary, _al: float, _quante: int) -> bool:
	return false


func tubi(_c: Cripta, _t: Dictionary, _al: float) -> bool:
	return false


func colata(_c: Cripta, _t: Dictionary, _al: float) -> bool:
	return false


func parapetto(_c: Cripta, _t: Dictionary) -> bool:
	return false


## Il passaggio fra due stanze. `che`: larg, alto (dell'architrave), boss, ala, colore (alfa 0 = nessun segno), su_parapetto e sul_vuoto (niente muro ai lati), entra e sala.
func varco(_c: Cripta, _t: Dictionary, _che: Dictionary) -> bool:
	return false


func canale(_c: Cripta, _s: Dictionary, _root: Node3D) -> bool:
	return false


func portone(_c: Cripta, _root: Node3D, _cx: float, _z: float) -> bool:
	return false


func ingresso(_c: Cripta, _s: Dictionary, _root: Node3D) -> bool:
	return false


func bivio(_c: Cripta, _s: Dictionary, _root: Node3D) -> bool:
	return false


func sala_boss(_c: Cripta, _s: Dictionary, _root: Node3D) -> bool:
	return false


## pilastro, colonna, sarcofago, urna, incudine, crogiolo…: `rg` è il raggio che ingombra per il server.
func ostacolo(_c: Cripta, _forma: String, _p: Vector3, _rg: float, _root: Node3D, _col: Color) -> bool:
	return false


## La strada chiusa questa settimana: `t` è il telaio del varco murato, `col` il colore dell'ala.
func frana(_c: Cripta, _f: Dictionary, _t: Dictionary, _col: Color) -> bool:
	return false


func pericolo(_c: Cripta, _tr: Dictionary, _root: Node3D, _col: Color) -> bool:
	return false


## Il cancello che scende nel pavimento: si riempie `n`, centrato sul varco largo `larg` (in x se `lungo_x`).
func cancello(_c: Cripta, _n: Node3D, _larg: float, _lungo_x: bool, _col: Color) -> bool:
	return false


## Il ponte mobile: si riempie `n`, centrato, misure `d` (l'impalcato ha la faccia di sopra a y = 0).
func ponte(_c: Cripta, _n: Node3D, _d: Vector3, _lungo_z: bool, _col: Color) -> bool:
	return false


## Quello che sbarra l'imbocco del ponte finché è sommerso (scende nel pavimento e sparisce): si riempie `n`, centrato, largo `larga` in x (in z se non `lungo_z`).
func sbarra(_c: Cripta, _n: Node3D, _larga: float, _lungo_z: bool, _col: Color) -> bool:
	return false


## Il server avverte che una trappola a tempo sta per scattare, fra `fra` secondi: chi ha fatto un maglio lo alza e lo cala.
func scatta(_c: Cripta, _id: String, _fra: float) -> void:
	pass


func leva(_c: Cripta, _l: Dictionary, _p: Vector3, _root: Node3D, _col: Color) -> bool:
	return false


func tesoro(_c: Cripta, _p: Vector3, _root: Node3D) -> bool:
	return false


func ritorno(_c: Cripta, _rt: Dictionary, _p: Vector3, _root: Node3D) -> bool:
	return false


## Le costole sopra una sala.
func volta(_c: Cripta, _s: Dictionary, _rng: RandomNumberGenerator) -> bool:
	return false


## Un mucchio di cose contro il muro, nel punto `p` girato di `yaw`; `caso` (0-1) sceglie quale.
func arredo(_c: Cripta, _root: Node3D, _p: Vector3, _yaw: float, _caso: float, _ala: String, _tipo: String, _rng: RandomNumberGenerator) -> bool:
	return false


## I funghi che fanno luce lungo i muri: `voci` = [trasformazione, colore].
func funghi(_c: Cripta, _voci: Array) -> bool:
	return false


## Quello che si vede oltre i muri di una Prova all'aperto (suolo, alberi, lontananze).
func fuori(_c: Cripta) -> bool:
	return false


## Quello che c'è dove il pavimento manca (l'acqua, la lava, il buio): `r` = [x1, z1, x2, z2].
func vuoto(_c: Cripta, _r: Array) -> bool:
	return false

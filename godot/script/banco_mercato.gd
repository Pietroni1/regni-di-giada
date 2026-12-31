class_name BancoMercato
extends Node3D
## Un banco del Mercato delle Lanterne: un carretto a mano (tools/effetti/mercato.py) col telo a strisce nei colori di chi vende, la sua insegna, una lanterna, e sopra le cose vere che ha in vendita
## (oggetto_terra.gd). Se non c'è nessuno resta il fagotto legato. Chi compra sta verso +z.
##   BancoMercato.crea(ban)      ban = { n nome, s stemma della casata, f chi è (un forestiero), g [{ id, up, r, an }] } come lo manda server/mercato.js, oppure null: vuoto

const MISURA := 3.0
const PIANO := 0.93             # quanto è alto il banco, e il gradino di dietro (gli stessi numeri di mercato.py)
const GRADINO := 1.17
const RICETTE := {
	"carretto": [["6b4a2e", 0.0, 0.72, 0.0, 3], ["8f867a", 0.75, 0.42, 0.0, 0], ["b59a66", 0.0, 0.9, 0.0, 1]],
	"involto": [["7f7256", 0.0, 0.95, 0.0, 1], ["a5854e", 0.0, 0.9, 0.0, 1], ["a5854e", 0.0, 0.9, 0.0, 1]],
}
## Le insegne dei forestieri (figura, scudo, campo, segno: shared/casata.js). Chi vende senza una casata ha quella del mercato, la lanterna.
const INSEGNE := {
	"sesamo": [6, 0, 4, 12], "kin": [3, 4, 11, 3], "moneta": [13, 0, 9, 4], "vedova": [4, 0, 0, 8], "cieco": [19, 2, 7, 1], "bottone": [18, 5, 5, 1],
}
const DEL_MERCATO := [7, 0, 2, 1]

static var _forme := {}
static var _mat := {}
static var _lampade: Array = []          # la lanterna di carta fusa in due mesh (carta accesa, legno): da intera sono cinque pezzi, e i banchi sono diciotto


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/mercato.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme.get(nome)


static func _materia(chiave: String, ricetta: Array) -> ShaderMaterial:
	if not _mat.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = OggettoTerra.SH
		for i in 3:
			var r: Array = ricetta[i]
			m.set_shader_parameter(["prima", "seconda", "terza"][i], r[0] if r[0] is Color else Color(String(r[0])))
			m.set_shader_parameter(["prima_com", "seconda_com", "terza_com"][i], Vector4(r[1], r[2], r[3], r[4]))
		_mat[chiave] = m
	return _mat[chiave]


## Lo stemma che va sull'insegna di un banco.
static func insegna_di(ban: Dictionary) -> Array:
	if ban.get("f") != null:
		return INSEGNE.get(String(ban.f), DEL_MERCATO)
	return ban.s if ban.get("s") is Array else DEL_MERCATO


static func crea(ban) -> BancoMercato:
	var b := BancoMercato.new()
	b._pezzo("carretto", _materia("carretto", RICETTE.carretto))
	if ban is Dictionary:
		b._apri(ban)
	else:
		b._pezzo("involto", _materia("involto", RICETTE.involto))
	return b


func _pezzo(nome: String, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forma(nome)
	mi.material_override = mat
	mi.scale = Vector3.ONE * MISURA
	mi.visibility_range_end = 90.0
	mi.set_instance_shader_parameter("spinta", 0.0)          # il legno non luccica come il bottino
	add_child(mi)
	return mi


func _apri(ban: Dictionary) -> void:
	var s: Array = insegna_di(ban)
	# il telo, di tela stinta dal sole e affumicata dalle lanterne: dei colori dell'insegna resta il ricordo
	var c := Stemma.tinta(int(s[2])).lerp(Color(0.24, 0.17, 0.11), 0.46)
	var g := Stemma.tinta(int(s[3])).lerp(Color(0.33, 0.25, 0.16), 0.58)
	_pezzo("tenda", _materia("tenda_%d_%d" % [int(s[2]), int(s[3])], [[c, 0.0, 0.95, 0.0, 1], [g, 0.0, 0.95, 0.0, 1], [g, 0.0, 0.95, 0.0, 1]]))
	var i := Vessillo.crea({"s": s, "g": 1}, "insegna")
	i.position = Vector3(1.40, 2.02, 0.64)
	i.rotation.y = PI / 2.0
	add_child(i)
	_lampada(Vector3(-1.17, 2.10, 0.86))
	Edifici.luce_notte(Vector3(-0.35, 1.95, 0.62), Color(1.0, 0.78, 0.55), 2.1, 5.5, self).shadow_enabled = false
	_merci(ban.get("g", []) if ban.get("g") is Array else [])


func _lampada(dove: Vector3) -> void:
	if _lampade.is_empty():
		var g := Node3D.new()
		Edifici.lanterna_carta(Vector3.ZERO, Color(1.0, 0.62, 0.28), g, 0.8)
		Edifici.fondi(g)
		for q in g.find_children("*", "MeshInstance3D", true, false):
			if (q as MeshInstance3D).mesh != null:
				_lampade.append([(q as MeshInstance3D).mesh, (q as MeshInstance3D).material_override, (q as MeshInstance3D).transform])
		g.free()
	for l: Array in _lampade:
		var mi := MeshInstance3D.new()
		mi.mesh = l[0]
		mi.material_override = l[1]
		mi.position = dove + (l[2] as Transform3D).origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
		add_child(mi)


## Le armi in piedi sul gradino di dietro, il resto davanti; quello che non ci sta davanti va dietro.
func _merci(tutte: Array) -> void:
	var dietro: Array = []
	var davanti: Array = []
	for o in tutte:
		if not (o is Dictionary) or not Dati.ITEMS.has(String(o.get("id", ""))):
			continue
		var arma := String(Dati.ITEMS[String(o.id)].get("type", "")) == "weapon"
		(dietro if (arma and dietro.size() < 4) or davanti.size() >= 3 else davanti).append(o)
	for fila in [[dietro, -0.27, GRADINO], [davanti, 0.13, PIANO]]:
		var l: Array = fila[0]
		for k in l.size():
			var cosa := OggettoTerra.in_mostra(l[k])
			var x := lerpf(-0.80, 0.80, (k + 0.5) / l.size())
			var in_piedi: bool = cosa.get_meta("in_piedi", false)
			cosa.position = Vector3(x, float(fila[2]) + (0.03 if in_piedi else 0.0), float(fila[1]))
			cosa.rotation = Vector3(-0.06 if in_piedi else 0.0, 0.35 * sin(k * 2.1 + 1.0), 0.0)
			add_child(cosa)
			for mi: MeshInstance3D in cosa.find_children("*", "MeshInstance3D", true, false):
				mi.visibility_range_end = 26.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

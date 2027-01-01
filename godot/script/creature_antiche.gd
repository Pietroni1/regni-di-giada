class_name CreatureAntiche
## Le creature nello stile antico (1 gennaio): i pezzi scolpiti (tools/effetti) e la loro materia a quadretti (shader/creatura_antica*.gdshader).
## Chi fa una figura: i pezzi con `metti`, appesi ai nodi che la sua `anima` muove; i colori con `materia`, che tiene da parte quelle già fatte (una per specie, non una per mostro).

static var _materie := {}
static var _pezzi := {}


## Una materia. r: "prima", "seconda", "terza" = [colore, metallo, lustro, luce propria, trama]; i numeri e le trame sono spiegati in creatura_antica.gdshaderinc. Gli altri nomi vanno così come
## sono allo shader: macchia (colore), macchie, fasce, fitto; e per le cose sottili (`orli`): strappi, buchi, sventola, traspare.
static func materia(nome: String, r: Dictionary, orli := false) -> ShaderMaterial:
	var k := nome + (":orli" if orli else "")
	if _materie.has(k):
		return _materie[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/creatura_antica_orli.gdshader" if orli else "res://shader/creatura_antica.gdshader")
	for q: String in r:
		if q in ["prima", "seconda", "terza"]:
			var v: Array = r[q]
			m.set_shader_parameter(q, v[0])
			m.set_shader_parameter(q + "_com", Vector4(float(v[1]), float(v[2]), float(v[3]), float(v[4])))
		else:
			m.set_shader_parameter(q, r[q])
	_materie[k] = m
	return m


## Un pezzo scolpito: la forma `nome` dentro res://modelli/`file`.glb.
static func pezzo(file: String, nome: String) -> Mesh:
	if not _pezzi.has(file):
		var forme := {}
		var s := (load("res://modelli/%s.glb" % file) as PackedScene).instantiate()
		for n: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			forme[String(n.name)] = n.mesh
		s.free()
		_pezzi[file] = forme
	var m: Mesh = _pezzi[file].get(nome)
	if m == null:
		push_error("CreatureAntiche: in %s.glb non c'è «%s»" % [file, nome])
	return m


## Lo mette sotto `padre`, con la sua materia. Le cose piccole o sottili non fanno ombra (`ombra` = falso): una figura lontana ne ha troppe.
static func metti(file: String, nome: String, mat: Material, padre: Node3D, dove := Vector3.ZERO, gira := Vector3.ZERO, ombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = pezzo(file, nome)
	mi.material_override = mat
	mi.position = dove
	mi.rotation = gira
	if not ombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


## Quanto è sveglia (0 … 1) e da dove parte il suo respiro: numeri d'istanza, uguali per tutti i pezzi con queste materie.
static func imposta(radice: Node, nome: String, quanto: float) -> void:
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).material_override as ShaderMaterial
		if m != null and m.shader != null and m.shader.resource_path.contains("creatura_antica"):
			(n as MeshInstance3D).set_instance_shader_parameter(nome, quanto)

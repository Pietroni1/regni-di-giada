class_name Antiche
extends RefCounted
## Le armature dello stile antico (tools/blender/antiche.py): non stanno dentro il corpo ma in un file loro, `antiche_uomo.glb` e `antiche_donna.glb`, e si
## appendono allo scheletro di chi le indossa. Solo i pezzi che servono: un corpo intero ne ha centinaia, qui se ne aggiungono dieci.
## Capi: `<classe>_a<g>` (0 senza corazza … 4), `<classe>_ae<g>` il copricapo, e per Mietitore e Negromante `<classe>_base`, la veste di sotto.

const FILE := {"base_uomo": "res://modelli/antiche_uomo.glb", "base_donna": "res://modelli/antiche_donna.glb"}
## I vestiti dei mestieri (tools/blender/gente.py, capi `gente_<mestiere>`): un file loro, che si apre solo nei villaggi.
const GENTE := {"base_uomo": "res://modelli/gente_uomo.glb", "base_donna": "res://modelli/gente_donna.glb"}
static var _capi: Dictionary = {}           # file → { capo: [[nome, mesh, pelle], …] }


static func _di(modello: String, capo: String) -> Dictionary:
	var file := String((GENTE if capo.begins_with("gente_") else FILE).get(modello, ""))
	if not _capi.has(file):
		var capi := {}
		if file != "" and ResourceLoader.exists(file):
			var s: Node = (load(file) as PackedScene).instantiate()
			for mi: MeshInstance3D in s.find_children("capo_*", "MeshInstance3D", true, false):
				var suo := String(mi.name).trim_prefix("capo_").get_slice("__", 0)
				if not capi.has(suo):
					capi[suo] = []
				capi[suo].append([mi.name, mi.mesh, mi.skin])
			s.free()
		_capi[file] = capi
	return _capi[file]


static func ha(modello: String, capo: String) -> bool:
	return _di(modello, capo).has(capo)


## Appende allo scheletro i capi di `wear` che stanno in questi file: poi Personaggio.umano li tratta come gli altri (colori, shader, stoffe che si muovono).
static func aggiungi(sk: Skeleton3D, modello: String, wear: Dictionary) -> void:
	for capo in wear:
		var zone := String(wear[capo].get("zone", "")) if wear[capo] is Dictionary else ""
		for v: Array in _di(modello, String(capo)).get(String(capo), []):
			var m: Mesh = v[1]
			if zone != "":                              # solo qualche pezzo di quel completo (Guardaroba)
				m = Guardaroba.taglio(modello, String(v[0]).trim_prefix("capo_"), m, zone)
				if m == null:
					continue
			var mi := MeshInstance3D.new()
			mi.name = v[0]
			mi.mesh = m
			mi.skin = v[2]
			sk.add_child(mi)
			mi.skeleton = NodePath("..")


## Il completo della classe al grado g; vuoto se per quel corpo non c'è.
static func completo(modello: String, classe: String, g: int, colori: Dictionary) -> Dictionary:
	var capo := "%s_a%d" % [classe, clampi(g, 0, 4)]
	if not ha(modello, capo):
		return {}
	var sotto := colori
	if classe == "lama" and g >= 2:
		sotto = colori.duplicate()           # gambesone e gorgiera coprono la veste di sotto: restano i pantaloni
		sotto["senza"] = ["stoffa", "fascia", "cuoio"]
	return {classe + "_base": sotto, capo: colori}


const PAGLIA := Color(0.36, 0.28, 0.15)       # paglia di molte piogge fa
## Le armature vecchie portano ancora il nome delle classi di prima.
const DI_PRIMA := {"monaco": "mietitore", "mistico": "negromante"}

## Come si veste chi non gioca (PNG, guardie, banditi, la corte caduta): il completo di una classe, le tinte di quella classe con sopra quelle date, e il copricapo (0: niente).
static func veste(modello: String, classe: String, g: int, elmo: int, tinte: Dictionary) -> Dictionary:
	var mia := String(DI_PRIMA.get(classe, classe))
	var colori: Dictionary = Tenebra.colori(mia, tinte.get("regno", Color(0.4, 0.1, 0.08)))
	for k in tinte:
		if tinte[k] is Color:
			colori[k] = tinte[k]
	var wear := completo(modello, mia, g, colori)
	if elmo > 0 and not wear.is_empty():
		wear["%s_ae%d" % [mia, clampi(elmo, 1, 4)]] = colori
	return wear


## Che capelli si vedono sotto quel copricapo.
static func capelli(classe: String, elmo: int, altrimenti: String) -> String:
	return [altrimenti, "hood", "bald"][copre(String(DI_PRIMA.get(classe, classe)), elmo)]


## Quanto copre il copricapo: 0 la fronte, 1 i capelli (cappucci), 2 tutta la faccia.
static func copre(classe: String, g: int) -> int:
	if g <= 0 or g == 1 and classe == "negromante":
		return 0
	return 2 if g == 4 or classe in ["lama", "mietitore"] and g >= 2 or classe == "ombra" and g == 3 else 1      # maschere e celate: del volto non resta niente


# ------------------------------------------------------------------ posate a terra e nell'inventario
static var _pose := {}

## L'armatura senza nessuno dentro, per gli oggetti: «body» il busto con gli spallacci, «head» l'elmo, «feet» gli stivali. Sono i capi veri della Lama a quel grado, ritagliati dalla
## posa a riposo, in piedi sull'origine. `tinta`: tre colori (piastre, orli, stoffa) che si mescolano a quelli di sempre. Torna [[mesh, materia], …].
static func posa(tipo: String, g: int, tinta: Array[Color]) -> Array:
	var chiave := "%s%d%s" % [tipo, g, tinta]
	if _pose.has(chiave):
		return _pose[chiave]
	var fuori := []
	_pose[chiave] = fuori
	var colori: Dictionary = Tenebra.colori("lama", Color(0.52, 0.05, 0.05)).duplicate()
	if tinta.size() > 0:
		var p := Color.from_hsv(tinta[0].h, tinta[0].s * 0.75, minf(tinta[0].v, 0.55))
		for k in ["piastre", "lamelle"]:
			colori[k] = (colori[k] as Color).lerp(p, 0.62)
	if tinta.size() > 1:
		colori["bordo"] = (colori.bordo as Color).lerp(tinta[1] * 0.75, 0.65)
	if tinta.size() > 2:
		colori["regno"] = tinta[2]
	var capo := ("lama_ae%d" if tipo == "head" else "lama_a%d") % g
	if not ha("base_uomo", capo):
		return fuori
	var chi := Personaggio.umano("base_uomo", {capo: colori})
	var riquadro := AABB()
	for mi: MeshInstance3D in chi.scheletro.find_children("capo_%s__*" % capo, "MeshInstance3D", true, false):
		var parte := String(mi.name).get_slice("__", 1)
		if tipo == "feet" and parte in ["stoffa", "stoffa2", "regno", "fascia"]:
			continue
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var resta := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			var m := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
			if tipo == "head" or tipo == "body" and m.y > 0.86 and absf(m.x) < 0.46 or tipo == "feet" and m.y < 0.56:
				resta.append_array([idx[i], idx[i + 1], idx[i + 2]])
				for k in 3:
					riquadro = AABB(v[idx[i + k]], Vector3.ZERO) if riquadro == AABB() else riquadro.expand(v[idx[i + k]])
		if resta.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = resta
		for k in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			a[k] = null
		var nuova := ArrayMesh.new()
		nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		fuori.append([nuova, mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)])
	chi.free()
	var c := riquadro.get_center()
	fuori.append([Vector3(-c.x, -riquadro.position.y, -c.z), riquadro.size])
	return fuori

class_name Guardaroba
extends RefCounted
## Il Guardaroba nella figura (note/guardaroba.md): dall'aspetto scelto (`info.gr`: la forma è in shared/guardaroba.js) a quello che si appende allo scheletro.
## Ogni pezzo può venire da un completo diverso: `taglio()` tiene, di un modello, solo i triangoli di quei pezzi (dati/zone_armature.json, fatta da
## tools/godot/zone_armature.py). Chi non mescola porta i modelli interi, come prima.

const CORPO := "spdbvgim"                     # i pezzi che stanno nei modelli dell'armatura (il copricapo è un modello a parte)
const SCURA := {"stoffa2": 0.72, "fascia": 0.78, "acciaio": 1.25, "lamelle": 0.80, "cuoio2": 0.75, "suola": 0.70}          # quanto si scosta dalla tinta la seconda parte di una materia


static func dati() -> Dictionary:
	return Dati.gioco.get("GUARDAROBA", {})


## L'aspetto scelto da chi ha queste informazioni; vuoto se non ha scelto niente.
static func di(info: Dictionary) -> Dictionary:
	return info.gr if info.get("gr") is Dictionary else {}


static var compagni: Array = []                # chi è nel gruppo di chi gioca (gioco._su_party)


## Un altro giocatore, come lo vuole vedere chi guarda: senza auree e bagliori se li ha spenti nelle impostazioni (`luci_altri`).
static func davanti(info: Dictionary) -> Dictionary:
	if Impostazioni.luci_altri == 0 or (Impostazioni.luci_altri == 1 and int(info.get("id", 0)) in compagni):
		return info
	var q := info.duplicate()
	q["gr"] = di(info).merged({"au": "-", "ba": "-", "bc": "-", "co": "-"}, true)
	return q


static func colore(k, altrimenti: Color) -> Color:
	var c: Dictionary = dati().get("colori", {}).get(String(k), {}) if k != null else {}
	return Dati.colore(c.c) if c.has("c") else altrimenti


## «lama3» → ["lama", 3]; vuoto se non è un completo.
static func completo(v: String) -> Array:
	return [v.left(-1), int(v.right(1))] if v.length() > 1 and v.right(1).is_valid_int() and Dati.CLASSES.has(v.left(-1)) else []


## I colori del completo di una classe, prima delle tinte.
static func colori(classe: String, regno: Color) -> Dictionary:
	if Tenebra.scuro():
		return Tenebra.colori(classe, regno)
	var look: Dictionary = Dati.CLASSES.get(classe, {}).get("look", {})
	return {"stoffa": Dati.colore(look.get("robe", 0x555555)), "stoffa2": Dati.colore(look.get("pants", 0x333333)), "fascia": Dati.colore(look.get("trim", 0x8a7a5a)), "regno": regno}


## Le tinte scelte, sopra i colori di quella classe.
static func tingi(colori: Dictionary, gr: Dictionary) -> Dictionary:
	var t: Dictionary = gr.get("t", {})
	var materie: Dictionary = dati().get("materie", {})
	for m in t:
		if not materie.has(m):
			continue
		var c := colore(t[m], Color(0.5, 0.5, 0.5))
		for parte: String in materie[m].parti:
			var q := float(SCURA.get(parte, 1.0))
			colori[parte] = Color(minf(c.r * q, 1.0), minf(c.g * q, 1.0), minf(c.b * q, 1.0))
		if m == "ge":
			colori["gemma"] = Color.from_hsv(c.h, c.s, maxf(c.v, 0.8))          # feritoie e pietre fanno luce: una tinta scura le spegnerebbe
	return colori


## Di che completo è ogni pezzo: { s: "ombra4", m: "-", … }.
static func pezzi(classe: String, grado: int, gr: Dictionary) -> Dictionary:
	var z: Dictionary = gr.get("z", {})
	var fuori := {}
	for l in CORPO:
		var v := String(z.get(l, ""))
		fuori[l] = v if v == "-" or not completo(v).is_empty() else "%s%d" % [classe, clampi(grado, 0, 4)]
	return fuori


## Quello che si indossa dal collo in giù: { capo: colori }, come Antiche.completo. Un capo di cui si porta solo qualche pezzo ha `zone`, le lettere di quelli che restano.
static func corpo(modello: String, classe: String, grado: int, regno: Color, gr: Dictionary) -> Dictionary:
	var suoi := pezzi(classe, grado, gr)
	var gruppi := {}
	for l in suoi:
		if suoi[l] != "-":
			gruppi[suoi[l]] = String(gruppi.get(suoi[l], "")) + l
	var petto := completo(String(suoi.p))
	var wear := {}
	# la veste di sotto è quella di chi dà il petto; poi un capo per ogni completo da cui viene qualcosa
	for v: String in [String(suoi.p)] + gruppi.keys():
		var q := completo(v)
		var capo := "%s_a%d" % q
		if wear.has(capo):
			continue
		var tinte := tingi(colori(q[0], regno), gr)
		if v == suoi.p:
			wear = Antiche.completo(modello, petto[0], petto[1], tinte)
			if petto[0] == "lama" and String(gruppi[v]).find("s") < 0:          # senza i suoi spallacci, dalle maniche spuntava la pelle: sotto resta la veste
				for k: String in wear:
					if k.ends_with("_base") and wear[k].has("senza"):
						wear[k]["senza"] = ["fascia", "cuoio"]
		if not Antiche.ha(modello, capo):
			continue
		var c: Dictionary = tinte.duplicate()
		if String(gruppi[v]).length() < CORPO.length():
			c["zone"] = gruppi[v]
		wear[capo] = c
	return wear


## Il copricapo: { id (di un pezzo unico, o ""), cls, g }. Grado zero: niente in testa.
static func elmo(info: Dictionary, gr: Dictionary) -> Dictionary:
	var v := String(gr.get("z", {}).get("e", ""))
	if v == "-":
		return {"id": "", "cls": "", "g": 0}
	var q := completo(v)
	if not q.is_empty():
		return {"id": "", "cls": q[0], "g": clampi(q[1], 1, 4)}
	var id := v if Dati.ITEMS.has(v) else String(info.h) if info.get("h") != null else ""
	var it: Dictionary = Dati.ITEMS.get(id, {})
	if it.get("unico", false):
		return {"id": id, "cls": String(info.get("cls", "lama")), "g": 4}
	return {"id": "", "cls": String(info.get("cls", "lama")), "g": clampi(int(it.get("tier", 1)), 1, 4) if id != "" else 0}


## Che arma si vede: il grado (1-4, o quello delle uniche) per chi ha in mano un'arma di tipo `wt`.
static func arma(wt: String, grado: int, gr: Dictionary) -> int:
	var v := String(gr.get("a", {}).get(wt, ""))
	if v == "":
		return grado
	return Unici.grado(Dati.ITEMS[v]) if Dati.ITEMS.has(v) else clampi(int(v.right(1)), 1, 4)


## Le maniche lunghe che coprono le braccia del corpo (la pelle sotto rientra, se no ai gomiti buca).
static func maniche(wear: Dictionary) -> bool:
	for c: String in ["negromante_base", "lama_a2", "lama_a3", "lama_a4"]:
		if wear.has(c) and (not wear[c] is Dictionary or not wear[c].has("zone") or "b" in String(wear[c].zone)):
			return true
	return false


## Un pezzo da solo, senza nessuno dentro, per i ritratti: `l` la lettera («e» il copricapo), nei colori della sua classe. Null se quel completo non ce l'ha.
static func sciolto(l: String, classe: String, g: int) -> Node3D:
	var capo := ("%s_ae%d" if l == "e" else "%s_a%d") % [classe, g]
	if not Antiche.ha("base_uomo", capo):
		return null
	var c := colori(classe, Color(0.50, 0.07, 0.06))
	if l != "e":
		c["zone"] = l
	var wear := {capo: c}
	if l == "p" and Antiche.ha("base_uomo", classe + "_base"):          # chi porta quel petto porta anche la sua veste
		wear[classe + "_base"] = colori(classe, Color(0.50, 0.07, 0.06))
	var chi := Personaggio.umano("base_uomo", wear)
	var n: Node3D = null
	for mi: MeshInstance3D in chi.scheletro.find_children("capo_%s_*" % classe, "MeshInstance3D", true, false):
		if not mi.visible or not (wear.has(String(mi.name).trim_prefix("capo_").get_slice("__", 0))):
			continue
		if n == null:
			n = Node3D.new()
		mi.owner = null
		mi.get_parent().remove_child(mi)
		mi.skeleton = NodePath()
		n.add_child(mi)
	chi.free()
	if n != null and l in ["s", "b"]:
		_accosta(n)
	return n


## Spalle e bracciali nella posa a braccia aperte stanno lontani: per il ritratto si avvicinano.
static func _accosta(n: Node3D) -> void:
	var dentro := [INF, INF]
	var meta := []
	for mi: MeshInstance3D in n.get_children():
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var lati := [PackedInt32Array(), PackedInt32Array()]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			var q := 0 if v[idx[i]].x < 0.0 else 1
			for k in 3:
				lati[q].append(idx[i + k])
				dentro[q] = minf(dentro[q], absf(v[idx[i + k]].x))
		for k in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			a[k] = null
		for q in 2:
			if (lati[q] as PackedInt32Array).is_empty():
				continue
			a[Mesh.ARRAY_INDEX] = lati[q]
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var nuovo := MeshInstance3D.new()
			nuovo.mesh = m
			nuovo.material_override = mi.material_override
			meta.append([nuovo, q])
		mi.queue_free()
	for x in meta:
		(x[0] as Node3D).position.x = (dentro[x[1]] - 0.05) * (1.0 if x[1] == 0 else -1.0)
		n.add_child(x[0])


# ------------------------------------------------------------------ il taglio dei modelli
static var _zone: Dictionary = {}              # corpo → { mesh: [quanti vertici, prova, "p850 s266 …"] }
static var _lettere: Dictionary = {}           # corpo/mesh → la lettera di ogni vertice (vuoto: la tabella è di un altro modello)
static var _tagli: Dictionary = {}             # corpo/mesh/pezzi → ArrayMesh, o null se non resta niente


static func _di(modello: String, nome: String, m: ArrayMesh) -> PackedByteArray:
	var k := modello + "/" + nome
	if _lettere.has(k):
		return _lettere[k]
	if _zone.is_empty():
		_zone = JSON.parse_string(FileAccess.get_file_as_string("res://dati/zone_armature.json"))
	var out := PackedByteArray()
	var v: Array = _zone.get(modello, {}).get(nome, [])
	if not v.is_empty():
		var punti: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var n := punti.size()
		var prova := 0
		var passo := maxi(1, n / 8)
		for i in range(0, n, passo):
			prova += roundi(punti[i].y * 1000.0) * (i / passo + 1)
		if n == int(v[0]) and absi(prova - int(v[1])) <= 40:
			for q in String(v[2]).split(" "):
				var lungo := out.size()
				out.resize(lungo + int(q.substr(1)))
				for i in range(lungo, out.size()):
					out[i] = q.unicode_at(0)
	if out.is_empty():
		push_warning("zone_armature.json non conosce %s: rifare con tools/godot/zone_armature.py" % k)
	_lettere[k] = out
	return out


## La stessa mesh coi soli pezzi `zone`, versioni lontane comprese; null se non ne resta niente. I vertici restano tutti: si sceglie fra i triangoli.
static func taglio(modello: String, nome: String, m: ArrayMesh, zone: String) -> ArrayMesh:
	var chiave := "%s/%s/%s" % [modello, nome, zone]
	if _tagli.has(chiave):
		return _tagli[chiave]
	var lettere := _di(modello, nome, m)
	if lettere.is_empty():
		return m
	var tieni := PackedByteArray()
	tieni.resize(256)
	for l in zone:
		tieni[l.unicode_at(0)] = 1
	var nuova: ArrayMesh = null
	var sup: Array = m.get("_surfaces")
	var s: Dictionary = sup[0]
	var corti := int(s.vertex_count) <= 65536
	var indici := _scegli(s.index_data, corti, lettere, tieni)
	if not indici.is_empty():
		s = s.duplicate()
		s.index_data = indici
		s.index_count = indici.size() / (2 if corti else 4)
		var lod := []
		for i in range(0, (s.get("lods", []) as Array).size(), 2):
			var q := _scegli(s.lods[i + 1], corti, lettere, tieni)
			if q.is_empty() or q.size() >= (indici.size() if lod.is_empty() else (lod[-1] as PackedByteArray).size()):
				continue
			lod.append_array([s.lods[i], q])
		s.lods = lod
		nuova = ArrayMesh.new()
		nuova.set("_surfaces", [s])
	_tagli[chiave] = nuova
	return nuova


static func _scegli(dati_i: PackedByteArray, corti: bool, lettere: PackedByteArray, tieni: PackedByteArray) -> PackedByteArray:
	var fuori := PackedByteArray()
	var largo := 2 if corti else 4
	var tre := largo * 3
	var da := -1
	for i in range(0, dati_i.size(), tre):
		var v := dati_i.decode_u16(i) if corti else dati_i.decode_u32(i)
		if tieni[lettere[v]]:
			if da < 0:
				da = i
		elif da >= 0:
			fuori.append_array(dati_i.slice(da, i))
			da = -1
	if da >= 0:
		fuori.append_array(dati_i.slice(da))
	return fuori

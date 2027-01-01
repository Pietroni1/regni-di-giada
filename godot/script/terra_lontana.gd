class_name TerraLontana
extends Node3D
## Una mappa lontana (shared/mappe.js) costruita da codice: terreno dipinto coi colori del tema, piante da natura.glb
## (MultiMesh, come mondo.gd), spiazzo d'arrivo con portale e lanterne; per l'arena pavimento a loto, parapetto,
## porte, nicchie, gradinate e pagode. Si crea quando il personaggio entra nella mappa e si libera quando esce (gioco.gd).

const CELLE_PER_PEZZO := 50

var id := ""
var def: Dictionary = {}
var origine := Vector3.ZERO
var _localizzati: Dictionary = {}

static var _forme: Dictionary = {}        # nome della mesh in natura.glb → Mesh (caricate una volta)


static func crea(id_mappa: String) -> TerraLontana:
	var t := TerraLontana.new()
	t.id = id_mappa
	t.def = Mappe.definizioni()[id_mappa]
	t.name = "Mappa_" + id_mappa
	t.origine = Vector3(float(t.def.cx), 0, float(t.def.cz))
	t._costruisci()
	return t


func _costruisci() -> void:
	_terreno()
	_piante()
	Rupi.semina(self, id, def, _materiali[id])
	if String(def.tipo) == "arena":
		_arena()
	else:
		_arrivo()
		_rovine()
		if def.has("radura"):
			RaduraCanne.crea(self)
		if def.has("citta"):
			Vestigia.crea(self)
		if String(def.terreno.get("forma", "")) == "lago":
			LagoSacro.crea(self)
	_localizza(self)
	# centinaia di pezzi (portali, gradinate, parapetto, pinnacoli) diventano poche mesh, una per materiale
	for nome in ["Arrivo", "Rovine", "Arena", "Citta", "Santuario"]:
		var n := get_node_or_null(nome)
		if n != null:
			Edifici.fondi(n, 0.0)


func _tema(chiave: String, predefinito := Color.WHITE) -> Color:
	var v = def.tema.get(chiave)
	return Color(String(v)) if v != null else predefinito


func _suolo(lx: float, lz: float) -> Vector3:
	var x := float(def.cx) + lx
	var z := float(def.cz) + lz
	return Vector3(x, Mappe.altezza(x, z), z)


# ------------------------------------------------------------------ terreno
## Stessa tecnica del mondo dei regni (terreno.gdshader): otto materiali dipinti presi dai due atlanti e due texture
## di pesi, calcolate qui una volta per mappa (1 px = 2 m) da pendenza, quota, rumore, sentieri e piante.
## Prima ogni punto dello schermo calcolava una decina di rumori (il vecchio terreno_mappa.gdshader, tolto).
const STRATI := {
	# 0 = materiale di fondo; poi pesi_a.rgba = 1-4, pesi_b.rgb = 5-7
	"selva": ["m0", "m1", "m2", "t2", "t4", "m3", "t0", "t7"],     # muschio, foglie di bambù, terra umida, sottobosco, sentiero, roccia muschiosa, radure, lastricato
	"distesa": ["m4", "m6", "m7", "t1", "t4", "m5", "m5", "t7"],   # sabbia rossa, argilla crepata, ghiaia, erba secca, pista, arenaria, ancora arenaria, lastricato
	"arena": ["t0", "t1", "t2", "t3", "t4", "t5", "t6", "t7"],     # come il mondo dei regni
	"lago": ["t3", "t0", "m0", "t2", "m7", "t5", "t4", "t7"],      # sabbia del fondo, erba delle isole, muschio a riva, sottobosco, ghiaia, roccia, terra, lastricato
	"vestigia": ["m7", "m6", "t1", "t4", "t3", "t5", "m5", "t7"],  # ghiaia, terra crepata, erba morta, terra battuta, cenere fine, roccia, pietra a strati, lastricato
}
static var _materiali: Dictionary = {}     # id → ShaderMaterial (i pesi si calcolano una volta sola)
static var pesi_di: Dictionary = {}        # id → [pesi_a, pesi_b, meta]: su che cosa si cammina (suoni_creature.gd)


func _terreno() -> void:
	if not _materiali.has(id):
		var t0 := Time.get_ticks_msec()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shader/terreno.gdshader")
		var meta := float(def.griglia.lato - 1) * float(def.griglia.passo) * 0.5
		var pesi := _pesi(meta)
		pesi_di[id] = [pesi[0], pesi[1], meta]
		mat.set_shader_parameter("pesi_a", ImageTexture.create_from_image(pesi[0]))
		mat.set_shader_parameter("pesi_b", ImageTexture.create_from_image(pesi[1]))
		mat.set_shader_parameter("meta", meta)
		mat.set_shader_parameter("centro", Vector2(float(def.cx), float(def.cz)))
		mat.set_shader_parameter("strati", Mondo.strati_da(STRATI.get(id, STRATI.arena)))
		mat.set_shader_parameter("strati_notte", Mondo.strati_da(STRATI.get(id, STRATI.arena), true))
		mat.set_shader_parameter("strati_antichi", Antico.terreno(STRATI.get(id, STRATI.arena)))
		mat.set_shader_parameter("rupe", Antico.rupe())
		mat.set_shader_parameter("rupe_strato", float({"selva": 1, "distesa": 2}.get(id, 0)))
		mat.set_shader_parameter("giranti", Mondo.senza_verso(STRATI.get(id, STRATI.arena)))
		mat.set_shader_parameter("variazione", Mondo._immagine("res://texture/variazione.png"))
		mat.set_shader_parameter("confine", float(def.raggio) + (30.0 if def.tipo == "arena" else 2.0))
		if def.tema.has("grigio"):
			mat.set_shader_parameter("grigio", float(def.tema.grigio))
			mat.set_shader_parameter("tinta", Color(String(def.tema.get("tinta", "#ffffff"))))
		if (def.get("terreno", {}) as Dictionary).has("acqua"):
			mat.set_shader_parameter("pelo", float(def.terreno.acqua))      # riva bagnata (Lago del Cielo Capovolto)
		_materiali[id] = mat
		print("Terreno di %s: pesi in %d ms" % [id, Time.get_ticks_msec() - t0])
	var mat: ShaderMaterial = _materiali[id]
	var g: Dictionary = def.griglia
	var arr := Mappe.griglia(id)
	if arr.is_empty():
		return
	var lato := int(g.lato)
	var passo := float(g.passo)
	var x0 := float(g.x0)
	var z0 := float(g.z0)
	var h := func(i: int, j: int) -> float: return arr[clampi(j, 0, lato - 1) * lato + clampi(i, 0, lato - 1)]
	var n := lato - 1
	var pezzi := int(ceil(float(n) / CELLE_PER_PEZZO))
	for pj in range(pezzi):
		for pi in range(pezzi):
			var i0 := pi * CELLE_PER_PEZZO
			var j0 := pj * CELLE_PER_PEZZO
			var ni := mini(CELLE_PER_PEZZO, n - i0)
			var nj := mini(CELLE_PER_PEZZO, n - j0)
			var vert := PackedVector3Array()
			var norm := PackedVector3Array()
			var ind := PackedInt32Array()
			for j in range(nj + 1):
				for i in range(ni + 1):
					var gi := i0 + i
					var gj := j0 + j
					vert.append(Vector3(x0 + gi * passo, h.call(gi, gj), z0 + gj * passo))
					var dx: float = h.call(gi + 1, gj) - h.call(gi - 1, gj)
					var dz: float = h.call(gi, gj + 1) - h.call(gi, gj - 1)
					norm.append(Vector3(-dx, 2.0 * passo, -dz).normalized())
			for j in range(nj):
				for i in range(ni):
					var a := j * (ni + 1) + i
					var b := a + 1
					var c := a + ni + 1
					var d := c + 1
					ind.append_array([a, b, c, b, d, c])
			var arrs := []
			arrs.resize(Mesh.ARRAY_MAX)
			arrs[Mesh.ARRAY_VERTEX] = vert
			arrs[Mesh.ARRAY_NORMAL] = norm
			arrs[Mesh.ARRAY_INDEX] = ind
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
			var mi := MeshInstance3D.new()
			mi.name = "Terreno_%d_%d" % [pi, pj]
			mi.mesh = mesh
			mi.material_override = mat
			add_child(mi)


## Pesi dei materiali: due immagini RGBA con un pixel ogni PASSO_PESI metri (gli stessi punti della griglia delle
## altezze), centrate sulla mappa. Le regole cambiano per mappa; dove due materiali si contendono un punto vince quello
## che viene dopo in «ordine» (rocce e lastricato sopra a tutto). I confini restano netti lo stesso: nello shader
## l'altezza dipinta di ogni materiale decide il bordo («incastro»).
const PASSO_PESI := 2.0

func _pesi(meta: float) -> Array:
	var arr := Mappe.griglia(id)
	var gl := int(def.griglia.lato)
	var lato := int(round(meta * 2.0 / PASSO_PESI))
	var n := lato * lato
	# rumori calcolati in blocco dal motore (molto più rapidi che punto per punto), frequenze in cicli per metro
	var r1 := _rumore(lato, 0.018 * PASSO_PESI, 11)    # chiazze larghe
	var r2 := _rumore(lato, 0.05 * PASSO_PESI, 23)     # chiazze medie
	var r3 := _rumore(lato, 0.03 * PASSO_PESI, 37)
	var r4 := _rumore(lato, 0.11 * PASSO_PESI, 41)     # bordi frastagliati
	# densità delle piante (lettiera sotto i bambù, erba secca attorno ai cespugli, terra sotto gli alberi)
	var veg: Dictionary = def.vegetazione
	var dens_a := PackedFloat32Array()
	var dens_b := PackedFloat32Array()
	dens_a.resize(n)
	dens_b.resize(n)
	match id:
		"selva":
			_spargi(dens_a, lato, meta, veg.get("bambu", []), 3.5)
			_spargi(dens_b, lato, meta, veg.get("pino", []) + veg.get("acero", []), 4.0)
		"lago":
			_spargi(dens_a, lato, meta, veg.get("ciliegio", []) + veg.get("acero", []) + veg.get("pino", []), 5.0)
			_spargi(dens_b, lato, meta, veg.get("roccia", []), 2.6)
		"vestigia":
			_spargi(dens_a, lato, meta, veg.get("cespuglio", []) + veg.get("pino", []), 4.5)
			_spargi(dens_b, lato, meta, veg.get("roccia", []), 2.6)
		"distesa":
			_spargi(dens_a, lato, meta, veg.get("cespuglio", []) + veg.get("acero", []) + veg.get("pino", []), 4.5)
			_spargi(dens_b, lato, meta, veg.get("roccia", []), 2.6)
		_:
			_spargi(dens_a, lato, meta, veg.get("ciliegio", []) + veg.get("pino", []), 5.0)
	# sentieri serpeggianti: dall'arrivo al centro e dal centro agli obelischi
	var tratti: Array = []
	var arrivo := Vector2(INF, INF)
	if def.has("arrivo"):
		arrivo = Vector2(float(def.arrivo.x), float(def.arrivo.z))
		tratti.append([arrivo, Vector2.ZERO])
		for o in def.get("obelischi", []):
			tratti.append([Vector2.ZERO, Vector2(float(o[1]), float(o[2]))])
	var dritto := float(def.get("dritto", 0.0))          # come `stradaMappa` in shared/mappe.js: vicino all'arrivo la strada va dritta, poi serpeggia
	var rp := float(def.get("sicuro", 0)) + 4.0
	var quota := float(def.tema.get("quotaRoccia", 30))
	var R := float(def.raggio)
	var arena := String(def.tipo) == "arena"
	var porte := int(def.get("porte", 0))
	var dn := float(def.get("distNicchia", 0))
	var dirs: Array[Vector2] = []
	for p in range(porte):
		dirs.append(Vector2(sin(Mappe.angolo_porta(p)), cos(Mappe.angolo_porta(p))))
	# dal basso verso l'alto (indici di w = strato - 1): nella Selva le radure stanno sotto a tutto
	var ordine := PackedInt32Array([5, 2, 1, 0, 3, 4, 6] if id == "selva" else [0, 1, 2, 3, 4, 5, 6])
	var w := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
	var rad: Dictionary = def.get("radura", {})
	var rad_c := Vector2(float(rad.get("x", 0)), float(rad.get("z", 0)))
	var rad_p := float(rad.get("piano", -100.0))
	var pa := PackedByteArray()
	var pb := PackedByteArray()
	pa.resize(n * 4)
	pb.resize(n * 4)
	for j in range(lato):
		var gj := mini(j, gl - 1)
		for i in range(lato):
			var k := j * lato + i
			var gi := mini(i, gl - 1)
			var gk := gj * gl + gi
			var l := Vector2((i + 0.5) * PASSO_PESI - meta, (j + 0.5) * PASSO_PESI - meta)
			var h := arr[gk]
			var dx := arr[gk + 1] - arr[gk - 1] if gi > 0 and gi < gl - 1 else 0.0
			var dz := arr[gk + gl] - arr[gk - gl] if gj > 0 and gj < gl - 1 else 0.0
			var pend := sqrt(dx * dx + dz * dz) / (2.0 * PASSO_PESI)
			var n1 := r1[k]
			var n2 := r2[k]
			var n3 := r3[k]
			var n4 := r4[k]
			for c in range(7):
				w[c] = 0.0
			var roccia := clampf(smoothstep(0.42, 0.7, pend + (n2 - 0.5) * 0.25) + smoothstep(quota, quota + 8.0, h), 0.0, 1.0)
			var sentiero := 0.0
			if not tratti.is_empty():
				var onde := smoothstep(dritto - 6.0, dritto + 30.0, absf(l.y - arrivo.y)) if dritto > 0.0 else 1.0
				var q := l + Vector2(sin(l.y * 0.045) * 6.0, cos(l.x * 0.04) * 4.0) * onde
				for t in tratti:
					sentiero = maxf(sentiero, 1.0 - smoothstep(1.2 + n4 * 0.8, 2.8 + n4 * 1.6, _dist_tratto(q, t[0], t[1])))
			var piazza := 0.0
			if not arena:
				piazza = 1.0 - smoothstep(rp - 3.0 + n4 * 2.0, rp + 1.0 + n4 * 2.0, l.distance_to(arrivo))
			if id == "selva":
				w[5] = smoothstep(0.64, 0.8, n1) * smoothstep(R * 0.3, R * 0.5, l.length()) * 0.75          # radure
				w[2] = smoothstep(0.5, 0.68, n3) * 0.75 + smoothstep(0.1, 0.6, dens_b[k]) * 0.6                # sottobosco
				w[1] = smoothstep(0.6, 0.72, n2) * (1.0 - smoothstep(0.08, 0.3, pend)) * 0.9                # terra umida
				w[0] = maxf(smoothstep(0.08, 0.55, dens_a[k] + (n4 - 0.5) * 0.3), smoothstep(0.62, 0.78, n3) * 0.6)   # foglie di bambù
				w[3] = sentiero * 0.95
				w[4] = roccia
				var dr := l.distance_to(rad_c)
				var dentro := 1.0 - smoothstep(rad_p - 1.0 + n4 * 3.0, rad_p + 4.5 + n4 * 3.0, dr)
				if dentro > 0.0:
					# la radura della Madre (radura_canne.gd): foglie morte al piede delle canne, terra pestata dove lei gira, terra umida e nuda nel giaciglio
					w[5] *= 1.0 - dentro
					w[2] *= 1.0 - dentro
					w[4] *= 1.0 - dentro
					w[1] = lerpf(w[1], 0.95 * (1.0 - smoothstep(4.0, 9.0, dr + (n4 - 0.5) * 5.0)), dentro)
					w[0] = lerpf(w[0], maxf(smoothstep(11.0, 16.5, dr + (n4 - 0.5) * 8.0), smoothstep(0.58, 0.74, n4 * 0.6 + n2 * 0.4) * 0.8 * smoothstep(4.0, 8.0, dr)), dentro)
					w[3] = maxf(w[3] * smoothstep(5.0, 9.0, dr), smoothstep(5.0, 9.0, dr + (n2 - 0.5) * 4.0) * (1.0 - smoothstep(9.5, 14.5, dr + (n4 - 0.5) * 7.0)) * 0.85 * dentro)
			elif id == "lago":
				# sotto il pelo dell'acqua sabbia e ghiaia; sulle isole erba, muschio a riva; pietra su spiazzi e passerelle
				var TT: Dictionary = def.terreno
				var su := h - float(TT.acqua)
				var asciutto := smoothstep(-0.05, 0.25, su)
				var lastre := 0.0
				for sp in TT.spiazzi:
					lastre = maxf(lastre, 1.0 - smoothstep(float(sp[2]) - 1.0 + n4, float(sp[2]) + 2.5 + n4, l.distance_to(Vector2(float(sp[0]), float(sp[1])))))
				for ps in TT.passerelle:
					lastre = maxf(lastre, 1.0 - smoothstep(2.0 + n4 * 0.4, 3.0 + n4 * 0.6, _dist_tratto(l, Vector2(float(ps[0]), float(ps[1])), Vector2(float(ps[2]), float(ps[3])))))
				# sull'isola del santuario nessuno spazza: il muschio e le foglie si riprendono le selci a chiazze, di più verso il cordolo. Restano la via fino all'altare e il giro dell'albero, dove si passa
				var umido := 0.0
				if l.length() < 31.0:
					var orlo := l.length() / 26.0
					var passa := maxf((1.0 - smoothstep(2.6, 4.6, absf(l.x))) * (1.0 - smoothstep(2.0, 6.0, l.y)), 1.0 - smoothstep(5.0, 8.5, l.distance_to(Vector2(0.0, 9.0))))
					var quanto := (n4 * 0.65 + n2 * 0.35) + 0.26 * (orlo - 0.55) - 0.30 * passa
					umido = smoothstep(0.50, 0.60, quanto)
					lastre *= 1.0 - smoothstep(0.55, 0.70, quanto) * 0.97
				w[0] = asciutto * (1.0 - lastre)                                                             # erba delle isole
				w[1] = asciutto * maxf((1.0 - smoothstep(0.2, 0.7, su)) * 0.9 + smoothstep(0.6, 0.75, n2) * 0.5, umido * 0.9)   # muschio a riva
				w[2] = asciutto * smoothstep(0.15, 0.6, dens_a[k] + (n4 - 0.5) * 0.3) * 0.8                 # sotto gli alberi
				w[3] = (1.0 - asciutto) * smoothstep(0.5, 0.7, n1) * 0.8                                     # ghiaia sul fondo
				w[4] = maxf(roccia, smoothstep(0.2, 0.7, dens_b[k]) * 0.85)
				w[6] = lastre
			elif id == "vestigia":
				# la città: lastricato sulla via regia, sulla terrazza del tempio e attorno alle case; cenere negli avvallamenti
				var C: Dictionary = def.citta
				var tc := Vector2(float(C.tempio.x), float(C.tempio.z))
				var dt := l.distance_to(tc)
				var lastre := 1.0 - smoothstep(float(C.tempio.r) + 14.0 + n4 * 3.0, float(C.tempio.r) + 20.0 + n4 * 3.0, dt)
				var via: Dictionary = C.via
				if l.y > float(via.z0) - 14.0 and l.y < float(via.z1) + 12.0:
					lastre = maxf(lastre, 1.0 - smoothstep(float(via.larga) * 0.5 + 1.5 + n4 * 2.0, float(via.larga) * 0.5 + 4.5 + n4 * 2.5, absf(l.x)))
				for cs in C["case"]:
					var dc := l.distance_to(Vector2(float(cs[0]), float(cs[1])))
					lastre = maxf(lastre, (1.0 - smoothstep(float(cs[3]) * 0.55 + n4 * 2.0, float(cs[3]) * 0.95 + n4 * 2.0, dc)) * 0.9)
				# le lastre sono rotte: a chiazze torna fuori la terra
				lastre *= 1.0 - smoothstep(0.62, 0.78, n2) * 0.75
				w[0] = smoothstep(0.52, 0.68, n1) * (1.0 - smoothstep(0.05, 0.18, pend)) * 0.9              # terra crepata nei piani
				w[1] = smoothstep(0.1, 0.6, dens_a[k] + (n4 - 0.5) * 0.4) * 0.8                             # erba morta
				w[2] = sentiero * 0.9
				w[3] = smoothstep(0.56, 0.74, n3) * 0.85                                                     # cenere fine a cumuli
				w[4] = maxf(roccia, smoothstep(0.2, 0.7, dens_b[k]) * 0.85)
				w[5] = smoothstep(0.66, 0.8, n2) * smoothstep(R * 0.45, R * 0.8, l.length()) * 0.7           # pietra a strati verso i bordi
				w[6] = lastre
			elif id == "distesa":
				w[0] = smoothstep(0.55, 0.7, n1) * (1.0 - smoothstep(0.05, 0.16, pend))                      # argilla crepata nei piani
				w[1] = smoothstep(0.58, 0.72, n2) * 0.85                                                     # ghiaia
				w[2] = smoothstep(0.1, 0.6, dens_a[k] + (n4 - 0.5) * 0.4) * 0.8                             # erba secca
				w[3] = sentiero * 0.9
				w[4] = maxf(roccia, smoothstep(0.62, 0.74, n3) * smoothstep(R * 0.4, R * 0.7, l.length()) * 0.7)   # arenaria
				w[5] = maxf(smoothstep(0.6, 0.95, pend), smoothstep(0.2, 0.7, dens_b[k]) * 0.85)             # roccia viva
			else:
				var rl := l.length()
				var viale := 0.0
				for d in dirs:
					if l.dot(d) > dn:
						viale = maxf(viale, 1.0 - smoothstep(2.2 + n4, 3.6 + n4 * 1.5, absf(l.dot(Vector2(d.y, -d.x)))))
				var anello := 1.0 - smoothstep(2.0 + n4, 3.6 + n4 * 1.5, absf(rl - 84.0))
				w[0] = maxf(smoothstep(0.50, 0.66, n1) * 0.85, 0.62 * (1.0 - smoothstep(90.0, 106.0, rl)))    # erba secca: vicino ai petali dappertutto, sennò restano chiazze verde vivo in mezzo alla sabbia
				w[1] = maxf(smoothstep(0.15, 0.6, dens_a[k] + (n4 - 0.5) * 0.3), smoothstep(0.52, 0.66, n2) * smoothstep(82.0, 96.0, rl)) * 0.85   # sotto gli alberi, e a chiazze (non a ridosso dei petali)
				w[3] = maxf(maxf(viale, anello), (1.0 - smoothstep(72.0 + n4 * 3.0, 81.0 + n4 * 6.0, rl)) * smoothstep(0.12, 0.46, n4 + n3 * 0.4)) * 0.95   # viali, anello, il piede dei petali
				w[4] = maxf(roccia, smoothstep(0.63, 0.74, n3) * smoothstep(86.0, 96.0, rl) * 0.85)          # la pietra che affiora, non a ridosso del campo
				w[6] = (1.0 - smoothstep(70.6 + n4 * 1.5, 72.4 + n4 * 2.0, rl)) * lerpf(0.25, 0.80, smoothstep(0.38, 0.56, n4 * 0.5 + n2 * 0.5))   # ai lati delle nicchie, acciottolato mezzo coperto
			if piazza > 0.0 and dritto > 0.0:
				# le lastre dello spiazzo sono vecchie: verso l'orlo il muschio (o la sabbia) se le riprende a chiazze
				var orlo := l.distance_to(arrivo) / rp
				piazza *= 1.0 - smoothstep(0.66 - 0.36 * orlo, 0.76 - 0.36 * orlo, n4 * 0.75 + n2 * 0.25) * 0.96
			w[6] = maxf(w[6], piazza)
			# priorità: ogni strato copre quelli che vengono prima di lui in «ordine»
			for a in range(5, -1, -1):
				var basso := ordine[a]
				for b in range(a + 1, 7):
					w[basso] *= 1.0 - w[ordine[b]]
			for c in range(4):
				pa[k * 4 + c] = int(clampf(w[c], 0.0, 1.0) * 255.0)
			for c in range(3):
				pb[k * 4 + c] = int(clampf(w[4 + c], 0.0, 1.0) * 255.0)
			pb[k * 4 + 3] = 255
	return [Image.create_from_data(lato, lato, false, Image.FORMAT_RGBA8, pa), Image.create_from_data(lato, lato, false, Image.FORMAT_RGBA8, pb)]


## Rumore 0..1 a lato x lato pixel, calcolato dal motore in un colpo solo (freq in cicli per pixel).
func _rumore(lato: int, freq: float, seme: int) -> PackedFloat32Array:
	var rumore := FastNoiseLite.new()
	rumore.seed = seme + hash(id) % 1000
	rumore.frequency = freq
	rumore.fractal_octaves = 3
	var dati := rumore.get_image(lato, lato, false, false, true).get_data()     # L8, già normalizzato 0..255
	var out := PackedFloat32Array()
	out.resize(lato * lato)
	for k in range(lato * lato):
		out[k] = dati[k] / 255.0
	return out


## Somma di «macchie» morbide attorno a ogni pianta (coordinate del mondo → pixel dei pesi).
func _spargi(dens: PackedFloat32Array, lato: int, meta: float, piante: Array, raggio: float) -> void:
	var rpx := raggio / PASSO_PESI
	var r := int(ceil(rpx))
	for e in piante:
		var px := (float(e[0]) - float(def.cx) + meta) / PASSO_PESI
		var pz := (float(e[2]) - float(def.cz) + meta) / PASSO_PESI
		for dj in range(-r, r + 1):
			var j := int(round(pz)) + dj
			if j < 0 or j >= lato:
				continue
			for di in range(-r, r + 1):
				var i := int(round(px)) + di
				if i < 0 or i >= lato:
					continue
				var d := Vector2(i + 0.5 - px, j + 0.5 - pz).length() / rpx
				if d < 1.0:
					dens[j * lato + i] += (1.0 - d * d) * 0.45


static func _dist_tratto(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-4), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# ------------------------------------------------------------------ piante (natura.glb)
static func _carica_forme() -> void:
	if not _forme.is_empty():
		return
	var scena: PackedScene = load("res://modelli/natura.glb")
	if scena == null:
		push_warning("natura.glb non importato: apri il progetto nell'editor una volta.")
		return
	var radice := scena.instantiate()
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		_forme[String(n.name)] = (n as MeshInstance3D).mesh
	radice.free()
	_forme["bambu_tronco"] = Mondo.snella(_forme["bambu_tronco"], 2)          # nella Selva sono quattromila: 448 triangoli invece di 1372, e cambia di cinque millimetri
	for specie in ["bambu", "pino", "acero", "ciliegio"]:
		_forme[specie + "_chioma"] = Mondo.rada(_forme[specie + "_chioma"])


const VISTA := {"bambu": 170.0, "cespuglio": 110.0, "pino": 230.0, "acero": 200.0, "ciliegio": 220.0}


func _piante() -> void:
	_carica_forme()
	if _forme.is_empty():
		return
	var chioma := ShaderMaterial.new()
	chioma.shader = preload("res://shader/chioma.gdshader")
	# di notte le chiome virano verso la tinta della mappa e tengono un filo di luce (Tenebra.LUCI_MAPPE)
	var di_notte: Array = Tenebra.LUCI_MAPPE.get(id, {}).get("chioma", [])
	if di_notte.size() == 3:
		chioma.set_shader_parameter("tinta_notte", di_notte[0])
		chioma.set_shader_parameter("forza_notte", float(di_notte[1]))
		chioma.set_shader_parameter("luce_notte", float(di_notte[2]))
	chioma.set_shader_parameter("cenere", float(def.tema.get("grigio", 0.0)))
	var verdi := chioma
	var altri: Array = Tenebra.LUCI_MAPPE.get(id, {}).get("verdi", [])
	if altri.size() == 3:
		verdi = chioma.duplicate()
		verdi.set_shader_parameter("tinta_notte", altri[0])
		verdi.set_shader_parameter("forza_notte", float(altri[1]))
		verdi.set_shader_parameter("luce_notte", float(altri[2]))
	var corteccia := ShaderMaterial.new()
	corteccia.shader = preload("res://shader/corteccia.gdshader")
	var roccia := Rupi.materia(id, _materiali[id], Rupi.MASSI)
	var tinte_tema: Dictionary = def.tema.get("tinte", {})
	var liste: Dictionary = def.vegetazione
	for specie in liste:
		var arr: Array = liste[specie]
		if arr.is_empty():
			continue
		if specie == "roccia":
			for v in range(3):
				var parte := []
				for i in range(arr.size()):
					if i % 3 == v:
						parte.append(arr[i])
				Mondo.semina(self, Rupi.forma("masso_%d" % (v + 1)), roccia, parte, 1.2, 0.15, [], true, 200.0)
			continue
		var tinte: Array = []
		var nostre: Array = Antico.PIANTE.get(id, {}).get(specie, []) if Antico.acceso() else []
		for c in (nostre if nostre else tinte_tema.get(specie, ["#ffffff"])):
			tinte.append(c if c is Color else Color(String(c)))
		# a zolle con distanza di vista (come il mondo dei regni): i bambù della Selva sono migliaia
		var vista: float = VISTA.get(specie, 220.0)
		# i fusti dei bambù (1400 triangoli l'uno, migliaia nella Selva) non fanno ombra e si vedono fino a 120 m:
		# più in là, nella nebbia, bastano le chiome
		var bambu: bool = specie == "bambu"
		Mondo.semina(self, _forme.get(specie + "_tronco"), corteccia, arr, 1.0, 0.0, [], specie != "cespuglio" and not bambu, 120.0 if bambu else minf(vista, 170.0))
		Mondo.semina(self, _forme.get(specie + "_chioma"), verdi if specie in ["pino", "cespuglio"] else chioma, arr, 1.0, 0.0, tinte, true, vista)
	# i pini in piedi sulle rupi che chiudono la vista (rupi.gd): si vedono da tutta la mappa
	var pini: Array = def.rupi.pini if def.get("rupi") != null else []
	var tinte_pini: Array = []
	for c in tinte_tema.get("pino", ["#ffffff"]):
		tinte_pini.append(Color(String(c)))
	Mondo.semina(self, _forme.get("pino_tronco"), corteccia, pini, 1.0, 0.0, [], false, 260.0)
	Mondo.semina(self, _forme.get("pino_chioma"), verdi, pini, 1.0, 0.0, tinte_pini, false, 420.0)
	# funghi, fiori e cristalli che si accendono di notte, nei colori della mappa
	Tenebra.luci_mappa(self, id, liste, Vector2(float(def.cx), float(def.cz)))


# ------------------------------------------------------------------ arrivo delle mappe da esperienza
func _arrivo() -> void:
	var tetto := _tema("tetto", Color(0.3, 0.15, 0.1))
	var accento := _tema("accento", Color(0.7, 0.2, 0.15))
	var ax := float(def.arrivo.x)
	var az := float(def.arrivo.z)
	var radice := Node3D.new()
	radice.name = "Arrivo"
	radice.position = _suolo(ax, az)
	add_child(radice)
	if id == "vestigia":
		Vestigia.arrivo(radice)
		return
	if Arrivi.fatti(id):
		Arrivi.crea(self, radice)
		return
	# portale verso l'interno della mappa (+z locale), santuario alle spalle, lanterne attorno allo spiazzo
	var portale := Edifici.porta(6.0, tetto, accento)
	portale.position = Vector3(0, 0, 10.5)
	radice.add_child(portale)
	var santuario := Edifici.casa(5.0, 4.0, tetto, 2.4, 2.0)
	santuario.position = Vector3(-7.5, 0, -7.0)
	santuario.rotation.y = PI / 5.0
	radice.add_child(santuario)
	for k in range(6):
		var a := TAU * (k + 0.5) / 6.0
		var lan := Edifici.lanterna(k % 3 == 0)
		lan.position = Vector3(sin(a) * 12.5, 0, cos(a) * 12.5)
		radice.add_child(lan)
	# stendardi della mappa
	for sx in [-1.0, 1.0]:
		Edifici.gonfalone(Vector3(sx * 5.5, 0, 12.5), 6.2, accento, radice, 1.1, 3.8, 0.08, 1.0, sx)


# ------------------------------------------------------------------ rovine e paesaggio (solo decorazione)
func _rovine() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var R := float(def.raggio)
	var dune := float(def.tema.get("dune", 0)) > 0.0
	var rovine := Node3D.new()
	rovine.name = "Rovine"
	rovine.position = origine
	add_child(rovine)
	if def.has("reliquie"):                    # posti fissi, coi loro ostacoli (shared/mappe.js)
		Arrivi.reliquie(self, rovine)
		return
	# portali in rovina dentro la mappa (lontani dall'arrivo e dagli obelischi)
	var fatti := 0
	var tentativi := 0
	while fatti < (3 if not dune else 2) and tentativi < 60:
		tentativi += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(30.0, R - 25.0)
		var lx := sin(a) * d
		var lz := cos(a) * d
		if Vector2(lx - float(def.arrivo.x), lz - float(def.arrivo.z)).length() < 45.0 or _vicino_obelisco(lx, lz, 14.0):
			continue
		var p := Node3D.new()
		Vestigia.portale(p, false)
		p.position = _suolo(lx, lz) - origine - Vector3(0, 0.3, 0)
		p.rotation = Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.06, 0.06))
		rovine.add_child(p)
		fatti += 1


func _vicino_obelisco(lx: float, lz: float, r: float) -> bool:
	for o in def.get("obelischi", []):
		if Vector2(lx - float(o[1]), lz - float(o[2])).length() < r:
			return true
	return false


# ------------------------------------------------------------------ arena
func _arena() -> void:
	var base := Mappe.altezza(float(def.cx), float(def.cz))
	var radice := Node3D.new()
	radice.name = "Arena"
	radice.position = Vector3(float(def.cx), base, float(def.cz))
	add_child(radice)
	var suolo := func(lx: float, lz: float) -> float: return _suolo(lx, lz).y - base
	ArenaLoto.costruisci(radice, def, radice.position, _tema("tetto", Color(0.3, 0.1, 0.08)), suolo)
	# le torri agli angoli e gli stendardi, coi mattoni dei villaggi: in un nodo loro, che fusi con gli altri pezzi perderebbero lo strato delle materie (sta nella seconda UV)
	var torri := Node3D.new()
	torri.name = "Torri"
	torri.position = radice.position
	add_child(torri)
	var spezzati: Array = []
	for e in def.get("petali", []):
		if String(e[0]) == "petalo_rotto":
			spezzati.append(rad_to_deg(atan2(float(e[1]) - float(def.cx), float(e[3]) - float(def.cz))))
	preload("res://script/torri_arena.gd").costruisci(torri, spezzati, suolo)


# ------------------------------------------------------------------ rumore preciso lontano dall'origine
## Gli shader di pietra, intonaco e roccia calcolano il rumore dalla posizione nel mondo: a x = 6000-8000 i numeri sono
## troppo grandi per la precisione della scheda. Qui i loro materiali (condivisi con i villaggi) si sostituiscono con
## copie che sottraggono il centro della mappa (parametro `origine`).
func _localizza(n: Node) -> void:
	if n is GeometryInstance3D:
		var gi := n as GeometryInstance3D
		var m := gi.material_override
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			var percorso := (m as ShaderMaterial).shader.resource_path
			if percorso.ends_with("pietra.gdshader") or percorso.ends_with("intonaco.gdshader") or percorso.ends_with("roccia.gdshader"):
				if not _localizzati.has(m):
					var copia := (m as ShaderMaterial).duplicate() as ShaderMaterial
					copia.set_shader_parameter("origine", origine)
					_localizzati[m] = copia
				gi.material_override = _localizzati[m]
	for c in n.get_children():
		_localizza(c)

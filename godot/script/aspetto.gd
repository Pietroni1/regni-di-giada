class_name Aspetto
extends RefCounted
## L'aspetto scelto da chi gioca (`asp`, tabelle in shared/aspetto.js → Dati.gioco.ASPETTO): capigliatura e tinta,
## carnagione, occhi, barba, segni del volto, trucco e lineamenti. `applica` veste una figura già costruita e si può
## richiamare quante volte si vuole sulla stessa (la schermata di creazione cambia tutto dal vivo).
## Chi non ne ha uno (PNG, mostri, personaggi creati prima) resta col volto del modello e i capelli della sua classe.

## nome della capigliatura in `testa` (shared/aspetto.js) → capo del modello («capo_<nome>__…»)
const CAPI := {"short": "capelli_corti", "topknot": "capelli_crocchia", "long": "capelli_lunghi", "hood": "capelli_rasati", "bald": "",
		"chioma": "capelli_chioma", "coda": "capelli_coda", "nodo": "capelli_nodo", "treccia": "capelli_treccia"}
const BARBE := ["", "", "baffi", "pizzetto", "barba", "eremita"]                # stesso ordine di BARBE in shared/aspetto.js
## misure del viso nella texture della pelle: metà del viso (u), distanza degli occhi (u), quota degli occhi (v)
const VISO := {"base_uomo": [0.186, 0.049, 0.179], "base_donna": [0.183, 0.054, 0.178]}
const SETA := Color(0.42, 0.05, 0.05)

static var _shader := {}
static var _pelli := {}                 # pelle e occhi del modello senza scelte: un materiale per corpo, condiviso


static func tabelle() -> Dictionary:
	return Dati.gioco.get("ASPETTO", {})


## Le capigliature che stanno su quel corpo.
static func capelli_per(donna: bool) -> Array:
	return (tabelle().get("capelli", []) as Array).filter(func(c: Dictionary) -> bool: return String(c.sessi).contains("f" if donna else "m"))


## L'aspetto di partenza di una classe (una copia da modificare).
static func di_classe(classe: String, donna: bool) -> Dictionary:
	var a: Dictionary = tabelle().get("classe", {}).get(classe, {}).get("f" if donna else "m", {})
	return a.duplicate(true)


## Un aspetto a caso, ma con criterio: un volto già pronto appena mosso, tinte naturali quasi sempre, segni di rado.
static func a_caso(donna: bool, dado: RandomNumberGenerator, sobrio := false) -> Dictionary:
	var t := tabelle()
	if t.is_empty():
		return {}
	var cap := capelli_per(donna)
	var volti: Array = t.volti["f" if donna else "m"]
	var vis: Array = (volti[dado.randi_range(0, volti.size() - 1)].vis as Array).duplicate()
	for i in range(vis.size()):
		vis[i] = clampi(int(vis[i]) + dado.randi_range(-2, 2), -10, 10)
	var naturale := dado.randf() < (0.97 if sobrio else 0.7)
	var segnato := dado.randf() < (0.06 if sobrio else 0.35)
	return {"cap": cap[dado.randi_range(0, cap.size() - 1)].id, "tin": dado.randi_range(0, 8 if naturale else (t.tinte as Array).size() - 1),
			"pel": dado.randi_range(0, (t.pelli as Array).size() - 1), "occ": dado.randi_range(0, 5 if sobrio else (t.occhi as Array).size() - 1),
			"bar": 0 if donna or dado.randf() < 0.4 else dado.randi_range(1, (t.barbe as Array).size() - 1),
			"seg": dado.randi_range(1, (t.segni as Array).size() - 1) if segnato else 0, "sti": dado.randi_range(0, (t.tinteSegni as Array).size() - 1),
			"tru": dado.randi_range(1, (t.trucchi as Array).size() - 1) if donna and dado.randf() < (0.4 if sobrio else 0.7) else 0, "vis": vis}


static func _voce(lista: String, i) -> Dictionary:
	var l: Array = tabelle().get(lista, [])
	var v = l[clampi(int(i), 0, l.size() - 1)] if not l.is_empty() else {}
	return v if v is Dictionary else {}


## Lo stile che capisce Personaggio.metti_testa («coda», «short»…) e la tinta dei capelli.
static func stile(asp: Dictionary) -> String:
	for c in tabelle().get("capelli", []):
		if c.id == asp.get("cap", ""):
			return String(c.testa)
	return "short"


static func carnagione(asp: Variant) -> Color:
	return Dati.colore(_voce("PELLI", (asp as Dictionary).get("pel", 2) if asp is Dictionary else 2).get("c", 0xd8a17a))


static func tinta(asp: Dictionary) -> Color:
	return Dati.colore(_voce("tinte", asp.get("tin", 0)).get("c", 0x17130f))


static func _mat(nome: String) -> ShaderMaterial:
	if not _shader.has(nome):
		_shader[nome] = load("res://shader/%s.gdshader" % nome)
	var m := ShaderMaterial.new()
	m.shader = _shader[nome]
	return m


## Materiale di pelle del corpo: le texture sono quelle del modello.
static func _pelle(modello: String, orig: BaseMaterial3D) -> ShaderMaterial:
	var m := _mat("incarnato")
	if orig != null:
		m.set_shader_parameter("dipinto", orig.albedo_texture)
		m.set_shader_parameter("rilievo_t", orig.normal_texture)
		m.set_shader_parameter("ruvido_t", orig.roughness_texture)
	var v: Array = VISO.get(modello, VISO.base_uomo)
	m.set_shader_parameter("asse", v[0])
	m.set_shader_parameter("occhi_u", v[1])
	m.set_shader_parameter("occhi_v", v[2])
	return m


static func _occhi(orig: BaseMaterial3D) -> ShaderMaterial:
	var m := _mat("sguardo")
	if orig != null:
		m.set_shader_parameter("dipinto", orig.albedo_texture)
	return m


## Pelle e occhi di partenza (li mette Personaggio.umano ai corpi dipinti): condivisi da tutte le figure con lo stesso
## corpo e lo stesso colore di veste (la biancheria dipinta sul corpo prende quello: si intravede dai giromanica).
static func base(modello: String, mi: MeshInstance3D, veste: Color) -> void:
	var nome := String(mi.name)
	if nome != "personaggio" and nome != "occhi":
		return
	var k := modello + nome + (veste.to_html() if nome == "personaggio" else "")
	if not _pelli.has(k):
		var orig := mi.mesh.surface_get_material(0) as BaseMaterial3D
		_pelli[k] = _pelle(modello, orig) if nome == "personaggio" else _occhi(orig)
		if nome == "personaggio":
			_pelli[k].set_shader_parameter("sottoveste", veste)
	mi.material_override = _pelli[k]


## I capelli lunghi passano SOPRA mantello, collare e corazza (ciocche.gdshader).
static func scosta(m: ShaderMaterial, p: Personaggio, capigliatura: String) -> void:
	m.set_shader_parameter("scarti", scarti(p, capigliatura))
	m.set_shader_parameter("passo", Dati.schiena.get(p.modello, {}).get("passo", 0.0587))


## Di quanti metri spostarli indietro, a 16 quote dalla nuca in giù. Le misure le fa Blender (dati/schiena.json,
## `misura_schiene` in completi.py): quanto sporge dietro ogni capo e dove comincia la ciocca più interna, in cinque punti
## attorno alla spina.
static func scarti(p: Personaggio, capigliatura: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(16)
	var tutte: Dictionary = Dati.schiena.get(p.modello, {}).get("capi", {})
	if not tutte.has(capigliatura):
		return out
	var capi := {}
	for n in p.scheletro.get_children():
		var mi := n as MeshInstance3D
		if mi != null and mi.visible and not mi.is_queued_for_deletion():
			var capo := String(mi.name).trim_prefix("capo_").get_slice("__", 0)
			if tutte.has(capo) and not capo.begins_with("capelli_"):
				capi[capo] = tutte[capo]
	for q in range(16):
		var ciocche: Array = tutte[capigliatura][q]
		var c_e := false
		for i in range(5):
			if ciocche[i] <= 0.0:
				continue
			c_e = true
			for capo in capi:
				# conta anche la quota sopra e quella sotto: l'orlo del mantello può cadere fra due misure
				for v in range(maxi(0, q - 1), mini(15, q + 1) + 1):
					if capi[capo][v][i] > 0.0:
						out[q] = maxf(out[q], capi[capo][v][i] + 0.015 - ciocche[i])
		if not c_e and q > 0:
			out[q] = out[q - 1]          # il raggio è passato fra due ciocche
	# niente gradini: si scosta già sopra il colletto e segue le quote vicine
	for q in range(14, -1, -1):
		out[q] = maxf(out[q], out[q + 1] - 0.07)
	for q in range(1, 15):
		out[q] = clampf(maxf(out[q], (out[q - 1] + out[q + 1]) * 0.5), 0.0, 0.28)
	return out


## Il materiale dei capelli del pacchetto (e di barba e sopracciglia) in una tinta.
static func pelo(mi: MeshInstance3D, colore: Color, lucido := 1.0) -> ShaderMaterial:
	var m := _mat("ciuffo")
	var orig := mi.mesh.surface_get_material(0) as BaseMaterial3D
	if orig != null:
		m.set_shader_parameter("dipinto", orig.albedo_texture)
		m.set_shader_parameter("rilievo_t", orig.normal_texture)
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("lucido", lucido)
	return m


## Applica tutto a una figura. `p.coperto` (0-1) dice quanto quello che porta addosso nasconde la parte bassa del viso
## (maschere, elmi chiusi): allora niente barba, e mascella, guance, naso e bocca tornano quelli del modello, sul quale la maschera è fatta
## (sennò mento e zigomi la bucherebbero). Occhi e sopracciglia restano di chi gioca.
static func applica(p: Personaggio, asp: Dictionary, donna: bool) -> void:
	var coperto := p.coperto
	var t := tabelle()
	if p.scheletro == null or t.is_empty() or asp.is_empty():
		return
	var capelli := tinta(asp)
	var barba: String = BARBE[clampi(int(asp.get("bar", 0)), 0, BARBE.size() - 1)] if not donna else ""
	if coperto > 0.5:
		barba = ""
	var vis: Array = asp.get("vis", [])
	var nomi: Array = t.get("lineamenti", [])
	for n in p.scheletro.get_children():
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		var nome := String(mi.name)
		var orig := mi.mesh.surface_get_material(0) as BaseMaterial3D
		if nome == "personaggio":
			var m := _colora_pelle(_pelle(p.modello, orig), asp, donna, capelli)
			m.set_shader_parameter("sottoveste", p.sottoveste)
			mi.material_override = m
		elif nome == "occhi":
			var o := _occhi(orig)
			o.set_shader_parameter("colore", Dati.colore(_voce("occhi", asp.get("occ", 0)).get("c", 0x5a3417)))
			mi.material_override = o
		elif nome == "ciglia":
			mi.material_override = pelo(mi, Color(0.035, 0.025, 0.025), 0.2)
		else:
			for b in ["baffi", "pizzetto", "barba", "eremita"]:
				if nome.begins_with("capo_%s__" % b):
					mi.visible = b == barba
					if mi.visible:
						mi.material_override = pelo(mi, capelli.darkened(0.12), 0.6)
		# lineamenti: la stessa chiave di forma su pelle, sopracciglia, ciglia, barba e capelli
		for i in range(mini(nomi.size(), vis.size())):
			var f := mi.find_blend_shape_by_name("viso_" + String(nomi[i].id))
			if f >= 0:
				mi.set_blend_shape_value(f, float(vis[i]) * 0.1 * ((1.0 - coperto) if i < 9 else 1.0))


static func _colora_pelle(m: ShaderMaterial, asp: Dictionary, donna: bool, capelli: Color) -> ShaderMaterial:
	var c := Dati.colore(_voce("pelli", asp.get("pel", 2)).get("c", 0xdba784))
	m.set_shader_parameter("carnagione", c)
	# sulle pelli chiare le ombre dipinte (nate su una pelle scura) sporcano: se ne tiene un po' meno
	m.set_shader_parameter("dettaglio", lerpf(0.96, 0.66, clampf((c.get_luminance() - 0.1) / 0.6, 0.0, 1.0)))
	var seg := clampi(int(asp.get("seg", 0)), 0, 8)
	m.set_shader_parameter("segno", seg)
	m.set_shader_parameter("segno_col", Dati.colore(_voce("tinteSegni", asp.get("sti", 0)).get("c", 0xb3231b)))
	var tr := _voce("trucchi", asp.get("tru", 0))
	m.set_shader_parameter("labbra", Dati.colore(tr.get("labbra", 0), float(tr.get("l", 0.0))))
	m.set_shader_parameter("palpebre", Dati.colore(tr.get("occhi", 0), float(tr.get("o", 0.0))))
	if not donna and int(asp.get("bar", 0)) > 0:
		# sotto baffi e pizzetto resta un'ombra leggera, sotto la barba piena una più fitta (nasconde l'attaccatura)
		m.set_shader_parameter("barba", Color(capelli.darkened(0.25), [0.0, 0.9, 0.35, 0.45, 0.8, 0.8][clampi(int(asp.bar), 0, 5)]))
	return m

class_name Entita
extends Node3D
## Una creatura o un oggetto del mondo come lo descrive il server (messaggio `v`): giocatori, mostri, PNG, oggetti a terra.

var id := 0
var info: Dictionary = {}
var tipo := ""           # p giocatore, m mostro, n PNG, d oggetto a terra
var nome := ""
var x := 0.0
var z := 0.0
var r := 0.0
var bx := 0.0            # posizione comunicata dal server, verso cui si interpola
var bz := 0.0
var br := 0.0
var hp := 0.0
var mhp := 1.0
var lvl := 1
var morto := false
var postura := -1        # % di Postura rimasta (-1: non ne ha)
var squilibrato := false
var io := false          # è il personaggio di chi gioca
var corpo: Personaggio = null
var raggio := 0.5
var velocita := 0.0
var ostile_base := false
var sella := 0            # livello del destriero su cui è in sella (0 = a piedi)
var cavallo: Personaggio = null
var _aff: Afflizioni = null       # effetti visibili addosso (afflizioni.gd)
var _segni := {}                  # i segni che ha addosso (segni.gd): id di chi li ha messi → Segni.Addosso
var spinta := Vector3.ZERO        # uno scoppio l'ha ucciso: dove lo scaglia, in metri (gioco.gd)
var colore_nome := Color(0.95, 0.9, 0.6)     # oggetti a terra: colore della rarità
var rarita := 0
var _quota_seduta := 0.55    # quota dei fianchi del cavaliere nella posa «sella»
var _fianchi_letti := false
var _segni_qui := Vector3.INF      # dove si sono posati l'ultima volta i segni a terra, e di quale figura
var _segni_di := 0
var colpo_in_volo := 0           # millisecondi dell'orologio: quando arriva l'ultimo colpo che il server ha già dato (gioco.gd)
var caduto := -100000           # quando è andato giù (stesso orologio): il bottino comparso lì accanto è suo
var oggetto: OggettoTerra = null # per gli oggetti a terra
var colpo_fra := 0.0             # l'ultima tecnica con cui ha colpito: quanto aspetta che il gesto arrivi a segno …
var colpo_quando := 0            # … e quando il server l'ha detta
var finale_fra := 0.0            # il suo ultimo colpo finale: fra quanto arrivava, e quando il server l'ha detto (l'esplosione che ne corre via aspetta altrettanto)
var finale_quando := 0
var scoppio_fra := 0.0           # lo stesso per chi gli è scoppiato morendo, e dov'era
var scoppio_quando := 0
var scoppio_dove := Vector3.ZERO
var botta_da := Vector3.INF      # da dove l'ha preso l'ultimo colpo, e quanto forte: se muore di quello, vola via
var botta_forte := 0.0
var _colpo_prima := 0            # quando ha dato l'ultimo attacco normale (per stimarne il ritmo)
var _cade := false
var _da := Vector2.ZERO          # scatti: il server lo ha già spostato, qui lo si vede correre da questo punto (vedi scatta)
var _corre := 0.0                # … secondi rimasti
var _corre_in := 1.0             # … su quanti
var _arco := 0.0                 # … quanto sale a metà strada (calci volanti, balzi)
var _stacco := -1.0              # … teletrasporto: per quanto resta dov'era, prima di essere di là (-1 = corre)

const MANTELLI := [Color(0.54, 0.37, 0.22), Color(0.54, 0.37, 0.22), Color(0.29, 0.18, 0.11), Color(0.12, 0.1, 0.11)]
## il cavaliere rispetto al seggio della sella: un po' sopra (spessore della sella) e un filo indietro
const SEGGIO := Vector3(0.0, 0.11, 0.0)
const SEGGIO_PIEDI := 0.02            # … e dove poggiano i piedi di chi ci sta in piedi sopra


## Sale o scende da cavallo (livello del destriero, 0 = a piedi). Il destriero è quello della classe (destrieri.gd):
## bardatura secondo il livello, effetti al livello massimo. Salendo in sella il cavallo si impenna.
func in_sella(livello: int) -> void:
	if livello == sella or corpo == null:
		return
	var era := sella
	sella = livello
	if cavallo != null:
		cavallo.queue_free()
		cavallo = null
	corpo.in_sella = livello > 0
	corpo.transform = Transform3D.IDENTITY
	if livello > 0:
		cavallo = Destrieri.crea(String(info.get("cls", "lama")), livello, Dati.stoffa_regno(info.get("kd")))
		if cavallo != null:
			add_child(cavallo)
			_quota_seduta = Destrieri.quota_seduta(corpo)
			corpo.metti_posa_sella(true)
			_siedi()
			if era == 0:
				(cavallo as Destrieri.Destriero).impenna()
		else:
			# senza destrieri.glb: il cavallo di prima
			var grado := Destrieri.passo_di(livello)
			var scala := 1.0 + 0.08 * (mini(grado, 3) - 1)
			cavallo = Personaggio.animale("horse", MANTELLI[clampi(grado - 1, 0, 3)], scala)
			if cavallo != null:
				add_child(cavallo)
				corpo.position = Vector3(0, 0.62 * scala, -0.1)
	else:
		corpo.metti_posa_sella(false)
		corpo._stato = ""


## Il cavaliere segue la sella: tutta la posizione (sobbalzi del galoppo) e buona parte dell'inclinazione (impennata).
## I fianchi del cavaliere (dove li mette la posa «sella») vanno sul seggio.
func _siedi() -> void:
	var d := cavallo as Destrieri.Destriero
	if d == null or corpo == null:
		return
	var t := d.posto()
	var ritto := smoothstep(0.0, 1.0, corpo.ritto)
	var inclina := Basis.IDENTITY.slerp(t.basis.orthonormalized(), 0.75 - 0.5 * ritto)
	var fianchi := Vector3(0, _quota_seduta, 0)
	var sk := corpo.scheletro
	if sk != null and sk.is_inside_tree():
		var i := sk.find_bone("hips")
		if i >= 0:
			var h := corpo.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(i).origin)
			fianchi = fianchi.lerp(Vector3(0, h.y, h.z), 0.5) if _fianchi_letti else Vector3(0, h.y, h.z)
			_fianchi_letti = true
			_quota_seduta = fianchi.y
	# seduto: i fianchi sul seggio; in piedi (gesti a corpo intero): i piedi
	corpo.transform = Transform3D(inclina, t.origin + inclina * (SEGGIO - fianchi).lerp(Vector3(0, SEGGIO_PIEDI, 0), ritto))
	_posa_segni()


## Gli oggetti attorno alle caviglie, le scintille e il fumo ai piedi si posano sul terreno com'è (in piano, su un pendio, metà spariva sotto
## l'erba); in sella stanno sotto il cavallo, più larghi.
func _posa_segni() -> void:
	if corpo == null or not corpo.ha_segni() or not is_inside_tree():
		return
	var largo := 1.55 if sella > 0 else 1.0
	var p := global_position
	var passo := 1.1 * largo
	var su := Vector3(Dati.altezza(p.x - passo, p.z) - Dati.altezza(p.x + passo, p.z), 2.0 * passo, Dati.altezza(p.x, p.z - passo) - Dati.altezza(p.x, p.z + passo))
	var giu := global_basis.orthonormalized().inverse() * su.normalized()
	corpo.segni_a_terra(corpo.transform.affine_inverse() * Transform3D(Basis(Quaternion(Vector3.UP, giu)) * Basis.from_scale(Vector3(largo, 1.0, largo)), Vector3.ZERO))


## Un fotogramma di animazione di cavaliere e cavallo (chiamato da _process; la scuderia lo chiama da sé).
func passo_sella(dt: float, guida := false) -> void:
	if corpo != null:
		corpo.di_corsa = scatta_ora()
		corpo.muovi(velocita, dt)
		if guida:
			corpo.avanza(dt)
	if cavallo != null:
		cavallo.muovi(velocita, dt)
		if guida:
			cavallo.avanza(dt)
		_siedi()


static func da_info(i: Dictionary, mio := false) -> Entita:
	var e := Entita.new()
	e.id = int(i.id)
	e.info = i
	e.tipo = String(i.get("k", "p"))
	e.nome = str(i.get("n", ""))
	e.io = mio
	e.x = float(i.x)
	e.z = float(i.z)
	e.r = float(i.get("r", 0.0))
	e.bx = e.x
	e.bz = e.z
	e.br = e.r
	e.hp = float(i.get("hp", 1))
	e.mhp = maxf(1.0, float(i.get("mhp", 1)))
	e.lvl = int(i.get("lvl", 1))
	e.morto = int(i.get("dead", 0)) == 1 or (e.tipo == "m" and e.hp <= 0.0)
	if i.has("po"):
		e.postura = int(i.po)
		e.squilibrato = float(i.get("sq", 0)) > 0.0
	e._costruisci()
	e._posa()
	return e


## La figura di un PNG (abitanti, guardie, maestri, viandanti…) dal suo ruolo.
func _png() -> Personaggio:
	var regno := Dati.stoffa_regno(info.get("kd"))
	var veste := {"veste": regno.darkened(0.35), "pantaloni": Color(0.18, 0.15, 0.13), "sandali": true}
	var arma := "fists"
	if String(info.get("role", "")) == "guardia":
		veste["lamellare"] = {"stoffa": regno}
		veste["elmo_bronzo"] = true
		arma = "sword"
	elif String(info.get("role", "")) in ["maestro", "custode"]:
		veste["cappello_paglia"] = true
		arma = "staff"
	elif String(info.get("role", "")) == "veterano":
		veste["cappello_paglia"] = true
		arma = "sword"
	elif String(info.get("role", "")) == "guida":
		# viandante delle mappe lontane: cappello di paglia, bastone, veste color terra
		veste = {"veste": Color(0.45, 0.36, 0.22), "pantaloni": Color(0.22, 0.18, 0.13), "cappello_paglia": true, "sandali": true}
		arma = "staff"
	elif String(info.get("role", "")) == "araldo":
		# araldo dell'arena: armatura laccata vermiglia
		veste = {"veste": Color(0.42, 0.08, 0.06), "pantaloni": Color(0.12, 0.08, 0.07), "lamellare": {"stoffa": Color(0.6, 0.1, 0.08), "piastre": Color(0.75, 0.6, 0.3)}, "elmo_bronzo": true, "stivali_cuoio": true}
		arma = "sword"
	var ruolo := String(info.get("role", ""))
	if ha_completi("base_uomo"):
		# PNG con i completi delle classi: abitanti con tunica e pantaloni, guardie e araldo in corazza,
		# maestri, guide ed erboriste con la veste lunga
		var tinte := {"stoffa": regno.darkened(0.35), "stoffa2": Color(0.18, 0.15, 0.13), "fascia": regno.darkened(0.6), "regno": regno}
		var extra := {}
		for c in ["sandali", "cappello_paglia", "elmo_bronzo", "stivali_cuoio"]:
			if veste.has(c):
				extra[c] = true
		match ruolo:
			"guardia": veste = completo("lama", 2, tinte)
			"araldo": veste = completo("lama", 3, {"stoffa": Color(0.42, 0.08, 0.06), "stoffa2": Color(0.12, 0.08, 0.07), "fascia": Color(0.75, 0.6, 0.3), "regno": Color(0.6, 0.1, 0.08), "lamelle": Color(0.55, 0.08, 0.05)})
			"maestro", "custode": veste = completo("mistico", 1, {"stoffa": Color(0.82, 0.78, 0.68), "stoffa2": Color(0.6, 0.56, 0.48), "fascia": regno.darkened(0.3), "regno": regno})
			"guida": veste = completo("mistico", 0, {"stoffa": Color(0.45, 0.36, 0.22), "stoffa2": Color(0.22, 0.18, 0.13), "fascia": Color(0.3, 0.22, 0.12), "regno": Color(0.5, 0.4, 0.2)})
			"veterano": veste = completo("lama", 1, {"stoffa": Color(0.3, 0.27, 0.24), "stoffa2": Color(0.16, 0.14, 0.13), "fascia": Color(0.35, 0.2, 0.12), "regno": Color(0.42, 0.16, 0.12), "cuoio": Color(0.24, 0.17, 0.12)})
			"erbe": veste = completo("mistico", 0, {"stoffa": Color(0.45, 0.55, 0.35), "stoffa2": Color(0.3, 0.28, 0.22), "fascia": Color(0.6, 0.5, 0.3), "regno": regno})
			_: veste = completo("lama", 0, tinte)
		veste.merge(extra)
	# PNG donne (richiesta dell'autore: più provocanti): speziale, scrivana, cassiera, viandante e una guardia su due.
	# Abiti `dama_0|1|2` di tools/blender/completi.py (abito a spacco, danzatrice, guerriera), solo sul corpo femminile.
	var donna := ruolo in ["erbe", "scrivano", "magazziniere", "guida"] or (ruolo == "guardia" and id % 2 == 0)
	if donna and (Dati.indice.get("modelli", {}).get("base_donna", {}).get("capi", []) as Array).has("dama_0"):
		var oro_scuro := Color(0.1, 0.08, 0.1)
		match ruolo:
			"erbe": veste = {"dama_1": {"stoffa": Color(0.1, 0.42, 0.3), "stoffa2": Color(0.05, 0.14, 0.11), "fascia": oro_scuro, "regno": regno}}
			"guida": veste = {"dama_1": {"stoffa": Color(0.6, 0.38, 0.12), "stoffa2": Color(0.2, 0.12, 0.06), "fascia": oro_scuro, "regno": regno}}
			"scrivano": veste = {"dama_0": {"stoffa": regno.darkened(0.25), "fascia": oro_scuro, "regno": Color(0.85, 0.8, 0.7)}}
			"magazziniere": veste = {"dama_0": {"stoffa": Color(0.3, 0.1, 0.4), "fascia": oro_scuro, "regno": regno}}
			_: veste = {"dama_2": {"lamelle": regno.darkened(0.3), "regno": regno}, "elmo_bronzo": false}
		veste["sandali"] = true
		veste.erase("elmo_bronzo")
	var fig := Personaggio.umano("base_donna" if donna else "base_uomo", veste, arma, 2 if (donna and ruolo == "guardia") else 1)
	var asp := _volto_png(ruolo, donna, veste.has("cappello_paglia") or veste.has("elmo_bronzo"))
	fig.metti_testa(Aspetto.stile(asp), Aspetto.tinta(asp), Color(0.15, 0.15, 0.2), regno)
	Aspetto.applica(fig, asp, donna)
	return fig


## Il volto di un PNG: sempre lo stesso per quella persona (nome, regno e posto), diverso da quello degli altri.
func _volto_png(ruolo: String, donna: bool, a_capo_coperto: bool) -> Dictionary:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("%s|%s|%s|%d|%d" % [info.get("n", ""), ruolo, info.get("kd", ""), int(float(info.get("x", 0)) / 3.0), int(float(info.get("z", 0)) / 3.0)])
	var asp := Aspetto.a_caso(donna, dado, true)
	if asp.is_empty():
		return asp
	if donna:
		# le PNG donne portano la chioma lunga o il caschetto (piacciono all'autore); le guardie anche coda e treccia
		var acconciature := ["chioma", "caschetto", "coda", "treccia"] if ruolo == "guardia" else ["chioma", "caschetto"]
		asp.cap = acconciature[(id / 2) % acconciature.size()]
		asp.tin = [0, 1, 2, 3, 0, 1][dado.randi_range(0, 5)]
		asp.tru = dado.randi_range(1, 5)
		asp.seg = 0
	elif a_capo_coperto:
		asp.cap = "corti"
	match ruolo:
		"maestro": asp.merge({"tin": 8, "bar": 5, "seg": 0}, true)          # il vecchio maestro: barba da eremita, bianca
		"custode": asp.merge({"tin": 7, "bar": 3}, true)
		"veterano": asp.merge({"tin": 7, "bar": 4, "seg": 1}, true)         # il Vecchio Han: barba piena e la cicatrice sull'occhio
	return asp


func _costruisci() -> void:
	if corpo != null:
		corpo.queue_free()
		corpo = null
	match tipo:
		"p":
			corpo = _giocatore()
		"m":
			var d: Dictionary = Dati.MOBS.get(String(info.get("ty", "")), {})
			var scala := float(d.get("scale", 1.0))
			raggio = 0.6 * scala
			var colore := Dati.colore(d.get("color", 0x777777))
			var modello := String(d.get("model", ""))
			# figure dei mostri (mostri.gd): bestie, spiriti, banditi, statue, capi; sotto i ripieghi di prima
			if String(info.get("ty", "")) == "mantice_forgia":
				corpo = Cripta.mantice_ardente(scala)      # il mantice di cuoio e ferro della Forgia (cripta.gd)
			elif String(info.get("ty", "")) == "fiore_luna":
				corpo = Cripta.fiore_luna(scala)           # il fiore che la Dama fa sbocciare nel Giardino (cripta.gd)
			elif not d.get("dummy", false) and modello != "obelisk":
				corpo = Mostri.crea(String(info.get("ty", "")), d)
			if corpo != null:
				pass
			elif d.get("dummy", false):
				corpo = Fantoccio.crea()
			elif Personaggio.SPECIE.has(modello):
				corpo = Personaggio.animale(modello, colore, scala)
			elif modello.begins_with("bandit") or modello == "general":
				var veste := {"veste": colore, "pantaloni": colore.darkened(0.3)}
				if modello == "general":
					veste["nubi"] = {"stoffa": Color(0.5, 0.1, 0.1)}
					veste["elmo_drago"] = true
				if ha_completi("base_uomo"):
					# banditi: completo dell'assassino nei colori del mostro; generale: corazza leggendaria della Lama
					var tinte := {"stoffa": colore, "stoffa2": colore.darkened(0.3), "fascia": colore.darkened(0.5), "regno": Color(0.45, 0.1, 0.08)}
					veste = completo("lama", 4, {"stoffa": Color(0.3, 0.08, 0.06), "stoffa2": Color(0.12, 0.08, 0.07), "fascia": Color(0.7, 0.55, 0.3), "regno": Color(0.5, 0.1, 0.1)}) if modello == "general" else completo("ombra", 1 if modello == "bandit_archer" else 0, tinte)
					if modello == "general":
						veste["elmo_drago"] = true
				corpo = Personaggio.umano("base_uomo", veste, "bow" if modello == "bandit_archer" else "sword", 2, Color(0.62, 0.48, 0.38))
				corpo.metti_testa("hood" if modello != "general" else "short", Color(0.08, 0.07, 0.06), colore.darkened(0.2))
				corpo.scale = Vector3.ONE * scala
			elif modello == "terracotta" or modello == "custode":
				# guerrieri di terracotta: il corpo base tutto color argilla, con corazza ed elmo
				var argilla := colore.lerp(Color(0.62, 0.36, 0.24), 0.6)
				var capi := {"veste": argilla.darkened(0.15), "pantaloni": argilla.darkened(0.25), "lamellare": {"stoffa": argilla.darkened(0.3), "piastre": argilla, "bordo": argilla.darkened(0.2)}, "elmo_bronzo": true, "stivali_cuoio": true}
				if modello == "custode":
					capi = {"veste": Color(0.12, 0.1, 0.16), "pantaloni": Color(0.08, 0.07, 0.1), "nubi": {"stoffa": Color(0.35, 0.1, 0.45)}, "elmo_drago": true, "stivali_nube": true}
				if ha_completi("base_uomo"):
					if modello == "custode":
						capi = completo("lama", 4, {"stoffa": Color(0.12, 0.1, 0.16), "stoffa2": Color(0.08, 0.07, 0.1), "fascia": Color(0.5, 0.3, 0.6), "regno": Color(0.35, 0.1, 0.45)})
						capi["elmo_drago"] = true
						capi["stivali_nube"] = true
					else:
						# tutto d'argilla, anche le piastre
						capi = completo("lama", 2, {"stoffa": argilla.darkened(0.15), "stoffa2": argilla.darkened(0.25), "fascia": argilla.darkened(0.1),
								"regno": argilla.darkened(0.3), "lamelle": argilla, "piastre": argilla.darkened(0.1), "bordo": argilla.darkened(0.2), "cuoio": argilla.darkened(0.35)})
						capi["elmo_bronzo"] = true
						capi["stivali_cuoio"] = true
				corpo = Personaggio.umano("base_uomo", capi, "sword", 4 if modello == "custode" else 2, argilla if modello == "terracotta" else Color(0.3, 0.28, 0.36))
				corpo.scale = Vector3.ONE * scala
			elif modello == "lantern":
				corpo = Personaggio.lanterna_spettrale(colore, scala)
			elif modello == "shade":
				corpo = Personaggio.ombra(colore, scala)
			elif modello == "obelisk":
				corpo = Personaggio.obelisco(colore, scala)
			else:
				corpo = Personaggio.sagoma(colore, scala, 1.8)
		"n":
			if String(info.get("role", "")) in Fuoco.RUOLI:
				# un punto di un luogo (fuoco, altare, braciere): non è una persona, ma ci si «parla» allo stesso modo
				corpo = Personaggio.new()
				corpo.add_child(Fuoco.punto(info))
				corpo.altezza = 1.5
				nome = Fuoco.nome_punto(info)
				colore_nome = Color(1.0, 0.8, 0.5) if String(info.get("role", "")) != "braciere" else Color(0.55, 0.95, 0.85)
			else:
				corpo = _png()
		"d":
			# oggetto caduto: la cosa vera posata per terra, e legata sopra la lanterna che ne dice la rarità (oggetto_terra.gd)
			corpo = Personaggio.new()
			oggetto = OggettoTerra.crea(info)
			corpo.add_child(oggetto)
			nome = OggettoTerra.nome_di(info)
			colore_nome = oggetto.colore
			rarita = oggetto.rar
			r = 0.0                              # il campo `r` di un oggetto è la rarità, non dove guarda
			br = 0.0
			corpo.altezza = 0.75
	if corpo != null:
		add_child(corpo)
		corpo.alleggerisci.call_deferred()        # dopo `sfoltisci`: che cosa si disegna da lontano
		if corpo.has_method("stato"):
			corpo.call("stato", hp / mhp)
		if morto:
			corpo.muori()
	if tipo == "p":
		# in sella: livello del destriero (`ml`); i server vecchi mandano solo il grado `mt` (1-3)
		var liv := sella
		sella = -1
		if liv <= 0:
			liv = int(info.get("ml", [0, 1, 10, 20][clampi(int(info.get("mt", 0)), 0, 3)]))
		in_sella(liv)
	if is_inside_tree():
		desta()


## Completo di una classe (tools/blender/completi.py): vesti di sotto «<classe>_base» + sopravveste o armatura del grado
## (0 = senza armatura, 1-4 = grado dell'armatura). colori: tinte delle parti stoffa, stoffa2, fascia, regno
## (e, per chi ne ha bisogno, anche piastre, lamelle, bordo, cuoio: altrimenti restano quelle del modello).
static func completo(classe: String, grado: int, colori: Dictionary) -> Dictionary:
	return {classe + "_base": colori, "%s_%d" % [classe, clampi(grado, 0, 4)]: colori}


## Il modello ha i capi dello stile nuovo per la classe?
static func ha_nuovi(modello: String, classe: String) -> bool:
	var capi: Array = Dati.indice.get("modelli", {}).get(modello, {}).get("capi", [])
	return capi.has(classe + "_n0") or capi.has(classe + "_x0")


## I capi del grado nello stile nuovo: la Lama ha completi suoi (`lama_n<g>`), le altre classi il completo di sempre
## più un capo di aggiunte (`<classe>_x<g>`: stivali, stoffa del regno, mantello). Senza capi nuovi: quelli di sempre.
static func completo_nuovo(modello: String, classe: String, grado: int, colori: Dictionary) -> Dictionary:
	var capi: Array = Dati.indice.get("modelli", {}).get(modello, {}).get("capi", [])
	var g := clampi(grado, 0, 4)
	if capi.has("%s_n%d" % [classe, g]):
		var sotto := colori
		if g >= 2:
			# dal cavaliere in su gambesone, gorgiera e schinieri coprono tutta la veste di sotto: restano solo i pantaloni
			# (un lembo del colletto spuntava dalla corazza, e sono tre disegni in meno)
			sotto = colori.duplicate()
			sotto["senza"] = ["stoffa", "fascia", "cuoio"]
		return {classe + "_base": sotto, "%s_n%d" % [classe, g]: colori}
	var wear := completo(classe, g, colori)
	if capi.has("%s_x%d" % [classe, g]):
		wear["%s_x%d" % [classe, g]] = colori
	return wear


## Il modello ha i completi per classe? (indice.json, capi del modello)
static func ha_completi(modello: String, classe := "lama") -> bool:
	return (Dati.indice.get("modelli", {}).get(modello, {}).get("capi", []) as Array).has(classe + "_base")


func _giocatore() -> Personaggio:
	return figura_giocatore(info, io)


## La figura di un giocatore dalle sue informazioni (cls, sx, kd, asp, w/b/h/f e potenziamenti): in gioco e, senza server,
## nelle schermate d'accesso e di creazione. mio: gli effetti dell'equipaggiamento in versione piena.
static func figura_giocatore(info: Dictionary, mio := false) -> Personaggio:
	var classe := String(info.get("cls", "lama"))
	var cls: Dictionary = Dati.CLASSES.get(classe, {})
	var look: Dictionary = cls.get("look", {})
	var regno := Dati.stoffa_regno(info.get("kd"))
	var grado := 0
	var corazza = info.get("b")
	if corazza != null and Dati.ITEMS.has(corazza):
		grado = clampi(int(Dati.ITEMS[corazza].get("tier", 0)), 0, 4)
	var lista: Array = Dati.indice.get("classi", {}).get(classe, ["base_uomo", "base_donna"])
	var modello: String = lista[mini(1 if String(info.get("sx", "m")) == "f" else 0, lista.size() - 1)]
	var wear := {}
	if ha_completi(modello, classe):
		# completo della classe: colori del «look» della classe, accento nel colore del regno
		var tinte := {"stoffa": Dati.colore(look.get("robe", 0x555555)), "stoffa2": Dati.colore(look.get("pants", 0x333333)),
				"fascia": Dati.colore(look.get("trim", 0x8a7a5a)), "regno": regno}
		if Tenebra.scuro():
			tinte = Tenebra.colori(classe, regno)          # stile dark fantasy: stoffe quasi nere, metalli bruniti
		wear = completo_nuovo(modello, classe, grado, tinte)       # stile nuovo se il modello lo ha, sennò i capi di sempre
		if Tenebra.ha_modelli(modello, classe):
			# completo e copricapo dark fantasy modellati (tools/blender/completi.py, `tenebra`): al posto di quelli per grado
			wear = {classe + "_base": tinte, classe + "_t": tinte, classe + "_te": tinte}
	else:
		# modelli senza completi: vesti ricavate dal corpo e armature uguali per tutte le classi
		wear = {"veste": Dati.colore(look.get("robe", 0x555555)), "pantaloni": Dati.colore(look.get("pants", 0x333333))}
		wear["bracciali"] = Dati.colore(look.get("trim", 0x8a7a5a)).darkened(0.35)
		wear["gambali"] = Dati.colore(look.get("robe", 0x555555)).darkened(0.25)
		if grado >= 1:
			var capo: String = ["", "tunica", "lamellare", "giada", "nubi"][grado]
			wear[capo] = {"stoffa": regno, "piastre": Dati.colore(look.get("trim", 0x999999))} if grado == 1 else {"stoffa": regno}
	# copricapi e calzari dei gradi intermedi usano il modello di un pezzo dei quattro gradi (campo `aspetto`)
	if ha_nuovi(modello, classe) and not Tenebra.ha_modelli(modello, classe):
		pass                            # stile nuovo: gli stivali fanno parte del completo (crescono col grado della corazza)
	elif info.get("f") != null:
		wear[String(Dati.ITEMS.get(String(info.f), {}).get("aspetto", info.f))] = true
	else:
		wear["sandali"] = true          # senza calzari equipaggiati: sandali, non piedi nudi
	var oscuro := Tenebra.ha_modelli(modello, classe)
	if info.get("h") != null and not oscuro:
		# copricapo della classe (fasce, frontali, diademi: tools/blender/completi.py) secondo il grado del pezzo;
		# sui modelli che non li hanno resta l'elmo uguale per tutti
		var voce_h: Dictionary = Dati.ITEMS.get(String(info.h), {})
		var capo_h := "%s_e%d" % [classe, clampi(int(voce_h.get("tier", 1)), 1, 4)]
		if (Dati.indice.get("modelli", {}).get(modello, {}).get("capi", []) as Array).has(capo_h):
			wear[capo_h] = {"stoffa": Dati.colore(look.get("robe", 0x555555)), "stoffa2": Dati.colore(look.get("pants", 0x333333)),
					"fascia": Dati.colore(look.get("trim", 0x8a7a5a)), "regno": regno}
		else:
			wear[String(voce_h.get("aspetto", info.h))] = true
	var tipo_arma := "fists"
	var grado_arma := 1
	var arma = info.get("w")
	if arma != null and Dati.ITEMS.has(arma):
		tipo_arma = String(Dati.ITEMS[arma].get("wt", "sword"))
		grado_arma = int(Dati.ITEMS[arma].get("tier", 1))
	var p := Personaggio.umano(modello, wear, tipo_arma, grado_arma, Color(0.8, 0.56, 0.4), Dati.colore(look.get("trim", 0xb8a070)))
	var donna := String(info.get("sx", "m")) == "f"
	var asp: Dictionary = info.asp if info.get("asp") is Dictionary else {}
	var stile := String(look.get("hairStyle", "short"))
	if donna and stile in ["topknot", "bald"]:
		stile = "long"
	var capelli := Dati.colore(look.get("hair", 0x1a1210)) if look.get("hair") != null else Color(0.1, 0.08, 0.07)
	if not asp.is_empty():
		stile = Aspetto.stile(asp)               # l'aspetto scelto da chi gioca vince su quello della classe
		capelli = Aspetto.tinta(asp)
	if oscuro and stile != "bald":
		stile = "short"          # sotto elmi chiusi e cappucci niente crocchie o code (i copricapi di classe lasciano liberi i capelli)
	p.metti_testa(stile, capelli, Dati.colore(look.get("robe", 0x26293a)), regno)
	# chi porta una maschera (cappucci scuri, Ombra dal secondo copricapo in su o in corazza di quarto grado): vedi Aspetto.applica
	p.coperto = 1.0 if oscuro or (classe == "ombra" and (grado >= 4 or wear.has("ombra_e2") or wear.has("ombra_e3") or wear.has("ombra_e4"))) else 0.0
	if not asp.is_empty():
		Aspetto.applica(p, asp, donna)
	p.metti_effetti(int(info.get("wu", 0)), int(info.get("wr", 0)), int(info.get("bu", 0)), int(info.get("br", 0)), mio)
	if info.get("au") != null:
		p.metti_aura(String(info.au))
	return p


## Aggiorna l'aspetto quando cambia l'equipaggiamento.
func cambia_aspetto(nuovo: Dictionary) -> void:
	var diverso := false
	for c in ["w", "b", "h", "f", "wu", "wr", "bu", "br"]:
		if info.get(c) != nuovo.get(c):
			diverso = true
		info[c] = nuovo.get(c)
	for c in ["asp", "sx"]:                      # il volto non arriva con l'equipaggiamento: conta solo se c'è
		if nuovo.has(c) and nuovo[c] != info.get(c):
			info[c] = nuovo[c]
			diverso = true
	if diverso:
		_costruisci()


## Aggiornamento compatto dal server: [id, x, z, r, hp, mhp, lvl, morto, postura%, squilibrato]
func aggiorna(u: Array) -> void:
	if corpo != null and absf(float(u[1]) - bx) + absf(float(u[2]) - bz) > 0.05:
		corpo.spostato()
	bx = float(u[1])
	bz = float(u[2])
	br = float(u[3])
	hp = float(u[4])
	mhp = maxf(1.0, float(u[5]))
	lvl = int(u[6])
	var era_morto := morto
	morto = int(u[7]) == 1 or (morto and tipo == "m" and hp <= 0.0)       # di un mostro il server non dice «morto», dice vita zero: senza, si rialza appena caduto
	if u.size() > 8:
		postura = int(u[8])
		squilibrato = int(u[9]) == 1
	if corpo != null:
		if corpo.has_method("stato"):
			corpo.call("stato", hp / mhp)
		if morto and not era_morto:
			cadi()
		elif era_morto and not morto:
			_cade = false
			corpo.rialza()


## Ogni quanti secondi dà un attacco normale: per i mostri lo dicono i dati, per gli altri giocatori si misura fra un colpo e l'altro.
func ritmo_attacchi() -> float:
	if tipo == "m":
		return float(Dati.MOBS.get(String(info.get("ty", "")), {}).get("aspd", 1500)) / 1000.0
	var ora := Gesti.ora()
	var passati := (ora - _colpo_prima) / 1000.0
	_colpo_prima = ora
	return passati if passati < 3.0 else 1.5


## Cade quando arriva il colpo che l'ha ucciso: il server lo dice appena l'ha deciso, e la lama (o la freccia) è ancora a mezz'aria.
func cadi() -> void:
	if _cade or corpo == null:
		return
	if _aff != null:
		_aff.togli_tutto()
	if tipo == "m" and is_inside_tree() and not corpo.has_method("ondata"):
		get_tree().create_timer(1.95).timeout.connect(_affonda)
	_cade = true
	caduto = maxi(Gesti.ora(), colpo_in_volo)
	var manca := (colpo_in_volo - Gesti.ora()) / 1000.0
	if manca > 0.02 and is_inside_tree():
		get_tree().create_timer(minf(manca, 1.2)).timeout.connect(_giu)
	else:
		_giu()


func _giu() -> void:
	if _cade and corpo != null:
		for chi in _segni.keys():          # (se era segnato scoppia: ci pensa gioco.gd un istante dopo)
			if is_instance_valid(_segni[chi]):
				(_segni[chi] as Segni.Addosso).serra()
		_segni.clear()
		corpo.muori()
		if spinta.length() > 0.3:
			_vola_via()
		if SuoniCreature.io != null:
			SuoniCreature.io.cade(self)


## Chi cade sotto uno scoppio vola via: un arco basso, rovesciandosi, e resta dov'è caduto.
func _vola_via() -> void:
	var c := corpo
	var giu := global_position + Vector3(spinta.x, 0, spinta.z)
	var qui := global_basis.orthonormalized().inverse() * Vector3(spinta.x, 0, spinta.z)
	var scarto := clampf(Dati.altezza(giu.x, giu.z) - global_position.y, -1.5, 1.0) if global_position.x < float(Dati.costanti.DUNGEON_X) else 0.0
	var alto := clampf(spinta.length() * 0.42, 0.35, 1.3)
	var da := c.position
	var dura := 0.30 + 0.09 * spinta.length()
	create_tween().tween_method(func(q: float) -> void:
		if is_instance_valid(c):
			c.position = da + Vector3(qui.x, scarto, qui.z) * (1.0 - (1.0 - q) * (1.0 - q)) + Vector3(0, sin(q * PI) * alto, 0), 0.0, 1.0, dura)


## Il corpo di un mostro ucciso il server lo toglie dopo 2,5 secondi: nell'ultimo mezzo secondo va giù piano nell'erba, sennò sparirebbe di
## colpo (gli obelischi no: restano in pezzi dove sono).
func _affonda() -> void:
	if _cade and corpo != null:
		create_tween().tween_property(corpo, "position:y", corpo.position.y - 0.4 * corpo.altezza * corpo.scale.y, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## Un effetto messo addosso (veleno, ferita, stordimento, rallentamento, marchio): si vede sul corpo finché dura.
func afflizione(nome: String, ms: float) -> void:
	if morto or nome.is_empty():
		return
	if _aff == null:
		_aff = Afflizioni.new()
		_aff.altezza = alta()
		add_child(_aff)
	_aff.metti(nome, ms)


## I segni che `chi` gli ha lasciato addosso (0 = tolti). Quelli di chi gioca sono grandi; quelli dei compagni più piccoli e più al largo, e se ne vede una mano sola.
func segni(chi: int, tipo: String, n: int, ms: float, miei: bool) -> void:
	if corpo == null:
		return
	var q: Segni.Addosso = _segni.get(chi) if is_instance_valid(_segni.get(chi)) else null
	if n <= 0 or morto:
		_segni.erase(chi)
		if q != null:
			q.serra()
		return
	if q == null or q.tipo != tipo:
		if q != null:
			q.queue_free()
		if not miei:
			for altro in _segni.keys():
				if not is_instance_valid(_segni[altro]) or _segni[altro].has_meta("altrui"):
					if is_instance_valid(_segni[altro]):
						_segni[altro].queue_free()
					_segni.erase(altro)
		q = Segni.Addosso.new(tipo, alta(), not miei)
		if not miei:
			q.set_meta("altrui", true)
		add_child(q)
		_segni[chi] = q
	q.metti(n, ms)
	get_tree().create_timer(ms / 1000.0 + 0.05).timeout.connect(_scaduti)


func _scaduti() -> void:
	for chi in _segni.keys():
		if not is_instance_valid(_segni[chi]):
			_segni.erase(chi)
		elif Gesti.ora() >= (_segni[chi] as Segni.Addosso).fine:
			(_segni[chi] as Node).queue_free()
			_segni.erase(chi)


func guarda(verso: Entita) -> void:
	if verso != null:
		r = atan2(verso.x - x, verso.z - z)
		br = r
		if corpo != null:
			# le armi lunghe scelgono l'affondo da quanto è lontano chi colpiscono (Personaggio._che_arriva). Si misura da dove li ha messi il server: chi arriva di corsa, qui, è ancora un passo indietro
			corpo.bersaglio_a = Vector2((verso.x if verso.io else verso.bx) - (x if io else bx), (verso.z if verso.io else verso.bz) - (z if io else bz)).length() / maxf(corpo.scale.y, 0.1)
			corpo.bersaglio_scappa = verso.velocita > 1.0


## Quanto è alta la figura: élite e boss in armatura sono corpi normali ingranditi, e `corpo.altezza` da sola è quella di un uomo.
func alta() -> float:
	return corpo.altezza * corpo.scale.y if corpo != null else 2.0


func testa() -> Vector3:
	return global_position + Vector3(0, (alta() + (corpo.position.y if corpo != null and sella > 0 else 0.0)) * scale.y, 0)


## Dove finisce la figura con tutto quello che porta: lì sopra sta il nome. Quasi sempre è la testa; chi ha in capo qualcosa di molto alto lo dice nel meta «cima» (in metri della figura).
func cima() -> Vector3:
	var su := testa()
	if corpo != null and corpo.has_meta("cima"):
		su.y += (float(corpo.get_meta("cima")) - corpo.altezza) * corpo.scale.y * scale.y
	return su


## Dove si vedono i colpi: il petto, ma su un gigante non più su di dove arriva una lama.
func petto() -> Vector3:
	return global_position + Vector3(0, minf(alta() * 0.55, 2.6), 0)


var _posata := Vector2.INF
var _girata := INF
var _alzata := 0.0
func _posa() -> void:
	var q := dove()
	var alto := sin(PI * (1.0 - _corre / _corre_in)) * _arco if _corre > 0.0 and _stacco < 0.0 else 0.0
	if r != _girata:
		_girata = r
		rotation.y = r
	if q == _posata and alto == 0.0 and _alzata == 0.0:
		return                                  # chi sta fermo è già al suo posto
	_posata = q
	_alzata = alto
	position = Vector3(q.x, Dati.altezza(q.x, q.y) + alto, q.y)


## Uno scatto: chi lo fa è già arrivato (x, z), ma lo si vede correre lì da `da` in `durata` secondi, salendo di `arco` metri a metà strada.
## Con `stacco` >= 0 è un teletrasporto: resta dov'era per `stacco` secondi, poi è di là, e a scorrere è solo la visuale.
func scatta(da: Vector2, durata: float, arco := 0.0, stacco := -1.0) -> void:
	_da = da
	_corre_in = maxf(durata, 0.05)
	_corre = _corre_in
	_arco = arco
	_stacco = stacco
	_posa()


## Appena entra nel mondo, o cambia corpo: la prima posa subito, sennò per un fotogramma lo si vede a braccia aperte.
func desta() -> void:
	_posa()
	passo_sella(0.0, true)


## Un rinforzo che arriva (Effetti.sorge): si tira su da terra o prende corpo dal fumo, dopo `fra` secondi. Finché non è in piedi resta dov'è comparso, anche se il server lo fa già correre.
func esce(da_terra: bool, fra: float) -> void:
	if corpo == null:
		return
	const DURA := 0.62
	_fermo = fra + DURA
	var t := create_tween()
	if da_terra:
		var giu := -corpo.altezza * corpo.scale.y * 1.05
		corpo.position.y = giu
		t.tween_interval(fra + 0.01)
		t.tween_property(corpo, "position:y", 0.0, DURA).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		var grande := corpo.scale
		corpo.scale = grande * 0.12
		t.tween_interval(fra + 0.01)
		t.tween_property(corpo, "scale", grande, DURA * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Dove lo si vede, in pianta: (x, z), o lungo la strada durante uno scatto. `visuale`: dove deve guardare la visuale, che non salta mai.
func dove(visuale := false) -> Vector2:
	var qui := Vector2(x, z)
	if _corre <= 0.0:
		return qui
	var u := 1.0 - _corre / _corre_in
	if _stacco >= 0.0 and not visuale:
		return _da if _corre_in - _corre < _stacco else qui
	return _da.lerp(qui, smoothstep(0.0, 1.0, u) if _stacco >= 0.0 else pow(u, 1.35))


## Sta correndo uno scatto (l'arma non lascia la scia: sarebbe un telo lungo metri).
func scatta_ora() -> bool:
	return _corre > 0.0


## Quanti secondi passano fra un aggiornamento e l'altro. Una scena di regno ha duecento figure, e muoverle tutte a ogni fotogramma si prendeva due terzi del tempo
## del processore: chi è lontano, o fuori dallo sguardo, si muove meno volte al secondo. Il tempo saltato si somma, perciò passi e gesti vanno alla stessa velocità.
const VICINO := 15.0                     # fin qui sempre, anche alle spalle: l'ombra si vede
const LONTANO := 36.0
const LONTANISSIMO := 62.0
var _fermo := -1.0                       # > 0: sta ancora arrivando (`esce`)
var _ogni := 0.0
var _attesa := 0.0
var _saltato := 0.0
static var _visto := -1                  # dov'è la telecamera: si legge una volta sola a fotogramma
static var _occhio := Vector3.ZERO
static var _sguardo := Vector3.FORWARD


func _ritmo() -> float:
	if io or _corre > 0.0:
		return 0.0
	var f := Engine.get_process_frames()
	if f != _visto:
		_visto = f
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return 0.0
		_occhio = cam.global_position
		_sguardo = -cam.global_basis.z
	var verso := position - _occhio
	var d := verso.length() - raggio * 2.0          # (un boss si vede da più lontano)
	if d < VICINO:
		return 0.0
	if verso.dot(_sguardo) < 0.5 * verso.length():
		return 0.09
	if d > 24.0 and velocita < 0.15 and (corpo == null or corpo.quieto()):
		return 0.075                                  # chi respira e basta
	return 0.0 if d < LONTANO else (0.03 if d < LONTANISSIMO else 0.046)


func _process(dt: float) -> void:
	_saltato += dt
	_attesa -= dt
	if _attesa > 0.0 and _corre <= 0.0:
		return
	dt = _saltato
	_saltato = 0.0
	var ogni := _ritmo()
	_attesa = ogni if ogni == _ogni else ogni * randf_range(0.4, 1.0)      # chi cambia ritmo si sfalsa dagli altri: sennò si muovono tutti nello stesso fotogramma
	_ogni = ogni
	_corre = maxf(0.0, _corre - dt)
	if not io:
		var px := x
		var pz := z
		_fermo = maxf(-1.0, _fermo - dt)
		var k := minf(1.0, dt * (10.0 if _fermo <= -1.0 else 10.0 * clampf(-_fermo * 2.0, 0.0, 1.0)))          # chi si sta tirando su da terra aspetta, poi raggiunge il server senza strappi
		x = lerpf(x, bx, k) if absf(bx - x) + absf(bz - z) > 0.001 else bx
		z = lerpf(z, bz, k) if absf(bz - z) > 0.001 else bz
		r = lerp_angle(r, br, minf(1.0, dt * 12.0)) if absf(angle_difference(r, br)) > 0.001 else r
		var v := Vector2(x - px, z - pz).length() / maxf(dt, 1e-4)
		velocita = lerpf(velocita, v, minf(1.0, dt * 8.0))
	_posa()
	passo_sella(dt, true)
	if cavallo == null and corpo != null and corpo.ha_segni():
		var qui := Vector3(x, r, z)
		if qui != _segni_qui or corpo.get_instance_id() != _segni_di:          # si è mosso, è appena comparso o è stato rifatto
			_segni_qui = qui
			_segni_di = corpo.get_instance_id()
			_posa_segni()
	else:
		_segni_di = 0

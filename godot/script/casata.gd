class_name Casata
extends Node
## La casata nel client (server/casata.js): tiene lo stato che manda il server, apre le finestre (finestra_casata.gd, forziere_casata.gd), fa le domande (un invito, lo stendardo che chiama) e
## alza gli stendardi davanti alla sala grande dei tre villaggi. Qui non si decide niente.
##   gioco.casata.stato       { id, n nome, s stemma, r il mio ruolo, g grado, on onori, b bacheca, m membri, imp impegni … } oppure null
##   gioco.casata.apri_chiudi()     il tasto {casata}

const COLORE := Color(0.96, 0.74, 0.46)          # la chat della casata

var gioco
var stato = null
var npc := 0                                     # la Vecchia Ume, se ci si sta parlando
var casate := {}                                 # regno → [{ n, s, g }], dalla più grande
var finestra: FinestraCasata
var forziere: ForziereCasata
var _alzati := {}                                # regno → i suoi Vessillo
var _adunata_da := 0


## Dopo che il gioco ha creato l'interfaccia.
func aggancia() -> void:
	finestra = FinestraCasata.new()
	finestra.casata = self
	gioco.hud.finestre.aggiungi(finestra)
	forziere = ForziereCasata.new()
	forziere.casata = self
	gioco.hud.finestre.aggiungi(forziere)
	Rete.su("casata", _su_casata)
	Rete.su("cforz", func(m: Dictionary) -> void: forziere.mostra(m))
	Rete.su("cinv", _su_invito)
	Rete.su("adunata", _su_adunata)
	Rete.su("cgrado", _su_grado)
	Rete.su("casate", func(m: Dictionary) -> void:
		casate = m.get("l", {}) if m.get("l") is Dictionary else {}
		_alza())


func ho() -> bool:
	return stato is Dictionary


## Che cosa posso fare (shared/casata.js, RUOLI_CASATA).
func posso(che: String) -> bool:
	return ho() and che in (Dati.gioco.CASATA.ruoli[String(stato.r)].puo as Array)


func grado_ruolo(r: String) -> int:
	return int(Dati.gioco.CASATA.ruoli[r].grado)


func apri_chiudi() -> void:
	if not finestra.visible:
		npc = _ume_vicina()
		Rete.manda({"t": "casata", "a": "info"})
	finestra.inverti()


func manda(m: Dictionary) -> void:
	m["t"] = "casata"
	m["npc"] = npc if npc != 0 else _ume_vicina()
	Rete.manda(m)


func _ume_vicina() -> int:
	if gioco.me == null:
		return 0
	for e: Entita in gioco.ents.values():
		if e.tipo == "n" and String(e.info.get("role", "")) == "registro" and Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() < 8.0:
			return e.id
	return 0


func _process(_dt: float) -> void:
	# ci si è allontanati da Ume: il forziere si chiude, e non si può più fondare né ridisegnare
	if npc == 0 or gioco.me == null:
		return
	var e = gioco.ents.get(npc)
	if e == null or Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() > 9.0:
		npc = 0
		forziere.chiudi()
		finestra.aggiorna()


# ------------------------------------------------------------------ dal server
func _su_casata(m: Dictionary) -> void:
	stato = m.get("c") if m.get("c") is Dictionary else null
	if not ho():
		forziere.chiudi()
	if gioco.me != null:                         # il vessillo in sella segue la casata anche se la si fonda, o cambia, mentre si gioca
		var mia = {"n": stato.n, "s": stato.s, "g": stato.g} if ho() else null
		if JSON.stringify(gioco.me.info.get("cas")) != JSON.stringify(mia):
			gioco.me.info["cas"] = mia
			gioco.me.rifai_vessillo()
	if m.has("npc"):
		npc = int(m.npc)
		gioco.hud.finestre.servizio(m, "Al registro delle casate", finestra, func() -> void:
			finestra.apri()
			finestra.davanti())
	finestra.aggiorna()


func _su_invito(m: Dictionary) -> void:
	var quanti := int(m.get("q", 1))
	Suoni.suona("ui_conferma", -6.0)
	gioco.hud.momenti.chiedi("%s ti vuole nella casata %s (%s)" % [m.da, m.n, "da solo" if quanti == 1 else "in %d" % quanti],
			func() -> void: manda({"a": "rispondi", "ok": true}), func() -> void: manda({"a": "rispondi", "ok": false}), 60.0, "casata")


## Qualcuno ha piantato lo stendardo: si può andare da lui.
func _su_adunata(m: Dictionary) -> void:
	_adunata_da = Time.get_ticks_msec()
	Suoni.suona("esattore_rintocco", -5.0, 1.6)
	gioco.hud.momenti.chiedi("%s ha piantato lo stendardo: %s. Vai?" % [m.n, m.z],
			func() -> void: manda({"a": "vengo", "ok": true}), func() -> void: manda({"a": "vengo", "ok": false}), float(m.get("ms", 40000)) / 1000.0 - 2.0, "adunata")


func _su_grado(m: Dictionary) -> void:
	gioco.hud.momenti.zona("%s, grado %d" % [m.n, int(m.g)], String(m.m))
	Suoni.momento("momento_missione")


# ------------------------------------------------------------------ gli stendardi davanti alle sale
func _alza() -> void:
	if gioco.mondo == null:
		return
	var posti: Array = (Dati.gioco.VILLAGE_LAYOUT.elementi as Array).filter(func(e: Dictionary) -> bool: return String(e.tipo) == "zoccolo")
	for kid: String in Dati.KINGDOMS:
		for v: Vessillo in _alzati.get(kid, []):
			if is_instance_valid(v):
				v.queue_free()
		var l: Array = []
		var mie: Array = casate.get(kid, []) if casate.get(kid) is Array else []
		# la più grande ne ha due dal quinto grado: uno per parte della porta
		var quali: Array = []
		for c: Dictionary in mie:
			quali.append(c)
			if quali.size() == 1 and int(c.g) >= 5 and mie.size() < posti.size():
				quali.append(c)
		for i in mini(quali.size(), posti.size()):
			var p := Dati.nel_villaggio(kid, float(posti[i].x), float(posti[i].z))
			var v := Vessillo.crea(quali[i], "sala")
			v.position = Vector3(p.x, Dati.altezza(p.x, p.y), p.y)
			v.rotation.y = float(Dati.gioco.villaggi[kid].a)
			gioco.mondo.add_child(v)
			l.append(v)
		_alzati[kid] = l


# ------------------------------------------------------------------ trascinare fra borsa e forziere (CasellaS, Sociale)
func accetta(_origine: String, d: Dictionary) -> bool:
	return forziere.visible and String(d.get("eq", "")) == "" and String(d.get("da", "")) in ["", "cas"]


func rilascia_su(su: Sociale.CasellaS, d: Dictionary) -> void:
	if String(d.get("da", "")) == "cas":
		if int(d.i) != su.indice:
			manda({"a": "sposta", "da": int(d.i), "a2": su.indice})
		return
	var inv: Array = gioco.inv.get("inv", [])
	var s = inv[int(d.i)] if int(d.i) < inv.size() else null
	_quanti("Quanti ne metti?", s, func(n: int) -> void: manda({"a": "metti", "i": int(d.i), "n": n, "s": su.indice}))


## Un oggetto del forziere lasciato su una casella vuota della borsa.
func da_altrove(d: Dictionary, su) -> void:
	if su.spazio.is_empty() and forziere.visible:
		_quanti("Quanti ne prendi?", forziere.slot[int(d.i)] if int(d.i) < forziere.slot.size() else null, func(n: int) -> void: manda({"a": "prendi", "s": int(d.i), "n": n, "i": su.indice}))


## Clic destro su un oggetto della borsa mentre il forziere è aperto: ci va. Vero se se n'è occupato.
func destro_inventario(i: int) -> bool:
	if not forziere.visible or not (gioco.inv.get("inv", [])[i] is Dictionary):
		return false
	manda({"a": "metti", "i": i})
	Suoni.suona("ui_scelta")
	return true


func _quanti(titolo: String, s, azione: Callable) -> void:
	gioco.sociale._chiedi_quantita(titolo, int(s.get("n", 1)) if s is Dictionary else 1, azione)


## Dalle prove: `casata apri [pagina]` · `casata manda {json}` · `casata scegli figura scudo campo segno` (il modulo della fondazione)
func copione(p: PackedStringArray) -> void:
	match p[1] if p.size() > 1 else "apri":
		"apri":
			if not finestra.visible:
				apri_chiudi()
			finestra.vai_a(int(p[2]) if p.size() > 2 else 0)
		"manda":
			var m = JSON.parse_string(" ".join(p.slice(2)))
			if m is Dictionary:
				manda(m)
		"scegli": finestra.scegli([int(p[2]), int(p[3]), int(p[4]), int(p[5])], " ".join(p.slice(6)))

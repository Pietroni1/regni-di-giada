class_name MenuRapido
extends Control
## In basso a destra: le finestre del gioco in dieci icone, ognuna col suo tasto nella descrizione. Un punto d'oro col numero
## dice che lì c'è qualcosa da fare: punti da assegnare, missioni da consegnare.

const LATO := 42.0
const PASSO := 45.0
const PER_RIGA := 5

var gioco                                     # Gioco
var voci: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var donna: bool = gioco != null and gioco.me != null and String(gioco.me.info.get("sx", "m")) == "f"
	# due file: sotto quelle che si aprono di continuo, sopra il resto del mondo (in fila tutte e dieci toccavano la barra delle tecniche)
	var tutte := [
			["mappa", "mappa", "Mappa", "I Regni e i Sentieri Lontani."],
			["amici", "amici", "Amici", "Chi è in linea, sussurri e inviti."],
			["casata", "regno", "Casata", "Il nome in tanti: chi c'è, gli impegni della settimana, lo stendardo che chiama."],
			["mestieri", "incudine", "Mestieri", "Erborista, Battiferro, Intagliatore, Conciatore: due a testa. Raccogli, e fai con le tue mani."],
			["imprese", "coppa", "Imprese", "Imprese, titoli e boss del mondo."],
			["personaggio", "donna" if donna else "uomo", "Personaggio", "Statistiche ed equipaggiamento."],
			["inventario", "borsa", "Borsa", "Gli oggetti che porti con te."],
			["abilita", "colpo", "Abilità", "Le tecniche: si imparano, si migliorano, si trascinano sulla barra."],
			["diario", "diario", "Diario", "Missioni e incarichi."],
			["menu", "ingranaggio", "Menu", "Impostazioni, tasti, cambio personaggio, uscita."]]
	size = Vector2(PASSO * PER_RIGA - (PASSO - LATO), PASSO * ceili(float(tutte.size()) / PER_RIGA) - (PASSO - LATO))
	for i in range(tutte.size()):
		var t: Array = tutte[i]
		var v := Voce.new()
		v.azione = t[0]
		v.emblema = t[1]
		v.nome = t[2]
		v.desc = t[3]
		v.gioco = gioco
		v.position = Vector2(i % PER_RIGA, i / PER_RIGA) * PASSO
		add_child(v)
		voci.append(v)


func aggiorna(io: Dictionary) -> void:
	for v: Voce in voci:
		match v.azione:
			"personaggio": v.quanti = int(io.get("sp", 0))
			"abilita": v.quanti = int(io.get("kp", 0)) + Segreti.liberi(io, gioco.classe).size()          # punti da dare, e Segreti da scegliere
			"diario":
				var n := 0
				if gioco.missioni != null:
					for m in gioco.missioni.stato.get("a", []):
						n += int(m.get("ok", 0))
				v.quanti = n


class Voce:
	extends Control
	var gioco
	var azione := ""
	var emblema := ""
	var nome := ""
	var desc := ""
	var quanti := 0:
		set(v):
			if v != quanti:
				quanti = v
				queue_redraw()
	var _sopra := false
	var _giu := false

	func _init() -> void:
		size = Vector2(LATO, LATO)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = " "
		mouse_entered.connect(func() -> void:
			_sopra = true
			Suoni.suona("ui_tocco")
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_sopra = false
			_giu = false
			queue_redraw())

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_giu = true
			elif _giu:
				_giu = false
				if azione == "menu":
					gioco.hud.finestre.apri_chiudi("menu")
				else:
					gioco._azione(azione)
			queue_redraw()
			accept_event()

	func _draw() -> void:
		var rid := get_canvas_item()
		var r := Rect2(Vector2.ZERO, size)
		Stile.d_ombra(rid, r.grow(-3.0), 9.0, Color(0.0, 0.0, 0.02, 0.45) if not _sopra else Color(Stile.ORO, 0.38))
		var s := Stile.d_smussi(r, 7.0)
		Stile.d_riempi(rid, s, Color(0.17, 0.215, 0.46, 0.94) if _sopra else Color(0.080, 0.100, 0.235, 0.86), Color(0.055, 0.075, 0.20, 0.94) if _sopra else Color(0.026, 0.035, 0.095, 0.90))
		Stile.d_linea(rid, s, Stile.ORO_CHIARO if _sopra else Color(Stile.ORO, 0.55), 1.4 if _sopra else 1.1, true)
		var l := 27.0 if not _giu else 24.0
		var a := 1.0 if _sopra else 0.86
		Emblemi.disegna(self, emblema, Rect2(size * 0.5 - Vector2(l, l) * 0.5, Vector2(l, l)), Color(Emblemi.LUCE, a), Color(Emblemi.MEZZO, a), Color(Emblemi.BUIO, a))
		if quanti > 0:
			var c := Vector2(size.x - 6.0, 6.0)
			var t := str(mini(quanti, 99))
			var lt := maxf(16.0, Pezzi.larga(t, 14) + 8.0)
			var q := Rect2(c - Vector2(lt * 0.5, 8.5), Vector2(lt, 17))
			Stile.d_ombra(rid, q, 7.0, Color(1.0, 0.75, 0.25, 0.55))
			Stile.d_riempi(rid, Stile.d_smussi(q, 5.0), Color(1.0, 0.86, 0.48), Color(0.88, 0.58, 0.18))
			draw_string(ThemeDB.fallback_font, Vector2(roundf(c.x - Pezzi.larga(t, 14) * 0.5), roundf(q.position.y + 13.5)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.10, 0.06, 0.02))

	func _make_custom_tooltip(_t: String) -> Object:
		var righe: Array = [desc]
		if quanti > 0:
			righe.append([{"personaggio": "%d punti statistica da assegnare", "abilita": "%d punti abilità da spendere", "diario": "%d missioni da consegnare"}.get(azione, "%d") % quanti, Stile.ORO_CHIARO])
		return Pezzi.descrizione(nome, Stile.ORO_CHIARO, righe, null, 300.0, "tasto " + (Tasti.nome(azione) if azione != "menu" else "Esc"))

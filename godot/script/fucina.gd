class_name Fucina
extends Finestra
## La fucina: il pezzo sull'incudine, quanto diventerebbe forte, quante probabilità ci sono, che cosa costa e che cosa si
## rischia. Il pezzo si lascia cadere qui dalla borsa, o lo si sceglie lì con un clic.
## Sotto, se sull'incudine c'è un'arma leggendaria, il travaso: l'anima di un'altra passa a questa (server/anime.js, onTravaso).

var gioco
var fin                                       # Finestre
var png := 0
var sigillo := false                          # usare un Sigillo del Fabbro
var lamina := false                           # usare una Lamina di Tempra (server/mestieri.js)
var _lama: Button
var _casella: Casella
var _nome: Label
var _salto: Label
var _valori: Label
var _quota: Pezzi.Barra
var _costi: HBoxContainer
var _rischio: Label
var _usa: Button
var _batti: Button
var _smonta: Button
var _esito: Label
var _vuota: Label
var _pieno: VBoxContainer
var _firma := ""
var _lampo := 0.0
var _lampo_c := Color.WHITE
var _travaso: PanelContainer
var _altra: Casella                           # l'arma che si scioglie
var _altra_i := -1
var _detta: Label
var _prezzo: HBoxContainer
var _travasa: Button


func _init() -> void:
	super("fabbro", "Fucina", "incudine", 470)
	posto = Vector2(0.14, 0.42)


func costruisci() -> void:
	var testa := Stile.riga(16)
	corpo.add_child(testa)
	_casella = Incudine.new(92.0)
	_casella.spazio = "weapon"                # vuota mostra una sagoma
	_casella.tooltip_text = "Lascia cadere qui un'arma o un'armatura dalla borsa"
	_casella.finestre = self                  # riceve lei quello che si lascia cadere
	_casella.destro.connect(func(_i: int) -> void:
		fin.scelta = -1
		fin.aggiorna())
	_casella.draw.connect(_scintille)
	testa.add_child(_casella)
	var v := Stile.colonna(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	testa.add_child(v)
	_nome = Stile.scritta("", 22)
	_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_nome)
	_salto = Stile.scritta("", 28, Stile.ORO_CHIARO)
	v.add_child(_salto)
	_valori = Stile.testo("", 16, Stile.TESTO_2)
	v.add_child(_valori)
	_vuota = Stile.testo("Lascia cadere sull'incudine un'arma o un'armatura, oppure sceglila nella borsa.", 17, Stile.TESTO_2)
	v.add_child(_vuota)
	_pieno = Stile.colonna(9)
	corpo.add_child(_pieno)
	_quota = Pezzi.Barra.new(Stile.GIADA, 26, 17)
	_pieno.add_child(_quota)
	_costi = Stile.riga(20)
	_pieno.add_child(_costi)
	_usa = Stile.pulsante("", "Voce", func() -> void:
		sigillo = _usa.button_pressed
		_firma = ""
		aggiorna())
	_usa.toggle_mode = true
	_pieno.add_child(_usa)
	_lama = Stile.pulsante("", "Voce", func() -> void:
		lamina = _lama.button_pressed
		_firma = ""
		aggiorna())
	_lama.toggle_mode = true
	_pieno.add_child(_lama)
	_rischio = Stile.testo("", 16, Stile.TESTO_2, true)
	_pieno.add_child(_rischio)
	_batti = Stile.pulsante("Potenzia", "Grande", func() -> void: batti(sigillo), "ui_conferma")
	_batti.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_batti.custom_minimum_size.x = 230
	_pieno.add_child(_batti)
	_fai_travaso()
	_esito = Stile.scritta("", 19, Stile.ORO_CHIARO, true)
	_esito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_esito.visible = false
	corpo.add_child(_esito)
	piede.add_child(Stile.pulsante("Impara il mestiere", "Piccolo", func() -> void: gioco.raccolta.finestra.di("battiferro")))
	piede.add_child(Stile.molla())
	_smonta = Pezzi.sicuro("Smonta", "Piccolo", "Smonta davvero", func() -> void:
		if fin.scelta >= 0:
			Rete.manda({"t": "salvage", "npc": png, "i": fin.scelta}))
	piede.add_child(_smonta)
	set_process(false)


## L'anima di un'altra arma in questa: si lascia cadere accanto, si legge che cosa cambia, si paga.
func _fai_travaso() -> void:
	_travaso = PanelContainer.new()
	_travaso.theme_type_variation = "Riquadro"
	_travaso.visible = false
	corpo.add_child(_travaso)
	var v := Stile.colonna(7)
	_travaso.add_child(v)
	v.add_child(Stile.scritta("Travasa un'anima", 19, IconeOggetti.colore_rarita(4).lerp(Color.WHITE, 0.25)))
	var h := Stile.riga(12)
	v.add_child(h)
	_altra = Incudine.new(60.0)
	_altra.spazio = "weapon"
	_altra.tooltip_text = "Lascia cadere qui l'arma leggendaria da cui prendere l'anima"
	_altra.finestre = self
	_altra.destro.connect(func(_i: int) -> void:
		_altra_i = -1
		_firma = ""
		aggiorna())
	h.add_child(_altra)
	_detta = Stile.testo("", 16, Stile.TESTO_2)
	_detta.custom_minimum_size.x = 340
	_detta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_detta)
	_prezzo = Stile.riga(20)
	v.add_child(_prezzo)
	_travasa = Pezzi.sicuro("Travasa", "Piccolo", "L'altra si scioglie: davvero?", func() -> void:
		if fin.scelta >= 0 and _altra_i >= 0:
			Rete.manda({"t": "travaso", "npc": png, "i": fin.scelta, "da": _altra_i}))
	_travasa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_travasa)


## Quella da cui si può prendere: leggendaria, con un'anima, dello stesso tipo, e non la stessa.
func _donatrice(i: int, s) -> bool:
	var q = fin.oggetto(i)
	return i != fin.scelta and not Anime.di(q).is_empty() and String(Oggetti.dati(q).get("wt", "")) == String(Oggetti.dati(s).get("wt", "-"))


func _aggiorna_travaso(s) -> void:
	_travaso.visible = s is Dictionary and Oggetti.tipo(s) == "weapon" and int(s.get("r", 0)) >= 4
	if not _travaso.visible:
		_altra_i = -1
		return
	if _altra_i >= 0 and not _donatrice(_altra_i, s):
		_altra_i = -1
	var q = fin.oggetto(_altra_i) if _altra_i >= 0 else null
	_altra.imposta(q)
	var sua := Anime.di(s)
	Finestre.svuota(_prezzo)
	_travasa.disabled = true
	if q == null:
		_detta.text = ("Adesso è %s. " % sua.nome if not sua.is_empty() else "") + "Lascia cadere qui un'altra arma leggendaria dello stesso tipo: la sua anima passa a questa, e lei si scioglie. Le gemme tornano in borsa."
		return
	var a := Anime.di(q)
	_detta.text = "%s diventa %s. %s%s" % [String(Oggetti.dati(s).name), a.nome, "%s va perduta. " % sua.nome if not sua.is_empty() else "", Anime.a_chi(a, gioco)]
	var T: Dictionary = Dati.gioco.TRAVASO          # la formula di `costoTravaso` (shared/anime.js)
	var liv := int(Oggetti.dati(s).get("lvl", 1))
	var costo := roundi(float(T.tael) * liv * liv / 100.0) * 100
	var essenze := 2 if liv >= int(T.due) else 1 if liv >= int(T.una) else 0
	var ho := _quanti(String(T.mat))
	var ricco := int(gioco.io.get("tael", 0)) >= costo
	_prezzo.add_child(Stile.una_riga("Serve:", 17, Stile.TESTO_2))
	var t := Pezzi.Tael.new(costo, 19)
	t.metti(costo, ricco)
	_prezzo.add_child(t)
	if essenze > 0:
		_prezzo.add_child(Stile.una_riga("%s  %d / %d" % [String(Dati.ITEMS[T.mat].name), ho, essenze], 17, Stile.TESTO if ho >= essenze else Oggetti.PEGGIO))
	_travasa.disabled = not ricco or ho < essenze


func mostra(m: Dictionary) -> void:
	png = int(m.npc)
	_altra_i = -1
	_esito.visible = false
	_firma = ""
	if fin.scelta >= 0 and not Oggetti.da_indossare(fin.oggetto(fin.scelta)):
		fin.scelta = -1
	apri()


func batti(con_sigillo: bool) -> void:
	if fin.scelta < 0:
		gioco.hud.avvisa("Scegli prima un pezzo nella borsa", true)
		return
	Rete.manda({"t": "up", "npc": png, "i": fin.scelta, "seal": con_sigillo, "lam": lamina and _quanti("lamina_tempra") > 0})


## Qualcosa è stato lasciato cadere sull'incudine, o accanto.
func rilascia(d: Dictionary, su: Casella) -> void:
	if String(d.get("eq", "")) != "" or d.has("da"):
		gioco.hud.avvisa("Il fabbro lavora solo sui pezzi che hai nella borsa", true)
		return
	var s = fin.oggetto(int(d.i))
	if su == _altra:
		if not _donatrice(int(d.i), fin.oggetto(fin.scelta)):
			gioco.hud.avvisa("Serve un'altra arma leggendaria, dello stesso tipo", true)
			return
		_altra_i = int(d.i)
		Suoni.suona("ui_scelta")
		_firma = ""
		aggiorna()
		return
	if not Oggetti.da_indossare(s):
		gioco.hud.avvisa("Il fabbro lavora solo armi e armature", true)
		return
	fin.scelta = int(d.i)
	_esito.visible = false
	Suoni.suona("ui_scelta")
	fin.aggiorna()


## Il fabbro ha finito.
func esito(m: Dictionary) -> void:
	var nome := String(m.get("name", ""))
	if int(m.get("travaso", 0)) == 1:
		_altra_i = -1
		_scrivi_esito("L'anima è passata: %s adesso è %s" % [nome, String(Anime.di(m).get("nome", ""))], IconeOggetti.colore_rarita(4).lerp(Color.WHITE, 0.2))
	elif int(m.get("salvaged", 0)) == 1:
		_scrivi_esito("%s smontato: %s" % [nome, ", ".join(PackedStringArray(m.get("got", [])))], Stile.TESTO)
	elif m.get("destroyed", false):
		_scrivi_esito("Fallito: %s è andato distrutto" % nome, Oggetti.PEGGIO)
		fin.scelta = -1
	elif m.get("ok", false):
		_scrivi_esito("Riuscito! %s ora è +%d" % [nome, int(m.get("up", 0))], Oggetti.MEGLIO)
	elif m.get("down", false):
		_scrivi_esito("Fallito: il Sigillo salva %s, che scende a +%d" % [nome, int(m.get("up", 0))], Color(1.0, 0.72, 0.40))
	elif m.get("sealUsed", false):
		_scrivi_esito("Fallito: il Sigillo del Fabbro ha salvato il pezzo", Color(1.0, 0.72, 0.40))
	else:
		_scrivi_esito("Fallito, ma il pezzo è intero: la prossima volta sarà più facile", Color(1.0, 0.72, 0.40))
	_firma = ""
	aggiorna()


func _scrivi_esito(t: String, c: Color) -> void:
	_esito.text = t
	_esito.add_theme_color_override("font_color", c)
	_esito.visible = true
	_lampo_c = c
	_lampo = 1.0
	set_process(true)


func _process(dt: float) -> void:
	_lampo = maxf(0.0, _lampo - dt * 1.6)
	_casella.queue_redraw()
	if _lampo <= 0.0:
		set_process(false)


## Le scintille sull'incudine subito dopo il colpo.
func _scintille() -> void:
	if _lampo <= 0.0:
		return
	var r := Rect2(Vector2.ZERO, _casella.size)
	var c := r.get_center()
	var t := 1.0 - _lampo
	Stile.d_ombra(_casella.get_canvas_item(), r.grow(-3.0), 16.0, Color(_lampo_c, 0.75 * _lampo))
	for i in range(14):
		var a := TAU * i / 14.0 + sin(i * 7.3) * 0.3
		var l := r.size.x * (0.42 + t * (0.45 + 0.35 * absf(sin(i * 3.1))))
		var p := c + Vector2.from_angle(a) * l + Vector2(0, t * t * 26.0)
		_casella.draw_line(p, p - Vector2.from_angle(a) * 9.0 * _lampo, Color(_lampo_c.lerp(Color.WHITE, 0.4), _lampo), 2.2, true)


func aggiorna() -> void:
	if not visible or gioco == null:
		return
	var s = fin.oggetto(fin.scelta)
	if not Oggetti.da_indossare(s):
		s = null
	var firma := JSON.stringify([s, _altra_i, fin.oggetto(_altra_i) if _altra_i >= 0 else null, gioco.io.get("tael"), sigillo, lamina, _quanti("lamina_tempra"), _quanti("sigillo_fabbro"), _quanti("minerale_ferro"), _quanti("frammento_obelisco"), _quanti("essenza_celeste")])
	if firma == _firma:
		return
	_firma = firma
	_casella.imposta(s)
	_vuota.visible = s == null
	_nome.visible = s != null
	_salto.visible = s != null
	_valori.visible = s != null
	_pieno.visible = s != null
	_smonta.disabled = s == null
	_aggiorna_travaso(s)
	if s == null:
		return
	var U: Dictionary = Dati.gioco.UPGRADE
	var su := int(s.get("up", 0))
	_nome.text = String(Anime.di(s).get("nome", Oggetti.dati(s).name))
	_nome.add_theme_color_override("font_color", Oggetti.colore(s).lerp(Color.WHITE, 0.18))
	if su >= int(U.max):
		_salto.text = "+%d" % su
		_valori.text = "È al massimo: nessun fabbro può fare di meglio."
		_pieno.visible = false
		return
	_salto.text = "+%d  →  +%d" % [su, su + 1]
	var dopo: Dictionary = (s as Dictionary).duplicate()
	dopo.up = su + 1
	var ora := Oggetti.valori(s)
	var poi := Oggetti.valori(dopo)
	var righe: Array = []
	for k in ["atk", "matk", "def"]:
		if ora.has(k):
			righe.append("%s %d → %d" % [Oggetti.VALORI[k], roundi(ora[k]), roundi(poi[k])])
	_valori.text = "\n".join(PackedStringArray(righe))
	# quante probabilità: i fallimenti di fila aiutano
	var aiuto := mini(int(U.failBonusMax), int(s.get("fs", 0)) * int(U.failBonus))
	var con_lama := int(Dati.gioco.MESTIERI.lamina) if lamina and _quanti("lamina_tempra") > 0 else 0
	var quota := mini(100, int(U.chance[su]) + aiuto + con_lama)
	_quota.colore = Color(0.82, 0.20, 0.17).lerp(Color(0.90, 0.62, 0.20), clampf(quota / 50.0, 0.0, 1.0)) if quota < 50 else Color(0.90, 0.62, 0.20).lerp(Color(0.24, 0.66, 0.42), (quota - 50) / 50.0)
	_quota.metti(quota / 100.0, "Riesce %d volte su 100%s" % [quota, "  (+%d per i tentativi falliti)" % aiuto if aiuto > 0 else ""], true)
	# che cosa serve
	Finestre.svuota(_costi)
	var tael := int(gioco.io.get("tael", 0))
	var costo := int(U.cost[su])
	var basta := tael >= costo
	_costi.add_child(Stile.una_riga("Serve:", 17, Stile.TESTO_2))
	var t := Pezzi.Tael.new(costo, 19)
	t.metti(costo, basta)
	_costi.add_child(t)
	if U.mats[su] is Array:
		var id := String(U.mats[su][0])
		var n := int(U.mats[su][1])
		var ho := _quanti(id)
		basta = basta and ho >= n
		var m := Stile.riga(7)
		var ico := Casella.new(40.0)
		ico.ferma = true
		ico.imposta({"id": id, "n": 1})
		m.add_child(ico)
		var l := Stile.una_riga("%s  %d / %d" % [String(Dati.ITEMS[id].name), ho, n], 17, Stile.TESTO if ho >= n else Oggetti.PEGGIO)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		m.add_child(l)
		_costi.add_child(m)
	# la lamina di un Battiferro
	var lamine := _quanti("lamina_tempra")
	if lamine < 1:
		lamina = false
	_lama.visible = lamine > 0
	_lama.set_pressed_no_signal(lamina)
	_lama.text = "Metti una Lamina di Tempra: +%d%%  (ne hai %d)" % [int(Dati.gioco.MESTIERI.lamina), lamine]
	# che cosa si rischia
	var sigilli := _quanti("sigillo_fabbro")
	var a_rischio := su >= int(U.safeBelow)
	_usa.visible = a_rischio
	_usa.disabled = sigilli < 1
	if sigilli < 1:
		sigillo = false
	_usa.set_pressed_no_signal(sigillo)
	_usa.text = "Proteggi il pezzo con un Sigillo del Fabbro  (ne hai %d)" % sigilli if sigilli > 0 else "Nessun Sigillo del Fabbro per proteggere il pezzo"
	if not a_rischio:
		_rischio.text = "Se fallisce non succede niente al pezzo."
		_rischio.add_theme_color_override("font_color", Oggetti.MEGLIO)
	elif sigillo:
		_rischio.text = "Se fallisce il Sigillo si consuma e il pezzo si salva%s." % (", ma scende di uno" if su >= int(U.downgradeFrom) else "")
		_rischio.add_theme_color_override("font_color", Color(1.0, 0.82, 0.50))
	else:
		_rischio.text = "Se fallisce il pezzo va DISTRUTTO."
		_rischio.add_theme_color_override("font_color", Oggetti.PEGGIO)
	_batti.disabled = not basta


func _quanti(id: String) -> int:
	var n := 0
	for s in gioco.inv.get("inv", []):
		if s is Dictionary and String(s.id) == id:
			n += int(s.get("n", 1))
	return n


## L'incudine riceve un pezzo ma non lo lascia trascinare via: sta sempre nella borsa.
class Incudine:
	extends Casella

	func _get_drag_data(_p: Vector2) -> Variant:
		return null

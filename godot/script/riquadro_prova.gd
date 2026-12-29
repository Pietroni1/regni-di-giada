class_name RiquadroProva
extends Control
## La Prova del Sigillo in corso, a destra sotto la minimappa: nome e sigillo, il tempo, le forze nemiche radunate, il custode,
## gli affissi della settimana. Senza finestra: scritte con l'orlo e barre, come il resto di ciò che sta sul mondo.
## Alla fine della Prova diventa l'esito, col sigillo che sale o scende. Contro un Esattore (incursione.gd) restano il nome dello scontro e il modo di andarsene.
## Il pulsante per uscire si vede sempre, spento; il primo clic chiede, il secondo esce (`Pezzi.sicuro`): in combattimento non si esce per sbaglio.

const LARGA := 300.0

var gioco                                     # Gioco
var _tempo: Pezzi.Barra
var _forze: Pezzi.Barra
var _boss: Pezzi.Barra
var _segni: HBoxContainer
var _esci: Button
var _firma := ""
var _testi := []                              # [x, y, testo, misura, colore, verso, titoli]
var _alto := 0.0
var _via: Button                              # a Prova finita: un clic basta


func _ready() -> void:
	custom_minimum_size = Vector2(LARGA, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_tempo = Pezzi.Barra.new(Stile.GIADA, 10, 15)
	_forze = Pezzi.Barra.new(Color(0.95, 0.70, 0.30), 20, 15)
	_boss = Pezzi.Barra.new(Pezzi.VITA, 20, 15)
	for b in [_tempo, _forze, _boss]:
		add_child(b)
	_segni = HBoxContainer.new()
	_segni.add_theme_constant_override("separation", 6)
	_segni.alignment = BoxContainer.ALIGNMENT_END
	_segni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_segni)
	_esci = Pezzi.sicuro("Abbandona la Prova", "Piccolo", "Sì, esco", func() -> void: Rete.manda({"t": "tleave"}))
	_via = Stile.pulsante("Esci", "Piccolo", func() -> void: Rete.manda({"t": "tleave"}))
	for b in [_esci, _via]:
		add_child(b)


static func _orologio(ms: float) -> String:
	var s := int(maxf(0.0, ms) / 1000.0)
	return "%d:%02d" % [s / 60, s % 60]


## Il pulsante in fondo; quando chiede conferma dice anche che cosa si perde. Torna la quota sotto.
func _uscita(testi: Array, y: float, cosa: String, perde: String) -> float:
	var chiede := _esci.has_meta("sicuro")
	if chiede:
		y += 16.0
		testi.append([LARGA, y, perde, 15, Color(1.0, 0.78, 0.52), 1, false])
		y += 4.0
	else:
		_esci.text = cosa
	_posa_pulsante(_esci, y)
	_esci.modulate.a = 1.0 if chiede or _esci.is_hovered() else 0.55
	return y + 40.0


func _posa_pulsante(b: Button, y: float) -> void:
	b.visible = true
	b.reset_size()
	b.position = Vector2(LARGA - b.size.x, y + 2.0)


func _fine(testi: Array, y: float) -> void:
	_alto = y
	size = Vector2(LARGA, y)
	if str(testi) != str(_testi):
		_testi = testi
		queue_redraw()


## Lo scontro con un Esattore: vita, tempo e avvisi li mostra lui, in mezzo allo schermo.
func _scontro() -> void:
	for b: Control in [_tempo, _forze, _boss, _segni, _via]:
		b.visible = false
	var testi := [[LARGA, 22.0, String(gioco.incursione.dati.nome), 18, Stile.TESTO, 1, true]]
	if gioco.incursione.finita():
		_esci.visible = false                 # c'è già quello grande in mezzo
		_fine(testi, 30.0)
		return
	var altri: bool = not (gioco.gruppo as Dictionary).is_empty()
	_fine(testi, _uscita(testi, 26.0, "Lascia lo scontro", "Gli altri restano dentro senza di te." if altri else "Lo scontro ricomincerà da capo."))


func aggiorna() -> void:
	var p: Dictionary = gioco.prova
	var contro: bool = p.is_empty() and gioco.incursione != null
	visible = contro or not p.is_empty()
	if contro:
		_firma = ""
		_scontro()
		return
	if p.is_empty():
		_firma = ""
		return
	var testi := []
	var y := 22.0
	var nome: String = String(p.get("name", ""))
	if nome == "":
		nome = gioco.nome_zona()
	var sig := "+%d" % int(p.get("kl", 2))
	testi.append([LARGA, y, sig, 26, Stile.ORO_CHIARO, 1, true])
	testi.append([LARGA - Pezzi.larga(sig, 26, Stile.titoli()) - 10.0, y, nome, 18, Stile.TESTO, 1, true])
	y += 20.0
	var variante := String(gioco.cripta.composta.variante.get("nome", "")) if gioco.cripta != null else ""
	if variante != "":
		testi.append([LARGA, y, "Questa settimana: " + variante, 15, Stile.TESTO_2, 1, false])
		y += 20.0
	var corre := p.has("elapsed")
	var fatto := int(p.get("done", 0)) == 1
	_tempo.visible = corre
	_forze.visible = corre and not fatto
	_boss.visible = corre and not fatto
	if corre:
		var limite := maxf(1.0, float(p.limit))
		var va: float = float(p.elapsed) + float(p.get("penalty", 0)) + (0.0 if fatto else float(gioco.ora()) - float(p.get("ricevuto", gioco.ora())))
		var resta: float = limite - va
		var q := clampf(resta / limite, 0.0, 1.0)
		var col := Color(1.0, 0.95, 0.80) if q > 0.25 else (Color(1.0, 0.72, 0.32) if resta > 0.0 else Color(1.0, 0.42, 0.36))
		y += 20.0
		testi.append([LARGA, y, "su " + _orologio(limite), 15, Stile.TESTO_2, 1, false])
		testi.append([LARGA - Pezzi.larga("su " + _orologio(limite), 15) - 8.0, y, _orologio(va), 32, col, 1, true])
		if int(p.get("deaths", 0)) > 0:
			var n := int(p.deaths)
			testi.append([4, y, "%d cadut%s  +%s" % [n, "a" if n == 1 else "e", _orologio(float(p.get("penalty", 0)))], 15, Color(1.0, 0.60, 0.50), -1, false])
		y += 7.0
		_tempo.colore = Stile.GIADA if q > 0.25 else (Color(0.95, 0.60, 0.22) if resta > 0.0 else Pezzi.VITA)
		_tempo.metti(1.0 - q if resta > 0.0 else 1.0)
		_posa(_tempo, y, 10.0)
		y += 18.0
		if not fatto:
			var f := clampf(float(p.forces) / maxf(1.0, float(p.need)), 0.0, 1.0)
			_forze.colore = Color(0.95, 0.70, 0.30) if f < 1.0 else Stile.GIADA
			_forze.destra = "%d%%" % int(f * 100.0)
			_forze.metti(f, "Forze nemiche" if f < 1.0 else "Le forze bastano")
			_posa(_forze, y, 20.0)
			y += 26.0
			var giu := int(p.get("bossDead", 0)) == 1
			_boss.colore = Pezzi.VITA if not giu else Color(0.3, 0.32, 0.4)
			_boss.destra = "sconfitto" if giu else "%d%%" % int(ceil(float(p.boss)))
			_boss.metti(0.0 if giu else float(p.boss) / 100.0, String(p.get("bossName", "Custode")))
			_posa(_boss, y, 20.0)
			y += 28.0
		elif p.get("result") is Dictionary:
			var r: Dictionary = p.result
			var bene: bool = r.get("inTime", false)
			y += 22.0
			testi.append([LARGA, y, "Superata in tempo" if bene else "Tempo scaduto", 24, Stile.GIADA_CHIARA if bene else Stile.BRACE, 1, true])
			y += 24.0
			testi.append([LARGA, y, "Sigillo +%d  →  +%d" % [int(r.get("oldKl", 0)), int(r.get("newKl", 0))], 18, Stile.ORO_CHIARO, 1, false])
			y += 21.0
			testi.append([LARGA, y, "Si esce fra " + _orologio(float(p.get("closeIn", 0)) - (float(gioco.ora()) - float(p.get("ricevuto", gioco.ora())))), 15, Stile.TESTO_2, 1, false])
			y += 12.0
	# affissi e ciò che si è acceso o aperto
	var firma := str(p.get("affixes", [])) + str(p.get("rit", "")) + str(p.get("tes", 0))
	if firma != _firma:
		_firma = firma
		for c in _segni.get_children():
			_segni.remove_child(c)
			c.queue_free()
		if String(p.get("rit", "")) != "":
			_segni.add_child(Segno.new("fuoco", "Braciere del Ritorno", "Chi cade rinasce qui, non più all'ingresso.", Color(1.0, 0.62, 0.28)))
		if int(p.get("tes", 0)) == 1:
			_segni.add_child(Segno.new("scrigno", "Scrigno aperto", "Un pezzo, un'essenza e più tael alla fine della Prova.", Stile.GIADA))
		for a in p.get("affixes", []):
			var d: Dictionary = Dati.gioco.AFFIXES.get(String(a), {})
			if not d.is_empty():
				_segni.add_child(Segno.new(String(a), String(d.name), String(d.get("desc", "")), Color(0.92, 0.42, 0.36)))
	_segni.visible = _segni.get_child_count() > 0
	if _segni.visible:
		var l := _segni.get_combined_minimum_size()
		_segni.position = Vector2(LARGA - l.x, y + 2.0)
		_segni.size = l
		y += l.y + 8.0
	_esci.visible = false
	_via.visible = false
	if fatto:
		_posa_pulsante(_via, y)
		y += 40.0
	else:
		y = _uscita(testi, y, "Abbandona la Prova", "Il sigillo di chi l'ha aperta scende.")
	_fine(testi, y)


## Quanto è alto adesso (0 se non c'è): il promemoria delle missioni sta sotto.
func alto() -> float:
	return _alto if visible else 0.0


func _posa(b: Control, y: float, h: float) -> void:
	b.position = Vector2(0, y)
	b.size = Vector2(LARGA, h)


func _draw() -> void:
	for t in _testi:
		Pezzi.scrivi(self, Vector2(t[0], t[1]), t[2], t[3], t[4], t[5], Stile.titoli() if t[6] else null, 6 if t[6] else -1)


## Un segno tondo con la sua descrizione.
class Segno:
	extends Pezzi.Tondo
	var nome := ""
	var desc := ""

	func _init(i := "", n := "", d := "", c := Stile.ORO) -> void:
		super(i, 34.0, c)
		nome = n
		desc = d
		tooltip_text = n
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _make_custom_tooltip(_t: String) -> Object:
		return Pezzi.descrizione(nome, colore.lerp(Color.WHITE, 0.45), [desc])

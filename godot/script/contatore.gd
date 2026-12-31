class_name Contatore
extends Control
## Contatore dei danni, in basso a destra sopra il menu: quanto fa al secondo ogni giocatore che si vede e le proprie tecniche che
## pesano di più. Si alimenta dagli stessi effetti `hit` che disegnano i numeri di danno: niente messaggi nuovi dal server.
## Compare col primo colpo, si spegne da sé un po' dopo l'ultimo; il tasto del contatore (predefinito N) lo toglie del tutto.
##
## Due viste: «Scontro» (dal primo colpo all'ultimo; si chiude dopo 6 secondi senza colpi) e «Totale» (da quando si è entrati o
## si è azzerato). Clic: cambia vista. Clic destro: azzera.

const PAUSA_MS := 6000.0
const RESTA_MS := 14000.0              # quanto resta a schermo dopo l'ultimo colpo
const RIGHE := 5
const LARGO := 292.0
const TESTA := 24.0
const BARRA := 22.0
const TECNICA := 19.0
const MINIMO := TESTA + BARRA             # la testa e una riga: meno non si accorcia, e il promemoria gliele lascia

var gioco
var vista := "scontro"
var scontro := {"inizio": 0.0, "fine": 0.0, "per": {}}
var totale := {"inizio": 0.0, "fine": 0.0, "attivo": 0.0, "per": {}}
var _ridisegna := 0.0
var _righe := 0                        # quante righe ci stanno: giocatori e tecniche
var _tecniche := 0
var _sopra := false
var _detto := 0.0                      # appena acceso col tasto: si fa vedere anche vuoto, per qualche secondo


func _ready() -> void:
	size = Vector2(LARGO, TESTA)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = " "
	visible = Impostazioni.contatore
	modulate.a = 0.0
	mouse_entered.connect(func() -> void: _sopra = true)
	mouse_exited.connect(func() -> void: _sopra = false)


func _has_point(p: Vector2) -> bool:
	return modulate.a > 0.1 and Rect2(Vector2.ZERO, size).has_point(p)


func _make_custom_tooltip(_t: String) -> Object:
	return Pezzi.descrizione("Contatore dei danni", Stile.ORO_CHIARO, ["Clic: lo scontro o il totale.", "Clic destro: ricomincia da zero."], null, 300.0, "tasto " + Tasti.nome("contatore"))


func apri_chiudi() -> void:
	visible = not visible
	_detto = 5.0 if visible else 0.0
	_ridisegna = 0.0
	Impostazioni.contatore = visible
	Impostazioni.salva()
	Suoni.suona("clic", -10.0)


func azzera() -> void:
	scontro = {"inizio": 0.0, "fine": 0.0, "per": {}}
	totale = {"inizio": 0.0, "fine": 0.0, "attivo": 0.0, "per": {}}
	_ridisegna = 0.0


## Un colpo andato a segno: chi l'ha dato (solo i giocatori contano), quanto e con quale tecnica.
func colpo(chi: Entita, danno: int, tecnica: String) -> void:
	if chi == null or chi.tipo != "p" or danno <= 0:
		return
	var ora: float = gioco.ora()
	if float(scontro.fine) > 0.0 and ora - float(scontro.fine) > PAUSA_MS:
		scontro = {"inizio": ora, "fine": ora, "per": {}}        # scontro nuovo
	if float(scontro.inizio) == 0.0:
		scontro.inizio = ora
	# il tempo «attivo» del totale non conta le pause fra uno scontro e l'altro
	if float(totale.fine) > 0.0:
		totale.attivo = float(totale.attivo) + minf(ora - float(totale.fine), PAUSA_MS * 0.25)
	if float(totale.inizio) == 0.0:
		totale.inizio = ora
	scontro.fine = ora
	totale.fine = ora
	for reg in [scontro, totale]:
		var per: Dictionary = reg.per
		if not per.has(chi.id):
			per[chi.id] = {"nome": chi.nome, "cls": String(chi.info.get("cls", "")), "tot": 0, "tec": {}, "io": chi.io}
		var v: Dictionary = per[chi.id]
		v.tot = int(v.tot) + danno
		if chi.io:
			var k := tecnica if not tecnica.is_empty() else "auto"
			v.tec[k] = int(v.tec.get(k, 0)) + danno


func _secondi(reg: Dictionary) -> float:
	if reg == totale:
		return maxf(1.0, float(totale.attivo) / 1000.0)
	var fine := float(scontro.fine)
	var ora: float = gioco.ora()
	if ora - fine < PAUSA_MS:
		fine = ora                         # scontro in corso: il tempo scorre anche fra un colpo e l'altro
	return maxf(1.0, (fine - float(scontro.inizio)) / 1000.0)


func _process(dt: float) -> void:
	if not visible or gioco == null or gioco.hud == null:
		return
	_detto = maxf(0.0, _detto - dt)
	# c'è mentre si combatte e per un po' dopo; col puntatore sopra resta
	var vivo: bool = float(scontro.fine) > 0.0 and gioco.ora() - float(scontro.fine) < RESTA_MS
	modulate.a = move_toward(modulate.a, 1.0 if vivo or _sopra or _detto > 0.0 else 0.0, dt * 2.5)
	mouse_filter = Control.MOUSE_FILTER_STOP if modulate.a > 0.1 else Control.MOUSE_FILTER_IGNORE
	if modulate.a <= 0.0:
		return
	_ridisegna -= dt
	if _ridisegna <= 0.0:
		_ridisegna = 0.25
		_misura()
		queue_redraw()


## Alto quanto le righe che ha: cresce verso l'alto, il piede sta sopra il menu. Se fra le missioni e il menu c'è poco posto
## si accorcia: prima le tecniche, poi i giocatori.
func _misura() -> void:
	var hud = gioco.hud
	var reg: Dictionary = scontro if vista == "scontro" else totale
	_righe = mini(RIGHE, (reg.per as Dictionary).size())
	_tecniche = mini(4, (_mio(reg).get("tec", {}) as Dictionary).size())
	var piede: float = hud.menu.position.y - 12.0
	var cima: float = hud.minimappa.position.y + hud.minimappa.fondo() + 8.0
	if gioco.missioni != null and gioco.missioni.elenco.visible and gioco.missioni.elenco.modulate.a > 0.0:
		cima = gioco.missioni.elenco.position.y + gioco.missioni.elenco.size.y + 16.0
	while _tecniche > 0 and _alto() > piede - cima:
		_tecniche -= 1
	while _righe > 1 and _alto() > piede - cima:
		_righe -= 1
	size = Vector2(LARGO, _alto())
	position = Vector2(hud.radice.size.x - LARGO - Hud.BORDO, piede - size.y)


func _alto() -> float:
	return TESTA + (_righe * BARRA if _righe > 0 else 22.0) + (8.0 + _tecniche * TECNICA if _tecniche > 0 else 0.0)


func _mio(reg: Dictionary) -> Dictionary:
	for v in (reg.per as Dictionary).values():
		if v.io:
			return v
	return {}


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			vista = "totale" if vista == "scontro" else "scontro"
			Suoni.suona("ui_scelta")
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			azzera()
			Suoni.suona("ui_indietro")
		_ridisegna = 0.0
		accept_event()


static func breve(n: float) -> String:
	if n >= 1000000.0:
		return ("%.1f M" % (n / 1000000.0)).replace(".", ",")
	if n >= 10000.0:
		return "%.0f k" % (n / 1000.0)
	return Pezzi.migliaia(int(n))


func _draw() -> void:
	var rid := get_canvas_item()
	var reg: Dictionary = scontro if vista == "scontro" else totale
	var sec := _secondi(reg)
	Pezzi.ombra_destra(self, Rect2(0.0, 0.0, size.x + Hud.BORDO, size.y), 46.0, 0.46)
	var d := size.x
	var per: Dictionary = reg.per
	Pezzi.scrivi(self, Vector2(2, 16), "Danni", 17, Stile.ORO_CHIARO, -1, Stile.titoli(), 5)
	Pezzi.scrivi(self, Vector2(d, 16), ("scontro  %d:%02d" if vista == "scontro" else "in tutto  %d:%02d") % [int(sec) / 60, int(sec) % 60] if not per.is_empty() else "al secondo", 15, Stile.TESTO_2.lightened(0.2), 1)
	if per.is_empty():
		Pezzi.scrivi(self, Vector2(2, TESTA + 14.0), "Colpisci qualcosa per vedere quanto fai.", 15, Stile.TESTO_2.lightened(0.1), -1)
		return
	var righe: Array = per.values()
	righe.sort_custom(func(a, b): return int(a.tot) > int(b.tot))
	var primo := maxf(1.0, float(righe[0].tot))
	var somma := 0.0
	for v in righe:
		somma += float(v.tot)
	var mio := _mio(reg)
	if _righe > 0 and righe.find(mio) >= _righe:    # chi gioca si vede sempre, anche se è in fondo
		righe[_righe - 1] = mio
	var y := TESTA
	for i in range(mini(_righe, righe.size())):
		var v: Dictionary = righe[i]
		var col := Stile.classe(String(v.cls))
		var r := Rect2(0, y, d, BARRA - 3.0)
		Stile.d_riempi(rid, Stile.d_smussi(r, 3.0), Color(0.03, 0.04, 0.10, 0.72), Color(0.05, 0.06, 0.13, 0.72))
		var pezzo := Pezzi.taglia(Stile.d_smussi(r, 3.0), maxf(4.0, d * float(v.tot) / primo))
		if pezzo.size() > 2:
			Stile.d_riempi(rid, pezzo, Color(col.lightened(0.10), 0.92 if v.io else 0.66), Color(col.darkened(0.45), 0.92 if v.io else 0.66))
		if v.io:
			Stile.d_linea(rid, Stile.d_smussi(r, 3.0), Color(Stile.ORO_CHIARO, 0.75), 1.0, true)
		var a := y + 15.0
		var quota := "%d%%" % int(round(float(v.tot) / somma * 100.0))
		Pezzi.scrivi(self, Vector2(d - 6.0, a), quota, 15, Stile.TESTO_2.lightened(0.35), 1)
		Pezzi.scrivi(self, Vector2(d - 52.0, a), breve(float(v.tot) / sec), 15, Color(1.0, 0.96, 0.84), 1)
		Pezzi.scrivi(self, Vector2(7.0, a), String(v.nome), 15, Color.WHITE, -1)
		y += BARRA
	if mio.is_empty() or int(mio.tot) <= 0:
		return
	# le mie tecniche che pesano di più
	y += 6.0
	var tec: Array = []
	for k in (mio.tec as Dictionary).keys():
		tec.append([k, int(mio.tec[k])])
	tec.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	for i in range(mini(_tecniche, tec.size())):
		var id := String(tec[i][0])
		var nome := "Attacco base" if id == "auto" else "Il drago" if id == "drago" else "Chi scoppia cadendo" if id == "scoppio" else String(Dati.gioco.ANIME.get(id.trim_prefix("anima_"), {}).get("nome", id)) if id.begins_with("anima_") else String(Segreti.tutti().get(id.trim_prefix("segreto_"), {}).get("nome", id)) if id.begins_with("segreto_") else String(Dati.SKILLS.get(id, Dati.BUFFS.get(id, {})).get("name", id))
		var quota := float(tec[i][1]) / float(mio.tot)
		draw_rect(Rect2(d - 136.0, y + 5.5, 86.0, 5.0), Color(0.03, 0.04, 0.10, 0.75))
		draw_rect(Rect2(d - 136.0, y + 5.5, 86.0 * quota, 5.0), Color(Stile.ORO, 0.95))
		Pezzi.scrivi(self, Vector2(7.0, y + 13.0), nome, 15, Stile.TESTO_2.lightened(0.25), -1)
		Pezzi.scrivi(self, Vector2(d - 6.0, y + 13.0), "%d%%" % int(round(quota * 100.0)), 15, Stile.TESTO_2.lightened(0.25), 1)
		y += TECNICA

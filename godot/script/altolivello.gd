class_name AltoLivello
extends Control
## Contenuto per il livello alto (server/altolivello.js): lo stato del boss che si combatte, i boss del mondo sulla minimappa e
## sulla mappa grande, i premi in chat, i titoli. Quello che si legge sta altrove:
##   imprese.gd   boss del mondo, imprese e titoli (tasto delle imprese)      onori.gd   la stagione dell'Arena e i suoi premi
##   quadro_nemico.gd   il riquadro del boss in combattimento
## Messaggi del server: `boss_mondo`, `boss`, `boss_premi`, `imprese`, `impresa`, `onori`. Qui non si decide nulla.

const ROSSO := Color(1.0, 0.36, 0.28)

var gioco
var boss_mondo: Array = []          # ultimo elenco `boss_mondo`
var _boss_ricevuto := 0.0           # quando è arrivato: da lì corre il conto alla rovescia
var stato_boss: Dictionary = {}     # ultimo messaggio `boss` (combattimento in corso)
var _stato_t := 0.0
var _stato_qui := Vector2.ZERO        # dov'era chi gioca quando è arrivato: chi se ne va (o esce dall'arena) non si porta dietro la barra
var libro: LibroImprese
var onori: OnoriArena
var ultime_imprese: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Rete.su("boss_mondo", _su_boss_mondo)
	Rete.su("boss", func(m: Dictionary) -> void:
		stato_boss = m
		_stato_t = gioco.ora()
		if gioco.me != null:
			_stato_qui = Vector2(gioco.me.x, gioco.me.z))
	Rete.su("boss_premi", _su_premi)
	Rete.su("imprese", func(m: Dictionary) -> void:
		ultime_imprese = m
		libro.riempi())
	Rete.su("impresa", func(_m: Dictionary) -> void:       # il testo arriva come avviso: qui il suono e la finestra aggiornata
		Suoni.momento("momento_livello")
		if libro.visible:
			Rete.manda({"t": "alto", "a": "imprese"}))
	Rete.su("onori", func(m: Dictionary) -> void: gioco.hud.finestre.servizio(m, "Agli onori dell'Arena", onori, onori.mostra.bind(m)))


## Da chiamare dopo che il gioco ha creato l'interfaccia: finestre e segni sulla minimappa.
func aggancia() -> void:
	libro = LibroImprese.new()
	libro.alto = self
	gioco.hud.finestre.aggiungi(libro)
	onori = OnoriArena.new()
	gioco.hud.finestre.aggiungi(onori)
	gioco.hud.minimappa.draw.connect(_disegna_minimappa)


func apri_imprese() -> void:
	libro.inverti()


# ------------------------------------------------------------------ messaggi
func _su_boss_mondo(m: Dictionary) -> void:
	if boss_mondo.is_empty() and ultime_imprese.is_empty():
		Rete.manda({"t": "alto", "a": "imprese"})           # all'ingresso: titolo mostrato e imprese
	boss_mondo = m.get("l", [])
	_boss_ricevuto = gioco.ora()
	libro.riempi()


func _su_premi(m: Dictionary) -> void:
	gioco.hud.riga_chat("Bottino di %s:" % String(m.get("n", "boss")), Hud.ORO)
	for voce in m.get("got", []):
		var nome := String(voce)
		var q := nome.rfind(" x")
		var base := nome.substr(0, q) if q > 0 else nome
		var par := base.rfind(" (")
		if par > 0:
			base = base.substr(0, par)
		var id_ogg := IconeOggetti.id_da_nome(base)
		if id_ogg == "" and nome.ends_with("tael"):
			id_ogg = "tael"
		var rr := IconeOggetti.rarita(id_ogg) if id_ogg != "" and id_ogg != "tael" else 0
		for r in range(Dati.gioco.RARITIES.size()):
			if nome.ends_with("(%s)" % String(Dati.gioco.RARITIES[r].name)):
				rr = r
		gioco.hud.riga_chat_oggetto("  " + nome, Hud.ORO if id_ogg == "tael" else IconeOggetti.colore_rarita(rr), id_ogg, rr)
	Suoni.suona("moneta", -4.0)          # la vittoria la suona regia_musicale.gd


# ------------------------------------------------------------------ boss del mondo
## Quanto manca, detto come si legge in fretta: «1 h 02 min», «12 min», «0:45».
static func tempo(ms: float) -> String:
	var s := int(maxf(0.0, ms) / 1000.0)
	if s >= 86400 * 2:
		return "%d giorni" % (s / 86400)
	if s >= 3600:
		return "%d h %02d min" % [s / 3600, (s % 3600) / 60]
	return "%d min" % ceili(s / 60.0) if s >= 600 else "%d:%02d" % [s / 60, s % 60]


## «fra 12 min», «a momenti».
static func fra(ms: float) -> String:
	return "fra " + tempo(ms) if ms > 2000.0 else "a momenti"


## I boss del mondo adesso: [ { id, p: Vector2, n, vivo, tra (ms), liv, hp } ]
func segni_boss() -> Array:
	var out: Array = []
	var trascorso: float = gioco.ora() - _boss_ricevuto if gioco != null else 0.0
	for b in boss_mondo:
		out.append({"id": String(b.id), "p": Vector2(float(b.x), float(b.z)), "n": String(b.n), "vivo": int(b.vivo) == 1, "tra": maxf(0.0, float(b.tra) - trascorso), "liv": int(b.liv), "hp": int(b.hp)})
	return out


## Sulla mappa grande: la corona del boss, chi è, e quanto manca o quanta vita ha.
func disegna_mappa(v: MappaGrande.Veduta, e: Pezzi.Etichette) -> void:
	var bat := 2.5 * sin(Time.get_ticks_msec() * 0.005)
	for b in segni_boss():
		var p = v.punto(b.p.x, b.p.y)
		if p == null:
			continue
		e.tieni(p, 13.0)
		var col := ROSSO if b.vivo else Color(0.82, 0.70, 0.62)
		v.draw_circle(p, 13.0, Color(0.01, 0.015, 0.05, 0.9), true, -1.0, true)
		v.draw_circle(p, 11.6, Color(0.42, 0.06, 0.07) if b.vivo else Color(0.15, 0.13, 0.17), true, -1.0, true)
		v.draw_arc(p, 11.4, 0.0, TAU, 36, col, 1.6, true)
		if b.vivo:
			v.draw_arc(p, 17.0 + bat, 0.0, TAU, 36, Color(ROSSO, 0.85), 2.0, true)
		Pezzi.rango(v, p, 7.0, 2, Color(1.0, 0.78, 0.44) if b.vivo else Color(0.62, 0.56, 0.52))
		var nome := String(b.n)
		var detto := "si è destato: %d%%" % int(b.hp) if b.vivo else "livello %d  ·  %s" % [int(b.liv), fra(b.tra)]
		e.metti(v, p, [[nome, 17, Color(1.0, 0.66, 0.56) if b.vivo else Color(0.95, 0.86, 0.80), true], [detto, 15, Color(1.0, 0.80, 0.70) if b.vivo else Stile.TESTO_2, false]], 15.0, b.vivo)


func _disegna_minimappa() -> void:
	if gioco == null or gioco.me == null or gioco._dentro:
		return
	var mm: Control = gioco.hud.minimappa
	var r := mm.size.x * 0.5
	var c := Vector2(r, r)
	var io := Vector2(gioco.me.x, gioco.me.z)
	for b in segni_boss():
		if not b.vivo or (b.p - io).length() > 400.0:
			continue
		var rel: Vector2 = (b.p - io) * (r / Minimappa.METRI)
		if rel.length() < r - 10.0:
			mm.draw_circle(c + rel, 9.0, Color(0.01, 0.015, 0.05, 0.9), true, -1.0, true)
			mm.draw_circle(c + rel, 7.8, Color(0.55, 0.08, 0.08), true, -1.0, true)
			Pezzi.rango(mm, c + rel, 5.0, 2, Color(1.0, 0.78, 0.44))
		else:
			Minimappa.punta(mm, c + rel.normalized() * (r - 10.0), rel.normalized(), ROSSO)


## Il proprio titolo (arriva con le imprese: il server non rimanda le proprie informazioni). Lo scrive targhette.gd.
func titolo_mio() -> String:
	return String(ultime_imprese.get("tit", ""))


## Lo stato del boss che si sta combattendo, {} se non c'è: resta finché è vicino e vivo, fino a 20 s dall'ultimo messaggio (il
## server lo manda solo mentre combatte). Lo mostra hud.gd nel suo riquadro.
func boss_vicino() -> Dictionary:
	if stato_boss.is_empty() or gioco == null or gioco.me == null or gioco.ora() - _stato_t > 20000.0 or int(stato_boss.get("hp", 0)) <= 0:
		return {}
	var e = gioco.ents.get(int(stato_boss.get("id", 0)))
	if e != null and is_instance_valid(e):
		if e.morto or e.hp <= 0.0 or Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() > 90.0:
			return {}
		stato_boss["hp"] = e.hp
	elif Vector2(gioco.me.x, gioco.me.z).distance_to(_stato_qui) > 90.0:
		return {}
	return stato_boss

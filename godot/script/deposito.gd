class_name Deposito
extends Finestra
## Il deposito della Cassiera: 48 caselle comuni a tutti i personaggi dell'account. Si apre con la borsa accanto e si chiude da
## sé allontanandosi.

const CASELLE := 48

var gioco
var sociale                                   # Sociale
var png := 0
var slot: Array = []
var caselle: Array = []
var _posti: Label


func _init() -> void:
	super("deposito", "Deposito", "forziere", 470)
	posto = Vector2(0.10, 0.45)


func costruisci() -> void:
	var g := GridContainer.new()
	g.columns = 8
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 5)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	corpo.add_child(g)
	for i in range(CASELLE):
		var c := Sociale.CasellaS.new()
		c.indice = i
		c.origine = "dep"
		c.proprietario = sociale
		c.azione = func() -> String: return "Clic destro: riprendilo"
		c.destro.connect(sociale._destro_deposito)
		g.add_child(c)
		caselle.append(c)
	corpo.add_child(Stile.testo("Lo stesso per tutti i tuoi personaggi. Trascina, o clic destro per spostare fra borsa e deposito.", 16, Stile.TESTO_3, true))
	_posti = Stile.una_riga("", 16, Stile.TESTO_3)
	piede.add_child(_posti)
	piede.add_child(Stile.molla())
	piede.add_child(Stile.pulsante("Ordina", "Piccolo", func() -> void: Rete.manda({"t": "dep", "a": "ordina", "npc": png})))
	chiusa.connect(func() -> void: png = 0)


func mostra(m: Dictionary) -> void:
	slot = m.get("slots", [])
	png = int(m.get("npc", 0))
	var pieni := 0
	for i in range(CASELLE):
		var s = slot[i] if i < slot.size() else null
		if s is Dictionary:
			pieni += 1
		(caselle[i] as Casella).imposta(s)
	_posti.text = "%d / %d" % [pieni, CASELLE]
	_posti.add_theme_color_override("font_color", Oggetti.PEGGIO if pieni >= CASELLE else Stile.TESTO_3)
	apri()

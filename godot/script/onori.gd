class_name OnoriArena
extends Finestra
## L'Araldo dell'Arena: la stagione della settimana (la propria posizione, la classifica, chi ha vinto l'ultima) e quello che si
## prende con l'onore.

const PODIO := [Color(1.0, 0.84, 0.40), Color(0.82, 0.87, 0.96), Color(0.90, 0.60, 0.36)]

var gioco
var png := 0
var _sinistra: VBoxContainer
var _destra: VBoxContainer
var _fine_ms := 0.0
var _conto: Label
var _t := 0.0


func _init() -> void:
	super("onori", "Onori dell'Arena", "coppa", 830)
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	var due := Stile.riga(16)
	corpo.add_child(due)
	_sinistra = Stile.colonna(7)
	_sinistra.custom_minimum_size.x = 380
	due.add_child(_sinistra)
	_destra = Stile.colonna(6)
	_destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	due.add_child(_destra)
	piede.add_child(Stile.una_riga("Le porte dell'Arena sono sicure: fuori di lì chiunque può colpirti.", 15, Stile.TESTO_3))
	piede.add_child(Stile.molla())
	piede.add_child(Stile.pulsante("Viaggia…", "Piccolo", func() -> void: gioco.viaggi.sentieri.apri()))


func mostra(m: Dictionary) -> void:
	png = int(m.get("npc", 0))
	_fine_ms = gioco.ora() + float(m.get("fine", 0))
	_stagione(m)
	_premi(m)
	apri()


func _stagione(m: Dictionary) -> void:
	var v := _sinistra
	Finestre.svuota(v)
	var io: Dictionary = m.get("io", {})
	var pos := int(io.get("pos", 0))
	var p := PanelContainer.new()
	p.theme_type_variation = "Riquadro"
	v.add_child(p)
	var h := Stile.riga(14)
	p.add_child(h)
	var q := Stile.colonna(-2)
	q.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(q)
	q.add_child(Stile.titolo("%d°" % pos if pos > 0 else "—", 46))
	var t := Stile.colonna(1)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(t)
	if pos > 0:
		t.add_child(Stile.scritta("%d punti" % int(io.p), 22, Stile.ORO_CHIARO))
		t.add_child(Stile.testo("%d abbattuti  ·  %d cadute  ·  serie migliore %d" % [int(io.u), int(io.m), int(io.b)], 15, Stile.TESTO_2))
	else:
		t.add_child(Stile.scritta("Non sei in classifica", 20, Stile.TESTO))
		t.add_child(Stile.testo("Basta abbattere un avversario nell'Arena.", 15, Stile.TESTO_2))
	_conto = Stile.testo("", 15, Stile.TESTO_3)
	t.add_child(_conto)
	_scrivi_conto()
	var capo := Pezzi.capitolo("La classifica della settimana")
	capo.add_child(Stile.una_riga("abbattuti / cadute    punti", 15, Stile.TESTO_3))
	v.add_child(capo)
	var cl: Array = m.get("cl", [])
	if cl.is_empty():
		v.add_child(Stile.testo("Nessuno ha ancora combattuto. Il primo posto è libero.", 16, Stile.TESTO_2))
	for i in range(cl.size()):
		v.add_child(_riga(i + 1, cl[i], gioco.me != null and String(cl[i].n) == gioco.me.nome))
	v.add_child(Stile.molla())
	var camp: Array = m.get("campioni", [])
	if not camp.is_empty():
		var r := Stile.riga(8)
		v.add_child(r)
		r.add_child(Pezzi.Tondo.new("tiranno", 28.0, Stile.ORO))
		var l := Stile.testo("%s la stagione scorsa: %s" % ["Ha vinto" if camp.size() == 1 else "Hanno vinto", ", ".join(PackedStringArray(camp))], 16, Color(1.0, 0.88, 0.52))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(l)


func _riga(posto_n: int, r: Dictionary, mio: bool) -> Control:
	var p := PanelContainer.new()
	var st := Stile.Riquadro.new(5.0)
	st.content_margin_left = 10
	st.content_margin_right = 12
	if mio:
		st.accento = Color(Stile.GIADA, 0.35)
		st.filo = Color(Stile.GIADA, 0.8)
	p.add_theme_stylebox_override("panel", st)
	var h := Stile.riga(9)
	p.add_child(h)
	var n := Stile.scritta(str(posto_n), 20, PODIO[posto_n - 1] if posto_n <= 3 else Stile.TESTO_2, true)
	n.custom_minimum_size.x = 22
	h.add_child(n)
	h.add_child(Pezzi.Tondo.new(String(r.get("kd", "")), 26.0, Stile.regno(String(r.get("kd", "")))))
	var nome := Stile.una_riga(String(r.n), 17, Stile.regno(String(r.get("kd", "")), true) if not mio else Color.WHITE)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nome)
	h.add_child(Stile.una_riga("%d / %d" % [int(r.u), int(r.m)], 15, Stile.TESTO_3))
	var pt := Stile.una_riga("%d" % int(r.p), 18, Stile.ORO_CHIARO)
	pt.custom_minimum_size.x = 44
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(pt)
	return p


func _premi(m: Dictionary) -> void:
	var v := _destra
	Finestre.svuota(v)
	var onore := int(m.get("onore", 0))
	var testa := Pezzi.capitolo("Quello che vale l'onore")
	testa.add_child(Stile.una_riga("ne hai", 15, Stile.TESTO_2))
	testa.add_child(Stile.scritta(Pezzi.migliaia(onore), 24, Stile.ORO_CHIARO))
	v.add_child(testa)
	for x in m.get("negozio", []):
		v.add_child(_premio(x, onore))
	v.add_child(Stile.molla())
	v.add_child(Stile.testo("Ogni avversario abbattuto vale 10 punti, di più in serie o se ne spezzi una. A fine settimana i primi tre ricevono onore e tael, chi vince anche il titolo «%s»." % LibroImprese.nome_titolo("campione_loto"), 15, Stile.TESTO_3))


func _premio(x: Dictionary, onore: int) -> Control:
	var p := PanelContainer.new()
	var st := Stile.Riquadro.new(6.0)
	p.add_theme_stylebox_override("panel", st)
	var h := Stile.riga(10)
	p.add_child(h)
	var nome := ""
	var col := Stile.TESTO
	if String(x.get("titolo", "")) != "":
		h.add_child(Pezzi.Tondo.new("coppa", 38.0, LibroImprese.colore_titolo(String(x.titolo))))
		nome = LibroImprese.nome_titolo(String(x.titolo))
		col = LibroImprese.colore_titolo(String(x.titolo))
	elif int(x.get("tael", 0)) > 0:
		h.add_child(Pezzi.Tondo.new("moneta", 38.0, Stile.ORO))
		nome = "%s tael" % Pezzi.migliaia(int(x.tael))
	else:
		h.add_child(LibroImprese.Cosa.new({"id": String(x.id)}, 38.0))
		nome = String(Dati.ITEMS.get(String(x.id), {}).get("name", x.id))
		if int(x.get("n", 1)) > 1:
			nome += "  ×%d" % int(x.n)
	var l := Stile.colonna(-1)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(l)
	l.add_child(Stile.testo(nome, 16, col, false, 1))
	if String(x.get("titolo", "")) != "":
		l.add_child(Stile.testo("Titolo da portare sopra il nome", 15, Stile.TESTO_3, false, 1))
	var gia := int(x.get("ha", 0)) == 1
	var costo := int(x.costo)
	if not gia:
		h.add_child(Stile.una_riga(Pezzi.migliaia(costo), 18, Stile.ORO_CHIARO if onore >= costo else Oggetti.PEGGIO))
	var i_v := int(x.i)
	var b := Stile.pulsante("Tuo" if gia else "Prendi", "Piccolo", func() -> void: Rete.manda({"t": "alto", "a": "compra", "npc": png, "i": i_v}), "moneta")
	b.disabled = gia or onore < costo
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = 76
	h.add_child(b)
	return p


func _scrivi_conto() -> void:
	if _conto != null and is_instance_valid(_conto):
		_conto.text = "La stagione finisce fra " + AltoLivello.tempo(_fine_ms - float(gioco.ora()))


func _process(dt: float) -> void:
	if not visible:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 1.0
	_scrivi_conto()
	if png != 0:                                    # allontanandosi dall'Araldo si chiude
		var n = gioco.ents.get(png)
		if n == null or Vector2(n.x - gioco.me.x, n.z - gioco.me.z).length() > 10.0:
			chiudi()

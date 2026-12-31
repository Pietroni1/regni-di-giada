class_name Oggetti
extends RefCounted
## Che cosa si dice di un oggetto, uguale dappertutto (borsa, negozio, fabbro, scambio, chat): nome, valori veri con
## potenziamento e rarità, confronto con quello che si indossa, se lo si può usare, la scheda con l'icona.
##   Oggetti.scheda(s, "Clic destro: indossa")     il contenuto della descrizione, da restituire in `_make_custom_tooltip`
##   Oggetti.impedimento(s)                        "" se si può usare, sennò perché no
## `s` è l'oggetto come lo manda il server: { id, n quantità, up potenziamento, r rarità, b bonus [[stat, valore]], s incavi }.

const DA_INDOSSARE := ["weapon", "head", "body", "feet"]
const VALORI := {"atk": "Attacco", "matk": "Attacco magico", "def": "Difesa", "speed": "Velocità"}
const MEGLIO := Color(0.50, 0.93, 0.55)
const PEGGIO := Color(1.0, 0.52, 0.45)
const TIPI := {"potion": "Pozione", "scroll": "Pergamena", "material": "Materiale", "gem": "Gemma", "mod": "Per il fabbro", "seal": "Per il fabbro", "book": "Tomo", "key": "Sigillo", "dono": "Fatto a mano"}

static var gioco = null                          # Gioco: per il confronto con quello che si indossa (lo mette finestre.gd)


static func dati(s) -> Dictionary:
	return Dati.ITEMS.get(String(s.id), {}) if s is Dictionary and s.has("id") else {}


static func tipo(s) -> String:
	return String(dati(s).get("type", ""))


static func da_indossare(s) -> bool:
	return tipo(s) in DA_INDOSSARE


static func rarita(s) -> int:
	return IconeOggetti.rarita(String(s.id), s)


static func colore(s) -> Color:
	return IconeOggetti.colore_rarita(rarita(s))


## Le armi leggendarie hanno un nome loro (Anime.di): quello comune va sotto.
static func nome(s) -> String:
	var n := String(Anime.di(s).get("nome", dati(s).get("name", "")))
	return "%s +%d" % [n, int(s.get("up", 0))] if int(s.get("up", 0)) > 0 else n


## «Spada», «Armatura»… e la classe che la porta non serve: lo dice l'impedimento.
static func genere(s) -> String:
	var it := dati(s)
	var t := String(it.get("type", ""))
	if t == "weapon":
		return String(Dati.gioco.WEAPON_TYPES.get(String(it.get("wt", "")), {}).get("name", "Arma"))
	if t in DA_INDOSSARE:
		return String(Dati.gioco.EQUIP_NAMES[t])
	return String(TIPI.get(t, ""))


## Valori effettivi di un pezzo (potenziamento e rarità), come `recalc` nel server.
static func valori(s) -> Dictionary:
	var out := {}
	var it := dati(s)
	if it.is_empty():
		return out
	var up := int(s.get("up", 0))
	var molt := float(Dati.gioco.RARITIES[clampi(int(s.get("r", 0)), 0, 4)].get("mult", 1.0))
	var arma := String(it.get("type", "")) == "weapon"
	for k in ["atk", "matk", "def"]:
		if float(it.get(k, 0)) > 0.0:
			var b := float(it[k])
			out[k] = (roundf(b * (1.0 + 0.12 * up) + up * 2) if arma else roundf(b * (1.0 + 0.1 * up) + up)) * molt
	if it.has("speed"):
		out["speed"] = float(it.speed)
	return out


## Perché non lo si può indossare o usare ("" = si può).
static func impedimento(s) -> String:
	if gioco == null or not is_instance_valid(gioco):
		return ""
	var it := dati(s)
	if String(it.get("type", "")) == "weapon" and not (Dati.CLASSES.get(gioco.classe, {}).get("weapons", []) as Array).has(String(it.get("wt", ""))):
		return "La tua classe non la usa"
	if da_indossare(s) and int(it.get("lvl", 1)) > int(gioco.io.get("lvl", 1)):
		return "Serve il livello %d" % int(it.lvl)
	return ""


## Il pezzo che si indossa al posto di questo (null se non c'è, o se è proprio questo).
static func indossato(s):
	if gioco == null or not is_instance_valid(gioco) or not da_indossare(s):
		return null
	var e = (gioco.inv.get("eq", {}) as Dictionary).get(tipo(s))
	return null if not (e is Dictionary) or is_same(e, s) else e


static func e_indossato(s) -> bool:
	if gioco == null or not is_instance_valid(gioco) or not da_indossare(s):
		return false
	return is_same((gioco.inv.get("eq", {}) as Dictionary).get(tipo(s)), s)


## Quanto cambia rispetto a quello che si indossa: { atk: +12, … } (vuoto se non si può confrontare).
static func differenze(s) -> Dictionary:
	var out := {}
	if not da_indossare(s) or e_indossato(s) or gioco == null or not is_instance_valid(gioco):
		return out
	if tipo(s) == "weapon" and impedimento(s).begins_with("La tua classe"):
		return out
	var mio := valori(s)
	var suo := valori(indossato(s)) if indossato(s) != null else {}
	for k in VALORI:
		if mio.has(k) or suo.has(k):
			out[k] = roundi(float(mio.get(k, 0.0)) - float(suo.get(k, 0.0)))
	return out


## Meglio (1), peggio (−1) o uguale (0) di quello che si indossa, a colpo d'occhio: conta il valore che cambia di più.
static func confronto(s) -> int:
	var somma := 0
	var d := differenze(s)
	for k in d:
		somma += int(d[k])
	return signi(somma)


## Quanto lo paga un mercante (la pila intera), come `onSell` nel server.
static func ricavo(s) -> int:
	var it := dati(s)
	if String(it.get("type", "")) == "key":
		return 0
	# fatto su misura, o comprato dai forestieri: il mercante lo paga poco (`nv`, shared/mercato.js)
	return int(floorf(float(it.get("price", 0)) / 5.0 * (1.0 + int(s.get("up", 0)) * 0.5) * (1.0 + int(s.get("r", 0)) * 0.6) * (float(Dati.gioco.MERCATO.poco) if int(s.get("nv", 0)) == 1 else 1.0))) * int(s.get("n", 1))


## Un bonus come si legge: «+12 Forza», «+2,5% Critico».
static func bonus(b) -> String:
	var k := String(b[0]) if b is Array else String(b.get("s", b.get("stat", "")))
	var v := float(b[1]) if b is Array else float(b.get("v", 0))
	var bs: Dictionary = Dati.gioco.BONUS_STATS.get(k, {})
	if bs.is_empty():
		return ""
	return "+%s  %s" % [str(roundi(v)) if bs.get("flat", false) else String.num(v, 1).trim_suffix(".0").replace(".", ",") + "%", bs.name]


## Che cosa dà una gemma: la parte fra i due punti e il punto della sua descrizione («Attacco +4%»).
static func effetto_gemma(id: String) -> String:
	var d := String(Dati.ITEMS.get(id, {}).get("desc", ""))
	return d.get_slice(": ", 1).get_slice(". ", 0) if d.contains(": ") else ""


# ------------------------------------------------------------------ la scheda
## La descrizione: icona, nome nel colore della rarità, valori col confronto, bonus, incavi, che cosa farne.
static func scheda(s, azione := "", prezzo := true) -> Control:
	var it := dati(s)
	if it.is_empty():
		return null
	var col := colore(s).lerp(Color.WHITE, 0.18)
	var h := Stile.riga(13)
	var vista := IconeOggetti.Vista.new(String(s.id), 64.0, rarita(s), int(s.get("up", 0)))
	vista.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(vista)
	var v := Stile.colonna(5)
	v.custom_minimum_size = Vector2(290, 0)
	h.add_child(v)
	var n := Stile.scritta(nome(s), 22, col)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size.x = 290
	v.add_child(n)
	var anima := Anime.di(s)
	var sotto: Array = [] if anima.is_empty() else [String(it.name)]
	if da_indossare(s) or rarita(s) > 0:
		sotto.append(IconeOggetti.nome_rarita(rarita(s)))
	if it.get("unico", false):
		sotto.append("pezzo unico")
	if genere(s) != "":
		sotto.append(genere(s))
	if da_indossare(s):
		sotto.append("livello %d" % int(it.get("lvl", 1)))
	if e_indossato(s):
		sotto.append("lo indossi")
	if not sotto.is_empty():
		v.add_child(Stile.una_riga("  ·  ".join(PackedStringArray(sotto)), 15, Stile.TESTO_3))
	var no := impedimento(s)
	if no != "":
		v.add_child(Stile.una_riga(no, 16, PEGGIO))
	# valori: il numero grande, il nome, quanto cambia
	var mio := valori(s)
	var diff := differenze(s)
	if not mio.is_empty():
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 9)
		g.add_theme_constant_override("v_separation", 0)
		v.add_child(g)
		for k in VALORI:
			if not mio.has(k) and int(diff.get(k, 0)) == 0:
				continue
			var num := Stile.scritta("%d%s" % [roundi(float(mio.get(k, 0.0))), "%" if k == "speed" else ""], 23, Color(1.0, 0.98, 0.92))
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			num.custom_minimum_size.x = 44
			g.add_child(num)
			var et := Stile.una_riga(VALORI[k], 16, Stile.TESTO_2)
			et.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			g.add_child(et)
			var d := int(diff.get(k, 0))
			var de := Stile.una_riga("" if d == 0 else "%s %d" % ["▲" if d > 0 else "▼", absi(d)], 16, MEGLIO if d > 0 else PEGGIO)
			de.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			g.add_child(de)
	for b in s.get("b", []):
		var t := bonus(b)
		if t != "":
			v.add_child(_segnata(t, Stile.GIADA_CHIARA))
	if s.get("s") is Array:
		for gemma in s.s:
			if gemma == null:
				v.add_child(_segnata("Incavo libero", Stile.TESTO_3, true))
			else:
				var gi: Dictionary = Dati.ITEMS.get(String(gemma), {})
				v.add_child(_segnata("%s:  %s" % [gi.get("name", gemma), effetto_gemma(String(gemma))], IconeOggetti.colore_oggetto(gi).lerp(Color.WHITE, 0.45)))
	if it.get("dono") is Array:                  # i pezzi unici degli Esattori: il nome del loro potere e che cosa fa
		v.add_child(Stile.scritta(String(it.dono[0]), 19, Stile.ORO if "ORO" in Stile else Color(1.0, 0.80, 0.42)))
		var dn := Stile.testo(String(it.dono[1]), 16, Color(1.0, 0.90, 0.70))
		dn.custom_minimum_size.x = 290
		v.add_child(dn)
	if not anima.is_empty():
		v.add_child(_anima(anima))
	if s.get("mk") != null:                       # un pezzo su misura: chi l'ha fatto (server/mestieri.js)
		v.add_child(_segnata("Fatto da %s" % String(s.mk), Raccolta.COLORE))
	if it.has("desc"):
		var d := Stile.testo(String(it.desc), 16, Stile.TESTO_2)
		d.custom_minimum_size.x = 290
		v.add_child(d)
	if da_indossare(s) and indossato(s) != null and no == "":
		var suo = indossato(s)
		v.add_child(Stile.una_riga("Ora indossi: %s" % nome(suo), 15, Stile.TESTO_3))
	if prezzo and ricavo(s) > 0:
		var m := Pezzi.Tael.new(ricavo(s), 15)
		m.scritta.add_theme_color_override("font_color", Stile.TESTO_3)
		m.dopo = "  dal mercante"
		m.metti(ricavo(s))
		v.add_child(m)
	if azione != "":
		v.add_child(Stile.una_riga(azione, 15, Stile.GIADA_CHIARA))
	return h


## L'anima di un'arma leggendaria: la tecnica che cambia, con la sua icona, che cosa le succede, e la riga della storia.
static func _anima(a: Dictionary) -> Control:
	var col := IconeOggetti.colore_rarita(4)
	var fuori := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(col.darkened(0.80), 0.55)
	st.border_color = Color(col, 0.75)
	st.border_width_left = 3
	st.set_content_margin_all(9)
	st.content_margin_left = 12
	fuori.add_theme_stylebox_override("panel", st)
	var v := Stile.colonna(5)
	fuori.add_child(v)
	var testa := Stile.riga(9)
	v.add_child(testa)
	if Icone.ha(String(a.tec)):
		var ic := Icone.Vista.new(String(a.tec), 40.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		testa.add_child(ic)
	var t := Stile.colonna(0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	testa.add_child(t)
	t.add_child(Stile.una_riga("Cambia la tua tecnica", 14, Stile.TESTO_3))
	t.add_child(Stile.scritta(String(Dati.SKILLS[a.tec].name), 18, col.lerp(Color.WHITE, 0.35)))
	var d := Stile.testo(String(a.desc), 16, Stile.TESTO)
	d.custom_minimum_size.x = 268
	v.add_child(d)
	var muta := Anime.a_chi(a, gioco)
	if muta != "":
		var m := Stile.testo(muta, 16, PEGGIO)
		m.custom_minimum_size.x = 268
		v.add_child(m)
	var storia := Stile.testo("«%s»" % String(a.storia).replace("«", "“").replace("»", "”"), 15, col.lerp(Stile.TESTO_3, 0.55))
	storia.custom_minimum_size.x = 268
	v.add_child(storia)
	return fuori


## Una riga col rombo davanti (vuoto se `libero`).
static func _segnata(cosa: String, c: Color, libero := false) -> Control:
	var r := Stile.riga(8)
	var p := Control.new()
	p.custom_minimum_size = Vector2(11, 18)
	p.draw.connect(func() -> void:
		var q := Stile.d_rombo(Vector2(5.5, 10), 5, 5)
		if not libero:
			Stile.d_riempi(p.get_canvas_item(), q, c.lightened(0.3), c.darkened(0.25))
		Stile.d_linea(p.get_canvas_item(), q, Color(c, 0.9), 1.2, true))
	r.add_child(p)
	r.add_child(Stile.una_riga(cosa, 16, c))
	return r

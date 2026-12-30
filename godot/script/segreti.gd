class_name Segreti
extends RefCounted
## I Segreti della Via dalla parte di chi gioca (nomi, testi e numeri: shared/segreti.js; regole: server/segreti.js; progetto: note/segreti.md).
##   · le tecniche di chi gioca possono essere cambiate da un Segreto: `tecnica(id)` è la voce di SKILLS come la usa lui (portata, ricarica, ondate). Chi scrive del client chiede qui, non a
##     Dati.SKILLS, quando il numero riguarda chi gioca;
##   · `succede` fa vedere quelli che hanno una cosa propria da mostrare (`fx` `segreto`): ognuno con le cose vere della sua classe, niente segni a terra;
##   · la pagina dove si scelgono è pagina_segreti.gd, nel libro delle tecniche.

const PIETRA := Color(1.0, 0.62, 0.25)
const FULMINE := Color(0.36, 0.66, 1.0)
const VIOLA := Color(0.62, 0.36, 1.0)
const BUIO := Color(0.045, 0.035, 0.085)
const SU := Vector3.UP

static var _chiave := "-"
static var _tec := {}                # tecnica → la sua voce cambiata
static var _motori := {}             # Via → i suoi numeri cambiati
static var ids: Array = []           # quelli che valgono adesso


# ====================================================================== quali, e che cosa cambiano
static func tutti() -> Dictionary:
	return Dati.gioco.get("SEGRETI", {})


static func gradini() -> Array:
	return (Dati.gioco.get("GRADINI", []) as Array).map(func(g: Variant) -> int: return int(g))


## È fra quelli di chi segue `via`?
static func suo(s: Dictionary, classe: String, via) -> bool:
	return via != null and (String(s.via) == String(via) if s.has("via") else String(s.get("cls", "")) == classe)


## I tre di un gradino, nell'ordine dei dati.
static func del_gradino(g: int, classe: String, via) -> Array:
	var l: Array = []
	for id: String in tutti():
		var s: Dictionary = tutti()[id]
		if int(s.liv) == g and suo(s, classe, via):
			l.append(s)
	return l


static func attivi(io: Dictionary, classe: String) -> Array:
	return (io.get("sg", []) as Array).filter(func(id: Variant) -> bool:
		var s: Dictionary = tutti().get(String(id), {})
		return not s.is_empty() and int(io.get("lvl", 1)) >= int(s.liv) and suo(s, classe, io.get("via")))


## I gradini aperti in cui non si è ancora scelto niente.
static func liberi(io: Dictionary, classe: String) -> Array:
	if io.get("via") == null:
		return []
	var presi := attivi(io, classe).map(func(id: Variant) -> int: return int(tutti()[String(id)].liv))
	return gradini().filter(func(g: int) -> bool: return int(io.get("lvl", 1)) >= g and not presi.has(g))


## A ogni messaggio `me`: se è cambiato qualcosa si rifanno i numeri.
static func aggiorna(io: Dictionary, classe: String) -> void:
	var l := attivi(io, classe)
	var k := "%s/%s/%s" % [classe, io.get("via"), l]
	if k == _chiave:
		return
	_chiave = k
	ids = l
	_tec = {}
	_motori = {}
	for id in l:
		var s: Dictionary = tutti()[String(id)]
		for sid: String in s.get("sk", {}):
			_tec[sid] = fondi(tecnica(sid), s.sk[sid])
		if s.has("motore"):
			_motori[String(s.via)] = fondi(motore(String(s.via)), s.motore)


static func ha(id: String) -> bool:
	return ids.has(id)


static func tecnica(sid: String) -> Dictionary:
	return _tec.get(sid, Dati.SKILLS.get(sid, {}))


static func motore(via: String) -> Dictionary:
	return _motori.get(via, (Dati.VIE.get(via, {}) as Dictionary).get("motore", {}))


## Quelli attivi che cambiano una tecnica.
static func di_tecnica(sid: String) -> Array:
	return ids.map(func(id: Variant) -> Dictionary: return tutti()[String(id)]).filter(func(s: Dictionary) -> bool: return (icona(s, "") == sid and not s.get("sempre", false)) or (s.get("sk", {}) as Dictionary).has(sid) or (s.get("tecVia", {}) as Dictionary).values().has(sid))


## La tecnica da cui prende l'icona: per qualcuno cambia con la Via.
static func icona(s: Dictionary, via) -> String:
	return String((s.get("tecVia", {}) as Dictionary).get(String(via) if via != null else "", s.get("tec", "")))


## Come in shared/segreti.js: un valore sta al posto di quello di prima, { per } lo moltiplica, { piu } ci aggiunge, un oggetto si fonde pezzo per pezzo.
static func fondi(base: Dictionary, pezzi: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for k in pezzi:
		var v: Variant = pezzi[k]
		if v is Dictionary:
			if v.has("per"):
				var q := float(v.per)
				v = (out.get(k) as Array).map(func(x: Variant) -> float: return float(x) * q) if out.get(k) is Array else float(out.get(k, 0)) * q
			elif v.has("piu"):
				v = float(out.get(k, 0)) + float(v.piu)
			else:
				v = fondi(out.get(k, {}), v)
		out[k] = v
	return out


# ====================================================================== come si vedono
static func succede(fx: Effetti, m: Dictionary) -> void:
	var s := Anime._ent(fx, m.get("s"))
	if s == null:
		return
	if String(m.get("f", "")) == "impara":
		_impara(fx, s)
		return
	var d := Anime._ent(fx, m.get("d"))
	var su := (m.get("su", []) as Array).filter(func(q: Variant) -> bool: return not (q is Array)).map(func(q: Variant) -> Entita: return Anime._ent(fx, q)).filter(func(q: Variant) -> bool: return q != null)
	var ms := float(m.get("ms", 0)) / 1000.0
	var qui := s.global_position
	var arriva := Anime._gesto(s)          # quando il gesto di chi colpisce arriva a segno
	match String(m.get("g", "")):
		"chi_tocca":
			if d != null:
				_sasso(fx, s, d, maxf(0.10, ms))
		"punto_debole":
			if d != null:                    # la terra gli si apre sotto un po' di più a ogni colpo
				var n := int(m.get("n", 1))
				fx._dopo(arriva, func() -> void:
					if Tecniche._vivo(d):
						fx.lastre(d.global_position, d.raggio + 0.55 + 0.10 * n, 2 + n, 0.35 + 0.17 * n, 0.55, PIETRA))
		"fino_osso":
			for e: Entita in su:
				var larga := e.raggio + 0.9
				fx._dopo(arriva + 0.05, func() -> void:
					if Tecniche._vivo(e):
						fx.lastre(e.global_position, larga, 9, 1.0 + 0.16 * int(m.get("n", 0)), 0.9, PIETRA)
						fx.schegge(e.global_position + SU * 0.4, 14, 8.0)
						fx.scuoti(0.35))
		"seconda_pelle":                    # la pelle di prima resta lì, vuota, e si disfa
			var via := -Vector3(sin(s.r), 0, cos(s.r))
			Copia.lascia(fx, s, Color(0.20, 0.17, 0.13), Color(1.0, 0.80, 0.42), {"scura": 0.35, "durata": 1.1, "dove": Dati.suolo(qui.x + via.x * 0.8, qui.z + via.z * 0.8), "scivola": via * 0.8})
			fx.scintille(s.petto(), Color(1.0, 0.82, 0.45), 26, 4.5, 0.6, -3.0, 0.15)
			fx.bagliore(s.petto(), Color(1.0, 0.76, 0.36), 2.8, 0.35)
			Suoni.qui("scudo", qui, -3.0, 0.9)
		"quattr_occhi":
			if d != null:                    # due: chi danza, e la sua ombra dall'altra parte
				var v := d.global_position - qui
				v.y = 0.0
				v = v.normalized() if v.length() > 0.2 else Vector3(sin(s.r), 0, cos(s.r))
				var fuori := v * (d.raggio + 1.3)
				for k in range(3):
					var dove := d.global_position + fuori.rotated(SU, [0.0, 2.2, -2.2][k])
					fx._dopo(arriva + 0.10 + 0.28 * k, func() -> void:
						if Tecniche._vivo(s):
							Copia.lascia(fx, s, BUIO, VIOLA, {"scura": 0.8, "durata": 0.6, "dove": Dati.suolo(dove.x, dove.z)}))
		"punta_lunga":
			var da := Dati.suolo(float(m.x), float(m.z)) + SU * 1.25
			var oltre := Dati.suolo(float(m.x2), float(m.z2)) + SU * 1.1
			fx._dopo(arriva + qui.distance_to(da) / 52.0, func() -> void:
				fx.dardo(da, oltre, Color(1.0, 0.80, 0.50), 60.0, "freccia", Callable(), 1.35)
				fx.scintille(da, Color(1.0, 0.85, 0.55), 12, 7.0, 0.35, -10.0, 0.11))
		"non_cero":                         # il colpo prende l'immagine; chi c'era è già di lato
			var dove := Anime._punto(m)
			Copia.lascia(fx, s, BUIO, Color(1.0, 0.20, 0.34), {"scura": 0.9, "durata": 0.9})
			fx.fumo(dove + SU * 0.8, BUIO, 12, 0.7, 0.9, 1.2, -0.3)
			fx.scintille(dove + SU * 1.2, VIOLA, 22, 6.0, 0.5, 1.0, 0.14)
			Suoni.qui("ombra_passo", dove, 0.0, 0.8)
		"pane_rosso":
			for e: Entita in su:
				for i in range(4):
					fx._dopo(arriva + 0.10 + 0.07 * i, TecnicheMorte.goccia_torna.bind(fx, e.global_position + SU * 1.3, s, TecnicheMorte.SANGUE))
			Suoni.qui("sangue_cura", qui, -9.0, 1.15)
		"covone_grande":                    # maturi prima: la falce rossa si vede già (SegniVia.maturi)
			for e: Entita in su:
				e.set_meta("covone", [float(tutti().covone_grande.n.maturo), Gesti.ora() + int(ms * 1000.0)])
		"nodo":
			for e: Entita in su:
				_annoda(fx, e, maxf(1.0, ms))
			if not su.is_empty():
				Suoni.qui("catena", (su[0] as Entita).global_position, -2.0, 0.7)
		"coppa_comune":
			for e: Entita in su:
				for i in range(6):
					fx._dopo(0.40 + 0.06 * i, TecnicheMorte.goccia_torna.bind(fx, s.petto() + Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.5, 0.5)), e, TecnicheMorte.SANGUE))
		"crosta":
			fx._dopo(0.75, _crosta.bind(fx, s))
		"tre_punte":
			for q: Array in m.get("su", []):
				var e := Anime._ent(fx, q[0])
				if e != null:
					TecnicheMorte._uncino(fx, _c(s, e, "uncino", m))
			Suoni.qui("catena", qui, -5.0, 1.2)
		"non_restano":
			TecnicheMorte.briciole(fx, qui + SU * 0.4, 4, 3.0)
		"posto_tuo":                        # chi si è messo in mezzo va in pezzi davanti a lui
			var v := d.global_position - qui if d != null else Vector3(sin(s.r), 0, cos(s.r))
			v.y = 0.0
			v = v.normalized() if v.length() > 0.2 else Vector3(sin(s.r), 0, cos(s.r))
			var p := qui + v * 1.0
			TecnicheMorte.briciole(fx, p + SU * 1.2, 9, 5.0)
			TecnicheMorte.costola_esce(fx, Dati.suolo(p.x, p.z), 1.5, -v, 0.0, 0.25)
			fx.scintille(p + SU * 1.2, TecnicheMorte.VERDE, 18, 5.0, 0.45, -6.0, 0.13)
			Suoni.qui("ossa", qui, 0.0, 0.8)
		"due_gabbie":
			if d != null:
				fx._dopo(arriva + 0.10, func() -> void:
					if Tecniche._vivo(d):
						TecnicheMorte._gabbia(fx, _c(s, d, "gabbia_ossa", m))
						Suoni.qui("gabbia", d.global_position, -4.0, 1.12))
		"gabbia_spine":
			var q := Anime._ent(fx, m.get("da"))
			if d != null and q != null:
				TecnicheMorte.osso_vola(fx, q.petto() + (d.petto() - q.petto()).normalized() * 0.8, d.petto(), "costola", Vector3(0.42, 0.55, 0.42), 26.0)
		"mani_sepolte":
			for e: Entita in su:
				fx._dopo(arriva + randf_range(0.06, 0.16), func() -> void:
					if Tecniche._vivo(e):
						TecnicheMorte._mano_sepolta(fx, _c(s, e, "mano_sepolta", m)))
			Suoni.qui("terra_ossa", qui, -8.0, 1.25)
		"tributo":
			var da := Anime._punto(m) + SU * 1.0
			for i in range(2):
				fx._dopo(0.10 * i, TecnicheMorte.goccia_torna.bind(fx, da, s, Color(0.45, 0.85, 1.0) if i else Color(0.45, 1.0, 0.45)))


## Quello che serve alle regie del Negromante e del Mietitore (tecniche_morte.gd).
static func _c(s: Entita, e: Entita, sid: String, m: Dictionary) -> Dictionary:
	return {"sk": Dati.SKILLS[sid], "da": s, "su": e, "m": {"l": m.get("l", 10)}, "qui": s.global_position, "la": e.global_position, "g": Effetti.grado(int(m.get("l", 10))),
		"raggio": 1.0, "colore": TecnicheMorte.VERDE, "c2": Color.WHITE, "c3": TecnicheMorte.VERDE, "k": 1.0}


## Una delle pietre che gli girano attorno si stacca e va addosso a chi l'ha colpito.
static func _sasso(fx: Effetti, s: Entita, d: Entita, tempo: float) -> void:
	var n := MeshInstance3D.new()
	n.mesh = RocceRotte.sasso(randi())
	n.material_override = RocceRotte.materiale(PIETRA)
	n.scale = Vector3.ONE * randf_range(0.30, 0.42)
	n.set_instance_shader_parameter("acceso", 1.4)
	fx.add_child(n)
	var v := d.global_position - s.global_position
	v.y = 0.0
	var da := s.petto() + v.normalized() * 0.5 + v.normalized().cross(SU) * randf_range(-0.8, 0.8)
	n.global_position = da
	var giro := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	var t := n.create_tween()
	t.tween_method(func(k: float) -> void:
		if Tecniche._vivo(d):
			n.global_position = da.lerp(d.petto(), k) + SU * sin(k * PI) * 0.35
		n.rotation = giro * k, 0.0, 1.0, tempo)
	t.tween_callback(func() -> void:
		fx.schegge(n.global_position, 7, 5.0)
		fx.scintille(n.global_position, PIETRA, 9, 5.0, 0.3, -12.0, 0.12)
		n.queue_free())
	Suoni.qui("roccia", s.global_position, -9.0, 1.35)


## Chi non si sposta resta annodato: tre giri di catena grossa che si stringono, finché dura.
static func _annoda(fx: Effetti, e: Entita, dura: float) -> void:
	var alto := e.alta()
	for i in range(3):
		var n := TecnicheMorte.CatenaAttorno.new()
		n.chi = e
		n.alto = alto * [0.24, 0.42, 0.58][i]
		n.r0 = e.raggio + 3.2
		n.r1 = e.raggio * [1.18, 1.04, 0.92][i] + 0.34
		n.verso = -1.0 if i % 2 else 1.0
		n.pende = 0.10 + 0.05 * alto
		n.dura = dura
		n.grossa = clampf(alto * 0.70, 1.4, 3.4)
		n.maglie = 34
		n.tinta = Color(0.78, 0.66, 0.60)          # chiara: nelle sale buie si deve leggere
		fx._dopo(0.05 * i, func() -> void:
			if Tecniche._vivo(e):
				fx.add_child(n)
			else:
				n.free())


## Il sangue bevuto si rapprende: schegge scure che gli si chiudono addosso.
static func _crosta(fx: Effetti, s: Entita) -> void:
	if not Tecniche._vivo(s):
		return
	for i in range(11):
		var a := TAU * i / 11.0 + randf() * 0.4
		var via := Vector3(cos(a), randf_range(-0.35, 0.75), sin(a))
		var n := Tecniche.cristallo(Color(0.75, 0.02, 0.05), Color(1.0, 0.45, 0.42), randf_range(0.5, 0.8))
		s.add_child(n)
		n.position = SU * 1.2 + via * 2.1
		n.basis = Tecniche.base(-via, SU)
		var t := n.create_tween()
		t.tween_property(n, "position", SU * 1.2 + via * 0.55, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(0.55)
		fx._anima(n.get_meta("m"), 1.0, n)
	Suoni.qui("gabbia", s.global_position, -9.0, 1.4)


## Il Maestro ha detto la sua: un fiato di luce coi colori della Via.
static func _impara(fx: Effetti, s: Entita) -> void:
	var g := fx.get_parent()
	var via := ""
	if g != null and "io" in g and s == g.get("me"):
		via = String((g.get("io") as Dictionary).get("via", ""))
	else:
		via = String(s.info.get("via", ""))
	fx._fiato(s, Effetti.PALETTE_RISVEGLIO.get(via, [Color(1.0, 0.8, 0.4), Color.WHITE, Color.WHITE]))
	Suoni.qui("sigillo", s.global_position, -4.0, 0.8)

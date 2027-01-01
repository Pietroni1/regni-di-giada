class_name Segreti
extends RefCounted
## I Segreti della Via dalla parte di chi gioca (nomi, testi e numeri: shared/segreti.js; regole: server/segreti.js; progetto: note/segreti.md).
##   · le tecniche di chi gioca possono essere cambiate da un Segreto: `tecnica(id)` è la voce di SKILLS come la usa lui (portata, ricarica, ondate). Chi scrive del client chiede qui, non a
##     Dati.SKILLS, quando il numero riguarda chi gioca;
##   · `succede` fa vedere quelli che hanno una cosa propria da mostrare (`fx` `segreto`): ognuno con le cose vere della sua classe, niente segni a terra;
##   · la pagina dove si scelgono è pagina_segreti.gd, nel libro delle tecniche.

const PIETRA := Color(1.0, 0.62, 0.25)
const FULMINE := Color(0.29, 0.46, 0.66)
const VIOLA := Color(0.44, 0.29, 0.66)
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


## Quelli che valgono: uno per gradino, e in fondo quello ritrovato.
static func attivi(io: Dictionary, classe: String) -> Array:
	var r := ritrovato(io, classe)
	return scelti(io, classe) + ([r] if r != "" else [])


## Dal 60 se ne riprende uno fra quelli lasciati indietro (server/segreti.js, `segretoRitrovato`): il suo nome, o "".
static func ritrovato(io: Dictionary, classe: String) -> String:
	var r := String(io.get("rit", ""))
	var s: Dictionary = tutti().get(r, {})
	if s.is_empty() or int(io.get("lvl", 1)) < int(Dati.gioco.RITROVATO) or not suo(s, classe, io.get("via")) or scelti(io, classe).has(r):
		return ""
	return r


## Si può riprendere? Non se lo si ha già, né se dice il contrario di uno di quelli scelti.
static func riprendibile(s: Dictionary, io: Dictionary, classe: String) -> bool:
	var miei := scelti(io, classe)
	return int(io.get("lvl", 1)) >= int(Dati.gioco.RITROVATO) and not miei.has(String(s.id)) and (s.get("contro", []) as Array).filter(func(q: Variant) -> bool: return miei.has(String(q))).is_empty()


static func scelti(io: Dictionary, classe: String) -> Array:
	return (io.get("sg", []) as Array).filter(func(id: Variant) -> bool:
		var s: Dictionary = tutti().get(String(id), {})
		return not s.is_empty() and int(io.get("lvl", 1)) >= int(s.liv) and suo(s, classe, io.get("via")))


## I gradini aperti in cui non si è ancora scelto niente (il 60, se non se n'è ripreso nessuno).
static func liberi(io: Dictionary, classe: String) -> Array:
	if io.get("via") == null:
		return []
	var presi := scelti(io, classe).map(func(id: Variant) -> int: return int(tutti()[String(id)].liv))
	var l := gradini().filter(func(g: int) -> bool: return int(io.get("lvl", 1)) >= g and not presi.has(g))
	if int(io.get("lvl", 1)) >= int(Dati.gioco.RITROVATO) and ritrovato(io, classe) == "":
		l.append(int(Dati.gioco.RITROVATO))
	return l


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
			Copia.lascia(fx, s, BUIO, Color(0.66, 0.20, 0.28), {"scura": 0.9, "durata": 0.9})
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
		# ------------------------------------------------------ al 50: i colpi finali
		"tuono_rotola":                     # il tuono ripassa: un fulmine più piccolo su ognuno, uno dopo l'altro
			for i in su.size():
				fx._dopo(0.05 * i, func() -> void:
					if Tecniche._vivo(su[i]):
						fx.fulmine((su[i] as Entita).global_position, FULMINE, 13.0, 3.4, 0.34, i == 0)
						fx.scintille((su[i] as Entita).petto(), Color(0.51, 0.60, 0.66), 9, 6.0, 0.35, -9.0, 0.12))
			Suoni.qui("lotta/tuono_colpo_2", qui, -3.0, 0.78)
		"fulmine_resta":
			if d != null:
				if m.has("k"):               # la scossa di ogni secondo
					fx.scintille(d.petto(), Color(0.49, 0.59, 0.66), 14, 6.5, 0.35, -7.0, 0.13)
					fx.fulmine(d.global_position, FULMINE, 5.5, 2.4, 0.22, false)
					Suoni.qui("lotta/tuono_colpo_1", d.global_position, -10.0, 1.35)
				else:                        # la lancia di luce che gli resta piantata addosso
					fx._dopo(arriva, func() -> void:
						if Tecniche._vivo(d):
							Tecniche._lancia_cade(fx, d.global_position, FULMINE, Color(0.68, 0.76, 0.80), 4.6, Vector3(0.22, 0, 0.12), ms))
		"rombo", "avanza":
			var chi := d if d != null else s
			var col := FULMINE if String(m.g) == "rombo" else Color(1.0, 0.42, 0.46)
			fx._dopo(arriva, func() -> void:
				if Tecniche._vivo(chi):
					fx.spirale(chi.global_position, col, 0.85, 2.1, 0.8, 2.0)
					fx.bagliore(chi.petto(), col, 2.3, 0.3))
			Suoni.qui("scudo", qui, -7.0, 1.12)
		"valanga":                          # le pietre che tornano travolgono: massi veri, terra che si spacca, polvere
			var da := Dati.suolo(float(m.x), float(m.z))
			var a := s.global_position
			for i in range(4):
				fx._dopo(0.05 * i, _rotola.bind(fx, da, a, randf_range(-1.5, 1.5), randf_range(0.42, 0.72)))
			fx.lastre_linea(da, a, 6, 0.75, PIETRA)
			for e: Entita in su:
				fx._dopo(0.12 + 0.10 * randf(), func() -> void:
					if Tecniche._vivo(e):
						fx.polvere(e.global_position, 0.8, 9)
						fx.schegge(e.petto(), 7, 6.0))
			fx.schianto_polvere(a, 2.2, true)
			Suoni.qui("roccia", a, -2.0, 0.72)
		"due_denti":                        # due zanne verdi che restano dentro
			if d != null:
				for q: float in [-1.0, 1.0]:
					fx._dopo(arriva + 0.10 + 0.05 * q, func() -> void:
						if Tecniche._vivo(d):
							var v := (d.global_position - qui).normalized()
							Tecniche._pugnale_pianta(fx, d.petto() + SU * 0.25, (-v + v.cross(SU) * 0.55 * q + SU * 0.8).normalized(), Color(0.33, 0.66, 0.26), Color(0.57, 0.66, 0.43), 2, 1.2))
		"sparire_due":
			if m.has("v"):                   # il colpo passa in mezzo al fumo
				var dove := Anime._punto(m)
				fx.fumo(dove + SU * 0.8, BUIO, 12, 0.7, 0.8, 1.2, -0.3)
				fx.scintille(dove + SU * 1.2, VIOLA, 16, 5.5, 0.45, 1.0, 0.13)
				Suoni.qui("ombra_passo", dove, -2.0, 1.1)
			else:
				fx._dopo(arriva, func() -> void:
					if Tecniche._vivo(s):
						Copia.lascia(fx, s, BUIO, VIOLA, {"scura": 0.75, "durata": maxf(0.3, ms)}))
		"una_resta":
			for e: Entita in su:
				for i in range(2):
					fx._dopo(arriva + 0.12 + 0.08 * i, func() -> void:
						if Tecniche._vivo(e):
							var alto := e.petto() + Vector3(randf_range(-0.4, 0.4), 3.4, randf_range(-0.4, 0.4))
							fx.dardo(alto, e.petto(), Color(1.0, 0.80, 0.50), 46.0, "freccia", Callable(), 1.1))
		"mani_piene":
			for i in range(clampi(int(m.get("n", 1)), 1, 8)):
				fx._dopo(arriva + 0.18 + 0.05 * i, TecnicheMorte.goccia_torna.bind(fx, s.petto() + Vector3(randf_range(-1.6, 1.6), randf_range(0.2, 1.2), randf_range(-1.6, 1.6)), s, Color(1.0, 0.78, 0.42)))
		"altro_giro":                       # la falce fa un altro giro, tutto attorno
			fx._dopo(maxf(0.05, ms - 0.20), func() -> void:
				if not Tecniche._vivo(s):
					return
				var c := s.global_position + SU * 1.25
				TecnicheMorte.taglio(fx, c, s.r, 5.6, TAU * 0.92, 0.42, 0.10)
				fx._dopo(0.12, func() -> void:
					if Tecniche._vivo(s):
						TecnicheMorte.taglio(fx, s.global_position + SU * 1.0, s.r + PI, 6.6, TAU * 0.8, 0.40, -0.08, Color(1.0, 0.34, 0.16)))
				for i in range(9):
					var g := TAU * i / 9.0
					TecnicheMorte.schizzo(fx, c + Vector3(cos(g), 0, sin(g)) * 3.4, Vector3(-sin(g), 0.25, cos(g)), 5, 5.0)
				Suoni.qui("lotta/falce_1", qui, -3.0, 0.82))
		"teste_parlano":                    # le teste cadute urlano, e chi resta indietreggia
			for e: Entita in su:
				var dove := e.global_position + SU * 1.5
				fx._dopo(arriva + 0.25, func() -> void:
					fx.fumo(dove, Color(0.16, 0.02, 0.03), 9, 0.5, 0.9, 1.0, 0.9)
					fx.bagliore(dove, Color(1.0, 0.16, 0.10), 1.6, 0.35))
			Suoni.qui("urlo_teschio", qui, -5.0, 0.8)
		"mezzaluna":
			if d != null:                    # la falce ripassa dall'altra parte
				var v := d.global_position - qui
				v.y = 0.0
				v = v.normalized() if v.length() > 0.2 else Vector3(sin(s.r), 0, cos(s.r))
				var parte := d.petto() + v * 6.0
				fx._dopo(maxf(0.05, ms - 0.22), func() -> void:
					if Tecniche._vivo(d):
						TecnicheMorte._luna_vola(fx, parte, d.petto() - v * 0.6, 3.2, 0.22))
		"morsi_contati":
			if d != null:
				for i in range(clampi(int(m.get("n", 4)), 3, 5)):
					var a := TAU * i / 5.0 + 0.4
					var p := Dati.suolo(d.global_position.x + cos(a) * (d.raggio + 0.5), d.global_position.z + sin(a) * (d.raggio + 0.5))
					TecnicheMorte.costola_esce(fx, p, minf(2.6, 0.9 + d.alta() * 0.35), Vector3(-cos(a), 0, -sin(a)), arriva + 0.10 + 0.04 * i, 1.6, 0.35)
		"lapidi":
			fx._dopo(arriva + 0.10, func() -> void:
				if Tecniche._vivo(s):
					fx.lastre(s.global_position, 1.55, clampi(int(m.get("n", 3)), 2, 5), 1.05, 1.5, TecnicheMorte.VERDE)
					fx.schianto_polvere(s.global_position, 1.4, true))
			Suoni.qui("terra_ossa", qui, -6.0, 0.8)
		"ultima_anima":
			if d != null:
				for i in range(7):
					fx._dopo(0.05 * i, TecnicheMorte.goccia_torna.bind(fx, d.petto() + Vector3(randf_range(-2.2, 2.2), randf_range(1.0, 3.4), randf_range(-2.2, 2.2)), d, Color(1.0, 0.50, 0.55)))
				fx.bagliore(d.petto(), Color(1.0, 0.66, 0.62), 2.6, 0.4)
		"tributo":
			var da := Anime._punto(m) + SU * 1.0
			for i in range(2):
				fx._dopo(0.10 * i, TecnicheMorte.goccia_torna.bind(fx, da, s, Color(0.34, 0.57, 0.66) if i else Color(0.34, 0.66, 0.34)))


## Quello che serve alle regie del Negromante e del Mietitore (tecniche_morte.gd).
static func _c(s: Entita, e: Entita, sid: String, m: Dictionary) -> Dictionary:
	return {"sk": Dati.SKILLS[sid], "da": s, "su": e, "m": {"l": m.get("l", 10)}, "qui": s.global_position, "la": e.global_position, "g": Effetti.grado(int(m.get("l", 10))),
		"raggio": 1.0, "colore": TecnicheMorte.VERDE, "c2": Color.WHITE, "c3": TecnicheMorte.VERDE, "k": 1.0}


## Un masso che rotola sul terreno da un punto all'altro, saltellando, e alla fine si spacca.
static func _rotola(fx: Effetti, da: Vector3, a: Vector3, lato: float, grande: float) -> void:
	var n := MeshInstance3D.new()
	n.mesh = RocceRotte.sasso(randi())
	n.material_override = RocceRotte.materiale(PIETRA)
	n.scale = Vector3.ONE * grande
	n.set_instance_shader_parameter("acceso", 1.1)
	fx.add_child(n)
	var via := a - da
	via.y = 0.0
	var fianco := via.normalized().cross(SU)
	var asse := -fianco if via.length() > 0.1 else Vector3.RIGHT
	var strada := maxf(1.0, via.length())
	var tempo := strada / randf_range(12.0, 16.0)
	var t := n.create_tween()
	t.tween_method(func(k: float) -> void:
		var p := da + via * k + fianco * lato * k
		p = Dati.suolo(p.x, p.z)
		n.global_position = p + SU * (grande * 0.45 + absf(sin(k * PI * 2.5)) * 0.55 * (1.0 - k))
		n.basis = Basis(asse, k * strada / maxf(0.2, grande)).scaled(Vector3.ONE * grande), 0.0, 1.0, tempo)
	t.tween_callback(func() -> void:
		fx.schegge(n.global_position, 8, 5.5)
		fx.polvere(n.global_position, 0.8, 8)
		n.queue_free())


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
	var suo: WeakRef = weakref(d)          # (può sparire durante il volo: una funzione che tiene il nodo si lamenterebbe a ogni fotogramma)
	t.tween_method(func(k: float) -> void:
		var lui := suo.get_ref() as Entita
		if Tecniche._vivo(lui):
			n.global_position = da.lerp(lui.petto(), k) + SU * sin(k * PI) * 0.35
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
	var via := Dati.via_di(g.get("io") if g != null and "io" in g and s == g.get("me") else s.info)
	fx._fiato(s, Effetti.PALETTE_RISVEGLIO.get(via, [Color(1.0, 0.8, 0.4), Color.WHITE, Color.WHITE]))
	Suoni.qui("sigillo", s.global_position, -4.0, 0.8)

class_name Passi
extends RefCounted
## Come arriva dal nemico chi combatte da vicino, e come corre quando è lanciato: ogni classe si muove a modo suo (CORSA, shared/data.js; le regole le tiene il server, siPorta in world.js).
##   Lama       scivola: è in vie_lama.gd, una regia per Via
##   Ombra      lancia un pugnale, svanisce, e riappare dove quello è arrivato; dove stava resta la sua immagine
##   Mietitore  la falce vola avanti sulla catena, morde, e il suo peso lo trascina (Messe: ferro, e un solco nella terra; Salasso: la catena è di sangue, e dietro gli crescono spine)

const SU := Vector3.UP
const VIOLA := Color(0.62, 0.36, 1.0)
const BUIO := Color(0.10, 0.05, 0.17)
const VENTO := Color(0.62, 0.92, 1.0)
const FAVILLA := Color(1.0, 0.72, 0.40)
const TERRA := Color(0.20, 0.16, 0.11)          # la polvere bianca di `polvere`, in fila, di notte sembra vapore


## Il colpo ci ha portati dal bersaglio (`pa` nel messaggio). `su`: chi l'ha preso.
## `presi`: chi stava sulla strada e viene trascinato.
static func porta(fx: Effetti, s: Entita, su: Entita, presi: Array, classe: String, via: String, m: Dictionary) -> void:
	match classe:
		"ombra": _svanisce(fx, s, su, m)
		"mietitore": _trascinato(fx, s, su, presi, via, m)
		_: ViaLama.porta(fx, s, via, m)


## Quanto dura il passo a vederlo, e quando chi svanisce è di là (-1: non svanisce, lo si vede correre): [secondi, stacco].
static func tempo(classe: String, strada: float) -> Array:
	match classe:
		"ombra": return [0.22, 0.07]
		"mietitore": return [clampf(strada * 0.032, 0.16, 0.30), -1.0]
	return [clampf(strada * 0.024, 0.10, 0.20), -1.0]


# ====================================================================== Ombra
static func _svanisce(fx: Effetti, s: Entita, su: Entita, m: Dictionary) -> void:
	var a := Dati.suolo(float(m.fx), float(m.fz))
	var b := Dati.suolo(float(m.tx), float(m.tz))
	var strada := b - a
	var petto := a + Vector3(0, 1.25, 0)
	var meta: Vector3 = su.petto() if Tecniche._vivo(su) else b + Vector3(0, 1.1, 0)
	if int(m.get("ol", 0)) == 1:
		_oltre(fx, a, b, meta)
		return
	# il pugnale parte un attimo prima di lei: è quello che dice dove riapparirà
	var lama := Tecniche.mat(BUIO.lerp(VIOLA, 0.35), Color(0.86, 0.72, 1.0), 0.75, 1.25, 4.0, 0.7)
	var n := Tecniche.pugnalone(lama, 2, 0.95)
	var dir := (meta - petto).normalized() if meta.distance_to(petto) > 0.3 else Vector3(sin(s.r), 0, cos(s.r))
	n.basis = Tecniche.base(-dir, SU)
	Tecniche.nasce(fx, n, lama, 0.34, petto)
	Tecniche.vola(n, meta - dir * 0.25, 0.08)
	# dove stava: il fumo ricade, non sale; dove arriva si raccoglie dalla parte da cui viene
	fx.fumo(a + Vector3(0, 0.8, 0), BUIO, 7, 0.5, 0.75, 1.0, -0.35)
	fx._dopo(0.06, fx.fumo.bind(b + Vector3(0, 0.9, 0), BUIO, 8, 0.55, 0.6, 1.0, 0.35))
	fx._dopo(0.07, fx.scintille.bind(b + Vector3(0, 1.0, 0), VIOLA, 12, 4.0, 0.4, 2.0, 0.12))
	if int(m.get("co", 0)) == 1:
		# il taglio che la porta di là, più lungo di lei
		var yaw := atan2(strada.x, strada.z)
		fx._dopo(0.09, fx.taglio_ombra.bind(meta, yaw, VIOLA, BUIO, 2.6, 2.3, 0.26, randf_range(-0.7, 0.7)))


## L'affondo, o il finale: era già addosso al nemico e gli passa attraverso. Un taglio lungo quanto la strada, a metà il nemico, e brandelli d'ombra che la inseguono.
static func _oltre(fx: Effetti, a: Vector3, b: Vector3, meta: Vector3) -> void:
	var strada := b - a
	var yaw := atan2(strada.x, strada.z)
	var alto := Vector3(meta.x, maxf(a.y, b.y) + 1.15, meta.z)
	fx._dopo(0.05, fx.taglio_ombra.bind(alto, yaw + PI * 0.5, VIOLA, BUIO, 2.3, 1.5, 0.28, randf_range(-0.35, 0.35)))
	for i in range(3):
		var m := Tecniche.mat(BUIO.lerp(VIOLA, 0.25), Color(0.80, 0.62, 1.0), 0.7, 1.2, 4.0, 0.8)
		# tre pugnali d'ombra le corrono dietro, a ventaglio, e si piantano nell'aria dove arriva
		var lato := strada.normalized().rotated(SU, PI * 0.5) * (i - 1) * 0.55
		var n := Tecniche.pugnalone(m, 1, 0.62)
		n.basis = Tecniche.base(-strada, SU)
		Tecniche.nasce(fx, n, m, 0.30, a + lato + Vector3(0, 0.8 + 0.3 * (i % 2), 0))
		Tecniche.vola(n, b + lato * 0.4 + Vector3(0, 1.0, 0), 0.13, 0.02 * i)
	fx._dopo(0.03, fx.fumo.bind(a + Vector3(0, 0.8, 0), BUIO, 5, 0.4, 0.6, 0.9, -0.3))
	fx._dopo(0.10, fx.scintille.bind(b + Vector3(0, 1.0, 0), VIOLA, 8, 3.2, 0.35, 1.0, 0.11))


# ====================================================================== Mietitore
static func _trascinato(fx: Effetti, s: Entita, su: Entita, presi: Array, via: String, m: Dictionary) -> void:
	var a := Dati.suolo(float(m.fx), float(m.fz))
	var b := Dati.suolo(float(m.tx), float(m.tz))
	var strada := b - a
	var lunga := strada.length()
	if lunga < 1.0:
		return
	var sangue := via == "salasso"
	var dura: float = tempo("mietitore", lunga)[0]
	var avanti := strada / lunga
	var lato := avanti.rotated(SU, -PI * 0.5)
	_catena(fx, s, su, b + Vector3(0, 1.1, 0), sangue, dura)
	# chi stava sulla strada viene trascinato con lui, ognuno con la sua catena
	for e: Entita in presi.slice(0, 3):
		_catena(fx, s, e, e.petto(), sangue, dura + 0.12)
	# i talloni piantati: una scia nella terra lungo tutta la strada
	var passi := maxi(2, int(lunga / 0.8))
	for i in range(passi):
		var u := (i + 0.5) / passi
		var p := a.lerp(b, u)
		var quando := dura * pow(u, 1.0 / 1.35)
		var q := Dati.suolo(p.x + lato.x * 0.35, p.z + lato.z * 0.35)
		if sangue:
			var dove := Dati.suolo(p.x + lato.x * (0.55 if i % 2 == 0 else -0.55), p.z + lato.z * (0.55 if i % 2 == 0 else -0.55))
			fx._dopo(quando + 0.05, ViaSangue.spina.bind(fx, dove, (SU * 1.5 + avanti + lato * (0.5 if i % 2 == 0 else -0.5)).normalized(), 0.7 + 0.5 * u, 0.10))
			if i % 2 == 0:
				fx._dopo(quando, fx.gocce.bind(p + Vector3(0, 0.6, 0), ViaSangue.SANGUE, 4))
		else:
			fx._dopo(quando, fx.scintille.bind(q + Vector3(0, 0.1, 0), FAVILLA, 6, 4.5, 0.32, -9.0, 0.10))
			fx._dopo(quando, fx.schegge.bind(q + Vector3(0, 0.1, 0), 3, 3.6))
			if i % 2 == 0:
				fx._dopo(quando, fx.fumo.bind(q + Vector3(0, 0.15, 0), TERRA, 3, 0.3, 0.55, 0.6, 0.25))
	fx._dopo(dura, fx.scuoti.bind(0.16))


## La falce sulla catena: parte, morde, e la catena si accorcia mentre lui le va dietro.
static func _catena(fx: Effetti, s: Entita, su: Entita, dove: Vector3, sangue: bool, dura: float) -> void:
	var n := TecnicheMorte.CatenaLancio.new()
	n.chi = s
	n.su = su
	n.a = dove
	n.va = 0.05
	n.molla_a = dura + 0.02
	n.torna_in = 0.10
	n.grossa = 1.5
	if sangue:
		n.tinta = Color(0.42, 0.015, 0.02)
		n.pelle = ViaSangue.liquido(0.5, 0.4)
	fx.add_child(n)


# ====================================================================== di corsa
## Chi corre lanciato lascia un segno a ogni passo. `quanti`: quanti ne ha già lasciati, per non farli tutti uguali.
static func di_corsa(fx: Effetti, s: Entita, classe: String, via: String, qui: Vector3, prima: Vector3, quanti: int) -> void:
	var va := (qui - prima).normalized()
	var lato := va.rotated(SU, -PI * 0.5)
	match classe:
		"ombra":
			if via == "arco":
				fx.scintille(qui + Vector3(0, 0.25, 0) + lato * randf_range(-0.4, 0.4), VENTO, 4, 1.6, 0.45, 1.2, 0.10)
				if quanti % 2 == 0:
					fx._pezzi(qui + Vector3(0, 0.9, 0), "", Color(0.80, 0.93, 1.0), 3, 0.7, Vector2(0.05, 0.16), false)
				return
			fx.fumo(prima.lerp(qui, 0.4) + Vector3(0, 0.45, 0), BUIO, 3, 0.35, 0.6, 0.8, 0.15)
			if quanti % 2 == 0:
				Copia.lascia(fx, s, BUIO, VIOLA, {"scura": 1.0, "via": -va * 0.7, "durata": 0.26, "forza": 0.6})
		"mietitore":
			if via == "salasso":
				fx.gocce(qui + Vector3(0, 0.9, 0), ViaSangue.SANGUE, 3)
				if quanti % 2 == 0:
					ViaSangue.spina(fx, Dati.suolo(prima.x + lato.x * 0.4, prima.z + lato.z * 0.4), (SU + va * 0.7).normalized(), 0.45, 0.05)
				return
			# la punta della falce striscia di fianco e fa faville
			var punta := Dati.suolo(prima.x + lato.x * 0.75, prima.z + lato.z * 0.75) + Vector3(0, 0.08, 0)
			fx.scintille(punta, FAVILLA, 7, 3.6, 0.34, -8.0, 0.10)
			fx.schegge(punta, 1, 2.4)
			if quanti % 2 == 0:
				fx.fumo(punta, TERRA, 2, 0.2, 0.45, 0.45, 0.2)
		_:
			ViaLama.passo_di_corsa(fx, qui, prima, via)


## Un mostro ha colpito l'immagine: si squarcia dove stava.
static func immagine_colpita(fx: Effetti, da: Entita, s: Entita) -> void:
	var p := s.petto()
	if da != null:
		p = p.lerp(da.petto(), 0.35)
	fx.fumo(p, BUIO, 8, 0.6, 0.6, 1.0, 0.3)
	fx.scintille(p, VIOLA, 10, 4.0, 0.4, -2.0, 0.12)

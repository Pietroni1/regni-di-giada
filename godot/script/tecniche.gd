class_name Tecniche
extends RefCounted
## Una regia propria per ogni tecnica di Lama, Monaco e Mistico (l'Ombra ha già le sue in effetti.gd, quelle a cavallo
## stanno in tecniche_destriero.gd). Richiesta dell'autore: «personalizziamo ed epicizziamo gli effetti delle spell».
## Ogni tecnica ha una figura sua, fatta di OGGETTI veri nello spazio e non di segni dipinti a terra: spade, pugni,
## palmi e lance giganti di luce (shader/fx_spettro.gdshader), magli di roccia, ali, loti che sbocciano, sfere armillari,
## talismani, piastre. I colori sono quelli del tema della Via (Effetti.PALETTE); la figura cresce col grado di
## padronanza (c.g, 0-4: più lame, più pugni, forme più grandi), e il grado Perfetta vira all'oro.
## Leggerezza: i colpi base (si usano ogni secondo) sono due o tre nodi e poche particelle; le regie ricche sono dei
## colpi finali. Una luce vera al più per tecnica.
##   Lama      Squarcio · Fendente Rotante · Affondo dell'Ira · Lama del Tuono · Martello della Montagna · Radici
##   Monaco    Pugno di Ferro · Calcio della Gru · Onda di Chi · Palmo che Spezza · Raffica dei Cento Pugni ·
##             Pelle di Bronzo · Vortice Interiore · Meditazione
##   Mistico   Dardo di Luce · Sfera Celeste · Lancia di Luce · Giudizio del Cielo · Sigillo del Silenzio ·
##             Occhio del Ciclone · Scudo di Giada · Benedizione di Giada

const Forme := preload("res://script/forme_armi.gd")
const SH_SPETTRO := preload("res://shader/fx_spettro.gdshader")
const SH_CRISTALLO := preload("res://shader/fx_cristallo.gdshader")
const SH_CODA := preload("res://shader/fx_coda.gdshader")
const SH_FASCIO := preload("res://shader/fx_fascio.gdshader")
const SH_ONDA := preload("res://shader/fx_onda.gdshader")
const SU := Vector3.UP

const REGIE := ["squarcio", "fendente", "affondo_ira", "lama_tuono", "martello_monte", "radici_monte",
		"pugno_ferro", "calcio_gru", "onda_chi", "palmo_chi", "raffica", "pelle_bronzo", "vortice_interiore", "meditazione",
		"dardo_luce", "sfera_celeste", "lancia_luce", "giudizio_cielo", "sigillo_silenzio", "occhio_ciclone", "scudo_giada",
		"tocco_curativo"]


static func ha(sk: Dictionary) -> bool:
	return REGIE.has(String(sk.get("id", "")))


## c: il dizionario preparato da Effetti.tecnica (sk, da, su, m, qui, la, colore, c2, c3, g, k, forte, pot…).
static func tecnica(fx: Effetti, c: Dictionary) -> void:
	var id := String((c.sk as Dictionary).get("id", ""))
	if c.da == null or not REGIE.has(id):
		fx._generico(c)
		return
	match id:
		"squarcio": _squarcio(fx, c)
		"fendente": _fendente(fx, c)
		"affondo_ira": _affondo(fx, c)
		"lama_tuono": _lama_tuono(fx, c)
		"martello_monte": _martello(fx, c)
		"radici_monte": _radici(fx, c)
		"pugno_ferro": _pugno_ferro(fx, c)
		"calcio_gru": _calcio_gru(fx, c)
		"onda_chi": _onda_chi(fx, c)
		"palmo_chi": _palmo_chi(fx, c)
		"raffica": _raffica(fx, c)
		"pelle_bronzo": _pelle_bronzo(fx, c)
		"vortice_interiore": _vortice(fx, c)
		"meditazione": _meditazione(fx, c)
		"dardo_luce": _dardo_luce(fx, c)
		"sfera_celeste": _sfera_celeste(fx, c)
		"lancia_luce": _lancia_luce(fx, c)
		"giudizio_cielo": _giudizio_cielo(fx, c)
		"sigillo_silenzio": _sigillo(fx, c)
		"occhio_ciclone": _ciclone(fx, c)
		"scudo_giada": _scudo_giada(fx, c)
		"tocco_curativo": _benedizione(fx, c)
	if c.get("pot", false):
		fx._potenziato(c)                     # colpo base durante il Risveglio: l'effetto in più della classe
	if int((c.m as Dictionary).get("ris", 0)) == 1:
		_risonanza(fx, c)
	if int(c.g) >= 4:
		# Perfetta: una pioggia d'oro che sale attorno a chi la lancia (niente segni a terra)
		fx.scintille((c.qui as Vector3) + Vector3(0, 1.0, 0), Effetti.ORO_PERFETTO, 26, 3.5, 0.9, 2.5, 0.16)
		fx.spirale(c.qui, Effetti.ORO_PERFETTO, 0.9, 3.0, 0.8, 2.5)


# ====================================================================== attrezzi
static func _vivo(e) -> bool:
	return e != null and is_instance_valid(e) and (e as Node).is_inside_tree()


## Materiale degli oggetti spettrali. pieno: opacità del corpo; forza: luminosità; grana: scala del rumore.
static func mat(c1: Color, c2: Color, pieno := 0.35, forza := 1.6, grana := 5.0, esce := 0.62) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_SPETTRO
	# il corpo prende un colore pieno (i toni chiari dei temi, moltiplicati, diventavano bianco e basta)
	c1 = Color.from_hsv(c1.h, maxf(c1.s, 0.6), minf(c1.v, 0.95), c1.a)
	m.set_shader_parameter("colore", c1)
	m.set_shader_parameter("colore2", c2)
	m.set_shader_parameter("pieno", pieno)
	m.set_shader_parameter("forza", forza)
	m.set_shader_parameter("grana", grana)
	m.set_shader_parameter("esce", esce)
	return m


## Dà lo stesso materiale a tutte le mesh sotto un nodo (le forme delle armi nascono coi loro materiali) e toglie le ombre.
static func vesti(n: Node, m: Material) -> void:
	var tutte: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		tutte.append(n)
	for q in tutte:
		var mi := q as MeshInstance3D
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 8.0


## Base con l'asse Y lungo `dir` e l'asse Z il più possibile verso `su`.
static func base(dir: Vector3, su := Vector3.UP) -> Basis:
	var y := dir.normalized()
	var z := su - y * su.dot(y)
	if z.length() < 0.02:
		z = Vector3.FORWARD - y * Vector3.FORWARD.dot(y)
	z = z.normalized()
	return Basis(y.cross(z), y, z)


## Direzione orizzontale da chi lancia al bersaglio (o dove guarda, se non c'è distanza).
static func _dir(c: Dictionary) -> Vector3:
	var d: Vector3 = (c.la as Vector3) - (c.qui as Vector3)
	d.y = 0.0
	if d.length() < 0.25:
		var r: float = (c.da as Entita).r
		d = Vector3(sin(r), 0.0, cos(r))
	return d.normalized()


static func _petto(c: Dictionary) -> Vector3:
	if _vivo(c.su):
		return (c.su as Entita).petto()
	return (c.la as Vector3) + Vector3(0, 1.2, 0)


## Mette l'oggetto nel mondo e ne anima la vita (fase 0 → 1), poi lo toglie.
static func nasce(fx: Effetti, nodo: Node3D, m: ShaderMaterial, durata: float, pos := Vector3.INF) -> void:
	if nodo.get_parent() == null:
		fx.add_child(nodo)
	if pos != Vector3.INF:
		nodo.global_position = pos
	fx._anima(m, durata, nodo)


## Sposta un nodo fino a un punto (posizione globale) in `tempo` secondi, dopo `ritardo`. morbido: frena all'arrivo.
static func vola(nodo: Node3D, a: Vector3, tempo: float, ritardo := 0.0, morbido := false) -> Tween:
	var t := nodo.create_tween()
	if ritardo > 0.0:
		t.tween_interval(ritardo)
	t.tween_property(nodo, "global_position", a, tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if morbido else Tween.EASE_IN)
	return t


## Spada gigante di luce: la forma vera della spada del grado (ferro, sciabola, giada, Cento Gru), lunga `lung` metri.
## Il nodo che torna ha l'origine all'elsa e la lama lungo +Y; con punta = true l'origine è la punta e +Y va verso l'elsa
## (per piantarla o farla affondare di punta).
static func spadone(m: Material, grado: int, lung: float, punta := false) -> Node3D:
	var p := Node3D.new()
	var a := Node3D.new()
	p.add_child(a)
	var g := clampi(grado, 1, 4)
	Forme.spada(a, g)
	vesti(a, m)
	var vera: float = [1.0, 1.16, 1.34, 1.52][g - 1] + 0.08
	a.scale = Vector3.ONE * (lung / vera)
	if punta:
		a.rotation.x = PI
		a.position.y = lung
	return p


## Nastro chiuso ad anello, da far muovere allo shader fx_onda: UV.x = giro, UV.y = dalla parte di dentro (0) a quella di fuori (1).
static var _nastro_onda: ArrayMesh = null
static func _fascia() -> ArrayMesh:
	if _nastro_onda != null:
		return _nastro_onda
	const GIRO := 72
	const FILE := 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(FILE + 1):
		for i in range(GIRO + 1):
			var a := TAU * i / GIRO
			st.set_uv(Vector2(float(i) / GIRO, float(r) / FILE))
			st.add_vertex(Vector3(sin(a), 0, cos(a)))
	for r in range(FILE):
		for i in range(GIRO):
			var q := r * (GIRO + 1) + i
			for v: int in [q, q + 1, q + GIRO + 1, q + 1, q + GIRO + 2, q + GIRO + 1]:
				st.add_index(v)
	_nastro_onda = st.commit()
	return _nastro_onda


## Onda d'urto che si allarga (o si stringe) attorno a un asse, da `r0` a `r1` metri. Se sta a terra (asse in su, a meno di 0,8 m dal suolo) è una
## cresta che si alza e si rompe, posata sul pendio; in aria un anello largo e morbido. (Era un toro sottile: dall'alto pareva un cerchio disegnato.)
static func onda(fx: Effetti, pos: Vector3, asse: Vector3, c1: Color, c2: Color, r0: float, r1: float, durata := 0.4, spess := 0.07) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _fascia()
	var suolo := Dati.altezza(pos.x, pos.z)
	var a_terra := asse.normalized().y > 0.95 and pos.y - suolo < 0.8 and r1 > r0
	var grande := maxf(r0, r1)
	var m := ShaderMaterial.new()
	m.shader = SH_ONDA
	m.set_shader_parameter("colore", Color.from_hsv(c1.h, maxf(c1.s, 0.55), minf(c1.v, 0.95)))
	m.set_shader_parameter("colore2", c2)
	m.set_shader_parameter("r0", r0)
	m.set_shader_parameter("r1", r1)
	m.set_shader_parameter("terra", 1.0 if a_terra else 0.0)
	m.set_shader_parameter("larga", clampf(grande * 0.22, 0.25, 1.1) if a_terra else grande * clampf(spess * 6.0, 0.16, 0.36))
	m.set_shader_parameter("alto", clampf(spess * 12.0, 0.35, 0.8) if a_terra else grande * 0.14)
	m.set_shader_parameter("seme", randf() * 50.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-grande, -1.0, -grande) - Vector3.ONE * 0.5, Vector3(grande * 2.0, 2.0, grande * 2.0) + Vector3.ONE)
	fx.add_child(mi)
	if a_terra:
		var p := maxf(0.6, r1 * 0.7)
		asse = Vector3(Dati.altezza(pos.x - p, pos.z) - Dati.altezza(pos.x + p, pos.z), 2.0 * p, Dati.altezza(pos.x, pos.z - p) - Dati.altezza(pos.x, pos.z + p))
		pos.y = suolo + 0.03
	mi.global_transform = Transform3D(base(asse), pos)
	fx._anima(m, durata * (1.35 if a_terra else 1.1), mi)


## Una spada di luce che cade di punta su un punto, resta piantata un momento e si sbriciola.
static func lama_cade(fx: Effetti, pos: Vector3, c1: Color, c2: Color, grado: int, lung: float, ritardo := 0.0, resta := 0.5, pende := Vector3.ZERO) -> void:
	if ritardo > 0.0:
		fx._dopo(ritardo, lama_cade.bind(fx, pos, c1, c2, grado, lung, 0.0, resta, pende))
		return
	var m := mat(c1, c2, 0.42, 1.9, 4.0, 0.6)
	var s := spadone(m, grado, lung, true)
	s.basis = base(SU + pende)
	nasce(fx, s, m, 0.16 + resta + 0.3, pos + (SU + pende).normalized() * 17.0)
	vola(s, pos - Vector3(0, lung * 0.07, 0), 0.15)
	fx._dopo(0.15, fx.scintille.bind(pos + Vector3(0, 0.3, 0), c2, 12, 7.0, 0.4, -16.0, 0.14))
	fx._dopo(0.15, fx.bagliore.bind(pos + Vector3(0, 0.5, 0), c1.lightened(0.3), lung * 0.45, 0.2))


## Risonanza: il colpo finale colpisce tutti attorno al bersaglio — una figura del tema su ogni nemico vicino.
static func _risonanza(fx: Effetti, c: Dictionary) -> void:
	var R := float(Dati.gioco.COMBAT.risRaggio)
	var la: Vector3 = c.la
	onda(fx, la + Vector3(0, 0.5, 0), SU, c.colore, c.c2, 0.6, R, 0.45, 0.05)
	fx.scuoti(0.5)
	var vicini: Array = TecnicheDestriero._nemici(fx, c.da, la, R, 7)
	if vicini.is_empty():
		# nessuno attorno (o scena di prova): la figura cade in cerchio
		for i in range(5):
			var a := TAU * i / 5.0 + randf()
			vicini.append(la + Vector3(cos(a), 0, sin(a)) * R * 0.6)
	var k := 0
	for v in vicini:
		var p: Vector3 = (v as Entita).global_position if v is Entita else v
		if v is Entita and v == c.su:
			continue
		k += 1
		match String(c.tema):
			"fulmine":
				lama_cade(fx, p, c.colore, c.c2, 2, 3.4, 0.08 + 0.05 * k, 0.35)
				fx._dopo(0.23 + 0.05 * k, TecnicheDestriero._saetta_cielo.bind(fx, p, c.colore, 12.0, 2.6, 0.28, 6))
			"roccia":
				fx._dopo(0.06 * k, fx.lastre.bind(p, 1.1, 4, 2.0, 0.8, c.c3))
				fx._dopo(0.06 * k, fx.schegge.bind(p + Vector3(0, 0.4, 0), 8, 6.0))
			"fiamma":
				fx._dopo(0.05 * k, _pugno_vola.bind(fx, p + Vector3(0, 6.0, 0), p + Vector3(0, 0.9, 0), c.colore, c.c2, 1.3, 0.1))
				fx._dopo(0.05 * k + 0.1, fx.fiamme.bind(p, c.colore, 10, 0.5, 2.0, 0.6))
			"loto":
				fx._dopo(0.06 * k, _sboccia.bind(fx, p, c.colore, c.c2, 6, 0.9, 0.9))
			"astrale":
				fx._dopo(0.05 * k, _lancia_cade.bind(fx, p, c.c2, c.colore, 3.2, Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), 0.35))
			"giada":
				fx._dopo(0.06 * k, fx.colonna.bind(p, c.colore, 0.55, 4.5, 0.9))
				fx._dopo(0.06 * k, fx.petali.bind(p + Vector3(0, 2.6, 0), c.c2, 8, 0.6, 1.2, -0.8, Vector2(0.1, 0.3), true, c.colore))
			_:
				lama_cade(fx, p, c.colore, c.c2, 1, 3.0, 0.06 + 0.05 * k, 0.3)


# ====================================================================== Lama — acciaio, fulmine, roccia
## Squarcio: la lama di luce che spazza davanti a chi colpisce, la mezzaluna e le schegge d'acciaio sul bersaglio.
## Dal grado Esperta il colpo è una croce (un secondo fendente di ritorno).
static func _squarcio(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var dir := _dir(c)
	var yaw := atan2(dir.x, dir.z)
	var verso := 1.0 if randf() < 0.5 else -1.0
	var colpi := 2 if g >= 2 else 1
	for i in range(colpi):
		var v := verso * (1.0 if i == 0 else -1.0)
		var inc := v * randf_range(0.25, 0.6)
		fx._dopo(0.09 * i, _spazzata.bind(fx, (c.qui as Vector3) + Vector3(0, 1.3, 0), yaw, v, inc, col, 2.5 + 0.22 * g, maxi(1, g)))
		fx._dopo(0.09 * i + 0.03, fx.taglio.bind((c.qui as Vector3) + Vector3(0, 1.25, 0), da.r, col, (2.6 + 0.2 * g), 2.4, 0.24, -inc))
	var p := _petto(c)
	fx._dopo(0.06, fx.scintille.bind(p, c2, 12 + 3 * g, 8.0, 0.38, -18.0, 0.12))
	fx._dopo(0.06, fx.bagliore.bind(p, col.lightened(0.3), 1.5 + 0.15 * g, 0.14))


## La spada spettrale che ruota attorno a un perno (la spalla): da un lato all'altro in un sesto di secondo.
static func _spazzata(fx: Effetti, perno_pos: Vector3, yaw: float, verso: float, inclina: float, col: Color, lung: float, grado: int, ampiezza := 1.35, tempo := 0.15) -> void:
	var m := mat(col, Color.WHITE.lerp(col, 0.25), 0.28, 1.5, 4.0, 0.45)
	var perno := Node3D.new()
	fx.add_child(perno)
	perno.global_position = perno_pos
	perno.rotation = Vector3(0, yaw + verso * ampiezza, inclina)
	var s := spadone(m, grado, lung)
	s.rotation.x = PI * 0.5            # la lama (+Y) guarda avanti (+Z del perno)
	s.position.z = 0.35
	perno.add_child(s)
	perno.create_tween().tween_property(perno, "rotation:y", yaw - verso * ampiezza, tempo).set_trans(Tween.TRANS_SINE)
	fx._anima(m, tempo + 0.16, perno)


## Fendente Rotante: una ruota di spade di luce che gira attorno a chi colpisce (tre, poi quattro e cinque col grado).
static func _fendente(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var R: float = float(c.raggio)
	var qui: Vector3 = c.qui
	var quante := 3 + int(g / 2.0)
	var m := mat(col, Color.WHITE.lerp(col, 0.2), 0.3, 1.5, 4.0, 0.5)
	var perno := Node3D.new()
	fx.add_child(perno)
	perno.global_position = qui + Vector3(0, 1.05, 0)
	perno.rotation.y = randf() * TAU
	for i in range(quante):
		var a := TAU * i / quante
		var s := spadone(m, maxi(1, g), R * 0.62)
		s.basis = base(Vector3(sin(a), 0.06, cos(a)), SU)
		s.position = Vector3(sin(a), 0, cos(a)) * R * 0.34
		perno.add_child(s)
	var t := perno.create_tween().set_parallel()
	t.tween_property(perno, "rotation:y", perno.rotation.y - TAU * 1.15, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(perno, "position:y", perno.position.y + 0.25, 0.36)
	fx._anima(m, 0.5, perno)
	TecnicheDestriero._mezzaluna(fx, qui + Vector3(0, 1.1, 0), (c.da as Entita).r, col, R * 0.98, TAU, 0.34, 0.0, 0.9, 0.5)
	fx._dopo(0.08, TecnicheDestriero._mezzaluna.bind(fx, qui + Vector3(0, 1.35, 0), (c.da as Entita).r + 1.0, c2, R * 0.8, TAU, 0.3, 0.12, 0.93, 0.3))
	fx.scintille(qui + Vector3(0, 1.0, 0), c2, 22 + 4 * g, 9.0, 0.42, -12.0, 0.12)
	fx.scuoti(0.2)


## Affondo dell'Ira: l'ira prende fuoco addosso, poi una spada di luce lunga sei metri parte da dietro le spalle e
## trapassa il bersaglio di punta. Col grado le si affiancano altre lame.
static func _affondo(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var qui: Vector3 = c.qui
	var dir := _dir(c)
	var lato := SU.cross(dir).normalized()
	var p := _petto(c)
	var ira := c2.lerp(Color(1.0, 0.16, 0.05), 0.55)
	# la carica: l'ira che sale
	fx.fiamme(qui, ira, 12, 0.45, 2.3, 0.45)
	fx.bagliore(c.mano, ira, 2.2, 0.2)
	var lung := 6.0 + 0.5 * g
	var asse := (-dir + SU * 0.1).normalized()          # +Y della spada: dalla punta verso l'elsa
	var m := mat(ira, Color(1.0, 0.72, 0.3), 0.45, 1.5, 2.2, 0.55)
	var s := spadone(m, maxi(2, g), lung, true)
	s.basis = base(asse, SU)
	nasce(fx, s, m, 0.72, qui + Vector3(0, 1.5, 0) - dir * 0.6)
	vola(s, p + dir * 2.6, 0.12, 0.1)
	# lame di scorta ai lati
	var scorta := 0 if g < 2 else (2 if g < 4 else 4)
	for i in range(scorta):
		var segno := 1.0 if i % 2 == 0 else -1.0
		var fuori := (0.9 + 0.7 * int(i / 2.0)) * segno
		var m2 := mat(col, col.lightened(0.45), 0.3, 1.3, 3.0, 0.5)
		var s2 := spadone(m2, maxi(1, g - 1), lung * 0.55, true)
		s2.basis = base(asse, SU)
		nasce(fx, s2, m2, 0.62, qui + Vector3(0, 1.3 + 0.25 * int(i / 2.0), 0) - dir * 1.2 + lato * fuori)
		vola(s2, p + dir * 1.6 + lato * fuori * 0.45, 0.12, 0.15 + 0.03 * i)
	# l'impatto: onda d'urto in piedi attorno alla lama, croce di tagli, schegge in avanti
	var t0 := 0.2
	fx._dopo(t0, onda.bind(fx, p, dir, ira, Color(1.0, 0.9, 0.6), 0.4, 2.6 + 0.2 * g, 0.34, 0.06))
	fx._dopo(t0 + 0.06, onda.bind(fx, p + dir * 1.2, dir, col, Color.WHITE, 0.3, 1.7, 0.3, 0.05))
	var yaw := atan2(dir.x, dir.z)
	fx._dopo(t0, fx.taglio.bind(p, yaw, ira, 2.6, 2.4, 0.3, 1.25))
	fx._dopo(t0 + 0.04, fx.taglio.bind(p, yaw, c2, 2.9, 2.4, 0.3, -1.25))
	fx._dopo(t0, fx.scintille.bind(p, c2, 34, 11.0, 0.5, -16.0, 0.14))
	fx._dopo(t0, fx.bagliore.bind(p, Color(1.0, 0.85, 0.6), 3.4, 0.2))
	fx._dopo(t0, fx.raggio_luce.bind(qui + Vector3(0, 1.4, 0), p + dir * 2.6, ira, 0.45, 0.3))
	fx._dopo(t0, fx.scuoti.bind(0.55))


## Lama del Tuono: una spada di fulmine alta come una casa cade dal cielo sul bersaglio, resta piantata a scaricare
## archi elettrici attorno (e sui nemici vicini), poi esplode. Dal grado Maestra le cadono accanto due lame minori.
static func _lama_tuono(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var g: int = c.g
	var la: Vector3 = c.la
	var dir := _dir(c)
	var lung := 7.0 + 0.6 * g
	# il cielo si accende sopra il bersaglio
	fx.bagliore(la + Vector3(0, 13.0, 0), c2, 7.0, 0.3)
	fx.bagliore(c.mano, col, 2.0, 0.2)
	var m := mat(col, c2, 0.5, 2.2, 1.8, 0.7)
	var s := spadone(m, maxi(2, g), lung, true)
	var pende := -dir * 0.16
	s.basis = base(SU + pende, dir)
	nasce(fx, s, m, 1.05, la + (SU + pende).normalized() * 19.0)
	vola(s, la - Vector3(0, lung * 0.08, 0), 0.15, 0.05)
	var t0 := 0.2
	fx._dopo(t0, TecnicheDestriero._saetta_cielo.bind(fx, la, c2, 17.0, 5.0, 0.36, 18))
	fx._dopo(t0, fx.lampo.bind(la + Vector3(0, 2.0, 0), col, 7.0, 13.0, 0.4))
	fx._dopo(t0, onda.bind(fx, la + Vector3(0, 0.35, 0), SU, col, c2, 0.5, 4.4 + 0.3 * g, 0.4, 0.05))
	fx._dopo(t0 + 0.07, onda.bind(fx, la + Vector3(0, 1.6, 0), SU, c3, c2, 0.4, 2.8, 0.36, 0.04))
	fx._dopo(t0, fx.scuoti.bind(0.75))
	fx._dopo(t0, fx.schegge.bind(la + Vector3(0, 0.3, 0), 10, 7.0))
	# la lama piantata scarica attorno
	for i in range(5 + g):
		var a := randf() * TAU
		var d := randf_range(1.6, 3.8)
		var su := la + Vector3(randf_range(-0.2, 0.2), randf_range(1.2, lung * 0.7), randf_range(-0.2, 0.2))
		var giu := Dati.suolo(la.x + cos(a) * d, la.z + sin(a) * d) + Vector3(0, 0.1, 0)
		fx._dopo(t0 + 0.04 + 0.07 * i, TecnicheDestriero._arco_elettrico.bind(fx, su, giu, c2, col, 0.22, 0.04, 0.4, 2))
		fx._dopo(t0 + 0.04 + 0.07 * i, fx.scintille.bind(giu, c2, 5, 4.0, 0.3, -10.0, 0.12))
	for q: Entita in TecnicheDestriero._nemici(fx, c.da, la, 5.5, 4):
		if q != c.su:
			fx._dopo(t0 + 0.1, TecnicheDestriero._arco_elettrico.bind(fx, la + Vector3(0, lung * 0.45, 0), q.petto(), c2, c3, 0.4, 0.05, 0.5, 3))
	if g >= 3:
		for sgn: float in [-1.0, 1.0]:
			var lato: Vector3 = SU.cross(dir).normalized() * sgn * 2.3 + dir * 0.6
			var pp := Dati.suolo(la.x + lato.x, la.z + lato.z)
			lama_cade(fx, pp, col, c2, 2, lung * 0.5, t0 + 0.05, 0.45, lato.normalized() * 0.2)
			fx._dopo(t0 + 0.2, TecnicheDestriero._saetta_cielo.bind(fx, pp, c2, 11.0, 2.4, 0.26, 6))
	# lo scoppio finale
	fx._dopo(0.86, fx.scintille.bind(la + Vector3(0, lung * 0.4, 0), c2, 30, 9.0, 0.6, -8.0, 0.16))
	fx._dopo(0.86, fx.bagliore.bind(la + Vector3(0, lung * 0.4, 0), col.lightened(0.3), 5.0, 0.25))


## Maglio di roccia con le fasce incise che ardono. Origine al centro della testa, manico lungo +Y.
static func _maglio(col: Color, k: float) -> Node3D:
	var n := Node3D.new()
	var sasso := Effetti._mat_sasso()
	var brace := Edifici.mat(col, 0.5, 0.0, 3.0)
	Forme.scatola(Vector3(1.9, 1.25, 1.25) * k, Vector3.ZERO, sasso, n)
	for x: float in [-0.62, 0.62]:
		Forme.scatola(Vector3(0.16, 1.33, 1.33) * k, Vector3(x * k, 0, 0), brace, n)
	Forme.scatola(Vector3(2.02, 0.5, 0.5) * k, Vector3.ZERO, sasso, n, Vector3(PI * 0.25, 0, 0))
	Forme.cil(0.13 * k, 0.16 * k, 3.4 * k, Vector3(0, 2.2 * k, 0), sasso, n, Vector3.ZERO, 7)
	Forme.cil(0.2 * k, 0.2 * k, 0.22 * k, Vector3(0, 3.9 * k, 0), brace, n, Vector3.ZERO, 7)
	for q in n.find_children("*", "MeshInstance3D", true, false):
		(q as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Martello della Montagna: un maglio di roccia grande come un carro cala dall'alto sul bersaglio; la terra si apre,
## le lastre spuntano in corona e il maglio va in pezzi. Dal grado Maestra una seconda corona più larga.
static func _martello(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c3: Color = c.c3
	var g: int = c.g
	var k: float = c.k
	var qui: Vector3 = c.qui
	var la: Vector3 = c.la
	var dir := _dir(c)
	var maglio := _maglio(c3, 0.85 + 0.07 * g)
	fx.add_child(maglio)
	maglio.global_transform = Transform3D(base((-dir * 1.0 + SU * 0.15).normalized(), SU), qui + Vector3(0, 6.5, 0) - dir * 1.2)
	maglio.scale = Vector3.ONE * 0.3
	var t := maglio.create_tween().set_parallel()
	t.tween_property(maglio, "scale", Vector3.ONE, 0.1)
	t.tween_property(maglio, "global_position", la + Vector3(0, 0.55, 0), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(maglio, "quaternion", Quaternion(base((-dir * 0.75 + SU * 0.65).normalized(), SU)), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_interval(0.34)
	t.chain().tween_property(maglio, "scale", Vector3.ONE * 0.05, 0.12)
	t.chain().tween_callback(maglio.queue_free)
	fx.polvere(qui, 1.2, 8)
	var t0 := 0.2
	var r := 2.7 * k
	fx._dopo(t0, fx.lastre.bind(la, r, 8 + g, 2.4 * k, 1.0, c3))
	fx._dopo(t0, fx.schegge.bind(la + Vector3(0, 0.5, 0), 22, 9.0))
	fx._dopo(t0, fx.polvere.bind(la, r * 1.3, 32))
	fx._dopo(t0, fx.crepe.bind(la, col.lerp(c3, 0.3), r * 1.35, 2.8))
	fx._dopo(t0, onda.bind(fx, la + Vector3(0, 0.3, 0), SU, c3, col, 0.6, r * 1.6, 0.42, 0.06))
	fx._dopo(t0, fx.bagliore.bind(la + Vector3(0, 0.6, 0), col.lightened(0.3), r * 1.2, 0.22))
	fx._dopo(t0, fx.scuoti.bind(0.95))
	fx._dopo(t0 + 0.4, fx.schegge.bind(la + Vector3(0, 0.9, 0), 14, 6.0))       # il maglio va in pezzi
	if g >= 3:
		fx._dopo(t0 + 0.22, fx.lastre.bind(la, r * 1.75, 10, 1.6 * k, 0.8, c3))
		fx._dopo(t0 + 0.22, fx.polvere.bind(la, r * 2.0, 18))
		fx._dopo(t0 + 0.22, fx.scuoti.bind(0.4))


## Radici della Montagna: la roccia sale a ondate attorno a chi provoca, un filo di brace tira ogni nemico verso di
## lui, e le scaglie di pietra gli si chiudono addosso (Pelle di Pietra).
static func _radici(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var g: int = c.g
	var qui: Vector3 = c.qui
	var R: float = float(c.raggio)
	for i in range(3):
		var r := R * (0.3 + 0.32 * i)
		fx._dopo(0.11 * i, fx.lastre.bind(qui, r, 6 + 2 * i + g, 1.3 + 0.35 * i, 0.9, c3))
		fx._dopo(0.11 * i, fx.polvere.bind(qui, r, 10 + 4 * i))
	onda(fx, qui + Vector3(0, 0.4, 0), SU, c3, col, 0.8, R, 0.5, 0.035)
	fx.scuoti(0.6)
	# la provocazione: un filo di brace da ogni nemico al petto di chi provoca
	for q: Entita in TecnicheDestriero._nemici(fx, da, qui, R, 8):
		fx._dopo(0.12, fx.raggio_luce.bind(q.petto(), da.petto(), c3, 0.22, 0.45))
		fx._dopo(0.12, fx.bagliore.bind(q.testa(), c3, 1.4, 0.3))
	# la pelle di pietra: scaglie che si chiudono sul corpo
	var sasso := Effetti._mat_sasso()
	for i in range(7 + g):
		var a := TAU * i / (7.0 + g) + randf() * 0.3
		var h := 0.35 + 1.5 * randf()
		var sc := Forme.scatola(Vector3(0.34, 0.42, 0.1), Vector3(sin(a) * 1.9, h, cos(a) * 1.9), sasso, da)
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sc.rotation = Vector3(randf_range(-0.3, 0.3), a, randf_range(-0.4, 0.4))
		var t := sc.create_tween()
		t.tween_interval(0.1 + 0.02 * i)
		t.tween_property(sc, "position", Vector3(sin(a) * 0.42, h, cos(a) * 0.42), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_interval(0.35)
		t.tween_property(sc, "scale", Vector3.ONE * 0.05, 0.2)
		t.tween_callback(sc.queue_free)
	fx._dopo(0.36, fx.cupola.bind(qui, 1.45, col, c2, 0.9))
	fx._dopo(0.36, fx.bagliore.bind(da.petto(), col, 2.6, 0.25))


# ====================================================================== altri attrezzi (Monaco, Mistico)
## Pugno chiuso fatto di blocchi, nocche verso +Y. s = larghezza in metri.
static func pugno(m: Material, s: float) -> Node3D:
	var n := Node3D.new()
	Forme.scatola(Vector3(1.0, 0.85, 0.82) * s, Vector3.ZERO, m, n)
	for i in range(4):
		Forme.scatola(Vector3(0.22, 0.34, 0.78) * s, Vector3((i - 1.5) * 0.25, 0.52, -0.02) * s, m, n, Vector3(0.12, 0, 0))
	Forme.scatola(Vector3(0.26, 0.6, 0.3) * s, Vector3(0.58, 0.18, 0.3) * s, m, n, Vector3(0, 0, -0.25))
	Forme.cil(0.36 * s, 0.3 * s, 0.7 * s, Vector3(0, -0.72, 0) * s, m, n, Vector3.ZERO, 8)
	vesti(n, m)
	return n


## Mano aperta: il palmo guarda +Y, le dita vanno verso +Z. s = larghezza del palmo in metri.
static func palmo(m: Material, s: float) -> Node3D:
	var n := Node3D.new()
	Forme.scatola(Vector3(1.0, 0.24, 1.05) * s, Vector3.ZERO, m, n)
	for i in range(4):
		var lungo: float = [0.78, 0.92, 0.86, 0.66][i]
		Forme.scatola(Vector3(0.2, 0.2, lungo) * s, Vector3((i - 1.5) * 0.26, 0.0, 0.52 + lungo * 0.5) * s, m, n, Vector3(-0.1, (i - 1.5) * -0.06, 0))
	Forme.scatola(Vector3(0.24, 0.22, 0.62) * s, Vector3(-0.68, 0.0, 0.1) * s, m, n, Vector3(0, 0.75, 0))
	vesti(n, m)
	return n


## Un pugno di luce che vola da un punto all'altro e si sbriciola all'arrivo.
static func _pugno_vola(fx: Effetti, da: Vector3, a: Vector3, c1: Color, c2: Color, s: float, tempo := 0.08) -> void:
	var m := mat(c1, c2, 0.42, 1.4, 3.0 / maxf(s, 0.3), 0.45)
	var n := pugno(m, s)
	fx.add_child(n)
	n.global_transform = Transform3D(base(a - da, SU), da)
	vola(n, a, tempo)
	fx._anima(m, tempo + 0.22, n)
	fx._dopo(tempo, fx.bagliore.bind(a, c2, 1.0 + s * 1.4, 0.13))
	fx._dopo(tempo, fx.scintille.bind(a, c1, 6 + int(s * 6.0), 6.0, 0.32, -10.0, 0.12))


## Loto di luce: `quanti` petali attorno all'asse Y. Torna [nodo, perni] (ogni perno si inclina: 1,3 chiuso, 0,15 aperto).
static func loto(m: Material, quanti: int, lung: float, chiuso := 1.3) -> Array:
	var n := Node3D.new()
	var perni: Array = []
	for i in range(quanti):
		var giro := Node3D.new()
		giro.rotation.y = TAU * i / quanti
		n.add_child(giro)
		var perno := Node3D.new()
		perno.rotation.z = chiuso
		giro.add_child(perno)
		Forme.foglia(lung, lung * 0.34, m, perno, Vector3.ZERO, Vector3(PI * 0.5, 0, 0), 0.02)
		perni.append(perno)
	vesti(n, m)
	return [n, perni]


## Un loto che sboccia in un punto: i petali si aprono, restano, si sbriciolano.
static func _sboccia(fx: Effetti, pos: Vector3, c1: Color, c2: Color, quanti: int, lung: float, durata: float) -> void:
	var m := mat(c1, c2, 0.5, 1.3, 3.0, 0.6)
	for giro in range(2):
		var l: Array = loto(m, quanti, lung * (1.0 if giro == 0 else 0.62), 1.4)
		var n: Node3D = l[0]
		fx.add_child(n)
		n.global_position = pos + Vector3(0, 0.08 + 0.1 * giro, 0)
		n.rotation.y = randf() * TAU
		for perno: Node3D in l[1]:
			perno.create_tween().tween_property(perno, "rotation:z", 0.18 + 0.5 * giro, durata * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		n.create_tween().tween_property(n, "rotation:y", n.rotation.y + 0.9, durata)
		if giro == 0:
			fx._anima(m, durata, n)
		else:
			fx._dopo(durata, n.queue_free)


## Ala di luce: un ventaglio di penne nel piano XY, dalla spalla (origine) verso +X.
static func ala(m: Material, penne: int, lung: float) -> Node3D:
	var n := Node3D.new()
	for i in range(penne):
		var t := i / maxf(1.0, penne - 1.0)
		Forme.foglia(lung * (1.0 - 0.45 * t), lung * 0.13, m, n, Vector3.ZERO, Vector3(0, 0, 0.5 - 1.25 * t), 0.02)
	vesti(n, m)
	return n


## Lancia di luce: la punta sta nell'origine, l'asta va verso +Y.
static func lancia(m: Material, lung: float) -> Node3D:
	var n := Node3D.new()
	var r := lung * 0.035
	Forme.cil(r, 0.0, lung * 0.24, Vector3(0, lung * 0.12, 0), m, n, Vector3.ZERO, 4)
	Forme.cil(r * 0.32, r * 0.32, lung * 0.76, Vector3(0, lung * 0.62, 0), m, n, Vector3.ZERO, 5)
	for sgn: float in [-1.0, 1.0]:
		Forme.foglia(lung * 0.2, lung * 0.05, m, n, Vector3(0, lung * 0.25, 0), Vector3(0, 0, (PI * 0.5 - sgn * 0.9)), 0.02)
	Forme.anello(r * 1.5, r * 0.25, m, n, Vector3(0, lung * 0.3, 0))
	vesti(n, m)
	return n


## Una lancia di luce che cade su un punto (asse = verticale + pende), resta piantata e svanisce.
static func _lancia_cade(fx: Effetti, pos: Vector3, c1: Color, c2: Color, lung: float, pende: Vector3, resta: float) -> void:
	var m := mat(c1, c2, 0.5, 1.7, 14.0 / lung, 0.6)
	var n := lancia(m, lung)
	n.basis = base(SU + pende)
	nasce(fx, n, m, 0.13 + resta + 0.25, pos + (SU + pende).normalized() * 16.0)
	vola(n, pos - Vector3(0, lung * 0.06, 0), 0.12)
	fx._dopo(0.12, fx.stelle.bind(pos + Vector3(0, 0.5, 0), c1, 8, 4.0, 0.5, 0.5, 0.24))
	fx._dopo(0.12, fx.bagliore.bind(pos + Vector3(0, 0.6, 0), c1, lung * 0.5, 0.2))


## Scaglie che arrivano da attorno e si chiudono sul corpo (pietra, bronzo, giada), poi svaniscono.
static func _scaglie(su: Node3D, materiale: Material, quante: int, misura := Vector3(0.34, 0.42, 0.1), da_r := 1.9, a_r := 0.42, alto := 1.5) -> void:
	for i in range(quante):
		var a := TAU * i / quante + randf() * 0.3
		var h := 0.35 + alto * randf()
		var sc := Forme.scatola(misura, Vector3(sin(a) * da_r, h, cos(a) * da_r), materiale, su)
		sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sc.rotation = Vector3(randf_range(-0.3, 0.3), a, randf_range(-0.4, 0.4))
		var t := sc.create_tween()
		t.tween_interval(0.08 + 0.02 * i)
		t.tween_property(sc, "position", Vector3(sin(a) * a_r, h, cos(a) * a_r), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_interval(0.4)
		t.tween_property(sc, "scale", Vector3.ONE * 0.05, 0.2)
		t.tween_callback(sc.queue_free)


## Fascio pieno fra due punti: un cilindro di luce con l'anima chiara (onde di chi, giudizi).
static func fascio(fx: Effetti, da: Vector3, a: Vector3, c1: Color, c2: Color, raggio: float, durata: float) -> void:
	var d := a - da
	if d.length() < 0.3:
		return
	for k in range(2):
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = raggio * (1.0 if k == 0 else 0.45)
		cm.bottom_radius = cm.top_radius * 0.75
		cm.height = d.length()
		cm.radial_segments = 32
		cm.cap_top = false
		cm.cap_bottom = false
		mi.mesh = cm
		var m := ShaderMaterial.new()
		m.shader = SH_FASCIO
		m.set_shader_parameter("colore", Color.from_hsv(c1.h, clampf(c1.s, 0.45, 0.85), 1.0))
		m.set_shader_parameter("cuore", c2)
		m.set_shader_parameter("forza", 0.8 if k == 0 else 0.55)
		m.set_shader_parameter("lungo", d.length())
		vesti(mi, m)
		fx.add_child(mi)
		mi.global_transform = Transform3D(base(d, SU), (da + a) * 0.5)
		fx._anima(m, durata, mi)


# ====================================================================== Monaco — fiamma del chi, loto
## Pugno di Ferro: un pugno di fuoco grande come uno scudo parte dalla mano e si schianta sul petto del bersaglio.
## Dal grado Esperta sono due, uno per mano.
static func _pugno_ferro(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var dir := _dir(c)
	var lato := SU.cross(dir).normalized()
	var p := _petto(c)
	var verso := 1.0 if randf() < 0.5 else -1.0
	for i in range(2 if g >= 2 else 1):
		var v := verso * (1.0 if i == 0 else -1.0)
		var da: Vector3 = (c.qui as Vector3) + Vector3(0, 1.35, 0) + dir * 0.5 + lato * v * 0.35
		fx._dopo(0.07 * i, _pugno_vola.bind(fx, da, p + lato * v * 0.12, c.colore, c.c2, 0.55 + 0.05 * g, 0.07))
	fx._dopo(0.07, fx.fiamme.bind(p - Vector3(0, 0.5, 0), c.colore, 6 + g, 0.3, 1.3, 0.4))


## Calcio della Gru: due ali di fuoco si aprono ai fianchi e spazzano tutto il giro; penne ardenti restano nell'aria.
static func _calcio_gru(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var R: float = float(c.raggio)
	var qui: Vector3 = c.qui
	var m := mat(col, c2, 0.4, 1.4, 2.0, 0.5)
	var perno := Node3D.new()
	fx.add_child(perno)
	perno.global_position = qui + Vector3(0, 1.15, 0)
	perno.rotation.y = (c.da as Entita).r
	for sgn: float in [-1.0, 1.0]:
		var a := ala(m, 6 + int(g / 2.0), R * 0.9)
		a.rotation = Vector3(-PI * 0.5, 0.0 if sgn > 0.0 else PI, 0)          # il ventaglio disteso, uno per lato
		a.scale = Vector3.ONE * 0.3
		perno.add_child(a)
		a.create_tween().tween_property(a, "scale", Vector3.ONE, 0.12)
	var t := perno.create_tween().set_parallel()
	t.tween_property(perno, "rotation:y", perno.rotation.y - TAU * 1.05, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(perno, "position:y", perno.position.y + 0.5, 0.42)
	fx._anima(m, 0.56, perno)
	TecnicheDestriero._mezzaluna(fx, qui + Vector3(0, 1.0, 0), (c.da as Entita).r, col, R * 0.98, TAU, 0.4, 0.0, 0.88, 0.25)
	fx.petali(qui + Vector3(0, 1.3, 0), c2, 14 + 3 * g, R * 0.55, 1.1, 0.5, Vector2(0.1, 0.42), true, col)
	fx.fiamme(qui, col, 18 + 3 * g, R * 0.55, 1.6, 0.6)
	fx.scuoti(0.25)


## Onda di Chi: il chi si raccoglie fra le mani, poi un fascio largo un braccio investe il bersaglio; anelli corrono
## lungo il fascio e la fiamma esplode dall'altra parte.
static func _onda_chi(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var dir := _dir(c)
	var mano: Vector3 = (c.qui as Vector3) + Vector3(0, 1.35, 0) + dir * 0.7
	var p := _petto(c)
	var oltre := p + dir * 2.2
	# la carica
	fx.bagliore(mano, c2, 1.3, 0.2)
	fx.stelle(mano, c2, 8, 1.5, 0.25, 0.0, 0.2)
	onda(fx, mano, dir, col, c2, 1.4, 0.3, 0.16, 0.05)
	var t0 := 0.15
	var r := 0.42 + 0.05 * g
	fx._dopo(t0, fascio.bind(fx, mano, oltre, col, c2, r, 0.5))
	for i in range(3 + int(g / 2.0)):
		var k := (i + 1.0) / (4.0 + int(g / 2.0))
		fx._dopo(t0 + 0.05 * i, onda.bind(fx, mano.lerp(oltre, k), dir, c2, Color.WHITE, r * 1.1, r * (2.6 + 0.6 * i), 0.3, 0.05))
	fx._dopo(t0 + 0.04, fx.fiamme.bind(p - Vector3(0, 0.9, 0), col, 22 + 3 * g, 0.7, 2.6, 0.7))
	fx._dopo(t0 + 0.04, fx.scintille.bind(p, c2, 30, 10.0, 0.5, -8.0, 0.15))
	fx._dopo(t0 + 0.04, fx.bagliore.bind(p, c2, 3.6, 0.25))
	fx._dopo(t0 + 0.04, fx.lampo.bind(p, col, 5.0, 10.0, 0.3))
	fx._dopo(t0, fx.scuoti.bind(0.6))
	fx._dopo(t0 + 0.3, fx.fiamme.bind(oltre - Vector3(0, 1.0, 0), c.c3, 10, 0.6, 1.8, 0.5))


## Palmo che Spezza: una mano aperta alta due metri si stampa sul bersaglio e gli spezza il lancio.
static func _palmo_chi(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var dir := _dir(c)
	var p := _petto(c)
	var m := mat(c2, Color(1.0, 0.95, 0.8), 0.4, 1.5, 1.6, 0.5)
	var n := palmo(m, 1.25 + 0.1 * g)
	fx.add_child(n)
	n.global_transform = Transform3D(base(dir, SU), (c.qui as Vector3) + Vector3(0, 1.2, 0) + dir * 1.0)
	n.scale = Vector3.ONE * 0.4
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.08)
	vola(n, p + dir * 0.5 - Vector3(0, 0.5, 0), 0.1, 0.03)
	fx._anima(m, 0.5, n)
	var t0 := 0.13
	fx._dopo(t0, onda.bind(fx, p, dir, c2, Color.WHITE, 0.5, 2.4, 0.3, 0.06))
	fx._dopo(t0 + 0.06, onda.bind(fx, p + dir * 0.6, dir, col, c2, 0.4, 1.6, 0.26, 0.05))
	fx._dopo(t0, fx.stelle.bind(p, Color.WHITE, 12, 7.0, 0.4, 0.0, 0.26))
	fx._dopo(t0, fx.scintille.bind(p, col, 18, 8.0, 0.4, -10.0, 0.13))
	fx._dopo(t0, fx.bagliore.bind(p, c2, 2.6, 0.18))
	fx._dopo(t0, fx.scuoti.bind(0.35))


## Raffica dei Cento Pugni: una grandinata di pugni di fuoco da ogni lato, sempre più fitta, e in fondo un pugno
## grande come un carro che chiude il conto.
static func _raffica(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var dir := _dir(c)
	var lato := SU.cross(dir).normalized()
	var p := _petto(c)
	var qui: Vector3 = c.qui
	var quanti := 12 + 4 * g
	for i in range(quanti):
		var da := qui + dir * 0.6 + lato * randf_range(-1.5, 1.5) + Vector3(0, randf_range(0.7, 2.4), 0)
		var a := p + Vector3(randf_range(-0.35, 0.35), randf_range(-0.45, 0.45), randf_range(-0.35, 0.35))
		fx._dopo(0.45 * pow(i / float(quanti), 0.8), _pugno_vola.bind(fx, da, a, col.lerp(c2, randf() * 0.5), c2, randf_range(0.28, 0.42), 0.06))
	fx.fiamme(qui, col, 10, 0.5, 1.8, 0.5)
	var t0 := 0.56
	fx._dopo(t0 - 0.1, _pugno_vola.bind(fx, qui + Vector3(0, 1.7, 0) + dir * 0.3, p + dir * 0.3, c.c3.lerp(col, 0.5), c2, 1.15 + 0.1 * g, 0.1))
	fx._dopo(t0, onda.bind(fx, p, dir, col, c2, 0.5, 3.0 + 0.2 * g, 0.36, 0.06))
	fx._dopo(t0 + 0.07, onda.bind(fx, p + dir * 1.0, dir, c2, Color.WHITE, 0.4, 2.0, 0.3, 0.05))
	fx._dopo(t0, fx.fiamme.bind(p - Vector3(0, 1.0, 0), col, 28, 0.9, 2.8, 0.7))
	fx._dopo(t0, fx.scintille.bind(p, c2, 36, 11.0, 0.5, -10.0, 0.15))
	fx._dopo(t0, fx.bagliore.bind(p, c2, 4.2, 0.25))
	fx._dopo(t0, fx.scuoti.bind(0.75))


## Pelle di Bronzo: piastre di bronzo arrivano da ogni parte e si chiudono sul corpo con un colpo di gong.
static func _pelle_bronzo(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var g: int = c.g
	var bronzo := Edifici.mat(Color(0.78, 0.5, 0.2), 0.32, 0.9, 0.25)
	_scaglie(da, bronzo, 10 + 2 * g, Vector3(0.36, 0.46, 0.06), 2.3, 0.44, 1.55)
	var oro := Color(1.0, 0.72, 0.3)
	fx._dopo(0.34, onda.bind(fx, da.petto(), SU, oro, Color(1.0, 0.92, 0.7), 0.5, 3.2, 0.5, 0.04))
	fx._dopo(0.42, onda.bind(fx, da.petto() + Vector3(0, 0.5, 0), SU, oro, Color.WHITE, 0.4, 2.2, 0.45, 0.03))
	fx._dopo(0.34, fx.cupola.bind(c.qui, 1.45, oro, Color(1.0, 0.9, 0.6), 0.9))
	fx._dopo(0.34, fx.scintille.bind(da.petto(), oro, 22, 5.0, 0.6, -4.0, 0.14))
	fx._dopo(0.34, fx.bagliore.bind(da.petto(), oro, 2.8, 0.25))


## Vortice Interiore: sotto il bersaglio sboccia un loto grande quanto una stanza; i petali girano in un vortice che
## sale e poi si disperdono, con le onde verde giada che curano.
static func _vortice(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var g: int = c.g
	var la: Vector3 = c.la
	fx.petali(c.mano, col, 6, 0.4, 0.7, 0.3, Vector2(0.16, 0.26), false, c2)
	var t0 := 0.1
	fx._dopo(t0, _sboccia.bind(fx, la, col, c2, 8 + g, 1.9 + 0.15 * g, 1.2))
	fx._dopo(t0 + 0.1, fx.spirale.bind(la, col, 1.3, 3.6, 0.9, 3.0, "petalo", 0.22, false))
	fx._dopo(t0 + 0.1, onda.bind(fx, la + Vector3(0, 0.3, 0), SU, c3, Color.WHITE, 0.5, 3.0, 0.5, 0.035))
	fx._dopo(t0 + 0.25, onda.bind(fx, la + Vector3(0, 1.2, 0), SU, c3, c2, 0.4, 2.2, 0.5, 0.03))
	fx._dopo(t0 + 0.12, fx.colonna.bind(la, c3, 0.8, 5.0, 0.8))
	fx._dopo(t0 + 0.45, fx.petali.bind(la + Vector3(0, 1.4, 0), col, 20 + 3 * g, 1.2, 1.3, 1.2, Vector2(0.18, 0.28), false, c2))
	fx._dopo(t0 + 0.12, fx.bagliore.bind(_petto(c), c2, 2.8, 0.25))
	fx._dopo(t0 + 0.12, fx.scuoti.bind(0.4))


## Meditazione: un loto si apre piano sotto chi medita, luci di giada gli salgono attorno.
static func _meditazione(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	_sboccia(fx, qui, c.colore, c.c2, 8, 1.25, 1.7)
	fx.spirale(qui, c.c3, 0.95, 2.6, 1.5, 1.6)
	fx.colonna(qui, c.c3, 0.9, 4.0, 1.5)
	fx._dopo(0.3, fx.petali.bind(qui + Vector3(0, 0.3, 0), c.colore, 12, 0.9, 1.6, 0.9, Vector2(0.16, 0.26), false, c.c2))
	fx._dopo(0.5, onda.bind(fx, qui + Vector3(0, 0.9, 0), SU, c.c3, Color.WHITE, 0.4, 1.8, 0.7, 0.025))


# ====================================================================== Mistico — astri, giada
## Scheggia di stella: un rombo allungato lungo +Y.
static func scheggia(m: Material, lung: float) -> Node3D:
	var n := Node3D.new()
	Forme.cil(0.0, lung * 0.16, lung * 0.62, Vector3(0, lung * 0.19, 0), m, n, Vector3.ZERO, 4)
	Forme.cil(lung * 0.16, 0.0, lung * 0.38, Vector3(0, -lung * 0.31, 0), m, n, Vector3.ZERO, 4)
	vesti(n, m)
	return n


## Un cristallo sfaccettato: punta lunga davanti (+Y), coda corta dietro.
static func cristallo(c1: Color, c2: Color, lung: float) -> Node3D:
	var m := ShaderMaterial.new()
	m.shader = SH_CRISTALLO
	m.set_shader_parameter("colore", Color.from_hsv(c1.h, clampf(c1.s, 0.55, 0.8), 1.0))
	m.set_shader_parameter("cuore", c2)
	m.set_shader_parameter("lungo", lung)
	var n := Node3D.new()
	Forme.cil(0.0, lung * 0.115, lung * 0.66, Vector3(0, lung * 0.17, 0), m, n, Vector3.ZERO, 6)
	Forme.cil(lung * 0.115, 0.0, lung * 0.34, Vector3(0, -lung * 0.33, 0), m, n, Vector3.ZERO, 6)
	vesti(n, m)
	n.set_meta("m", m)
	return n


## La coda di luce di ciò che vola lungo +Y: due piani in croce che partono da `dietro` e si allungano mentre parte.
static func coda_luce(n: Node3D, c1: Color, c2: Color, lunga: float, larga: float, dietro: float, forza := 1.0) -> void:
	var m := ShaderMaterial.new()
	m.shader = SH_CODA
	m.set_shader_parameter("colore", c1)
	m.set_shader_parameter("cuore", c2)
	m.set_shader_parameter("forza", forza)
	var perno := Node3D.new()
	perno.position = Vector3(0, dietro, 0)
	perno.scale = Vector3(1, 0.05, 1)
	n.add_child(perno)
	for i in range(2):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(larga, lunga)
		q.center_offset = Vector3(0, -lunga * 0.5, 0)
		mi.mesh = q
		mi.rotation.y = PI * 0.5 * i
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		perno.add_child(mi)
	perno.create_tween().tween_property(perno, "scale:y", 1.0, 0.12)


## Una scheggia di stella che vola: il cristallo, l'alone, la coda di luce e la polvere d'astri.
static func _scheggia_vola(fx: Effetti, da: Vector3, a: Vector3, c1: Color, c2: Color, lung: float, velocita := 34.0) -> float:
	var n := cristallo(c1, c2, lung)
	fx.add_child(n)
	n.global_transform = Transform3D(base(a - da, SU), da)
	var tempo := maxf(0.06, (a - da).length() / velocita)
	vola(n, a, tempo)
	var dir := (a - da).normalized()
	var b0 := n.basis
	n.create_tween().tween_method(func(k: float) -> void: n.basis = Basis(dir, k * 7.0) * b0, 0.0, 1.0, tempo)      # gira sul suo asse
	var tinta := Color.from_hsv(c1.h, clampf(c1.s, 0.5, 0.75), 1.0)
	TecnicheDestriero._lume(n, lung * 1.25, Color(tinta.r, tinta.g, tinta.b, 0.32))
	coda_luce(n, tinta, c2, lung * 3.4, lung * 0.42, -lung * 0.25)
	TecnicheDestriero._coda(fx, n, "stella", c2, 12, 0.35, 0.2, 0.08)
	fx._anima(n.get_meta("m"), tempo + 0.05, n)
	return tempo


## Dardo di Luce: una scheggia di stella che gira su se stessa, con la coda di polvere d'astri; all'arrivo una
## stella a quattro raggi. Dal grado Esperta due schegge minori le fanno da scorta.
static func _dardo_luce(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var p := _petto(c)
	var mano: Vector3 = c.mano
	fx.stelle(mano, c2, 5, 2.0, 0.4, 0.0, 0.2)
	var tempo := _scheggia_vola(fx, mano, p, c2, Color.WHITE, 0.95 + 0.07 * g)
	if g >= 2:
		var lato := SU.cross(_dir(c)).normalized()
		for sgn: float in [-1.0, 1.0]:
			fx._dopo(0.06, _scheggia_vola.bind(fx, mano + lato * sgn * 0.7 + Vector3(0, 0.4, 0), p, c.c3, c2, 0.4))
	fx._dopo(tempo, TecnicheDestriero._lingua.bind(fx, p, Vector2(1.7, 1.7) * (1.0 + 0.1 * g), c2, col, 0.26, 1, 1.3))
	fx._dopo(tempo, fx.stelle.bind(p, c2, 10 + 2 * g, 4.5, 0.5, 0.0, 0.24))
	fx._dopo(tempo, fx.bagliore.bind(p, col.lightened(0.3), 1.8, 0.16))


## Sfera Celeste: una sfera armillare (il globo e i suoi cerchi che girano) vola sopra i nemici e si spalanca: i cerchi
## diventano onde, una cupola di stelle lampeggia e le stelle piovono su tutta l'area.
static func _sfera_celeste(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var g: int = c.g
	var la: Vector3 = c.la
	var R: float = float(c.raggio)
	var m := mat(c3, c2, 0.5, 1.5, 4.0, 0.75)
	var n := Node3D.new()
	Forme.sfera(0.34, Vector3.ZERO, m, n)
	var cerchi: Array = []
	for i in range(3):
		var perno := Node3D.new()
		perno.rotation = Vector3(0.5 + 0.9 * i, 0, 1.0 * i)
		n.add_child(perno)
		Forme.anello(0.55 + 0.12 * i, 0.03, m, perno, Vector3.ZERO)
		cerchi.append(perno)
	vesti(n, m)
	var centro := la + Vector3(0, 1.4, 0)
	nasce(fx, n, m, 0.5, c.mano)
	vola(n, centro, 0.26, 0.0, true)
	for i in range(3):
		(cerchi[i] as Node3D).create_tween().tween_property(cerchi[i], "rotation:y", TAU * (1.5 + 0.5 * i), 0.5)
	var t := n.create_tween()
	t.tween_interval(0.26)
	t.tween_property(n, "scale", Vector3.ONE * (2.2 + 0.2 * g), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	TecnicheDestriero._coda(fx, n, "stella", c2, 14, 0.4, 0.24, 0.1)
	var t0 := 0.3
	for i in range(3):
		fx._dopo(t0 + 0.07 * i, onda.bind(fx, centro - Vector3(0, 0.45 * i, 0), SU + Vector3(0.25 * (i - 1), 0, 0.2 * (1 - i)), col if i != 1 else c2, c2, 0.6, R * (0.7 + 0.15 * i), 0.45, 0.03))
	fx._dopo(t0, fx.cupola.bind(la, R * 0.8, col, c2, 0.7))
	fx._dopo(t0, fx.stelle.bind(centro, c2, 18 + 3 * g, 6.0, 0.8, 0.0, 0.28))
	fx._dopo(t0, fx.pioggia_stelle.bind(la, R * 0.9, 0.9, 10 + 4 * g, c2))
	fx._dopo(t0, fx.bagliore.bind(centro, c2, R * 0.9, 0.25))
	fx._dopo(t0, fx.scuoti.bind(0.3))


## Lancia di Luce: una lancia lunga otto metri scende di sbieco dal cielo e inchioda il bersaglio; attorno le si
## piantano a ventaglio le lance minori (sempre di più col grado), poi tutto diventa polvere di stelle.
static func _lancia_luce(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var g: int = c.g
	var la: Vector3 = c.la
	var dir := _dir(c)
	var lung := 8.0 + 0.5 * g
	fx.bagliore(c.mano, c2, 2.0, 0.2)
	var pende := -dir * 0.42
	var m := mat(c2, Color.WHITE, 0.55, 1.8, 14.0 / lung, 0.68)
	var n := lancia(m, lung)
	n.basis = base(SU + pende, dir)
	nasce(fx, n, m, 0.95, la + (SU + pende).normalized() * 20.0)
	vola(n, la - (SU + pende).normalized() * lung * 0.05, 0.13, 0.06)
	var t0 := 0.2
	fx._dopo(t0, fx.colonna.bind(la, c2, 1.2, 11.0, 0.55))
	fx._dopo(t0, onda.bind(fx, la + Vector3(0, 0.4, 0), SU, c2, Color.WHITE, 0.5, 3.6 + 0.2 * g, 0.4, 0.045))
	fx._dopo(t0 + 0.08, onda.bind(fx, la + Vector3(0, 1.8, 0), SU + pende, col, c2, 0.4, 2.2, 0.36, 0.035))
	fx._dopo(t0, fx.stelle.bind(la + Vector3(0, 1.0, 0), c2, 18, 6.0, 0.8, 0.0, 0.28))
	fx._dopo(t0, fx.lampo.bind(la + Vector3(0, 2.0, 0), c2, 6.0, 12.0, 0.35))
	fx._dopo(t0, fx.scuoti.bind(0.6))
	var quante := 3 + g
	for i in range(quante):
		var a := atan2(-dir.x, -dir.z) + (i - (quante - 1) * 0.5) * (2.4 / quante)
		var fuori := Vector3(sin(a), 0, cos(a))
		var pp := Dati.suolo(la.x + fuori.x * 1.7, la.z + fuori.z * 1.7)
		fx._dopo(t0 + 0.04 + 0.03 * i, _lancia_cade.bind(fx, pp, c3 if i % 2 == 0 else c2, Color.WHITE, lung * 0.42, fuori * 0.55, 0.4))
	fx._dopo(0.9, fx.stelle.bind(la + Vector3(0, lung * 0.35, 0), c2, 22, 5.0, 0.8, 0.8, 0.26))


## Giudizio del Cielo: sopra il bersaglio si apre la porta del cielo (due cerchi che girano uno dentro l'altro, con le
## stelle incastonate); ne scende una colonna di luce larga quanto una torre, il vento d'astri le sale attorno e la
## porta si richiude.
static func _giudizio_cielo(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var g: int = c.g
	var la: Vector3 = c.la
	var alto := la + Vector3(0, 7.2, 0)
	_porta(fx, mat(c2, Color.WHITE, 0.6, 1.7, 1.5, 0.75), alto, 3.3, 1.0)
	fx.bagliore(c.mano, c2, 2.0, 0.2)
	var t0 := 0.24
	fx._dopo(t0, fascio.bind(fx, alto, la, c2, Color(1.0, 0.97, 0.85), 1.4 + 0.1 * g, 0.6))
	fx._dopo(t0, fx.colonna.bind(la, col, 2.0, 7.5, 0.65))
	fx._dopo(t0, fx.spirale.bind(la, c3, 2.3, 5.5, 0.8, 3.0, "stella", 0.28))
	fx._dopo(t0, onda.bind(fx, la + Vector3(0, 0.4, 0), SU, c2, Color.WHITE, 0.8, 5.0 + 0.3 * g, 0.45, 0.04))
	fx._dopo(t0 + 0.1, onda.bind(fx, la + Vector3(0, 2.4, 0), SU, c3, c2, 0.6, 3.2, 0.4, 0.035))
	fx._dopo(t0, fx.stelle.bind(la + Vector3(0, 1.0, 0), c2, 22, 6.0, 0.9, 0.0, 0.3))
	fx._dopo(t0, fx.lampo.bind(la + Vector3(0, 2.5, 0), c2, 7.0, 14.0, 0.4))
	fx._dopo(t0, fx.scuoti.bind(0.7))
	for i in range(2 + g):
		var a := randf() * TAU
		var giu := Dati.suolo(la.x + cos(a) * randf_range(2.0, 4.2), la.z + sin(a) * randf_range(2.0, 4.2))
		fx._dopo(t0 + 0.08 + 0.06 * i, fx.raggio_luce.bind(alto + Vector3(cos(a), 0, sin(a)) * 3.0, giu, c3, 0.5, 0.3))
		fx._dopo(t0 + 0.08 + 0.06 * i, fx.stelle.bind(giu + Vector3(0, 0.4, 0), c2, 6, 3.5, 0.5, 0.5, 0.22))


## Sigillo del Silenzio: i talismani volano dalla mano, girano attorno alla testa del bersaglio, si stringono e bruciano.
static func _sigillo(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	if not _vivo(c.su):
		return
	var su: Entita = c.su
	var testa := su.testa() - Vector3(0, 0.25, 0)
	var carta := StandardMaterial3D.new()
	carta.albedo_color = Color(0.93, 0.85, 0.6)
	carta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	carta.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rosso := StandardMaterial3D.new()
	rosso.albedo_color = Color(0.85, 0.1, 0.08)
	rosso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rosso.cull_mode = BaseMaterial3D.CULL_DISABLED
	var perno := Node3D.new()
	fx.add_child(perno)
	perno.global_position = testa
	var quanti := 4 + int(g / 2.0)
	for i in range(quanti):
		var a := TAU * i / quanti
		var tal := Node3D.new()
		Forme.scatola(Vector3(0.2, 0.46, 0.004), Vector3.ZERO, carta, tal)
		Forme.scatola(Vector3(0.11, 0.11, 0.006), Vector3(0, -0.09, 0), rosso, tal)
		Forme.scatola(Vector3(0.03, 0.2, 0.006), Vector3(0, 0.1, 0), rosso, tal)
		for q in tal.find_children("*", "MeshInstance3D", true, false):
			(q as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		perno.add_child(tal)
		tal.global_position = c.mano
		tal.rotation.y = a
		var arrivo := Vector3(sin(a), 0, cos(a)) * 0.75
		var t := tal.create_tween()
		t.tween_interval(0.03 * i)
		t.tween_property(tal, "position", arrivo, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.45)
		t.tween_property(tal, "position", arrivo * 0.55, 0.12)
		t.tween_property(tal, "scale", Vector3.ONE * 0.05, 0.14)
	var giro := perno.create_tween()
	giro.tween_interval(0.22)
	giro.tween_property(perno, "rotation:y", TAU * 1.4, 0.8)
	giro.tween_callback(perno.queue_free)
	fx._dopo(0.18, TecnicheDestriero._lingua.bind(fx, testa, Vector2(1.5, 1.5), c2, col, 0.3, 1, 1.2))
	fx._dopo(0.18, onda.bind(fx, testa, SU, c2, Color.WHITE, 1.5, 0.55, 0.3, 0.035))
	fx._dopo(0.18, fx.stelle.bind(testa, c2, 8, 2.0, 0.6, 0.0, 0.22))
	fx._dopo(0.86, fx.scintille.bind(testa, Color(1.0, 0.5, 0.15), 14, 3.0, 0.5, 2.0, 0.12))
	fx._dopo(0.86, onda.bind(fx, testa, SU, col, c2, 0.5, 1.3, 0.3, 0.03))


## Occhio del Ciclone: il vento d'astri si avvolge attorno al Mistico in cerchi che salgono e girano.
static func _ciclone(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var c2: Color = c.c2
	var c3: Color = c.c3
	var m := mat(c3, Color.WHITE, 0.45, 1.4, 2.0, 0.6)
	for i in range(5):
		var perno := Node3D.new()
		da.add_child(perno)
		perno.position = Vector3(0, 0.25, 0)
		perno.rotation = Vector3(randf_range(-0.16, 0.16), randf() * TAU, randf_range(-0.16, 0.16))
		# un arco di tre quarti di giro, grosso al centro e sottile alle punte
		var punti: Array = []
		var raggi: Array = []
		for k in range(25):
			var ang := TAU * 0.75 * k / 24.0
			punti.append(Vector3(cos(ang), 0, sin(ang)))
			raggi.append(0.012 + 0.06 * sin(PI * k / 24.0))
		var mezzo := Forme.tubo(punti, raggi, m, perno, 6)
		vesti(perno, m)
		var r := 0.75 + 0.22 * i
		perno.scale = Vector3(r, 1.0, r) * 0.3
		var t := perno.create_tween().set_parallel()
		t.tween_property(perno, "scale", Vector3(r, 1.0, r), 0.25)
		t.tween_property(perno, "position:y", 0.3 + 0.55 * i, 0.3)
		t.tween_property(perno, "rotation:y", perno.rotation.y + TAU * (2.2 - 0.25 * i), 1.2)
		t.chain().tween_callback(perno.queue_free)
		if i == 0:
			fx._anima(m, 1.25, mezzo)
	fx.spirale(c.qui, c2, 1.2, 3.4, 1.0, 3.0, "stella", 0.26)
	fx.stelle((c.qui as Vector3) + Vector3(0, 1.2, 0), c2, 12, 3.0, 0.8, 1.0, 0.24)
	fx._dopo(0.2, onda.bind(fx, (c.qui as Vector3) + Vector3(0, 2.9, 0), SU, c3, Color.WHITE, 0.6, 2.4, 0.5, 0.03))


## Scudo di Giada: piastre esagonali di giada arrivano da lontano e si incastrano in una cupola attorno a chi è protetto.
static func _scudo_giada(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var chi: Entita = c.su if _vivo(c.su) else c.da
	var m := mat(col, c2, 0.55, 1.4, 3.0, 0.7)
	var quante := 12 + 2 * g
	var primo := true
	for i in range(quante):
		# punti sparsi su mezza sfera (spirale aurea)
		var k := (i + 0.5) / quante
		var su := 0.12 + 0.88 * k
		var a := i * 2.399963
		var dir := Vector3(cos(a) * sqrt(1.0 - su * su), su, sin(a) * sqrt(1.0 - su * su)).normalized()
		var perno := Node3D.new()
		chi.add_child(perno)
		Forme.cil(0.36, 0.36, 0.05, Vector3.ZERO, m, perno, Vector3.ZERO, 6)
		vesti(perno, m)
		perno.basis = base(dir, SU)
		perno.position = Vector3(0, 0.9, 0) + dir * 4.2
		var t := perno.create_tween()
		t.tween_interval(0.02 * i)
		t.tween_property(perno, "position", Vector3(0, 0.9, 0) + dir * 1.55, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if primo:
			primo = false
			fx._anima(m, 1.35, perno)
		else:
			fx._dopo(1.35, perno.queue_free)
	fx._dopo(0.3, fx.cupola.bind(chi.global_position, 1.9, col, c2, 1.3))
	fx._dopo(0.3, fx.bagliore.bind(chi.petto(), col, 3.0, 0.3))
	fx._dopo(0.3, onda.bind(fx, chi.global_position + Vector3(0, 0.3, 0), SU, c2, Color.WHITE, 0.6, 2.6, 0.45, 0.03))


## Benedizione di Giada: un'aureola scende dal cielo attorno a chi viene curato, due ali di luce gli si aprono alle
## spalle e piovono penne d'oro e di giada.
static func _benedizione(fx: Effetti, c: Dictionary) -> void:
	var col: Color = c.colore
	var c2: Color = c.c2
	var g: int = c.g
	var chi: Entita = c.su if _vivo(c.su) else c.da
	var la := chi.global_position
	var m := mat(c2, Color.WHITE, 0.6, 1.6, 3.0, 0.7)
	var aur := Node3D.new()
	Forme.anello(1.05, 0.05, m, aur, Vector3.ZERO, Vector3.ZERO, 32)
	Forme.anello(0.8, 0.025, m, aur, Vector3(0, 0.12, 0), Vector3.ZERO, 28)
	vesti(aur, m)
	nasce(fx, aur, m, 1.0, la + Vector3(0, 5.5, 0))
	vola(aur, la + Vector3(0, 0.35, 0), 0.6, 0.0, true)
	aur.create_tween().tween_property(aur, "rotation:y", TAU * 1.5, 1.0)
	var ma := mat(col, c2, 0.35, 1.3, 2.5, 0.55)
	var spalle := Node3D.new()
	chi.add_child(spalle)
	spalle.position = Vector3(0, 1.5, -0.25)
	for sgn: float in [-1.0, 1.0]:
		var a := ala(ma, 7 + int(g / 2.0), 2.3 + 0.12 * g)
		a.rotation = Vector3(0.0, 0.0 if sgn > 0.0 else PI, 0.0)
		a.scale = Vector3(0.15, 1.0, 1.0)
		spalle.add_child(a)
		var t := a.create_tween()
		t.tween_property(a, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(a, "rotation:z", 0.55 * (1.0 if sgn > 0.0 else -1.0) * (1.0 if sgn > 0.0 else -1.0), 0.28)
	fx._anima(ma, 1.1, spalle)
	fx.colonna(la, col, 1.0, 5.5, 1.0)
	fx.petali(la + Vector3(0, 3.4, 0), c2, 16 + 2 * g, 1.2, 1.5, -1.0, Vector2(0.1, 0.32), true, col)
	fx._dopo(0.55, onda.bind(fx, la + Vector3(0, 0.4, 0), SU, col, c2, 0.5, 2.4, 0.45, 0.03))
	fx._dopo(0.2, fx.bagliore.bind(chi.petto(), c2, 2.6, 0.3))


# ====================================================================== scatti
## Carica della Lama: una spada di luce apre la strada da dove parte a dove arriva, le sagome di chi carica restano
## indietro nell'aria, e all'arrivo l'urto si allarga in piedi davanti al bersaglio. Saette o lastre secondo la Via.
static func carica(fx: Effetti, c: Dictionary) -> void:
	var pp: Array = fx._punti_scatto(c, false)
	var partenza: Vector3 = pp[0]
	var arrivo: Vector3 = pp[1]
	var col: Color = c.colore
	var c2: Color = c.c2
	var d := arrivo - partenza
	d.y = 0.0
	if d.length() < 0.5:
		d = _dir(c) * 0.5
	var dir := d.normalized()
	var yaw := atan2(dir.x, dir.z)
	var m := mat(col, col.lightened(0.5), 0.4, 1.5, 3.0, 0.5)
	var s := spadone(m, maxi(1, int(c.g)), 3.6, true)
	s.basis = base(-dir + SU * 0.05, SU)
	nasce(fx, s, m, 0.42, partenza + Vector3(0, 1.3, 0) + dir * 1.5)
	vola(s, arrivo + Vector3(0, 1.3, 0) + dir * 2.4, 0.16)
	for i in range(4):
		var p := partenza.lerp(arrivo, (i + 0.3) / 4.0)
		fx._dopo(0.04 * i, fx.sagoma.bind(Dati.suolo(p.x, p.z), yaw, col.darkened(0.2), dir * 0.8, 0.4))
		fx._dopo(0.04 * i, fx.scintille.bind(Dati.suolo(p.x, p.z) + Vector3(0, 0.4, 0), c2, 8, 5.0, 0.35, -14.0, 0.12))
	match String(c.tema):
		"fulmine":
			for i in range(4):
				var a := partenza.lerp(arrivo, i / 4.0) + Vector3(0, 1.2, 0)
				var b := partenza.lerp(arrivo, (i + 1) / 4.0) + Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 1.8), randf_range(-0.6, 0.6))
				fx._dopo(0.04 * i, TecnicheDestriero._arco_elettrico.bind(fx, a, b, c2, col, 0.25, 0.04, 0.45, 2))
		"roccia":
			fx.lastre_linea(partenza, arrivo, 6, 0.7, c.c3)
	var p1 := arrivo + Vector3(0, 1.2, 0) + dir * 1.0
	fx._dopo(0.16, onda.bind(fx, p1, dir, col, c2, 0.4, 2.4, 0.3, 0.06))
	fx._dopo(0.16, fx.taglio.bind(arrivo + Vector3(0, 1.2, 0), yaw, col, 3.2, 2.6, 0.28, 0.0))
	fx._dopo(0.16, fx.scintille.bind(p1, c2, 24, 9.0, 0.45, -14.0, 0.14))
	fx._dopo(0.16, fx.bagliore.bind(p1, col.lightened(0.4), 2.8, 0.18))
	fx._dopo(0.16, fx.polvere.bind(arrivo, 1.6, 12))
	fx._dopo(0.16, fx.scuoti.bind(0.5))


## Calcio Volante del Monaco: un arco di fuoco nell'aria da dove salta a dove cade, le ali della gru si aprono in cima
## al salto e l'atterraggio alza fiamme e un'onda.
static func balzo(fx: Effetti, c: Dictionary) -> void:
	var pp: Array = fx._punti_scatto(c, false)
	var partenza: Vector3 = pp[0]
	var arrivo: Vector3 = pp[1]
	var col: Color = c.colore
	var c2: Color = c.c2
	var d := arrivo - partenza
	d.y = 0.0
	var dir := d.normalized() if d.length() > 0.3 else _dir(c)
	var alto := clampf(d.length() * 0.3, 1.2, 3.2)
	# la cometa che disegna l'arco
	var testa := Node3D.new()
	fx.add_child(testa)
	testa.global_position = partenza + Vector3(0, 1.0, 0)
	TecnicheDestriero._coda(fx, testa, "", col, 40, 0.45, 0.5, 0.18, c2)
	TecnicheDestriero._lume(testa, 1.5, c2)
	var t := testa.create_tween()
	var passi := 8
	for i in range(1, passi + 1):
		var k := float(i) / passi
		t.tween_property(testa, "global_position", partenza.lerp(arrivo, k) + Vector3(0, 1.0 + alto * sin(PI * k), 0), 0.24 / passi)
	t.tween_interval(0.5)
	t.tween_callback(testa.queue_free)
	fx.fiamme(partenza, col, 10, 0.5, 1.6, 0.5)
	# le ali della gru in cima al salto
	var m := mat(col, c2, 0.35, 1.4, 2.0, 0.45)
	var perno := Node3D.new()
	fx.add_child(perno)
	perno.global_position = partenza.lerp(arrivo, 0.5) + Vector3(0, 1.4 + alto, 0)
	perno.rotation.y = atan2(dir.x, dir.z)
	for sgn: float in [-1.0, 1.0]:
		var a := ala(m, 6, 2.4)
		a.rotation = Vector3(0.0, 0.0 if sgn > 0.0 else PI, 0.35)
		a.scale = Vector3(0.2, 1.0, 1.0)
		perno.add_child(a)
		a.create_tween().tween_property(a, "scale", Vector3.ONE, 0.14)
	fx._anima(m, 0.42, perno)
	# l'atterraggio
	var t0 := 0.25
	fx._dopo(t0, onda.bind(fx, arrivo + Vector3(0, 0.35, 0), SU, col, c2, 0.5, 3.0, 0.4, 0.05))
	fx._dopo(t0, fx.fiamme.bind(arrivo, col, 20, 1.2, 2.2, 0.6))
	fx._dopo(t0, fx.polvere.bind(arrivo, 1.8, 12))
	fx._dopo(t0, fx.scintille.bind(arrivo + Vector3(0, 0.8, 0), c2, 18, 7.0, 0.45, -10.0, 0.14))
	fx._dopo(t0, fx.scuoti.bind(0.45))


# ====================================================================== Tecniche Supreme
## Ogni classe ha la sua regia, distesa sulle ondate della tecnica (waves × waveGap). Il server manda l'effetto una
## volta sola: le ondate le conta la regia.
static func suprema(fx: Effetti, c: Dictionary) -> void:
	fx.scuoti(0.9)
	match String(c.cls):
		"lama": _giudizio_tuoni(fx, c)
		"ombra": _mille_ombre(fx, c)
		"monaco": _drago_celeste(fx, c)
		_: _collera_cielo(fx, c)
	if int(c.g) >= 4:
		fx.scintille((c.qui as Vector3) + Vector3(0, 1.0, 0), Effetti.ORO_PERFETTO, 30, 4.0, 1.0, 2.5, 0.18)


static func _dove(c: Dictionary) -> Vector3:
	return (c.su as Entita).global_position if _vivo(c.su) else (c.la as Vector3)


## Giudizio dei Cento Tuoni (Lama): la carica, poi sei spade di fulmine cadono una dopo l'altra in cerchio attorno al
## bersaglio e lo chiudono in una gabbia di archi elettrici; in fondo cade la spada maestra, alta dodici metri.
static func _giudizio_tuoni(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var tot := int(sk.get("waves", 4)) * float(sk.get("waveGap", 0.28))
	var azz: Color = Effetti.PALETTE.fulmine[0]
	var bianco: Color = Effetti.PALETTE.fulmine[1]
	var viola: Color = Effetti.PALETTE.fulmine[2]
	var c2 := c.duplicate()
	c2["tema"] = "fulmine"
	c2["colore"] = azz
	c2["c2"] = bianco
	carica(fx, c2)
	var p0 := _dove(c)
	var quante := 6
	var R := 3.3
	var cime: Array = []
	for k in range(quante):
		var a := TAU * k / quante + 0.4
		var fuori := Vector3(cos(a), 0, sin(a))
		var pp := Dati.suolo(p0.x + fuori.x * R, p0.z + fuori.z * R)
		var quando := 0.18 + tot * k / quante
		lama_cade(fx, pp, azz, bianco, 3, 5.2, quando, tot - tot * k / quante + 0.45, fuori * 0.14)
		fx._dopo(quando + 0.15, TecnicheDestriero._saetta_cielo.bind(fx, pp, bianco, 14.0, 3.0, 0.3, 8))
		fx._dopo(quando + 0.15, fx.scuoti.bind(0.45))
		cime.append([pp + Vector3(0, 3.6, 0) + fuori * 0.5, quando + 0.18])
	# la gabbia: archi fra una spada e la successiva, e da ogni spada al bersaglio
	for k in range(quante):
		var a: Array = cime[k]
		var b: Array = cime[(k + 1) % quante]
		var da_t := maxf(float(a[1]), float(b[1]))
		var volte := int((0.3 + tot - da_t) / 0.22) + 1
		for j in range(maxi(1, volte)):
			fx._dopo(da_t + 0.22 * j, TecnicheDestriero._arco_elettrico.bind(fx, a[0], b[0], bianco, azz, 0.2, 0.045, 0.5, 2))
		fx._dopo(float(a[1]) + 0.05, TecnicheDestriero._arco_elettrico.bind(fx, a[0], p0 + Vector3(0, 1.3, 0), bianco, viola, 0.3, 0.04, 0.4, 2))
	fx.lampo(p0 + Vector3(0, 3, 0), azz, 9.0, 22.0, tot + 0.6)
	# la spada maestra
	var fine := 0.3 + tot
	fx._dopo(fine - 0.15, fx.bagliore.bind(p0 + Vector3(0, 14.0, 0), bianco, 9.0, 0.3))
	lama_cade(fx, p0, azz, bianco, 4, 12.0, fine - 0.15, 0.55)
	fx._dopo(fine, TecnicheDestriero._saetta_cielo.bind(fx, p0, bianco, 26.0, 8.0, 0.5, 24))
	fx._dopo(fine, onda.bind(fx, p0 + Vector3(0, 0.4, 0), SU, azz, bianco, 0.8, 8.0, 0.5, 0.045))
	fx._dopo(fine + 0.08, onda.bind(fx, p0 + Vector3(0, 2.4, 0), SU, viola, bianco, 0.6, 5.0, 0.45, 0.04))
	fx._dopo(fine, fx.lastre.bind(p0, 5.5, 10, 2.4, 1.0, azz))
	fx._dopo(fine, fx.schegge.bind(p0 + Vector3(0, 0.4, 0), 22, 9.0))
	fx._dopo(fine, fx.scuoti.bind(1.0))
	for k in range(quante):
		fx._dopo(fine + 0.02 * k, fx.scintille.bind((cime[k][0] as Vector3), bianco, 14, 8.0, 0.5, -8.0, 0.15))


## Pugnale di luce: la forma vera dei pugnali, ingrandita. La punta sta nell'origine, +Y verso il manico.
static func pugnalone(m: Material, grado: int, lung: float) -> Node3D:
	var p := Node3D.new()
	var a := Node3D.new()
	p.add_child(a)
	Forme.pugnale(a, clampi(grado, 1, 4))
	vesti(a, m)
	a.scale = Vector3.ONE * (lung / 0.5)
	a.rotation.x = PI
	a.position.y = lung * 0.95
	return p


## Danza delle Mille Ombre (Ombra): sparisce in fumo; le sue copie circondano il bersaglio e, una dopo l'altra, gli
## piantano addosso un pugnale d'ombra lungo due metri, da ogni lato; in fondo tutte le lame si strappano via insieme.
## Niente segni a terra.
static func _mille_ombre(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var tot := int(sk.get("waves", 3)) * float(sk.get("waveGap", 0.22))
	var acido: Color = c.colore
	var scuro: Color = c.c2
	var viola: Color = c.c3
	var cremisi := Color(0.95, 0.1, 0.2)
	var pp: Array = fx._punti_scatto(c, true)
	fx.sbuffo_ombra(pp[0], c, 1.6)
	fx._dopo(0.15, fx.sbuffo_ombra.bind(pp[1], c, 1.8))
	var p0 := _dove(c)
	var petto := _petto(c)
	var copie := 8 + int(c.g)
	var fine := 0.32 + tot
	for i in range(copie):
		var a := TAU * i * 0.381966 * 2.0 + 0.3            # sparse: ogni copia lontana dalla precedente
		var fuori := Vector3(cos(a), 0, sin(a))
		var pos := Dati.suolo(p0.x + fuori.x * 3.0, p0.z + fuori.z * 3.0)
		var quando := 0.2 + tot * i / copie
		fx._dopo(quando, fx.sagoma.bind(pos, atan2(-fuori.x, -fuori.z), scuro, -fuori * 2.2, 0.45))
		fx._dopo(quando, _pugnale_pianta.bind(fx, petto, fuori + Vector3(0, randf_range(0.15, 0.7), 0), scuro.lerp(viola, 0.25), cremisi, int(c.g), fine - quando))
		fx._dopo(quando + 0.07, fx.taglio_ombra.bind(petto, a, acido, scuro, randf_range(2.2, 3.0), 2.2, 0.22, randf_range(-1.3, 1.3)))
		fx._dopo(quando + 0.07, fx.scuoti.bind(0.25))
		if i % 3 == 0:
			fx._dopo(quando + 0.07, fx.gocce.bind(petto, acido, 6))
	# chi sta attorno prende la sua lama
	for q: Entita in TecnicheDestriero._nemici(fx, c.da, p0, 5.0, 6):
		if q != c.su:
			fx._dopo(0.25 + tot * 0.5, _pugnale_pianta.bind(fx, q.petto(), Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4)), scuro.lerp(viola, 0.25), cremisi, 1, tot * 0.5 + 0.1))
	fx.fumo(p0 + Vector3(0, 0.6, 0), scuro, 14, 2.2, tot + 0.6, 1.6, 0.3)
	# lo strappo finale: la croce bianca e cremisi
	fx._dopo(fine, fx.taglio.bind(petto, 0.0, Color(1, 1, 1), 5.0, 3.0, 0.36, 0.8))
	fx._dopo(fine, fx.taglio.bind(petto, 0.0, cremisi, 5.3, 3.0, 0.4, -0.8))
	fx._dopo(fine, fx.taglio_ombra.bind(petto, 0.0, acido, scuro, 5.6, 3.0, 0.45, 0.8))
	fx._dopo(fine, onda.bind(fx, petto, SU, cremisi, Color.WHITE, 0.5, 4.5, 0.4, 0.04))
	fx._dopo(fine, fx.gocce.bind(petto, acido, 24))
	fx._dopo(fine, fx.fumo.bind(petto, scuro, 12, 1.2, 0.9, 1.6, 0.6))
	fx._dopo(fine, fx.scuoti.bind(0.9))


## Un pugnale d'ombra arriva da una direzione, si pianta nel punto e resta finché non viene strappato via.
static func _pugnale_pianta(fx: Effetti, punto: Vector3, da_dove: Vector3, c1: Color, c2: Color, grado: int, resta: float) -> void:
	var asse := da_dove.normalized()                  # dalla punta verso il manico
	var m := mat(c1, c2, 0.7, 1.15, 4.0, 0.8)
	var n := pugnalone(m, maxi(1, grado), 2.0)
	n.basis = base(asse, SU)
	var durata := 0.09 + maxf(0.1, resta) + 0.16
	nasce(fx, n, m, durata, punto + asse * 5.0)
	var t := vola(n, punto - asse * 0.25, 0.08)
	t.tween_interval(maxf(0.05, resta))
	t.tween_property(n, "global_position", punto + asse * 3.5, 0.12)
	fx._dopo(0.08, fx.scintille.bind(punto, c2, 6, 5.0, 0.3, -8.0, 0.11))


## Il drago di fuoco: testa con muso, mascella aperta, zanne, corna, baffi lunghi e criniera; corpo a segmenti che si
## sovrappongono con la cresta sul dorso, due paia di zampe con gli artigli, coda a ventaglio. Sale a spirale lungo
## `punto(u)`; con `ciclo` gira in tondo senza fine (il draghetto dell'Aura del Drago).
class Drago:
	extends Node3D
	var pezzi: Array = []
	var scarti: Array = []       # distanza di ogni pezzo dalla testa, in passi: si accorcia verso la coda coi segmenti
	var t := 0.0
	var durata := 1.6
	var raggio := 3.0
	var alto := 11.0
	var giri := 2.0
	var passo := 0.036
	var ciclo := false

	func punto(u: float) -> Vector3:
		if ciclo:
			var ac := TAU * u
			return Vector3(cos(ac) * raggio, alto + sin(ac * 2.0) * 0.4, sin(ac) * raggio)
		var a := TAU * giri * u
		var r := raggio * (1.0 - 0.6 * clampf(u, 0.0, 1.0))
		return Vector3(cos(a) * r, alto * u - 0.4, sin(a) * r)

	func _process(dt: float) -> void:
		t += dt
		var u0 := t / durata
		for i in range(pezzi.size()):
			var u: float = u0 - float(scarti[i]) * passo
			var n: Node3D = pezzi[i]
			n.visible = ciclo or u > 0.0
			if n.visible:
				var p := punto(u)
				n.position = p
				n.basis = Tecniche.base(punto(u + 0.01) - p, Vector3.UP)


## I pezzi guardano avanti lungo +Y, con +Z verso l'alto (così li orienta `base`). ricco = false: la versione leggera.
static func _drago(m: Material, grosso: float, segmenti: int, ricco := true) -> Drago:
	var d := Drago.new()
	var g := grosso
	var testa := Node3D.new()
	Forme.sfera(0.5 * g, Vector3(0, 0.1, 0.08) * g, m, testa, Vector3(1.0, 1.25, 0.9), 10)
	Forme.cil(0.2 * g, 0.36 * g, 1.0 * g, Vector3(0, 0.9, 0.05) * g, m, testa, Vector3.ZERO, 8)
	Forme.cil(0.12 * g, 0.27 * g, 0.95 * g, Vector3(0, 0.78, -0.34) * g, m, testa, Vector3(-0.34, 0, 0), 7)
	for sgn: float in [-1.0, 1.0]:
		Forme.tubo([Vector3(sgn * 0.25, 0.1, 0.45) * g, Vector3(sgn * 0.42, -0.5, 0.85) * g, Vector3(sgn * 0.32, -1.2, 1.0) * g, Vector3(sgn * 0.15, -1.7, 0.9) * g],
				[0.1 * g, 0.08 * g, 0.05 * g, 0.01 * g], m, testa, 5)
		Forme.tubo([Vector3(sgn * 0.22, 1.3, 0.0) * g, Vector3(sgn * 0.7, 1.5, 0.1) * g, Vector3(sgn * 1.2, 1.0, 0.3) * g, Vector3(sgn * 1.5, 0.2, 0.2) * g, Vector3(sgn * 1.6, -0.6, 0.4) * g],
				[0.04 * g, 0.035 * g, 0.03 * g, 0.02 * g, 0.006 * g], m, testa, 4)
		if ricco:
			Forme.sfera(0.15 * g, Vector3(sgn * 0.1, 1.38, 0.13) * g, m, testa, Vector3.ONE, 6)
			Forme.cil(0.0, 0.05 * g, 0.24 * g, Vector3(sgn * 0.15, 1.2, -0.14) * g, m, testa, Vector3(-PI * 0.5, 0, 0), 4)
			Forme.cil(0.0, 0.04 * g, 0.18 * g, Vector3(sgn * 0.2, 0.9, -0.16) * g, m, testa, Vector3(-PI * 0.5, 0, 0), 4)
			Forme.scatola(Vector3(0.3, 0.36, 0.1) * g, Vector3(sgn * 0.27, 0.46, 0.43) * g, m, testa, Vector3(0.3, 0, sgn * 0.3))
	if ricco:
		for k in range(7):
			var giro := Node3D.new()
			giro.rotation.y = TAU * (k + 0.5) / 7.0
			testa.add_child(giro)
			Forme.foglia(0.95 * g, 0.3 * g, m, giro, Vector3(0.36, -0.15, 0) * g, Vector3(0, 0, -2.05), 0.03 * g)
	vesti(testa, m)
	if ricco:
		# gli occhi restano accesi: materiale loro, pieno e chiaro
		var occhio := mat(Color(1.0, 1.0, 0.8), Color.WHITE, 1.0, 2.4)
		occhio.set_shader_parameter("fase", 0.3)
		for sgn: float in [-1.0, 1.0]:
			var o := Forme.sfera(0.09 * g, Vector3(sgn * 0.31, 0.52, 0.3) * g, occhio, testa, Vector3.ONE, 6)
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(testa)
	d.pezzi.append(testa)
	d.scarti.append(0.0)
	var dietro := 1.0
	for i in range(segmenti):
		var k := 1.0 - 0.78 * i / float(segmenti)
		var seg := Node3D.new()
		Forme.sfera(0.42 * g * k, Vector3.ZERO, m, seg, Vector3(1.0, 2.3, 1.0), 8)
		if ricco or i % 3 == 0:
			Forme.foglia(0.75 * g * k, 0.28 * g * k, m, seg, Vector3(0, 0, 0.3 * g * k), Vector3(0, -PI * 0.5, 0.55), 0.03 * g)
		if ricco and i in [4, 13]:
			for sgn: float in [-1.0, 1.0]:
				var piede := Vector3(sgn * 0.8, 0.5, -0.9) * g * k
				Forme.tubo([Vector3(sgn * 0.3, 0.0, -0.1) * g * k, Vector3(sgn * 0.75, 0.15, -0.5) * g * k, piede], [0.13 * g * k, 0.1 * g * k, 0.07 * g * k], m, seg, 5)
				for a in range(3):
					Forme.cil(0.0, 0.045 * g * k, 0.3 * g * k, piede + Vector3((a - 1) * 0.09, 0.15, -0.05) * g * k, m, seg, Vector3(-0.6, 0, (a - 1) * -0.35), 4)
		if ricco and i == segmenti - 1:
			for a in range(3):
				Forme.foglia(0.9 * g * k * 2.0, 0.3 * g * k * 2.0, m, seg, Vector3.ZERO, Vector3(0, (a - 1) * 0.5, -PI * 0.5), 0.02 * g)
		vesti(seg, m)
		d.add_child(seg)
		d.pezzi.append(seg)
		d.scarti.append(dietro)
		dietro += k
	return d


## Ascesa del Drago Celeste (Monaco): un drago di fuoco esce dalla terra e sale a spirale attorno al Monaco; a ogni
## ondata un anello di fiamma si allarga a un'altezza diversa; in cima il drago ruggisce e la vampa ricade su tutto.
static func _drago_celeste(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var ondate := maxi(int(sk.get("waves", 3)), 3)
	var passo := float(sk.get("waveGap", 0.4))
	var tot := ondate * passo
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var qui: Vector3 = c.qui
	var r := maxf(float(c.raggio), 6.0)
	var m := mat(col, c2, 0.5, 1.5, 1.6, 0.8)
	var d := _drago(m, 0.9 + 0.06 * int(c.g), 28)
	d.durata = tot + 0.25
	fx.add_child(d)
	d.global_position = qui
	fx._anima(m, tot + 0.85, d)
	fx.fiamme(qui, col, 30, 1.6, 3.5, 0.9)
	fx.crepe(qui, Color(col.r, col.g * 0.7, col.b * 0.4, 0.7), r * 0.6, 3.0)
	fx.lampo(qui + Vector3(0, 2, 0), col, 9.0, 22.0, tot + 0.5)
	for i in range(ondate):
		fx._dopo(passo * i, onda.bind(fx, qui + Vector3(0, 0.5 + 1.1 * i, 0), SU, col if i % 2 == 0 else c3, c2, 0.8, r * (0.75 + 0.12 * i), 0.55, 0.035))
		fx._dopo(passo * i, fx.fiamme.bind(qui, col, 22, r * 0.5, 2.8, 0.8))
		fx._dopo(passo * i, fx.polvere.bind(qui, r * 0.7, 14))
		fx._dopo(passo * i, fx.scuoti.bind(0.7))
		for q: Entita in TecnicheDestriero._nemici(fx, c.da, qui, r, 8):
			fx._dopo(passo * i + 0.05, fx.fiamme.bind(q.global_position, c3, 8, 0.4, 2.0, 0.5))
	# il ruggito in cima
	var cima := qui + Vector3(0, 10.5, 0)
	var fine := tot + 0.2
	fx._dopo(fine, onda.bind(fx, cima, SU, c2, Color.WHITE, 0.6, r * 0.9, 0.6, 0.04))
	fx._dopo(fine + 0.1, onda.bind(fx, cima - Vector3(0, 4.0, 0), SU, col, c2, 0.6, r * 1.1, 0.6, 0.035))
	fx._dopo(fine, fascio.bind(fx, cima, qui, col, c2, 1.5, 0.6))
	fx._dopo(fine, fx.bagliore.bind(cima, c2, 9.0, 0.35))
	fx._dopo(fine, fx.fiamme.bind(qui, col, 40, r * 0.45, 5.0, 1.1))
	fx._dopo(fine, fx.scintille.bind(cima, c2, 40, 12.0, 1.0, -9.0, 0.2))
	fx._dopo(fine, fx.scuoti.bind(1.0))


## La porta del cielo: due cerchi che girano uno dentro l'altro, con le schegge di stella incastonate.
static func _porta(fx: Effetti, m: ShaderMaterial, pos: Vector3, raggio: float, durata: float) -> void:
	var porta := Node3D.new()
	var fuori := Node3D.new()
	var dentro := Node3D.new()
	porta.add_child(fuori)
	porta.add_child(dentro)
	Forme.anello(raggio, raggio * 0.033, m, fuori, Vector3.ZERO, Vector3.ZERO, 44)
	Forme.anello(raggio * 0.7, raggio * 0.021, m, dentro, Vector3.ZERO, Vector3.ZERO, 36)
	for i in range(8):
		var a := TAU * i / 8.0
		var st := scheggia(m, raggio * (0.27 if i % 2 == 0 else 0.17))
		st.position = Vector3(cos(a), 0, sin(a)) * raggio
		fuori.add_child(st)
	vesti(porta, m)
	fx.add_child(porta)
	porta.global_position = pos
	porta.scale = Vector3.ONE * 0.15
	var t := porta.create_tween()
	t.tween_property(porta, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(maxf(0.1, durata - 0.5))
	t.tween_property(porta, "scale", Vector3.ONE * 0.1, 0.25)
	fuori.create_tween().tween_property(fuori, "rotation:y", TAU * 0.6 * durata, durata)
	dentro.create_tween().tween_property(dentro, "rotation:y", -TAU * 0.9 * durata, durata)
	fx._anima(m, durata, porta)


## Collera del Cielo (Mistico): la porta del cielo si spalanca sopra tutta l'area e per tutta la durata ne piovono
## lance di luce e schegge di stella; in fondo scende la lancia maestra dentro una colonna di luce e la porta si chiude.
static func _collera_cielo(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var ondate := int(sk.get("waves", 5))
	var tot := ondate * float(sk.get("waveGap", 0.35))
	var col: Color = c.colore
	var c2: Color = c.c2
	var c3: Color = c.c3
	var la: Vector3 = c.la
	var r := maxf(float(c.raggio), 6.0)
	var alto := la + Vector3(0, 8.0, 0)
	var m := mat(c2, Color.WHITE, 0.6, 1.6, 1.0, 0.85)
	_porta(fx, m, alto, r * 0.75, tot + 0.9)
	fx.bagliore((c.qui as Vector3) + Vector3(0, 1.4, 0), c2, 4.0, 0.4)
	fx.colonna(c.qui, col, 1.2, 9.0, 0.9)
	fx.lampo(la + Vector3(0, 3, 0), c2, 8.0, 22.0, tot + 0.6)
	fx.pioggia_stelle(la, r * 0.8, tot, 24, c2)
	var lance := ondate * 3
	for i in range(lance):
		var a := randf() * TAU
		var dd := r * sqrt(randf()) * 0.9
		var p := Dati.suolo(la.x + cos(a) * dd, la.z + sin(a) * dd)
		fx._dopo(0.15 + tot * i / lance, _lancia_cade.bind(fx, p, c2 if i % 2 == 0 else c3, Color.WHITE, randf_range(3.6, 5.2), Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25)), 0.4))
		fx._dopo(0.27 + tot * i / lance, fx.scuoti.bind(0.3))
	for i in range(ondate):
		fx._dopo(0.2 + tot * i / ondate, onda.bind(fx, la + Vector3(0, 0.4, 0), SU, col if i % 2 == 0 else c3, c2, 0.8, r * (0.6 + 0.1 * i), 0.5, 0.03))
		for k in range(2):
			var a := randf() * TAU
			var giu := Dati.suolo(la.x + cos(a) * r * 0.7 * randf(), la.z + sin(a) * r * 0.7 * randf()) + Vector3(0, 1.0, 0)
			fx._dopo(0.2 + tot * i / ondate + 0.1 * k, _scheggia_vola.bind(fx, alto + Vector3(cos(a), 0, sin(a)) * r * 0.5, giu, c3, c2, 1.1, 40.0))
	# la lancia maestra
	var fine := tot + 0.35
	fx._dopo(fine - 0.13, _lancia_cade.bind(fx, la, c2, Color.WHITE, 12.0, Vector3.ZERO, 0.5))
	fx._dopo(fine, fascio.bind(fx, alto, la, c2, Color(1.0, 0.97, 0.85), 1.8, 0.6))
	fx._dopo(fine, fx.colonna.bind(la, col, 2.4, 10.0, 0.7))
	fx._dopo(fine, onda.bind(fx, la + Vector3(0, 0.4, 0), SU, c2, Color.WHITE, 1.0, r * 1.1, 0.55, 0.04))
	fx._dopo(fine + 0.1, onda.bind(fx, la + Vector3(0, 3.0, 0), SU, c3, c2, 0.8, r * 0.7, 0.5, 0.035))
	fx._dopo(fine, fx.stelle.bind(la + Vector3(0, 1.0, 0), c2, 34, 8.0, 1.2, 0.0, 0.32))
	fx._dopo(fine, fx.scuoti.bind(1.0))


# ====================================================================== auree di classe
## Gira piano attorno al proprio asse (lame, pugnali, cerchi e stelle delle auree) e, se serve, sale e scende.
class Orbita:
	extends Node3D
	var giri := 0.8
	var onda := 0.0
	var _t := 0.0
	var _y := 0.0

	func _ready() -> void:
		_y = position.y
		_t = randf() * 6.0

	func _process(dt: float) -> void:
		_t += dt
		rotate_object_local(Vector3.UP, dt * giri)
		if onda > 0.0:
			position.y = _y + sin(_t * 1.7) * onda


## L'aura accesa attorno al corpo: oggetti che girano, niente cerchi a terra. Torna null se l'id non è un'aura.
##   Aura di Guerra   tre spade di luce puntate in giù che girano attorno alle spalle, faville
##   Aura d'Ombra     quattro pugnali d'ombra che corrono bassi in senso contrario, fumo che striscia
##   Aura del Drago   un draghetto di fuoco che gira attorno al corpo senza fermarsi
##   Aura degli Astri due cerchi armillari con le schegge di stella e una coroncina sopra la testa
static func aura(id: String) -> Node3D:
	if not Equip.AURE.has(id):
		return null
	var a: Dictionary = Equip.AURE[id]
	var c1: Color = a.c1
	var c2: Color = a.c2
	var radice := Node3D.new()
	var m := mat(c1, c2, 0.42, 1.3, 4.0)
	m.set_shader_parameter("fase", 0.3)
	match String(a.stile):
		"guerra":
			var o := Orbita.new()
			o.position.y = 1.3
			o.giri = 0.9
			o.onda = 0.07
			radice.add_child(o)
			for i in range(3):
				var ang := TAU * i / 3.0
				var fuori := Vector3(sin(ang), 0, cos(ang))
				var sp := spadone(m, 1, 1.2, true)
				sp.basis = base(SU + fuori * 0.18, fuori)
				sp.position = fuori * 0.95
				o.add_child(sp)
			var f := Equip.particelle(radice, 18, 0.2, 1.0, c1, c2, 0.7)
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			f.emission_ring_axis = Vector3.UP
			f.emission_ring_radius = 0.9
			f.emission_ring_inner_radius = 0.7
			f.emission_ring_height = 0.1
			f.position.y = 0.3
			f.direction = Vector3.UP
			f.spread = 6.0
			f.initial_velocity_min = 1.0
			f.initial_velocity_max = 2.0
			f.gravity = Vector3.ZERO
		"ombra":
			var o := Orbita.new()
			o.position.y = 0.95
			o.giri = -2.0
			o.onda = 0.12
			radice.add_child(o)
			var ms := mat(c1.darkened(0.35), c1.lightened(0.3).lerp(c2, 0.3), 0.6, 1.1, 6.0)
			ms.set_shader_parameter("fase", 0.3)
			for i in range(4):
				var ang := TAU * i / 4.0
				var fuori := Vector3(sin(ang), 0, cos(ang))
				var pu := pugnalone(ms, 2, 0.55)
				pu.basis = base(SU.cross(fuori) + SU * 0.25, fuori)
				pu.position = fuori * 0.85 + Vector3(0, 0.25 * (i % 2), 0)
				o.add_child(pu)
			var fumo := Equip.particelle(radice, 20, 0.5, 2.0, c1, Color(0.02, 0.02, 0.03), 0.5, true)
			fumo.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			fumo.emission_ring_axis = Vector3.UP
			fumo.emission_ring_radius = 0.85
			fumo.emission_ring_inner_radius = 0.1
			fumo.emission_ring_height = 0.1
			fumo.position.y = 0.2
			fumo.gravity = Vector3(0, 0.35, 0)
			fumo.initial_velocity_max = 0.25
		"drago":
			var d := _drago(m, 0.23, 14, false)
			d.ciclo = true
			d.raggio = 1.0
			d.alto = 1.15
			d.durata = 3.0
			d.passo = 0.029
			d.t = randf() * 3.0
			radice.add_child(d)
			var fi := Equip.particelle(radice, 14, 0.22, 0.8, c1, c2, 0.6)
			fi.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			fi.emission_ring_axis = Vector3.UP
			fi.emission_ring_radius = 0.6
			fi.emission_ring_inner_radius = 0.35
			fi.emission_ring_height = 0.1
			fi.position.y = 0.1
			fi.direction = Vector3.UP
			fi.spread = 10.0
			fi.initial_velocity_min = 1.0
			fi.initial_velocity_max = 1.8
			fi.gravity = Vector3(0, 1.2, 0)
		"astri":
			# due cerchi a quote diverse (incrociati alla stessa altezza sembravano il simbolo dell'atomo): azzurri i cerchi,
			# d'oro le schegge di stella e la coroncina
			var oro := mat(c2, Color(1.0, 0.97, 0.85), 0.6, 1.2, 5.0)
			oro.set_shader_parameter("fase", 0.3)
			var az := mat(c1, c1.lightened(0.45), 0.6, 1.2, 4.0)
			az.set_shader_parameter("fase", 0.3)
			for k in range(2):
				var o := Orbita.new()
				o.position.y = 0.72 if k == 0 else 1.72
				o.rotation = Vector3(0.17 if k == 0 else -0.14, 0, 0.1 if k == 0 else -0.16)
				o.giri = 0.8 if k == 0 else -0.6
				o.onda = 0.05
				radice.add_child(o)
				var r := 1.08 if k == 0 else 0.76
				vesti(Forme.anello(r, 0.013, az, o, Vector3.ZERO, Vector3.ZERO, 40), az)
				for i in range(4 - k):
					var ang := TAU * i / (4.0 - k) + k
					var st := scheggia(oro, 0.32 if i % 2 == 0 else 0.2)
					st.position = Vector3(cos(ang), 0, sin(ang)) * r
					o.add_child(st)
			var corona := Orbita.new()
			corona.position.y = 2.32
			corona.giri = 1.1
			radice.add_child(corona)
			vesti(Forme.anello(0.3, 0.012, oro, corona, Vector3.ZERO, Vector3.ZERO, 24), oro)
			for i in range(5):
				var ang := TAU * i / 5.0
				var st := scheggia(oro, 0.16)
				st.position = Vector3(cos(ang) * 0.3, 0.07, sin(ang) * 0.3)
				corona.add_child(st)
	return radice


## L'accensione di un'aura: un'onda che si allarga dal petto nei colori dell'aura e le faville; niente cerchi a terra.
## Con `ally` (l'aura arriva da un compagno) solo un'onda piccola.
static func aura_accendi(fx: Effetti, c: Dictionary) -> void:
	var id := String((c.sk as Dictionary).get("id", ""))
	var a: Dictionary = Equip.AURE.get(id, {"c1": c.colore, "c2": c.c2})
	var c1: Color = a.c1
	var c2: Color = a.c2
	var petto: Vector3 = (c.qui as Vector3) + Vector3(0, 1.2, 0)
	if int((c.m as Dictionary).get("ally", 0)) == 1:
		onda(fx, petto, SU, c1, c2, 0.3, 1.4, 0.4, 0.03)
		fx.scintille(petto, c2, 8, 3.0, 0.6, 1.5, 0.12)
		return
	onda(fx, petto, SU, c1, c2, 0.4, 3.2, 0.5, 0.04)
	fx._dopo(0.12, onda.bind(fx, petto + Vector3(0, 0.8, 0), SU, c2, Color.WHITE, 0.3, 2.0, 0.45, 0.03))
	fx._dopo(0.06, onda.bind(fx, petto - Vector3(0, 0.7, 0), SU, c1, c2, 0.3, 2.4, 0.45, 0.03))
	fx.scintille(petto, c2, 26, 6.0, 0.8, 1.0, 0.15)
	fx.bagliore(petto, c1, 3.2, 0.3)
	var gruppo := float((c.sk as Dictionary).get("gruppo", 0.0))
	if gruppo > 0.0:
		# le auree che valgono per il gruppo: un'onda larga quanto il loro raggio, sottile
		fx._dopo(0.2, onda.bind(fx, petto, SU, c1, c2, 1.0, minf(gruppo, 12.0), 0.7, 0.012))
	fx.scuoti(0.25)


# ====================================================================== Risvegli
## Tiene acceso un oggetto spettrale per `durata` secondi (nasce in fretta, resta, poi si sbriciola) e lo toglie.
static func tieni(nodo: Node3D, m: ShaderMaterial, durata: float) -> void:
	m.set_shader_parameter("esce", 0.4)
	var t := nodo.create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 0.25, 0.3)
	t.tween_interval(maxf(0.1, durata - 0.3))
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.25, 1.0, 0.8)
	t.tween_callback(nodo.queue_free)


## Quota dei segni che stanno sopra la testa: sopra il nome del personaggio, che altrimenti ci finiva in mezzo.
const SOPRA := 3.35


## Dondola piano attorno all'asse Z (le ali di spade).
class Battito:
	extends Node3D
	var ampio := 0.09
	var _t := 0.0
	var _z := 0.0

	func _ready() -> void:
		_z = rotation.z

	func _process(dt: float) -> void:
		_t += dt
		rotation.z = _z + sin(_t * 2.4) * ampio


## Resta rivolto alla visuale (il disco dell'eclissi).
class VersoVisuale:
	extends Node3D

	func _process(_dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			global_basis = cam.global_basis


## Il segno addosso finché dura il Risveglio. Si gioca guardando il personaggio da dietro: il segno lo INCORNICIA, non
## gli copre la schiena, e quelli in alto stanno sopra il nome. pr = PALETTE_RISVEGLIO della classe.
##   Risveglio del Drago  due ali di tre spade l'una, aperte ai lati delle spalle, che battono piano
##   Eclissi              il disco nero con la corona cremisi sopra la testa
##   Cuore del Sole       un cerchio di sole attorno alla figura, coi raggi che girano
##   Congiunzione         tre astri in fila dentro il loro cerchio, sopra la testa
static func emblema_risveglio(chi: Node3D, cls: String, pr: Array, durata: float) -> void:
	var n := Node3D.new()
	var m: ShaderMaterial
	match cls:
		"lama":
			m = mat(pr[0], pr[1], 0.45, 1.4, 4.0)
			n.position = Vector3(0, 1.45, -0.35)
			for sgn: float in [-1.0, 1.0]:
				var lato := Battito.new()
				lato.ampio = 0.09 * sgn
				n.add_child(lato)
				for i in range(3):
					var ang := sgn * (0.66 + 0.44 * i)
					var s := spadone(m, 2, 1.5 - 0.22 * i)
					s.rotation.z = -ang
					s.position = Vector3(sin(ang), cos(ang), 0.0) * 0.55
					lato.add_child(s)
		"ombra":
			m = mat(pr[2], pr[0], 0.75, 1.5, 3.0)
			n.position = Vector3(0, SOPRA, 0)
			var disco := VersoVisuale.new()
			n.add_child(disco)
			var nero := StandardMaterial3D.new()
			nero.albedo_color = Color(0.02, 0.01, 0.03)
			nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			Forme.sfera(0.32, Vector3.ZERO, nero, disco, Vector3(1.0, 1.0, 0.2), 20)
			vesti(Forme.anello(0.37, 0.028, m, disco, Vector3.ZERO, Vector3(PI * 0.5, 0, 0), 36), m)
			for i in range(12):
				var ang := TAU * i / 12.0
				var fuori := Vector3(cos(ang), sin(ang), 0)
				var st := scheggia(m, 0.34 if i % 3 == 0 else 0.18)
				st.basis = base(fuori, Vector3.BACK)
				st.position = fuori * (0.52 if i % 3 == 0 else 0.46)
				disco.add_child(st)
		"monaco":
			m = mat(pr[1], pr[0], 0.55, 1.25, 3.0)
			n.position = Vector3(0, 1.3, -0.4)
			vesti(Forme.anello(1.04, 0.02, m, n, Vector3.ZERO, Vector3(PI * 0.5, 0, 0), 56), m)
			var giro := Orbita.new()
			giro.rotation.x = PI * 0.5
			giro.giri = 0.5
			n.add_child(giro)
			for i in range(16):
				var ang := TAU * i / 16.0
				var fuori := Vector3(cos(ang), 0, sin(ang))
				var lungo := 0.62 if i % 2 == 0 else 0.34
				var st := scheggia(m, lungo)
				st.basis = base(fuori, SU)
				st.position = fuori * (1.12 + lungo * 0.5)
				giro.add_child(st)
		"mistico":
			m = mat(pr[0], pr[1], 0.7, 1.4, 3.0)
			n.position = Vector3(0, SOPRA, 0)
			var giro := Orbita.new()
			giro.giri = 0.9
			giro.rotation.z = 0.25
			n.add_child(giro)
			Forme.sfera(0.16, Vector3.ZERO, m, giro, Vector3.ONE, 12)
			Forme.sfera(0.1, Vector3(-0.46, 0, 0), m, giro, Vector3.ONE, 10)
			Forme.sfera(0.08, Vector3(0.46, 0, 0), m, giro, Vector3.ONE, 10)
			Forme.anello(0.46, 0.012, m, giro, Vector3.ZERO, Vector3.ZERO, 36)
			Forme.anello(0.66, 0.009, m, giro, Vector3.ZERO, Vector3(0.45, 0, 0), 36)
			vesti(giro, m)
		_:
			n.free()
			return
	chi.add_child(n)
	tieni(n, m, durata)


## L'accensione del Risveglio: la figura della classe, sopra lo scoppio di sempre.
static func risveglio_accendi(fx: Effetti, c: Dictionary, pr: Array) -> void:
	var qui: Vector3 = c.qui
	var petto := qui + Vector3(0, 1.2, 0)
	match String(c.cls):
		"lama":
			# il drago si desta: sale a spirale attorno alla Lama e ruggisce
			var m := mat(pr[0], pr[1], 0.5, 1.5, 1.8, 0.75)
			var d := _drago(m, 0.5, 20)
			d.durata = 0.85
			d.raggio = 1.9
			d.alto = 6.5
			d.giri = 1.6
			fx.add_child(d)
			d.global_position = qui
			fx._anima(m, 1.35, d)
			fx._dopo(0.85, onda.bind(fx, qui + Vector3(0, 6.0, 0), SU, pr[1], Color.WHITE, 0.5, 4.5, 0.5, 0.04))
			fx._dopo(0.85, fx.scintille.bind(qui + Vector3(0, 6.0, 0), pr[1], 30, 9.0, 0.8, -8.0, 0.18))
			onda(fx, petto, SU, pr[0], pr[1], 0.5, 3.5, 0.45, 0.04)
		"ombra":
			# l'eclissi si chiude: le ombre convergono, due anelli si stringono sul corpo
			for i in range(5):
				var a := TAU * i / 5.0
				var fuori := Vector3(cos(a), 0, sin(a))
				fx._dopo(0.04 * i, fx.sagoma.bind(Dati.suolo(qui.x + fuori.x * 3.2, qui.z + fuori.z * 3.2), atan2(-fuori.x, -fuori.z), pr[1], -fuori * 2.8, 0.45))
			onda(fx, petto, SU, pr[2], pr[0], 3.6, 0.5, 0.4, 0.035)
			fx._dopo(0.12, onda.bind(fx, petto + Vector3(0, 1.0, 0), SU, pr[0], Color.WHITE, 2.6, 0.4, 0.36, 0.03))
			fx._dopo(0.4, onda.bind(fx, qui + Vector3(0, SOPRA, 0), SU, pr[2], pr[0], 0.4, 1.6, 0.4, 0.03))
		"monaco":
			# il sole esplode dal petto: raggi che partono in ogni direzione
			var m := mat(pr[1], pr[2], 0.6, 1.7, 5.0, 0.55)
			for i in range(14):
				var dir := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized()
				var st := scheggia(m, randf_range(0.7, 1.2))
				fx.add_child(st)
				st.global_transform = Transform3D(base(dir, SU), petto + dir * 0.4)
				vola(st, petto + dir * randf_range(3.0, 4.6), 0.35, 0.0, true)
				if i == 0:
					fx._anima(m, 0.55, st)
				else:
					fx._dopo(0.55, st.queue_free)
			onda(fx, petto, SU, pr[1], pr[2], 0.5, 4.0, 0.45, 0.04)
			fx._dopo(0.1, onda.bind(fx, petto, SU + Vector3(0.6, 0, 0.3), pr[0], pr[2], 0.4, 3.0, 0.4, 0.035))
		_:
			# la congiunzione: tre astri arrivano da lontano e si allineano sopra la testa, poi scende la luce
			var cima := qui + Vector3(0, SOPRA, 0)
			for i in range(3):
				var a := TAU * i / 3.0 + 0.5
				var da := cima + Vector3(cos(a) * 5.0, 3.0 + i, sin(a) * 5.0)
				var tempo := _scheggia_vola(fx, da, cima + Vector3((i - 1) * 0.46, 0, 0), pr[0], pr[1], 0.6, 16.0)
				fx._dopo(tempo, fx.stelle.bind(cima, pr[1], 6, 3.0, 0.5, 0.0, 0.24))
			fx._dopo(0.42, fascio.bind(fx, cima + Vector3(0, 6.0, 0), qui, pr[0], pr[1], 0.7, 0.5))
			fx._dopo(0.42, onda.bind(fx, cima, SU, pr[0], pr[1], 0.4, 2.6, 0.45, 0.03))
			fx._dopo(0.42, onda.bind(fx, petto, SU, pr[2], pr[1], 0.5, 3.4, 0.45, 0.035))
	fx.scuoti(0.4)

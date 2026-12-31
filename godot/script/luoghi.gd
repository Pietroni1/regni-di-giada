class_name Luoghi
extends RefCounted
## I luoghi del mondo aperto definiti in shared/luoghi.js (`Dati.gioco.LUOGHI`): qui si costruiscono da codice.
## Il terreno (piano), gli ostacoli e lo spazio libero da piante e branchi li decide il server; il client disegna.
## Presi dal genere degli spunti dell'autore (notte fiabesca), niente di copiato:
##   ponte     Passerella delle Lucciole: un ponte vivo, i pali sono salici che hanno ributtato; nei cestini appesi dormono le lucciole: luogo_ponte.gd;
##   giardino  Giardino della Fonte Lunare: l'acqua cade in su e riempie una luna a mezz'aria, fra glicini diventati pietra: luogo_giardino.gd;
##   torre     Torre del Guardiano Muto: la testa di un guerriero di pietra grande come una casa, con la bocca murata: luogo_torre.gd;
##   cimitero  Campo dei Senza Nome: lapidi lisce, steccato di corda con le strisce bianche, l'albero secco, due edicole al cancello, fuochi fatui;
##   neve      Borgo dell'Aurora: sei case dal tetto carico di neve con le finestre accese, la piazzetta col Lume
##             dell'Aurora, la Torre della Vedetta con la lanterna azzurra, pini innevati, lampioni lungo il sentiero.
##   tempio    Tempio dei Giuramenti Infranti: le colonne sono braccia di pietra alzate, dal muro di fondo guarda un occhio rotto: luogo_tempio.gd;
##   santuario Santuario delle Cento Campanelle: sette portali di corna, ognuno con la sua campana; in cima quattro suonatori di pietra ne reggono una spaccata: luogo_santuario.gd;
##   bivacco   Bivacco dei Senza Strada: tende, carro coperto, pentola, rastrelliera, cavalli di frisia attorno al falò;
##   fuoco     un fuoco solitario (variante: la barca in secca, i tre vecchi di pietra): luogo_fuoco.gd.
## I fuochi, i bracieri e la cassa delle offerte sono entità del server (punti dei luoghi): li disegna fuoco.gd.
## Una sola luce vera per luogo (si spegne da lontano); il resto è emissione.

const PIETRA_N := Color(0.36, 0.36, 0.46)
const LEGNO_N := Color(0.2, 0.14, 0.11)


## `respira` (facoltativa, Mondo.respira): chiamata ogni tanto con la parte già fatta; se torna falso si smette.
static func crea(mondo: Node3D, respira := Callable()) -> void:
	var tutti: Array = Dati.gioco.get("LUOGHI", [])
	var fatti := 0
	for l in tutti:
		if respira.is_valid() and not await respira.call(float(fatti) / tutti.size()):
			return
		fatti += 1
		var n := Node3D.new()
		n.name = "Luogo_" + String(l.id)
		var y := float(l.piano.y) if l.has("piano") else 0.0
		n.position = Vector3(float(l.x), y, float(l.z))
		n.rotation.y = float(l.rot)
		var solidi := Node3D.new()           # ciò che si può fondere per materiale
		n.add_child(solidi)
		var suo := "res://script/luogo_%s.gd" % String(l.tipo)          # i luoghi scolpiti hanno uno script a testa, con `static func costruisci(n, solidi, l)`
		if ResourceLoader.exists(suo):
			load(suo).costruisci(n, solidi, l)
		else: match String(l.tipo):
			"cimitero": _cimitero(n, solidi, l)
			"neve": _borgo_neve(n, solidi, l)
			"bivacco": _bivacco(n, solidi, l)
		await Edifici.fondi(solidi, 260.0, respira)
		mondo.add_child(n)                   # nella scena entra già fuso: aggiungere i pezzi uno a uno costa di più


# ------------------------------------------------------------------ mattoni
static func _luce(g: Node3D, pos: Vector3, colore: Color, energia: float, raggio: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = energia
	l.omni_range = raggio
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	l.position = pos
	g.add_child(l)


## Materiale che fa solo luce (fasci, aloni): additivo, senza ombreggiatura.
static func _alone(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


static func _lume(g: Node3D, pos: Vector3, c: Color, lato := 0.3) -> void:
	Edifici.scatola(Vector3(lato, lato * 1.3, lato), pos, Edifici.mat(c, 0.6, 0.0, 4.0), g)


# ------------------------------------------------------------------ ponte
static func quota_ponte(p: Dictionary, lx: float) -> float:
	return float(p.y) + float(p.arco) * cos(PI * lx / float(p.lung))


# ------------------------------------------------------------------ cimitero
## Il Campo dei Senza Nome: chi è sepolto qui non l'ha mai scritto nessuno. Le pietre sono lisce, ognuna col piattino del lume, e pochi sono accesi. Alla corda dello
## steccato e ai rami dell'albero secco pendono strisce di lino bianche, una per ogni nome che manca. Il cancello sono due edicole coi ceri di chi passa: il caldo sta
## lì, dentro ci sono i fuochi fatui.
static func _cimitero(n: Node3D, _s: Node3D, l: Dictionary) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 1919
	# lo steccato: i picchetti dove il server ha messo gli ostacoli, la corda da uno all'altro (la distanza è quella per cui è fatta la forma), gli ultimi due capi al cancello
	var giro: Array[Vector3] = []
	for u in l.urti:
		if absf(Vector2(float(u.x), float(u.z)).length() - 10.5) < 0.08 and absf(float(u.r) - 0.62) > 0.01:
			giro.append(Vector3(float(u.x), 0, float(u.z)))
	giro.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2(a.x, a.z) < atan2(b.x, b.z))
	var pali: Array[Transform3D] = []
	for p in giro:
		pali.append(Transform3D(Basis.from_euler(Vector3(caso.randf_range(-0.09, 0.09), caso.randf() * TAU, caso.randf_range(-0.09, 0.09))).scaled(Vector3.ONE * caso.randf_range(0.94, 1.10)), p))
	Scolpiti.tante("picchetto", n, pali, {}, 120.0)
	var capi: Array = []
	for k in range(giro.size() - 1):
		capi.append([giro[k], giro[k + 1]])
	for lato in [-1.0, 1.0]:
		capi.append([Vector3(lato * 2.55, 0, -10.35), giro[0] if signf(giro[0].x) == lato else giro[-1]])
	var corde: Array[Transform3D] = []
	var strisce: Array[Transform3D] = []
	for c in capi:
		var a: Vector3 = c[0] + Vector3(0, ALTA_CORDA, 0)
		var b: Vector3 = c[1] + Vector3(0, ALTA_CORDA, 0)
		var base := Basis(Vector3.UP, atan2(-(b.z - a.z), b.x - a.x))
		corde.append(Transform3D(base * Basis.from_scale(Vector3(a.distance_to(b) / 2.195, caso.randf_range(0.75, 1.25), 1.0)), (a + b) * 0.5))
		var quante := caso.randi_range(3, 9)
		for k in range(quante):
			var x := clampf(-0.86 + 1.72 * (float(k) + caso.randf_range(0.1, 0.9)) / float(quante), -0.88, 0.88)
			strisce.append(_striscia_bianca(caso, (a + b) * 0.5 + (b - a) * 0.5 * x + Vector3(0, -0.21 * corde[-1].basis.y.length() * (1.0 - x * x), 0), base, 1.0))
	Scolpiti.tante("corda_tesa", n, corde, {}, 90.0)
	# l'albero secco al centro, coi corvi
	var albero := Scolpiti.crea("albero_corda", n, Vector3.ZERO, -0.75, 1.34)
	for p in Scolpiti.punti("albero_corda", "appigli"):
		if caso.randf() < 0.8:
			strisce.append(_striscia_bianca(caso, albero.transform * p, Basis(Vector3.UP, caso.randf() * TAU), 1.55))
	for p in Scolpiti.punti("albero_corda").slice(0, 3):
		_posatoio(n, albero.transform * p)
	var lino := MultiMesh.new()
	lino.transform_format = MultiMesh.TRANSFORM_3D
	lino.mesh = Mostri._striscia(0.082, 0.58)
	lino.instance_count = strisce.size()
	for i in range(strisce.size()):
		lino.set_instance_transform(i, strisce[i])
	var stese := MultiMeshInstance3D.new()
	stese.name = "Strisce"
	stese.multimesh = lino
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/nastro.gdshader")
	for v in [["colore", Color(0.80, 0.77, 0.70)], ["orlo", Color(0.70, 0.66, 0.58)], ["ampiezza", 0.075], ["velocita", 1.7], ["luce", 0.10], ["frange", 1.0]]:
		m.set_shader_parameter(v[0], v[1])
	stese.material_override = m
	stese.visibility_range_end = 110.0
	n.add_child(stese)
	# le pietre: la faccia al cancello, storte ognuna a modo suo. Accese solo tre
	var forme := ["muta_tonda", "muta_rozza", "muta_bassa", "muta_tonda", "muta_rozza", "muta_tonda", "muta_rozza", "muta_bassa", "muta_tonda", "muta_rozza"]
	var caldo := Color(1.0, 0.74, 0.44)
	var tumuli: Array[Transform3D] = []
	var fiori: Array = []
	var k := 0
	for u in l.urti:
		if absf(float(u.r) - 0.5) > 0.01:
			continue
		var nome: String = forme[k % forme.size()]
		var acceso := k in [1, 3, 7]
		var stoppino: Vector3 = Scolpiti.punti(nome, "fiamme")[0]
		var pietra := Scolpiti.crea(nome, n, Vector3(float(u.x), 0, float(u.z)), PI + caso.randf_range(-0.28, 0.28), caso.randf_range(0.98, 1.22),
				{"fiamma": Vector4(stoppino.x, stoppino.y + 0.05, stoppino.z + 0.05, 0.75), "fiamma_colore": caldo} if acceso else ({} if k % 2 == 0 else {"colore": Color(0.40, 0.395, 0.41)}))
		var storta := 0.35 if nome == "muta_bassa" else 1.0
		pietra.rotation.x = caso.randf_range(-0.11, 0.07) * storta
		pietra.rotation.z = caso.randf_range(-0.12, 0.12) * storta
		if acceso:
			Scenografia._fiammelle(pietra, nome, 0.095)
		if k % 5 != 2:
			tumuli.append(Transform3D(Basis(Vector3.UP, pietra.rotation.y + caso.randf_range(-0.08, 0.08)).scaled(Vector3(1.0, caso.randf_range(0.75, 1.0), caso.randf_range(0.94, 1.12))), pietra.position + Basis(Vector3.UP, pietra.rotation.y) * Vector3(0, -0.02, 1.32)))
		for f in range(caso.randi_range(1, 3)):          # i fiori bianchi che nessuno ha piantato
			fiori.append(_giglio(caso, pietra.position + Vector3(caso.randf_range(-0.95, 0.95), 0, caso.randf_range(-0.55, 0.75))))
		k += 1
	Scolpiti.tante("tumulo", n, tumuli, {}, 90.0)
	for p in giro:
		if caso.randf() < 0.55:
			fiori.append(_giglio(caso, p * caso.randf_range(0.92, 1.06)))
	for i in range(9):                            # e un ciuffo ai piedi dell'albero
		fiori.append(_giglio(caso, Basis(Vector3.UP, TAU * i / 9.0 + caso.randf_range(-0.3, 0.3)) * Vector3(0, 0, caso.randf_range(1.2, 2.3))))
	Tenebra._spargi_luci(n, Tenebra.mesh_fiori(), fiori, Tenebra.materia_fiori())
	# il sentiero dal cancello all'albero, e le pile di sassi: chi è passato di qui ne ha posato uno
	var passi: Array[Transform3D] = []
	for i in range(9):
		passi.append(Transform3D(Basis(Vector3.UP, caso.randf_range(-0.7, 0.7) + (PI if i % 2 == 0 else 0.0)).scaled(Vector3(1.0, 1.0, 1.0) * caso.randf_range(0.80, 1.12)),
				Vector3(0.26 * sin(i * 2.1) + caso.randf_range(-0.10, 0.10), 0, -9.7 + 0.93 * i)))
	Scolpiti.tante("pietra_passo", n, passi, {}, 60.0)
	var pile: Array[Transform3D] = []
	for p in PILE_SASSI:
		pile.append(Transform3D(Basis.from_euler(Vector3(caso.randf_range(-0.04, 0.04), caso.randf() * TAU, caso.randf_range(-0.04, 0.04))).scaled(Vector3.ONE * p.z), Vector3(p.x, 0, p.y)))
	Scolpiti.tante("pila_sassi", n, pile, {}, 60.0)
	for lato in [-1.0, 1.0]:
		var e := Scenografia._edicola(caso)
		for q in e.find_children("*", "OmniLight3D", true, false):          # due vicine: metà luce ciascuna, sennò l'erba davanti si sbianca
			q.set_meta("energia", 0.75)
		e.position = Vector3(lato * 2.3, 0, -10.4)
		e.rotation.y = PI - lato * 0.22
		n.add_child(e)
	n.add_child(Fatui.crea([Vector3(-3.6, 1.15, -2.2), Vector3(4.3, 1.4, 2.9), Vector3(-1.2, 1.9, 4.6), Vector3(1.6, 1.0, -4.4), Vector3(-6.6, 1.3, 3.2), Vector3(7.0, 1.6, -1.6)]))
	_nebbia(n, Vector3(0, 0.5, 0), Vector3(27, 2.6, 27), 0.11, Color(0.42, 0.78, 0.80))


const PILE_SASSI := [Vector3(-1.05, -8.7, 0.95), Vector3(1.10, -7.1, 1.25), Vector3(-0.95, -5.4, 0.8), Vector3(1.25, -3.5, 1.1), Vector3(-1.75, -2.0, 1.4), Vector3(2.1, -0.9, 0.85), Vector3(-2.2, 1.2, 1.0),
	Vector3(1.3, 2.3, 1.3), Vector3(-0.6, 2.7, 0.9), Vector3(3.9, -8.9, 1.15), Vector3(-4.3, -8.6, 0.9)]             # x, z, misura
const ALTA_CORDA := 1.18             # dove passa la corda dello steccato (oggetti.py, ALTEZZA_CORDA)

## Un ciuffo di gigli ragno bianchi: dove c'è qualcuno sepolto crescono da soli.
static func _giglio(caso: RandomNumberGenerator, dove: Vector3) -> Array:
	return [Transform3D(Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3.ONE * caso.randf_range(0.48, 0.82)), dove), Color(0.58, 0.76, 1.0, 0.06)]


## Una striscia di lino appesa: larghezza, lunghezza e verso presi a caso.
static func _striscia_bianca(caso: RandomNumberGenerator, dove: Vector3, base: Basis, lunga: float) -> Transform3D:
	return Transform3D(base.rotated(Vector3.UP, caso.randf_range(-0.5, 0.5)) * Basis.from_scale(Vector3(caso.randf_range(0.75, 1.3), lunga * caso.randf_range(0.65, 1.25), 1.0)), dove)


# ------------------------------------------------------------------ borgo sulla neve
const NEVE := Color(0.86, 0.91, 1.0)
const NEVE_OMBRA := Color(0.62, 0.72, 0.92)
const FINESTRA := Color(1.0, 0.70, 0.32)
const LUME_AURORA := Color(0.35, 0.85, 1.0)


## Quota del terreno in un punto locale del luogo, rispetto al suo piano (per ciò che sta sui pendii).
static func _quota(l: Dictionary, lx: float, lz: float) -> float:
	var c := cos(float(l.rot))
	var sn := sin(float(l.rot))
	return Dati.altezza_terreno(float(l.x) + lx * c + lz * sn, float(l.z) - lx * sn + lz * c) - (float(l.piano.y) if l.has("piano") else 0.0)          # chi non ha un piano (il ponte) sta a quota zero


static func _neve_mat() -> StandardMaterial3D:
	return Edifici.mat(NEVE, 0.92, 0.0, 0.12)


## Cumulo di neve: una calotta schiacciata.
static func _cumulo(g: Node3D, pos: Vector3, r: float, alto := 0.45) -> void:
	var mi := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = r
	sf.height = r * 2.0
	sf.radial_segments = 10
	sf.rings = 5
	mi.mesh = sf
	mi.material_override = _neve_mat()
	mi.position = pos
	mi.scale = Vector3(1.0, alto / r, 1.0)
	g.add_child(mi)


## Chiazza di luce sulla neve (un disco additivo): la luce delle finestre senza luci vere.
static func _chiazza(g: Node3D, pos: Vector3, r: float, c: Color, forza := 0.3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 2.0)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c.r, c.g, c.b, forza)
	m.albedo_texture = _disco()
	mi.material_override = m
	mi.rotation.x = -PI / 2.0
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)


static var _tex_disco: GradientTexture2D


static func _disco() -> GradientTexture2D:
	if _tex_disco == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		_tex_disco = GradientTexture2D.new()
		_tex_disco.gradient = gr
		_tex_disco.fill = GradientTexture2D.FILL_RADIAL
		_tex_disco.fill_from = Vector2(0.5, 0.5)
		_tex_disco.fill_to = Vector2(1.0, 0.5)
		_tex_disco.width = 64
		_tex_disco.height = 64
	return _tex_disco


## Una casa di tronchi scuri su uno zoccolo di pietra, col tetto ricurvo carico di neve, il camino e le finestre
## accese. Il davanti (la porta) guarda +z. `luci`: il nodo che non si fonde (emissioni e chiazze).
static func _casa_neve(w: float, d: float, seme: int, luci: Node3D, base: Transform3D) -> Node3D:
	var g := Node3D.new()
	var tronchi := Edifici.legno(Color(0.24, 0.16, 0.12))
	var scuro := Edifici.legno(Color(0.14, 0.09, 0.07))
	var pietra := Edifici.pietra(PIETRA_N.darkened(0.1))
	var intonaco := Edifici.intonaco(Color(0.56, 0.52, 0.50))
	var H := 2.7 + 0.3 * float(seme % 2)
	Edifici.scatola(Vector3(w + 0.6, 0.6, d + 0.6), Vector3(0, 0.3, 0), pietra, g)
	Edifici.scatola(Vector3(w, H, d), Vector3(0, 0.6 + H * 0.5, 0), intonaco, g)
	# tronchi orizzontali fino a mezza altezza, montanti agli angoli, trave di gronda
	for k in range(4):
		Edifici.scatola(Vector3(w + 0.16, 0.3, d + 0.16), Vector3(0, 0.78 + k * 0.34, 0), tronchi if k % 2 == 0 else scuro, g)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Edifici.scatola(Vector3(0.34, H, 0.34), Vector3(sx * w * 0.5, 0.6 + H * 0.5, sz * d * 0.5), scuro, g)
	Edifici.scatola(Vector3(w + 0.3, 0.24, d + 0.3), Vector3(0, 0.6 + H - 0.12, 0), scuro, g)
	# il tetto vero che spunta sotto la neve, poi la coltre
	var gronda := Edifici.scatola(Vector3(w + 2.3, 0.16, d + 2.3), Vector3(0, 0.6 + H + 0.06, 0), scuro, g)
	gronda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var t := Edifici.tetto(w, d, 2.5 + 0.4 * float(seme % 3), 1.05, NEVE, 0.4)
	t.material_override = _neve_mat()
	t.position.y = 0.6 + H + 0.12
	g.add_child(t)
	# neve che sporge dalla gronda: quattro cordoli arrotondati
	for sz in [-1.0, 1.0]:
		var c1 := Edifici.cilindro(0.2, 0.2, w + 2.0, Vector3(0, 0.6 + H + 0.2, sz * (d * 0.5 + 1.02)), _neve_mat(), g, 7)
		c1.rotation.z = PI / 2.0
	for sx in [-1.0, 1.0]:
		var c2 := Edifici.cilindro(0.2, 0.2, d + 2.0, Vector3(sx * (w * 0.5 + 1.02), 0.6 + H + 0.2, 0), _neve_mat(), g, 7)
		c2.rotation.x = PI / 2.0
	# ghiaccioli sul davanti
	var ghiaccio := Edifici.mat(Color(0.75, 0.9, 1.0), 0.15, 0.0, 0.5)
	for k in range(int(w)):
		var lung := 0.25 + 0.3 * fposmod(float(k * 7 + seme) * 0.618, 1.0)
		Edifici.cilindro(0.035, 0.0, lung, Vector3(-w * 0.5 + 0.6 + float(k) * (w - 0.6) / w, 0.6 + H + 0.05 - lung * 0.5, d * 0.5 + 1.05), ghiaccio, g, 5)
	# camino di pietra col cappello di neve
	var cx := (w * 0.5 - 1.2) * (1.0 if seme % 2 == 0 else -1.0)
	Edifici.scatola(Vector3(0.8, 2.6, 0.8), Vector3(cx, 0.6 + H + 1.5, -d * 0.18), pietra, g)
	Edifici.scatola(Vector3(1.0, 0.22, 1.0), Vector3(cx, 0.6 + H + 2.9, -d * 0.18), _neve_mat(), g)
	# porta, lanterna accanto, gradino
	Edifici.scatola(Vector3(1.3, 2.0, 0.12), Vector3(0, 0.6 + 1.0, d * 0.5 + 0.07), Edifici.mat(Color(0.20, 0.12, 0.08), 0.7), g)
	Edifici.scatola(Vector3(1.6, 0.14, 0.2), Vector3(0, 0.6 + 2.1, d * 0.5 + 0.1), scuro, g)
	Edifici.scatola(Vector3(1.9, 0.3, 1.0), Vector3(0, 0.15, d * 0.5 + 0.75), pietra, g)
	# finestre accese: due davanti, una per fianco, una dietro
	var vetro := Edifici.mat(FINESTRA, 0.5, 0.0, 3.2)
	var finestre: Array = []
	for sx in [-1.0, 1.0]:
		finestre.append([Vector3(sx * (w * 0.5 - 1.25), 0.6 + H * 0.6, d * 0.5 + 0.05), 0.0])
		finestre.append([Vector3(sx * (w * 0.5 + 0.05), 0.6 + H * 0.6, 0.0), sx * PI / 2.0])
	finestre.append([Vector3(0, 0.6 + H * 0.6, -d * 0.5 - 0.05), PI])
	for f in finestre:
		var pos: Vector3 = f[0]
		var yaw: float = f[1]
		var b := Basis(Vector3.UP, yaw)
		var v := Edifici.scatola(Vector3(1.0, 0.95, 0.06), base * pos, vetro, luci)
		v.basis = base.basis * b
		var tel := Edifici.scatola(Vector3(1.2, 0.09, 0.1), pos + b * Vector3(0, 0.0, 0.02), scuro, g)
		tel.basis = b
		var tel2 := Edifici.scatola(Vector3(0.09, 1.1, 0.1), pos + b * Vector3(0, 0.0, 0.02), scuro, g)
		tel2.basis = b
		var dav := Edifici.scatola(Vector3(1.3, 0.12, 0.3), pos + b * Vector3(0, -0.58, 0.12), _neve_mat(), g)
		dav.basis = b
		# la chiazza calda sulla neve davanti alla finestra
		_chiazza(luci, base * (pos + b * Vector3(0, 0, 1.7)) * Vector3(1, 0, 1) + Vector3(0, base.origin.y + 0.06, 0), 2.1, FINESTRA, 0.32)
	var lan := Edifici.scatola(Vector3(0.24, 0.32, 0.24), base * Vector3(1.05, 0.6 + 1.75, d * 0.5 + 0.3), Edifici.mat(FINESTRA, 0.5, 0.0, 4.0), luci)
	lan.basis = base.basis
	Edifici.scatola(Vector3(0.06, 0.06, 0.4), Vector3(1.05, 0.6 + 1.98, d * 0.5 + 0.2), scuro, g)
	# cumuli contro i muri e una catasta di legna sotto la gronda
	_cumulo(g, Vector3(-w * 0.5 - 0.3, 0.0, d * 0.2), 1.1, 0.5)
	_cumulo(g, Vector3(w * 0.3, 0.0, -d * 0.5 - 0.4), 1.3, 0.55)
	var lato := -1.0 if seme % 2 == 0 else 1.0
	for i in range(3):
		for j in range(3 - i):
			var ceppo := Edifici.cilindro(0.15, 0.15, 1.1, Vector3(lato * (w * 0.5 + 0.55), 0.17 + i * 0.27, -d * 0.2 + (j + i * 0.5) * 0.32), tronchi, g, 6)
			ceppo.rotation.x = PI / 2.0
	Edifici.scatola(Vector3(0.5, 0.12, 1.3), Vector3(lato * (w * 0.5 + 0.55), 0.95, -d * 0.2 + 0.32), _neve_mat(), g)
	return g


## Pino carico di neve: tronco e quattro palchi di rami con la loro coltre.
static func _pino_neve(g: Node3D, pos: Vector3, sc: float, seme: int) -> void:
	var verde := Edifici.mat(Color(0.07, 0.2, 0.16), 0.95)
	var verde2 := Edifici.mat(Color(0.09, 0.26, 0.2), 0.95)
	var tronco := Edifici.legno(Color(0.16, 0.11, 0.09))
	var alto := 6.6 * sc
	Edifici.cilindro(0.12 * sc, 0.3 * sc, alto * 0.5, pos + Vector3(0, alto * 0.25 - 0.3, 0), tronco, g, 6)
	for k in range(4):
		var t := float(k) / 3.0
		var r := lerpf(2.3, 0.75, t) * sc
		var y := lerpf(1.6, 5.3, t) * sc
		var hh := lerpf(2.6, 1.7, t) * sc
		var cono := Edifici.cilindro(0.0, r, hh, pos + Vector3(0, y + hh * 0.5 - 0.6 * sc, 0), verde if (k + seme) % 2 == 0 else verde2, g, 8)
		cono.rotation.y = float(seme) * 0.7 + float(k) * 0.4
		# la neve: un cono più basso e un po' più stretto appoggiato sopra, spostato di lato
		var n2 := Edifici.cilindro(0.0, r * 0.82, hh * 0.72, pos + Vector3(0.08 * sc * sin(float(seme + k)), y + hh * 0.5 - 0.6 * sc + hh * 0.2, 0.08 * sc * cos(float(seme + k))), _neve_mat(), g, 8)
		n2.rotation.y = cono.rotation.y + 0.39


static func _lampione(g: Node3D, luci: Node3D, pos: Vector3, base: Transform3D, verso: float) -> void:
	var scuro := Edifici.legno(Color(0.14, 0.09, 0.07))
	Edifici.cilindro(0.07, 0.1, 3.0, pos + Vector3(0, 1.5, 0), scuro, g, 6)
	var braccio := Edifici.scatola(Vector3(0.9, 0.07, 0.07), pos + Vector3(cos(verso) * 0.35, 2.85, -sin(verso) * 0.35), scuro, g)
	braccio.rotation.y = verso
	Edifici.scatola(Vector3(0.3, 0.1, 0.3), pos + Vector3(0, 3.05, 0), _neve_mat(), g)
	var q := pos + Vector3(cos(verso) * 0.72, 2.5, -sin(verso) * 0.72)
	Edifici.scatola(Vector3(0.3, 0.08, 0.3), q + Vector3(0, 0.26, 0), scuro, g)
	var lume := Edifici.scatola(Vector3(0.26, 0.4, 0.26), base * q, Edifici.mat(FINESTRA, 0.5, 0.0, 4.5), luci)
	lume.basis = base.basis
	_chiazza(luci, base * Vector3(q.x, pos.y + 0.07, q.z), 2.6, FINESTRA, 0.3)


static func _borgo_neve(n: Node3D, s: Node3D, l: Dictionary) -> void:
	var pietra := Edifici.pietra(PIETRA_N)
	var chiara := Edifici.pietra(PIETRA_N.lightened(0.18))
	var scuro := Edifici.legno(Color(0.14, 0.09, 0.07))
	var id := Transform3D.IDENTITY
	# --- le case
	var k := 0
	for c in l.case:
		var y := _quota(l, float(c.x), float(c.z))
		var base := Transform3D(Basis(Vector3.UP, float(c.rot)), Vector3(float(c.x), y, float(c.z)))
		var casa := _casa_neve(float(c.w), float(c.d), k, n, base)
		casa.transform = base
		s.add_child(casa)
		k += 1
	# --- la piazzetta: basamento a gradini e il Lume dell'Aurora (un braciere di pietra con la fiamma azzurra)
	Edifici.cilindro(2.2, 2.4, 0.2, Vector3(0, 0.1, 0), chiara, s, 12)
	Edifici.cilindro(1.25, 1.4, 0.5, Vector3(0, 0.45, 0), pietra, s, 8)
	Edifici.cilindro(0.5, 0.75, 1.5, Vector3(0, 1.45, 0), chiara, s, 8)
	Edifici.cilindro(1.15, 0.55, 0.5, Vector3(0, 2.45, 0), pietra, s, 8)
	Edifici.cilindro(1.0, 1.0, 0.08, Vector3(0, 2.68, 0), Edifici.mat(LUME_AURORA, 0.3, 0.0, 3.5), n, 12)
	Edifici.cilindro(0.0, 0.62, 1.9, Vector3(0, 3.6, 0), _alone(Color(0.3, 0.9, 1.0, 0.7)), n, 8)
	Edifici.cilindro(0.0, 0.34, 2.7, Vector3(0, 3.95, 0), _alone(Color(0.7, 1.0, 1.0, 0.8)), n, 6)
	Edifici.cilindro(0.5, 1.2, 9.0, Vector3(0, 7.0, 0), _alone(Color(0.2, 0.7, 1.0, 0.1)), n, 10)
	_chiazza(n, Vector3(0, 0.08, 0), 8.0, LUME_AURORA, 0.34)
	_luce(n, Vector3(0, 3.4, 0), LUME_AURORA, 3.0, 18.0)
	for a in range(4):
		_cumulo(s, Vector3(sin(a * 1.57 + 0.6) * 2.5, 0.0, cos(a * 1.57 + 0.6) * 2.5), 0.9, 0.35)
	# --- la Torre della Vedetta sulla gobba
	var tq: Dictionary = l.torre
	var ty := _quota(l, float(tq.x), float(tq.z))
	var tp := Vector3(float(tq.x), ty, float(tq.z))
	Edifici.cilindro(3.1, 3.5, 1.0, tp + Vector3(0, 0.2, 0), pietra, s, 10)
	Edifici.cilindro(2.35, 2.75, 9.5, tp + Vector3(0, 5.4, 0), chiara, s, 10)
	for h in [3.2, 6.6]:
		Edifici.cilindro(2.75, 2.75, 0.3, tp + Vector3(0, float(h), 0), pietra, s, 10)
	Edifici.cilindro(3.3, 2.5, 0.7, tp + Vector3(0, 10.4, 0), pietra, s, 10)          # la mensola del ballatoio
	Edifici.cilindro(3.35, 3.35, 0.14, tp + Vector3(0, 10.85, 0), _neve_mat(), s, 10)
	for i in range(10):
		var a := TAU * float(i) / 10.0
		Edifici.scatola(Vector3(0.14, 0.9, 0.14), tp + Vector3(sin(a) * 3.15, 11.3, cos(a) * 3.15), scuro, s)
	var corrimano := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 3.08
	tor.outer_radius = 3.24
	tor.rings = 10
	tor.ring_segments = 4
	corrimano.mesh = tor
	corrimano.material_override = scuro
	corrimano.position = tp + Vector3(0, 11.75, 0)
	s.add_child(corrimano)
	# la stanza della lanterna: sei montanti, vetri accesi d'azzurro, tetto a cono con la neve
	Edifici.cilindro(1.75, 1.75, 2.3, tp + Vector3(0, 12.0, 0), Edifici.mat(LUME_AURORA, 0.4, 0.0, 2.6), n, 6)
	for i in range(6):
		var a2 := TAU * (float(i) + 0.5) / 6.0 + TAU / 12.0
		Edifici.scatola(Vector3(0.3, 2.4, 0.3), tp + Vector3(sin(a2) * 1.72, 12.0, cos(a2) * 1.72), scuro, s).rotation.y = a2
	Edifici.cilindro(2.2, 2.2, 0.2, tp + Vector3(0, 13.25, 0), scuro, s, 10)
	Edifici.cilindro(0.0, 2.55, 3.4, tp + Vector3(0, 15.05, 0), _neve_mat(), s, 10)
	Edifici.cilindro(0.0, 1.3, 2.0, tp + Vector3(0, 16.1, 0), Edifici.mat(NEVE_OMBRA, 0.9), s, 10)
	Edifici.cilindro(0.04, 0.06, 1.6, tp + Vector3(0, 17.4, 0), Edifici.mat(Color(0.7, 0.8, 0.9), 0.3, 0.8), s, 5)
	Edifici.cilindro(0.6, 2.2, 14.0, tp + Vector3(0, 21.0, 0), _alone(Color(0.25, 0.75, 1.0, 0.07)), n, 10)
	_luce(n, tp + Vector3(0, 12.2, 0), LUME_AURORA, 2.6, 22.0)
	# porta e finestrelle accese lungo il fusto (la porta guarda la piazzetta: +z)
	Edifici.scatola(Vector3(1.3, 2.2, 0.3), tp + Vector3(0, 1.75, 2.72), Edifici.mat(Color(0.18, 0.11, 0.08), 0.7), s)
	Edifici.scatola(Vector3(1.8, 0.3, 0.5), tp + Vector3(0, 3.0, 2.7), pietra, s)
	for q in [[0.5, 5.0], [2.4, 7.9], [-1.6, 4.4], [3.7, 5.6]]:
		var a3 := float(q[0])
		var fin := Edifici.scatola(Vector3(0.5, 0.95, 0.1), tp + Vector3(sin(a3) * 2.52, float(q[1]), cos(a3) * 2.52), Edifici.mat(FINESTRA, 0.5, 0.0, 3.4), n)
		fin.rotation.y = a3
	_chiazza(n, tp + Vector3(0, 0.75, 4.2), 2.6, FINESTRA, 0.28)
	# gradini di pietra lungo la salita
	for i in range(7):
		var t := float(i) / 6.0
		var px := lerpf(5.2, 2.0, t)
		var pz := lerpf(-13.5, -20.8, t)
		var g := Edifici.scatola(Vector3(2.2, 0.26, 0.9), Vector3(px, _quota(l, px, pz) + 0.05, pz), chiara if i % 2 == 0 else pietra, s)
		g.rotation.y = 0.42
	# --- il cancello: due pali, la traversa, un tettuccio di neve e due lanterne
	var cz := float(l.cancello.z)
	var cm := float(l.cancello.mezzo)
	var cy := _quota(l, 0.0, cz)
	for lato in [-1.0, 1.0]:
		Edifici.cilindro(0.26, 0.32, 5.0, Vector3(lato * cm, cy + 2.3, cz), scuro, s, 8)
		Edifici.scatola(Vector3(0.9, 0.5, 0.9), Vector3(lato * cm, cy + 0.2, cz), pietra, s)
		_lume(n, Vector3(lato * (cm - 0.55), cy + 3.2, cz + 0.1), FINESTRA, 0.28)
		Edifici.scatola(Vector3(0.06, 0.5, 0.06), Vector3(lato * (cm - 0.55), cy + 3.6, cz + 0.1), scuro, s)
		_cumulo(s, Vector3(lato * (cm + 0.9), cy, cz + 0.3), 1.2, 0.5)
	Edifici.scatola(Vector3(cm * 2.0 + 1.9, 0.34, 0.4), Vector3(0, cy + 4.3, cz), scuro, s)
	Edifici.scatola(Vector3(cm * 2.0 + 0.9, 0.26, 0.3), Vector3(0, cy + 3.75, cz), scuro, s)
	Edifici.scatola(Vector3(cm * 2.0 + 2.6, 0.2, 1.3), Vector3(0, cy + 4.62, cz), Edifici.legno(Color(0.2, 0.13, 0.1)), s)
	Edifici.scatola(Vector3(cm * 2.0 + 2.4, 0.26, 1.15), Vector3(0, cy + 4.84, cz), _neve_mat(), s)
	_chiazza(n, Vector3(0, cy + 0.07, cz + 0.4), 4.0, FINESTRA, 0.3)
	# --- lampioni lungo il sentiero (il braccio guarda il sentiero: verso x = 0 del tratto)
	for q in l.lampioni:
		var lx := float(q[0])
		var lz := float(q[1])
		_lampione(s, n, Vector3(lx, _quota(l, lx, lz), lz), id, 0.0 if lx < 0.0 else PI)
	# --- il banco dell'erborista
	var b: Dictionary = l.banco
	var banco := Edifici.bancarella(Color(0.22, 0.36, 0.52), "erbe")
	banco.position = Vector3(float(b.x), _quota(l, float(b.x), float(b.z)), float(b.z))
	banco.rotation.y = float(b.rot)
	s.add_child(banco)
	var telo_neve := Edifici.scatola(Vector3(4.4, 0.14, 2.2), Vector3(0, 3.05, 0.15), _neve_mat(), banco)
	telo_neve.rotation.x = 0.18
	# --- pini
	var i2 := 0
	for p in l.pini:
		var px2 := float(p.x)
		var pz2 := float(p.z)
		_pino_neve(s, Vector3(px2, _quota(l, px2, pz2), pz2), float(p.s), i2)
		i2 += 1
	# --- un pupazzo di neve, una slitta e qualche cumulo lungo il sentiero
	var pup := Vector3(8.5, 0.0, 22.0)
	for q in [[0.62, 0.5], [0.45, 1.3], [0.3, 1.95]]:
		_cumulo(s, pup + Vector3(0, float(q[1]), 0), float(q[0]), float(q[0]))
	for lato in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.06, 0.06, 0.02), pup + Vector3(lato * 0.1, 2.02, 0.28), Edifici.mat(Color(0.03, 0.03, 0.04), 0.5), s)
		var braccio := Edifici.cilindro(0.02, 0.03, 0.9, pup + Vector3(lato * 0.75, 1.45, 0), scuro, s, 4)
		braccio.rotation.z = lato * -1.1
	Edifici.cilindro(0.0, 0.05, 0.3, pup + Vector3(0, 1.95, 0.4), Edifici.mat(Color(1.0, 0.5, 0.15), 0.6), s, 5).rotation.x = PI / 2.0
	var slitta := Node3D.new()
	slitta.position = Vector3(-7.5, 0.0, 27.5)
	slitta.rotation.y = 0.5
	s.add_child(slitta)
	Edifici.scatola(Vector3(0.9, 0.08, 1.8), Vector3(0, 0.4, 0), scuro, slitta)
	for lato in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.07, 0.07, 2.1), Vector3(lato * 0.4, 0.08, 0.05), scuro, slitta)
		for z in [-0.6, 0.6]:
			Edifici.scatola(Vector3(0.06, 0.34, 0.06), Vector3(lato * 0.4, 0.24, float(z)), scuro, slitta)
	Edifici.scatola(Vector3(0.7, 0.36, 0.8), Vector3(0, 0.62, -0.3), Edifici.mat(Color(0.3, 0.2, 0.14), 0.8), slitta)
	for q in [[3.6, 30.0, 1.3], [-5.5, 16.0, 1.5], [6.5, 20.5, 1.1], [-8.5, 4.0, 1.2], [9.5, -6.5, 1.4], [-4.5, -22.0, 1.6], [12.0, 6.5, 1.0]]:
		_cumulo(s, Vector3(float(q[0]), _quota(l, float(q[0]), float(q[1])), float(q[1])), float(q[2]), 0.42)
	# due luci calde fra le case (le finestre fanno solo emissione)
	_luce(n, Vector3(-8.0, 2.6, 6.0), FINESTRA, 1.5, 15.0)
	_luce(n, Vector3(8.5, 2.6, -7.0), FINESTRA, 1.5, 15.0)


# ------------------------------------------------------------------ mattoni dei luoghi nuovi
## Luce vera che di giorno è quasi spenta e di notte piena (gruppo `luci_notte`, tenebra.gd).
static func _luce_notte(g: Node3D, pos: Vector3, colore: Color, energia: float, raggio: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = energia
	l.omni_range = raggio
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	l.light_volumetric_fog_energy = 1.5
	l.position = pos
	l.set_meta("energia", energia)
	l.add_to_group("luci_notte")
	g.add_child(l)


## Nebbia che ristagna in un luogo (un volume a ellissoide): rada di giorno, fitta di notte (gruppo `nebbie_notte`).
static func _nebbia(g: Node3D, pos: Vector3, dim: Vector3, densita: float, colore: Color) -> void:
	var v := FogVolume.new()
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	v.size = dim
	var m := FogMaterial.new()
	m.density = densita
	m.albedo = colore
	m.emission = colore * 0.12
	m.edge_fade = 0.6
	m.height_falloff = 0.35
	v.material = m
	v.position = pos
	v.set_meta("densita", densita)
	v.add_to_group("nebbie_notte")
	g.add_child(v)


## Pulviscolo di luce che sale piano (solo di notte e da vicino: gruppo `falene`).
static func _pulviscolo(g: Node3D, pos: Vector3, scatola: Vector3, quanti: int, c: Color) -> void:
	var p := GPUParticles3D.new()
	p.amount = quanti
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emitting = false
	p.position = pos
	p.visibility_aabb = AABB(-scatola - Vector3(2, 2, 2), scatola * 2.0 + Vector3(4, 10, 4))
	p.visibility_range_end = 70.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = scatola
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0.05, 0.06, 0.0)
	var cs := Curve.new()
	cs.add_point(Vector2(0, 0))
	cs.add_point(Vector2(0.25, 1))
	cs.add_point(Vector2(0.8, 0.8))
	cs.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = cs
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(c.r, c.g, c.b, 0.9)
	m.albedo_texture = _disco()
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA          # davanti alla visuale un granello diventava una palla
	m.distance_fade_min_distance = 1.5
	m.distance_fade_max_distance = 5.0
	q.material = m
	p.draw_pass_1 = q
	p.add_to_group("falene")
	g.add_child(p)


## Un punto del luogo dove i corvi si posano (coordinate locali) e, se `cupo`, uno stormo che gira sopra.
static func _posatoio(n: Node3D, locale: Vector3) -> void:
	Scenografia.posatoi.append(n.transform * locale)


static func _blocco(dim: Vector3, pos: Vector3, rot: Vector3, m: Material, g: Node3D) -> MeshInstance3D:
	var b := Edifici.scatola(dim, pos, m, g)
	b.rotation = rot
	return b


# ------------------------------------------------------------------ petali
## Petali che cadono piano dall'Albero Bianco (sempre: di giorno chiari, di notte prendono la luce della chioma).
static func _petali(g: Node3D, pos: Vector3, c: Color) -> void:
	var p := GPUParticles3D.new()
	p.amount = 34
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.position = pos
	p.visibility_aabb = AABB(Vector3(-7, -9, -7), Vector3(14, 12, 14))
	p.visibility_range_end = 70.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 3.6
	pm.direction = Vector3(0.3, -1, 0.1)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0.12, -0.28, 0.05)
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR          # la forma del petalo (prima erano rettangolini)
	m.alpha_scissor_threshold = 0.4
	m.albedo_texture = Cielo._petalo()
	m.albedo_color = c.lerp(Color.WHITE, 0.3)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.4
	q.material = m
	p.draw_pass_1 = q
	g.add_child(p)


# ------------------------------------------------------------------ bivacco e fuochi solitari
## Tronco steso per sedersi (lungo l'asse x del nodo).
static func _tronco_seduta(s: Node3D, pos: Vector3, yaw: float, lungo := 2.2) -> void:
	var t := Edifici.cilindro(0.3, 0.34, lungo, pos + Vector3(0, 0.3, 0), Edifici.legno(Color(0.24, 0.17, 0.12)), s, 9)
	t.rotation = Vector3(0, yaw, PI / 2.0)
	for lato in [-1.0, 1.0]:
		var testa := Edifici.cilindro(0.29, 0.29, 0.03, pos + Vector3(cos(yaw) * lato * lungo * 0.5, 0.3, -sin(yaw) * lato * lungo * 0.5), Edifici.legno(Color(0.5, 0.4, 0.26)), s, 9)
		testa.rotation = Vector3(0, yaw, PI / 2.0)


## Giaciglio: una stuoia e una coperta arrotolata.
static func _giaciglio(s: Node3D, pos: Vector3, yaw: float, c: Color) -> void:
	var st := Edifici.scatola(Vector3(0.85, 0.06, 1.9), pos + Vector3(0, 0.04, 0), Edifici.mat(Color(0.42, 0.36, 0.24), 0.95), s)
	st.rotation.y = yaw
	var ro := Edifici.cilindro(0.16, 0.16, 0.8, pos + Vector3(sin(yaw) * -0.8, 0.2, cos(yaw) * -0.8), Edifici.mat(c, 0.95), s, 8)
	ro.rotation = Vector3(0, yaw, PI / 2.0)


## Tenda a capanna: due falde di tela su un colmo, il fondo chiuso, il davanti (+z) aperto e buio, picchetti.
static func _tenda(s: Node3D, pos: Vector3, yaw: float, tela_c: Color, seme: int) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	s.add_child(g)
	var tela := Edifici.mat(tela_c, 0.95)
	var scuro := Edifici.mat(tela_c.darkened(0.45), 0.95)
	var palo := Edifici.legno(Color(0.2, 0.14, 0.1))
	var lung := 3.0
	var alto := 2.0
	var mezza := 1.7
	var falda := sqrt(alto * alto + mezza * mezza)
	var ang := atan2(alto, mezza)
	for lato in [-1.0, 1.0]:
		var f := Edifici.scatola(Vector3(falda + 0.2, 0.05, lung), Vector3(lato * mezza * 0.5, alto * 0.5, 0), tela, g)
		f.rotation.z = lato * -ang
		# una toppa
		if (seme + int(lato)) % 2 == 0:
			var t := Edifici.scatola(Vector3(0.6, 0.06, 0.7), Vector3(lato * mezza * 0.55, alto * 0.47, 0.5 * lato), scuro, g)
			t.rotation.z = lato * -ang
		Edifici.cilindro(0.03, 0.04, 0.4, Vector3(lato * (mezza + 0.5), 0.15, lung * 0.5), palo, g, 5).rotation.z = lato * 0.5
		Edifici.cilindro(0.03, 0.04, 0.4, Vector3(lato * (mezza + 0.5), 0.15, -lung * 0.5), palo, g, 5).rotation.z = lato * 0.5
	for sz in [-1.0, 1.0]:
		Edifici.cilindro(0.06, 0.07, alto + 0.35, Vector3(0, (alto + 0.35) * 0.5, sz * lung * 0.5), palo, g, 6)
	Edifici.scatola(Vector3(0.09, 0.09, lung + 0.5), Vector3(0, alto + 0.03, 0), palo, g)
	# il fondo: un triangolo di tela scura (tre strisce a scalare)
	for k in range(4):
		var w := (mezza * 2.0) * (1.0 - float(k) / 4.0) - 0.15
		Edifici.scatola(Vector3(w, alto / 4.0 + 0.02, 0.05), Vector3(0, alto / 8.0 + k * alto / 4.0, -lung * 0.5 + 0.05), scuro, g)
	# dentro: il buio e un giaciglio
	Edifici.scatola(Vector3(mezza * 1.5, 0.04, lung - 0.3), Vector3(0, 0.03, 0), Edifici.mat(Color(0.3, 0.26, 0.2), 0.95), g)
	_giaciglio(g, Vector3(0.35, 0.03, -0.1), 0.0, tela_c.lerp(Color(0.5, 0.2, 0.15), 0.5))


## Carro coperto: cassone, quattro ruote, telone ad arco, stanghe a terra.
static func _carro_coperto(s: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	s.add_child(g)
	var legno := Edifici.legno(Color(0.3, 0.21, 0.14))
	var scuro := Edifici.legno(Color(0.16, 0.11, 0.08))
	var tela := Edifici.mat(Color(0.62, 0.56, 0.44), 0.95)
	Edifici.scatola(Vector3(4.0, 0.16, 1.9), Vector3(0, 0.95, 0), legno, g)
	for lato in [-1.0, 1.0]:
		Edifici.scatola(Vector3(4.0, 0.6, 0.08), Vector3(0, 1.3, lato * 0.92), legno, g)
		for sx in [-1.0, 1.0]:
			var ruota := Edifici.cilindro(0.62, 0.62, 0.12, Vector3(sx * 1.35, 0.62, lato * 1.08), scuro, g, 12)
			ruota.rotation.x = PI / 2.0
			var mozzo := Edifici.cilindro(0.14, 0.14, 0.2, Vector3(sx * 1.35, 0.62, lato * 1.12), legno, g, 8)
			mozzo.rotation.x = PI / 2.0
	for sx in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.08, 0.6, 1.9), Vector3(sx * 1.96, 1.3, 0), legno, g)
	# il telone: cinque centine e la tela fra l'una e l'altra (un mezzo tubo schiacciato)
	var telo := Edifici.cilindro(1.0, 1.0, 3.7, Vector3(0, 1.62, 0), tela, g, 12)
	telo.rotation.z = PI / 2.0
	telo.scale = Vector3(1.15, 1.0, 0.95)
	for k in range(5):
		var ce := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 1.0
		tor.outer_radius = 1.08
		tor.rings = 14
		tor.ring_segments = 4
		ce.mesh = tor
		ce.material_override = scuro
		ce.position = Vector3(-1.8 + k * 0.9, 1.62, 0)
		ce.rotation.z = PI / 2.0
		ce.scale = Vector3(1.15, 1.0, 0.95)
		g.add_child(ce)
	for lato in [-1.0, 1.0]:
		var st := Edifici.scatola(Vector3(2.6, 0.08, 0.08), Vector3(3.2, 0.55, lato * 0.5), scuro, g)
		st.rotation.z = -0.3
	Edifici.cassa(Vector3(-2.9, 0, 0.9), 0.8, 0.3, g)
	Edifici.cassa(Vector3(-3.0, 0, -0.3), 0.65, -0.2, g)
	Edifici.botte(Vector3(-2.5, 0, -1.4), g)


## Cavallo di frisia: una trave e pali appuntiti incrociati.
static func _frisia(s: Node3D, pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	s.add_child(g)
	var legno := Edifici.legno(Color(0.22, 0.16, 0.11))
	Edifici.cilindro(0.1, 0.1, 3.3, Vector3(0, 0.75, 0), legno, g, 6).rotation.z = PI / 2.0
	for k in range(5):
		for lato in [-1.0, 1.0]:
			var p := Edifici.cilindro(0.0, 0.07, 2.0, Vector3(-1.3 + k * 0.65, 0.75, 0), legno, g, 5)
			p.rotation.x = lato * 0.85


static func _bivacco(n: Node3D, s: Node3D, l: Dictionary) -> void:
	var legno := Edifici.legno(Color(0.22, 0.15, 0.1))
	var ferro := Edifici.mat(Color(0.14, 0.14, 0.15), 0.6, 0.3)
	var tele: Array[Color] = [Color(0.52, 0.44, 0.3), Color(0.44, 0.24, 0.2), Color(0.36, 0.4, 0.32)]
	var k := 0
	for t in l.tende:
		_tenda(s, Vector3(float(t.x), 0, float(t.z)), float(t.rot), tele[k % 3], k)
		k += 1
	_carro_coperto(s, Vector3(float(l.carro.x), 0, float(l.carro.z)), float(l.carro.rot))
	for b in l.barriere:
		_frisia(s, Vector3(float(b.x), _quota(l, float(b.x), float(b.z)), float(b.z)), float(b.rot))
	# i tronchi per sedersi attorno al falò (messi di traverso rispetto al fuoco)
	for q in [Vector2(-3.4, -2.2), Vector2(0.2, 3.9)]:
		_tronco_seduta(s, Vector3(q.x, 0, q.y), atan2(q.x, q.y) + PI / 2.0)
	# la pentola sul treppiede, con le sue braci
	var pp := Vector3(3.2, 0, -3.0)
	for j in range(3):
		var a := TAU * j / 3.0
		Edifici.cilindro(0.04, 0.05, 2.1, pp + Vector3(sin(a) * 0.42, 0.95, cos(a) * 0.42), legno, s, 5).rotation = Vector3(cos(a) * 0.42, 0, -sin(a) * 0.42)
	Edifici.cilindro(0.012, 0.012, 0.8, pp + Vector3(0, 1.4, 0), ferro, s, 4)
	Scenografia._sfera(0.36, pp + Vector3(0, 0.82, 0), ferro, s, 0.8)
	Edifici.cilindro(0.33, 0.33, 0.03, pp + Vector3(0, 0.98, 0), Edifici.mat(Color(0.5, 0.36, 0.2), 0.7), s, 10)
	Edifici.cilindro(0.32, 0.32, 0.05, pp + Vector3(0, 0.04, 0), Edifici.mat(Color(1.0, 0.35, 0.08), 0.7, 0.0, 2.6), n, 8)
	# la rastrelliera: due cavalletti, una traversa, tre lance e uno scudo tondo
	var rp := Vector3(6.4, 0, 3.6)
	var ry := atan2(rp.x, rp.z)
	var rg := Node3D.new()
	rg.position = rp
	rg.rotation.y = ry
	s.add_child(rg)
	for lato in [-1.0, 1.0]:
		Edifici.cilindro(0.05, 0.06, 1.5, Vector3(lato * 0.75, 0.72, 0.18), legno, rg, 5).rotation.x = 0.25
		Edifici.cilindro(0.05, 0.06, 1.5, Vector3(lato * 0.75, 0.72, -0.18), legno, rg, 5).rotation.x = -0.25
	Edifici.scatola(Vector3(1.8, 0.07, 0.07), Vector3(0, 1.38, 0), legno, rg)
	for j in range(3):
		var asta := Edifici.cilindro(0.028, 0.032, 2.5, Vector3(-0.5 + j * 0.5, 1.2, -0.2), legno, rg, 5)
		asta.rotation.x = 0.2
		var punta := Edifici.cilindro(0.0, 0.055, 0.3, Vector3(-0.5 + j * 0.5, 2.55, 0.07), Edifici.mat(Color(0.5, 0.52, 0.55), 0.45, 0.3), rg, 4)
		punta.rotation.x = 0.2
	var scudo := Edifici.cilindro(0.48, 0.48, 0.07, Vector3(0.1, 0.5, -0.36), Edifici.mat(Color(0.36, 0.14, 0.1), 0.8), rg, 12)
	scudo.rotation.x = PI / 2.0 - 0.3
	# l'entrata: due pali con la lanterna di carta e una corda di bandierine stinte
	var cime: Array = []
	for lato in [-1.0, 1.0]:
		var base := Vector3(lato * 3.6, 0, 10.4)
		Edifici.cilindro(0.08, 0.11, 3.4, base + Vector3(0, 1.7, 0), legno, s, 6)
		Edifici.scatola(Vector3(0.7, 0.06, 0.06), base + Vector3(lato * -0.3, 3.1, 0), legno, s)
		Edifici.lanterna_carta(base + Vector3(lato * -0.55, 2.6, 0), Color(1.0, 0.62, 0.3), n, 1.1)
		n.add_child(Edifici.falene(base + Vector3(lato * -0.55, 2.6, 0)))
		cime.append(base + Vector3(0, 3.3, 0))
	for j in range(1, 9):
		var t := float(j) / 9.0
		var q := (cime[0] as Vector3).lerp(cime[1], t) + Vector3(0, -0.5 * sin(PI * t), 0)
		var band := Edifici.scatola(Vector3(0.3, 0.36, 0.015), q + Vector3(0, -0.2, 0), Edifici.mat([Color(0.5, 0.2, 0.16), Color(0.5, 0.44, 0.3), Color(0.24, 0.3, 0.36)][j % 3], 0.95), s)
		band.rotation.z = 0.1 * sin(j * 2.1)
	Edifici.scatola(Vector3(7.2, 0.03, 0.03), (cime[0] as Vector3 + cime[1] as Vector3) * 0.5 + Vector3(0, -0.3, 0), legno, s)
	# casse, sacchi, legna da ardere, il giaciglio di chi fa la guardia
	Edifici.cassa(Vector3(5.2, 0, -7.6), 0.8, 0.4, s)
	Edifici.botte(Vector3(-4.6, 0, -8.6), s)
	for j in range(7):
		var ce := Edifici.cilindro(0.1, 0.12, 1.1, Vector3(4.6 + (j % 4) * 0.24, 0.12 + 0.2 * (j / 4), 0.2 + (j % 2) * 0.05), legno, s, 6)
		ce.rotation = Vector3(PI / 2.0, 0.3, 0)
	_giaciglio(s, Vector3(-2.6, 0, 5.6), 0.9, Color(0.4, 0.2, 0.16))
	# lo stendardo dei Senza Strada: un'asta alta con un telo lacero
	Edifici.gonfalone(Vector3(-3.2, 0, -11.2), 6.2, Color(0.46, 0.14, 0.11), s, 1.2, 3.8, 0.55, 0.0)
	_posatoio(n, Vector3(-3.2, 6.25, -11.2))

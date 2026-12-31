class_name Luoghi
extends RefCounted
## I luoghi del mondo aperto definiti in shared/luoghi.js (`Dati.gioco.LUOGHI`): qui si costruiscono da codice.
## Il terreno (piano), gli ostacoli e lo spazio libero da piante e branchi li decide il server; il client disegna.
## Presi dal genere degli spunti dell'autore (notte fiabesca), niente di copiato:
##   ponte     Passerella delle Lucciole: un ponte vivo, i pali sono salici che hanno ributtato; nei cestini appesi dormono le lucciole: luogo_ponte.gd;
##   giardino  Giardino della Fonte Lunare: l'acqua cade in su e riempie una luna a mezz'aria, fra glicini diventati pietra: luogo_giardino.gd;
##   torre     Torre del Guardiano Muto: la testa di un guerriero di pietra grande come una casa, con la bocca murata: luogo_torre.gd;
##   cimitero  Campo dei Senza Nome: lapidi lisce, steccato di corda con le strisce bianche, l'albero secco, due edicole al cancello, fuochi fatui;
##   neve      Borgo dell'Aurora: una lanterna di pietra grande come una torre tiene lontano il gelo; sei case di paglia, e la mano gelata di chi non è arrivato: luogo_neve.gd;
##   tempio    Tempio dei Giuramenti Infranti: le colonne sono braccia di pietra alzate, dal muro di fondo guarda un occhio rotto: luogo_tempio.gd;
##   santuario Santuario delle Cento Campanelle: sette portali di corna, ognuno con la sua campana; in cima quattro suonatori di pietra ne reggono una spaccata: luogo_santuario.gd;
##   bivacco   Bivacco dei Senza Strada: tende, carro coperto, pentola, rastrelliera, cavalli di frisia attorno al falò: luogo_bivacco.gd;
##   fuoco     un fuoco solitario (variante: la barca in secca, i tre vecchi di pietra): luogo_fuoco.gd.
## I fuochi, i bracieri e la cassa delle offerte sono entità del server (punti dei luoghi): li disegna fuoco.gd.
## Una sola luce vera per luogo (si spegne da lontano); il resto è emissione. (Il Borgo dell'Aurora ne ha di più: è un villaggio.)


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
		elif String(l.tipo) == "cimitero":
			_cimitero(n, solidi, l)
		await Edifici.fondi(solidi, 260.0, respira)
		mondo.add_child(n)                   # nella scena entra già fuso: aggiungere i pezzi uno a uno costa di più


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
	Mondo.sciame(n, Tenebra.mesh_fiori(), Tenebra.materia_fiori(), fiori, false, 90.0)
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


# ------------------------------------------------------------------ attrezzi di tutti i luoghi
## Quota del terreno in un punto locale del luogo, rispetto al suo piano (per ciò che sta sui pendii).
static func _quota(l: Dictionary, lx: float, lz: float) -> float:
	var c := cos(float(l.rot))
	var sn := sin(float(l.rot))
	return Dati.altezza_terreno(float(l.x) + lx * c + lz * sn, float(l.z) - lx * sn + lz * c) - (float(l.piano.y) if l.has("piano") else 0.0)          # chi non ha un piano (il ponte) sta a quota zero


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

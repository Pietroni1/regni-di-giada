class_name FigureEsattori
extends RefCounted
## Le figure degli scontri con gli Esattori (shared/incursioni.js): i tre colossi e quello che mettono in campo. Le chiede Entita per ogni mostro il cui tipo comincia con «esa_».
## Una figura è un Personaggio come le altre (così nome, vita, bersaglio e segni funzionano), ma con dentro una forma sola.

## Dove sta il colosso rispetto al suo punto sul server (il davanti è +z), quanto è grande e a che altezza ha il nome.
const COLOSSI := {
	"esa_omote": {"chi": "omote", "dove": Vector3(0, -8.6, -9.5), "misura": 1.62, "nome": 6.5, "lumi": 1.9},
	"esa_nanashi": {"chi": "nanashi", "dove": Vector3(0, -0.4, 0), "misura": 0.80, "nome": 7.0, "lumi": 1.3},
	"esa_kotoba": {"chi": "kotoba", "dove": Vector3(0, -6.0, -17.0), "misura": 0.66, "nome": 8.5, "lumi": 1.35},
	"esa_tegata": {"chi": "tegata", "dove": Vector3(0, -2.0, -11.0), "misura": 1.0, "nome": 8.5, "lumi": 1.0},
}


static var chi_gioca := {}                # le informazioni di chi gioca: Omote ne porta la faccia (le mette gioco.gd entrando nell'arena)


static func crea(ty: String, info: Dictionary) -> Personaggio:
	if ty == "esa_anima":
		return _anima()
	var p := Personaggio.new()
	p.set_meta("colosso", true)
	if COLOSSI.has(ty):
		_colosso(p, COLOSSI[ty])
		return p
	match ty:
		"esa_doppio": return _doppio(info)
		"esa_copia": return _copia(info)
		"esa_specchio": _specchio(p)
		"esa_tavoletta": _tavoletta(p, int(info.get("pg", 0)) == 1)
		"esa_bocca": _campana(p, 0.30, true)
		"esa_pegno": _campana(p, 0.17, false)
		"esa_firma": _firma(p)
		"esa_pugno": _pugno(p)
	return p


static func _colosso(p: Personaggio, q: Dictionary) -> void:
	var opz := {}
	if String(q.chi) == "omote":
		opz["volto"] = {"modello": "base_donna" if String(chi_gioca.get("sx", "m")) == "f" else "base_uomo", "asp": chi_gioca.asp if chi_gioca.get("asp") is Dictionary else {}}
	var e: Esattori = Tegata.fai(chi_gioca) if String(q.chi) == "tegata" else Esattori.crea(String(q.chi), opz)
	e.name = "Colosso"
	e.position = q.dove
	e.scale = Vector3.ONE * float(q.misura)
	e.comparsa = 1.0
	e.lumi = float(q.lumi)
	p.add_child(e)
	p.altezza = float(q.nome)
	p.set_meta("esattore", e)


static func _lume(p: Node3D, y: float, c: Color, forza: float, raggio: float) -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(0, y, 0)
	l.light_color = c
	l.light_energy = forza
	l.omni_range = raggio
	l.light_specular = 0.0
	p.add_child(l)


static func fiamma(p: Node3D, y: float, alta: float, tinta: Color, quante := 1, largo := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = quante
	for i in range(quante):
		var a := TAU * i / quante
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * alta * (1.0 if quante == 1 else 0.75 + 0.4 * fposmod(i * 0.618, 1.0))), Vector3(sin(a) * largo, y, cos(a) * largo)))
		mm.set_instance_color(i, tinta)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Antico.fiamma()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi


## Il doppio: chi gioca, com'è vestito, ma scuro e coi fili rossi che lo tengono su.
static func _doppio(info: Dictionary) -> Personaggio:
	var i: Dictionary = (info.get("cp", {}) as Dictionary).duplicate(true)
	if i.is_empty():
		i = {"cls": "lama", "sx": "m"}
	var p := Entita.figura_giocatore(i, false)
	var filo := SaleEsattori.materia_esa("esa_filo", {"colore": Color(0.95, 0.03, 0.02), "forza": 1.3})
	var ci := CylinderMesh.new()
	ci.top_radius = 0.016
	ci.bottom_radius = 0.016
	ci.height = 26.0
	ci.radial_segments = 5
	for q: Vector3 in [Vector3(0, 1.95, 0), Vector3(0.62, 1.05, 0.1), Vector3(-0.62, 1.05, 0.1), Vector3(0.24, 1.55, 0), Vector3(-0.24, 1.55, 0)]:
		var mi := MeshInstance3D.new()
		mi.mesh = ci
		mi.material_override = filo
		mi.position = q + Vector3(0, 13.0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(mi)
	_lume(p, 1.6, Color(1.0, 0.20, 0.12), 2.6, 5.5)
	return p


## Il doppio di carta di Tegata: la figura, l'armatura e l'arma di chi insegue, con la bocca già strappata e l'inchiostro che cola. A capo scoperto, che si veda la faccia.
static func _copia(info: Dictionary) -> Personaggio:
	var i: Dictionary = (info.get("cp", {}) as Dictionary).duplicate(true)
	if i.is_empty():
		i = {"cls": "lama", "sx": "m"}
	i.erase("h")
	i.erase("wu")
	i.erase("bu")
	var p := Entita.figura_giocatore(i, false)
	for m in Tegata.di_carta(p, 0.030, func() -> ShaderMaterial: return SaleEsattori.materia_esa("esa_carta", {})):
		for v: Array in [["volto", 1.0], ["cucita", 1.0], ["bocca", 0.75], ["lacrime", 1.0], ["scritto", 0.9], ["preso", 0.34], ["chiaro", 0.16]]:
			m.set_shader_parameter(v[0], v[1])
	p._scie.clear()                       # la scia della lama no: è di carta anche quella (e chi la cerca non deve trovarla liberata)
	for n in p.find_children("*", "", true, false):
		if n is Equip.Scia or n is CPUParticles3D or n is GPUParticles3D or n is Light3D:
			n.queue_free()
	_lume(p, 1.7, Color(1.0, 0.24, 0.14), 1.5, 4.5)
	return p


## Uno specchio di bronzo ritto su un cavalletto laccato: dentro, la faccia di qualcuno che si agita.
static func _specchio(p: Personaggio) -> void:
	var m := Mattoni.new()
	m.posa(Vector3.ZERO)
	m.scatola(Vector3(0, 0.15, 0), Vector3(2.6, 0.3, 1.2), SaleAntiche.TRAVE)
	for s: float in [-1.0, 1.0]:
		m.scatola(Vector3(s * 1.25, 1.7, 0), Vector3(0.24, 3.2, 0.3), SaleAntiche.LACCA, "s")
		m.scatola(Vector3(s * 1.25, 3.4, 0), Vector3(0.44, 0.3, 0.5), SaleAntiche.ORO, "")
	m.scatola(Vector3(0, 3.55, 0), Vector3(3.3, 0.24, 0.4), SaleAntiche.LACCA, "")
	m.nodo(p, Antico.materia())
	var disco := CylinderMesh.new()
	disco.top_radius = 1.12
	disco.bottom_radius = 1.12
	disco.height = 0.16
	disco.radial_segments = 12
	var orlo := MeshInstance3D.new()
	orlo.mesh = disco
	orlo.material_override = SaleEsattori.materia_esa("esa_materia", {"tipo": 0, "colore": Color(0.34, 0.24, 0.10), "colore_b": Color(0.16, 0.12, 0.06), "oro": Color(0.6, 0.4, 0.14), "bordo_col": Color(1.0, 0.8, 0.5), "bordo": 0.6, "chiaro": 0.10})
	orlo.position = Vector3(0, 1.95, 0)
	orlo.rotation_degrees.x = 90
	p.add_child(orlo)
	for s: float in [-1.0, 1.0]:
		var f := SaleEsattori.tante(p, Esattori.forma("maschera_spettro"), SaleEsattori.maschere(), [Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI).scaled(Vector3.ONE * 1.35), Vector3(0, 1.95, 0.10 * s))], [Color(0.4, 4.0, 1.0, 0.0)])
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fiamma(p, 0.25, 0.9, Color(1.0, 0.25, 0.12, 1.0), 8, 1.7)
	_lume(p, 2.0, Color(1.0, 0.45, 0.30), 3.0, 8.0)
	p.altezza = 3.9


static func _tavoletta(p: Personaggio, pegno: bool) -> void:
	var tinta := Color(1.0, 0.72, 0.30) if pegno else Color(0.40, 1.0, 0.50)
	SaleEsattori.tante(p, Esattori.forma("tavoletta"), SaleEsattori.materia_esa("esa_tavolette", {"mosso": 0.0, "acceso": tinta, "forza": 2.6}), [Transform3D(Basis.from_scale(Vector3(3.4, 3.1, 3.4)), Vector3(0, 3.0, 0))], [Color(0.99, 0.2, 0.3, 0.0)])
	var m := Mattoni.new()
	m.posa(Vector3.ZERO)
	m.scatola(Vector3(0, 0.2, 0), Vector3(1.6, 0.4, 1.1), SaleAntiche.ZOCCOLO)
	m.nodo(p, Antico.materia(true))
	fiamma(p, 0.2, 0.75, Color(tinta, 1.0), 6, 1.1)
	_lume(p, 1.8, tinta, 2.8, 7.0)
	p.altezza = 3.5


## Le campane di Kotoba: grandi, con le bocche che pregano; piccole, con la parola di qualcuno chiusa dentro.
static func _campana(p: Personaggio, misura: float, bocca: bool) -> void:
	var b := MeshInstance3D.new()
	b.mesh = Esattori.forma("kotoba_campana")
	b.material_override = SaleEsattori.materia_esa("esa_materia", {"tipo": 3, "chiaro": 0.12, "colore": Color(0.230, 0.150, 0.075), "colore_b": Color(0.080, 0.130, 0.098), "oro": Color(0.60, 0.40, 0.15), "acceso": Color(1.0, 0.56, 0.20), "forza": 1.6 if bocca else 0.8, "bordo_col": Color(1.0, 0.75, 0.5), "bordo": 0.6, "grana": 2.4, "misura": misura})
	b.scale = Vector3.ONE * misura
	b.position = Vector3(0, 0.55, 0)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.lod_bias = 0.6
	p.add_child(b)
	var alta := b.mesh.get_aabb().end.y * misura + 0.55
	fiamma(p, 0.0, 1.3 if bocca else 0.8, Color(1, 0.7, 0.4, 0.0), 9 if bocca else 5, b.mesh.get_aabb().size.x * 0.5 * misura + 0.25)
	_lume(p, alta * 0.5, Color(1.0, 0.62, 0.30), 3.2 if bocca else 2.2, 9.0 if bocca else 6.0)
	p.altezza = alta + 0.4


## Un'anima che torna da lei: il sudario vuoto (lanterne.gd), alto quanto era la fiamma di prima. Non è un pezzo del colosso: fluttua, e quando cade si svuota come gli altri spiriti.
static func _anima() -> Personaggio:
	return Lanterne.crea("esa_anima", 1.2)


## Una firma che cammina: la mano d'inchiostro ritta sulle dita. A che passo vanno le dita lo dice chi la muove (`cammina`, incursione.gd).
static func _firma(p: Personaggio) -> void:
	var m := SaleEsattori.materia_esa("esa_mani", {"tipo": 2, "a_tanti": false, "forza": 0.7, "quadro": 0.035})
	var mi := MeshInstance3D.new()
	mi.name = "Mano"
	mi.mesh = SaleEsattori.forma_tegata("mano_ragno")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.basis = Basis(Vector3(-1.05, 0, 0), Vector3(0, -1.05, 0), Vector3(0, 0, 1.05))          # il palmo in giù, le dita avanti
	mi.position = Vector3(0, 0.62, -0.1)
	p.add_child(mi)
	p.set_meta("zampe", m)
	_lume(p, 0.6, Color(1.0, 0.24, 0.12), 1.3, 3.2)
	p.altezza = 1.7


## Il pugno di carta che tiene chi è caduto: fra le dita passa la sua luce.
static func _pugno(p: Personaggio) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = SaleEsattori.forma_tegata("pugno")
	mi.material_override = SaleEsattori.materia_esa("esa_mani", {"tipo": 3, "a_tanti": false, "quadro": 0.05})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.basis = Basis(Vector3(2.0, 0, 0), Vector3(0, 0, 2.0), Vector3(0, 2.0, 0))          # ritto: il polso nel foglio
	mi.position = Vector3(0, 2.0, 0)
	p.add_child(mi)
	fiamma(p, 0.05, 0.7, Color(1.0, 0.72, 0.36, 1.0), 7, 1.25)
	_lume(p, 2.3, Color(1.0, 0.80, 0.50), 3.4, 7.5)
	p.altezza = 4.2

class_name CampanaBorgo
extends Node3D
## La campana del villaggio (note/finale.md): chi ha dato la sua risposta a Tegata la può suonare, una volta al giorno. La regola la tiene il server (server/finale.js, `onCampana`); qui c'è la corda,
## l'invito a tirarla, i rintocchi che sentono tutti e le lanterne di carta che a ogni colpo se ne vanno in cielo.
##   gioco.campana.vicina()   il villaggio di cui si ha la corda a portata di mano, o ""
##   gioco.campana.tira()     la tira, se c'è (tasto {interagisci})

const DOVE := Vector2(24, 26)            # nel villaggio (VILLAGE_LAYOUT.elementi, tipo «campana»)
const COLPI := 5
const OGNI := 2.9                        # secondi fra un rintocco e l'altro
const PER_COLPO := 9                     # a ogni colpo: quante lanterne partono attorno alla campana …
const DAL_BORGO := 15                    # … e quante dal resto del villaggio: chi suona guarda la corda, non la piazza, e da qualunque parte si volti deve vederne salire
const LARGO := 41.0                      # fin dove, dal centro del villaggio (le mura)
const NOME := "La campana"

var gioco
var _corde := {}                         # villaggio → il perno della corda
var _suona := {}                         # {kid, da, colpi, dove}: sta suonando
var _t := 0.0
var _lanterne: Array = []                # [nodo, materiale, da]
var _conto := 0.0


func aggancia() -> void:
	Rete.su("campana", _su_campana)


func _posto(kid: String) -> Vector3:
	var p := Dati.nel_villaggio(kid, DOVE.x, DOVE.y)
	return Vector3(p.x, Dati.altezza(p.x, p.y), p.y)


func vicina(quanto := -1.0) -> String:
	if gioco.me == null or gioco._dentro:
		return ""
	var r := quanto if quanto > 0.0 else float(Dati.gioco.CAMPANA.raggio) - 0.3
	for kid in Dati.KINGDOMS:
		var p := Dati.nel_villaggio(kid, DOVE.x, DOVE.y)
		if Vector2(gioco.me.x, gioco.me.z).distance_to(p) < r:
			return kid
	return ""


func tira() -> bool:
	if vicina() == "":
		return false
	Rete.manda({"t": "campana"})
	return true


# ------------------------------------------------------------------ la corda
## Una corda di paglia grossa come un polso, con la nappa rossa: pende dalla bocca della campana, all'altezza della mano. Nasce quando ci si avvicina al villaggio.
func _corda(kid: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = _posto(kid) + Vector3(0, 2.55, 0)
	var paglia := SaleEsattori.materia_esa("esa_materia", {"tipo": 7, "chiaro": 0.06, "quadro": 0.03, "colore": Color(0.420, 0.315, 0.165), "colore_b": Color(0.190, 0.135, 0.070), "oro": Color(0.32, 0.018, 0.014),
			"bordo_col": Color(1.0, 0.7, 0.4), "bordo": 0.2, "misura": 0.10, "grana": 6.0})
	var rosso := SaleEsattori.materia_esa("esa_materia", {"tipo": 0, "chiaro": 0.05, "quadro": 0.03, "colore": Color(0.42, 0.030, 0.022), "colore_b": Color(0.16, 0.012, 0.010), "oro": Color(0.46, 0.30, 0.11), "bordo": 0.2, "grana": 8.0})
	var punti := []
	for i in range(9):
		punti.append(Vector3(0.012 * sin(i * 1.9), -i * 0.165, 0.012 * cos(i * 1.4)))
	_pezzo(n, Esattori._tubo(punti, 0.034, 7), paglia)
	for y: float in [-0.42, -0.86, -1.30]:                          # i nodi dove si mette la mano
		_pezzo(n, Esattori._tubo([Vector3(0, y + 0.045, 0), Vector3(0, y, 0), Vector3(0, y - 0.045, 0)], 0.058, 8), paglia)
	var nappa := []
	for i in range(5):
		nappa.append(Vector3(0, -1.30 - i * 0.075, 0))
	_pezzo(n, Esattori._tubo(nappa, 0.062, 9), rosso)
	return n


func _pezzo(dove: Node3D, m: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.visibility_range_end = 46.0
	dove.add_child(mi)


# ------------------------------------------------------------------ messaggi
func _su_campana(m: Dictionary) -> void:
	var kid := String(m.kid)
	if String(m.k) == "muta":
		Suoni.qui("lotta/su_legno_1", _posto(kid) + Vector3(0, 2, 0), -4.0, 0.6, 2)
		_scuoti(kid, 0.25)
		gioco.hud.momenti.passo(String(m.m))
		gioco.hud.riga_chat(String(m.m), Color(0.86, 0.78, 0.62))
		return
	_suona = {"kid": kid, "da": _t, "colpi": 0, "dove": _posto(kid) + Vector3(0, 2.5, 0)}
	var borgo := String(Dati.KINGDOMS[kid].get("villageName", Dati.KINGDOMS[kid].name))
	gioco.hud.momenti.zona("Suonano le campane", ("%s · le stai suonando tu" % borgo) if int(m.io) == 1 else ("%s · risponde %s" % [borgo, String(m.n)]))
	_libera(kid)


func _scuoti(kid: String, quanto: float) -> void:
	if _corde.has(kid):
		(_corde[kid] as Node3D).set_meta("colpo", [_t, quanto])


## Un rintocco. Chi è vicino la sente addosso; chi è lontano la sente lontana, ma la sente: anche dall'altra parte del mondo.
func _rintocco() -> void:
	var dove: Vector3 = _suona.dove
	var d := dove.distance_to(gioco.me.position) if not gioco._dentro else 900.0
	Suoni.suona("campana", lerpf(2.0, -13.0, clampf(d / 420.0, 0.0, 1.0)), 0.94 if d < 120.0 else 0.90)
	if d < 45.0:
		Suoni.suona("esattore_rintocco", lerpf(-9.0, -20.0, d / 45.0), 1.35)
		gioco.fx.scuoti(0.42 * (1.0 - d / 60.0))
	_scuoti(String(_suona.kid), 1.0)


## Le lanterne: cinque gruppi, uno per colpo, e partono da terra. La forma è un sacchetto di carta, coi conti nello shader (esa_lanterne).
func _libera(kid: String) -> void:
	var dove := _posto(kid)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profilo := [[0.26, 0.0], [0.34, 0.30], [0.38, 0.62], [0.30, 0.90], [0.0, 1.0]]
	for i in range(profilo.size() - 1):
		for k in range(8):
			var a0 := TAU * k / 8.0
			var a1 := TAU * (k + 1) / 8.0
			var p: Array = profilo[i]
			var q: Array = profilo[i + 1]
			var v := [Vector3(sin(a0) * p[0], p[1], cos(a0) * p[0]), Vector3(sin(a1) * p[0], p[1], cos(a1) * p[0]), Vector3(sin(a1) * q[0], q[1], cos(a1) * q[0]), Vector3(sin(a0) * q[0], q[1], cos(a0) * q[0])]
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3(v[j].x, 0.12, v[j].z).normalized())
				st.add_vertex(v[j])
	var mat := SaleEsattori.materia_esa("esa_lanterne", {"ora": 0.0, "grande": 0.72})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = COLPI * (PER_COLPO + DAL_BORGO)
	var dado := RandomNumberGenerator.new()
	dado.seed = hash(kid) + int(_t)
	for i in range(mm.instance_count):
		var p := Vector2(dove.x, dove.z) + Vector2.from_angle(dado.randf() * TAU) * dado.randf_range(2.0, 7.0)
		if i % (PER_COLPO + DAL_BORGO) >= PER_COLPO:
			var q := Vector2.from_angle(dado.randf() * TAU) * LARGO * sqrt(dado.randf())
			p = Dati.nel_villaggio(kid, q.x, q.y)
		p = Dati.risolvi_urti(p.x, p.y, 0.9)                          # non da dentro i muri
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, Dati.altezza(p.x, p.y), p.y) - dove))
		mm.set_instance_custom_data(i, Color(dado.randf(), (OGNI * (i / (PER_COLPO + DAL_BORGO)) + dado.randf() * 1.6) / 100.0, dado.randf(), dado.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-110, -12, -110), Vector3(260, 210, 240))
	add_child(n)
	n.global_position = dove
	_lanterne.append([n, mat, _t])


# ------------------------------------------------------------------ a ogni fotogramma
func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	_t += dt
	_conto -= dt
	if _conto <= 0.0:                                                  # la corda c'è solo nel villaggio in cui si è
		_conto = 0.8
		var qui := vicina(60.0)
		for kid in Dati.KINGDOMS:
			if kid == qui and not _corde.has(kid):
				_corde[kid] = _corda(kid)
			elif kid != qui and _corde.has(kid):
				(_corde[kid] as Node3D).queue_free()
				_corde.erase(kid)
	for kid in _corde:                                                 # il vento, e lo strappo di chi la tira
		var n: Node3D = _corde[kid]
		var c: Array = n.get_meta("colpo", [-99.0, 0.0])
		var t: float = _t - float(c[0])
		var forte: float = float(c[1]) * exp(-t * 0.75)
		n.rotation = Vector3(0.03 * sin(_t * 0.9) + 0.42 * forte * sin(t * 3.1), 0.0, 0.025 * sin(_t * 0.7 + 1.0) + 0.16 * forte * sin(t * 2.6 + 0.6))
		n.position.y = _posto(kid).y + 2.55 - 0.30 * float(c[1]) * smoothstep(0.0, 0.10, t) * exp(-t * 3.0)
	if not _suona.is_empty():
		var fatti: int = _suona.colpi
		if fatti < COLPI and _t - float(_suona.da) >= fatti * OGNI:
			_suona.colpi = fatti + 1
			_rintocco()
		elif fatti >= COLPI:
			_suona = {}
	for i in range(_lanterne.size() - 1, -1, -1):
		var q: Array = _lanterne[i]
		(q[1] as ShaderMaterial).set_shader_parameter("ora", _t - float(q[2]))
		if _t - float(q[2]) > 64.0:
			(q[0] as Node3D).queue_free()
			_lanterne.remove_at(i)


## Il nome e il tasto, sopra la corda (targhette.gd).
func disegna(t: Control, cam: Camera3D) -> void:
	var kid := vicina(12.0)
	if kid == "" or not _suona.is_empty():
		return
	var p3 := _posto(kid) + Vector3(0, 2.0, 0)
	if cam.is_position_behind(p3):
		return
	var p := cam.unproject_position(p3)
	var qui := vicina() == kid
	Pezzi.scrivi(t, p, NOME, 18, Color(Raccolta.COLORE if qui else Color(0.72, 0.70, 0.66), 1.0 if qui else 0.7), 0, Stile.titoli())
	if qui:
		Pezzi.targa_tasto(t, p + Vector2(Pezzi.larga(NOME, 18, Stile.titoli()) * 0.5 + 9.0, -17.0), Tasti.nome("interagisci"), 14, true)

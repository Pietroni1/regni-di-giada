extends Node3D
## Una mappa lontana senza server: terreno, piante, luoghi, col sole, la luna, la nebbia e la passata finale del gioco (Cielo e Tenebra sono
## quelli veri: qui al posto del gioco c'è un segnaposto). Un minuto invece dei dieci di una partita.
##   tools/banco/scena.sh prova_mappa nome --mappa=selva|distesa|vestigia|lago|arena [--ore=13,22] [--tempo=sereno|nebbia|pioggia…]
##         --viste=nome:x:su:z:tx:tsu:tz,…   da dove si guarda e che cosa (coordinate della mappa, metri sopra il suolo); «nome@Merli+tamburo» toglie i pezzi
##                                           che si chiamano così (per capire, con --stat, che cosa pesa)
##                                           «nome:gioca:x:z:gradi[:alta:lontana:aperte]» è la visuale di chi gioca in quel punto (0,42 e 13 metri): le foglie e i tronchi davanti si aprono come nel gioco (`aperte`: 8,5 metri chi combatte, 4,5 chi cammina)
##         --mappa=regni                     il mondo aperto dei tre regni, coordinate del mondo: terreno, piante, scenografia e luoghi (`--villaggi=1` anche i villaggi;
##                                           `--villaggi=fenice` soltanto quello, col terreno e le piante: la metà del tempo). In fondo al registro i millisecondi di ogni passo
##         [--giro=x:z]                      invece delle viste: otto direzioni da quel punto, a 2,6 m da terra
##         [--aria=sangue|gelo|aurora…]      il cielo e l'aria di un'altra zona (Tenebra.TAVOLOZZE): «sangue» sono i tre Regni
##         [--antico=0|1|2]                  lo stile: 1 l'antico in cui si gioca (se non si dice niente), 0 com'era prima, 2 come nel 1997
## Esce una foto per vista e ora nella cartella del banco.
## In più: [--chi=lama:0:0:0,ombra:3:1:180]  personaggi fermi, per la misura (classe:x:z:gradi[:carnagione[:arma[:potenziamento dell'arma[:del copricapo[:dell'armatura]]]]])      [--stat=1] disegni, triangoli e memoria di ogni vista; con 2 anche che cosa pesa di più
##         [--scheda=9]                      quanto ci mette la scheda a disegnare ogni vista, su tanti fotogrammi (si confrontano prima e dopo, con la stessa misura della finestra)
##         [--cofani=x:z:gradi]              i tre cofani di Yun, a metà settimana (coi segni di --chi)
##         [--cose=spada_giada:0:2:3:7]      cose cadute a terra, con la loro lanterna (oggetto:x:z[:rarità[:potenziamento]]); i nomi dei nodi (cespo_brace, vena_ferro, quarzo_fonte…) mettono quelli, `calderone_acceso` la pentola, `falo:x:z[:taglia]` un fuoco col suo fumo
##         [--gente=tigre[:kin+vedova+bottone]]  la gente di quel villaggio dove la mette il server, e il mercato aperto coi forestieri che si dicono (con `villaggio.sh`: GENTE=1); `luoghi`: chi sta nei luoghi del mondo
##         [--bestie=madre_canne:0:30:180]   mostri e boss fermi (specie:x:z:gradi)      [--desta=0…1]     solo la Selva: quanto è vicina a destarsi la Madre (radura_canne.gd)
##         [--rassegna=lupi:lupo+lupo_alfa+orso_nero,re:re_miraggio]   figure in fila, un gruppo per foto (al posto delle viste), larghe quanto serve; [--posto=0:-137] dove, [--verso=25] girate di quanto
##         (in una rassegna `obelisco_trono*0.85` ha perso l'85% della vita, `obelisco_trono^` chiama i suoi, `lupo!` muore quando tocca a lui: con --attesa=30 si vede com'è un secondo dopo)
##         (in una rassegna `eroe@classe@livello_del_destriero@f` è chi gioca, in sella se il livello non è 0)
##         [--posa=dorme|sveglio|attacco:0.3|lancio:1.2|morte:0.5]   e chi è mosso da codice (lanterne, serpi, funghi…) in quale momento
##         [--armi=lame:spada.4.12+spada.3.0,falci:falce.4.9]   armi in piedi, in fila, coi loro effetti (tipo.grado[.potenziamento[.rarità]]; tipi: spada, pugnale, arco, bastone, falce): una foto per gruppo e una da vicino
##         [--campioni=statue:arciere]       la stessa forma (file:pezzo) una volta per ogni trama delle creature antiche, in fila su `--posto`
##         [--onda=1.2]                      solo l'arena: l'onda di luce di quando qualcuno cade, ferma dopo tanti secondi

## Il mondo dei regni coi soli passi che servono a guardare un luogo.
class Regni extends Mondo:
	var villaggi := ""                     # vuoto: nessuno; il nome di un regno: solo quello, senza scenografia né luoghi; altro: tutti
	func _passi() -> Array:
		if Dati.KINGDOMS.has(villaggi):
			return super().filter(func(p: Array) -> bool: return p[0] in ["terreno", "acqua", "vegetazione", "villaggio " + villaggi])
		return super().filter(func(p: Array) -> bool: return villaggi != "" or not String(p[0]).begins_with("villaggio"))


class Segnaposto extends Node:
	var cielo: Cielo
	var cam: Camera3D
	var me: Entita
	var mondo: Node3D
	var ents := {}
	var _zona_amb := ""
	var regni := false
	func nome_zona() -> String:                # nel mondo aperto il cielo segue il luogo, come nel gioco (Tenebra._zona_aperta)
		return MappaGrande.zona_mondo(me.x, me.z) if regni and me != null else ""

var _arg := {}
var _finto := Segnaposto.new()
var _file := {}                        # le file della rassegna: nome → [figure]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	Cielo.subito = true
	Impostazioni.qualita = int(_arg.get("qualita", "2"))
	Antico.modo = int(_arg.get("antico", "1"))          # lo stile in cui si gioca (antico.gd): 0 com'era prima, 1 antico, 2 come nel 1997
	Antico.traduci_tutti(Antico.acceso())
	accendi(self)
	_giro.call_deferred()


## Ambiente e sole: gli stessi della scena del gioco (li prende da lì; serve anche a prova_fx).
static func accendi(dove: Node) -> void:
	var st := (load("res://scene/principale.tscn") as PackedScene).get_state()
	for i in range(st.get_node_count()):
		var n: Node = null
		match String(st.get_node_name(i)):
			"Ambiente":
				n = WorldEnvironment.new()
			"Sole":
				n = DirectionalLight3D.new()
		if n == null:
			continue
		for p in range(st.get_node_property_count(i)):
			n.set(st.get_node_property_name(i, p), st.get_node_property_value(i, p))
		n.name = st.get_node_name(i)
		dove.add_child(n)


func _giro() -> void:
	var id := String(_arg.get("mappa", "selva"))
	var regni := id == "regni"
	var d: Dictionary = {"cx": 0.0, "cz": 0.0} if regni else Mappe.definizioni()[id]
	RaduraCanne.finta = float(_arg.get("desta", "-1"))
	add_child(_finto)
	_finto.cam = Camera3D.new()
	_finto.cam.fov = float(_arg.get("fov", "60"))
	_finto.cam.far = 620.0
	add_child(_finto.cam)
	_finto.cam.current = true
	_finto.me = Entita.new()
	add_child(_finto.me)
	_finto.me.set_process(false)               # sennò scivola verso (0, 0), e l'aria diventa quella dell'altopiano
	_finto.mondo = Node3D.new()
	add_child(_finto.mondo)
	_finto.cielo = Cielo.new()
	_finto.cielo.gioco = _finto
	add_child(_finto.cielo)
	var ten := Tenebra.new()
	ten.gioco = _finto
	add_child(ten)
	if regni:
		var m := Regni.new()
		m.villaggi = String(_arg.get("villaggi", ""))
		add_child(m)
		await m.costruisci()
		print("TEMPI ", m.tempi)
		for q in m.find_children("Acqua", "MeshInstance3D", true, false):          # l'acqua riceve l'aria del momento come nel gioco, dove il mondo è quello vero
			ten._acque.append((q as MeshInstance3D).material_override)
			ten._acqua_base = Color(0.10, 0.33, 0.42)
	else:
		add_child(TerraLontana.crea(id))
		_finto._zona_amb = id
	var we: WorldEnvironment = $Ambiente
	ten.zona("" if regni else id, false, "", we, we.environment)
	if _arg.has("aria"):
		ten._meta = String(_arg.aria)
		ten._conta = INF                       # e resta quella
	else:
		_finto.regni = regni
	_finto.mondo.visible = regni               # nei regni ci stanno i banchi di nebbia bassa della notte
	var viste: Array = []
	if _arg.has("giro"):
		var c := String(_arg.giro).split_floats(":")
		for k in range(8):
			var a := k * TAU / 8.0
			viste.append(["%03d" % (k * 45), c[0], 2.6, c[1], c[0] + sin(a) * 40.0, 5.5, c[1] + cos(a) * 40.0])
	else:
		for v in String(_arg.get("viste", "arrivo:0:2.6:-128:0:8:-60")).split(","):
			var p := v.split(":")
			if p[1] == "gioca":                     # la visuale di chi gioca
				viste.append([p[0], float(p[2]), 1.7, float(p[3]), 0.0, 0.0, 0.0, deg_to_rad(float(p[4]) if p.size() > 4 else 0.0), float(p[5]) if p.size() > 5 else 0.42, float(p[6]) if p.size() > 6 else 13.0, float(p[7]) if p.size() > 7 else 8.5])
				continue
			viste.append([p[0], float(p[1]), float(p[2]), float(p[3]), float(p[4]), float(p[5]), float(p[6])])
	var centro := Vector2(float(d.cx), float(d.cz))
	for v in String(_arg.get("chi", "")).split(",", false):
		_personaggio(v.split(":"), centro)
	if _arg.has("rassegna"):
		viste = _rassegna(centro, regni)
	if _arg.has("armi"):
		viste = _armeria(centro, regni)
	if _arg.has("campioni"):
		_campioni(centro, regni)
	for v in String(_arg.get("bestie", "")).split(",", false):
		var p := v.split(":")
		add_child(Entita.da_info({"id": 900 + get_child_count(), "k": "m", "ty": p[0], "n": p[0], "x": centro.x + float(p[1]), "z": centro.y + float(p[2]), "r": deg_to_rad(float(p[3]) if p.size() > 3 else 0.0),
				"hp": 100.0, "mhp": 100.0, "lvl": 1}))
	if _arg.has("gente"):
		_gente(String(_arg.gente).get_slice(":", 0), String(_arg.gente).get_slice(":", 1).split("+") if String(_arg.gente).contains(":") else PackedStringArray(["kin", "vedova", "bottone"]))
	if _arg.has("cofani"):
		var q := String(_arg.cofani).split(":")
		var c := Cofani.new()
		add_child(c)
		c.position = Vector3(centro.x + float(q[0]), 0, centro.y + float(q[1]))
		c.position.y = Dati.altezza_terreno(c.position.x, c.position.z) if regni else Mappe.altezza(c.position.x, c.position.z)
		c.rotation.y = deg_to_rad(float(q[2]) if q.size() > 2 else 0.0)
		c.scale = Vector3.ONE * Cofani.GRANDI
		c.stato({"k": [15, 8, 4, 2, 0]})
	for v in String(_arg.get("cose", "")).split(",", false):
		_cosa(v.split(":"), centro)
	if _arg.has("onda"):
		ArenaLoto.colpo(float(_arg.onda))
	var tempo := String(_arg.get("tempo", "sereno"))
	for ora in String(_arg.get("ore", "13,22")).split(","):
		_finto.cielo._su_cielo({"h": float(ora), "g": 0.0, "m": {id: tempo, "piana": tempo, "borgo": tempo, "altopiano": tempo}})
		for v in viste:
			for g: String in _file:
				for e: Node3D in _file[g]:
					e.visible = g == String(v[0]).trim_suffix("_v")
					if e.visible and e.has_meta("fa") and e.corpo != null and e.corpo.has_method(String(e.get_meta("fa"))):
						e.corpo.call(String(e.get_meta("fa")))
			var via: Array = []
			for q in (String(v[0]).get_slice("@", 1).split("+", false) if String(v[0]).contains("@") else PackedStringArray()):
				via.append_array(find_children(q + "*", "GeometryInstance3D", true, false))
			for q in via:
				q.visible = false
			_finto.me.x = centro.x + v[1]
			_finto.me.z = centro.y + v[3]
			var suolo := Dati.altezza_terreno(_finto.me.x, _finto.me.z) if regni else Mappe.altezza(_finto.me.x, _finto.me.z)
			_finto.me.global_position = Vector3(_finto.me.x, suolo, _finto.me.z)
			_finto.cam.global_position = Vector3(_finto.me.x, suolo + v[2], _finto.me.z)
			if v.size() > 7:                       # come Gioco._visuale: indietro e in alto da chi gioca, e quello che lo copre si apre (traspare.gdshaderinc)
				var petto := _finto.cam.global_position
				_finto.cam.global_position += Vector3(sin(v[7]) * cos(v[8]), sin(v[8]), cos(v[7]) * cos(v[8])) * float(v[9])
				_finto.cam.look_at(petto)
				RenderingServer.global_shader_parameter_set("chi_gioca", Vector4(petto.x, petto.y - 0.6, petto.z, 2.3))
				RenderingServer.global_shader_parameter_set("da_dove", _finto.cam.global_position)
				RenderingServer.global_shader_parameter_set("lotta", Vector4(0.0, -1000.0, 0.0, v[10]))
			else:
				_finto.cam.look_at(Vector3(centro.x + v[4], suolo + v[5], centro.y + v[6]))
				RenderingServer.global_shader_parameter_set("chi_gioca", Vector4.ZERO)
			for i in range(int(_arg.get("attesa", "14"))):           # la nebbia volumetrica si assesta in una dozzina di fotogrammi
				await RenderingServer.frame_post_draw
			var f := "%s/%s_%s.png" % [String(_arg.get("cartella", ".")), v[0], ora]
			get_viewport().get_texture().get_image().save_png(f)
			print("foto: ", f)
			if _arg.has("stat"):
				print("STAT %s_%s: %d disegni, %d triangoli, %d MB di video, %d luci" % [v[0], ora, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
						int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), get_tree().get_nodes_in_group("luci_notte").size()])
				if String(_arg.stat) == "2":
					_pesi()
			if _arg.has("scheda"):
				await _scheda("%s_%s" % [v[0], ora], int(_arg.scheda))
			for q in via:
				q.visible = true
	get_tree().quit()


## Quanto ci mette la scheda a disegnare quello che si vede: il fotogramma di mezzo fra `quanti`. Nel container la scheda è il processore: i millisecondi non dicono niente, i rapporti fra prima e dopo sì.
func _scheda(nome: String, quanti: int) -> void:
	var vista := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vista, true)
	var tempi := PackedFloat32Array()
	for i in range(quanti + 3):          # i primi tre arrivano da prima che si cominciasse a misurare
		await RenderingServer.frame_post_draw
		if i >= 3:
			tempi.append(RenderingServer.viewport_get_measured_render_time_gpu(vista))
	RenderingServer.viewport_set_measure_render_time(vista, false)
	tempi.sort()
	print("SCHEDA %s: %.0f ms (da %.0f a %.0f)" % [nome, tempi[quanti / 2], tempi[0], tempi[quanti - 1]])


## Che cosa pesa in quello che si vede adesso: triangoli a dettaglio pieno e senza le ombre (il totale vero, coi livelli di dettaglio e le ombre, è quello di STAT), messi insieme per forma.
func _pesi() -> void:
	var occhio := _finto.cam.global_position
	var piani := _finto.cam.get_frustum()
	var conto := {}
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var quante := 1
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm := (n as MultiMeshInstance3D).multimesh
			m = mm.mesh
			quante = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		elif n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		if m == null or not n.is_visible_in_tree():
			continue
		var scatola := n.global_transform * n.get_aabb()
		if n.visibility_range_end > 0.0 and scatola.get_center().distance_to(occhio) > n.visibility_range_end:
			continue
		if piani.any(func(piano: Plane) -> bool: return piano.distance_to(scatola.get_support(-piano.normal)) > 0.0):          # tutta fuori da un piano dell'inquadratura
			continue
		var facce := 0
		for i in range(m.get_surface_count()):
			var pezzi := m.surface_get_arrays(i)
			facce += (pezzi[Mesh.ARRAY_VERTEX].size() if pezzi[Mesh.ARRAY_INDEX] == null else pezzi[Mesh.ARRAY_INDEX].size()) / 3
		var nome := m.resource_name if m.resource_name != "" else "%s di %s" % [n.name.rstrip("0123456789").replace("@", ""), n.get_parent().name.rstrip("0123456789").replace("@", "")]
		var c: Array = conto.get_or_add(nome, [0, 0, 0])
		c[0] += facce * quante
		c[1] += 1
		c[2] += quante
	var nomi := conto.keys()
	nomi.sort_custom(func(x: String, y: String) -> bool: return conto[x][0] > conto[y][0])
	for nome: String in nomi.slice(0, 14):
		print("PESA %8d  %4d nodi %5d pezzi  %s" % [conto[nome][0], conto[nome][1], conto[nome][2], nome])


## La gente di un villaggio, dove la mette il server (initNpcs in server/world.js e creaBanchi in server/mercato.js).
func _gente(kid: String, foresti: PackedStringArray) -> void:
	if kid == "luoghi":                            # la speziale del Borgo dell'Aurora, la vivandiera e il veterano del bivacco
		for l: Dictionary in Dati.gioco.LUOGHI:
			for n: Dictionary in l.get("png", []):
				var q := Vector2(float(n.x), float(n.z)).rotated(-float(l.rot)) + Vector2(float(l.x), float(l.z))
				var i := {"id": 700 + get_child_count(), "k": "n", "role": n.role, "kd": "", "n": n.nome, "x": q.x, "z": q.y, "r": float(l.rot) + float(n.face)}
				_finto.ents[i.id] = Entita.da_info(i)
				add_child(_finto.ents[i.id])
		return
	var a := float(Dati.gioco.villaggi[kid].a)
	var piano: Dictionary = Dati.gioco.VILLAGE_LAYOUT
	var tutti: Array = []                          # [ruolo, x, z, verso, altro]
	for n: Dictionary in piano.npcs:
		tutti.append([String(n.role), float(n.x), float(n.z), float(n.get("face", 0)), {}])
	for i in range((piano.banchi as Array).size()):
		var b: Dictionary = piano.banchi[i]
		var merce: Array = []
		var ban := {"n": "Kaede", "s": [[7, 0, 2, 1], [3, 1, 5, 1], [11, 2, 7, 4]][i % 3]}
		if i < foresti.size():
			ban.merge({"f": foresti[i], "n": Dati.gioco.FORESTIERI[foresti[i]].nome}, true)
			for v: Array in Dati.gioco.FORESTIERI[foresti[i]].vende:
				merce.append({"id": v[0]})
			tutti.append(["forestiero", float(b.x) - sin(float(b.face)) * 1.25, float(b.z) - cos(float(b.face)) * 1.25, float(b.face), {"fo": foresti[i], "n": Dati.gioco.FORESTIERI[foresti[i]].nome}])
		else:
			merce = [{"id": "spada_gru", "up": 7, "r": 3}, {"id": "armatura_nubi", "up": 4, "r": 2}, {"id": "gemma_giada_1"}, {"id": "minerale_ferro"}, {"id": "ginseng_g"}]
		ban.g = merce
		tutti.append(["banco", float(b.x), float(b.z), float(b.face), {"ban": null if i == 5 else ban}])
	for v: Array in tutti:
		var q := Dati.nel_villaggio(kid, v[1], v[2])
		var info := {"id": 700 + get_child_count(), "k": "n", "role": v[0], "kd": kid, "n": String(Dati.gioco.NPC_ROLES.get(v[0], {}).get("name", "")), "x": q.x, "z": q.y, "r": a + float(v[3])}
		info.merge(v[4], true)
		var e := Entita.da_info(info)
		add_child(e)
		_finto.ents[info.id] = e


## Figure in fila nello stesso posto, un gruppo per volta: nome:specie+specie+…,nome:… Rende le viste, una per gruppo, da una distanza che le tiene tutte.
func _rassegna(centro: Vector2, regni: bool) -> Array:
	var posto := String(_arg.get("posto", "0:-137" if regni else "0:30")).split_floats(":")
	var verso := deg_to_rad(float(_arg.get("verso", "25")))
	var viste: Array = []
	for g in String(_arg.rassegna).split(",", false):
		var nome := g.get_slice(":", 0)
		var fila: Array = []
		var largo := 0.0
		var alto := 0.0
		for voce in g.get_slice(":", 1).split("+", false):
			var t := voce.get_slice("*", 0).trim_suffix("^").trim_suffix("!")
			var info := {"id": 900 + get_child_count(), "k": "m", "ty": t, "n": t, "x": 0.0, "z": 0.0, "r": 0.0, "hp": 100.0, "mhp": 100.0, "lvl": 1}
			if t.begins_with("eroe@"):                    # chi gioca, a piedi o in sella
				var s := t.split("@")
				info.merge({"k": "p", "cls": s[1], "kd": "fenice", "sx": "m" if s.size() < 4 else s[3], "lvl": 60, "b": "armatura_nubi",
						"w": {"lama": "spada_gru", "ombra": "pugnali_eclissi", "mietitore": "falce_eclissi", "negromante": "bastone_nubi"}.get(s[1], "spada_gru")}, true)
				if s.size() > 2 and int(s[2]) > 0:
					info.merge({"mt": 3, "ml": int(s[2])}, true)
			var e := Entita.da_info(info)
			add_child(e)
			var scatola := AABB(Vector3.ZERO, Vector3.ONE)
			for mi: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null and mi.is_visible_in_tree():
					scatola = scatola.merge(e.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb())
			var misura := clampf(maxf(scatola.size.x, scatola.size.z * 0.7) * 0.8, 1.2, 9.0)
			fila.append([e, misura, voce])
			largo += misura + 0.3
			alto = maxf(alto, clampf(scatola.end.y, 1.0, 9.0))
		var x := centro.x + posto[0] - largo * 0.5
		var z := centro.y + posto[1]
		var chi: Array = []
		for f: Array in fila:
			x += (float(f[1]) + 0.3) * 0.5
			var e: Entita = f[0]
			e.x = x
			e.z = z
			e.set_process(false)
			e.global_position = Vector3(x, Dati.altezza_terreno(x, z) if regni else Mappe.altezza(x, z), z)
			e.rotation.y = verso
			x += (float(f[1]) + 0.3) * 0.5
			_in_posa(e.corpo)
			var voce: String = f[2]
			if voce.contains("*") and e.corpo != null and e.corpo.has_method("stato"):
				e.corpo.call("stato", 1.0 - float(voce.get_slice("*", 1).trim_suffix("^").trim_suffix("!")))
			if voce.ends_with("^") or voce.ends_with("!"):
				e.set_meta("fa", "ondata" if voce.ends_with("^") else "muori")
			chi.append(e)
		_file[nome] = chi
		var stretto := tan(deg_to_rad(_finto.cam.fov) * 0.5)
		var d := maxf(largo * 0.5 / (stretto * get_viewport().get_visible_rect().size.aspect()), alto * 0.62 / stretto) + 0.8
		viste.append([nome, posto[0], 1.0 + alto * 0.3 + d * 0.06, posto[1] + d, posto[0], alto * 0.46, posto[1]])
	return viste


## Le armi da sole, piantate in fila a mezz'aria, nella luce del posto: per ogni gruppo una vista intera e una stretta su quella di mezzo.
func _armeria(centro: Vector2, regni: bool) -> Array:
	const Forme := preload("res://script/forme_armi.gd")
	const TIPO := {"spada": "sword", "pugnale": "daggers", "arco": "bow", "bastone": "staff", "falce": "scythe"}
	var posto := String(_arg.get("posto", "0:-137" if regni else "0:30")).split_floats(":")
	var viste: Array = []
	for g in String(_arg.armi).split(",", false):
		var nome := g.get_slice(":", 0)
		var quali := g.get_slice(":", 1).split("+", false)
		var fila: Array = []
		var x := centro.x + posto[0]
		var z := centro.y + posto[1]
		var suolo := Dati.altezza_terreno(x, z) if regni else Mappe.altezza(x, z)
		var passo := 1.7 if g.contains("falce") else (0.42 if g.contains("pugnale") else 0.62)
		var alta := 1.0
		for i in range(quali.size()):
			var q := quali[i].split(".")
			var grado := int(q[1]) if q.size() > 1 else 1
			var a := Node3D.new()
			add_child(a)
			match q[0]:
				"spada": Forme.spada(a, grado)
				"pugnale": Forme.pugnale(a, grado)
				"arco": Forme.arco(a, grado)
				"bastone": Forme.bastone(a, grado, 1.14)
				"falce": Forme.falce(a, grado, 1.14)
			var scatola := AABB()
			for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null:
					scatola = scatola.merge(a.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb())
			if q.size() > 2 and int(q[2]) > 0:
				Equip.effetti_arma(a, int(q[2]), int(q[3]) if q.size() > 3 else 2, false, TIPO.get(q[0], "sword"))
			alta = maxf(alta, scatola.size.y)
			a.position = Vector3(x + (i - (quali.size() - 1) * 0.5) * passo, suolo + 0.25 - scatola.position.y, z)
			a.rotation.y = PI * 0.5 if q[0] == "arco" else 0.0
			fila.append(a)
		_file[nome] = fila
		var stretto := tan(deg_to_rad(_finto.cam.fov) * 0.5)
		var d := maxf(quali.size() * passo * 0.5 / (stretto * get_viewport().get_visible_rect().size.aspect()), (alta * 0.5 + 0.2) / stretto)
		viste.append([nome, posto[0], 0.35 + alta * 0.5, posto[1] + d, posto[0], 0.25 + alta * 0.5, posto[1]])
		viste.append([nome + "_v", posto[0], 0.35 + alta * 0.5, posto[1] + d * 0.42, posto[0], 0.30 + alta * 0.56, posto[1]])
	return viste


## Chi si muove da codice sta fermo com'è nato: qui gli si fa passare un po' di tempo, da sveglio (`--posa=sveglio`) o dentro un gesto (`--posa=attacco:0.3`, `attacco_2:0.4`, `lancio:1.2`, `morte:0.5`).
func _in_posa(corpo: Personaggio) -> void:
	if not corpo is Mostri.Fluttuante:
		return
	var f := corpo as Mostri.Fluttuante
	var posa := String(_arg.get("posa", "dorme")).split(":")
	for i in range(40):
		f.muovi(0.0 if posa[0] == "dorme" else 1.5, 0.033)
	match posa[0]:
		"attacco", "attacco_2":
			f._att_i = f.attacchi.find(posa[0])
			f.attacca()
		"lancio":
			f.lancia()
		"morte":
			f.muori()
	if posa.size() > 1:
		for i in range(int(float(posa[1]) / 0.02)):
			f.muovi(0.0, 0.02)


## La stessa forma nelle undici trame di creatura_antica, da sinistra a destra.
func _campioni(centro: Vector2, regni: bool) -> void:
	var p := String(_arg.campioni).split(":")
	var posto := String(_arg.get("posto", "0:-137" if regni else "0:30")).split_floats(":")
	var colori := ["8a5a48", "7a3028", "86796a", "6a4a30", "5c7048", "c8b48c", "6a5440", "7a2018", "cbb088", "b0641c", "a08a70"]
	var forma := CreatureAntiche.pezzo(p[0], p[1])
	var misura := 1.9 / maxf(0.1, forma.get_aabb().size.y)
	for i in range(colori.size()):
		var m := CreatureAntiche.materia("campione:%d" % i, {"prima": [Color(String(colori[i])), 0.0, 0.3, 0.0, i], "macchie": 0.5, "fitto": 36.0 * misura, "seconda": [Color("c8b48c"), 0.0, 0.0, 0.0, 5], "terza": [Color("ff7018"), 0.0, 0.0, 1.0, 9]})
		var x := centro.x + posto[0] + (i - 5) * 1.5
		var z := centro.y + posto[1]
		var mi := CreatureAntiche.metti(p[0], p[1], m, self, Vector3(x, (Dati.altezza_terreno(x, z) if regni else Mappe.altezza(x, z)) - forma.get_aabb().position.y * misura, z))
		mi.scale = Vector3.ONE * misura


## Una cosa a terra: bottino con la lanterna, un nodo da raccogliere (nella misura del gioco) o il calderone.
func _cosa(p: PackedStringArray, centro: Vector2) -> void:
	var x := centro.x + float(p[1])
	var z := centro.y + float(p[2])
	var n: Node3D
	if p[0] == "calderone_acceso":
		n = Raccolta.pentola()
	elif p[0] == "falo":
		n = Fuoco.falo(float(p[3]) if p.size() > 3 else 1.0)
	elif Raccolta.FORME.any(func(f: Array) -> bool: return p[0] in f):
		var mi := MeshInstance3D.new()
		mi.mesh = OggettoTerra.forma(p[0])
		mi.material_override = OggettoTerra._materia(p[0], p[0], [])
		mi.scale = Vector3.ONE * Raccolta.MISURA
		n = mi
	else:
		add_child(Entita.da_info({"id": 900 + get_child_count(), "k": "d", "it": p[0], "x": x, "z": z, "r": int(p[3]) if p.size() > 3 else 0, "up": int(p[4]) if p.size() > 4 else 0, "n": 1}))
		return
	add_child(n)
	n.global_position = Vector3(x, Dati.altezza(x, z), z)


func _personaggio(p: PackedStringArray, centro: Vector2) -> void:
	var armi := {"lama": "spada_gru", "ombra": "pugnali_eclissi", "mietitore": "falce_eclissi", "negromante": "bastone_nubi"}
	var classe := p[0]
	var e := Entita.da_info({"id": 900 + get_child_count(), "k": "p", "n": "", "x": centro.x + float(p[1]), "z": centro.y + float(p[2]), "r": deg_to_rad(float(p[3]) if p.size() > 3 else 0.0),
			"cls": classe, "sx": "f" if classe in ["ombra", "negromante"] else "m", "kd": "fenice", "lvl": 40, "hp": 100, "mhp": 100, "w": p[5] if p.size() > 5 else armi.get(classe, "spada_gru"), "wu": int(p[6]) if p.size() > 6 else 0, "wr": 2, "h": "elmo_60" if p.size() > 7 else "", "hu": int(p[7]) if p.size() > 7 else 0, "hr": 2, "bu": int(p[8]) if p.size() > 8 else 0, "br": 2, "b": "armatura_nubi", "asp": {"pel": int(p[4]), "cap": "coda", "tin": 0} if p.size() > 4 else null})
	add_child(e)

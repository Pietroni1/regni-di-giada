extends Node
## I pezzi per le icone delle tecniche: le armi, le mani e i draghi di luce, chi combatte nell'istante del colpo, i destrieri. Ognuno su fondo trasparente, con le
## luci attaccate alla visuale (dall'alto a sinistra, e due fili di colore da dietro che staccano la sagoma). Le icone vere, coi fuochi, i fulmini e il fumo dipinti
## attorno, le compone `tools/godot/icone_tecniche.py`. Le forme di luce (mani, ali, draghi, magli) si ritraggono in creta bianca: il colore glielo dà la pittura. Quello che è
## solo luce sommata (`nero`) si ritrae sul nero, perché sul trasparente non lascia traccia.
##   tools/banco/scena.sh foto_tecniche pezzi [--solo=id,id] [--lato=640]
## Esce un `<id>.png` per pezzo nella cartella.

const Forme := preload("res://script/forme_armi.gd")
const INSIEME := 4                       # quante finestre lavorano insieme
const REGNO := {"lama": "fenice", "ombra": "fenice", "mietitore": "tigre", "negromante": "drago"}          # il colore delle stoffe
const VESTE := {"lama": "spada_gru", "ombra": "pugnali_eclissi", "mietitore": "falce_eclissi", "negromante": "bastone_nubi"}

## `fa`: che cos'è. `yaw` e `su`: da che parte si guarda, in gradi (0 = di fronte; -45 = guarda verso destra), `rolla` inclina la visuale. `mira`: un osso o un punto.
## `largo`: quanti metri ci stanno nel quadro; con `fov` la visuale è vera, da `dist` metri. `fili`: i due colori da dietro. Dove non c'è un osso da mirare né `fov`, il quadro si
## stringe da sé attorno a quello che si vede.
const ROSSO := [Color(1.0, 0.42, 0.20), Color(1.0, 0.72, 0.34)]
const BLU := [Color(0.42, 0.62, 1.0), Color(0.72, 0.86, 1.0)]
const VIOLA := [Color(0.66, 0.30, 1.0), Color(0.86, 0.52, 1.0)]
const ORO := [Color(1.0, 0.56, 0.12), Color(1.0, 0.84, 0.42)]
const CIANO := [Color(0.34, 0.86, 1.0), Color(0.86, 0.96, 1.0)]
const GIADA := [Color(0.20, 1.0, 0.68), Color(0.80, 1.0, 0.72)]
const SANGUE := [Color(1.0, 0.16, 0.08), Color(1.0, 0.50, 0.30)]
const TOMBA := [Color(0.42, 1.0, 0.22), Color(0.86, 1.0, 0.60)]
const PEZZI := {
	# le armi, con la punta in su
	"spada": {"fa": "arma", "wt": "sword", "yaw": 14.0, "largo": 1.75, "fili": ROSSO},
	"spada_punta": {"fa": "arma", "wt": "sword", "yaw": 8.0, "su": -58.0, "fov": 58.0, "dist": 0.98, "mira": Vector3(0, 0.80, 0), "fili": ROSSO},
	"pugnale": {"fa": "arma", "wt": "daggers", "yaw": 14.0, "largo": 0.95, "fili": VIOLA},
	"arco": {"fa": "arma", "wt": "bow", "yaw": 80.0, "largo": 1.9, "fili": VIOLA},
	"bastone": {"fa": "arma", "wt": "staff", "yaw": 14.0, "largo": 0.9, "mira": Vector3(0, 1.15, 0), "fili": CIANO},
	"falce": {"fa": "arma", "wt": "scythe", "yaw": 8.0, "largo": 2.4, "fili": SANGUE},
	"falce_lama": {"fa": "arma", "wt": "scythe", "yaw": 0.0, "su": 2.0, "fov": 40.0, "dist": 1.9, "mira": Vector3(0.22, 1.36, 0), "fili": SANGUE},
	# le ossa: `arde` è quanto brucia in fondo alle orbite
	"teschio": {"fa": "osso", "forma": "teschio", "yaw": 24.0, "su": 4.0, "largo": 0.4, "arde": 6.0, "fuoco": Color(1.0, 0.18, 0.05), "fili": SANGUE},
	"teschio_fronte": {"fa": "osso", "forma": "teschio", "yaw": 0.0, "su": 0.0, "largo": 0.4, "arde": 7.0, "fili": TOMBA},
	"teschio_urlo": {"fa": "osso", "forma": "teschio_urlo", "yaw": 34.0, "su": 4.0, "largo": 0.4, "arde": 7.0, "fili": TOMBA},
	"teschio_rado": {"fa": "osso", "forma": "teschio_rado", "yaw": -22.0, "su": 0.0, "largo": 0.4, "arde": 7.0, "fili": TOMBA},
	"teschio_corvo": {"fa": "osso", "forma": "teschio_corvo", "yaw": 0.0, "su": 34.0, "largo": 0.5, "arde": 6.0, "fuoco": Color(1.0, 0.18, 0.05), "fili": SANGUE},
	"teschio_corvo_lato": {"fa": "osso", "forma": "teschio_corvo", "yaw": 62.0, "su": 16.0, "largo": 0.5, "arde": 6.0, "fuoco": Color(1.0, 0.18, 0.05), "fili": SANGUE},
	"gabbia": {"fa": "osso", "forma": "gabbia", "yaw": 20.0, "su": 0.0, "largo": 0.6, "arde": 0.0, "fili": TOMBA},
	"mano": {"fa": "osso", "forma": "mano", "yaw": 0.0, "su": 0.0, "largo": 0.4, "arde": 0.0, "fili": TOMBA},
	"osso": {"fa": "osso", "forma": "osso", "yaw": 20.0, "su": 0.0, "largo": 0.6, "arde": 0.0, "fili": TOMBA},
	"costola": {"fa": "osso", "forma": "costola", "yaw": 90.0, "su": 0.0, "largo": 0.6, "arde": 0.0, "fili": TOMBA},
	"scheletro": {"fa": "scheletro", "yaw": 24.0, "su": 2.0, "largo": 2.4, "fili": TOMBA},
	"scheletro_colpo": {"fa": "scheletro", "gesto": "fendente", "t": -0.05, "yaw": -30.0, "su": 2.0, "largo": 2.8, "fili": TOMBA},
	"perduto": {"fa": "perduto", "yaw": 32.0, "su": 4.0, "mira": Vector3(-0.05, 1.22, 0.1), "fov": 12.0, "dist": 9.0, "fili": TOMBA},
	"freccia": {"fa": "freccia", "yaw": 0.0, "largo": 1.0, "fili": ORO},
	# mani, ali, draghi e magli scolpiti
	"pugno": {"fa": "luce", "forma": "pugno", "yaw": 24.0, "su": 10.0, "largo": 1.7},
	"pugno_lato": {"fa": "luce", "forma": "pugno", "yaw": 78.0, "su": 6.0, "largo": 1.7},
	"palmo": {"fa": "luce", "forma": "palmo", "yaw": 180.0, "su": 84.0, "largo": 1.7},
	"ala": {"fa": "luce", "forma": "ala", "yaw": 0.0, "largo": 2.0},
	"lancia": {"fa": "luce", "forma": "lancia", "yaw": 0.0, "rolla": 180.0, "largo": 1.6},
	"petalo": {"fa": "luce", "forma": "petalo", "yaw": 0.0, "largo": 1.6},
	"drago": {"fa": "luce", "forma": "drago_testa", "yaw": 270.0, "su": 20.0, "rolla": -90.0, "largo": 3.4},
	"drago_oro": {"fa": "luce", "forma": "drago_testa", "yaw": 270.0, "su": 20.0, "rolla": -90.0, "largo": 3.4},
	"maglio": {"fa": "luce", "forma": "maglio", "yaw": 28.0, "largo": 3.2},
	"lastra_a": {"fa": "roccia", "i": 0, "yaw": 10.0, "largo": 2.6, "fili": ROSSO},
	"lastra_b": {"fa": "roccia", "i": 2, "yaw": -20.0, "largo": 2.6, "fili": ROSSO},
	"sasso": {"fa": "sasso", "i": 1, "yaw": 10.0, "largo": 2.2, "fili": ROSSO},
	"cristallo": {"fa": "cristallo", "yaw": 12.0, "largo": 1.5},
	"scudo": {"fa": "scolpito", "forma": "scudo", "yaw": 0.0, "largo": 1.6, "fili": ROSSO},
	"ceppi": {"fa": "scolpito", "forma": "palo", "yaw": 90.0, "largo": 2.6, "fili": ROSSO},
	# chi combatte, nell'istante del colpo (`t`: secondi dal colpo)
	"lama_fendente": {"fa": "figura", "cls": "lama", "kd": "tigre", "gesto": "fendente", "t": 0.0, "yaw": 24.0, "su": 22.0, "largo": 3.6, "fili": ROSSO},
	"lama_carica": {"fa": "figura", "cls": "lama", "gesto": "carica", "t": -0.04, "yaw": -72.0, "su": 4.0, "largo": 3.2, "fili": BLU},
	"lama_busto": {"fa": "figura", "cls": "lama", "kd": "tigre", "h": "elmo_drago", "gesto": "", "yaw": -26.0, "su": -4.0, "mira": "neck", "largo": 1.25, "fili": ROSSO},
	"lama_pesta": {"fa": "figura", "cls": "lama", "kd": "tigre", "gesto": "radici_monte", "t": 0.02, "yaw": -30.0, "su": 2.0, "largo": 3.2, "fili": ORO},
	"ombra_passo": {"fa": "figura", "cls": "ombra", "sx": "f", "gesto": "passo_ombra", "t": -0.02, "yaw": -52.0, "su": 6.0, "largo": 3.0, "fili": VIOLA},
	"ombra_busto": {"fa": "figura", "cls": "ombra", "sx": "f", "h": "elmo_drago", "gesto": "", "yaw": 20.0, "su": -2.0, "mira": "head", "largo": 0.95, "fili": VIOLA},
	"ombra_mille": {"fa": "figura", "cls": "ombra", "sx": "f", "gesto": "mille_ombre", "t": 0.0, "yaw": -30.0, "su": 4.0, "largo": 3.2, "fili": VIOLA},
	"ombra_danza": {"fa": "figura", "cls": "ombra", "sx": "f", "gesto": "danza_lame", "t": 0.0, "yaw": 0.0, "su": 12.0, "largo": 3.2, "fili": VIOLA},
	"mie_giro": {"fa": "figura", "cls": "mietitore", "kd": "fenice", "h": "elmo_drago", "gesto": "mulinello", "t": 0.10, "yaw": 196.0, "su": 20.0, "largo": 3.6, "fili": SANGUE},
	"mie_balzo": {"fa": "figura", "cls": "mietitore", "kd": "fenice", "h": "elmo_drago", "gesto": "balzo_corvo", "t": 0.0, "yaw": -60.0, "su": 4.0, "largo": 3.4, "fili": SANGUE},
	"mie_colpo": {"fa": "figura", "cls": "mietitore", "kd": "fenice", "h": "elmo_drago", "gesto": "decapitazione", "t": 0.0, "yaw": -30.0, "su": 6.0, "largo": 3.4, "fili": SANGUE},
	"mie_busto": {"fa": "figura", "cls": "mietitore", "kd": "fenice", "h": "elmo_drago", "gesto": "", "yaw": 0.0, "su": -6.0, "mira": "neck", "largo": 1.7, "fili": SANGUE},
	"mie_viso": {"fa": "figura", "cls": "mietitore", "kd": "fenice", "h": "elmo_drago", "gesto": "", "yaw": -22.0, "su": -2.0, "mira": "head", "largo": 0.95, "fili": SANGUE},
	"neg_passo": {"fa": "figura", "cls": "negromante", "kd": "fenice", "h": "elmo_drago", "sx": "f", "gesto": "passo_nebbia", "t": 0.0, "yaw": 50.0, "su": 2.0, "largo": 3.2, "fili": TOMBA},
	"neg_busto": {"fa": "figura", "cls": "negromante", "kd": "fenice", "h": "elmo_drago", "sx": "f", "gesto": "", "yaw": -14.0, "su": -4.0, "mira": "head", "largo": 1.25, "fili": TOMBA},
	"neg_cielo": {"fa": "figura", "cls": "negromante", "kd": "fenice", "h": "elmo_drago", "sx": "f", "gesto": "signore_ossa", "t": 0.18, "yaw": -16.0, "su": -10.0, "largo": 3.4, "fili": TOMBA},
	# i destrieri del livello massimo: la testa, la corsa, l'impennata; con e senza chi li monta
	"cavallo_lama": {"fa": "destriero", "cls": "lama", "yaw": -62.0, "su": 0.0, "mira": "head", "largo": 1.9, "fili": BLU},
	"cavallo_ombra": {"fa": "destriero", "cls": "ombra", "yaw": -30.0, "su": -4.0, "mira": "head", "largo": 1.7, "fili": VIOLA},
	"cavallo_ombra_lato": {"fa": "destriero", "cls": "ombra", "yaw": -80.0, "su": 0.0, "mira": "head", "largo": 2.0, "fili": VIOLA},
	"cavallo_mietitore": {"fa": "destriero", "cls": "mietitore", "yaw": -62.0, "su": 0.0, "mira": "head", "largo": 1.9, "fili": SANGUE},
	"cavallo_negromante": {"fa": "destriero", "cls": "negromante", "yaw": -62.0, "su": 0.0, "mira": "head", "largo": 1.9, "fili": TOMBA},
	"impenna_lama": {"fa": "destriero", "cls": "lama", "posa": "impennata", "t": 0.55, "chi": true, "yaw": -58.0, "su": -4.0, "largo": 5.0, "mira": Vector3(0, 1.9, 0), "fili": BLU},
	"galoppo_lama": {"fa": "destriero", "cls": "lama", "posa": "galoppo", "t": 0.95, "chi": true, "yaw": -84.0, "su": 2.0, "largo": 4.8, "mira": Vector3(0, 1.6, 0), "fili": BLU},
	"addosso_lama": {"fa": "destriero", "cls": "lama", "posa": "galoppo", "t": 1.05, "chi": true, "yaw": -14.0, "su": -4.0, "fov": 46.0, "dist": 4.6, "mira": Vector3(0, 1.7, 0.4), "fili": BLU},
	"galoppo_ombra": {"fa": "destriero", "cls": "ombra", "posa": "galoppo", "t": 0.95, "chi": true, "yaw": -84.0, "su": 2.0, "largo": 4.8, "mira": Vector3(0, 1.6, 0), "fili": VIOLA},
	"galoppo_mietitore": {"fa": "destriero", "cls": "mietitore", "posa": "galoppo", "t": 0.95, "chi": true, "yaw": -84.0, "su": 2.0, "largo": 4.8, "mira": Vector3(0, 1.6, 0), "fili": SANGUE},
	"galoppo_negromante": {"fa": "destriero", "cls": "negromante", "posa": "galoppo", "t": 0.95, "chi": true, "yaw": -84.0, "su": 2.0, "largo": 4.8, "mira": Vector3(0, 1.6, 0), "fili": TOMBA},
	"tigre": {"fa": "bestia", "ty": "tigre_sole_rovente", "gesto": "attacco", "t": -0.05, "yaw": -34.0, "su": 0.0, "mira": "head", "largo": 1.7, "fili": ORO},
}

var _arg := {}
var _lato := 640
var _finestre: Array[Dictionary] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	_lato = int(_arg.get("lato", "640"))
	RenderingServer.global_shader_parameter_set("notte", 0.0)
	Destrieri.senza_effetti = true
	_giro.call_deferred()


func _finestra(cielo: Sky) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(_lato, _lato)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var we := WorldEnvironment.new()
	var am := Environment.new()
	am.background_mode = Environment.BG_CLEAR_COLOR
	am.sky = cielo                       # non si vede: è quello che i metalli riflettono
	am.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	am.ambient_light_sky_contribution = 1.0
	am.ambient_light_energy = 0.55
	am.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	am.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	am.tonemap_white = 2.0
	am.background_color = Color.BLACK
	we.environment = am
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 40.0
	vp.add_child(cam)
	cam.current = true
	var luci: Array[DirectionalLight3D] = []
	for l in [[Vector3(-0.75, -0.62, 0.0), 1.75, true], [Vector3(-0.30, 2.45, 0.0), 2.6, false], [Vector3(-0.10, -2.35, 0.0), 2.2, false]]:
		var d := DirectionalLight3D.new()
		d.rotation = l[0]
		d.light_color = Color(1.0, 0.95, 0.86)
		d.light_energy = l[1]
		d.shadow_enabled = l[2]
		d.directional_shadow_max_distance = 16.0
		d.shadow_normal_bias = 0.8
		cam.add_child(d)
		luci.append(d)
	return {"vp": vp, "cam": cam, "luci": luci, "am": am}


## Costruisce un pezzo. `muove`: chi va mandato avanti nel tempo; `quando`: a che secondo si ferma.
func _fai(d: Dictionary, padre: Node) -> Dictionary:
	var n := Node3D.new()
	padre.add_child(n)
	var r := {"nodo": n, "muove": null, "quando": 0.0, "t": 0.0, "passo": 0}
	match String(d.fa):
		"arma":
			match String(d.wt):
				"daggers":
					Forme.pugnale(n, 4)
				"bow":
					var punte: Array = Forme.arco(n, 4)
					var a: Vector3 = punte[0]
					var b: Vector3 = punte[1]
					var corda := Forme.cil(0.006, 0.006, a.distance_to(b), (a + b) * 0.5, Forme.opaco(Color(0.95, 0.93, 0.85)), n)
					corda.basis = Basis(Quaternion(Vector3.UP, (a - b).normalized()))
				"staff":
					Forme.bastone(n, 4, 1.14)
				"scythe":
					Forme.falce(n, 4, 1.14)
				_:
					Forme.spada(n, 4)
		"freccia":
			var legno := Forme.opaco(Color(0.42, 0.24, 0.12), 0.6)
			Forme.cil(0.013, 0.013, 0.70, Vector3.ZERO, legno, n)
			var punta := Forme.cil(0.0, 0.045, 0.15, Vector3(0, 0.42, 0), Forme.acciaio(Color(0.96, 0.84, 0.52), 0.25), n, Vector3.ZERO, 4)
			punta.scale = Vector3(1.0, 1.0, 0.42)
			for k in 3:
				var g := Node3D.new()
				n.add_child(g)
				g.rotation.y = TAU * k / 3.0 + 0.5
				Forme.estrudi(PackedVector2Array([Vector2(0.010, -0.36), Vector2(0.066, -0.395), Vector2(0.066, -0.215), Vector2(0.010, -0.10)]), 0.007, Forme.opaco(Color(0.93, 0.94, 0.98), 0.7), g)
				Forme.estrudi(PackedVector2Array([Vector2(0.010, -0.252), Vector2(0.067, -0.290), Vector2(0.067, -0.252), Vector2(0.010, -0.205)]), 0.010, Forme.opaco(Color(0.78, 0.14, 0.12), 0.7), g)
		"luce":
			var creta := StandardMaterial3D.new()
			creta.albedo_color = Color(0.80, 0.80, 0.82)
			creta.roughness = 0.42
			creta.metallic_specular = 0.7
			var mi := MeshInstance3D.new()
			mi.mesh = Tecniche.forma_scolpita(String(d.forma))
			mi.material_override = creta
			n.add_child(mi)
		"roccia", "sasso":
			var mi := MeshInstance3D.new()
			mi.mesh = RocceRotte.lastra(int(d.i)) if String(d.fa) == "roccia" else RocceRotte.sasso(int(d.i))
			mi.material_override = RocceRotte.materiale(Color(1.0, 0.45, 0.10))
			n.add_child(mi)
			mi.set_instance_shader_parameter("acceso", 1.0)
			mi.set_instance_shader_parameter("seme", 3.7)
		"cristallo":
			n.add_child(Tecniche.cristallo(Color(0.36, 0.72, 1.0), Color(1.0, 0.94, 0.70), 1.2))
		"osso":
			TecnicheMorte.pezzo(n, String(d.forma), TecnicheMorte.osso_vivo(d.get("fuoco", TecnicheMorte.VERDE), float(d.arde)))
		"perduto":
			n.add_child((load("res://script/corteo.gd") as GDScript).fermo(Color(0.36, 1.0, 0.58)))
		"scheletro":
			var s := Servi.scheletro("sword", 2)
			n.add_child(s)
			r.muove = s
			r.quando = 1.1 + (Gesti.segno(String(d.gesto)) + float(d.get("t", 0.0)) if d.has("gesto") else 0.0)
		"scolpito":
			Scolpiti.crea(String(d.forma), n)
		"figura":
			var donna := String(d.get("sx", "m")) == "f"
			var info := {"cls": d.cls, "sx": d.get("sx", "m"), "kd": d.get("kd", REGNO[d.cls]), "asp": Aspetto.di_classe(d.cls, donna), "b": "armatura_nubi", "w": VESTE[d.cls]}
			if d.has("h"):
				info["h"] = d.h
			var p := Entita.figura_giocatore(info, false)
			p.di_corsa = true                    # la scia dell'arma la dipinge l'icona
			n.add_child(p)
			r.muove = p
			var segno := Gesti.segno(String(d.gesto)) if String(d.gesto) != "" else 0.0
			r.quando = 1.1 + (segno + float(d.get("t", 0.0)) if String(d.gesto) != "" else 0.0)
		"destriero":
			if d.get("chi", false):
				var e := Entita.da_info({"id": 1, "k": "p", "cls": d.cls, "kd": REGNO[d.cls], "sx": "m" if d.cls in ["lama", "mietitore"] else "f", "n": "", "x": 0.0, "z": 0.0, "r": 0.0, "hp": 100.0,
						"mhp": 100.0, "lvl": 40, "mt": 3, "ml": 20, "b": "armatura_nubi", "w": VESTE[d.cls], "asp": Aspetto.di_classe(d.cls, not (d.cls in ["lama", "mietitore"]))}, true)
				n.add_child(e)
				e.set_process(false)
				e.position = Vector3.ZERO
				r.muove = e
			else:
				var c := Destrieri.crea(d.cls, 20, Dati.stoffa_regno(REGNO[d.cls]))
				n.add_child(c)
				r.muove = c
			r.quando = 1.1 + float(d.get("t", 0.0))
		"bestia":
			var e := Entita.da_info({"id": 1, "k": "m", "ty": d.ty, "n": "", "x": 0.0, "z": 0.0, "r": 0.0, "hp": 100.0, "mhp": 100.0, "lvl": 1})
			n.add_child(e)
			e.set_process(false)
			e.position = Vector3.ZERO
			var c := e.corpo
			if c.player != null and c.player.has_animation(d.gesto):
				c.player.play(d.gesto, 0.0)
				c.player.seek(maxf(Gesti.segno(d.gesto, c.famiglia), 0.2) + float(d.get("t", 0.0)), true)
				c.player.pause()
	return r


## Manda avanti chi si muove, un fotogramma: riposo, guardia, gesto. Risponde true quando è fermo al suo istante.
func _avanza(d: Dictionary, r: Dictionary, dt: float) -> bool:
	if r.muove == null or float(r.t) >= float(r.quando):
		return true
	r.t += dt
	var chi: Node = r.muove
	if chi is Entita:
		var e := chi as Entita
		e.velocita = 13.5 if String(d.get("posa", "")) == "galoppo" else 0.0
		e.passo_sella(dt)
		if String(d.get("posa", "")) == "impennata" and int(r.passo) == 0 and float(r.t) >= 1.1:
			r.passo = 1
			(e.cavallo as Destrieri.Destriero).impenna()
	else:
		var p := chi as Personaggio
		p.muovi(13.5 if String(d.get("posa", "")) == "galoppo" else 0.0, dt)
		if String(d.get("gesto", "")) != "":
			if int(r.passo) == 0 and float(r.t) >= 0.5:
				r.passo = 1
				p.fai("guardia_x")
				p._fine_gesto = Gesti.ora()
			elif int(r.passo) == 1 and float(r.t) >= 1.1:
				r.passo = 2
				p.fai(d.gesto)
	if float(r.t) < float(r.quando):
		return false
	chi.process_mode = Node.PROCESS_MODE_DISABLED
	return true


## Dove si guarda: un punto, o un osso di chi è in posa.
func _mira(d: Dictionary, r: Dictionary) -> Vector3:
	var m: Variant = d.get("mira", null)
	if m is Vector3:
		return m
	if m is String:
		for sk: Skeleton3D in (r.nodo as Node3D).find_children("*", "Skeleton3D", true, false):
			var i := sk.find_bone(m)
			if i < 0:
				i = Destrieri.osso(sk, m)
			if i >= 0:
				return (sk.global_transform * sk.get_bone_global_pose(i)).origin
	# senza mira: il mezzo di quello che si vede
	var tutto := AABB()
	var primo := true
	for mi: MeshInstance3D in (r.nodo as Node3D).find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var a := mi.global_transform * mi.get_aabb()
		tutto = a if primo else tutto.merge(a)
		primo = false
	return tutto.get_center()


func _giro() -> void:
	var cielo := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.86, 0.92, 1.0)
	pm.sky_horizon_color = Color(0.50, 0.52, 0.60)
	pm.ground_horizon_color = Color(0.30, 0.27, 0.27)
	pm.ground_bottom_color = Color(0.10, 0.08, 0.09)
	pm.sun_angle_max = 0.0
	cielo.sky_material = pm
	cielo.radiance_size = Sky.RADIANCE_SIZE_128
	var voci: Dictionary = PEZZI.duplicate()
	var tutti: Array = PEZZI.keys()
	if _arg.has("solo"):
		tutti = Array(String(_arg.solo).split(","))
	if _arg.has("guarda"):                              # per cercare l'angolo giusto: --guarda=drago@0/30/90+drago@90/30/90 (yaw/su/rolla)
		tutti = []
		for q in String(_arg.guarda).split("+"):
			var ang := q.get_slice("@", 1).split("/")
			var d: Dictionary = (PEZZI[q.get_slice("@", 0)] as Dictionary).duplicate()
			d.merge({"yaw": float(ang[0]), "su": float(ang[1]), "rolla": float(ang[2])}, true)
			var id := q.replace("@", "_").replace("/", "_")
			voci[id] = d
			tutti.append(id)
	for i in INSIEME:
		_finestre.append(_finestra(cielo))
	var dove := String(_arg.get("cartella", "user://"))
	for da in range(0, tutti.size(), INSIEME):
		var usate := mini(INSIEME, tutti.size() - da)
		var in_posa: Array[Dictionary] = []
		for i in usate:
			in_posa.append(_fai(voci[tutti[da + i]], _finestre[i].vp))
		var fermi := false
		while not fermi:
			await get_tree().process_frame
			fermi = true
			for i in usate:
				fermi = _avanza(voci[tutti[da + i]], in_posa[i], get_process_delta_time()) and fermi
		await get_tree().process_frame
		for i in usate:
			var d: Dictionary = voci[tutti[da + i]]
			var f := _finestre[i]
			var cam: Camera3D = f.cam
			var verso := Basis(Vector3.UP, deg_to_rad(float(d.get("yaw", 0.0)))) * Basis(Vector3.RIGHT, -deg_to_rad(float(d.get("su", 0.0)))) * Basis(Vector3.BACK, deg_to_rad(float(d.get("rolla", 0.0))))
			var lontano := 14.0
			if d.has("fov"):
				cam.projection = Camera3D.PROJECTION_PERSPECTIVE
				cam.fov = float(d.fov)
				lontano = float(d.dist)
			else:
				cam.projection = Camera3D.PROJECTION_ORTHOGONAL
				cam.size = float(d.largo)
			cam.global_transform = Transform3D(verso, _mira(d, in_posa[i]) + verso * Vector3(0, 0, lontano))
			var nero: bool = d.get("nero", false)
			(f.vp as SubViewport).transparent_bg = not nero
			(f.am as Environment).background_mode = Environment.BG_COLOR if nero else Environment.BG_CLEAR_COLOR
			var fili: Array = d.get("fili", [Color(0.66, 0.80, 1.0), Color(1.0, 0.86, 0.80)])
			(f.luci[1] as DirectionalLight3D).light_color = fili[0]
			(f.luci[2] as DirectionalLight3D).light_color = fili[1]
			(f.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for k in (6 if da == 0 else 4):
			await RenderingServer.frame_post_draw
		# il quadro si stringe attorno a quello che si vede: due passate, la prima può essere andata oltre gli orli
		for giro_ in 3:
			var mosse := 0
			for i in usate:
				var d: Dictionary = voci[tutti[da + i]]
				if d.has("fov") or d.get("mira", null) is String or d.get("nero", false):
					continue
				var cam: Camera3D = _finestre[i].cam
				var u := (_finestre[i].vp as SubViewport).get_texture().get_image().get_used_rect()
				if u.size.x < 4 or u.size.y < 4:
					continue
				var metri := cam.size / _lato
				var tocca: bool = u.position.x <= 0 or u.position.y <= 0 or u.end.x >= _lato or u.end.y >= _lato
				var nuovo := cam.size * 1.5 if tocca else maxf(u.size.x, u.size.y) * metri * 1.05
				var fuori := (Vector2(u.position) + Vector2(u.size) * 0.5 - Vector2(_lato, _lato) * 0.5) * metri
				if absf(nuovo / cam.size - 1.0) < 0.03 and fuori.length() < metri * 8.0:
					continue
				cam.global_position += cam.global_basis * Vector3(fuori.x, -fuori.y, 0.0)
				cam.size = nuovo
				mosse += 1
			if mosse == 0:
				break
			for k in 3:
				await RenderingServer.frame_post_draw
		for i in usate:
			var im: Image = (_finestre[i].vp as SubViewport).get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			im.save_png(dove.path_join(String(tutti[da + i]) + ".png"))
			var u := im.get_used_rect()
			print("PEZZO ", tutti[da + i], " ", u.size, " ai bordi" if u.position.x <= 0 or u.position.y <= 0 or u.end.x >= _lato or u.end.y >= _lato else "")
			(_finestre[i].vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
			(in_posa[i].nodo as Node3D).queue_free()
	get_tree().quit()

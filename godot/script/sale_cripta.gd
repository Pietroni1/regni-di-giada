class_name SaleCripta
extends Sale
## La Cripta delle Mille Lanterne scolpita (Blocco 35): «qui dormono tutti, tranne uno». Le forme le fa `tools/effetti/sale_cripta.py`; la luce di ogni lume è cotta nel pezzo e la
## accende `sala_scolpita.gdshader` (dove sta la fiamma lo dice `SaleCriptaLumi`, scritto da chi scolpisce).
##
## Un muro si divide in campate da sei metri circa: in ognuna un blocco scolpito (l'occhio nella pietra con chi ci dorme dentro), ai lati muro liscio, fra una e l'altra una lesena.
## Ogni ala ha le sue materie (`materie`), le sue stoffe (`MANTI`) e le sue nicchie (`NICCHIE`).

const SALA := preload("res://shader/sala_scolpita.gdshader")
const RAGGIO := preload("res://shader/sala_raggio.gdshader")
const CAMPATA := 6.0            # larghezza che si cerca di dare a una campata
const MEZZO := 2.25             # mezza larghezza del blocco scolpito
const ALTO := 5.0               # e la sua altezza
const FACCIA := 0.15            # il filo del muro, dentro la stanza
const GRU := Vector3(0.0, 2.36, 0.47)       # dove sta la gru sulla sua lesena (GRU di sale_cripta.py)
const UNO := 5.0                # il gigante e l'aureola si scolpiscono in misure da nicchia: qui uno vale cinque metri

# quali nicchie, ala per ala: si danno a turno, mai due uguali di fila
const NICCHIE := {
	"": ["veglia", "giaciglio", "montagna", "culla"],
	"ovest": ["loculi_a", "radici", "loculi_b", "giaciglio"],
	"centro": ["guerriero_a", "guerriero_b"],
	"est": ["scaffale_a", "scaffale_b"],
	"tesoro": ["offerte", "montagna"],
	"boss": ["montagna_i", "veglia_i", "giaciglio_i", "culla_i"],
}

# le stoffe di chi dorme, ala per ala: sei, e ognuno ha la sua. Vecchie di mille anni: spente, il colore torna dove le tocca il lume
const MANTI := {
	"comune": [Color(0.20, 0.24, 0.34), Color(0.32, 0.17, 0.19), Color(0.44, 0.35, 0.22), Color(0.21, 0.31, 0.28), Color(0.38, 0.37, 0.38), Color(0.27, 0.30, 0.38)],
	"ovest": [Color(0.60, 0.55, 0.45), Color(0.41, 0.46, 0.35), Color(0.49, 0.44, 0.38), Color(0.50, 0.38, 0.28), Color(0.30, 0.35, 0.26), Color(0.57, 0.54, 0.49)],
	"centro": [Color(0.17, 0.35, 0.30), Color(0.19, 0.27, 0.31), Color(0.33, 0.43, 0.37), Color(0.30, 0.33, 0.33), Color(0.33, 0.20, 0.18), Color(0.18, 0.31, 0.28)],
	"est": [Color(0.52, 0.39, 0.21), Color(0.47, 0.26, 0.16), Color(0.55, 0.50, 0.41), Color(0.19, 0.22, 0.33), Color(0.24, 0.20, 0.20), Color(0.46, 0.33, 0.18)],
	"tesoro": [Color(0.20, 0.26, 0.35), Color(0.32, 0.18, 0.27), Color(0.41, 0.32, 0.21), Color(0.21, 0.31, 0.28), Color(0.37, 0.35, 0.35), Color(0.31, 0.16, 0.17)],
	"boss": [Color(0.27, 0.21, 0.37), Color(0.21, 0.21, 0.36), Color(0.37, 0.34, 0.42), Color(0.31, 0.17, 0.27), Color(0.46, 0.42, 0.37), Color(0.25, 0.26, 0.40)],
}

# le forme che hanno una materia un po' loro, dentro quella dell'ala
const FERRO := {"metallo": Color(0.25, 0.24, 0.25), "ossido": Color(0.30, 0.14, 0.07), "verderame": 0.6, "legno": Color(0.33, 0.275, 0.22)}
const BRONZO_TERRA := {"pietra": Color(0.17, 0.29, 0.24), "carne": Color(0.19, 0.42, 0.33), "veste": Color(0.17, 0.20, 0.12), "metallo": Color(0.50, 0.39, 0.22), "ossido": Color(0.13, 0.47, 0.36), "verderame": 1.0, "opaco": 0.8, "velo": 2.1, "quanta_polvere": 0.12, "lume": Color(1.0, 0.72, 0.42), "dal_basso": 2.2}
const VOLTA := {"dal_basso": 0.42, "quanto_filo": 0.075, "velo": 0.55, "quanta_polvere": 0.0, "cera": Color(0.40, 0.355, 0.27)}      # costole, catene, radici: niente lumi loro (vedi `volta`)
const PELLE_VOLTA := {"dal_basso": 0.50, "velo": 0.30, "conci": Vector2(1.75, 0.82), "quanta_polvere": 0.0}
const ASSI := {"pietra": Color(0.29, 0.165, 0.11), "dal_basso": 1.3, "velo": 0.30, "conci": Vector2(4.6, 0.40), "quanta_polvere": 0.0}             # nella Galleria la volta è di assi laccate
const IN_TERRA := {"fermo": 1.0, "velo": 1.0, "dal_basso": 1.6}                          # quello che sta posato nel pavimento non si apre mai davanti a chi gioca
const FUSTO := {"dal_basso": 0.40, "quanto_filo": 0.075, "sopra": 4.7}                                          # sopra il capitello la colonna è già volta
const RADICE := {"dal_basso": 0.42, "quanto_filo": 0.075, "velo": 0.55, "quanta_polvere": 0.0, "metallo": Color(0.32, 0.25, 0.17), "verderame": 0.0, "opaco": 0.6}
const RITOCCHI := {
	"lastra": {"dal_basso": 1.5, "scende": 3.4}, "cornice": {"dal_basso": 0.9, "ghirlanda": 1.0}, "est@cornice": {"cera": Color(0.62, 0.46, 0.28)}, "est@ciocche": {"cera": Color(0.70, 0.56, 0.37)}, "est@chiave": {"cera": Color(0.70, 0.56, 0.37)},
	"costola": VOLTA, "costola_c": VOLTA, "costola_alta": VOLTA, "anello_volta": VOLTA, "catena_a": VOLTA, "catena_b": VOLTA, "catena_c": VOLTA, "radice_volta": RADICE,
	"vela": PELLE_VOLTA, "vela_rotta": PELLE_VOLTA, "lunetta": PELLE_VOLTA,
	"buco": {"dal_basso": 0.42, "quanto_filo": 0.075, "velo": 0.55, "quanta_polvere": 0.0, "metallo": Color(0.32, 0.25, 0.17), "verderame": 0.0, "opaco": 0.6, "tremolio": 0.0, "carta_forte": 0.55},
	"letto_terra": {"fermo": 1.0, "velo": 1.35, "tremolio": 0.0, "quanta_polvere": 0.35, "potenza": 5.0, "dal_basso": 1.6}, "conca": {"fermo": 1.0, "velo": 1.35, "dal_basso": 1.6}, "impronte": {"fermo": 1.0, "velo": 0.9, "dal_basso": 1.2, "cera": Color(0.58, 0.50, 0.37)},
	"occhio_ponte": {"fermo": 1.0, "verderame": 0.65, "opaco": 0.45, "dal_basso": 1.6}, "gradoni": {"fermo": 1.0}, "mozziconi_a": IN_TERRA, "mozziconi_b": IN_TERRA,
	"bocca_ponte": {"fermo": 1.0, "metallo": Color(0.44, 0.32, 0.17), "verderame": 0.25, "opaco": 0.5, "dal_basso": 1.1, "velo": 0.5, "brace": 1.0, "potenza": 2.6, "rimbalzo": 2.4, "quanta_polvere": 0.1},
	"lesena_a": FERRO, "lesena_b": FERRO, "lesena_c": FERRO,
	"gigante": {"pietra": Color(0.52, 0.41, 0.27), "bronzo": 1.0, "metallo": Color(0.92, 0.68, 0.32), "verderame": 0.36, "carta_forte": 2.6, "carta_sfuma": 0.85, "iride": Color(1.0, 0.66, 0.30), "lume": Color(1.0, 0.84, 0.60), "quanta_polvere": 0.45},
	"aureola": {"metallo": Color(0.85, 0.62, 0.30), "verderame": 0.45},
	"orologio": BRONZO_TERRA,
	"orlo": {"pietra": Color(0.21, 0.20, 0.27), "velo": 1.3, "potenza": 5.0}, "balaustra": {"pietra": Color(0.33, 0.10, 0.07), "metallo": Color(0.42, 0.29, 0.13), "opaco": 0.6, "potenza": 4.6},
	"est@vela": ASSI, "est@vela_rotta": ASSI, "est@lunetta": ASSI, "colonna_guerrieri": FUSTO,
	"colonna": {"dal_basso": 0.40, "quanto_filo": 0.075, "sopra": 4.7, "potenza": 12.5, "rimbalzo": 12.0, "velo": 0.55},             # (chi la regge sta in mezzo alla sala, lontano da ogni altro lume: il suo basta appena)
	"scaffale_a": {"carta_forte": 1.15}, "scaffale_b": {"carta_forte": 1.15}, "scaffale_pozzo": {"pietra": Color(0.27, 0.20, 0.19), "carta_forte": 1.25, "carta_sfuma": 0.90, "stecche": 0.062, "velo": 0.55, "lucida": 0.0},
	"cupola": {"conci": Vector2(1.55, 0.66), "corsi_uv": 1.0, "potenza": 0.0, "rimbalzo": 0.0, "dal_basso": 1.5, "scende": 11.0, "quanto_filo": 0.012, "velo": 0.42, "quanta_polvere": 0.0}, "colonna_lanterne": {"carta_forte": 1.25, "dal_basso": 0.40, "quanto_filo": 0.075, "sopra": 5.4}, "urna": {"carta_forte": 1.5},
}
# le lastre del pavimento, dove il colore dell'ala non basta: `colore` e quanto si schiarisce
const PAVIMENTI := {"": [Color(0.375, 0.365, 0.375), 1.5], "tesoro": [Color(0.27, 0.225, 0.175), 1.5], "est": [Color(0.31, 0.17, 0.11), 1.7], "boss": [Color(0.35, 0.325, 0.37), 1.7]}

# la volta: le misure con cui sono scolpite le costole (sale_cripta_volte.py), larghe e alte; `PASSO_VOLTA` quanto è lunga la pelle fra due costole
const CAMPO := Vector2(20.6, 3.5)
const CAMPO_C := Vector2(6.6, 1.45)
const CAMPO_B := Vector2(20.0, 13.0)
const PASSO_VOLTA := 8.0
const BUCO := 4.2                       # quanto è fuori dal mezzo il buco di `vela_rotta`
const CARDINE := Vector3(0.0, 1.00, -0.56)                      # dello scrigno (sale_cripta_arredi.py)

# quanta luce lascia per terra ogni pezzo che ha un lume (mappa `chiarore` del pavimento); quello che non c'è vale 0.6
const TERRA := {
	"veglia": 1.0, "giaciglio": 1.0, "montagna": 1.1, "culla": 1.0, "veglia_i": 1.0, "giaciglio_i": 1.0, "montagna_i": 1.1, "culla_i": 1.0, "loculi_a": 0.9, "loculi_b": 0.9, "radici": 0.9,
	"guerriero_a": 0.9, "guerriero_b": 0.9, "vuota": 0.6, "scaffale_a": 1.2, "scaffale_b": 1.2, "offerte": 1.3, "gru": 1.4, "lesena_a": 0.4, "lesena_b": 0.4, "lesena_c": 0.0,
	"ceri_a": 0.9, "ceri_b": 0.9, "ceri_c": 0.9, "colonna": 1.4, "colonna_ceri": 1.7, "colonna_lanterne": 1.5, "colonna_guerrieri": 1.2, "portiere_a": 0.8, "portiere_b": 0.8,
	"chiave": 0.0, "chiave_aperta": 0.0, "ciocche": 0.0, "gigante": 2.6, "aureola": 0.0, "gradoni": 1.6, "conca": 1.1, "letto_terra": 0.0, "orologio": 0.25, "buco": 0.0, "portone": 1.2, "guardiano": 0.8,
	"letto_a": 1.1, "letto_b": 1.1, "urna": 1.3, "scrigno": 1.2, "doni_a": 0.5, "doni_b": 0.5, "doni_c": 0.5, "cancello": 0.7, "pilastrino": 0.9, "orlo": 0.0, "occhio_ponte": 0.7, "bocca_ponte": 0.45, "mozziconi_a": 0.55, "mozziconi_b": 0.0, "scaffale_pozzo": 0.0, "tappo": 1.4, "tripode": 0.0,
}
const LARGO := 8.5              # fin dove arriva la pozza di un lume, metri

var _giro := 0                  # quante nicchie si sono già messe: la prossima è un'altra
var _manca := true              # il posto vuoto nella fila dei guerrieri: uno solo in tutta la Prova
var _letti := 0
var _raggi: Array = []          # [trasformazione, colore]: la luce che entra dai buchi della volta, al più uno per sala
var _pozze: Array = []          # [dove, colore, forza, quanto è larga]: quello che lascia per terra (mappa `chiarore`)
var _muri: Array = []           # i telai dei muri: lungo il loro piede la cera è colata (mappa `tracce`)
var _lingue: Array = []         # [da, a, raggio]: la cera uscita da una nicchia e andata per la sala
var _bocche: Array = []         # le bocche delle trappole: attorno il legno è bruciato, e il pavimento ha il buco
var _accesi_: Array = []        # nel lago di cera, i mozziconi che ardono ancora
var _centri: Array = []         # [centro, raggio]: quello che sta posato in mezzo a una sala
var _volti: Array = []          # [dove, da che parte guarda, quanto largo, fin dove]: i volti sopra i varchi, che si devono vedere da lontano
var _mappa: ImageTexture
var _mappa_dove := Vector4(0.0, 0.0, 1.0, 1.0)


func _init() -> void:
	file = "res://modelli/sale_cripta.glb"
	materie = {
		"comune": {"pietra": Color(0.36, 0.35, 0.44), "veste": Color(0.31, 0.14, 0.12), "lume": Color(1.0, 0.86, 0.64), "metallo": Color(0.66, 0.48, 0.25)},
		"ovest": {"pietra": Color(0.50, 0.44, 0.32), "veste": Color(0.22, 0.33, 0.24), "lume": Color(1.0, 0.92, 0.62), "metallo": Color(0.34, 0.27, 0.16), "verderame": 0.5, "quanta_polvere": 0.5},
		"centro": {"pietra": Color(0.24, 0.35, 0.34), "veste": Color(0.40, 0.26, 0.15), "lume": Color(0.90, 1.0, 0.86), "metallo": Color(0.78, 0.56, 0.26), "verderame": 0.55},
		"est": {"pietra": Color(0.50, 0.085, 0.06), "veste": Color(0.19, 0.21, 0.34), "lume": Color(1.0, 0.80, 0.52), "metallo": Color(0.92, 0.66, 0.26), "lucida": 0.6, "verderame": 0.0, "quanta_polvere": 0.35},
		"tesoro": {"pietra": Color(0.34, 0.30, 0.27), "veste": Color(0.36, 0.16, 0.14), "lume": Color(1.0, 0.88, 0.60), "metallo": Color(1.0, 0.74, 0.30), "verderame": 0.0, "quanta_polvere": 0.4},
		"boss": {"pietra": Color(0.31, 0.29, 0.46), "veste": Color(0.44, 0.37, 0.27), "lume": Color(0.92, 0.80, 1.0), "metallo": Color(0.78, 0.58, 0.32)},
	}


## `nome`: l'ala, o «ala@forma»: ogni forma ha i suoi lumi, e quindi la sua materia.
func materia(nome: String) -> ShaderMaterial:
	if not _fatte.has(nome):
		var pezzi := nome.split("@")
		var quale := pezzi[1] if pezzi.size() > 1 else ""
		var m := ShaderMaterial.new()
		m.shader = SALA
		m.set_shader_parameter("pelle", Statue.pelle())
		var ricetta: Dictionary = (materie[pezzi[0]] as Dictionary).duplicate()
		ricetta.merge(RITOCCHI.get(quale, {}), true)
		ricetta.merge(RITOCCHI.get(nome, {}), true)
		for p in ricetta:
			m.set_shader_parameter(p, ricetta[p])
		var lumi: Array = SaleCriptaLumi.LUMI.get(quale, [])
		if not lumi.is_empty():
			m.set_shader_parameter("fiamme", _quattro(lumi, 6))
			m.set_shader_parameter("quante", mini(6, lumi.size()))
		m.set_shader_parameter("manti", PackedColorArray(MANTI[pezzi[0]]))
		var chi: Array = SaleCriptaLumi.CHI.get(quale, [])
		if not chi.is_empty():
			m.set_shader_parameter("chi", _quattro(chi, 4))
			m.set_shader_parameter("quanti_chi", mini(4, chi.size()))
		if ricetta.has("dal_basso") and _mappa != null:
			m.set_shader_parameter("chiarore", _mappa)
			m.set_shader_parameter("chiarore_dove", _mappa_dove)
		_fatte[nome] = m
	return _fatte[nome]


static func _quattro(voci: Array, quante: int) -> PackedVector4Array:
	var r := PackedVector4Array()
	for i in range(quante):
		r.append(voci[i] if i < voci.size() else Vector4.ZERO)
	return r


## `colore`: del lume di questa copia (nero = quello dell'ala).
func metti(c: Cripta, nome: String, di_che: String, dove: Transform3D, stanza := "", colore := Color(0, 0, 0, 0)) -> void:
	var s := stanza if stanza != "" else c._chiave
	if not _fila.has(s):
		_fila[s] = {}
	var k := nome + "|" + di_che
	if not (_fila[s] as Dictionary).has(k):
		_fila[s][k] = []
	(_fila[s][k] as Array).append([dove, colore])


func chiudi(c: Cripta) -> void:
	for l: OmniLight3D in c._luci:                              # la griglia di luci della stanza (`_arredo_stanza`): adesso ogni campata ha il suo lume, e quella appiattiva tutto
		if is_equal_approx(l.position.y, 3.4) and l.omni_range >= 13.0:
			l.light_energy *= 0.5
	if ArrediProva._mat_tela != null:                           # le ragnatele di prima: qui sono di cera, e scolpite
		for n: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			if n.material_override == ArrediProva._mat_tela or (n.mesh != null and n.mesh.get_surface_count() == 1 and n.mesh.surface_get_material(0) == ArrediProva._mat_tela):
				n.queue_free()
	# i fasci di prima (tanti, a righe) e i dischi di luce che stendevano per terra: adesso ce n'è uno per sala, e la sua pozza la legge il pavimento
	c._fasci.clear()
	c._aloni.clear()
	_pavimenti(c)
	_chiarore(c)
	_tracce(c)
	for file: Array in [c._lanterne, c._fili]:                  # le lanterne nell'aria sono a caso: quelle davanti a un volto si fanno da parte
		for v: Array in file:
			var p: Vector3 = (v[0] as Transform3D).origin
			for w: Array in _volti:
				var n: Vector2 = w[1]
				var q := Vector2(p.x, p.z) - (w[0] as Vector2)
				var lato := q.dot(Vector2(-n.y, n.x))
				if absf(lato) < float(w[2]) and q.dot(n) > -0.8 and q.dot(n) < float(w[3]):
					var via := Vector2(-n.y, n.x) * ((1.0 if lato >= 0.0 else -1.0) * (float(w[2]) + 0.4 + 0.35 * absf(lato)) - lato)
					p += Vector3(via.x, 0.0, via.y)
					v[0] = Transform3D((v[0] as Transform3D).basis, p)
					break
	var quadrato := QuadMesh.new()
	quadrato.size = Vector2.ONE
	for tipo in [0, 1]:                                         # il raggio di ogni sala, e gli aloni attorno ai lumi
		var voci: Array = [_raggi, c._aloni_su][tipo]
		if not voci.is_empty():
			var aria := ShaderMaterial.new()
			aria.shader = RAGGIO
			aria.set_shader_parameter("tipo", tipo)
			aria.set_shader_parameter("forza", [0.16, 1.0][tipo])
			c._multi(quadrato, aria, voci)
			voci.clear()
	for s in _fila:
		for k in _fila[s]:
			var chi: PackedStringArray = String(k).split("|")
			var f := forma(chi[0])
			if f == null:
				push_warning("sale_cripta: manca la forma " + chi[0])
				continue
			var tutti: Array = _fila[s][k]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = f
			mm.instance_count = tutti.size()
			for i in range(tutti.size()):
				var q: Color = tutti[i][1]
				mm.set_instance_transform(i, tutti[i][0])
				mm.set_instance_custom_data(i, Color(q.r, q.g, q.b, fposmod(0.137 + i * 0.381, 0.98) + 0.01))
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%s" % [chi[0], s]
			mi.multimesh = mm
			mi.material_override = materia(chi[1] + "@" + chi[0])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = Cripta.VISTA
			c._radice(String(s)).add_child(mi, true)
	_fila.clear()


# ------------------------------------------------------------------ il pavimento
## Quello che sta posato nel pavimento al centro di una sala: [forma, dove, mezza larghezza e mezza profondità del buco (profondità zero: tondo)]. Nella prima sala il letto vuoto, nella rotonda
## la conca dei sette ceri, nella Via dei Guardiani l'orologio d'incenso, davanti all'ultima porta un occhio chiuso.
func _a_terra(s: Dictionary, ala: String, centro: Vector3, corto: float) -> Array:
	var tipo := String(s.tipo)
	if tipo == "ingresso":
		return ["letto_terra", Sale.a(centro, PI), Vector2(1.10, 1.76)]
	if tipo == "bivio":
		return ["conca", Sale.a(centro, 0.6), Vector2(1.95, 0.0)]
	if tipo == "sala" and ala == "centro":
		var k := corto * 0.05
		return ["orologio", Sale.a(centro, PI, k), Vector2(2.48, 2.48) * k]
	if tipo == "sala" and ala == "":
		return ["occhio_ponte", Sale.a(centro - Vector3(0.0, 0.115, 0.0), PI, 1.6), Vector2(2.26, 0.0)]
	return []


func _pavimenti(c: Cripta) -> void:
	var buchi := {}                                             # ala → i buchi del suo pavimento
	for k in c._mat_ala:
		var pav: ShaderMaterial = c._mat_ala[k].pav
		pav.set_shader_parameter("inciso", 1.0)
		pav.set_shader_parameter("chiara", float(PAVIMENTI[k][1]) if PAVIMENTI.has(k) else 1.5)
		if PAVIMENTI.has(k):
			pav.set_shader_parameter("colore", PAVIMENTI[k][0])
		pav.set_shader_parameter("pelle", Statue.pelle())
		buchi[k] = []
	for s: Dictionary in c._stanze:
		var ala := _ala(c, s)
		var r := c._rett_pavimento(s)
		var centro := Vector3((r[0] + r[2]) * 0.5, 0.0, (r[1] + r[3]) * 0.5)
		if String(s.tipo) == "boss":
			c._mat_ala[ala].pav.set_shader_parameter("stoppino", Vector2(float(c.composta.boss.x) - centro.x, float(c.composta.boss.z) - centro.z))
			continue
		var cosa := _a_terra(s, ala, centro, minf(r[2] - r[0], r[3] - r[1]))
		if cosa.is_empty() or forma(cosa[0]) == null:
			continue
		var quale: String = cosa[0]
		var dove: Transform3D = cosa[1]
		var lume: Color = materie[_di_che(ala)].lume
		metti(c, quale, _di_che(ala), dove, String(s.id))
		_lumini(c, quale, dove, lume)
		(buchi[ala] as Array).append(Vector4(centro.x + c.origine.x, centro.z + c.origine.y, cosa[2].x, cosa[2].y))
		_centri.append([Vector2(centro.x, centro.z), maxf(cosa[2].x, cosa[2].y)])
		if quale == "conca" or quale == "orologio":
			var l: Vector4 = SaleCriptaLumi.LUMI[quale][0]
			c._luce(dove * Vector3(l.x, l.y + 0.4, l.z), lume.lerp(Color.WHITE, 0.15), 1.5 if quale == "conca" else 0.9, 4.6 if quale == "conca" else 3.6)
			if quale == "conca":
				_bagliori(c, quale, dove, lume, 1.5, 0.10)
		elif quale == "letto_terra" and forma("impronte") != null:                 # chi si è alzato è andato di là, scalzo, coi piedi ancora sporchi di cera
			metti(c, "impronte", _di_che(ala), Sale.a(centro + Vector3(-2.02, 0.004, -0.90), 0.10), String(s.id))
	for p: Vector2 in _bocche:
		var ala := _ala(c, c._stanza_a(p))
		if buchi.has(ala):
			(buchi[ala] as Array).append(Vector4(p.x + c.origine.x, p.y + c.origine.y, 1.24, 0.0))
	for k in buchi:
		c._mat_ala[k].pav.set_shader_parameter("incavi", _quattro(buchi[k], 4))
		c._mat_ala[k].pav.set_shader_parameter("quanti_incavi", mini(4, (buchi[k] as Array).size()))


## La luce per terra: ogni pezzo con un lume lascia la sua pozza larga in una mappa (una casella per metro) che il pavimento legge. Una pozza non esce dalla stanza del suo lume.
func _chiarore(c: Cripta) -> void:
	var da := Vector2(INF, INF)
	var fino := Vector2(-INF, -INF)
	for s: Dictionary in c._stanze:
		da = da.min(Vector2(float(s.r[0]), float(s.r[1])))
		fino = fino.max(Vector2(float(s.r[2]), float(s.r[3])))
	da = (da - Vector2(2.0, 2.0)).floor()
	var larga := int(ceil(fino.x - da.x)) + 2
	var alta := int(ceil(fino.y - da.y)) + 2
	var dati := PackedFloat32Array()
	dati.resize(larga * alta * 4)
	for s in _fila:
		for k in _fila[s]:
			var chi: PackedStringArray = String(k).split("|")
			var forza := float(TERRA.get(chi[0], 0.6))
			var lumi: Array = SaleCriptaLumi.LUMI.get(chi[0], [])
			if forza <= 0.0 or lumi.is_empty():
				continue
			var mezzo := Vector3.ZERO
			for l: Vector4 in lumi:
				mezzo += Vector3(l.x, l.y, l.z) / lumi.size()
			for v: Array in _fila[s][k]:
				var dove: Transform3D = v[0]
				var p := dove * mezzo
				var st := c._stanza_a(Vector2(p.x, p.z) + Vector2(dove.basis.z.x, dove.basis.z.z).normalized() * 0.9)
				if st.is_empty():
					continue
				var suo: Color = v[1]
				if suo.r + suo.g + suo.b < 0.001:
					suo = materie[chi[1]].lume
				suo = suo.srgb_to_linear() * forza
				var i0 := maxi(int(floor(maxf(p.x - LARGO, float(st.r[0])) - da.x)), 0)
				var i1 := mini(int(ceil(minf(p.x + LARGO, float(st.r[2])) - da.x)), larga)
				var j0 := maxi(int(floor(maxf(p.z - LARGO, float(st.r[1])) - da.y)), 0)
				var j1 := mini(int(ceil(minf(p.z + LARGO, float(st.r[3])) - da.y)), alta)
				for j in range(j0, j1):
					var dz := da.y + j + 0.5 - p.z
					for i in range(i0, i1):
						var dx := da.x + i + 0.5 - p.x
						var d := dx * dx + dz * dz
						if d < LARGO * LARGO:
							var w := 1.0 - d / (LARGO * LARGO)
							w = w * w / (1.0 + d * 0.16)
							var n := (j * larga + i) * 4
							dati[n] += suo.r * w
							dati[n + 1] += suo.g * w
							dati[n + 2] += suo.b * w
	for v: Array in _pozze:                                     # e quella che entra dalla volta
		var p: Vector3 = v[0]
		var largo: float = v[3]
		var suo: Color = (v[1] as Color).srgb_to_linear() * float(v[2])
		for j in range(maxi(int(p.z - largo - da.y), 0), mini(int(p.z + largo - da.y) + 2, alta)):
			for i in range(maxi(int(p.x - largo - da.x), 0), mini(int(p.x + largo - da.x) + 2, larga)):
				var w := maxf(0.0, 1.0 - Vector2(da.x + i + 0.5 - p.x, da.y + j + 0.5 - p.z).length_squared() / (largo * largo))
				var n := (j * larga + i) * 4
				dati[n] += suo.r * w * w
				dati[n + 1] += suo.g * w * w
				dati[n + 2] += suo.b * w * w
	_pozze.clear()
	var img := Image.create_from_data(larga, alta, false, Image.FORMAT_RGBAF, dati.to_byte_array())
	img.convert(Image.FORMAT_RGBAH)
	_mappa = ImageTexture.create_from_image(img)
	_mappa_dove = Vector4(da.x + c.origine.x, da.y + c.origine.y, larga, alta)
	for k in c._mat_ala:
		var pav: ShaderMaterial = c._mat_ala[k].pav
		pav.set_shader_parameter("chiarore", _mappa)
		pav.set_shader_parameter("chiarore_dove", _mappa_dove)


# ------------------------------------------------------------------ le tracce
## Quante tombe, ala per ala (una ogni sei lastre, e non tutte): dove il pavimento è di pietra. Chi dorme sotto i piedi è a bassorilievo, consumato (texture/sale_cripta_tombe.png).
const TOMBE := {"": 0.96, "ovest": 0.90, "boss": 0.70}
const LASTRA := 2.4

## Quello che mille anni hanno lasciato per terra, in una mappa sola come quella del chiarore, due caselle al metro: rosso dove si è sempre camminato, da un varco all'altro; verde la cera uscita
## dalle nicchie e scesa lungo i muri; blu il legno bruciato; alfa le tombe. La legge `prova_pavimento`.
func _tracce(c: Cripta) -> void:
	var da := Vector2(_mappa_dove.x - c.origine.x, _mappa_dove.y - c.origine.y)
	var largo := int(_mappa_dove.z) * 2
	var alto := int(_mappa_dove.w) * 2
	var dati := PackedByteArray()
	dati.resize(largo * alto * 4)
	for t: Dictionary in _muri:                                 # al piede dei muri
		var L: float = t.lung
		var n: Vector2 = t.n
		var a: Vector2 = t.c - t.d * L * 0.5 - n * 0.6
		var b: Vector2 = t.c + t.d * L * 0.5 + n * 1.6
		var i0 := maxi(int((minf(a.x, b.x) - da.x) * 2.0), 0)
		var i1 := mini(int((maxf(a.x, b.x) - da.x) * 2.0) + 1, largo)
		var j0 := maxi(int((minf(a.y, b.y) - da.y) * 2.0), 0)
		var j1 := mini(int((maxf(a.y, b.y) - da.y) * 2.0) + 1, alto)
		for j in range(j0, j1):
			for i in range(i0, i1):
				var quanta := int(125.0 * smoothstep(1.5, 0.1, (da + Vector2(i + 0.5, j + 0.5) * 0.5 - t.c).dot(n)))
				var k := (j * largo + i) * 4 + 1
				if quanta > dati[k]:
					dati[k] = quanta
	for v: Array in _lingue:                                    # le lingue: escono dalla nicchia larghe, si stringono, e finiscono in una goccia
		var a: Vector2 = ((v[0] as Vector2) - da) * 2.0
		var b: Vector2 = ((v[1] as Vector2) - da) * 2.0
		var r: float = float(v[2]) * 2.0
		var di_lato := (b - a).orthogonal() * float(v[3])
		for k in 7:
			var u := k / 6.0
			_timbro(dati, largo, 1, a.lerp(b, u) + di_lato * sin(u * 2.6), r * (0.55 - 0.40 * sin(u * PI) + 0.30 * u * u), r * (1.75 - 0.60 * sin(u * PI) + 0.15 * u), 1.0)
	for p: Vector2 in _bocche:
		_timbro(dati, largo, 2, (p - da) * 2.0, 2.5, 5.0, 1.0)
		for k in 6:                                             # la fiammata non è mai andata due volte dalla stessa parte
			var a := 1.05 * k + p.y
			_timbro(dati, largo, 2, (p - da + Vector2(cos(a), sin(a)) * 1.45) * 2.0, 0.4, 1.6 + 1.3 * absf(sin(k * 2.3 + p.y)), 0.9)
	for p: Vector2 in _accesi_:                                 # (nella sala del boss niente brucia: lì il blu è la cera molle attorno a chi arde)
		_timbro(dati, largo, 2, (p - da) * 2.0, 0.4, 3.4, 1.0)
	var rng := RandomNumberGenerator.new()
	for s: Dictionary in c._stanze:
		var tipo := String(s.tipo)
		if tipo in ["ponte", "passerella"]:
			continue
		var r := Rect2(float(s.r[0]), float(s.r[1]), float(s.r[2]) - float(s.r[0]), float(s.r[3]) - float(s.r[1]))
		_sentieri(c, s, r, dati, da, largo)
		var ala := _ala(c, s)
		if tipo in ["ingresso", "sala", "bivio", "boss"] and TOMBE.has(ala):
			rng.seed = hash(String(s.id)) + 11
			_tombe(c, s, r, float(TOMBE[ala]), rng, dati, da, largo)
	var mappa := ImageTexture.create_from_image(Image.create_from_data(largo, alto, false, Image.FORMAT_RGBA8, dati))
	var figure := load("res://texture/sale_cripta_tombe.png") as Texture2D
	var lago := load("res://texture/sale_cripta_cera.png") as Texture2D
	for k in c._mat_ala:
		var pav: ShaderMaterial = c._mat_ala[k].pav
		pav.set_shader_parameter("tracce", mappa)
		pav.set_shader_parameter("tombe", figure)
		pav.set_shader_parameter("lago", lago)


## Una macchia tonda in una mappa (tutto in caselle): piena fino a `pieno`, poi sfuma fino a `fino`.
func _timbro(dati: PackedByteArray, largo: int, canale: int, p: Vector2, pieno: float, fino: float, forza: float) -> void:
	var alto := dati.size() / (largo * 4)
	for j in range(maxi(int(p.y - fino), 0), mini(int(p.y + fino) + 1, alto)):
		for i in range(maxi(int(p.x - fino), 0), mini(int(p.x + fino) + 1, largo)):
			var d := Vector2(i + 0.5 - p.x, j + 0.5 - p.y).length()
			if d < fino:
				var k := (j * largo + i) * 4 + canale
				var v := int(255.0 * forza * clampf((fino - d) / (fino - pieno), 0.0, 1.0))
				if v > dati[k]:
					dati[k] = v


## I sentieri di una sala: dalla porta da cui si arriva a ognuna delle altre (o a quello per cui ci si viene), larghi due passi, e girano attorno a ciò che sta in mezzo.
func _sentieri(c: Cripta, s: Dictionary, r: Rect2, dati: PackedByteArray, da: Vector2, largo: int) -> void:
	var porte: Array = []                                       # [dove, verso dentro]
	for q: Dictionary in c._stanze:
		if q == s:
			continue
		var ov := c._sovrapposizione(s.r, q.r)
		if ov.is_empty():
			continue
		var p := Vector2((ov[0] + ov[2]) * 0.5, (ov[1] + ov[3]) * 0.5)
		var orli := [p.x - r.position.x, r.end.x - p.x, p.y - r.position.y, r.end.y - p.y]
		var k := orli.find(orli.min())
		porte.append([p, [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][k]])
	if porte.is_empty():
		return
	porte.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	match String(s.tipo):
		"ingresso": porte.push_front([Vector2(r.get_center().x, r.position.y + 0.5), Vector2(0, 1)])
		"tesoro": porte.append([Vector2(float(c.composta.tesoro.x), float(c.composta.tesoro.z)) + Vector2(1.6, 0.6), Vector2(1, 0.2).normalized()])
		"boss": porte.append([Vector2(float(c.composta.boss.x), float(c.composta.boss.z) - 7.0), Vector2(0, -1)])
	var mezzo := r.get_center()
	var ingombro := 0.0
	for v: Array in _centri:
		if (v[0] as Vector2).distance_to(mezzo) < 1.0:
			ingombro = float(v[1]) + 1.3
	for k in range(1, porte.size()):
		var a: Vector2 = porte[0][0]
		var b: Vector2 = porte[k][0]
		var tira := a.distance_to(b) * 0.36
		var a1: Vector2 = a + porte[0][1] * tira
		var b1: Vector2 = b + porte[k][1] * tira
		var quanti := maxi(3, int(a.distance_to(b) * 1.25))
		var lato := 0.0
		for i in range(quanti + 1):
			var p := a.bezier_interpolate(a1, b1, b, float(i) / quanti)
			var fuori := p - mezzo
			if fuori.length() < ingombro:                       # c'è qualcosa in mezzo: ci si gira attorno, sempre dalla stessa parte
				if lato == 0.0:
					lato = 1.0 if (int(mezzo.x + mezzo.y) + k) % 2 == 0 else -1.0
				var per := (b - a).normalized().orthogonal() * lato
				p = mezzo + (b - a).normalized() * fuori.dot((b - a).normalized()) + per * sqrt(maxf(0.0, ingombro * ingombro - pow(fuori.dot((b - a).normalized()), 2.0)))
			_timbro(dati, largo, 0, (p - da) * 2.0 + Vector2(sin(i * 1.7), cos(i * 2.3)) * 0.35, 1.2, 3.7, 1.0)


## Le lastre di chi dorme sotto il pavimento: al più una ogni sei (un riquadro di tre per due), mai sotto una colonna o sotto quello che sta in mezzo alla sala; la testa quasi sempre dalla parte
## opposta a quella da cui si arriva.
func _tombe(c: Cripta, s: Dictionary, r: Rect2, quante: float, rng: RandomNumberGenerator, dati: PackedByteArray, da: Vector2, largo: int) -> void:
	var pav := c._rett_pavimento(s)
	var mezzo := Vector2((pav[0] + pav[2]) * 0.5, (pav[1] + pav[3]) * 0.5)
	var nx := int(ceil(r.size.x * 0.5 / LASTRA))
	var nz := int(ceil(r.size.y * 0.5 / LASTRA))
	var ultima := -1
	for j in range(-nz - (nz % 2), nz, 2):
		for i in range(-nx - (nx % 3), nx, 3):
			var girata := (i / 3 + j / 2) % 2 != 0
			for prova in 4:
				var casa := Vector2(i + (rng.randi() % 3), j + (rng.randi() % 2))
				var p := mezzo + (casa + Vector2(0.5, 0.5)) * LASTRA
				var libera := r.grow(-1.45).has_point(p) and rng.randf() < quante
				for o: Array in c._ostacoli:
					if maxf(absf(p.x - float(o[0])), absf(p.y - float(o[1]))) < float(o[2]) + 0.95:
						libera = false
				for v: Array in _centri:
					if maxf(absf(p.x - v[0].x), absf(p.y - v[0].y)) < float(v[1]) + 1.2:
						libera = false
				if not libera:
					continue
				var quale := rng.randi() % 4
				if quale == ultima:
					quale = (quale + 1) % 4
				ultima = quale
				var giro := 0 if rng.randf() < 0.90 else (1 if girata else 3)
				var k := Vector2i(((p - da) * 2.0).round())
				for v: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i.ZERO]:      # quattro caselle attorno al centro: quale di loro lo tenga lo decide l'arrotondamento
					dati[((k.y + v.y) * largo + k.x + v.x) * 4 + 3] = 1 + quale + 4 * giro
				break


# ------------------------------------------------------------------ i muri
func _ala(c: Cripta, s: Dictionary) -> String:
	return c._chiave_tema(s)


func _di_che(ala: String) -> String:
	return ala if ala != "" else "comune"


## Il bagliore attorno ai lumi di un pezzo già messo.
func _bagliori(c: Cripta, nome: String, dove: Transform3D, colore: Color, largo := 1.5, forza := 0.30) -> void:
	for l: Vector4 in SaleCriptaLumi.LUMI.get(nome, []):
		c._aloni_su.append([Transform3D(Basis().scaled(Vector3.ONE * largo), dove * Vector3(l.x, l.y, l.z)), Color(colore.r, colore.g, colore.b, forza)])


## Un pezzo col suo lume: lui, le fiammelle, il bagliore.
func _acceso(c: Cripta, nome: String, di_che: String, dove: Transform3D, lume: Color, largo := 1.5, forza := 0.22, stanza := "") -> void:
	metti(c, nome, di_che, dove, stanza, Color(lume.r, lume.g, lume.b, 0.0))
	_lumini(c, nome, dove, lume)
	_bagliori(c, nome, dove, lume, largo, forza)


## Un pezzo che si muove, o che ce n'è uno solo: una mesh da sola dentro `genitore`.
func _solo(nome: String, di_che: String, genitore: Node3D, dove: Transform3D, q: MeshInstance3D = null) -> MeshInstance3D:
	if q == null:
		q = MeshInstance3D.new()
	q.name = nome
	q.mesh = forma(nome)
	q.material_override = materia(di_che + "@" + nome)
	q.transform = dove
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.visibility_range_end = Cripta.VISTA
	genitore.add_child(q, true)
	return q


## Le fiammelle sugli stoppini di un pezzo già messo: solo la fiamma, senza alone (sono centinaia).
func _lumini(c: Cripta, nome: String, dove: Transform3D, colore: Color) -> void:
	var s := clampf(dove.basis.get_scale().x, 0.8, 2.4)
	for f: Vector4 in SaleCriptaLumi.FIAMME.get(nome, []):
		var alta := clampf(0.14 + f.w * 1.75, 0.17, 0.50) * s
		c._fiamme.append([Transform3D(Basis().scaled(Vector3(alta * 0.75, alta, alta * 0.75)), dove * Vector3(f.x, f.y, f.z) + Vector3(0, alta * 0.42, 0)), colore])


## Un rettangolo di muro liscio, da `da` a `a_` lungo il muro e da `y1` a `y2`.
func _liscio(c: Cripta, t: Dictionary, di_che: String, da: float, a_: float, y1: float, y2: float, faccia := FACCIA) -> void:
	if a_ - da < 0.02:
		return
	metti(c, "lastra", di_che, Sale.a(c._pm(t, (da + a_) * 0.5, faccia - 0.45, (y1 + y2) * 0.5), c._yaw_muro(t), Vector3(a_ - da, y2 - y1, 0.9)))


## Quanto un muro va oltre la sua fine: fin dentro l'angolo dove c'è un angolo, a filo dell'altra faccia dove comincia un passaggio (sennò sporge come una quinta nera davanti al varco, e copre
## chi ci dorme accanto).
func _oltre(c: Cripta, t: Dictionary, verso: float) -> float:
	var p := c._pm(t, verso * (float(t.lung) * 0.5 + 0.25), 0.5, 0.0)
	for s: Dictionary in c._stanze:
		if p.x > float(s.r[0]) and p.x < float(s.r[2]) and p.z > float(s.r[1]) and p.z < float(s.r[3]):
			return FACCIA - 0.02
	return 0.45


func muro(c: Cripta, t: Dictionary) -> bool:
	if forma("lastra") == null:
		return false
	var L: float = t.lung
	var H: float = c._T.alt
	var s: Dictionary = t.stanza
	var ala := _ala(c, s)
	var m := _di_che(ala)
	var yaw := c._yaw_muro(t)
	var lume: Color = materie[m].lume
	_muri.append(t)
	var qua := -L * 0.5 - _oltre(c, t, -1.0)
	var la := L * 0.5 + _oltre(c, t, 1.0)
	_liscio(c, t, m, qua, la, ALTO, H)
	# la cornice corre su tutto il muro: moduli di tre metri stirati quel tanto che basta
	var nc := maxi(1, int(round(L / 3.0)))
	for k in range(nc):
		metti(c, "cornice", m, Sale.a(c._pm(t, -L * 0.5 + (k + 0.5) * L / nc, 0.0, ALTO), yaw, Vector3(L / nc / 3.0, 1.0, 1.0)))
	var n := maxi(1, int(round((L - 0.8) / CAMPATA))) if L >= 4.0 else 0
	if n == 0:
		_liscio(c, t, m, qua, la, 0.0, ALTO)
		return true
	var larga := (L - 0.8) / n
	var da := qua
	# dove il muro lascia il posto a qualcos'altro: il gigante in fondo all'ultima sala, il portone in quella da cui si entra
	var libero := 0.0
	if t.oriz and String(s.get("tipo", "")) == "boss" and t.n.y < 0.0:
		libero = 6.4
	elif t.oriz and String(s.get("tipo", "")) == "ingresso" and t.n.y > 0.0:
		libero = 3.0
	var chiuso := func(al: float, largo: float) -> bool:         # dove la strada è chiusa questa settimana sta la cera (`frana`)
		var q := c._pm(t, al, 0.0, 0.0)
		for f: Dictionary in c.composta.frane:
			if Vector2(q.x - float(f.x), q.z - float(f.z)).length() < float(f.w) * 0.5 + largo:
				return true
		return false
	var dispari := int(absf(t.c.x + t.c.y))
	for k in range(n + 1):
		var ap := -L * 0.5 + 0.4 + larga * k
		if c._davanti_porta(t, ap) or absf(ap) < libero or chiuso.call(ap, 0.4):
			continue
		var qui := Sale.a(c._pm(t, ap, 0.0, 0.0), yaw)
		var gru := (k + dispari) % 2 == 1 and k > 0 and k < n
		var quale := "lesena_c" if gru else ("lesena_a" if (k + dispari) % 4 < 2 else "lesena_b")
		metti(c, quale, m, qui)
		_lumini(c, quale, qui, lume)
		_bagliori(c, quale, qui, lume, 1.3, 0.24)
		if gru:                                                 # la torcia: la gru di bronzo che dorme col fuoco sulla schiena, girata una volta di qua e una di là
			var sua := qui * Sale.a(GRU, PI * float((k / 2) % 2))
			metti(c, "gru", m, sua)
			c._fiamma(sua * Vector3(-0.06, 1.00, 0.05), lume, 0.72, 0.0)
			c._luce(c._pm(t, ap, 1.0, 3.7), lume.lerp(Color.WHITE, 0.15), 2.4, 7.0)
		var mucchio := qui * Sale.a(Vector3(0.86 if (k * 7 + dispari) % 3 else -0.86, 0.0, 0.52), 0.7 * float(k))
		if absf(ap) < L * 0.5 - 1.6 and not chiuso.call(ap, 1.6) and not c._davanti_porta(t, ap + 0.86) and not c._davanti_porta(t, ap - 0.86):
			var ceri: String = ["ceri_a", "ceri_b", "ceri_c"][(k + dispari) % 3]
			metti(c, ceri, m, mucchio)
			_lumini(c, ceri, mucchio, lume)
	var scelte: Array = NICCHIE[ala]
	for k in range(n):
		var al := -L * 0.5 + 0.4 + larga * (k + 0.5)
		if c._davanti_porta(t, al) or absf(al) < libero or chiuso.call(al, 1.6):
			continue
		_liscio(c, t, m, da, al - MEZZO + 0.05, 0.0, ALTO, FACCIA - 0.006)        # (sotto l'orlo del pezzo scolpito: a filo, da vicino restava una fessura)
		da = al + MEZZO - 0.05
		var quale: String = scelte[_giro % scelte.size()]
		_giro += 1
		if ala == "centro" and _manca and n > 1 and k == n - 1 and String(s.get("tipo", "")) == "sala":
			quale = "vuota"
			_manca = false
		var qui := Sale.a(c._pm(t, al, 0.0, 0.0), yaw)
		metti(c, quale, m, qui)
		_lumini(c, quale, qui, lume)
		_bagliori(c, quale, qui, lume, 1.5, 0.22 if SaleCriptaLumi.LUMI.get(quale, []).size() < 3 else 0.12)
		c._luce(c._pm(t, al, 1.3, 0.9), lume.lerp(Color.WHITE, 0.2), 1.3, 4.2)          # il lume che cade sul pavimento
		if ala in ["", "ovest", "boss"] and (_giro * 5 + dispari) % 3 == 0:             # una nicchia ogni tre: la cera è uscita, e se n'è andata per la sala
			var parte := al + 0.9 * sin(_giro * 2.1)
			var lunga := 1.3 + 1.2 * absf(sin(_giro * 1.3 + 0.4))
			var piede := c._pm(t, parte, 0.1, 0.0)
			var punta := c._pm(t, parte + 0.55 * sin(_giro * 3.7), lunga, 0.0)
			_lingue.append([Vector2(piede.x, piede.z), Vector2(punta.x, punta.z), 0.34 + 0.12 * absf(sin(_giro * 0.7)), 0.16 * sin(_giro * 5.1)])
	_liscio(c, t, m, da, la, 0.0, ALTO, FACCIA - 0.006)
	return true


# ------------------------------------------------------------------ i varchi
## In chiave un volto che dorme, coi capelli di cera che corrono sull'architrave; dove il varco porta un segno, ai lati due portieri che si sono addormentati col lume in mano, nel colore
## dell'ala che si apre lì.
func varco(c: Cripta, t: Dictionary, che: Dictionary) -> bool:
	if forma("chiave") == null:
		return false
	var larg: float = che.larg
	var alto: float = che.alto
	var H: float = c._T.alt
	var colore: Color = che.colore
	var tema: String = _ala(c, che.entra)
	var m := _di_che(tema if tema != "" else _ala(c, che.sala))
	var yaw := c._yaw_muro(t)
	var segno := colore.a > 0.0
	var lume: Color = colore.lerp(Color(1.0, 0.95, 0.86), 0.48) if segno else (materie[m].lume as Color)      # (più acceso, l'alabastro del volto parrebbe carne)
	lume.a = 0.0
	if che.su_parapetto:
		return false
	if che.sul_vuoto and larg > 7.0:
		return true
	_liscio(c, t, m, -larg * 0.5 - 0.45, larg * 0.5 + 0.45, alto, H, 0.12)
	var su := alto - 4.6                                       # il varco del boss è più alto: tutto sale
	var grande := 1.18 if che.boss else 1.0
	var testa := "chiave_aperta" if che.boss and forma("chiave_aperta") != null else "chiave"
	for verso: float in [0.0, 1.0]:
		var giro := yaw + PI * verso
		var q := c._pm(t, 0.0, -0.75 * verso + (0.34 * (1.0 - 2.0 * verso) if che.boss else 0.0), su - 4.5 * (grande - 1.0))      # (quella più grande arriva sopra il filo del muro, dove comincia la volta: sta più in fuori)
		metti(c, testa, m, Sale.a(q, giro, grande), "", lume)
		var guarda: Vector2 = t.n * (1.0 - 2.0 * verso)
		_volti.append([Vector2(q.x, q.z), guarda, 1.7, 13.0])
		metti(c, "ciocche", m, Sale.a(c._pm(t, 0.0, -0.75 * verso, su), giro, Vector3((larg + 0.0) / 6.0, 1.0, 1.0)), "", lume)
	if not segno:
		return true
	for lato: float in [-1.0, 1.0]:
		var al := lato * (larg * 0.5 + 0.82)
		var qui := Sale.a(c._pm(t, al, 0.10, 0.0), yaw - lato * 0.22, 1.12 if che.boss else 1.0)
		var chi := "portiere_a" if lato < 0.0 else "portiere_b"
		metti(c, chi, m, qui, "", lume)
		_bagliori(c, chi, qui, lume, 1.9, 0.34)
	c._luce(c._pm(t, 0, 2.4, 3.0), colore.lerp(Color.WHITE, 0.25), 3.4 if che.boss else 2.6, 12.0 if che.boss else 9.0)
	return true


# ------------------------------------------------------------------ le sale
## Il portone da cui si è entrati, chiuso alle spalle: un volto di bronzo sulla fessura, che dorme con la guancia sulla lanterna che fa da serratura; ai lati due guardiani.
func ingresso(c: Cripta, s: Dictionary, _root: Node3D) -> bool:
	if forma("portone") == null or forma("guardiano") == null:
		return false
	var cx := (float(s.r[0]) + float(s.r[2])) * 0.5
	var z1 := float(s.r[1])
	var lume: Color = materie.comune.lume
	var porta := Sale.a(Vector3(cx, 0.0, z1 + 0.26))
	metti(c, "portone", "comune", porta)
	_bagliori(c, "portone", porta, lume, 1.8, 0.30)
	_lumini(c, "portone", porta, lume)
	for lato: float in [-1.0, 1.0]:
		var qui := Sale.a(Vector3(cx + lato * 3.25, 0.0, z1 + 0.95), -lato * 0.18)
		metti(c, "guardiano", "comune", qui)
		_bagliori(c, "guardiano", qui, lume, 1.6, 0.26)
	c._luce(Vector3(cx, 2.2, z1 + 2.4), lume.lerp(Color.WHITE, 0.2), 2.0, 7.0)
	return true


## Nella sala dove si sceglie la strada c'era un cerchio di luce per terra: adesso c'è la conca dei sette ceri (`_a_terra`).
func bivio(_c: Cripta, _s: Dictionary, _root: Node3D) -> bool:
	return forma("conca") != null


## L'ultima: il gigante di bronzo affogato nella cera, l'unico con gli occhi aperti; l'aureola da cui scendono le catene; i gradoni sommersi e i ceri di mille anni. Le lanterne nell'aria,
## il fascio viola e la luce del Custode restano dov'erano.
func sala_boss(c: Cripta, s: Dictionary, _root: Node3D) -> bool:
	if forma("gigante") == null or forma("aureola") == null or forma("gradoni") == null:
		return false
	var cx := (float(s.r[0]) + float(s.r[2])) * 0.5
	var z2 := float(s.r[3])
	var H: float = c._T.alt
	var col: Color = c._T.boss
	var b := Vector3(float(c.composta.boss.x), 0.0, float(c.composta.boss.z))
	var caldo := Color(1.0, 0.84, 0.60)
	var fondo := Vector3(cx, 0.0, z2)
	var gig := Sale.a(fondo, PI, UNO)
	var cerchio := Sale.a(fondo + Vector3(0.0, 1.86 * UNO, -0.07 * UNO), PI, UNO)
	metti(c, "gigante", "boss", gig, "", caldo)
	_volti.append([Vector2(fondo.x, fondo.z - 2.0), Vector2(0.0, -1.0), 3.0, 30.0])
	metti(c, "aureola", "boss", cerchio)
	metti(c, "gradoni", "boss", Sale.a(fondo, PI))
	_lumini(c, "gigante", gig, caldo)
	_lumini(c, "aureola", cerchio, materie.boss.lume)
	for o: Vector4 in SaleCriptaLumi.OCCHI.get("gigante", []):                       # gli occhi: si vedono dalla porta
		c._aloni_su.append([Transform3D(Basis().scaled(Vector3.ONE * 1.9), gig * Vector3(o.x, o.y, o.z + 0.04)), Color(1.0, 0.66, 0.32, 0.20)])
	c._aloni_su.append([Transform3D(Basis().scaled(Vector3(15.0, 15.0, 15.0)), fondo + Vector3(0.0, 9.0, -0.6)), Color(col.r, col.g, col.b, 0.22)])
	var prima: Vector4 = SaleCriptaLumi.LUMI["gigante"][0]                           # la lanterna che regge
	var lanterna := gig * Vector3(prima.x, prima.y, prima.z)
	c._aloni_su.append([Transform3D(Basis().scaled(Vector3.ONE * 7.0), lanterna), Color(caldo.r, caldo.g, caldo.b, 0.30)])
	c._luce(lanterna + Vector3(0.0, 0.6, -2.2), caldo, 4.5, 14.0)
	c._luce(b + Vector3(0.0, 5.0, 0.0), col, 3.4, 20.0)                              # (di meno di prima: la cera del pavimento deve restare avorio)
	c._luce(fondo + Vector3(0.0, 9.5, -5.0), col.lightened(0.35), 3.2, 11.0)
	# i ceri sulle terrazze, e due gruppi più grandi dove stavano i bracieri
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for giro: Array in [[8.9, 1.15, 0.41, 3.9, 9], [6.9, 0.95, 0.81, 3.3, 7]]:         # (mezza lunghezza dove stanno, distanza dall'orlo, altezza, centro, quanti)
		for i in range(int(giro[4])):
			var u := (float(i) + rng.randf_range(0.2, 0.8)) / float(giro[4]) * 2.0 - 1.0
			var x := u * float(giro[0])
			if absf(x) < 1.7:
				continue
			var avanti := float(giro[3]) + (3.45 if float(giro[2]) < 0.5 else 2.65) * sqrt(maxf(0.0, 1.0 - pow(maxf(absf(x) - (6.55 if float(giro[2]) < 0.5 else 5.35), 0.0) / (3.45 if float(giro[2]) < 0.5 else 2.65), 2.0))) - float(giro[1]) * rng.randf_range(0.45, 0.75)
			_mucchio(c, fondo + Vector3(x, float(giro[2]), -avanti), rng, caldo, rng.randf_range(0.9, 1.35))
	for lato: float in [-1.0, 1.0]:
		var dove := fondo + Vector3(lato * 7.0, 0.40, -4.6)
		for i in range(4):
			_mucchio(c, dove + Vector3(cos(i * 1.7) * 0.62, 0.0, sin(i * 1.7) * 0.55), rng, caldo, 1.5 - 0.12 * i, "ceri_c" if i < 2 else "")
		c._luce(dove + Vector3(0.0, 2.6, -0.8), caldo, 3.0, 9.0)
		c._aloni_su.append([Transform3D(Basis().scaled(Vector3.ONE * 4.5), dove + Vector3(0.0, 1.7, 0.0)), Color(caldo.r, caldo.g, caldo.b, 0.22)])
	# nel lago di cera, quello che resta dei ceri che ci sono affogati: qualcuno arde ancora
	if forma("mozziconi_a") != null:
		for k in 34:
			var a := 2.39996 * k + rng.randf_range(-0.3, 0.3)
			var dove := Sale.a(b + Vector3(sin(a), 0.0, cos(a)) * (2.6 + 7.6 * sqrt((k + 0.5) / 34.0) + rng.randf_range(-0.5, 0.5)), rng.randf() * TAU, rng.randf_range(1.15, 1.75))
			var quale := "mozziconi_a" if k % 3 == 0 else "mozziconi_b"
			metti(c, quale, "boss", dove, "", caldo)
			_lumini(c, quale, dove, caldo)
			if k % 3 == 0:
				_bagliori(c, quale, dove, caldo, 1.0, 0.16)
				_accesi_.append(Vector2(dove.origin.x, dove.origin.z))
	# un cerchio di lanterne sopra il centro della sala, e il fascio; nessuna davanti al volto
	for k in 20:
		var a := TAU * k / 20.0
		if k >= 4 and k <= 6:
			continue
		var p := Vector3(b.x + cos(a) * 10.5, 5.6 + sin(a * 3.0) * 0.4, b.z + sin(a) * 10.5)
		c._lanterne.append([Transform3D(Basis().scaled(Vector3(0.45, 0.62, 0.45)), p), Color(col.r, col.g, col.b, 1.0)])
		c._fili.append([Transform3D(Basis().scaled(Vector3(0.015, 6.0, 0.015)), p + Vector3(0, 3.3, 0)), Color(0.2, 0.18, 0.2)])
	return true


## Un mucchio di ceri accesi, a caso fra i tre che ci sono.
func _mucchio(c: Cripta, p: Vector3, rng: RandomNumberGenerator, colore: Color, grande := 1.0, quale := "") -> void:
	var nome: String = quale if quale != "" else ["ceri_a", "ceri_b", "ceri_c"][rng.randi() % 3]
	var dove := Sale.a(p, rng.randf() * TAU, grande)
	metti(c, nome, "boss", dove, "", colore)
	_lumini(c, nome, dove, colore)


# ------------------------------------------------------------------ la volta
## Una costola di pietra ogni otto metri circa, fra l'una e l'altra la pelle murata a corsi, alle estremità le lunette; dalle costole pendono catene con le lanterne spente (campane dai guardiani,
## radici nelle catacombe). Non c'è una luce in più: la rischiara da sotto la mappa `chiarore`, come il pavimento, e un filo freddo corre sugli spigoli delle costole: dice dove sono e quanto è alta.
## Nelle sale grandi due pietre sono cadute, e di lì entra l'unico raggio della sala.
func volta(c: Cripta, s: Dictionary, rng: RandomNumberGenerator) -> bool:
	if forma("costola") == null or forma("vela") == null:
		return false
	var tipo := String(s.tipo)
	if tipo in ["ponte", "passerella"]:
		return _sull_abisso(c, s, rng)
	if tipo == "boss":
		return _cupola(c, s)
	var ala := _ala(c, s)
	var m := _di_che(ala)
	var H: float = c._T.alt
	var da := Vector2(float(s.r[0]), float(s.r[1]))
	var misura := Vector2(float(s.r[2]), float(s.r[3])) - da
	var lungo_x := misura.x > misura.y + 0.5                   # la sala è lunga in x: le costole la attraversano in z
	var campo := misura.y if lungo_x else misura.x
	var lunga := misura.x if lungo_x else misura.y
	var stretta := campo < 10.0
	var alza := clampf(campo * 0.2, 1.4, 3.6)
	var quante := maxi(1, roundi(lunga / PASSO_VOLTA))
	var passo := lunga / quante
	var qui := Transform3D(Basis(Vector3.UP, PI * 0.5 if lungo_x else 0.0), Vector3(da.x, H, da.y + campo * 0.5) if lungo_x else Vector3(da.x + campo * 0.5, H, da.y))      # x di traverso, z per il lungo
	var stira := Vector3(campo / CAMPO.x, alza / CAMPO.y, 1.0)
	var stira_c := Vector3(campo / CAMPO_C.x, alza / CAMPO_C.y, 1.0)
	for i in range(quante):
		metti(c, "costola_c" if stretta else "costola", m, qui * Sale.a(Vector3(0.0, 0.0, (i + 0.5) * passo), 0.0, stira_c if stretta else stira))
	var rotta := -1                                             # fra quali costole manca un pezzo di volta
	if not stretta and ala in ["", "ovest", "centro"] and forma("buco") != null and forma("vela_rotta") != null:
		rotta = 1 if tipo == "bivio" else quante / 2 if lungo_x and quante > 3 else (quante + 1) / 2
	var di_qua := 1.0 if int(absf(float(s.r[0]) + float(s.r[1]))) % 2 == 0 else -1.0      # il buco sta da una parte, mai in mezzo: il raggio non deve coprire il volto sopra il varco
	for i in range(quante + 1):
		var z0 := maxf(0.0, (i - 0.5) * passo)
		var z1 := minf(lunga, (i + 0.5) * passo)
		metti(c, "vela_rotta" if i == rotta else "vela", m, qui * Sale.a(Vector3(0.0, 0.0, (z0 + z1) * 0.5), PI if i == rotta and di_qua < 0.0 else 0.0, stira * Vector3(1.0, 1.0, (z1 - z0) / PASSO_VOLTA)))
	for i in range(2):
		metti(c, "lunetta", m, qui * Sale.a(Vector3(0.0, 0.0, 0.02 if i == 0 else lunga - 0.02), PI * i, stira))
	if rotta >= 0:
		var u := 1.0 - BUCO / (CAMPO.x * 0.5)
		var qua := Vector3(di_qua * BUCO * stira.x, alza * (pow(u, 0.62) + 0.10), rotta * passo)
		var pende := atan(0.62 * alza / (campo * 0.5) * pow(u, -0.38)) * -di_qua
		var dove := qui * qua
		var freddo: Color = (c._T.fascio as Color).lerp(materie[m].lume, 0.22)
		metti(c, "buco", m, Transform3D(qui.basis * Basis(Vector3(0, 0, 1), pende) * Basis(Vector3.UP, 1.3 * float(s.r[0])), dove), "", Color(freddo.r, freddo.g, freddo.b, 0.0))
		_raggi.append([Transform3D(Basis().scaled(Vector3(5.4, dove.y, 1.0)), Vector3(dove.x, dove.y * 0.5, dove.z)), Color(freddo.r, freddo.g, freddo.b, 1.0)])
		_pozze.append([dove, freddo, 0.85, 4.6])
	# quello che pende: mai due volte la stessa cosa accanto, a quote diverse
	var cose: Array = {"ovest": ["radice_volta", "catena_b"], "centro": ["catena_c", "catena_a"]}.get(ala, ["catena_a", "catena_b"])
	for i in range(quante):
		for lato in ([0.0] if stretta else [-1.0, 1.0]):
			if not stretta and rng.randf() < 0.25:
				continue
			var fuori: float = lato * campo * rng.randf_range(0.19, 0.34)
			if stretta:                                         # nei corridoi pende da un lato, e lontano dalle due porte: in fondo c'è un volto
				fuori = campo * (0.30 if (i / 2) % 2 == 0 else -0.30)
				if quante > 1 and (i == 0 or i == quante - 1):
					continue
			var alto := alza * pow(1.0 - absf(fuori) / (campo * 0.5), 0.62) - 0.30
			metti(c, cose[(i + (1 if lato > 0.0 else 0)) % cose.size()], m, qui * Sale.a(Vector3(fuori, alto, (i + 0.5) * passo), rng.randf() * TAU, rng.randf_range(0.88, 1.10)))
	return true


## Sopra l'abisso la volta è crollata: restano le costole da una sponda all'altra, e le lanterne spente che ci pendevano.
func _sull_abisso(c: Cripta, s: Dictionary, rng: RandomNumberGenerator) -> bool:
	var m := _di_che(_ala(c, s))
	var mezzo := Vector2((float(s.r[0]) + float(s.r[2])) * 0.5, (float(s.r[1]) + float(s.r[3])) * 0.5)
	for v in c.composta.vuoti:
		if mezzo.x < float(v[0]) or mezzo.x > float(v[2]) or mezzo.y < float(v[1]) or mezzo.y > float(v[3]):
			continue
		var campo := float(v[2]) - float(v[0])
		var lunga := float(v[3]) - float(v[1])
		var alza := campo * 0.24
		var qui := Transform3D(Basis(), Vector3((float(v[0]) + float(v[2])) * 0.5, c._T.alt, float(v[1])))
		# le due pareti: scaffali tagliati nella roccia, con le lanterne di chi non è più venuto a riprenderle. Scendono finché si vede, e ogni fila è più vuota
		if forma("scaffale_pozzo") != null:
			var largo := 5.75
			for lato: float in [-1.0, 1.0]:
				for giu in 3:
					var n := int(lunga / largo) - (1 if giu == 1 else 0)
					for k in range(n):
						var z := float(v[1]) + lunga * 0.5 + (k - (n - 1) * 0.5) * largo
						metti(c, "scaffale_pozzo", m, Sale.a(Vector3(float(v[0] if lato < 0.0 else v[2]) - lato * 0.02, -0.3 - 5.5 * giu, z), -lato * PI * 0.5), "", Color(1.0, 0.80, 0.52, 0.0).lerp(Color(0.62, 0.66, 1.0, 0.0), 0.30 * giu))
		for i in 3:
			var z := lunga * (0.16 + 0.34 * i)
			metti(c, "costola", m, qui * Sale.a(Vector3(0.0, 0.0, z), 0.0, Vector3(campo / CAMPO.x, alza / CAMPO.y, 1.25)))
			for lato in [-1.0, 1.0]:
				var fuori: float = lato * campo * rng.randf_range(0.17, 0.30)
				metti(c, "catena_a" if (i + (1 if lato > 0.0 else 0)) % 2 == 0 else "catena_b", m, qui * Sale.a(Vector3(fuori, alza * pow(1.0 - absf(fuori) / (campo * 0.5), 0.62) - 0.30, z), rng.randf() * TAU, rng.randf_range(1.2, 1.7)))
	return true


## Nell'ultima sala la volta è una cupola: dieci costole che partono dai muri e si chiudono in un anello, venti metri più su, sopra lo stoppino. Nessuna passa davanti al gigante.
func _cupola(c: Cripta, s: Dictionary) -> bool:
	if forma("costola_alta") == null or forma("anello_volta") == null:
		return false
	var H: float = c._T.alt
	var b := Vector3(float(c.composta.boss.x), H, float(c.composta.boss.z))
	var col: Color = c._T.boss
	for k in 10:
		var a := deg_to_rad(18.0 + 36.0 * k)
		var v := Vector2(sin(a), cos(a))
		var fino := INF
		for asse in 2:
			if absf(v[asse]) > 0.01:
				var muro_ := float(s.r[asse + 2]) if v[asse] > 0.0 else float(s.r[asse])
				fino = minf(fino, (muro_ - (b.x if asse == 0 else b.z)) / v[asse])
		var sua := Sale.a(b, a - PI * 0.5, Vector3(fino / CAMPO_B.x, 1.0, 1.0))
		metti(c, "costola_alta", "boss", sua)
		if k % 2 == 1:
			metti(c, "catena_a" if k % 4 == 1 else "catena_b", "boss", Sale.a(sua * Vector3(12.0 if k % 4 == 1 else 14.5, 10.3 if k % 4 == 1 else 8.4, 0.0), a, 1.6))
		var fiamma := Color(1.0, 0.74, 0.42)                    # e su per le costole, i ceri: quando si alza la testa si capisce quanto è alta
		for i in 16:
			var u := 0.045 + 0.052 * i
			var qui := sua * Vector3(_su_per(u).x, _su_per(u).y - 0.20, 0.0) + Basis(Vector3.UP, a - PI * 0.5) * Vector3(0.0, 0.0, 0.50 if i % 2 == 0 else -0.50)
			var alta := 0.46 - 0.10 * absf(sin(i * 2.7 + k))
			c._fiamme.append([Transform3D(Basis().scaled(Vector3(alta * 0.75, alta, alta * 0.75)), qui), fiamma])
			c._aloni_su.append([Transform3D(Basis().scaled(Vector3.ONE * 1.5), qui), Color(fiamma.r, fiamma.g, fiamma.b, 0.20)])
	_spicchi(c, s, b)
	metti(c, "anello_volta", "boss", Sale.a(b + Vector3(0.0, CAMPO_B.y, 0.0)))
	_raggi.append([Transform3D(Basis().scaled(Vector3(10.0, H + CAMPO_B.y, 1.0)), Vector3(b.x, (H + CAMPO_B.y) * 0.5, b.z)), Color(col.r, col.g, col.b, 1.15)])
	return true


## La curva di una costola della cupola (la stessa di `costola_alta` in sale_cripta_volte.py): da uno all'anello, quanto è lontana dal mezzo e quanto è alta.
static func _su_per(u: float) -> Vector2:
	return Vector2(CAMPO_B.x - (CAMPO_B.x - 2.3) * pow(u, 1.55), CAMPO_B.y * (1.0 - pow(1.0 - u, 1.9)))


## La pelle della cupola, fra una costola e l'altra: murata a corsi che girano. Si costruisce qui, perché la sala è un rettangolo e ogni spicchio ha la sua larghezza.
func _spicchi(c: Cripta, s: Dictionary, b: Vector3) -> void:
	const GIRO := 60
	const SU := 12
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in range(GIRO + 1):
		var a := PI + TAU * i / GIRO                                      # (la giunta sta sopra la porta, alle spalle di chi entra)
		var v := Vector2(sin(a), cos(a))
		var fino := INF
		for asse in 2:
			if absf(v[asse]) > 0.01:
				fino = minf(fino, ((float(s.r[asse + 2]) if v[asse] > 0.0 else float(s.r[asse])) - (b.x if asse == 0 else b.z)) / v[asse])
		var gonfia := absf(sin((a - deg_to_rad(18.0)) * 5.0))             # fra due costole la pelle è più in fuori
		var lungo := 0.0
		var prima := Vector2.ZERO
		for j in range(SU + 1):
			var q := _su_per(float(j) / SU)
			q = Vector2(q.x * fino / CAMPO_B.x + 0.25, q.y + 0.25 + 0.75 * gonfia * sin(PI * minf(float(j) / SU, 0.96)))
			if j > 0:
				lungo += q.distance_to(prima)
			prima = q
			p.append(b + Vector3(v.x * q.x, q.y, v.y * q.x))
			n.append(Vector3(-v.x * 0.5, -0.85, -v.y * 0.5).normalized())
			uv.append(Vector2(TAU * i / GIRO * 14.061, lungo))
			col.append(Color(0.40 + 0.55 * gonfia, 1.0, 0.2, 1.0))
			if i < GIRO and j < SU and absi(i * 6 + 183 - 360) > 18:          # (dietro il gigante no: lì c'è la sua aureola, e la luce viola)
				var k := i * (SU + 1) + j
				idx.append_array([k, k + SU + 2, k + 1, k, k + SU + 1, k + SU + 2])
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = p
	dati[Mesh.ARRAY_NORMAL] = n
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_COLOR] = col
	dati[Mesh.ARRAY_INDEX] = idx
	var pelle_ := ArrayMesh.new()
	pelle_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	var mi := MeshInstance3D.new()
	mi.name = "cupola"
	mi.mesh = pelle_
	mi.material_override = materia("boss@cupola")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = Cripta.VISTA
	c._radice(String(s.id)).add_child(mi, true)


# ------------------------------------------------------------------ ciò che ingombra
func ostacolo(c: Cripta, quale: String, p: Vector3, rg: float, _root: Node3D, col: Color) -> bool:
	var s := c._stanza_a(Vector2(p.x, p.z))
	var ala := _ala(c, s)
	var m := _di_che(ala)
	match quale:
		"pilastro", "colonna":
			var pezzo: String = {"centro": "colonna_guerrieri", "est": "colonna_lanterne", "boss": "colonna_ceri"}.get(ala, "colonna")
			if forma(pezzo) == null:
				pezzo = "colonna"
			if forma(pezzo) == null:
				return false
			var dove := Sale.a(p, 0.5 * PI * float(int(absf(p.x) + absf(p.z)) % 4), rg)
			var lume: Color = materie[m].lume
			if ala == "boss":
				lume = Color(1.0, 0.84, 0.60)
			metti(c, pezzo, m, dove, "", Color(lume.r, lume.g, lume.b, 0.0))
			_lumini(c, pezzo, dove, lume)
			if pezzo != "colonna_lanterne":                     # (là i lumi cotti sono sei per venti lanterne: gli aloni restavano a mezz'aria)
				_bagliori(c, pezzo, dove, lume, 1.5, 0.24 if ala != "boss" else 0.14)
			c._luce(p + Vector3(0, 2.2, 0), lume.lerp(col, 0.25), 2.6, rg + 4.5)      # dal cuore della colonna: rischiara il pavimento attorno e i vicini, non lei
			return true
		"sarcofago":                                            # un letto di pietra, e chi ci dorme: di faccia a chi entra
			var letto := "letto_a" if _letti % 2 == 0 else "letto_b"
			if forma(letto) == null:
				return false
			_letti += 1
			var in_su := p.z < (float(s.r[1]) + float(s.r[3])) * 0.5
			_acceso(c, letto, m, Sale.a(p, (0.0 if in_su else PI) + 0.13 * sin(p.x * 3.7 + p.z)), materie[m].lume, 1.4, 0.18)
			c._luce(p + Vector3(0.0, 2.4, 0.0), (materie[m].lume as Color).lerp(Color.WHITE, 0.15), 1.7, 5.5)
			return true
		"urna":                                                 # di lacca, traforata a palpebre chiuse: la luce è di chi ci riposa dentro
			if forma("urna") == null:
				return false
			_acceso(c, "urna", m, Sale.a(p, (0.0 if p.x < (float(s.r[0]) + float(s.r[2])) * 0.5 else PI) + 0.5 * sin(p.x + p.z * 1.7)), materie[m].lume, 2.0, 0.16)
			c._luce(p + Vector3(0.0, 1.4, 0.0), (materie[m].lume as Color).lerp(Color.WHITE, 0.1), 2.2, 6.0)
			return true
	return false


# ------------------------------------------------------------------ l'abisso
## Il parapetto: palpebre chiuse di ferro battuto; ogni sei metri un pilastrino con un bimbo che dorme seduto, il lume in grembo. Sotto il pavimento l'orlo dell'abisso, coi lumi sulle sporgenze.
func parapetto(c: Cripta, t: Dictionary) -> bool:
	if forma("balaustra") == null or forma("orlo") == null or forma("pilastrino") == null:
		return false
	var L: float = t.lung
	var m := _di_che(_ala(c, t.stanza))
	var yaw := c._yaw_muro(t)
	var lume: Color = (materie[m].lume as Color).lerp(Color(1.0, 0.88, 0.70), 0.6)
	var giu := absf(float(c._T.fondo))
	c._box(t.root, c._dm(t, L + 0.2, giu + 0.5, 0.9), c._pm(t, 0.0, 0.62, -giu * 0.5 - 0.30), c._mat.roccia)
	var n := maxi(1, roundi(L / 3.0))
	for k in range(n):
		var al := -L * 0.5 + (k + 0.5) * L / n
		var stira := Vector3(L / n / 3.0, 1.0, 1.0)
		metti(c, "balaustra", m, Sale.a(c._pm(t, al, 0.0, 0.0), yaw, stira))
		metti(c, "orlo", m, Sale.a(c._pm(t, al, 0.0, 0.0), yaw + PI, stira), "", Color(lume.r, lume.g, lume.b, 0.0))
		_lumini(c, "orlo", Sale.a(c._pm(t, al, 0.0, 0.0), yaw + PI, stira), lume)
	for k in range(n + 1):
		if k % 2 == 0 or n == 1:
			_acceso(c, "pilastrino", m, Sale.a(c._pm(t, -L * 0.5 + k * L / n, 0.18, 0.0), yaw), lume, 1.5, 0.24)
	return true


## La bocca di una trappola: un occhio di bronzo nero di fumo che si sta svegliando; dietro le ciglia cova la brace, e attorno le assi sono bruciate. Quando sta per soffiare lo dice il server, col
## suo segno (`avviso_terra.gd`): qui niente anelli.
func pericolo(c: Cripta, tr: Dictionary, _root: Node3D, _col: Color) -> bool:
	if forma("bocca_ponte") == null:
		return false
	var p := Vector3(float(tr.x), 0.0, float(tr.z))
	var st := c._stanza_a(Vector2(p.x, p.z))
	var brace := Color(1.0, 0.42, 0.13)
	metti(c, "bocca_ponte", _di_che(_ala(c, st)), Sale.a(p, PI), String(st.get("id", "resto")), Color(brace.r, brace.g, brace.b, 0.0))
	c._aloni_su.append([Transform3D(Basis().scaled(Vector3(2.6, 1.3, 2.6)), p + Vector3(0.0, 0.12, 0.0)), Color(brace.r, brace.g, brace.b, 0.16)])
	_bocche.append(Vector2(p.x, p.z))
	return true


# ------------------------------------------------------------------ porte, tesoro, ritorno
## La strada chiusa questa settimana: la volta è venuta giù, e la cera di mille anni ha riempito il varco con le lanterne dentro, ancora accese, nel colore dell'ala che sta di là.
func frana(c: Cripta, _f: Dictionary, t: Dictionary, col: Color) -> bool:
	if forma("tappo") == null or forma("chiave") == null:
		return false
	var larg: float = t.lung
	var st := c._stanza_a(Vector2(t.c.x + t.n.x * 1.2, t.c.y + t.n.y * 1.2))
	var id := String(st.get("id", "resto"))
	var m := _di_che(_ala(c, st))
	var yaw := c._yaw_muro(t)
	var lume := col.lerp(Color(1.0, 0.80, 0.50), 0.68)                              # (viste attraverso la cera: calde anche dove l'ala di là è azzurra)
	_acceso(c, "tappo", m, Sale.a(c._pm(t, 0.0, 0.10, 0.0), yaw, Vector3((larg + 0.6) / 6.6, 1.0, 1.0)), lume, 1.8, 0.20, id)
	metti(c, "chiave", m, Sale.a(c._pm(t, 0.0, 0.22, 0.10), yaw), id, Color(lume.r, lume.g, lume.b, 0.0))
	metti(c, "ciocche", m, Sale.a(c._pm(t, 0.0, 0.22, 0.10), yaw, Vector3(larg / 6.0, 1.0, 1.0)), id, Color(lume.r, lume.g, lume.b, 0.0))
	c._luce(c._pm(t, 0.0, 2.6, 2.4), lume, 2.2, 7.5)
	return true


## Il cancello della Via dei Guardiani: lance piantate in fila, e in mezzo il volto dell'ultimo guardiano, che dorme col lume sotto il mento.
func cancello(c: Cripta, n: Node3D, larg: float, lungo_x: bool, _col: Color) -> bool:
	if forma("cancello") == null:
		return false
	_solo("cancello", "centro", n, Sale.a(Vector3.ZERO, 0.0 if lungo_x else PI * 0.5, Vector3(larg / 6.0, 1.0, 1.0)))
	for l: Vector4 in SaleCriptaLumi.LUMI.get("cancello", []):
		var luce := c._luce(Vector3.ZERO, (materie.centro.lume as Color).lerp(Color.WHITE, 0.1), 1.6, 5.5)
		luce.reparent(n, false)
		luce.position = Vector3(l.x, l.y, l.z) + (Vector3(0.0, 0.0, 0.9) if lungo_x else Vector3(0.9, 0.0, 0.0)) * (1.0 if l.z >= 0.0 else -1.0)
	return true


## Il coperchio dello scrigno. `aggiorna_stato` gira la leva di colpo; lui la insegue piano, come una palpebra che si alza, e la luce dell'oro esce man mano.
class Palpebra extends MeshInstance3D:
	var leva: Node3D
	var luce: OmniLight3D
	var forza := 5.0
	var raggio: MultiMeshInstance3D

	func _process(dt: float) -> void:
		var meta := leva.rotation.x
		if is_equal_approx(rotation.x, meta) and luce.visible == (meta < -0.01):
			return
		rotation.x = move_toward(rotation.x, meta, dt * (0.12 + 0.75 * sin(clampf(rotation.x / -1.25, 0.0, 1.0) * PI)))
		var aperta := clampf(rotation.x / -1.25, 0.0, 1.0)
		luce.visible = aperta > 0.01
		luce.light_energy = forza * smoothstep(0.0, 0.7, aperta)


## La Camera delle Offerte: lo scrigno è un occhio chiuso, d'oro; attorno, quello che la gente ha lasciato perché qualcuno si svegliasse.
func tesoro(c: Cripta, p: Vector3, _root: Node3D) -> bool:
	if forma("scrigno") == null or forma("palpebra") == null:
		return false
	var oro: Color = materie.tesoro.lume
	var id := String(c._stanza_a(Vector2(p.x, p.z)).get("id", "resto"))
	_acceso(c, "scrigno", "tesoro", Sale.a(p), oro, 1.4, 0.16, id)
	var leva := Node3D.new()
	c.add_child(leva)
	var su := Palpebra.new()
	su.leva = leva
	su.luce = c._luce(p + Vector3(0.0, 2.1, 0.6), Color(1.0, 0.80, 0.38), 5.0, 9.0)
	su.forza = su.luce.light_energy
	su.luce.visible = false
	c._luci.erase(su.luce)                                      # (la accende il coperchio, non la distanza)
	_solo("palpebra", "tesoro", c, Sale.a(p + CARDINE), su)
	c._mobili["__scrigno"] = [{"nodo": leva, "chiuso": Vector3.ZERO, "aperto": Vector3(-1.25, 0.0, 0.0)}]
	c._accesi["tes"] = []
	c._luce(p + Vector3(0.0, 2.6, 2.6), oro, 1.8, 6.0)
	var doni := ["doni_a", "doni_b", "doni_c"]
	for v: Array in [[-2.15, -0.15, 0.35, 0], [2.20, 0.10, -0.40, 1], [-3.70, -1.30, 0.80, 2], [3.60, -1.35, -0.75, 0], [1.05, -1.95, -0.2, 2], [-1.35, -2.0, 0.25, 1]]:
		if forma(doni[v[3]]) != null:
			_acceso(c, doni[v[3]], "tesoro", Sale.a(p + Vector3(v[0], 0.0, v[1]), v[2]), oro, 0.9, 0.12, id)
	return true


## Il Braciere del Ritorno: tre gru di bronzo con la testa alzata, l'unico posto dove qualcuno si è svegliato. Le impronte di cera arrivano fin qui, e poi non ce ne sono più.
func ritorno(c: Cripta, rt: Dictionary, p: Vector3, _root: Node3D) -> bool:
	if forma("tripode") == null:
		return false
	var st := c._stanza_a(Vector2(p.x, p.z))
	var id := String(st.get("id", "resto"))
	var m := _di_che(_ala(c, st))
	var azzurro := Color(0.45, 0.85, 1.0)
	metti(c, "tripode", m, Sale.a(p, 0.4), id, Color(azzurro.r, azzurro.g, azzurro.b, 0.0))
	if forma("impronte") != null:
		metti(c, "impronte", m, Sale.a(p + Vector3(-0.58, 0.004, -3.75)), id)
	var acceso := Node3D.new()
	acceso.name = "Ritorno"
	c.add_child(acceso)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	c._multi(q, c._luce_mat(0, true, 1.3), [[Transform3D(Basis().scaled(Vector3(1.5, 2.1, 1.5)), p + Vector3(0.0, 2.55, 0.0)), azzurro]], acceso)
	c._multi(q, c._luce_mat(1, true, 1.0), [[Transform3D(Basis().scaled(Vector3.ONE * 5.0), p + Vector3(0.0, 2.3, 0.0)), Color(azzurro.r, azzurro.g, azzurro.b, 0.30)]], acceso)
	var fl := OmniLight3D.new()
	fl.light_color = azzurro
	fl.light_energy = 5.0
	fl.omni_range = 11.0
	fl.position = p + Vector3(0.0, 2.5, 0.0)
	acceso.add_child(fl)
	acceso.visible = false
	c._accesi["rit:" + String(rt.id)] = [acceso]
	return true


# ------------------------------------------------------------------ gli arredi
## Lungo i muri, al posto di ossa, teschi e macerie (qui non è morto nessuno), quello che ha lasciato chi veniva a svegliare qualcuno. Poco, e mai dai guardiani: là non entrava nessuno.
func arredo(c: Cripta, _root: Node3D, p: Vector3, yaw: float, caso: float, ala: String, tipo: String, _rng: RandomNumberGenerator) -> bool:
	if tipo in ["corridoio", "cancello", "ponte", "passerella", "boss"] or ala == "centro" or caso > (0.55 if tipo == "tesoro" else 0.30):
		return true
	var quale: String = ["doni_a", "doni_b", "doni_c"][int(caso * 1000.0) % 3]
	if forma(quale) != null:
		var m := _di_che(ala)
		_acceso(c, quale, m, Sale.a(p, yaw, 0.92), materie[m].lume, 0.9, 0.12)
	return true


## I mazzetti di funghi ai piedi dei muri: una fila per stanza, così quelli lontani non si disegnano.
func funghi(c: Cripta, voci: Array) -> bool:
	if forma("funghi") == null:
		return false
	var file := {}
	for v: Array in voci:
		var p: Vector3 = (v[0] as Transform3D).origin
		var st := c._stanza_a(Vector2(p.x, p.z))
		if st.is_empty():
			continue
		var id := String(st.id)
		if not file.has(id):
			file[id] = [[], _di_che(_ala(c, st))]
		(file[id][0] as Array).append(v)
	for id: String in file:
		var tutti: Array = file[id][0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = forma("funghi")
		mm.instance_count = tutti.size()
		for i in range(tutti.size()):
			var q: Color = tutti[i][1]
			mm.set_instance_transform(i, tutti[i][0])
			mm.set_instance_custom_data(i, Color(q.r, q.g, q.b, fposmod(0.37 * i, 0.98) + 0.01))
		var mi := MultiMeshInstance3D.new()
		mi.name = "funghi_" + id
		mi.multimesh = mm
		mi.material_override = materia(String(file[id][1]) + "@funghi")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 46.0
		c._radice(id).add_child(mi, true)
	return true

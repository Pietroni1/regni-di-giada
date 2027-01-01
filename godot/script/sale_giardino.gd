extends Sale
## Le sale del Giardino della Luna Sommersa (Blocco 35). La luna è caduta nello stagno e si è rotta, e i giardinieri ne hanno piantato i pezzi: sotto tutto quello che cresce c'è una scheggia di
## luna, e ogni lume del giardino è una di quelle. Le forme le scolpisce tools/effetti/sale_giardino.py, i colori e la luce stanno in shader/giardino*.gdshader(inc).
##
## Com'è montato. I muri sono siepi potate, a moduli di 6,6 metri stirati di poco fra un pilastro e l'altro, su uno zoccolo di pietra; ogni varco è una porta a luna, un cerchio di conci che a
## terra lascia libera tutta la larghezza del passaggio: le siepi vicine si tagliano da sé sul cerchio (nello shader, coi dati della copia). Perciò muri e varchi si segnano mentre Cripta li
## passa in rassegna, e si costruiscono tutti insieme alla fine (`chiudi`), quando le porte si conoscono già.
## I lumi non sono luci vere: `lume` li segna, e alla fine ogni materiale riceve quelli che arrivano alla sua stanza (`_porta_lumi`). Perciò un materiale vale per una stanza sola: «materia:stanza».

const CORPO := preload("res://shader/giardino.gdshader")
const FOGLIE := preload("res://shader/giardino_foglie.gdshader")
const PINO := preload("res://shader/giardino_pino.gdshader")
const PAVIMENTO := preload("res://shader/giardino_pavimento.gdshader")
const ACQUA := preload("res://shader/giardino_acqua.gdshader")
const PETALI := preload("res://shader/giardino_petali.gdshader")
const VETRO := preload("res://shader/giardino_vetro.gdshader")
const PELLI := {"pelle_foglie": preload("res://texture/giardino_foglie.png"), "pelle_luna": preload("res://texture/giardino_luna.png"), "grana": preload("res://texture/pietra.png"),
	"cobalto": preload("res://texture/giardino_cobalto.png")}
const LASTRE := preload("res://texture/giardino_lastre.png")
const CIOTTOLI := preload("res://texture/giardino_ciottoli.png")
const CAMPATA := 6.6                  # quanto è largo un modulo di siepe e di zoccolo (come in sale_giardino.py)
const R_PORTA := 3.6                  # la porta a luna: raggio del vano, quota del centro, per un varco di sei metri
const Y_PORTA := 2.0
const CONCI := 0.66                   # quanto è spesso l'anello
const TANTI_LUMI := 24                # quanti ne tiene lo shader
const NIENTE := Color(0, 0, 0, 0)

## I colori delle ali: la luce delle schegge, le foglie (in luce, in ombra, girate), la pietra, il pavimento, il muschio, il filo di luce che resta al buio.
const ALI := {
	"": {"luce": Color(0.84, 0.86, 0.92), "verde": Color(0.37, 0.37, 0.20), "verde2": Color(0.13, 0.14, 0.08), "argento": Color(0.52, 0.44, 0.28), "pietra": Color(0.50, 0.46, 0.40),
		"pav": Color(0.43, 0.39, 0.34), "muschio": Color(0.27, 0.275, 0.14), "notte": Color(0.52, 0.55, 0.62), "erba": 0.25, "petali": Color(0.60, 0.55, 0.48, 0.045)},
	"ovest": {"luce": Color(0.84, 0.81, 0.60), "verde": Color(0.31, 0.33, 0.17), "verde2": Color(0.10, 0.115, 0.065), "argento": Color(0.45, 0.42, 0.24), "pietra": Color(0.45, 0.43, 0.36),
		"pav": Color(0.37, 0.34, 0.28), "muschio": Color(0.25, 0.235, 0.125), "notte": Color(0.47, 0.52, 0.53), "erba": 0.85, "petali": Color(0.50, 0.46, 0.30, 0.02)},
	"centro": {"luce": Color(0.88, 0.80, 0.84), "verde": Color(0.35, 0.34, 0.21), "verde2": Color(0.125, 0.12, 0.09), "argento": Color(0.50, 0.42, 0.36), "pietra": Color(0.50, 0.45, 0.42),
		"pav": Color(0.43, 0.38, 0.35), "muschio": Color(0.26, 0.25, 0.15), "notte": Color(0.55, 0.52, 0.61), "erba": 0.30, "petali": Color(0.36, 0.24, 0.37, 0.36)},
	"est": {"luce": Color(0.76, 0.84, 0.74), "verde": Color(0.34, 0.35, 0.20), "verde2": Color(0.12, 0.13, 0.08), "argento": Color(0.48, 0.44, 0.28), "pietra": Color(0.48, 0.455, 0.40),
		"pav": Color(0.40, 0.38, 0.32), "muschio": Color(0.27, 0.28, 0.145), "notte": Color(0.49, 0.54, 0.57), "erba": 0.70, "petali": Color(0.52, 0.49, 0.38, 0.02)},
	"tesoro": {"luce": Color(1.0, 0.84, 0.60), "verde": Color(0.32, 0.35, 0.20), "verde2": Color(0.11, 0.13, 0.08), "argento": Color(0.50, 0.47, 0.31), "pietra": Color(0.52, 0.48, 0.42),
		"pav": Color(0.44, 0.42, 0.37), "muschio": Color(0.25, 0.265, 0.14), "notte": Color(0.52, 0.53, 0.58), "erba": 0.15, "petali": Color(0.56, 0.46, 0.34, 0.03)},
	"boss": {"luce": Color(1.0, 0.91, 0.76), "verde": Color(0.33, 0.33, 0.20), "verde2": Color(0.12, 0.12, 0.085), "argento": Color(0.50, 0.42, 0.30), "pietra": Color(0.52, 0.47, 0.42),
		"pav": Color(0.45, 0.40, 0.36), "muschio": Color(0.25, 0.25, 0.145), "notte": Color(0.57, 0.53, 0.58), "erba": 0.12, "petali": Color(0.56, 0.48, 0.42, 0.03)},
}
## I pezzi di luna caduti fuori, nel bosco: dove, quale, grande quanto, da che punto li si guarda (il davanti è girato di là), e quanto stanno in alto sul mucchio di terra che hanno alzato
## cadendo (i piedi li nascondono le siepi: per terra, dal giardino se ne vedeva solo la cima).
const CADUTE := [[Vector2(-13.2, 14.2), "luna_caduta_a", 0.90, Vector2(-1, -9), 3.4], [Vector2(21.5, 66.0), "luna_caduta_a", 1.15, Vector2(2, 54), 3.6], [Vector2(-23.0, 72.0), "luna_caduta_b", 1.7, Vector2(-5, 60), 5.6],
	[Vector2(33.0, 109.0), "luna_caduta_b", 1.9, Vector2(6, 94), 5.4]]
## Gli intarsi con la mezzaluna: stanza → centro, raggio, quanto è girata.
const MEZZELUNE := {"soglia": Vector4(0.0, 1.0, 4.6, 2.2), "terrazza": Vector4(0.0, 99.0, 6.2, 2.6), "eclissi": Vector4(0.0, 150.0, 10.5, 2.0)}
## Il fosso in mezzo alla Radura (x, z, raggio): ci era caduto un pezzo di luna, e i funghi gli sono cresciuti attorno. Lian se l'è portato via verso il Cerchio.
const CRATERE := Vector3(-44.0, 34.6, 2.35)
## Le stanze che al posto delle siepi hanno un muro loro.
const MURI_DI := {"cappella": ["muro_cappella_a", "muro_cappella_b", "muro_cappella_a", "muro_cappella_c", "muro_cappella_cs"], "serra": ["serra_muro", "serra_muro_b"]}
## Le campane appese al tetto della Serra: di lato e in lungo dal mezzo della stanza, a che quota sta il piattino, quanto è grande, quale fiore ci sta dentro.
## Stanno sopra i 3,6 metri: più basse finivano davanti alla visuale. La catena è lunga 4,9 volte la misura e deve arrivare al corrente del tetto (9,64 in mezzo, 7,93 di lato).
## La fiamma dei ceri e delle lanterne: quel che di caldo c'è nel Giardino.
const FUOCO := Color(1.0, 0.66, 0.32)
const FIAMMA := Color(1.0, 0.44, 0.10)          # (la fiamma si somma alla pietra chiara che ha dietro: col colore del lume veniva bianca)
const CAMPANE := [[-6.4, -5.25, 4.00, 1.15, "a"], [0.6, -5.25, 4.00, 1.15, "c"], [6.1, -5.25, 4.00, 1.15, "b"], [-3.0, 5.25, 4.00, 1.15, "b"], [3.6, 5.25, 4.00, 1.15, "a"], [-9.0, -8.3, 3.66, 0.87, "b"], [-3.1, -8.3, 3.66, 0.87, "a"],
	[3.2, -8.3, 3.66, 0.87, "c"], [-8.2, 8.3, 3.66, 0.87, "c"], [0.3, 8.3, 3.66, 0.87, "c"], [6.9, 8.3, 3.66, 0.87, "a"], [9.6, 8.3, 3.66, 0.87, "b"]]
const LUCI_CAMPANE := {"a": Color(1.0, 0.66, 0.46), "b": Color(0.96, 0.84, 0.56), "c": Color(0.90, 0.72, 0.66)}
const PINI_VICINI := ["pino_1", "tondo_1", "pino_3", "pino_4", "pino_nuvola_1", "pino_rotto", "pino_2", "tondo_2", "pino_nuvola_2", "pino_1", "pino_rotto", "pino_3"]
const PINI_LONTANI := ["pino_1l", "pino_2l", "tondo_l", "pino_3l", "pino_rotto_l", "pino_1l", "pino_nudo", "tondo_l"]

var _muri: Array = []                 # i muri pieni, da vestire alla fine: i telai di Cripta, con la stanza in «chiave»
var _porte: Array = []                # le porte a luna: {t, k (misura), r, y, chiave}
var _lumi: Array = []                 # [dove (Vector3, metri della pianta), forza, colore, fin dove]
var _o3 := Vector3.ZERO
var _fasci: Array = []                # le lame di luce mie, che `chiudi` tiene intere (le altre le sfoltisce)
var _acque: Array = []                # gli specchi d'acqua già fatti
var _rett: Dictionary = {}            # i posti che non sono stanze, ma hanno i loro lumi: nome → [x1, z1, x2, z2]
var _cadono: Dictionary = {}          # stanza → dove cadono i petali
var _dette: Dictionary = {}           # le cose che si fanno una volta sola
var _scattano: Dictionary = {}        # trappola → quello che si muove quando il server avverte (`scatta`)


func _init() -> void:
	file = "res://modelli/sale_giardino.glb"
	materie = {
		"foglie": {"foglie": true, "luna_passo": 0.9},
		"porta": {"foglie": true, "luna_passo": 0.8, "grande": 6.5},
		"corpo": {"luna_passo": 0.9},
		"acqua": {"foglie": true, "luna_passo": 0.9, "galleggia": 0.03, "vento": 0.02},
		"fatui": {"foglie": true, "luna_passo": 0.9, "vento": 0.11, "accesa": 0.9},
		"vetri": {"vetri": true},
		"campane": {"vetri": true, "campana": 1.0},
		"spenta": {"luna_passo": 0.7, "accesa": 0.05},
		"sommersa": {"luna_passo": 5.0, "accesa": 0.34, "fondo": 0.30},
		"caduta": {"luna_passo": 6.5, "accesa": 0.80, "fondo": 0.34},
		"fonte": {"luna_passo": 1.6, "accesa": 1.15},
		"porta_grande": {"foglie": true, "luna_passo": 3.2, "accesa": 0.75, "fondo": 0.38},
		"sospese": {"luna_passo": 0.7, "accesa": 0.52, "galleggia": 0.30, "fondo": 0.42},
	}


static func _tema(c: Cripta, stanza: String) -> String:
	for s in c._stanze:
		if String(s.id) == stanza:
			return c._chiave_tema(s)
	return ""


## Uno stesso muro cambia faccia secondo un numero, sempre quello.
static func _caso(q: Vector2, seme := 0.0) -> float:
	return fposmod(sin(q.x * 12.9898 + q.y * 78.233 + seme * 37.7) * 43758.5453, 1.0)


func materia(nome: String) -> ShaderMaterial:
	if not _fatte.has(nome):
		var d := nome.split(":")
		var ricetta: Dictionary = materie[d[0]]
		var ala: Dictionary = ALI.get(d[2] if d.size() > 2 else "", ALI[""])
		var m := ShaderMaterial.new()
		m.shader = VETRO if ricetta.get("vetri", false) else (FOGLIE if ricetta.get("foglie", false) else CORPO)
		for p in PELLI:
			m.set_shader_parameter(p, PELLI[p])
		for p in ["luce", "verde", "verde2", "argento", "pietra", "notte"]:
			m.set_shader_parameter(p, ala[p])
		for p in ricetta:
			if p != "foglie" and p != "vetri":
				m.set_shader_parameter(p, ricetta[p])
		_fatte[nome] = m
	return _fatte[nome]


## Un pezzo che si ripete, con i suoi quattro numeri (che cosa dicono sta scritto in giardino_corpo.gdshaderinc).
func posa(c: Cripta, nome: String, di_che: String, dove: Transform3D, dati := NIENTE, stanza := "") -> void:
	var s := stanza if stanza != "" else c._chiave
	if not _fila.has(s):
		_fila[s] = {}
	var k := nome + "|" + di_che
	if not (_fila[s] as Dictionary).has(k):
		_fila[s][k] = []
	(_fila[s][k] as Array).append([dove, dati])


func metti(c: Cripta, nome: String, di_che: String, dove: Transform3D, stanza := "") -> void:
	posa(c, nome, di_che, dove, NIENTE, stanza)


func lume(dove: Vector3, forza: float, colore: Color, portata: float) -> void:
	_lumi.append([dove, forza, colore, portata])


# ------------------------------------------------------------------ i muri: prima si segnano, poi si vestono
func muro(c: Cripta, t: Dictionary) -> bool:
	t["chiave"] = c._chiave
	_muri.append(t)
	return true


func varco(c: Cripta, t: Dictionary, che: Dictionary) -> bool:
	var k: float = che.larg / 6.0
	_porte.append({"t": t, "k": k, "r": R_PORTA * k, "y": Y_PORTA * k, "chiave": String(che.sala.id), "ala": c._chiave_tema(che.entra) if c._chiave_tema(che.entra) != "" else c._chiave_tema(che.sala)})
	if che.boss:
		c._luce(c._pm(t, 0, 2.5, 3.6), che.colore, 3.0, 13.0)
	return true


## Le porte a luna, e il loro lume in cima: la luna piena, accesa del colore dell'ala in cui portano.
func _vesti_porte(c: Cripta) -> void:
	for p in _porte:
		var t: Dictionary = p.t
		posa(c, "porta_luna", "porta", a(c._pm(t, 0, 0, 0), c._yaw_muro(t), Vector3(p.k, p.k, 1.0 + 0.4 * (p.k - 1.0))), Color(0, 0, 0, 1.0), p.chiave)
		var luce: Color = ALI[p.ala].luce
		lume(c._pm(t, 0, 1.2, p.y + p.r - 0.5), 2.4, luce, 9.0)
		lume(c._pm(t, 0, -1.6, p.y + p.r - 0.6), 1.6, luce, 8.0)


## Le siepi, gli zoccoli, i pilastri.
func _vesti_muri(c: Cripta) -> void:
	var capi: Array = []                                    # [punto, verso in cui il muro si allunga, normale, chiave, telaio, quale capo]
	for t in _muri:
		var L: float = t.lung
		# le porte che stanno sul filo di questo muro: di quanto sono di lato
		var qui: Array = []
		for p in _porte:
			var d: Vector2 = p.t.c - t.c
			if p.t.oriz == t.oriz and absf(d.dot(t.n)) < 1.3 and absf(d.dot(t.d)) < L * 0.5 + p.r + CONCI:
				qui.append([d.dot(t.d), p])
		t["porte"] = qui
		var stretto: bool = String(t.stanza.get("tipo", "")) in ["corridoio", "cancello"]
		var q := maxi(1, int(round(L / 7.0)))
		var w := L / q
		var mezzo := (q - 1) * 0.5
		for k in range(q):
			var al := -L * 0.5 + w * (k + 0.5)
			var caso := _caso(t.c + t.d * al)
			var dati := NIENTE
			for e in qui:
				if absf(float(e[0]) - al) < w * 0.5 + float(e[1].r) + CONCI:
					dati = Color(float(e[0]) - al, float(e[1].r) + CONCI * 0.45, float(e[1].y), 0.0)
			var tr := a(c._pm(t, al, 0, 0), c._yaw_muro(t), Vector3(w / CAMPATA, 1, 1))
			# verso il mezzo del muro le onde montano da tutt'e due le parti
			var passo: float = k - mezzo
			var quale := "siepe_gobba"
			if w < 4.2:
				quale = "siepe_falce" if caso < 0.5 else "siepe_falce_s"
			elif w < 5.9 or w > 7.5:                                                              # stirati, i tondi diventano uova
				quale = "siepe_onda" if caso < 0.5 else "siepe_onda_s"
			elif stretto:
				quale = ["siepe_gobba", "siepe_falce", "siepe_onda"][int(caso * 2.99)]
			elif absf(passo) < 0.3:
				quale = "siepe_oculo" if caso < 0.55 else "siepe_gobba"
			else:
				var i := int(round(absf(passo) + caso * 0.9)) % 3
				quale = ["siepe_oculo" if caso < 0.35 else "siepe_gobba", "siepe_onda" if passo < 0.0 else "siepe_onda_s", "siepe_falce" if passo > 0.0 else "siepe_falce_s"][i]
			# lo specchio di `a`: il pezzo guarda la stanza, e la sua destra è la sinistra di chi legge il muro da -d a +d quando la normale è girata
			if _alla_rovescia(c, t):
				quale = {"siepe_onda": "siepe_onda_s", "siepe_onda_s": "siepe_onda", "siepe_falce": "siepe_falce_s", "siepe_falce_s": "siepe_falce"}.get(quale, quale)
				dati.r = -dati.r
			if MURI_DI.has(t.chiave):                                                             # la cappella: pietre, non siepi
				var file_: Array = MURI_DI[t.chiave]
				posa(c, file_[int(caso * 4.999) % file_.size()], "foglie", tr, dati, t.chiave)
				if t.chiave == "serra":                                                             # i vetri, e davanti gli scaffali del Custode
					posa(c, "serra_muro_vetri", "vetri", tr, dati, t.chiave)
					if dati.g == 0.0 and w > 5.6 and (k + int(_caso(t.c, 6.0) * 2.0)) % 2 == 0:
						for lato in [-1.0, 1.0]:
							posa(c, "scaffale_a" if fposmod(caso + 0.3 * lato, 1.0) < 0.5 else "scaffale_b", "foglie", a(c._pm(t, al + lato * w * 0.235, 0, 0), c._yaw_muro(t)), NIENTE, t.chiave)
						lume(c._pm(t, al, 1.9, 2.0), 1.7, ALI.tesoro.luce, 7.0)
				continue
			if t.chiave == "lapidi" and dati.g == 0.0 and (k + int(_caso(t.c, 4.0) * 3.0)) % 3 == 1:       # il muro dei nomi, una campata ogni tre
				posa(c, "muro_vuoti", "foglie", tr, dati, t.chiave)
				lume(c._pm(t, al, 1.5, 2.6), 2.0, ALI.est.luce, 8.0)
				continue
			posa(c, quale, "foglie", tr, dati, t.chiave)
			var luna_ := caso > 0.62 and w > 4.6 and (dati.g == 0.0 or absf(dati.r) > float(dati.g) + 1.6)
			posa(c, "zoccolo_luna" if luna_ else ("zoccolo_a" if caso < 0.31 else "zoccolo_b"), "foglie", tr, dati, t.chiave)
			if _tema(c, t.chiave) == "centro" and w > 4.2 and dati.g == 0.0 and not stretto and (k + int(caso * 2.0)) % 2 == 0:       # il glicine salito sulla siepe
				posa(c, "drappo_a" if caso < 0.5 else "drappo_b", "foglie", tr, NIENTE, t.chiave)
				lume(c._pm(t, al, 1.9, 3.0), 1.6, ALI.centro.luce, 6.5)
			if _tema(c, t.chiave) == "ovest" and w > 4.0 and dati.g == 0.0:                       # i funghi piccoli ai piedi del muro
				posa(c, "funghetti_b" if caso < 0.6 else "funghetti_a", "foglie", a(c._pm(t, al + (caso - 0.5) * w * 0.6, 0.50, 0), c._yaw_muro(t) + caso, 0.8 + 0.5 * caso), Color(fposmod(caso * 7.0, 1.0) * 0.8, 0, 0, 0), t.chiave)
				lume(c._pm(t, al + (caso - 0.5) * w * 0.6, 1.0, 0.6), 1.2, ALI.ovest.luce, 4.0)
			if luna_:
				lume(c._pm(t, al, 1.5, 0.8), 2.1, ALI[_tema(c, t.chiave)].luce, 8.5)
		for k in range(1, q):
			_pilastro(c, t.chiave, c._pm(t, -L * 0.5 + w * k, 0, 0), c._yaw_muro(t), t.n, (k + int(_caso(t.c) * 2.0)) % 2 == 0)
		for s in [-1.0, 1.0]:
			var porta := false
			for e in qui:
				if absf(float(e[0]) - s * L * 0.5) < float(e[1].r) + CONCI + 0.3:
					porta = true
			if not porta:
				capi.append([t.c + t.d * (s * L * 0.5), t.d * -s, t.n, t.chiave, t])
	# i capi dei muri: dove due si incontrano, un pilastro solo, girato verso la stanza
	var fatti := {}
	for i in range(capi.size()):
		if fatti.has(i):
			continue
		var x: Array = capi[i]
		for j in range(i + 1, capi.size()):
			var y: Array = capi[j]
			if fatti.has(j) or absf((x[1] as Vector2).dot(y[1])) > 0.5 or (x[0] as Vector2).distance_to(y[0]) > 1.7:
				continue
			fatti[i] = true
			fatti[j] = true
			var verso: Vector2 = (x[2] + y[2]).normalized()
			var ang := Vector2(y[0].x, x[0].y) if absf(x[1].x) > 0.5 else Vector2(x[0].x, y[0].y)          # l'incrocio dei due fili
			var dentro: bool = (y[1] as Vector2).dot(x[2]) > 0.0
			var p: Vector2 = ang + verso * (0.10 if dentro else -0.42)
			_pilastro(c, x[3], Vector3(p.x, 0, p.y), atan2(verso.x, verso.y), verso, dentro, true)
			break
		if not fatti.has(i):
			var p2: Vector2 = x[0] + x[1] * 0.4
			_pilastro(c, x[3], Vector3(p2.x, 0, p2.y), atan2(x[2].x, x[2].y), x[2], false, true)


## La destra del pezzo (il suo +x) rispetto al verso `d` del muro.
static func _alla_rovescia(c: Cripta, t: Dictionary) -> bool:
	var destra := Basis(Vector3.UP, c._yaw_muro(t)) * Vector3.RIGHT
	return Vector2(destra.x, destra.z).dot(t.d) < 0.0


func _pilastro(c: Cripta, stanza: String, dove: Vector3, giro: float, verso: Vector2, acceso: bool, canto := false) -> void:
	if stanza == "serra":
		posa(c, "serra_palo", "foglie", a(dove, giro), NIENTE, stanza)
		return
	if _tema(c, stanza) == "ovest" and not acceso and not canto:
		# nel bosco un pilastro sì e uno no è un tronco vero, che si è fatto posto fra le siepi
		var quale := "tronco_a" if _caso(Vector2(dove.x, dove.z), 2.0) < 0.55 else "tronco_b"
		posa(c, quale, "foglie", a(dove, giro, Vector3(1, 0.92 + 0.2 * _caso(Vector2(dove.x, dove.z)), 1)), Color(0, 0, 0, 1.0), stanza)
		lume(dove + Vector3(verso.x * 1.3, 2.9, verso.y * 1.3), 2.2, ALI.ovest.luce, 7.5)
		return
	posa(c, "pilastro_a" if acceso else "pilastro_b", "foglie", a(dove, giro), Color(0, 0, 0, 0.6 if acceso else 0.0), stanza)
	if acceso:
		lume(dove + Vector3(verso.x * 1.1, 5.4, verso.y * 1.1), 2.6, ALI[_tema(c, stanza)].luce, 10.0)


# ------------------------------------------------------------------ i ceri
## Ai Senza Luna qualcuno porta ancora un lume: un grappolo di ceri colati l'uno sull'altro, tre o quattro accesi, e la luce sulla pietra.
func _ceri(c: Cripta, p: Vector3, caso: float, stanza: String) -> void:
	var giro := caso * TAU * 3.0
	var k := 0.85 + 0.5 * fposmod(caso * 7.3, 1.0)
	posa(c, "ceri", "corpo", a(p, giro, k), NIENTE, stanza)
	for i in range(CERI.size()):
		if fposmod(caso * 5.7 + i * 0.37, 1.0) < 0.62:
			c._fiamma(p + Vector3(CERI[i][0], float(CERI[i][2]) + 0.005, CERI[i][1]).rotated(Vector3.UP, giro) * k, FIAMMA, 0.19, 0.0)
	lume(p + Vector3(0, 0.55, 0), 1.9, FUOCO, 4.6)


## di lato, in fondo, alto, grosso (metri)
const CERI := [[0.0, 0.0, 0.42, 0.045], [0.13, 0.05, 0.27, 0.040], [-0.12, 0.07, 0.33, 0.036], [0.05, -0.14, 0.18, 0.050], [-0.17, -0.08, 0.13, 0.042], [0.23, -0.07, 0.10, 0.038], [-0.04, 0.19, 0.20, 0.034]]


func forma(nome: String) -> Mesh:
	if nome == "ceri" and not _forme.has(nome):
		super("lapide_a")                     # (prima si legge il file: carica tutto lui se non c'è niente)
		_forme[nome] = _mesh_ceri()
	return super(nome)


## Ogni cero: la pozza di cera ai piedi, il fusto che si stringe, l'orlo colato. Colori e UV2 come quelli del file (giardino_corpo.gdshaderinc).
func _mesh_ceri() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(CERI.size()):
		var e: Array = CERI[i]
		var r: float = e[3]
		var profilo := [[r * 2.7, 0.0, 0.45], [r * 1.9, 0.022, 0.7], [r * 1.15, 0.05, 0.6], [r * 0.95, float(e[2]) * 0.8, 1.0], [r * 1.12, float(e[2]) - 0.012, 1.0], [r * 0.55, float(e[2]), 0.8], [0.0, float(e[2]) - 0.010, 0.4]]
		for j in range(profilo.size() - 1):
			for l in range(6):
				var q: Array = []
				for v in [[j, l], [j + 1, l], [j + 1, l + 1], [j, l + 1]]:
					var g := (int(v[1]) % 6) * TAU / 6.0 + i
					var s: Array = profilo[v[0]]
					var storto: float = 1.0 + 0.22 * sin(g * 2.0 + i * 1.7 + float(s[1]) * 9.0)
					q.append([Vector3(float(e[0]) + cos(g) * float(s[0]) * storto, s[1], float(e[1]) + sin(g) * float(s[0]) * storto), s[2]])
				for v in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(q[v][1], 0.0, 0.5, 12.0 / 15.0))
					st.set_uv(Vector2.ZERO)
					st.set_uv2(Vector2(0.13 * i, 0.0))
					st.add_vertex(q[v][0])
	st.generate_normals()
	return st.commit()


# ------------------------------------------------------------------ le cose in mezzo alle stanze
func bivio(_c: Cripta, _s: Dictionary, _root: Node3D) -> bool:
	return true                                       # in mezzo c'è la Fonte, e tanto basta


func ostacolo(c: Cripta, forma_: String, p: Vector3, rg: float, _root: Node3D, _col: Color) -> bool:
	var stanza: String = c._chiave
	var luce: Color = ALI[_tema(c, stanza)].luce
	var caso := _caso(Vector2(p.x, p.z))
	match forma_:
		"fontana":
			# tre mani di pietra tengono il pezzo più grande, e l'acqua che lo lava trabocca fra l'una e l'altra
			posa(c, "fontana", "fonte", a(p, 0.0, rg / 2.8), Color(0, 0, 0, 0.5), stanza)
			var acqua := MeshInstance3D.new()
			acqua.mesh = forma("fontana_acqua")
			acqua.transform = a(p, 0.0, rg / 2.8)
			var m := ShaderMaterial.new()
			m.shader = ACQUA
			var gocce := PackedVector4Array()
			for i in range(3):
				var g := PI * 1.5 + i * TAU / 3.0
				gocce.append(Vector4(p.x + cos(g) * 1.95, p.z + sin(g) * 1.95, 1.0, 0.0))
			gocce.append(Vector4.ZERO)
			m.set_shader_parameter("gocce", gocce)
			_fatte["acqua:" + stanza] = m
			acqua.material_override = m
			acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			acqua.visibility_range_end = Cripta.VISTA
			c.add_child(acqua)
			for i in range(3):
				var g2 := PI * 0.5 + i * TAU / 3.0
				lume(p + Vector3(cos(g2) * 3.2, 1.5, sin(g2) * 3.2), 3.4, Color(0.86, 0.88, 0.94), 12.0)
			lume(p + Vector3(0, 3.4, 0), 3.0, Color(0.88, 0.89, 0.94), 15.0)
			c._luce(p + Vector3(0, 3.0, 0), Color(0.90, 0.92, 0.98), 3.0, 18.0)
			_fasci.append([Transform3D(Basis().scaled(Vector3(2.2, 9.0, 1)), p + Vector3(0, 7.0, 0)), Color(0.70, 0.74, 0.80, 0.34)])
		"lanterna":
			posa(c, "lanterna_pietra", "corpo", a(p, caso * TAU, 1.0), Color(0, 0, 0, 1.0), stanza)
			c._fiamma(p + Vector3(0, 1.40, 0), FIAMMA, 0.26, 0.0)                         # le ha accese chi accende i ceri al campo: l'unica luce calda del giardino
			lume(p + Vector3(0, 1.55, 0), 2.8, FUOCO, 7.5)
		"colonna":
			var quale: String = ["colonna_intera", "colonna_rotta", "colonna_bassa", "colonna_rotta", "colonna_intera", "colonna_bassa"][int(round(p.x * 0.1 + p.z)) % 6]
			var k := rg / 1.1
			posa(c, quale, "corpo", a(p, floorf(caso * 4.0) * PI * 0.5 + 0.06, Vector3(k, k * (0.92 + 0.2 * caso), k)), Color(0, 0, 0, 0.8), stanza)
			if quale == "colonna_intera":
				lume(p + Vector3(0, 7.6 * k, 0), 3.2, luce, 12.0)
		"aiuola":
			if _tema(c, stanza) == "tesoro":
				# nella Serra i fiori sono tutti di vetro, e guardano il piedistallo vuoto: la campana col fiore vero adesso ce l'ha in testa il Custode
				posa(c, "aiuola_vetro", "foglie", a(p, 0.7, rg / 1.6), Color(0, 0, 0, 1.0), stanza)
				lume(p + Vector3(0.9, 0.9, 1.0), 1.5, luce, 8.0)
				lume(p + Vector3(-1.0, 3.2, -1.0), 1.5, Color(1.0, 0.86, 0.90), 9.0)
				c._luce(p + Vector3(0, 3.4, 0), Color(0.86, 0.96, 1.0), 1.5, 15.0)
				return true
			if _tema(c, stanza) != "centro":
				return false
			posa(c, "glicine_a", "foglie", a(p, caso * TAU, rg / 1.9), Color(0, 0, 0, 0.4), stanza)
			lume(p + Vector3(0.7, 1.25, 0.6), 2.6, luce, 7.0)
			lume(p + Vector3(0, 2.5, 0), 2.8, Color(0.95, 0.86, 1.0), 7.5)
			_petali(c, stanza, p, 3.4, 26)
		"lapide":
			# le due file si guardano; una sola pietra ha ancora la sua scheggia
			var sua := p.distance_to(Vector3(48, 0, 44)) < 1.0
			posa(c, "lapide_c" if sua else ("lapide_a" if caso < 0.62 else "lapide_b"), "foglie", a(p, (0.0 if p.z < 35.0 else PI) + (caso - 0.5) * 0.3, rg / 0.8), Color(0, 0, 0, 1.0), stanza)
			if sua:
				lume(p + Vector3(0, 1.3, -1.1), 4.2, Color(1.0, 0.95, 0.86), 9.0)
			if sua or caso > 0.42:
				var giu := 1.0 if p.z < 35.0 else -1.0
				_ceri(c, p + Vector3((caso - 0.5) * 1.3, 0, giu * (0.62 + 0.25 * caso)), caso, stanza)
		"albero":
			posa(c, "albero_appeso", "foglie", a(p, 0.6, rg / 1.1), Color(0, 0, 0, 0.8), stanza)
			lume(p + Vector3(0.2, 3.4, -0.6), 3.0, luce, 9.5)
			lume(p + Vector3(-1.4, 1.2, -1.2), 1.8, luce, 7.0)
		"altare":
			posa(c, "altare", "foglie", a(p, PI, rg / 1.5), Color(0, 0, 0, 1.0), stanza)
			lume(p + Vector3(0, 2.0, -1.0), 4.2, luce, 11.0)
			for i in range(5):
				_ceri(c, p + Vector3([-2.1, 2.2, -1.3, 1.5, 0.3][i], 0, [-0.5, -0.8, -1.7, -2.0, -2.3][i]), _caso(Vector2(i, 2.7)), stanza)
		"pilastro":
			posa(c, "glicine_b", "foglie", a(p, caso * TAU, rg / 0.9), NIENTE, stanza)
			lume(p + Vector3(0, 2.5, 0), 2.6, Color(0.92, 0.84, 1.0), 7.0)
			_petali(c, stanza, p, 3.0, 18)
		"fungo":
			var quale2: String = ["fungo_a", "fungo_c", "fungo_b"][int(caso * 2.99)]
			var tinta: float = [0.0, 0.75, 0.30][int(fposmod(caso * 13.0, 1.0) * 2.99)]
			posa(c, quale2, "foglie", a(p, caso * TAU * 3.0, rg / 1.4 * (0.94 + 0.10 * caso)), Color(tinta, 0, 0, 0), stanza)
			lume(p + Vector3(0, 1.7, 0), 3.4, luce.lerp(Color(0.86, 0.70, 0.66), tinta), 9.5)
			lume(p + Vector3(0, 0.42, 0), 1.8, Color(1.0, 0.82, 0.50), 4.6)                            # sotto il cappello la luce è gialla, e tinge l'erba attorno al gambo
			if stanza == "cerchio" and not _dette.has("cerchio"):
				# il cerchio: fra un fungo grande e l'altro, un giro di piccoli
				_dette["cerchio"] = true
				for i in range(34):
					var g := TAU * i / 34.0
					var k2 := _caso(Vector2(i, 5.0))
					posa(c, "funghetti_a", "foglie", a(Vector3(-48.0 + cos(g) * (4.7 + 0.5 * k2), 0, 76.5 + sin(g) * (4.7 + 0.5 * k2)), k2 * TAU, 0.42 + 0.35 * k2), Color(k2 * 0.8, 0, 0, 0), stanza)
				for i in range(6):
					var g3 := TAU * (i + 0.5) / 6.0
					lume(Vector3(-48.0 + cos(g3) * 4.6, 0.7, 76.5 + sin(g3) * 4.6), 1.7, luce, 6.0)
		_:
			return false
	return true


## La soglia: il cancello da cui si è entrati, chiuso alle spalle. È una porta a luna come le altre, con due ante di ferro; dietro si vede il bosco.
func ingresso(c: Cripta, s: Dictionary, root: Node3D) -> bool:
	var r: Array = s.r
	var t := {"c": Vector2((float(r[0]) + float(r[2])) * 0.5, float(r[1])), "d": Vector2(1, 0), "n": Vector2(0, 1), "oriz": true, "lung": 6.0, "stanza": s, "root": root}
	_porte.append({"t": t, "k": 1.0, "r": R_PORTA, "y": Y_PORTA, "chiave": String(s.id), "ala": ""})
	posa(c, "cancello_ingresso", "porta", a(c._pm(t, 0, -0.22, 0), c._yaw_muro(t)), NIENTE, String(s.id))
	lume(c._pm(t, 0, 1.4, 2.6), 2.2, ALI[""].luce, 8.0)
	return true


## Lo scrigno della Serra: il davanti guarda il mezzo della stanza, e il coperchio si alza piano (lo muove `Cripta.aggiorna_stato`, come sempre).
func tesoro(c: Cripta, p: Vector3, root: Node3D) -> bool:
	const M := 0.98
	var s: Dictionary = c._stanza_a(Vector2(p.x, p.z))
	var di_che := "foglie:%s:%s" % [String(s.get("id", "resto")), _tema(c, String(s.get("id", "")))]
	var giro := 0.0
	if s.has("r"):
		giro = atan2((float(s.r[0]) + float(s.r[2])) * 0.5 - p.x, (float(s.r[1]) + float(s.r[3])) * 0.5 - p.z)
	nodo("scrigno", di_che, root, a(p, giro, M))
	var fermo := Node3D.new()
	fermo.transform = a(p, giro)
	c.add_child(fermo)
	var coperchio := Node3D.new()
	coperchio.position = Vector3(0, 1.05, -0.565) * M
	fermo.add_child(coperchio)
	nodo("scrigno_coperchio", di_che, coperchio, a(Vector3.ZERO, 0.0, M))
	c._mobili["__scrigno"] = [{"nodo": coperchio, "chiuso": Vector3.ZERO, "aperto": Vector3(-1.25, 0, 0)}]
	lume(p + Vector3(sin(giro) * 1.7, 1.7, cos(giro) * 1.7), 2.8, Color(1.0, 0.92, 0.84), 7.0)
	# aperto, i semi di luna fanno luce
	c._accesi["tes"] = [_chiarore(c, p + Vector3(0, 1.5, 0), Vector3(3.6, 3.0, 3.6), Color(1.0, 0.86, 0.62, 0.36), Color(1.0, 0.90, 0.74), 4.6, 9.0)]
	return true


## La coppa del Ritorno: un fiore di pietra. La scheggia che ci sta dentro è spenta finché il gruppo non arriva fin lì.
func ritorno(c: Cripta, rt: Dictionary, p: Vector3, root: Node3D) -> bool:
	var stanza := String(c._stanza_a(Vector2(p.x, p.z)).get("id", "resto"))
	var ala := _tema(c, stanza)
	nodo("coppa_ritorno", "foglie:%s:%s" % [stanza, ala], root, a(p, 0.5))
	nodo("coppa_scheggia", "spenta:%s:%s" % [stanza, ala], root, a(p, 0.5))
	var acceso := _chiarore(c, p + Vector3(0, 1.75, 0), Vector3(3.0, 3.4, 3.0), Color(1.0, 0.72, 0.40, 0.40), Color(1.0, 0.82, 0.58), 4.6, 11.0)
	nodo("coppa_scheggia", "corpo:%s:%s" % [stanza, ala], acceso, a(p + Vector3(0, -0.04, 0), 0.5, 1.03))
	c._accesi["rit:" + String(rt.id)] = [acceso]
	return true


## Quello che si accende quando lo dice il server: un alone e una luce vera, insieme e spenti.
func _chiarore(c: Cripta, dove: Vector3, largo: Vector3, alone: Color, luce: Color, forza: float, fino: float) -> Node3D:
	var n := Node3D.new()
	c.add_child(n)
	c._multi(QuadMesh.new(), c._luce_mat(1, true, 1.0), [[Transform3D(Basis().scaled(largo), dove), alone]], n)
	var l := OmniLight3D.new()
	l.light_color = luce
	l.light_energy = forza
	l.omni_range = fino
	l.position = dove + Vector3(0, 0.6, 0)
	n.add_child(l)
	n.visible = false
	return n


## La Serra: le ossa del tetto coi vetri rimasti, e le campane appese coi loro fiori.
func _serra(c: Cripta) -> void:
	for s in c._stanze:
		if String(s.id) != "serra":
			continue
		var r: Array = s.r
		var m := Vector3((float(r[0]) + float(r[2])) * 0.5, 0, (float(r[1]) + float(r[3])) * 0.5)
		var k := Vector3((float(r[2]) - float(r[0])) / 22.0, 1, (float(r[3]) - float(r[1])) / 19.0)
		for q in ["serra_tetto|foglie", "serra_tetto_vetri|vetri"]:
			var d: PackedStringArray = q.split("|")
			nodo(d[0], "%s:serra:tesoro" % d[1], c, a(m, 0.0, k), 95.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for q in CAMPANE:
			var p := m + Vector3(float(q[0]) * k.x, float(q[2]), float(q[1]) * k.z)
			var tr := a(p, _caso(Vector2(q[0], q[1])) * TAU, float(q[3]))
			posa(c, "campana_" + String(q[4]), "foglie", tr, Color(0, 0, 0, 1.0), "serra")
			posa(c, "campana_vetro", "campane", tr, NIENTE, "serra")
			lume(p + Vector3(0, -0.35, 0), 1.5 * float(q[3]), LUCI_CAMPANE[q[4]], 5.0 + 1.5 * float(q[3]))                # sotto il piattino: dentro la campana bruciava il fiore


## I petali che cadono attorno a un punto: un mucchio solo per stanza (lo fa `chiudi`), li muove lo shader.
func _petali(_c: Cripta, stanza: String, p: Vector3, raggio: float, quanti: int) -> void:
	if not _cadono.has(stanza):
		_cadono[stanza] = []
	for i in range(quanti):
		var g := _caso(Vector2(p.x + i, p.z), 1.0) * TAU
		(_cadono[stanza] as Array).append(p + Vector3(cos(g), 0, sin(g)) * raggio * sqrt(_caso(Vector2(p.x, p.z + i), 2.0)))


## Il viale coperto: gli archi di legno col glicine, da muro a muro.
func _viale(c: Cripta) -> void:
	for s in c._stanze:
		if String(s.tipo) != "corridoio" or _tema(c, String(s.id)) != "centro":
			continue
		var r: Array = s.r
		var lungo_z: bool = float(r[3]) - float(r[1]) >= float(r[2]) - float(r[0])
		var largo: float = (float(r[2]) - float(r[0])) if lungo_z else (float(r[3]) - float(r[1]))
		var da: float = float(r[1]) if lungo_z else float(r[0])
		var fin: float = float(r[3]) if lungo_z else float(r[2])
		var mezzo: float = ((float(r[0]) + float(r[2])) if lungo_z else (float(r[1]) + float(r[3]))) * 0.5
		var quanti := maxi(1, int((fin - da) / 4.4))
		for i in range(quanti):
			var v: float = da + (fin - da) * (i + 0.5) / quanti
			var p := Vector3(mezzo, 0, v) if lungo_z else Vector3(v, 0, mezzo)
			posa(c, "pergola", "foglie", a(p, 0.0 if lungo_z else PI * 0.5, Vector3(largo / 8.0, 1, 1)), NIENTE, String(s.id))
			lume(p + Vector3(0, 3.6, 0), 2.0, ALI.centro.luce, 8.0)
			_petali(c, String(s.id), p, largo * 0.45, 16)


## Il Cancello delle Spine: due rovi che si tengono, e il bocciolo che fa da serratura.
func cancello(c: Cripta, n: Node3D, larg: float, lungo_x: bool, _col: Color) -> bool:
	var stanza := ""
	for s in c._stanze:
		if s.has("porta") and String(s.tipo) == "cancello":
			stanza = String(s.id)
			var m := Vector3((float(s.r[0]) + float(s.r[2])) * 0.5, 0, (float(s.r[1]) + float(s.r[3])) * 0.5)
			for lato in [-1.0, 1.0]:
				lume(m + Vector3(0, 2.9, lato * 2.1) if lungo_x else m + Vector3(lato * 2.1, 2.9, 0), 2.2, ALI.centro.luce, 7.5)
	nodo("cancello_spine", "porta:%s:%s" % [stanza, _tema(c, stanza)], n, a(Vector3.ZERO, 0.0 if lungo_x else PI * 0.5, Vector3(larg / 6.0, 1, 1)))
	return true


## Una strada chiusa: la porta a luna c'è, ma l'hanno presa i rovi, e un tronco le è caduto di traverso.
func frana(c: Cripta, f: Dictionary, t: Dictionary, _col: Color) -> bool:
	var stanza := String(c._stanza_a(t.c + t.n * 1.0).get("id", ""))
	if stanza == "":
		return false
	var k: float = float(f.w) / 6.0
	_porte.append({"t": t, "k": k, "r": R_PORTA * k, "y": Y_PORTA * k, "chiave": stanza, "ala": String(f.get("ala", "")) if ALI.has(String(f.get("ala", ""))) else ""})
	posa(c, "frana_rovi", "porta", a(c._pm(t, 0, 0, 0), c._yaw_muro(t), Vector3(k, k, 1)), Color(0, 0, 0, 0.6), stanza)
	lume(c._pm(t, -1.1 * k, 1.1, 0.9), 2.8, ALI[_tema(c, stanza)].luce, 7.5)
	return true


## Le trappole. Sulla passerella i fuochi fatui, nel bosco le stelle di terra: si gonfiano prima di buttare le spore (vedi `scatta`).
func pericolo(c: Cripta, tr: Dictionary, root: Node3D, _col: Color) -> bool:
	var id := String(tr.id)
	var p := Vector3(float(tr.x), 0, float(tr.z))
	var stanza := String(c._stanza_a(Vector2(p.x, p.z)).get("id", "resto"))
	if id.begins_with("fatu"):
		# sulla passerella: un buco fra le assi, e i fuochi freddi che ne escono
		_scattano[id] = nodo("fuochi_fatui", "fatui:%s:%s" % [stanza, _tema(c, stanza)], root, a(p, p.z, float(tr.r) / 2.6))
		lume(p + Vector3(0, 1.3, 0), 2.8, Color(0.84, 0.86, 0.62), 6.5)
		return true
	if not id.begins_with("spor"):
		return false
	_scattano[id] = nodo("stella_di_terra", "corpo:%s:%s" % [stanza, _tema(c, stanza)], root, a(p, p.x + p.z, float(tr.r) / 2.0))
	lume(p + Vector3(0, 1.0, 0), 2.0, ALI.ovest.luce, 5.5)
	return true


func scatta(_c: Cripta, id: String, fra: float) -> void:
	var n: Node3D = _scattano.get(id)
	if n == null or not is_instance_valid(n):
		return
	if not n.has_meta("misura"):
		n.set_meta("misura", absf(n.scale.x))                  # quella di partenza: chi scatta di nuovo mentre torna giù non cresce ogni volta
	var k: float = n.get_meta("misura")
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(k * 1.05, k * 1.9, k * 1.05), maxf(fra, 0.1)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(n, "scale", Vector3(k * 0.96, k * 0.55, k * 0.96), 0.12)
	t.tween_property(n, "scale", Vector3(k, k, k), 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ l'acqua
## L'orlo verso l'acqua: sulla passerella la corda fra i pali, con una lanternina ogni due; sulla riva i sassi e le canne.
func parapetto(c: Cripta, t: Dictionary) -> bool:
	var assi: bool = String(t.stanza.tipo) == "ponte"
	var L: float = t.lung
	var q := maxi(1, int(round(L / 3.1)))
	var giro: float = c._yaw_muro(t)
	var destra := 1.0 if not _alla_rovescia(c, t) else -1.0
	for k in range(q):
		var al: float = -L * 0.5 + L / q * (k + 0.5)
		if assi:
			posa(c, "sponda_assi", "foglie", a(c._pm(t, al, 0, 0), giro, Vector3(L / q / 3.1, 1, 1)))
			if k % 2 == (0 if destra > 0.0 else 1):
				var palo: Vector3 = c._pm(t, al - destra * L / q * 0.5, -0.09, 0)
				posa(c, "lanternina", "foglie", a(palo, giro), Color(0, 0, 0, 1.0))
				lume(palo + Vector3(t.n.x * 0.5, 1.5, t.n.y * 0.5), 2.0, Color(0.95, 1.0, 0.88), 6.0)
		else:
			posa(c, "riva_a" if _caso(t.c + t.d * al) < 0.5 else "riva_b", "foglie", a(c._pm(t, al, 0, 0), giro, Vector3(L / q / 3.1, 1, 1)))
	if assi:
		posa(c, "palo_assi", "foglie", a(c._pm(t, destra * L * 0.5, 0, 0), giro))
	return true


## Lo stagno: la luna è caduta qui. Sul fondo se ne vede il disco rotto, e il pezzo più grande spunta ancora dall'acqua; attorno ninfee e lucciole.
func vuoto(c: Cripta, r: Array) -> bool:
	var q := Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1]))
	for fatta in _acque:
		if (fatta as Rect2).grow(1.1).encloses(q):
			return true                                   # la passerella marcita: l'acqua c'è già
	_acque.append(q)
	var y := float(c._T.fondo)
	var mi := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = q.size + Vector2(2, 2)
	piano.subdivide_width = int(q.size.x / 6.0)
	piano.subdivide_depth = int(q.size.y / 6.0)
	mi.mesh = piano
	mi.position = Vector3(q.get_center().x, y, q.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = ACQUA
	m.set_shader_parameter("pelle_luna", PELLI.pelle_luna)
	m.set_shader_parameter("luce", ALI.est.luce)
	var luna_ := Vector3(q.position.x + q.size.x * 0.775, 0, q.get_center().y)
	m.set_shader_parameter("sommersa", Vector4(luna_.x - 1.5, luna_.z, minf(q.size.x, q.size.y) * 0.44, 2.2))
	_fatte["acqua:stagno"] = m
	_rett["stagno"] = r
	mi.material_override = m
	c.add_child(mi)
	nodo("luna_sommersa", "sommersa:stagno:est", c, a(luna_, 0.0, 1.0), 110.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lume(luna_ + Vector3(-6.4, 1.3, -2.0), 2.4, Color(0.86, 0.96, 1.0), 15.0)
	lume(luna_ + Vector3(1.0, 4.6, -7.5), 1.8, ALI.est.luce, 14.0)
	c._luce(luna_ + Vector3(-5.0, 3.2, 0), Color(0.70, 0.86, 1.0), 1.5, 20.0)
	for lato in [-1.0, 1.0]:
		var x: float = q.get_center().x + lato * (q.size.x * 0.5 + 0.5)
		var n := int(round(q.size.y / 3.1))
		for i in range(n):
			posa(c, "riva_a" if _caso(Vector2(x, i)) < 0.5 else "riva_b", "foglie", a(Vector3(x, 0, q.position.y + q.size.y / n * (i + 0.5)), atan2(lato, 0.0), Vector3(q.size.y / n / 3.1, 1, 1)), NIENTE, "stagno")
		n = int(round(q.size.y / CAMPATA))
		for i in range(n):
			var tr := a(Vector3(x + lato * 1.7, -0.15, q.position.y + q.size.y / n * (i + 0.5)), atan2(-lato, 0.0), Vector3(q.size.y / n / CAMPATA, 1, 1))
			posa(c, ["siepe_onda", "siepe_gobba", "siepe_onda_s"][i % 3], "foglie", tr, NIENTE, "stagno")
			posa(c, "zoccolo_a", "foglie", tr, NIENTE, "stagno")
	for i in range(64):
		var p := Vector3(q.position.x + 0.8 + _caso(Vector2(i, 1.0)) * (q.size.x - 1.6), y + 0.015, q.position.y + 0.8 + _caso(Vector2(i, 2.0)) * (q.size.y - 1.6))
		if not c._stanza_a(Vector2(p.x, p.z)).is_empty() or Vector2(p.x, p.z).distance_to(Vector2(luna_.x, luna_.z)) < 6.4 or fposmod(p.x * 0.21 + p.z * 0.13, 1.0) > 0.55:
			continue
		posa(c, "ninfee_a" if i % 2 == 0 else "ninfee_b", "acqua", a(p, _caso(Vector2(i, 3.0)) * TAU, 0.8 + 0.5 * _caso(Vector2(i, 4.0))), NIENTE, "stagno")
	for i in range(46):
		var k := 0.14 + 0.12 * _caso(Vector2(i, 6.0))
		c._aloni_su.append([Transform3D(Basis().scaled(Vector3(k, k, k)), Vector3(q.position.x + _caso(Vector2(i, 7.0)) * q.size.x, 0.1 + 2.3 * _caso(Vector2(i, 8.0)), q.position.y + _caso(Vector2(i, 9.0)) * q.size.y)), Color(0.95, 0.80, 0.34, 0.95)])
	c._nebbie.append([Transform3D(Basis().scaled(Vector3(q.size.x + 2.0, 1, q.size.y + 2.0)), Vector3(q.get_center().x, 0.1, q.get_center().y)), Color(c._T.nebbia.r, c._T.nebbia.g, c._T.nebbia.b, 0.20)])
	return true


## La Terrazza dell'Eclissi: in fondo la Porta della Luna, che la Dama sta rimettendo insieme coi pezzi ritrovati, saldati con l'oro; ne manca uno. La scala, le ciotole e i pezzi ancora da
## mettere stanno lì davanti; altri aspettano sospesi sopra la terrazza.
func sala_boss(c: Cripta, s: Dictionary, root: Node3D) -> bool:
	var r: Array = s.r
	var cx := (float(r[0]) + float(r[2])) * 0.5
	var z2 := float(r[3])
	var stanza := String(s.id)
	var luce: Color = ALI.boss.luce
	var boss: Dictionary = c.composta.boss
	var porta := Vector3(cx, 0, z2 - 2.0)
	var grande := nodo("porta_grande", "porta_grande:%s:boss" % stanza, root, a(porta, PI), 140.0)
	grande.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	posa(c, "gradini", "corpo", a(porta + Vector3(0, 0, -0.5), PI), NIENTE, stanza)
	posa(c, "scala_bambu", "corpo", Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.24), porta + Vector3(2.9, 0.25, -2.75)), NIENTE, stanza)
	for q in [[-6.6, -2.2, 1.5, 0], [-7.6, -1.3, 0.9, 1], [-5.7, -3.0, 0.7, 2], [6.9, -1.9, 1.7, 2], [5.9, -2.9, 0.8, 0], [8.0, -2.6, 0.6, 1], [-2.2, -3.6, 0.5, 1], [0.9, -2.0, 0.55, 2]]:
		var k: float = q[2]
		var y := 0.45 if absf(q[0]) < 5.5 and q[1] > -2.4 else (0.15 if absf(q[0]) < 8.6 else 0.0)
		posa(c, "frammento_%d" % (int(q[3]) + 1), "corpo", Transform3D(Basis.from_euler(Vector3(q[0] * 0.13, q[0] * 1.7, q[1] * 0.2)).scaled(Vector3.ONE * k), porta + Vector3(q[0], y + 0.30 * k, q[1])), Color(0, 0, 0, 0.2), stanza)
	lume(porta + Vector3(0, 6.4, -6.5), 4.6, luce, 21.0)
	lume(porta + Vector3(-6.6, 1.3, -3.6), 1.7, luce, 9.0)
	lume(porta + Vector3(6.8, 1.3, -3.4), 1.7, luce, 9.0)
	lume(porta + Vector3(0, 2.0, -5.0), 1.5, Color(1.0, 0.84, 0.60), 9.0)
	c._luce(Vector3(cx, 5.5, z2 - 6.5), Color(0.92, 0.90, 1.0), 6.0, 18.0)
	c._luce(Vector3(float(boss.x), 5.0, float(boss.z)), Color(1.0, 0.94, 0.95), 6.5, 24.0)
	for k in range(16):
		var g := TAU * k / 16.0
		var caso := _caso(Vector2(k, 3.0))
		var p := Vector3(float(boss.x) + cos(g) * (10.0 + 4.0 * caso), 5.0 + 2.6 * _caso(Vector2(k, 9.0)), float(boss.z) + sin(g) * (10.0 + 4.0 * caso))
		posa(c, "frammento_%d" % (k % 3 + 1), "sospese", a(p, caso * TAU, 0.8 + 0.7 * caso), Color(0, 0, 0, 0.3), stanza)
		if k % 4 == 1:
			lume(p, 2.6, luce, 10.0)
	_fasci.append([Transform3D(Basis().scaled(Vector3(6.0, 16.0, 1)), Vector3(float(boss.x), 8.0, float(boss.z))), Color(0.86, 0.84, 1.0, 0.24)])
	return true


# ------------------------------------------------------------------ fuori: il bosco e i pezzi che nessuno ha raccolto
func fuori(c: Cripta) -> bool:
	var mn: Array = c.composta.boundsMin
	var mx: Array = c.composta.boundsMax
	var bordo := 34.0
	var x1 := float(mn[0]) - bordo
	var z1 := float(mn[1]) - bordo
	var x2 := float(mx[0]) + bordo
	var z2 := float(mx[1]) + bordo
	var rett: Array = []
	for st in c._stanze:
		rett.append(st.r)
	_suolo(c, x1, z1, x2, z2)
	for q in CADUTE:
		var verso: Vector2 = q[3] - q[0]
		var n := nodo(q[1], "caduta:bosco:", c, a(Vector3(q[0].x, float(q[4]), q[0].y), atan2(verso.x, verso.y), q[2]), 160.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var file_: Dictionary = {}
	var larghi: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.id_prova) + 77
	var tutti: Array = rett + c.composta.vuoti
	for i in range(1500):
		var q := Vector2(rng.randf_range(x1, x2), rng.randf_range(z1, z2))
		var vicino := 1e9
		for rr in tutti:
			var dx := maxf(maxf(float(rr[0]) - q.x, q.x - float(rr[2])), 0.0)
			var dz := maxf(maxf(float(rr[1]) - q.y, q.y - float(rr[3])), 0.0)
			vicino = minf(vicino, Vector2(dx, dz).length())
		if vicino < 2.6 or vicino > 30.0:
			continue
		var sc := rng.randf_range(0.62, 1.12) * (1.0 + 0.25 * clampf(vicino / 30.0, 0.0, 1.0))
		var giro := rng.randf() * TAU
		var caso := rng.randf()
		var alto := rng.randf_range(0.9, 1.2)
		var libero := true
		for st in c._stanze:                                   # davanti al cancello resta il sentiero da cui si è venuti
			if String(st.tipo) == "ingresso" and absf(q.x - (float(st.r[0]) + float(st.r[2])) * 0.5) < 5.0 and q.y < float(st.r[1]) and q.y > float(st.r[1]) - 15.0:
				libero = false
		for k in CADUTE:                                       # attorno ai pezzi di luna gli alberi sono andati giù
			if q.distance_to(k[0]) < (6.6 if k[1] == "luna_caduta_a" else 5.4) * float(k[2]):
				libero = false
		if not libero:
			continue
		var quale: String = PINI_VICINI[int(caso * PINI_VICINI.size())] if vicino < 9.0 else PINI_LONTANI[int(caso * PINI_LONTANI.size())]
		var statura := fposmod(caso * 37.0, 1.0)               # il bosco non è un esercito: uno su otto è vecchio e altissimo, uno su cinque è giovane
		sc *= 1.42 if statura > 0.87 else (0.66 if statura < 0.20 else 0.88 + 0.30 * statura)
		if not larghi.has(quale):
			var mr := forma(quale).get_aabb()
			larghi[quale] = maxf(maxf(-mr.position.x, mr.end.x), maxf(-mr.position.z, mr.end.z))
		if float(larghi[quale]) * sc > vicino + 0.5:           # i rami finirebbero dentro il giardino: al suo posto uno stretto
			quale = "pino_3"
			sc = minf(sc, (vicino + 0.5) / 2.8)
		if not file_.has(quale):
			file_[quale] = []
		file_[quale].append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(sc, sc * alto, sc)), Vector3(q.x, -0.1, q.y)))
	var m := ShaderMaterial.new()
	m.shader = PINO
	_fatte["pini"] = m
	for quale in file_:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = forma(quale)
		mm.instance_count = file_[quale].size()
		for i in range(file_[quale].size()):
			mm.set_instance_transform(i, file_[quale][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = quale
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.0
		c.add_child(mi, true)
	return true


## Il suolo del bosco, a riquadri di quattro metri: salta quelli che toccano lo stagno.
func _suolo(c: Cripta, x1: float, z1: float, x2: float, z2: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var passo := 4.0
	for i in range(int(floor(x1 / passo)), int(ceil(x2 / passo))):
		for j in range(int(floor(z1 / passo)), int(ceil(z2 / passo))):
			var x := i * passo
			var z := j * passo
			var salta := false
			for v in c.composta.vuoti:
				if x < float(v[2]) and x + passo > float(v[0]) and z < float(v[3]) and z + passo > float(v[1]):
					salta = true
			if salta:
				continue
			for q in [Vector3(x, 0, z), Vector3(x + passo, 0, z), Vector3(x + passo, 0, z + passo), Vector3(x, 0, z), Vector3(x + passo, 0, z + passo), Vector3(x, 0, z + passo)]:
				st.add_vertex(q + Vector3(0, -0.06, 0))
	var ms := MeshInstance3D.new()
	ms.mesh = st.commit()
	ms.material_override = Edifici.mat(Color(0.050, 0.048, 0.036), 1.0)
	ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(ms)


# ------------------------------------------------------------------ alla fine
func chiudi(c: Cripta) -> void:
	_o3 = Vector3(c.origine.x, 0, c.origine.y)
	_vesti_porte(c)
	_vesti_muri(c)
	_viale(c)
	_serra(c)
	posa(c, "cratere", "foglie", a(Vector3(CRATERE.x, 0, CRATERE.y), 0.6), Color(0, 0, 0, 0.8), "radura")
	lume(Vector3(CRATERE.x, 0.5, CRATERE.y), 1.5, Color(0.86, 1.0, 0.96), 4.5)
	for s in MEZZELUNE:                                # nel pezzo che manca all'intarsio è cresciuto un ciuffo
		var mz: Vector4 = MEZZELUNE[s]
		var o := Vector2(-0.62, 0.52) * mz.z * 0.86
		posa(c, "ciuffo", "foglie", a(Vector3(mz.x + cos(mz.w) * o.x - sin(mz.w) * o.y, 0, mz.y + sin(mz.w) * o.x + cos(mz.w) * o.y), mz.w, mz.z / 3.8), NIENTE, s)
	for s in _fila:
		var ala := "est" if String(s) == "stagno" else _tema(c, String(s))
		for k in _fila[s]:
			var chi: PackedStringArray = String(k).split("|")
			var tutti: Array = _fila[s][k]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = forma(chi[0])
			mm.instance_count = tutti.size()
			for i in range(tutti.size()):
				mm.set_instance_transform(i, tutti[i][0])
				mm.set_instance_custom_data(i, tutti[i][1])
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%s" % [chi[0], s]
			mi.multimesh = mm
			mi.material_override = materia("%s:%s:%s" % [chi[1], s, ala])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = Cripta.VISTA + 20.0
			c._radice(String(s)).add_child(mi, true)
	_fila.clear()
	for s in _cadono:
		var mp := MultiMesh.new()
		mp.transform_format = MultiMesh.TRANSFORM_3D
		mp.use_custom_data = true
		mp.mesh = forma("petalo")
		mp.instance_count = _cadono[s].size()
		for i in range(_cadono[s].size()):
			var p: Vector3 = _cadono[s][i]
			mp.set_instance_transform(i, Transform3D(Basis(), p))
			mp.set_instance_custom_data(i, Color(_caso(Vector2(p.x, p.z), 4.0), _caso(Vector2(p.x, p.z), 5.0), _caso(Vector2(p.x, p.z), 6.0), _caso(Vector2(p.x, p.z), 7.0)))
		var np := MultiMeshInstance3D.new()
		np.name = "petali_" + String(s)
		np.multimesh = mp
		var mat := ShaderMaterial.new()
		mat.shader = PETALI
		_fatte["petali:" + String(s)] = mat
		np.material_override = mat
		np.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		np.extra_cull_margin = 6.0
		np.visibility_range_end = 45.0
		c._radice(String(s)).add_child(np, true)
	# via i cespi, le lanterne e i fili di prima, e i tondi di luce a terra: qui la luce sta nelle schegge di luna
	c._cespi.clear()
	c._lanterne.clear()
	c._fili.clear()
	var lame: Array = []
	for i in range(0, c._fasci.size(), 3):
		var q: Array = c._fasci[i]
		lame.append([q[0], Color(q[1].r, q[1].g, q[1].b, q[1].a * 0.6)])
	c._fasci.clear()
	c._fasci.append_array(lame + _fasci)
	c._aloni.clear()
	c._aloni_su = c._aloni_su.filter(func(q): return (q[0] as Transform3D).basis.get_scale().x < 0.3)          # restano le lucciole
	_pavimenti(c)
	for q in CADUTE:
		lume(Vector3(q[0].x, float(q[4]) + 4.0 * float(q[2]), q[0].y) + Vector3(q[3].x - q[0].x, 0, q[3].y - q[0].y).normalized() * 8.5 * float(q[2]), 4.2, Color(0.80, 0.78, 1.0), 26.0)
	for nome in _fatte:
		_porta_lumi(c, _fatte[nome], String(nome).split(":")[1] if ":" in String(nome) else "bosco")


## Il pavimento di ogni stanza: un materiale a testa, coi lumi suoi e, dove c'è, la mezzaluna.
func _pavimenti(c: Cripta) -> void:
	var di := {}
	for k in c._mat_ala:
		di[c._mat_ala[k].pav] = String(k)
	for mi in c.get_children():
		if not (mi is MeshInstance3D and di.has(mi.material_override)):
			continue
		var s := _stanza_del(c, (mi.mesh as Mesh).get_aabb())
		var ala: Dictionary = ALI.get(di[mi.material_override], ALI[""])
		var m := ShaderMaterial.new()
		m.shader = PAVIMENTO
		var come := {"lastre": LASTRE, "ciottoli": CIOTTOLI, "pelle_luna": PELLI.pelle_luna, "pelle_foglie": PELLI.pelle_foglie, "colore": ala.pav, "muschio": ala.muschio, "luce": ala.luce, "notte": ala.notte, "erba": ala.erba, "petali": ala.petali, "intarsio": MEZZELUNE.get(s, Vector4.ZERO)}
		for p in come:
			m.set_shader_parameter(p, come[p])
		for st in c._stanze:
			if String(st.id) == s and String(st.tipo) == "ponte":
				m.set_shader_parameter("assi", 1.0)
		if s == "serra":
			m.set_shader_parameter("piastre", 1.0)
			m.set_shader_parameter("fascia", 0.0)
		if s == "radura":                                      # qui era caduto un pezzo: il fosso, il solco e le orme di chi se l'è portato via
			m.set_shader_parameter("cratere", Vector4(CRATERE.x, CRATERE.y, CRATERE.z, 0))
			m.set_shader_parameter("portato", Vector4(CRATERE.x, CRATERE.y, -45.0, 49.5))
		var vie := _sentieri(c, s)
		m.set_shader_parameter("quanti_sentieri", vie.size())
		vie.resize(6)
		m.set_shader_parameter("sentieri", vie)
		mi.material_override = m
		_fatte["pavimento:" + s] = m


## Dove si cammina in una stanza: da ogni porta al punto in mezzo a tutte (o da una all'altra, se sono due).
func _sentieri(c: Cripta, stanza: String) -> PackedVector4Array:
	var vie := PackedVector4Array()
	var r: Array = []
	for s in c._stanze:
		if String(s.id) == stanza:
			r = s.r
	if r.is_empty():
		return vie
	var qui: Array = []
	for p in _porte:
		var q: Vector2 = p.t.c
		if q.x > float(r[0]) - 1.6 and q.x < float(r[2]) + 1.6 and q.y > float(r[1]) - 1.6 and q.y < float(r[3]) + 1.6 and qui.all(func(e): return q.distance_to(e) > 3.0):
			qui.append(q)
	if qui.size() == 1:
		vie.append(Vector4(qui[0].x, qui[0].y, (float(r[0]) + float(r[2])) * 0.5, (float(r[1]) + float(r[3])) * 0.5))
	elif qui.size() == 2:
		vie.append(Vector4(qui[0].x, qui[0].y, qui[1].x, qui[1].y))
	elif qui.size() > 2:
		var mezzo := Vector2.ZERO
		for q in qui:
			mezzo += q / qui.size()
		for q in qui.slice(0, 6):
			vie.append(Vector4(q.x, q.y, mezzo.x, mezzo.y))
	return vie


func _stanza_del(c: Cripta, r: AABB) -> String:
	var q := r.get_center()
	for s in c._stanze:
		if q.x > float(s.r[0]) and q.x < float(s.r[2]) and q.z > float(s.r[1]) and q.z < float(s.r[3]) and absf(r.size.x - (float(s.r[2]) - float(s.r[0]))) < 2.5 and absf(r.size.z - (float(s.r[3]) - float(s.r[1]))) < 2.5:
			return String(s.id)
	return "resto"


## Dà a un materiale i lumi che arrivano alla sua stanza (i più vicini e i più forti, se sono troppi). Il bosco prende soltanto quelli delle schegge cadute.
func _porta_lumi(c: Cripta, m: ShaderMaterial, stanza: String) -> void:
	var r: Array = _rett.get(stanza, [])
	for s in c._stanze:
		if String(s.id) == stanza:
			r = s.r
	var scelti: Array = []
	for q in _lumi:
		var p: Vector3 = q[0]
		if stanza == "bosco":
			if float(q[3]) > 20.0:
				scelti.append([0.0, q])
			continue
		var fuori_ := 0.0
		if not r.is_empty():
			fuori_ = Vector2(maxf(maxf(float(r[0]) - p.x, p.x - float(r[2])), 0.0), maxf(maxf(float(r[1]) - p.z, p.z - float(r[3])), 0.0)).length()
		if fuori_ < float(q[3]) * 0.85:
			scelti.append([fuori_ / float(q[3]) - 0.02 * float(q[1]), q])
	scelti.sort_custom(func(x, y): return x[0] < y[0])
	if scelti.size() > TANTI_LUMI:
		scelti.resize(TANTI_LUMI)
	var dove := PackedVector4Array()
	var come := PackedVector4Array()
	for e in scelti:
		var q: Array = e[1]
		var col: Color = (q[2] as Color).srgb_to_linear()
		dove.append(Vector4(q[0].x, q[0].y, q[0].z, q[1]))
		come.append(Vector4(col.r, col.g, col.b, q[3]))
	m.set_shader_parameter("quanti_lumi", dove.size())
	dove.resize(TANTI_LUMI)
	come.resize(TANTI_LUMI)
	m.set_shader_parameter("lumi_dove", dove)
	m.set_shader_parameter("lumi_come", come)
	m.set_shader_parameter("origine", _o3)

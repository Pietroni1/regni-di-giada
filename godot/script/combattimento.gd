class_name Combattimento
extends Node
## Il combattimento dalla parte delle mani (progetto: note/segni.md; regole e numeri: shared/segni.js, che arrivano in Dati.gioco.SEGNI).
##   · un tasto **tenuto premuto** ripete la sua tecnica, e una premuta in anticipo aspetta in coda sul server e parte da sé: nessuno giudica quando si preme;
##   · i **segni** che si sono messi ai nemici, contati qui per la barra e per il riquadro (quelli che si vedono addosso li tiene Entita, le figure sono in segni.gd);
##   · il **lampo**: finché arde, due ali di luce ai lati di chi gioca (ali_lampo.gd) e il suo tasto acceso;
##   · lo **Slancio**: le scie dell'arma si allungano e la visuale si apre un poco; uno scoppio pieno è un cenno in avanti, un colpo a vuoto uno scossone storto;
##   · i **lumi** che escono da chi cade (lumi_caduti.gd).

const CODA := 430.0                       # ms prima della fine del tempo globale: da qui in poi la tecnica si manda e aspetta sul server (CODA_MS è poco di più)

var gioco                                 # Gioco
var S: Dictionary = {}
var miei := {}                            # id del nemico → { n, fine }
var in_coda := ""                         # la tecnica mandata che non è ancora partita
var lampo := ""                           # l'effetto che tiene acceso un tasto (BUFFS con `lampo`, o l'Occasione)
var spinta := 0.0                         # 1 nell'istante di uno scoppio pieno, poi svanisce
var storto := 0.0                         # 1 nell'istante di un colpo a vuoto o di una botta, poi svanisce
var lumi: LumiCaduti
var ali: AliLampo
var _tenuti: Array[String] = []           # i tasti della barra tenuti premuti: comanda l'ultimo
var _prossima := 0.0
var _coda_fino := 0.0
var _scie_a := -1.0
var _dentro := 0.0                        # quanto lo Slancio ha aperto la visuale (0-1)
var _in_fila := 0                         # quanti ne sono scoppiati uno dietro l'altro
var _fila_fino := 0.0
var _da_dove := Vector3.ZERO              # dove è cominciata la catena: il suo totale resta lì
var ultimo := -1e9                       # quando si è dato o preso l'ultimo colpo (ms): finché si combatte certe scritte stanno zitte
var _detti := {}                          # quante volte si è detto il nome di ogni lampo


func _ready() -> void:
	S = Dati.gioco.get("SEGNI", {})
	lumi = LumiCaduti.new()
	lumi.gioco = gioco
	add_child(lumi)
	ali = AliLampo.new()
	ali.gioco = gioco
	add_child(ali)


## Il segno di chi gioca: { id, nome, uno }.
func segno() -> Dictionary:
	return Segni.voce(String(gioco.classe), gioco.io.get("via"))


## Quanti segni miei ha un nemico.
func segni_di(e: Entita) -> int:
	if e == null or not miei.has(e.id):
		return 0
	return int(miei[e.id].n) if float(miei[e.id].fine) > gioco.ora() else 0


## Quanti segni esploderebbero a premere adesso il colpo finale, bersaglio e vicini insieme.
func pronti(b: Entita) -> int:
	if b == null:
		return 0
	var tot := segni_di(b)
	var ora: float = gioco.ora()
	for id: int in miei:
		if id == b.id or float(miei[id].fine) <= ora:
			continue
		var e: Entita = gioco.ents.get(id)
		if e != null and not e.morto and Vector2(e.x - b.x, e.z - b.z).length() - e.raggio <= float(S.raggio):
			tot += int(miei[id].n)
	return tot


## Il nome di un lampo si scrive in mezzo allo schermo solo finché non lo si è imparato: le prime tre volte.
func da_dire(quale: String) -> bool:
	_detti[quale] = int(_detti.get(quale, 0)) + 1
	return int(_detti[quale]) <= 3


## Il lampo di adesso accende questa tecnica?
func accende(sk: Dictionary) -> bool:
	if lampo == "" or sk.is_empty():
		return false
	var d: Dictionary = Dati.BUFFS.get(lampo, {})
	return (d.get("finaleGratis", false) and sk.get("finale", false)) or (d.get("free", []) as Array).has(sk.id) or (d.get("instant", []) as Array).has(sk.id)


## Quanti segni conterebbe questo colpo finale: quelli del bersaglio, o (chi cura) quelli di tutti i nemici attorno.
func segni_per(sk: Dictionary, b: Entita) -> int:
	if not sk.has("esplode"):
		return 0
	if not (sk.esplode as Dictionary).get("cura", false):
		return segni_di(b)
	var tot := 0
	for id in miei:
		tot += int(miei[id].n)
	return mini(tot, int(S.max))


## 0-1: quanto Slancio c'è.
func forza() -> float:
	return clampf(float(gioco.io.get("sl", 0)) / maxf(1.0, float(Dati.gioco.SLANCIO.max)), 0.0, 1.0)


# ------------------------------------------------------------------ i tasti
## Un tasto della barra è stato premuto (e la sua tecnica già usata): finché resta giù, si ripete.
func giu(azione: String) -> void:
	_tenuti.erase(azione)
	_tenuti.append(azione)
	_prossima = gioco.ora() + 160.0


func _ripeti(ora: float) -> void:
	for i in range(_tenuti.size() - 1, -1, -1):
		if not Tasti.premuto(_tenuti[i]):
			_tenuti.remove_at(i)
	if _tenuti.is_empty() or ora < _prossima or in_coda != "" or gioco.hud.chat_attiva():
		return
	var sid: String = gioco.tecnica_del_tasto(_tenuti[-1])
	var sk: Dictionary = Dati.SKILLS.get(sid, {})
	if sk.is_empty() or (sk.get("offgcd", false) and not sk.get("mount", false)):
		return                                   # interruzioni, scatti, auree e Risvegli si premono una volta
	if gioco.gcd_fine - ora > CODA * 0.75 or gioco.costo(sk) > float(gioco.io.get("res", 0)) + 0.5:
		return
	if gioco.ricariche.has(sid) and float(gioco.ricariche[sid].fine) > ora + 200.0:
		return
	_prossima = ora + 90.0
	gioco.usa_tecnica(sid, true)


## La tecnica è stata mandata al server: finché non risponde il suo tasto è prenotato.
func mandata(sid: String) -> void:
	in_coda = sid
	_coda_fino = gioco.ora() + 1500.0


## È partita, o il server l'ha rifiutata.
func risposta() -> void:
	in_coda = ""


## Sta per partire un incantesimo: l'attacco normale aspetta, sennò il server lo rifiuta e il giro è perso.
func sta_per_lanciare() -> bool:
	if in_coda == "" or float(Dati.SKILLS.get(in_coda, {}).get("cast", 0.0)) <= 0.0:
		return false
	return gioco.gcd_fine - gioco.ora() < 130.0


# ------------------------------------------------------------------ quello che dice il server
## Segni messi o esplosi da chi gioca, su un nemico.
func conta(id: int, n: int, ms: float) -> void:
	if n > 0:
		miei[id] = {"n": n, "fine": gioco.ora() + ms}
	else:
		miei.erase(id)


## Uno dei miei è scoppiato (per il colpo finale, o cadendo): `dove` sta la cima della sua testa.
func scoppiato(dove: Vector3) -> void:
	_catena(dove)
	_in_fila += 1
	gioco.hud.somma(_da_dove, 0, _in_fila, _colore())


## Un'esplosione arrivata da un altro nemico ha fatto `v` danni: tutta la catena è un numero solo.
func di_catena(dove: Vector3, v: int) -> void:
	_catena(dove)
	gioco.hud.somma(_da_dove, v, _in_fila, _colore())


## La catena di adesso, o una nuova: comincia dal primo che scoppia e finisce quando per un poco non scoppia più nessuno.
func _catena(dove: Vector3) -> void:
	var ora: float = gioco.ora()
	if ora >= _fila_fino:
		_in_fila = 0
		_da_dove = dove + Vector3(0, 1.25, 0)
	_fila_fino = ora + 800.0


func _colore() -> Color:
	return Segni.vivo(String(segno().id)).lerp(Color(1.0, 0.96, 0.82), 0.42)


## Il colpo finale non ha trovato niente da far esplodere.
func a_vuoto() -> void:
	storto = 1.0


func botta() -> void:
	storto = 1.0
	in_coda = ""


func pieno() -> void:
	spinta = 1.0


## Morti, usciti dalla Prova, cambiato posto: si ricomincia.
func azzera() -> void:
	miei.clear()
	_tenuti.clear()
	in_coda = ""
	lumi.via()


# ------------------------------------------------------------------ a ogni fotogramma
func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	var ora: float = gioco.ora()
	if in_coda != "" and ora > _coda_fino:
		in_coda = ""
	spinta = maxf(0.0, spinta - dt * 5.0)
	storto = maxf(0.0, storto - dt * 2.4)
	_ripeti(ora)
	for id in miei.keys():
		if float(miei[id].fine) <= ora or not gioco.ents.has(id):
			miei.erase(id)
	# il lampo: l'effetto è acceso finché il server non lo toglie
	var acceso := ""
	var da: float = float(gioco.io.get("_t", ora))
	for b in gioco.io.get("buffs", []):
		var d: Dictionary = Dati.BUFFS.get(String(b.b), {})
		if (d.get("lampo", false) or d.get("finaleGratis", false)) and da + float(b.ms) > ora:
			acceso = String(b.b)
			if d.get("lampo", false):
				break
	if acceso != lampo:
		lampo = acceso
		ali.accendi(lampo != "", String(segno().id))
	var q := forza()
	if q != _scie_a and gioco.me.corpo != null:
		_scie_a = q
		gioco.me.corpo.slancio(q, Segni.vivo(String(segno().id)))


## La visuale: chi è pieno di Slancio vede il mondo aprirsi un poco ai lati.
func visuale(cam: Camera3D, dt: float) -> void:
	_dentro = lerpf(_dentro, forza() if int(gioco.io.get("dead", 0)) != 1 else 0.0, 1.0 - exp(-dt * 2.6))
	cam.fov = 60.0 + 5.0 * _dentro - 2.2 * spinta * spinta
	if storto > 0.0:
		cam.rotate_object_local(Vector3.BACK, 0.040 * storto * storto * sin(storto * 11.0))

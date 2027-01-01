class_name Mano
extends Node
## La mano, dalla parte di chi gioca (regole e numeri: shared/mano.js, server/mano.js; perché: note/mano.md). Le otto Vie restano quelle che sono; qui sta quello che dice se le si gioca bene:
##   · il **lampo** della Via: due ali ai lati di chi gioca (ali_lampo.gd) e il suo tasto che brucia, finché non lo si usa;
##   · un finale **a vuoto** (la lama scivola via) e una **botta** presa in pieno: la visuale si storce, il corpo cede un passo;
##   · chi cade carico **scoppia** (scoppi.gd): tutta la catena è un numero solo;
##   · i **lumi** che escono da chi cade (lumi_caduti.gd).

## Per Via: [colore degli effetti, chiaro].
const TINTE := {
	"fulmine": [Color(0.24, 0.43, 0.66), Color(0.64, 0.75, 0.80)],
	"montagna": [Color(1.0, 0.56, 0.18), Color(1.0, 0.84, 0.52)],
	"pugnali": [Color(0.49, 0.21, 0.66), Color(0.61, 0.50, 0.66)],
	"arco": [Color(1.0, 0.74, 0.22), Color(1.0, 0.94, 0.68)],
	"messe": [Color(1.0, 0.16, 0.08), Color(1.0, 0.70, 0.46)],
	"salasso": [Color(0.95, 0.04, 0.07), Color(1.0, 0.52, 0.42)],
	"ossario": [Color(0.32, 0.66, 0.21), Color(0.61, 0.66, 0.49)],
	"trapasso": [Color(0.24, 0.66, 0.46), Color(0.66, 0.80, 0.75)],
}

var gioco                                 # Gioco
var lampo := ""                           # l'effetto che tiene acceso un tasto (BUFFS con `lampo`), "" = nessuno
var storto := 0.0                         # 1 nell'istante di un colpo a vuoto o di una botta, poi svanisce
var ultimo := -1e9                        # quando si è dato o preso l'ultimo colpo (ms): finché si combatte certe scritte stanno zitte (targhette.gd)
var lumi: LumiCaduti
var ali: AliLampo
var _in_fila := 0                         # quanti ne sono scoppiati uno dietro l'altro
var _fila_fino := 0.0
var _da_dove := Vector3.ZERO              # dove è cominciata la catena: il suo totale resta lì
var _detti := {}                          # quante volte si è detto il nome di ogni lampo
var _spiegati := {}                       # quello che si è già spiegato in chat


func _ready() -> void:
	lumi = LumiCaduti.new()
	lumi.gioco = gioco
	add_child(lumi)
	ali = AliLampo.new()
	ali.gioco = gioco
	add_child(ali)


static func tinta(via, chiaro := false) -> Color:
	return (TINTE.get(str(via), [Color(1.0, 0.80, 0.40), Color(1.0, 0.95, 0.80)]) as Array)[1 if chiaro else 0]


## La Via di qualcuno: la propria la si sa sempre, quella degli altri la dice la loro scheda.
func via_di(e: Entita) -> String:
	var v: Variant = gioco.io.get("via") if e == gioco.me else e.info.get("via") if e != null else null
	return String(v) if v != null else ""


## Che cosa prepara il colpo finale di ogni Via, in parole (la riga nel libro). Il Trapasso non c'è: una cura non va mai sprecata.
const PREPARA := {
	"fulmine": "la Statica raccolta", "montagna": "le pietre che ti girano attorno", "pugnali": "i Marchi sul bersaglio", "arco": "le frecce che hai fuori, nei nemici e a terra",
	"messe": "i Teschi raccolti, o un nemico maturo lì accanto", "salasso": "le Gocce raccolte", "ossario": "gli scheletri in piedi",
}


## Quanto è preparato il colpo finale adesso, da 0 a 5, contro `b` (lo stesso conto che fa il server, server/mano.js). −1: nessuno lo giudica (prima della Via, o per chi cura).
func preparato(b: Entita) -> int:
	var pieno := int(Dati.gioco.MANO.pieno)
	var n := int(gioco.io.get("pts", 0))
	match via_di(gioco.me):
		"fulmine", "montagna", "salasso": pass
		"pugnali": n = int(gioco.marchi_miei.get(b.id, {}).get("n", 0)) if b != null else 0
		"messe":
			if b != null and b.get_node_or_null("maturo") != null:
				n = pieno
		"ossario":
			var s := Servi.di(gioco.me)
			n = s.quanti() if s != null else 0
		"arco":
			n = ViaArco.terra_di(gioco.fx, gioco.me.id).quante()
			for id in gioco.marchi_miei:
				n += int(gioco.marchi_miei[id].n)
		_: return -1
	return clampi(n, 0, pieno)


## Il lampo di adesso accende questa tecnica?
func accende(sid: String) -> bool:
	return lampo != "" and (Dati.BUFFS[lampo].get("consume", []) as Array).has(sid)


## Il nome di un lampo si scrive in mezzo allo schermo solo finché non lo si è imparato: le prime tre volte. Poi bastano le ali e il tasto.
func da_dire(quale: String) -> bool:
	_detti[quale] = int(_detti.get(quale, 0)) + 1
	return int(_detti[quale]) <= 3


## Una riga nella chat la prima volta che succede, e poi basta: perché la lama è rimbalzata, dov'è finito lo Slancio, che cos'è quel tasto che brucia.
func spiega(che: String) -> void:
	if _spiegati.has(che):
		return
	_spiegati[che] = true
	var via := via_di(gioco.me)
	match che:
		"vuoto":
			if PREPARA.has(via):
				gioco.hud.riga_chat("A vuoto: il colpo finale non era pronto. Lo dicono le cinque tacche sul suo tasto (%s)." % PREPARA[via], Hud.ORO)
		"botta": gioco.hud.riga_chat("Un segno a terra preso in pieno: hai perso tutto lo Slancio. Esci prima che scoppi.", Hud.ORO)
		"lampo":
			var b: Dictionary = Dati.BUFFS.get(lampo, {})
			gioco.hud.riga_chat("%s: %s" % [String(b.get("name", "")), String(b.get("desc", ""))], Hud.ORO)


# ------------------------------------------------------------------ quello che dice il server
## Uno dei miei è scoppiato cadendo: `dove` sta la cima della sua testa.
func scoppiato(dove: Vector3) -> void:
	_catena(dove)
	_in_fila += 1
	gioco.hud.somma(_da_dove, 0, _in_fila, _colore())


## Uno scoppio ha fatto `v` danni a un vicino: tutta la catena è un numero solo.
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
	return tinta(gioco.io.get("via")).lerp(Color(1.0, 0.96, 0.82), 0.42)


## Il colpo finale non era pronto, o una zona a terra l'ha preso in pieno.
func scossa() -> void:
	storto = 1.0


## Morti, usciti dalla Prova, cambiato posto: si ricomincia.
func azzera() -> void:
	_in_fila = 0
	lumi.via()


# ------------------------------------------------------------------ a ogni fotogramma
func _process(dt: float) -> void:
	if gioco == null or gioco.me == null:
		return
	storto = maxf(0.0, storto - dt * 2.4)
	var acceso := ""
	var ora: float = gioco.ora()
	var da: float = float(gioco.io.get("_t", ora))
	for b in gioco.io.get("buffs", []):
		if Dati.BUFFS.get(String(b.b), {}).get("lampo", false) and da + float(b.ms) > ora:
			acceso = String(b.b)
	if acceso != lampo:
		lampo = acceso
		ali.accendi(lampo != "", via_di(gioco.me))
		if lampo != "":
			spiega("lampo")


## La visuale che si storce per un istante.
func visuale(cam: Camera3D) -> void:
	if storto > 0.0:
		cam.rotate_object_local(Vector3.BACK, 0.040 * storto * storto * sin(storto * 11.0))

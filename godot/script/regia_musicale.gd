class_name RegiaMusicale
extends Node
## Quale musica si sente nel mondo, e quando si tace (i file li suona suoni.gd, le partiture sono in tools/suoni/brani.py).
##   · I **luoghi** hanno un brano di giorno e uno di notte. Si suona una volta sola; poi uno o due minuti in cui restano il vento, i
##     grilli e i passi; poi di nuovo. Una musica che non smette mai dopo mezz'ora non si sente più. Cambiando posto il brano sfuma e
##     quello nuovo arriva poco dopo; quando viene notte invece si lascia finire quello che c'è.
##   · Un **boss** che combatte qui vicino porta la sua, ad anello, dal primo colpo: finché cade (e allora suona la vittoria) o
##     finché si smette di combatterlo.
##   · I **momenti** (livello, missione, caduta, luogo nuovo) li chiama chi li vede, con `Suoni.momento(…)`.

## Per ogni posto [giorno, notte]. Un posto che non c'è usa «terre»; "" = si tace (le Prove e l'Arena, finché non hanno la loro).
const BRANI := {
	"villaggio": ["villaggio_giorno", "villaggio_notte"],
	"terre": ["terre_giorno", "terre_notte"],
}
const MUTI := ["arena"]
const VOLUME := -3.0                         # la musica dei luoghi sta sotto ai colpi e ai passi; quella dei boss no
const SILENZIO := Vector2(75.0, 150.0)       # secondi fra un brano e l'altro
const VICINO := 48.0                         # metri entro cui un boss in lotta si prende la musica
const LONTANO := 70.0                        # … e oltre cui la lascia

var gioco
var boss := 0                                # id del boss di cui suona la musica
var luogo := ""
var _luogo_t := 0.0
var _attesa := 5.0                           # silenzio che resta prima del prossimo brano
var _suonava := false
var _quieto := 0.0                           # da quanto il boss non combatte più
var _t := 0.0
var _chiuso := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # il mondo si può fermare di colpo: la musica se ne va sfumando


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null or gioco.cielo == null:
		return
	if not gioco.can_process():                      # si torna alla soglia: il velo si chiude in 0,4 s
		if not _chiuso:
			_chiuso = true
			Suoni.musica("", 0.7)
		return
	_t += dt
	if _t < 0.2:
		return
	var d := _t
	_t = 0.0
	if not _boss(d):
		_luoghi(d)


# ------------------------------------------------------------------ i boss
func _boss(d: float) -> bool:
	var chi: Entita = _in_lotta()
	if chi != null:
		_quieto = 0.0
		if boss == 0:
			Suoni.musica("boss", 0.02, 0.0, true, 0.9)   # comincia con un colpo di tamburo: niente salita
			_suonava = false
		boss = chi.id
		return true
	if boss == 0:
		return false
	_quieto += d
	if _quieto > 6.0:                                # se n'è andato, o ce ne siamo andati noi
		_smetti(4.0, randf_range(18.0, 35.0))
	return boss != 0


## Un boss in piedi, qui vicino, a cui qualcuno ha già tolto vita. Fuori dal combattimento la recupera tutta: allora non conta più.
func _in_lotta() -> Entita:
	var meglio: Entita = null
	var quanto := INF
	for e: Entita in gioco.ents.values():
		if e.tipo != "m" or e.morto or e.hp <= 0.0 or e.hp >= e.mhp or not Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("boss", false):
			continue
		var m := Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length()
		if m < (LONTANO if e.id == boss else VICINO) and m < quanto:
			quanto = m
			meglio = e
	return meglio


## Qualcuno è caduto (gioco.gd, a ogni morte): se è il boss di cui suona la musica, è la vittoria.
func caduto(e: Entita) -> void:
	if boss == 0 or e.id != boss:
		return
	_smetti(0.8, randf_range(40.0, 70.0))
	if int(gioco.io.get("dead", 0)) == 0:
		Suoni.momento("momento_vittoria")


func _smetti(sfuma: float, silenzio: float) -> void:
	boss = 0
	_quieto = 0.0
	Suoni.musica("", sfuma)
	_attesa = silenzio


# ------------------------------------------------------------------ i luoghi
func _luoghi(d: float) -> void:
	var qui := _dove()
	if qui != luogo:
		_luogo_t += d
		if _luogo_t > 2.5 or luogo == "":            # non sfiorando il bordo
			luogo = qui
			_luogo_t = 0.0
			if Suoni.che_musica() != "":
				Suoni.musica("", 5.0)
				_suonava = false
				_attesa = 7.0
			else:
				_attesa = minf(_attesa, 5.0)
	else:
		_luogo_t = 0.0
	if Suoni.che_musica() != "":
		_suonava = true
		return
	if _suonava:                                     # il brano è finito
		_suonava = false
		_attesa = randf_range(SILENZIO.x, SILENZIO.y)
	_attesa -= d
	if _attesa <= 0.0 and luogo != "" and int(gioco.io.get("dead", 0)) == 0:
		Suoni.musica(BRANI[luogo][1 if gioco.cielo.notte() > 0.5 else 0], 0.05, VOLUME, false)
		_suonava = true


func _dove() -> String:
	if gioco.cielo.in_prova():
		return ""
	var z: String = gioco.cielo.zona()
	if z in MUTI:
		return ""
	if z == "borgo" or _villaggio() < (78.0 if luogo == "villaggio" else 52.0):
		return "villaggio"
	return z if BRANI.has(z) else "terre"


func _villaggio() -> float:
	var meglio := INF
	for kid in Dati.KINGDOMS:
		var v: Dictionary = Dati.KINGDOMS[kid].village
		meglio = minf(meglio, Vector2(gioco.me.x - float(v.x), gioco.me.z - float(v.z)).length())
	return meglio

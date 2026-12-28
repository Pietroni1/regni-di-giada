class_name Cadenza
extends Node
## La Cadenza di chi gioca (progetto: note/cadenza.md; regole e numeri: shared/cadenza.js, che arrivano in Dati.gioco.CADENZA).
## La prossima tecnica si preme quando il colpo arriva: a tempo parte subito, legata a quella di prima; troppo presto e il colpo dopo
## inciampa; tardi, è come sempre. Il server giudica con quello che si manda da qui (`c`: a che punto della tecnica in corso si è premuto,
## per gli occhi di chi gioca), ma suono, zampe, tasti e visuale rispondono subito, senza aspettare la rete: qui si fa lo stesso conto.
##
## Il ritmo dice *quando*; *quale* tecnica lo dicono i varchi: ognuna premia una situazione (`varco`), e quando c'è il suo tasto si accende.
## Ogni premuta a tempo fa risuonare l'arma: il motivo dei Regni è `la re fa~mi` e da solo non arriva mai a casa; la serie la chiude il colpo
## finale, che si preme sul mi e quando arriva suona il re. A schermo non ci sono note (l'autore non le vuole): solo il suono.

signal spezzata()

const SALITE := [
	["la3", "re4", "fa4", "sol4", "la4", "do5", "re5"],
	["la3", "do4", "re4", "fa4", "sol4", "la4", "do5"],
	["re4", "fa4", "sol4", "la4", "do5", "re5", "fa5"],
	["la3", "re4", "sol4", "fa4", "la4", "do5", "re5"]]
const SOSPESA := "mi4"                    # la nota del finale: resta in aria finché il colpo non arriva
const FERMA := 900.0                      # ms oltre il tempo globale dopo i quali si ricomincia una frase (come il server)

var gioco                                 # Gioco
var C: Dictionary = {}
var b := {}                               # la battuta in corso: { da, segno, svelto, pieno, quasi, onde, sid }
var premuta := ""                         # la tecnica già premuta in questa battuta ("" = nessuna)
var come := ""                            # … e come: p t q l x (shared/cadenza.js, `giudica`)
var era := ""                             # … e com'era quella di prima
var parte_a := 0.0                        # … e quando partirà (millisecondi dell'orologio di gioco)
var conta := 0                            # la Cadenza: quante a tempo una dietro l'altra
var frase := 0                            # le note della frase in corso
var giro := 0                             # quale salita si sta suonando
var scarto := 0.0                         # di quanto questa mano, su questo schermo, è in anticipo o in ritardo: il gioco si accorda da sé
var colpo := 0.0                          # 1 nell'istante di una premuta precisa, poi svanisce: visuale e zampe
var gelo := 0.0                           # 1 nell'istante in cui si inciampa, poi svanisce
var _ultima := -1e9                       # quando si è premuto l'ultima volta
var _frase_fino := -1e9                   # dopo un contrattempo la frase resta aperta anche da fermi, fino a qui
var _ancora := 0                          # quante volte si è ripremuto lo stesso tasto in questa battuta
var _presto: Array[float] = []            # gli ultimi inciampi, per il consiglio
var _consiglio := -1e9
var _scie_a := -1.0                       # lo Slancio con cui sono accese adesso le scie dell'arma
var _scatto_a := -1e9                     # quando si è scattati addosso a qualcuno l'ultima volta


func _ready() -> void:
	C = Dati.gioco.get("CADENZA", {})


## Quanto si è «dentro»: 0 da fermi, 1 con lo Slancio pieno. Ci crescono scie, corde e visuale.
func forza() -> float:
	return clampf(float(gioco.io.get("sl", 0)) / maxf(1.0, float(Dati.gioco.SLANCIO.max)), 0.0, 1.0) if gioco != null else 0.0


func _process(dt: float) -> void:
	colpo = maxf(0.0, colpo - dt * 5.0)
	gelo = maxf(0.0, gelo - dt * 2.2)
	var q := forza()
	if q != _scie_a and gioco != null and gioco.me != null and gioco.me.corpo != null:
		_scie_a = q
		gioco.me.corpo.slancio(q, Pezzi.PUNTI.get(gioco.classe, Color(1.0, 0.8, 0.4)))


# ------------------------------------------------------------------ la battuta
## È partita una mia tecnica (messaggi `cd` e `cast`): ba = [arrivo del colpo, passo svelto, passo pieno, quasi, ondate, prima].
func parte(ba: Array, sid: String) -> void:
	b = {"da": gioco.ora(), "segno": float(ba[0]), "svelto": float(ba[1]), "pieno": float(ba[2]), "quasi": float(ba[3]), "onde": int(ba[4]), "prima": float(ba[5]), "sid": sid}
	premuta = ""
	era = come
	come = ""
	var sk: Dictionary = Dati.SKILLS.get(sid, {})
	if sk.get("scatto", false):                                 # uno scatto da fermi è già una battuta: la tecnica dopo si preme quando si arriva
		frase = 0
	if sk.get("finale", false) or sk.get("sup", false):          # la frase finisce qui, chiusa o no: la prossima premuta è la prima nota di un'altra
		frase = 0
		_frase_fino = -1e9
		if era in ["p", "t"] and gioco.segno_bersaglio != null:          # le corde aspettano il colpo attorno al nemico; la frase nuova ne tende altre
			gioco.segno_bersaglio.in_sospeso()


## C'è una battuta su cui andare a tempo?
func viva() -> bool:
	return not b.is_empty() and (gioco.ora() < b.da + b.pieno + FERMA or not gioco.lancio.is_empty())


## Quanto è il momento di premere (0-1): ci si accendono i tasti della barra.
func finestra() -> float:
	if premuta != "" or b.is_empty() or not viva():
		return 0.0
	var m := manca()
	if m > float(b.prima) or m < -float(C.dopo):
		return 0.0
	return 0.4 + 0.6 * (1.0 - m / maxf(1.0, float(b.prima))) if m > 0.0 else 1.0 - 0.65 * smoothstep(float(C.precisoDopo), float(C.dopo), -m)


## La situazione che una tecnica premia (`premia`: una voce di VARCHI, shared/cadenza.js) c'è, adesso? Decide il server: qui si accende il tasto.
## `attorno`: la tecnica colpisce attorno a chi gioca, non al bersaglio. `b_` = il bersaglio.
func varco(premia: String, attorno: bool, b_: Entita) -> bool:
	var ora: float = gioco.ora()
	var nemico: bool = b_ != null and gioco.ostile(b_)
	match premia:
		"carica": return nemico and float(gioco.lanci_nemici.get(b_.id, {}).get("fine", 0.0)) > ora
		"scoperto":
			var e: Dictionary = gioco.effetti_bersagli.get(b_.id, {}) if nemico else {}
			return float(e.get("__stordito", 0.0)) > ora or float(e.get("__squilibrato", 0.0)) > ora
		"spalle":
			if not nemico:
				return false
			var via := Vector2(gioco.me.x - b_.x, gioco.me.z - b_.z).normalized()
			return Vector2(sin(b_.r), cos(b_.r)).dot(via) < -0.25
		"ferito": return nemico and b_.hp <= b_.mhp * float(C.ferito) and b_.hp > 0
		"arrivo": return ora - _scatto_a <= float(C.arrivo)
		"rivalsa": return float(gioco.io.get("rv", 0)) - (ora - float(gioco.io.get("_rv_t", ora))) > 0.0
		"mucchio":
			var c: Entita = gioco.me if attorno else (b_ if nemico else null)
			if c == null:
				return false
			var quanti := 0
			for e: Entita in gioco.ents.values():
				if e.tipo in ["m", "p"] and e != gioco.me and not e.morto and Vector2(e.x - c.x, e.z - c.z).length() - e.raggio <= float(C.mucchioRaggio) and gioco.ostile(e):
					quanti += 1
			return quanti >= int(C.mucchio)
		"soccorso":
			if b_ != null and b_.tipo == "p" and not nemico:
				return b_.hp <= b_.mhp * float(C.feritoAmico)
			for e: Entita in gioco.ents.values():
				if e.tipo == "p" and not e.morto and (e == gioco.me or gioco.compagno(e)) and e.hp <= e.mhp * float(C.feritoAmico):
					return true
			return float(gioco.io.get("hp", 1)) <= float(gioco.io.get("mhp", 1)) * float(C.feritoAmico)
	return false


## Millisecondi che mancano all'arrivo del colpo (negativi: è già arrivato).
func manca() -> float:
	return b.da + b.segno - gioco.ora() if not b.is_empty() else INF


func giudica(ms: float) -> String:
	var d := ms - float(b.segno)
	if d < -float(b.prima):
		return "q" if b.onde == 1 or (d >= -float(b.prima) - float(b.quasi) and (b.onde == 2 or not era in ["q", "x"])) else "x"
	if d > float(C.dopo):
		return "l"
	return "p" if d >= -float(C.precisoPrima) and d <= float(C.precisoDopo) else "t"


## Si è premuta una tecnica del tempo globale: rende `c`, il numero da mandare al server. `da_se` = non l'ha premuta la mano adesso (si era
## lontani, ci si è avvicinati): parte appena può e non si giudica.
func premi(sk: Dictionary, da_se := false) -> int:
	var t: float = gioco.ora()
	if da_se and viva():
		premuta = String(sk.id)
		parte_a = maxf(t, b.da + b.pieno)
		return -1
	if not viva():
		if t - _ultima < 350.0:                 # la prima è appena partita e il server non ha ancora risposto: due volte lo stesso tasto
			return int(t - _ultima)
		b = {}
		come = ""
		premuta = ""
		if t < _frase_fino:                     # dopo un contrattempo si continua da lì
			frase += 1
		else:
			frase = 1
			giro = (giro + 1) % SALITE.size()
		_suona(sk, "")
		_ultima = t
		return 0
	var ms: float = t - b.da
	if premuta != "":                         # si può cambiare idea, non il giudizio; ma chi continua a battere lo stesso tasto lo sta pestando
		_ancora = _ancora + 1 if premuta == String(sk.id) else 0
		premuta = String(sk.id)
		if _ancora >= int(C.ripete) and come != "x" and String(b.sid) != "":
			come = "x"
			_inciampo(t)
			_parte(t, b.pieno + float(C.inciampo))
			_suona(sk, "x")
		return int(ms)
	ms -= scarto
	_ancora = 0
	premuta = String(sk.id)
	come = giudica(ms)
	_ultima = t
	var fra: float = b.pieno
	match come:
		"p", "t":
			fra = b.svelto
			scarto = clampf(scarto + (ms - float(b.segno)) * 0.06, -70.0, 70.0)
			conta += 1
			frase += 1
			colpo = 1.0 if come == "p" else 0.55
		"x":
			fra = b.pieno + float(C.inciampo)
			_inciampo(t)
	_parte(t, fra)
	_suona(sk, come)
	return int(ms)


## La tecnica premuta partirà `fra` millisecondi dopo l'inizio di quella in corso: lo dicono anche i quadranti dei tasti.
func _parte(t: float, fra: float) -> void:
	parte_a = maxf(t, b.da + fra)
	gioco.gcd_fine = parte_a
	gioco.gcd_durata = maxf(1.0, parte_a - b.da)


## Il server non ha fatto partire la tecnica premuta: le zampe si riaprono e il tempo globale torna quello della tecnica in corso.
func rifiutata(sid: String) -> void:
	if sid != premuta or premuta == "" or b.is_empty():
		return
	premuta = ""
	come = ""
	_ancora = 0
	gioco.gcd_fine = b.da + b.pieno
	gioco.gcd_durata = maxf(1.0, b.pieno)


## A che punto è la tecnica in corso, in millisecondi (0 = niente in corso).
func passati() -> int:
	return int(gioco.ora() - b.da - scarto) if viva() else 0


## Sta per partire un incantesimo: l'attacco normale aspetta, sennò il server lo rifiuta e il giro è perso.
func sta_per_lanciare() -> bool:
	if premuta == "" or float(Dati.SKILLS.get(premuta, {}).get("cast", 0.0)) <= 0.0:
		return false
	var fra: float = parte_a - gioco.ora()
	return fra < 130.0 and fra > -300.0


func _inciampo(t: float) -> void:
	conta = 0
	frase = 0
	_frase_fino = -1e9
	gelo = 1.0
	spezzata.emit()
	# chi pesta i tasti non ha capito la regola: gliela si dice, ogni tanto
	_presto.append(t)
	while not _presto.is_empty() and t - _presto[0] > 9000.0:
		_presto.pop_front()
	if _presto.size() >= 3 and t - _consiglio > 45000.0:
		_consiglio = t
		gioco.hud.avvisa("Aspetta che il colpo arrivi, poi premi")


## Il nome della nota di questa premuta.
func nome_nota(finale: bool) -> String:
	if finale:
		return SOSPESA
	var s: Array = SALITE[giro % SALITE.size()]
	return s[clampi(frase - 1, 0, s.size() - 1)]


func _suona(sk: Dictionary, q: String) -> void:
	var fin: bool = sk.get("finale", false) or sk.get("sup", false)
	if frase == 0 and q != "x":                 # tardi, dopo uno scatto: la prima tecnica apre la serie comunque
		frase = 1
	gioco.lotta.nota(gioco.me, nome_nota(fin), q, conta, forza())
	if q in ["p", "t", ""] and not fin and gioco.segno_bersaglio != null:
		gioco.segno_bersaglio.tendi(frase, q == "p")


# ------------------------------------------------------------------ il server
## Il giudizio del server su chiunque (`fx` `cad`): p t q l x come sopra, h = un colpo grosso l'ha fatto barcollare, c = contrattempo.
func detto(m: Dictionary, s: Entita, d: Entita) -> void:
	if s == null:
		return
	var q := String(m.get("q", ""))
	var mio: bool = s == gioco.me
	if mio:
		conta = int(m.get("n", conta))
		frase = int(m.get("f", frase))
		gioco.io["sl"] = int(m.get("sl", gioco.io.get("sl", 0)))
	match q:
		"x":
			if mio and come != "x":              # il server l'ha vista peggio di noi (la rete ha perso un colpo)
				_inciampo(gioco.ora())
			_barcolla(s, float(m.get("ms", 1000.0)), false)
		"h":
			if mio:
				come = "h"
				premuta = ""
				conta = 0
				frase = 0
				_frase_fino = -1e9
				gelo = 1.0
				spezzata.emit()
			gioco.lotta.barcolla(s)
			_barcolla(s, float(m.get("ms", 600.0)), true)
		"c":
			if mio:
				colpo = 1.0
				_frase_fino = gioco.ora() + float(C.tiene)
				gioco.ferma_tutto(0.16)
				gioco.segno_bersaglio.tendi(frase, true)          # due fili in più, regalati
			gioco.hud.targhette.togli("INTERROTTO")          # lo dice già lui
			gioco.fx.contrattempo(s, d)
			gioco.lotta.contrattempo(s, d)
			gioco.hud.numero(gioco._sopra(d if d != null else s) + Vector3(0, 0.6, 0), "CONTRATTEMPO", Color(1.0, 0.86, 0.42), 1.5)
		"p", "t":
			var sk: Dictionary = Dati.SKILLS.get(String(m.get("sk", "")), {})
			if mio:
				if m.has("v") and String(sk.get("ruolo", "")) == "accumulo" and gioco.segno_bersaglio != null:
					gioco.segno_bersaglio.tendi(frase, true)          # nel varco un colpo base tende due fili
				if premuta == "":                 # l'ha accettata il server quando qui sembrava non bastasse la risorsa
					premuta = String(sk.get("id", ""))
					come = q
					_suona(sk, q)
			else:                                # la musica degli altri si sente, più piano, dove sono
				var salita: Array = SALITE[s.id % SALITE.size()]
				gioco.lotta.nota(s, SOSPESA if sk.get("finale", false) else salita[clampi(int(m.get("f", 1)) - 1, 0, salita.size() - 1)], q, int(m.get("n", 0)), 0.0)


## Il corpo che perde il passo: `ms` = fra quanto parte il prossimo colpo. L'inciampo comincia quando il colpo in corso è già arrivato e finisce
## quando parte quello dopo; la botta di un boss, subito.
func _barcolla(s: Entita, ms: float, botta: bool) -> void:
	if s.corpo == null:
		return
	var fra := 0.0 if botta else maxf(0.0, (ms - 780.0) / 1000.0)
	if fra > 0.02:
		get_tree().create_timer(fra).timeout.connect(func() -> void:
			if is_instance_valid(s) and s.corpo != null:
				s.corpo.inciampa(false)
				gioco.fx.inciampo(s))
	else:
		s.corpo.inciampa(botta)
		gioco.fx.inciampo(s)


## I numeri che arrivano con `me` e `r`: valgono se non si è appena premuto (qui si è già più avanti del server).
func dal_server(io: Dictionary) -> void:
	if gioco.ora() - _ultima > 350.0:
		conta = int(io.get("ca", conta))
		frase = int(io.get("fr", frase))


## Il finale a tempo è arrivato: la serie è chiusa, la prossima ha un'altra salita.
func chiusa() -> void:
	giro = (giro + 1) % SALITE.size()


## Si è scattati addosso a un nemico (messaggio `cd` di uno scatto).
func scattato() -> void:
	_scatto_a = gioco.ora()


## Morti, usciti dalla Prova, cambiato posto: si ricomincia.
func azzera() -> void:
	b = {}
	premuta = ""
	come = ""
	conta = 0
	frase = 0
	_frase_fino = -1e9

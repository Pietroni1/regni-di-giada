class_name Entita
extends Node3D
## Una creatura o un oggetto del mondo come lo descrive il server (messaggio `v`): giocatori, mostri, PNG, oggetti a terra.

var id := 0
var info: Dictionary = {}
var tipo := ""           # p giocatore, m mostro, n PNG, d oggetto a terra
var nome := ""
var x := 0.0
var z := 0.0
var r := 0.0
var bx := 0.0            # posizione comunicata dal server, verso cui si interpola
var bz := 0.0
var br := 0.0
var hp := 0.0
var mhp := 1.0
var lvl := 1
var morto := false
var postura := -1        # % di Postura rimasta (-1: non ne ha)
var squilibrato := false
var io := false          # è il personaggio di chi gioca
var corpo: Personaggio = null
var raggio := 0.5
var velocita := 0.0
var ostile_base := false
var sella := 0            # livello del destriero su cui è in sella (0 = a piedi)
var cavallo: Personaggio = null
var vessillo: Vessillo = null          # in sella, se la casata è abbastanza grande (vessillo.gd)
var _aff: Afflizioni = null       # effetti visibili addosso (afflizioni.gd)
var in_ginocchio := false         # si è inginocchiato da sé (incontri.gd): le stelline dello stordimento non c'entrano
var colore_nome := Color(0.95, 0.9, 0.6)     # oggetti a terra: colore della rarità
var rarita := 0
var _quota_seduta := 0.55    # quota dei fianchi del cavaliere nella posa «sella»
var _fianchi_letti := false
var _segni_qui := Vector3.INF      # dove si sono posati l'ultima volta i segni a terra, e di quale figura
var _segni_di := 0
var spinta: Array = []          # quanto spinge l'ultimo colpo preso, se lo uccide (sbalzo.gd): [metri, di lato, quanto si alza]
var scoppio_fra := 0.0           # uno che aveva caricato è appena caduto e scoppia: fra quanto, detto quando, e dove (gioco.gd: i colpi che ne vengono lo aspettano)
var scoppio_quando := 0
var scoppio_dove := Vector3.ZERO
var colpo_in_volo := 0           # millisecondi dell'orologio: quando arriva l'ultimo colpo che il server ha già dato (gioco.gd)
var caduto := -100000           # quando è andato giù (stesso orologio): il bottino comparso lì accanto è suo
var oggetto: OggettoTerra = null # per gli oggetti a terra
var colpo_fra := 0.0             # l'ultima tecnica con cui ha colpito: quanto aspetta che il gesto arrivi a segno …
var colpo_quando := 0            # … e quando il server l'ha detta
var _colpo_prima := 0            # quando ha dato l'ultimo attacco normale (per stimarne il ritmo)
var _cade := false
var _da := Vector2.ZERO          # scatti: il server lo ha già spostato, qui lo si vede correre da questo punto (vedi scatta)
var _corre := 0.0                # … secondi rimasti
var _corre_in := 1.0             # … su quanti
var _arco := 0.0                 # … quanto sale a metà strada (calci volanti, balzi)
var _schiena := 0.0              # chi cammina all'indietro (shared/incontri.js): viene avanti di spalle, e si volta solo per colpire
var _stacco := -1.0              # … teletrasporto: per quanto resta dov'era, prima di essere di là (-1 = corre)

const MANTELLI := [Color(0.54, 0.37, 0.22), Color(0.54, 0.37, 0.22), Color(0.29, 0.18, 0.11), Color(0.12, 0.1, 0.11)]
## il cavaliere rispetto al seggio della sella: un po' sopra (spessore della sella) e un filo indietro
const SEGGIO := Vector3(0.0, 0.11, 0.0)
const SEGGIO_PIEDI := 0.02            # … e dove poggiano i piedi di chi ci sta in piedi sopra


## Sale o scende da cavallo (livello del destriero, 0 = a piedi). Il destriero è quello della classe (destrieri.gd):
## bardatura secondo il livello, effetti al livello massimo. Salendo in sella il cavallo si impenna.
func in_sella(livello: int) -> void:
	if livello == sella or corpo == null:
		return
	var era := sella
	sella = livello
	if cavallo != null:
		cavallo.queue_free()
		cavallo = null
	if vessillo != null:
		vessillo.queue_free()
		vessillo = null
	corpo.in_sella = livello > 0
	corpo.transform = Transform3D.IDENTITY
	if livello > 0:
		cavallo = Destrieri.crea(String(info.get("cls", "lama")), livello, Guardaroba.colore(info.get("gu"), Dati.stoffa_regno(info.get("kd"))))
		if cavallo != null:
			add_child(cavallo)
			_quota_seduta = Destrieri.quota_seduta(corpo)
			corpo.metti_posa_sella(true)
			_siedi()
			rifai_vessillo()
			if era == 0:
				(cavallo as Destrieri.Destriero).impenna()
		else:
			# senza destrieri.glb: il cavallo di prima
			var grado := Destrieri.passo_di(livello)
			var scala := 1.0 + 0.08 * (mini(grado, 3) - 1)
			cavallo = Personaggio.animale("horse", MANTELLI[clampi(grado - 1, 0, 3)], scala)
			if cavallo != null:
				add_child(cavallo)
				corpo.position = Vector3(0, 0.62 * scala, -0.1)
	else:
		corpo.metti_posa_sella(false)
		corpo._stato = ""


## Il cavaliere segue la sella: tutta la posizione (sobbalzi del galoppo) e buona parte dell'inclinazione (impennata).
## I fianchi del cavaliere (dove li mette la posa «sella») vanno sul seggio.
func _siedi() -> void:
	var d := cavallo as Destrieri.Destriero
	if d == null or corpo == null:
		return
	var t := d.posto()
	var ritto := smoothstep(0.0, 1.0, corpo.ritto)
	var inclina := Basis.IDENTITY.slerp(t.basis.orthonormalized(), 0.75 - 0.5 * ritto)
	var fianchi := Vector3(0, _quota_seduta, 0)
	var sk := corpo.scheletro
	if sk != null and sk.is_inside_tree():
		var i := sk.find_bone("hips")
		if i >= 0:
			var h := corpo.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(i).origin)
			fianchi = fianchi.lerp(Vector3(0, h.y, h.z), 0.5) if _fianchi_letti else Vector3(0, h.y, h.z)
			_fianchi_letti = true
			_quota_seduta = fianchi.y
	# seduto: i fianchi sul seggio; in piedi (gesti a corpo intero): i piedi
	corpo.transform = Transform3D(inclina, t.origin + inclina * (SEGGIO - fianchi).lerp(Vector3(0, SEGGIO_PIEDI, 0), ritto))
	_posa_segni()


## Gli oggetti attorno alle caviglie, le scintille e il fumo ai piedi si posano sul terreno com'è (in piano, su un pendio, metà spariva sotto
## l'erba); in sella stanno sotto il cavallo, più larghi.
func _posa_segni() -> void:
	if corpo == null or not corpo.ha_segni() or not is_inside_tree():
		return
	var largo := 1.55 if sella > 0 else 1.0
	var p := global_position
	var passo := 1.1 * largo
	var su := Vector3(Dati.altezza(p.x - passo, p.z) - Dati.altezza(p.x + passo, p.z), 2.0 * passo, Dati.altezza(p.x, p.z - passo) - Dati.altezza(p.x, p.z + passo))
	var giu := global_basis.orthonormalized().inverse() * su.normalized()
	corpo.segni_a_terra(corpo.transform.affine_inverse() * Transform3D(Basis(Quaternion(Vector3.UP, giu)) * Basis.from_scale(Vector3(largo, 1.0, largo)), Vector3.ZERO))


## Un fotogramma di animazione di cavaliere e cavallo (chiamato da _process; la scuderia lo chiama da sé).
func passo_sella(dt: float, guida := false) -> void:
	if corpo != null:
		corpo.di_corsa = scatta_ora()
		corpo.muovi(velocita, dt)
		if guida:
			corpo.avanza(dt)
	if cavallo != null:
		cavallo.muovi(velocita, dt)
		if guida:
			cavallo.avanza(dt)
		_siedi()
		if vessillo != null:
			_porta_vessillo(dt)


## In sella si porta il vessillo della casata, dal grado che dicono i dati. Si richiama quando la casata cambia (casata.gd): le informazioni del proprio personaggio arrivano una volta sola.
func rifai_vessillo() -> void:
	if vessillo != null:
		vessillo.queue_free()
		vessillo = null
	var c = info.get("cas")
	if sella > 0 and cavallo is Destrieri.Destriero and c is Dictionary and int(c.get("g", 1)) >= int(Dati.gioco.CASATA.sella):
		vessillo = Vessillo.crea(c, "sella")
		add_child(vessillo)
		_porta_vessillo(0.0)


## Il vessillo sta dietro la sella, da una parte: dalla visuale di chi gioca la schiena resta scoperta. Segue il cavallo, e al galoppo si distende.
func _porta_vessillo(dt: float) -> void:
	var d := cavallo as Destrieri.Destriero
	if d == null:
		return
	var t := d.posto()
	vessillo.transform = Transform3D(Basis.IDENTITY.slerp(t.basis.orthonormalized(), 0.6), t.origin) * Transform3D(Basis(Vector3(0, 0, 1), -0.07) * Basis(Vector3(1, 0, 0), -0.10), Vector3(0.34, -0.10, -0.52))
	vessillo.corri(velocita / 11.0, dt)


static func da_info(i: Dictionary, mio := false) -> Entita:
	var e := Entita.new()
	e.id = int(i.id)
	e.info = i
	e.tipo = String(i.get("k", "p"))
	e.nome = str(i.get("n", ""))
	e.io = mio
	e.x = float(i.x)
	e.z = float(i.z)
	e.r = float(i.get("r", 0.0))
	e.bx = e.x
	e.bz = e.z
	e.br = e.r
	e.hp = float(i.get("hp", 1))
	e.mhp = maxf(1.0, float(i.get("mhp", 1)))
	e.lvl = int(i.get("lvl", 1))
	e.morto = int(i.get("dead", 0)) == 1 or (e.tipo == "m" and e.hp <= 0.0)
	if i.has("po"):
		e.postura = int(i.po)
		e.squilibrato = float(i.get("sq", 0)) > 0.0
	e._costruisci()
	e._posa()
	if e.tipo == "p":
		DragoFedele.cura(e)
	return e


## Il panno che la gente porta addosso, dello stesso colore dei teli del suo villaggio (il bianco azzurrino della Tigre sulle bandiere va bene, su un vestito sembra plastica).
const PANNO := {"tigre": Color(0.44, 0.39, 0.31), "fenice": Color(0.36, 0.09, 0.06), "drago": Color(0.09, 0.27, 0.22)}
## Chi ha un vestito suo: gente di mestiere, il registro delle casate, i forestieri del mercato (il ruolo, oppure `fo`, chi è). `d` donna, `g` il vestito da mestiere (tools/blender/gente.py), oppure
## `v` classe e grado delle vesti antiche; `t` tinte, `c` capelli [taglio, tinta], `b` barba, `p` cappello di paglia, `k` statura, `asp` altro del volto. `ca`, `ba`, `ti`: taglio, barba e tinta di chi
## c'è in tutti e tre i regni, uno per regno (Tigre, Fenice, Drago): non è la stessa persona tre volte.
const SU_MISURA := {
	"erbe": {"d": true, "g": "erbe", "t": {"stoffa": Color(0.20, 0.25, 0.14), "stoffa2": Color(0.24, 0.17, 0.11)}, "ca": ["caschetto", "nodo", "caschetto"], "ti": [0, 1, 2], "k": 1.0, "asp": {"tru": 1}},
	"scrivano": {"d": true, "g": "scriba", "t": {"stoffa": Color(0.29, 0.13, 0.12), "stoffa2": Color(0.16, 0.13, 0.13), "fascia": Color(0.13, 0.11, 0.12)}, "ca": ["nodo", "caschetto", "nodo"], "ti": [2, 0, 1], "k": 1.0, "asp": {"tru": 2}},
	"magazziniere": {"d": true, "g": "cassa", "t": {"stoffa": Color(0.24, 0.13, 0.20), "stoffa2": Color(0.13, 0.09, 0.11), "fascia": Color(0.30, 0.22, 0.14)}, "ca": ["caschetto", "chioma", "treccia"], "ti": [1, 5, 0], "k": 1.0, "asp": {"tru": 3}},
	"armi": {"d": false, "g": "armi", "t": {"stoffa": Color(0.24, 0.13, 0.08), "stoffa2": Color(0.21, 0.18, 0.15), "fascia": Color(0.31, 0.21, 0.11)}, "ca": ["nodo", "corti", "coda"], "ba": [3, 4, 2], "ti": [7, 0, 1], "k": 1.03, "asp": {}},
	"fabbro": {"d": false, "g": "fabbro", "t": {"stoffa": Color(0.20, 0.18, 0.16), "stoffa2": Color(0.22, 0.20, 0.18)}, "ca": ["corti", "nodo", "corti"], "ba": [4, 3, 5], "ti": [0, 2, 8], "k": 1.06, "asp": {}},
	"stalliere": {"d": false, "g": "stalliere", "t": {"stoffa": Color(0.17, 0.19, 0.12), "stoffa2": Color(0.21, 0.15, 0.10)}, "ca": ["coda", "corti", "nodo"], "ba": [2, 5, 3], "ti": [2, 8, 0], "k": 0.99, "asp": {}},
	"guida": {"d": true, "g": "via", "t": {"stoffa": Color(0.27, 0.19, 0.11), "stoffa2": Color(0.17, 0.13, 0.10), "fascia": Color(0.33, 0.24, 0.13)}, "arma": "staff", "ca": ["treccia", "caschetto", "coda"], "ti": [0, 1, 2], "k": 1.0, "asp": {"tru": 0}},
	# chi si è perso nella Selva (incontri_selva.gd): un carrettiere, un vecchio, una donna, un ragazzo
	"perso_1": {"d": false, "v": ["lama", 0], "t": {"regno": Color(0.34, 0.24, 0.13), "stoffa": Color(0.31, 0.22, 0.12), "stoffa2": Color(0.14, 0.11, 0.08), "fascia": Color(0.42, 0.13, 0.08)}, "c": ["corti", 2], "b": 4, "p": true, "k": 1.03, "asp": {"seg": 0, "pel": 4}},
	"perso_2": {"d": false, "v": ["negromante", 0], "t": {"stoffa": Color(0.30, 0.31, 0.28), "stoffa2": Color(0.15, 0.15, 0.14), "fascia": Color(0.24, 0.20, 0.12)}, "c": ["nodo", 8], "b": 5, "p": true, "k": 0.95, "asp": {"seg": 0, "pel": 2}},
	"perso_3": {"d": true, "v": ["negromante", 0], "t": {"stoffa": Color(0.18, 0.25, 0.34), "stoffa2": Color(0.40, 0.36, 0.28), "fascia": Color(0.52, 0.40, 0.18)}, "c": ["treccia", 1], "p": true, "k": 0.98, "asp": {"tru": 0, "pel": 2}},
	"perso_4": {"d": false, "v": ["lama", 0], "t": {"regno": Color(0.18, 0.28, 0.16), "stoffa": Color(0.20, 0.30, 0.18), "stoffa2": Color(0.36, 0.31, 0.20), "fascia": Color(0.16, 0.12, 0.09)}, "c": ["corti", 0], "p": true, "k": 0.87, "asp": {"seg": 0, "pel": 2}},
	"registro": {"d": true, "v": ["negromante", 1], "t": {"stoffa": Color(0.16, 0.13, 0.17), "stoffa2": Color(0.30, 0.09, 0.08), "fascia": Color(0.40, 0.10, 0.08), "bordo": Color(0.46, 0.34, 0.16)}, "c": ["nodo", 8], "k": 0.91, "asp": {"tru": 0, "pel": 2}},
	"banditore": {"d": true, "g": "banditrice", "t": {"stoffa": Color(0.34, 0.09, 0.05), "stoffa2": Color(0.12, 0.08, 0.07), "fascia": Color(0.36, 0.25, 0.11)}, "c": ["coda", 3], "k": 1.0, "asp": {"tru": 2}},
	"sesamo": {"d": true, "v": ["negromante", 0], "t": {"stoffa": Color(0.33, 0.22, 0.10), "stoffa2": Color(0.45, 0.35, 0.20), "fascia": Color(0.52, 0.42, 0.26)}, "c": ["crocchia", 8], "k": 0.88, "asp": {"tru": 0, "pel": 3}},
	"kin": {"d": false, "v": ["lama", 1], "t": {"regno": Color(0.20, 0.18, 0.16), "stoffa": Color(0.17, 0.14, 0.11), "fascia": Color(0.34, 0.22, 0.12), "piastre": Color(0.27, 0.21, 0.17), "cuoio": Color(0.20, 0.12, 0.07)}, "c": ["corti", 7], "b": 4, "k": 0.97, "asp": {"seg": 2, "pel": 4}},
	"moneta": {"d": false, "v": ["ombra", 1], "t": {"regno": Color(0.36, 0.10, 0.34), "stoffa": Color(0.22, 0.07, 0.22), "stoffa2": Color(0.40, 0.28, 0.08)}, "c": ["coda", 0], "b": 2, "k": 1.0, "asp": {"seg": 0, "pel": 2}},
	"vedova": {"d": true, "g": "vedova", "t": {"stoffa": Color(0.165, 0.150, 0.185), "stoffa2": Color(0.120, 0.108, 0.140), "fascia": Color(0.260, 0.235, 0.275)}, "c": ["rasati", 0], "k": 1.02, "asp": {"tru": 3, "pel": 1, "occ": 5}},
	"cieco": {"d": false, "v": ["negromante", 1], "t": {"stoffa": Color(0.24, 0.24, 0.25), "stoffa2": Color(0.11, 0.11, 0.13), "fascia": Color(0.42, 0.40, 0.36)}, "c": ["nodo", 8], "b": 5, "p": true, "k": 0.98, "asp": {"seg": 0, "occ": 5, "pel": 3}},
	"bottone": {"d": true, "g": "sarta", "t": {"stoffa": Color(0.11, 0.17, 0.21), "stoffa2": Color(0.30, 0.22, 0.12), "fascia": Color(0.30, 0.10, 0.11), "regno": Color(0.16, 0.19, 0.10)}, "c": ["caschetto", 3], "k": 0.96, "asp": {"tru": 4}},
}


func _su_misura(m: Dictionary) -> Personaggio:
	var regno: Color = PANNO.get(String(info.get("kd", "")), Color(0.26, 0.17, 0.10))
	var donna: bool = m.d
	var base := "base_donna" if donna else "base_uomo"
	var tinte: Dictionary = {"regno": regno}
	tinte.merge(m.t, true)
	var veste: Dictionary = {"gente_" + String(m.g): tinte} if m.has("g") else Antiche.veste(base, String(m.v[0]), int(m.v[1]), 0, tinte)
	if m.has("p"):
		veste["cappello_paglia"] = Antiche.PAGLIA
	var fig := Personaggio.umano(base, veste, String(m.get("arma", "nude")), 1)          # a mani nude: «pugni» ci mette le fasce
	var asp := _volto_png(String(info.get("fo", info.get("role", ""))), donna, m.has("p"))
	asp.merge({"bar": int(m.get("b", 0)), "seg": 0}, true)
	if m.has("c"):
		asp.merge({"cap": m.c[0], "tin": m.c[1]}, true)
	elif m.has("ca"):
		var quale := maxi(0, ["tigre", "fenice", "drago"].find(String(info.get("kd", ""))))
		asp.cap = m.ca[quale % (m.ca as Array).size()]
		if m.has("ba"):
			asp.bar = m.ba[quale % (m.ba as Array).size()]
		if m.has("ti"):
			asp.tin = m.ti[quale % (m.ti as Array).size()]
	asp.merge(m.asp, true)
	fig.metti_testa(Aspetto.stile(asp), Aspetto.tinta(asp), Color(0.15, 0.15, 0.2), tinte.regno)
	Aspetto.applica(fig, asp, donna)
	fig.scale = Vector3.ONE * float(m.k)
	return fig


## La figura di un PNG (abitanti, guardie, maestri, viandanti…) dal suo ruolo.
func _png() -> Personaggio:
	var regno := Dati.stoffa_regno(info.get("kd"))
	var ruolo := String(info.get("role", ""))
	var mia = SU_MISURA.get(String(info.get("fo", ruolo)))
	if mia is Dictionary:
		return _su_misura(mia)
	# chi è, dal vestito: guardie e araldo in ferro, il veterano con quello che gli resta, maestri e custodi con la veste lunga e i teschi alla cintura, gli altri in panno e cuoio
	var arma: String = {"guardia": "sword", "araldo": "sword", "veterano": "sword", "maestro": "staff", "custode": "staff"}.get(ruolo, "fists")
	var classe := "negromante" if ruolo in ["maestro", "custode"] else "lama"
	var grado: int = {"guardia": 2, "araldo": 3, "veterano": 1, "maestro": 1, "custode": 2}.get(ruolo, 0)
	var elmo: int = {"guardia": 2, "araldo": 3}.get(ruolo, 0)
	var tinte := {"regno": regno}
	match ruolo:
		"araldo": tinte = {"regno": Color(0.62, 0.08, 0.06), "piastre": Color(0.30, 0.10, 0.07), "lamelle": Color(0.34, 0.07, 0.05), "bordo": Color(0.46, 0.34, 0.16)}
		"maestro", "custode": tinte.merge({"stoffa": Color(0.34, 0.31, 0.25), "stoffa2": Color(0.20, 0.18, 0.15)})
		"veterano": tinte = {"regno": Color(0.42, 0.16, 0.12), "stoffa": Color(0.16, 0.14, 0.12), "piastre": Color(0.24, 0.20, 0.17), "cuoio": Color(0.14, 0.09, 0.06)}
		"guardia": pass
		_: tinte.merge({"stoffa": regno.darkened(0.62), "stoffa2": Color(0.10, 0.08, 0.07), "fascia": regno.darkened(0.7)})
	var donna := ruolo == "guardia" and id % 2 == 0          # una guardia su due: cuoio e ferro come gli altri, a viso scoperto
	var veste := Antiche.veste("base_donna", "ombra", 2, 0, {"regno": regno}) if donna else Antiche.veste("base_uomo", classe, grado, elmo, tinte)
	if donna:
		elmo = 0
	if ruolo in ["veterano", "maestro"]:
		veste["cappello_paglia"] = Antiche.PAGLIA
	var fig := Personaggio.umano("base_donna" if donna else "base_uomo", veste, arma, 2 if donna else 1)
	var asp := _volto_png(ruolo, donna, veste.has("cappello_paglia") or elmo > 0)
	var copre := Antiche.copre(classe, elmo)
	fig.coperto = 1.0 if copre == 2 else 0.0
	fig.metti_testa(Antiche.capelli(classe, elmo, Aspetto.stile(asp)), Aspetto.tinta(asp), Color(0.15, 0.15, 0.2), regno)
	Aspetto.applica(fig, asp, donna)
	return fig


## Il volto di un PNG: sempre lo stesso per quella persona (nome, regno e posto), diverso da quello degli altri.
func _volto_png(ruolo: String, donna: bool, a_capo_coperto: bool) -> Dictionary:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("%s|%s|%s|%d|%d" % [info.get("n", ""), ruolo, info.get("kd", ""), int(float(info.get("x", 0)) / 3.0), int(float(info.get("z", 0)) / 3.0)])
	var asp := Aspetto.a_caso(donna, dado, true)
	if asp.is_empty():
		return asp
	if donna:
		# le PNG donne portano la chioma lunga o il caschetto (piacciono all'autore); le guardie anche coda e treccia
		var acconciature := ["chioma", "caschetto", "coda", "treccia"] if ruolo == "guardia" else ["chioma", "caschetto"]
		asp.cap = acconciature[(id / 2) % acconciature.size()]
		asp.tin = [0, 1, 2, 3, 0, 1][dado.randi_range(0, 5)]
		asp.tru = dado.randi_range(1, 5)
		asp.seg = 0
	elif a_capo_coperto:
		asp.cap = "corti"
	match ruolo:
		"maestro": asp.merge({"tin": 8, "bar": 5, "seg": 0}, true)          # il vecchio maestro: barba da eremita, bianca
		"custode": asp.merge({"tin": 7, "bar": 3}, true)
		"veterano": asp.merge({"tin": 7, "bar": 4, "seg": 1}, true)         # il Vecchio Han: barba piena e la cicatrice sull'occhio
	return asp


func _costruisci() -> void:
	if corpo != null:
		corpo.queue_free()
		corpo = null
	match tipo:
		"p":
			corpo = _giocatore()
		"m":
			var d: Dictionary = Dati.MOBS.get(String(info.get("ty", "")), {})
			var scala := float(d.get("scale", 1.0))
			raggio = float(d.get("raggio", 0.6 * scala))
			if String(info.get("ty", "")) == "giurato_caduto":
				add_to_group("giurato_desto")          # finché c'è, nel Tempio sul basamento non sta in ginocchio nessuno (luogo_tempio.gd)
			var colore := Dati.colore(d.get("color", 0x777777))
			var modello := String(d.get("model", ""))
			# figure dei mostri (mostri.gd): bestie, spiriti, banditi, statue, capi; sotto i ripieghi di prima
			if String(info.get("ty", "")) == "mantice_forgia":
				corpo = Cripta.mantice_ardente(scala)      # il mantice di cuoio e ferro della Forgia (cripta.gd)
			elif String(info.get("ty", "")) == "fiore_luna":
				corpo = Cripta.fiore_luna(scala)           # il fiore che la Dama fa sbocciare nel Giardino (cripta.gd)
			elif String(info.get("ty", "")).begins_with("esa_"):
				corpo = FigureEsattori.crea(String(info.ty), info)      # i tre Esattori e quello che mettono in campo
			elif not d.get("dummy", false) and modello != "obelisk":
				corpo = Mostri.crea(String(info.get("ty", "")), d)
			if corpo != null:
				pass
			elif d.get("dummy", false):
				corpo = Fantoccio.crea()
			elif Personaggio.SPECIE.has(modello):
				corpo = Personaggio.animale(modello, colore, scala)
			elif modello.begins_with("bandit") or modello == "general":
				var veste := {"veste": colore, "pantaloni": colore.darkened(0.3)}
				if modello == "general":
					veste["nubi"] = {"stoffa": Color(0.5, 0.1, 0.1)}
					veste["elmo_drago"] = true
				if ha_completi("base_uomo"):
					# banditi: completo dell'assassino nei colori del mostro; generale: corazza leggendaria della Lama
					var tinte := {"stoffa": colore, "stoffa2": colore.darkened(0.3), "fascia": colore.darkened(0.5), "regno": Color(0.45, 0.1, 0.08)}
					veste = completo("lama", 4, {"stoffa": Color(0.3, 0.08, 0.06), "stoffa2": Color(0.12, 0.08, 0.07), "fascia": Color(0.7, 0.55, 0.3), "regno": Color(0.5, 0.1, 0.1)}) if modello == "general" else completo("ombra", 1 if modello == "bandit_archer" else 0, tinte)
				corpo = Personaggio.umano("base_uomo", veste, "bow" if modello == "bandit_archer" else "sword", 2, Color(0.62, 0.48, 0.38))
				corpo.metti_testa("hood" if modello != "general" else "short", Color(0.08, 0.07, 0.06), colore.darkened(0.2))
				corpo.scale = Vector3.ONE * scala
			elif modello == "terracotta" or modello == "custode":
				# guerrieri di terracotta: il corpo base tutto color argilla, con corazza ed elmo
				var argilla := colore.lerp(Color(0.62, 0.36, 0.24), 0.6)
				var capi := {"veste": argilla.darkened(0.15), "pantaloni": argilla.darkened(0.25), "lamellare": {"stoffa": argilla.darkened(0.3), "piastre": argilla, "bordo": argilla.darkened(0.2)}, "elmo_bronzo": true, "stivali_cuoio": true}
				if modello == "custode":
					capi = {"veste": Color(0.12, 0.1, 0.16), "pantaloni": Color(0.08, 0.07, 0.1), "nubi": {"stoffa": Color(0.35, 0.1, 0.45)}, "elmo_drago": true, "stivali_nube": true}
				if ha_completi("base_uomo"):
					if modello == "custode":
						capi = completo("lama", 4, {"stoffa": Color(0.12, 0.1, 0.16), "stoffa2": Color(0.08, 0.07, 0.1), "fascia": Color(0.5, 0.3, 0.6), "regno": Color(0.35, 0.1, 0.45)})
					else:
						# tutto d'argilla, anche le piastre
						capi = completo("lama", 2, {"stoffa": argilla.darkened(0.15), "stoffa2": argilla.darkened(0.25), "fascia": argilla.darkened(0.1),
								"regno": argilla.darkened(0.3), "lamelle": argilla, "piastre": argilla.darkened(0.1), "bordo": argilla.darkened(0.2), "cuoio": argilla.darkened(0.35)})
				corpo = Personaggio.umano("base_uomo", capi, "sword", 4 if modello == "custode" else 2, argilla if modello == "terracotta" else Color(0.3, 0.28, 0.36))
				corpo.scale = Vector3.ONE * scala
			elif modello == "lantern":
				corpo = Personaggio.lanterna_spettrale(colore, scala)
			elif modello == "shade":
				corpo = Personaggio.ombra(colore, scala)
			elif modello == "obelisk":
				corpo = Personaggio.obelisco(colore, scala)
			else:
				corpo = Personaggio.sagoma(colore, scala, 1.8)
		"n":
			if String(info.get("role", "")) == "vessillo":
				# lo stendardo che una casata ha piantato per chiamare gli altri (server/casata.js)
				corpo = Personaggio.new()
				var v := Vessillo.crea(info.get("cas", {}), "piantato")
				corpo.add_child(v)
				corpo.altezza = 4.3
				if int(info.get("nu", 0)) == 1:
					v.pianta.call_deferred()
			elif String(info.get("role", "")) == "banco":
				# un banco del Mercato delle Lanterne: cambia aspetto con chi ci vende (server/mercato.js)
				corpo = Personaggio.new()
				corpo.add_child(BancoMercato.crea(info.get("ban")))
				corpo.altezza = 3.6
			elif String(info.get("role", "")) == "calderone":
				corpo = Personaggio.new()
				corpo.add_child(Raccolta.pentola())
				corpo.altezza = 1.0
			elif String(info.get("role", "")) in Fuoco.RUOLI:
				# un punto di un luogo (fuoco, altare, braciere): non è una persona, ma ci si «parla» allo stesso modo
				corpo = Personaggio.new()
				corpo.add_child(Fuoco.punto(info))
				corpo.altezza = 1.5
				nome = Fuoco.nome_punto(info)
				colore_nome = Color(1.0, 0.8, 0.5) if String(info.get("role", "")) != "braciere" else Color(0.55, 0.95, 0.85)
			else:
				corpo = _png()
		"d":
			# oggetto caduto: la cosa vera posata per terra, e legata sopra la lanterna che ne dice la rarità (oggetto_terra.gd)
			corpo = Personaggio.new()
			oggetto = OggettoTerra.crea(info)
			corpo.add_child(oggetto)
			nome = OggettoTerra.nome_di(info)
			colore_nome = oggetto.colore
			rarita = oggetto.rar
			r = 0.0                              # il campo `r` di un oggetto è la rarità, non dove guarda
			br = 0.0
			corpo.altezza = 0.75
	if corpo != null:
		add_child(corpo)
		corpo.alleggerisci.call_deferred()        # dopo `sfoltisci`: che cosa si disegna da lontano
		if corpo.has_method("stato"):
			corpo.call("stato", hp / mhp)
		if morto:
			corpo.muori()
	if tipo == "p":
		# in sella: livello del destriero (`ml`); i server vecchi mandano solo il grado `mt` (1-3)
		var liv := sella
		sella = -1
		if liv <= 0:
			liv = int(info.get("ml", [0, 1, 10, 20][clampi(int(info.get("mt", 0)), 0, 3)]))
		in_sella(liv)
	if is_inside_tree():
		desta()


## Completo di una classe (tools/blender/completi.py): vesti di sotto «<classe>_base» + sopravveste o armatura del grado
## (0 = senza armatura, 1-4 = grado dell'armatura). colori: tinte delle parti stoffa, stoffa2, fascia, regno
## (e, per chi ne ha bisogno, anche piastre, lamelle, bordo, cuoio: altrimenti restano quelle del modello).
static func completo(classe: String, grado: int, colori: Dictionary) -> Dictionary:
	var antico := Antiche.veste("base_uomo", classe, clampi(grado, 0, 4), 0, colori)
	if not antico.is_empty():
		return antico
	return {classe + "_base": colori, "%s_%d" % [classe, clampi(grado, 0, 4)]: colori}


## Il modello ha i capi dello stile nuovo per la classe?
static func ha_nuovi(modello: String, classe: String) -> bool:
	var capi: Array = Dati.indice.get("modelli", {}).get(modello, {}).get("capi", [])
	return capi.has(classe + "_n0") or capi.has(classe + "_x0") or Antiche.ha(modello, classe + "_a0")


## I capi del grado nello stile nuovo: la Lama ha completi suoi (`lama_n<g>`), le altre classi il completo di sempre
## più un capo di aggiunte (`<classe>_x<g>`: stivali, stoffa del regno, mantello). Senza capi nuovi: quelli di sempre.
static func completo_nuovo(modello: String, classe: String, grado: int, colori: Dictionary) -> Dictionary:
	var capi: Array = Dati.indice.get("modelli", {}).get(modello, {}).get("capi", [])
	var g := clampi(grado, 0, 4)
	var antico := Antiche.completo(modello, classe, g, colori)
	if not antico.is_empty():
		return antico
	if capi.has("%s_n%d" % [classe, g]):
		var sotto := colori
		if g >= 2:
			# dal cavaliere in su gambesone, gorgiera e schinieri coprono tutta la veste di sotto: restano solo i pantaloni
			# (un lembo del colletto spuntava dalla corazza, e sono tre disegni in meno)
			sotto = colori.duplicate()
			sotto["senza"] = ["stoffa", "fascia", "cuoio"]
		return {classe + "_base": sotto, "%s_n%d" % [classe, g]: colori}
	var wear := completo(classe, g, colori)
	if capi.has("%s_x%d" % [classe, g]):
		wear["%s_x%d" % [classe, g]] = colori
	return wear


## Il modello ha i completi per classe? (indice.json, capi del modello)
static func ha_completi(modello: String, classe := "lama") -> bool:
	return (Dati.indice.get("modelli", {}).get(modello, {}).get("capi", []) as Array).has(classe + "_base") or Antiche.ha(modello, classe + "_base")


func _giocatore() -> Personaggio:
	return figura_giocatore(info if io else Guardaroba.davanti(info), io)


## La figura di un giocatore dalle sue informazioni (cls, sx, kd, asp, w/b/h/f e potenziamenti): in gioco e, senza server,
## nelle schermate d'accesso e di creazione. mio: gli effetti dell'equipaggiamento in versione piena.
static func figura_giocatore(info: Dictionary, mio := false) -> Personaggio:
	var classe := String(info.get("cls", "lama"))
	var cls: Dictionary = Dati.CLASSES.get(classe, {})
	var look: Dictionary = cls.get("look", {})
	var gr := Guardaroba.di(info)                 # l'aspetto scelto da chi gioca: vince su quello dell'equipaggiamento, pezzo per pezzo
	var regno := Guardaroba.colore(info.get("tn"), Dati.stoffa_regno(info.get("kd")))
	var grado := 0
	var corazza = info.get("b")
	if corazza != null and Dati.ITEMS.has(corazza):
		grado = clampi(int(Dati.ITEMS[corazza].get("tier", 0)), 0, 4)
	var lista: Array = Dati.indice.get("classi", {}).get(classe, ["base_uomo", "base_donna"])
	var modello: String = lista[mini(1 if String(info.get("sx", "m")) == "f" else 0, lista.size() - 1)]
	var wear := {}
	if (gr.has("z") or gr.has("t")) and Antiche.ha(modello, classe + "_a0"):
		wear = Guardaroba.corpo(modello, classe, grado, regno, gr)
	elif ha_completi(modello, classe):
		# completo della classe: colori del «look» della classe, accento nel colore del regno
		var tinte := Guardaroba.colori(classe, regno)          # nello stile dark fantasy stoffe quasi nere, metalli bruniti
		if info.get("tn") != null:                           # tinta da un Conciatore: mantello, strisce e fasce
			tinte["regno"] = regno
			tinte["fascia"] = regno.darkened(0.22)
		wear = completo_nuovo(modello, classe, grado, tinte)       # stile nuovo se il modello lo ha, sennò i capi di sempre
		if Tenebra.ha_modelli(modello, classe):
			# completo e copricapo dark fantasy modellati (tools/blender/completi.py, `tenebra`): al posto di quelli per grado
			wear = {classe + "_base": tinte, classe + "_t": tinte, classe + "_te": tinte}
	else:
		# modelli senza completi: vesti ricavate dal corpo e armature uguali per tutte le classi
		wear = {"veste": Dati.colore(look.get("robe", 0x555555)), "pantaloni": Dati.colore(look.get("pants", 0x333333))}
		wear["bracciali"] = Dati.colore(look.get("trim", 0x8a7a5a)).darkened(0.35)
		wear["gambali"] = Dati.colore(look.get("robe", 0x555555)).darkened(0.25)
		if grado >= 1:
			var capo: String = ["", "tunica", "lamellare", "giada", "nubi"][grado]
			wear[capo] = {"stoffa": regno, "piastre": Dati.colore(look.get("trim", 0x999999))} if grado == 1 else {"stoffa": regno}
	# copricapi e calzari dei gradi intermedi usano il modello di un pezzo dei quattro gradi (campo `aspetto`)
	if ha_nuovi(modello, classe) and not Tenebra.ha_modelli(modello, classe):
		pass                            # stile nuovo: gli stivali fanno parte del completo (crescono col grado della corazza)
	elif info.get("f") != null:
		wear[String(Dati.ITEMS.get(String(info.f), {}).get("aspetto", info.f))] = true
	else:
		wear["sandali"] = true          # senza calzari equipaggiati: sandali, non piedi nudi
	var oscuro := Tenebra.ha_modelli(modello, classe)
	var copre := 0                  # quanto il copricapo nasconde: i capelli, o anche la faccia
	var elmo := Guardaroba.elmo(info, gr)
	var unico := String(elmo.id)                 # l'id, se in testa c'è un pezzo unico
	if unico != "":
		copre = [0, 0, 2][Unici.copre(unico)]
	elif elmo.g > 0 and not oscuro:
		# copricapo della classe (fasce, frontali, diademi: tools/blender/completi.py) secondo il grado del pezzo;
		# sui modelli che non li hanno resta l'elmo uguale per tutti
		var capo_h := "%s_ae%d" % [elmo.cls, elmo.g]
		var suo: Dictionary = Dati.CLASSES.get(elmo.cls, cls).get("look", {})
		var tinte_h := Guardaroba.tingi({"stoffa": Dati.colore(suo.get("robe", 0x555555)), "stoffa2": Dati.colore(suo.get("pants", 0x333333)),
				"fascia": Dati.colore(suo.get("trim", 0x8a7a5a)), "regno": regno}, gr)
		if Antiche.ha(modello, capo_h):
			copre = Antiche.copre(elmo.cls, elmo.g)
			wear[capo_h] = tinte_h
		elif (Dati.indice.get("modelli", {}).get(modello, {}).get("capi", []) as Array).has("%s_e%d" % [elmo.cls, elmo.g]):
			wear["%s_e%d" % [elmo.cls, elmo.g]] = tinte_h
		elif info.get("h") != null:
			wear[String(Dati.ITEMS.get(String(info.h), {}).get("aspetto", info.h))] = true
	var tipo_arma := "fists"
	var grado_arma := 1
	var arma = info.get("w")
	if arma != null and Dati.ITEMS.has(arma):
		tipo_arma = String(Dati.ITEMS[arma].get("wt", "sword"))
		grado_arma = Guardaroba.arma(tipo_arma, Unici.grado(Dati.ITEMS[arma]), gr)
	var p := Personaggio.umano(modello, wear, tipo_arma, grado_arma, Color(0.8, 0.56, 0.4), Dati.colore(look.get("trim", 0xb8a070)))
	var donna := String(info.get("sx", "m")) == "f"
	var asp: Dictionary = info.asp if info.get("asp") is Dictionary else {}
	var stile := String(look.get("hairStyle", "short"))
	if donna and stile in ["topknot", "bald"]:
		stile = "long"
	var capelli := Dati.colore(look.get("hair", 0x1a1210)) if look.get("hair") != null else Color(0.1, 0.08, 0.07)
	if not asp.is_empty():
		stile = Aspetto.stile(asp)               # l'aspetto scelto da chi gioca vince su quello della classe
		capelli = Aspetto.tinta(asp)
	if unico != "" and Unici.copre(unico) == 1 and stile == "topknot":
		stile = "short"          # la crocchia starebbe in mezzo alle facce legate dietro
	if oscuro and stile != "bald":
		stile = "short"          # sotto elmi chiusi e cappucci niente crocchie o code (i copricapi di classe lasciano liberi i capelli)
	if copre > 0 and stile != "bald":
		stile = "hood" if copre == 1 else "bald"             # sotto un cappuccio capelli rasati, sotto un elmo chiuso niente
	p.metti_testa(stile, capelli, Dati.colore(look.get("robe", 0x26293a)), regno)
	# chi porta una maschera (cappucci scuri, Ombra dal secondo copricapo in su o in corazza di quarto grado): vedi Aspetto.applica
	p.coperto = 1.0 if (unico != "" and Unici.copre(unico) > 0) or oscuro or copre == 2 or (copre == 1 and elmo.cls in ["ombra", "mietitore"]) or (gr.get("z", {}).is_empty() and classe == "ombra" and (grado >= 4 or wear.has("ombra_e2") or wear.has("ombra_e3") or wear.has("ombra_e4"))) else 0.0
	if not asp.is_empty():
		Aspetto.applica(p, asp, donna)
	if unico != "":
		Unici.capo(p, unico)
	p.metti_effetti(int(info.get("wu", 0)), int(info.get("wr", 0)), int(info.get("bu", 0)), int(info.get("br", 0)), mio, gr)
	var corona := String(gr.get("co", ""))                       # la corona si può tenere anche a testa scoperta
	if info.get("h") != null and (elmo.g > 0 or corona.length() > 1):
		Elmi.vesti(p, elmo.cls if elmo.g > 0 else corona, int(info.get("hu", 0)), int(info.get("hr", 0)), corona)
	p.aura_scelta = gr
	if info.get("au") != null:
		p.metti_aura(String(info.au), false)
	return p


## Aggiorna l'aspetto quando cambia l'equipaggiamento.
func cambia_aspetto(nuovo: Dictionary) -> void:
	var diverso := false
	for c in ["w", "b", "h", "f", "wu", "wr", "bu", "br", "hu", "hr"]:
		var v: Variant = nuovo.get(c, 0 if String(c).length() == 2 else null)      # potenziamento e rarità: chi non li manda dice zero, non «niente»
		if info.get(c) != v:
			diverso = true
		info[c] = v
	for c in ["asp", "sx", "gr", "tn"]:          # il volto e l'aspetto scelto non arrivano con l'equipaggiamento: contano solo se ci sono
		if nuovo.has(c) and nuovo[c] != info.get(c):
			info[c] = nuovo[c]
			diverso = true
	if diverso:
		_costruisci()


## L'aspetto scelto nel Guardaroba (`gr`, o null) e la tinta dei drappi: quello che si indossa resta com'è (a `cambia_aspetto` chi non lo nomina lo toglie).
func cambia_guardaroba(gr: Variant, tn: Variant) -> void:
	if gr == info.get("gr") and tn == info.get("tn"):
		return
	info["gr"] = gr
	info["tn"] = tn
	_costruisci()


## Aggiornamento compatto dal server: [id, x, z, r, hp, mhp, lvl, morto, postura%, squilibrato]
func aggiorna(u: Array) -> void:
	if corpo != null and absf(float(u[1]) - bx) + absf(float(u[2]) - bz) > 0.05:
		corpo.spostato()
	bx = float(u[1])
	bz = float(u[2])
	br = float(u[3])
	hp = float(u[4])
	mhp = maxf(1.0, float(u[5]))
	lvl = int(u[6])
	if tipo == "p":
		DragoFedele.cura(self)
	var era_morto := morto
	morto = int(u[7]) == 1 or (morto and tipo == "m" and hp <= 0.0)       # di un mostro il server non dice «morto», dice vita zero: senza, si rialza appena caduto
	if u.size() > 8:
		postura = int(u[8])
		squilibrato = int(u[9]) == 1
	if corpo != null:
		if corpo.has_method("stato"):
			corpo.call("stato", hp / mhp)
		if morto and not era_morto:
			cadi()
		elif era_morto and not morto:
			_cade = false
			if tipo == "m":
				corpo.position = Vector3.ZERO
			corpo.rialza()


## Ogni quanti secondi dà un attacco normale: per i mostri lo dicono i dati, per gli altri giocatori si misura fra un colpo e l'altro.
func ritmo_attacchi() -> float:
	if tipo == "m":
		return float(Dati.MOBS.get(String(info.get("ty", "")), {}).get("aspd", 1500)) / 1000.0
	var ora := Gesti.ora()
	var passati := (ora - _colpo_prima) / 1000.0
	_colpo_prima = ora
	return passati if passati < 3.0 else 1.5


## Cade quando arriva il colpo che l'ha ucciso: il server lo dice appena l'ha deciso, e la lama (o la freccia) è ancora a mezz'aria.
func cadi() -> void:
	if _cade or corpo == null:
		return
	if _aff != null:
		_aff.togli_tutto()
	if tipo == "m" and is_inside_tree() and not corpo.has_method("ondata"):
		get_tree().create_timer(1.95).timeout.connect(_affonda)
	_cade = true
	caduto = maxi(Gesti.ora(), colpo_in_volo)
	var manca := (colpo_in_volo - Gesti.ora()) / 1000.0
	if manca > 0.02 and is_inside_tree():
		get_tree().create_timer(minf(manca, 1.2)).timeout.connect(_giu)
	else:
		_giu()


func _giu() -> void:
	if _cade and corpo != null:
		corpo.muori()
		Sbalzo.lancia(self)
		if SuoniCreature.io != null:
			SuoniCreature.io.cade(self)


## Il corpo di un mostro ucciso il server lo toglie dopo 2,5 secondi: nell'ultimo mezzo secondo va giù piano nell'erba, sennò sparirebbe di
## colpo (gli obelischi no: restano in pezzi dove sono).
func _affonda() -> void:
	if _cade and corpo != null:
		create_tween().tween_property(corpo, "position:y", corpo.position.y - 0.4 * corpo.altezza * corpo.scale.y, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## Un effetto messo addosso (veleno, ferita, stordimento, rallentamento, marchio): si vede sul corpo finché dura.
func afflizione(nome: String, ms: float) -> void:
	if morto or nome.is_empty() or (in_ginocchio and nome == "__stordito"):
		return
	if _aff == null:
		_aff = Afflizioni.new()
		_aff.altezza = alta()
		add_child(_aff)
	_aff.metti(nome, ms)


## Marchi dell'Ombra addosso (0 = tolti).
func marchi(n: int, ms: float) -> void:
	if morto and n > 0:
		return
	if _aff == null:
		if n <= 0:
			return
		_aff = Afflizioni.new()
		_aff.altezza = alta()
		add_child(_aff)
	_aff.marchi(n, ms)


func guarda(verso: Entita) -> void:
	if verso != null:
		r = atan2(verso.x - x, verso.z - z)
		br = r
		if corpo != null:
			# le armi lunghe scelgono l'affondo da quanto è lontano chi colpiscono (Personaggio._che_arriva). Si misura da dove li ha messi il server: chi arriva di corsa, qui, è ancora un passo indietro
			corpo.bersaglio_a = Vector2((verso.x if verso.io else verso.bx) - (x if io else bx), (verso.z if verso.io else verso.bz) - (z if io else bz)).length() / maxf(corpo.scale.y, 0.1)
			corpo.bersaglio_scappa = verso.velocita > 1.0


## Quanto è alta la figura: élite e boss in armatura sono corpi normali ingranditi, e `corpo.altezza` da sola è quella di un uomo.
func alta() -> float:
	return corpo.altezza * corpo.scale.y if corpo != null else 2.0


func testa() -> Vector3:
	return global_position + Vector3(0, (alta() + (corpo.position.y if corpo != null and sella > 0 else 0.0)) * scale.y, 0)


## Dove finisce la figura con tutto quello che porta: lì sopra sta il nome. Quasi sempre è la testa; chi ha in capo qualcosa di molto alto lo dice nel meta «cima» (in metri della figura).
func cima() -> Vector3:
	var su := testa()
	if corpo != null and corpo.has_meta("cima"):
		su.y += (float(corpo.get_meta("cima")) - corpo.altezza) * corpo.scale.y * scale.y
	return su


## Dove si vedono i colpi: il petto, ma su un gigante non più su di dove arriva una lama.
func petto() -> Vector3:
	if _petto_fino > Gesti.ora():
		return global_position + Vector3(0, _petto_su, 0)
	return global_position + Vector3(0, minf(alta() * 0.55, 2.6), 0)


## Per `secondi` i colpi gli arrivano a `metri` da terra: c'è qualcuno che gli è salito addosso (Giganti.scala).
var _petto_su := 0.0
var _petto_fino := 0
func petto_su(metri: float, secondi: float) -> void:
	_petto_su = metri
	_petto_fino = Gesti.ora() + int(secondi * 1000.0)


## Quanto è staccato da terra, in metri, durante un salto.
func sollevato() -> float:
	return _alzata


var _posata := Vector2.INF
var _girata := INF
var _alzata := 0.0
func _posa() -> void:
	var q := dove()
	var alto := sin(PI * (1.0 - _corre / _corre_in)) * _arco if _corre > 0.0 and _stacco < 0.0 else 0.0
	if r + _schiena != _girata:
		_girata = r + _schiena
		rotation.y = _girata
	if q == _posata and alto == 0.0 and _alzata == 0.0:
		return                                  # chi sta fermo è già al suo posto
	_posata = q
	_alzata = alto
	position = Vector3(q.x, Dati.altezza(q.x, q.y) + alto, q.y)


## Uno scatto: chi lo fa è già arrivato (x, z), ma lo si vede correre lì da `da` in `durata` secondi, salendo di `arco` metri a metà strada.
## Con `stacco` >= 0 è un teletrasporto: resta dov'era per `stacco` secondi, poi è di là, e a scorrere è solo la visuale.
func scatta(da: Vector2, durata: float, arco := 0.0, stacco := -1.0) -> void:
	_da = da
	_corre_in = maxf(durata, 0.05)
	_corre = _corre_in
	_arco = arco
	_stacco = stacco
	_posa()


## Appena entra nel mondo, o cambia corpo: la prima posa subito, sennò per un fotogramma lo si vede a braccia aperte.
func desta() -> void:
	_posa()
	passo_sella(0.0, true)


## Un rinforzo che arriva (Effetti.sorge): si tira su da terra o prende corpo dal fumo, dopo `fra` secondi. Finché non è in piedi resta dov'è comparso, anche se il server lo fa già correre.
func esce(da_terra: bool, fra: float) -> void:
	if corpo == null:
		return
	const DURA := 0.62
	_fermo = fra + DURA
	var t := create_tween()
	if da_terra:
		var giu := -corpo.altezza * corpo.scale.y * 1.05
		corpo.position.y = giu
		t.tween_interval(fra + 0.01)
		t.tween_property(corpo, "position:y", 0.0, DURA).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		var grande := corpo.scale
		corpo.scale = grande * 0.12
		t.tween_interval(fra + 0.01)
		t.tween_property(corpo, "scale", grande, DURA * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Dove lo si vede, in pianta: (x, z), o lungo la strada durante uno scatto. `visuale`: dove deve guardare la visuale, che non salta mai.
func dove(visuale := false) -> Vector2:
	var qui := Vector2(x, z)
	if _corre <= 0.0:
		return qui
	var u := 1.0 - _corre / _corre_in
	if _stacco >= 0.0 and not visuale:
		return _da if _corre_in - _corre < _stacco else qui
	return _da.lerp(qui, smoothstep(0.0, 1.0, u) if _stacco >= 0.0 else pow(u, 1.35))


## Sta correndo uno scatto (l'arma non lascia la scia: sarebbe un telo lungo metri).
func scatta_ora() -> bool:
	return _corre > 0.0


## Quanti secondi passano fra un aggiornamento e l'altro. Una scena di regno ha duecento figure, e muoverle tutte a ogni fotogramma si prendeva due terzi del tempo
## del processore: chi è lontano, o fuori dallo sguardo, si muove meno volte al secondo. Il tempo saltato si somma, perciò passi e gesti vanno alla stessa velocità.
const VICINO := 15.0                     # fin qui sempre, anche alle spalle: l'ombra si vede
const LONTANO := 36.0
const LONTANISSIMO := 62.0
var _fermo := -1.0                       # > 0: sta ancora arrivando (`esce`)
var _ogni := 0.0
var _attesa := 0.0
var _saltato := 0.0
static var _visto := -1                  # dov'è la telecamera: si legge una volta sola a fotogramma
static var _occhio := Vector3.ZERO
static var _sguardo := Vector3.FORWARD


func _ritmo() -> float:
	if io or _corre > 0.0:
		return 0.0
	var f := Engine.get_process_frames()
	if f != _visto:
		_visto = f
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return 0.0
		_occhio = cam.global_position
		_sguardo = -cam.global_basis.z
	var verso := position - _occhio
	var d := verso.length() - raggio * 2.0          # (un boss si vede da più lontano)
	if d < VICINO:
		return 0.0
	if verso.dot(_sguardo) < 0.5 * verso.length():
		return 0.09
	if d > 24.0 and velocita < 0.15 and (corpo == null or corpo.quieto()):
		return 0.075                                  # chi respira e basta
	return 0.0 if d < LONTANO else (0.03 if d < LONTANISSIMO else 0.046)


func _process(dt: float) -> void:
	_saltato += dt
	_attesa -= dt
	if _attesa > 0.0 and _corre <= 0.0:
		return
	dt = _saltato
	_saltato = 0.0
	var ogni := _ritmo()
	_attesa = ogni if ogni == _ogni else ogni * randf_range(0.4, 1.0)      # chi cambia ritmo si sfalsa dagli altri: sennò si muovono tutti nello stesso fotogramma
	_ogni = ogni
	_corre = maxf(0.0, _corre - dt)
	if not io:
		var px := x
		var pz := z
		_fermo = maxf(-1.0, _fermo - dt)
		var k := minf(1.0, dt * (10.0 if _fermo <= -1.0 else 10.0 * clampf(-_fermo * 2.0, 0.0, 1.0)))          # chi si sta tirando su da terra aspetta, poi raggiunge il server senza strappi
		x = lerpf(x, bx, k) if absf(bx - x) + absf(bz - z) > 0.001 else bx
		z = lerpf(z, bz, k) if absf(bz - z) > 0.001 else bz
		r = lerp_angle(r, br, minf(1.0, dt * 12.0)) if absf(angle_difference(r, br)) > 0.001 else r
		var v := Vector2(x - px, z - pz).length() / maxf(dt, 1e-4)
		velocita = lerpf(velocita, v, minf(1.0, dt * 8.0))
		if tipo == "m" and String(info.get("ty", "")) == "passo_indietro":
			_schiena = lerpf(_schiena, PI if velocita > 0.9 and not morto else 0.0, minf(1.0, dt * 9.0))
	_posa()
	passo_sella(dt, true)
	if cavallo == null and corpo != null and corpo.ha_segni():
		var qui := Vector3(x, r, z)
		if qui != _segni_qui or corpo.get_instance_id() != _segni_di:          # si è mosso, è appena comparso o è stato rifatto
			_segni_qui = qui
			_segni_di = corpo.get_instance_id()
			_posa_segni()
	else:
		_segni_di = 0

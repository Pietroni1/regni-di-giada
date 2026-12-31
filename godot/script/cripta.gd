class_name Cripta
extends Node3D
## Le Prove del Sigillo (la Cripta delle Mille Lanterne e la Forgia del Drago Addormentato) costruite da codice dalla
## pianta di shared/prove.js (Dati.gioco.PIANTE): la variante e lo stato delle porte li manda il server con `dg_start`
## e poi a ogni secondo con `dg` (aggiorna_stato). Stanze, muri, vuoti e ostacoli sono gli stessi del server.
##
## Ogni Prova ha il suo tema (TEMI): la Cripta è una tomba antica (conci consumati, fregio a greca, pilastri, nicchie
## con statue di terracotta, sarcofagi, urne, radici, lanterne appese a centinaia, nebbia bassa, lame di luce
## polverosa, l'abisso sotto il ponte); la Forgia una fucina dentro un vulcano (basalto fasciato di ferro, lago e
## cascate di lava, incudini, crogioli, mantici, catene, grate, il ponte che emerge dal lago); il Giardino della Luna
## Sommersa è all'aperto, di notte (stile 2, `aperto`): siepi su uno zoccolo di pietra con i lumi in cima ai pilastri,
## bosco di funghi giganti, viale dei glicini, campo delle lapidi, lo stagno con la luna riflessa e la passerella di
## legno, la serra di vetro, la Porta della Luna in fondo; fuori dalle siepi un bosco di pini, sopra il cielo.
## Leggerezza: le parti ferme di ogni stanza si fondono per materiale (Edifici.fondi), fiamme, aloni, fasci, nebbia e
## lanterne sono MultiMesh additivi senza luci; le poche luci vere si accendono solo vicino alla visuale.

const VISTA := 74.0
## Di che cosa sono fatte le statue delle Prove (i nomi sono quelli di scolpita.gdshader).
const PIETRE := {
	# (la passata finale delle Prove accende ogni colore caldo: una terracotta color terracotta, sotto le torce, era brace)
	"terracotta": {"colore": Color(0.41, 0.385, 0.42), "muschio": 0.0, "colature": 0.6, "crepe": 0.85},
	"bronzo": {"colore": Color(0.27, 0.285, 0.31), "metallo": 0.4, "verderame": 0.4, "muschio": 0.0, "colature": 0.45, "crepe": 0.0},
	"muschiosa": {"colore": Color(0.38, 0.40, 0.48), "muschio": 0.8, "colature": 0.7, "crepe": 0.5, "verde": Color(0.13, 0.30, 0.18)},
}
const TEMI := {
	"cripta": {"stile": 0, "alt": 7.0, "muro": Color(0.42, 0.40, 0.50), "pav": Color(0.36, 0.34, 0.40), "fregio": Color(0.3, 0.85, 0.7),
		"lume": Color(1.0, 0.66, 0.3), "boss": Color(0.75, 0.36, 1.0), "nebbia": Color(0.32, 0.38, 0.6), "fascio": Color(0.5, 0.62, 0.95),
		"vuoto": Color(0.3, 0.22, 0.5), "fondo": -16.0, "fluido": 1, "sfondo": Color(0.012, 0.012, 0.022), "ambiente": Color(0.44, 0.43, 0.56),
		"amb_forza": 0.92, "foschia": Color(0.045, 0.04, 0.085), "densita": 0.0155, "ferro": Color(0.09, 0.085, 0.09)},
	"forgia": {"stile": 1, "alt": 9.0, "muro": Color(0.37, 0.33, 0.34), "pav": Color(0.31, 0.28, 0.29), "fregio": Color(1.0, 0.5, 0.15),
		"lume": Color(1.0, 0.56, 0.2), "boss": Color(1.0, 0.62, 0.12), "nebbia": Color(0.75, 0.24, 0.05), "fascio": Color(1.0, 0.45, 0.15),
		"vuoto": Color(1.0, 0.36, 0.06), "fondo": -1.7, "fluido": 0, "sfondo": Color(0.03, 0.012, 0.008), "ambiente": Color(0.56, 0.47, 0.50),
		"amb_forza": 0.78, "foschia": Color(0.11, 0.04, 0.02), "densita": 0.013, "ferro": Color(0.075, 0.068, 0.065)},
	"giardino": {"stile": 2, "alt": 5.8, "muro": Color(0.40, 0.38, 0.54), "pav": Color(0.32, 0.29, 0.46), "fregio": Color(0.7, 0.85, 1.0),
		"lume": Color(0.55, 0.8, 1.0), "boss": Color(0.78, 0.6, 1.0), "nebbia": Color(0.25, 0.4, 0.75), "fascio": Color(0.6, 0.75, 1.0),
		"vuoto": Color(0.25, 0.45, 0.95), "fondo": -0.55, "fluido": 2, "sfondo": Color(0.012, 0.022, 0.075), "ambiente": Color(0.42, 0.5, 0.78),
		"amb_forza": 0.95, "foschia": Color(0.035, 0.06, 0.17), "densita": 0.0075, "ferro": Color(0.07, 0.07, 0.09),
		"aperto": true, "luna": Color(0.72, 0.82, 1.0), "luna_e": 0.75},
}
## Tema di ogni ALA dentro una Prova (l'autore: «dai dei temi ai dungeon, non tutti con grafica uguale»): colori di muro
## e pavimento, variante del muro (`prova_muro`: 1 ossario, 2 bronzo e giada, 3 lacca rossa, 4 lamiera, 5 scoria,
## 6 tesoro, 7 ossidiana), motivo del pavimento ed emblema al centro delle sale (`prova_pavimento`), colore del fregio
## acceso e della nebbia bassa. La chiave "" vale per le sale comuni, "boss" per la sala del boss e il corridoio che ci
## porta, "tesoro" per la camera del tesoro. Una Prova nuova = una voce in TEMI e una qui.
const ALI_TEMI := {
	"cripta": {
		"": {"emblema": 0},
		"ovest": {"muro": Color(0.50, 0.43, 0.31), "pav": Color(0.40, 0.33, 0.24), "var": 1, "motivo": 1, "emblema": 2, "fregio": Color(0.35, 1.0, 0.6), "nebbia": Color(0.25, 0.6, 0.35)},
		"centro": {"muro": Color(0.26, 0.34, 0.32), "pav": Color(0.22, 0.34, 0.30), "var": 2, "motivo": 2, "emblema": 3, "fregio": Color(0.45, 1.0, 0.78), "nebbia": Color(0.3, 0.55, 0.5)},
		"est": {"muro": Color(0.50, 0.12, 0.08), "pav": Color(0.42, 0.13, 0.08), "var": 3, "motivo": 3, "emblema": 4, "fregio": Color(1.0, 0.75, 0.3), "nebbia": Color(0.7, 0.4, 0.15)},
		"tesoro": {"muro": Color(0.30, 0.25, 0.18), "pav": Color(0.34, 0.26, 0.12), "var": 6, "motivo": 2, "emblema": 4, "fregio": Color(1.0, 0.8, 0.3), "nebbia": Color(0.7, 0.55, 0.2)},
		"boss": {"muro": Color(0.30, 0.25, 0.44), "pav": Color(0.26, 0.21, 0.38), "var": 0, "motivo": 0, "emblema": 0},
	},
	"forgia": {
		"": {"emblema": 1},
		"ovest": {"muro": Color(0.34, 0.24, 0.20), "pav": Color(0.26, 0.19, 0.16), "var": 5, "motivo": 5, "emblema": 4, "fregio": Color(1.0, 0.8, 0.25), "nebbia": Color(0.9, 0.3, 0.05)},
		"est": {"muro": Color(0.30, 0.38, 0.46), "pav": Color(0.27, 0.34, 0.41), "var": 4, "motivo": 4, "emblema": 1, "fregio": Color(0.3, 0.8, 1.0), "nebbia": Color(0.45, 0.6, 0.7)},
		"ponte": {"muro": Color(0.15, 0.12, 0.17), "pav": Color(0.17, 0.13, 0.19), "var": 7, "motivo": 6, "emblema": 3, "fregio": Color(1.0, 0.4, 0.15), "nebbia": Color(0.8, 0.25, 0.1)},
		"tesoro": {"muro": Color(0.15, 0.12, 0.17), "pav": Color(0.17, 0.13, 0.19), "var": 7, "motivo": 6, "emblema": 3, "fregio": Color(1.0, 0.4, 0.15), "nebbia": Color(0.8, 0.25, 0.1)},
		"boss": {"muro": Color(0.40, 0.22, 0.16), "pav": Color(0.30, 0.2, 0.17), "var": 0, "motivo": 0, "emblema": 4},
	},
	# il giardino: `muro` è la pietra dello zoccolo (e dei muri di sola pietra), la siepe la mette lo shader
	"giardino": {
		"": {"muro": Color(0.40, 0.38, 0.54), "pav": Color(0.32, 0.29, 0.46), "var": 0, "motivo": 7, "emblema": 2, "fregio": Color(0.7, 0.85, 1.0)},
		"ovest": {"muro": Color(0.30, 0.24, 0.22), "pav": Color(0.13, 0.10, 0.12), "var": 8, "motivo": 8, "emblema": 0, "fregio": Color(0.25, 1.0, 0.85), "nebbia": Color(0.15, 0.6, 0.55)},
		"centro": {"muro": Color(0.44, 0.38, 0.56), "pav": Color(0.36, 0.31, 0.48), "var": 9, "motivo": 9, "emblema": 0, "fregio": Color(0.75, 0.5, 1.0), "nebbia": Color(0.45, 0.3, 0.7)},
		"est": {"muro": Color(0.30, 0.34, 0.35), "pav": Color(0.17, 0.15, 0.13), "var": 10, "motivo": 10, "emblema": 2, "fregio": Color(0.6, 1.0, 0.4), "nebbia": Color(0.3, 0.65, 0.3)},
		"tesoro": {"muro": Color(0.22, 0.26, 0.34), "pav": Color(0.24, 0.38, 0.48), "var": 11, "motivo": 11, "emblema": 0, "fregio": Color(0.5, 0.9, 1.0), "nebbia": Color(0.3, 0.6, 0.8)},
		"boss": {"muro": Color(0.56, 0.56, 0.74), "pav": Color(0.40, 0.40, 0.58), "var": 12, "motivo": 11, "emblema": 2, "fregio": Color(0.8, 0.65, 1.0)},
	},
}
const TIPI_PAV := {"corridoio": 0.0, "cancello": 0.0, "ingresso": 0.2, "sala": 0.2, "bivio": 0.4, "boss": 0.6, "ponte": 0.8, "passerella": 0.8, "tesoro": 1.0}

var origine := Vector2.ZERO
var id_prova := "cripta"
var definizione: Dictionary = {}     # voce di PROVE (nome, tempo, forze richieste…)
var pianta: Dictionary = {}          # voce di PIANTE (stanze, ali, porte, varianti…)
var composta: Dictionary = {}        # la variante in uso: stanze, muri, vuoti, ostacoli, frane, branchi
var variante := 0
var porte: Dictionary = {}           # id → 0 chiusa, 1 aperta, -1 fuori uso
var ritorno := ""                    # id del Braciere del Ritorno acceso
var scrigno := false                 # lo scrigno del tesoro è aperto
var compagni: Array = []             # [[id, x, z, caduto], …] in coordinate locali (dal messaggio `dg`)

var _T: Dictionary = {}
var _sale: Sale                      # chi veste la Prova con forme scolpite (null = nessuno): a ogni pezzo si chiede prima a lui
var _stanze: Array = []              # dizionari delle stanze della variante (anche dietro porte chiuse)
var _vive: Array = []                # rettangoli calpestabili adesso
var _ostacoli: Array = []
var _radici: Dictionary = {}
var _luci: Array = []
var _mat: Dictionary = {}
var _emblemi: Dictionary = {}        # colore e verso → materiale del disco inciso (_emblema)
var _mat_ala: Dictionary = {}        # chiave del tema → { muro, pav } (materiali dell'ala)
var _base: Dictionary = {}           # i materiali delle sale comuni
var _mobili: Dictionary = {}         # id porta → [{nodo, chiuso: Vector3, aperto: Vector3, sparisce: bool}]
var _accesi: Dictionary = {}         # "rit:id" / "tes" → nodi da mostrare quando lo stato cambia
var _fiamme: Array = []
var _aloni: Array = []
var _aloni_su: Array = []
var _fasci: Array = []
var _nebbie: Array = []
var _lanterne: Array = []
var _fili: Array = []
var _cespi: Array = []               # fiori, edera, rovi (giardino): [trasformazione, colore (alfa = quanto fa luce), stanza]
var _rng := RandomNumberGenerator.new()
var _verso_boss: Dictionary = {}
var _pronta := false
var _chiave := "resto"              # stanza a cui appartengono lanterne e fili che si stanno aggiungendo
var _telai: Array = []               # i muri pieni (telaio: centro, direzione, normale, lunghezza, stanza): li usano gli arredi
var _pulviscolo: GPUParticles3D      # granelli nell'aria (faville nella Forgia): segue la visuale
var _pulviscolo_y := 2.8


static func crea(ox: float, oz: float, id := "cripta", stato := {}) -> Cripta:
	var c := solo_pianta(ox, oz, id, stato)
	c._costruisci()
	c.aggiorna_stato(stato.get("porte", {}), String(stato.get("rit", "")), int(stato.get("tes", 0)) == 1, true)
	return c


## I dati della Prova senza le stanze costruite: bastano a disegnarne la pianta (la usa il banco dell'interfaccia).
static func solo_pianta(ox: float, oz: float, id := "cripta", stato := {}) -> Cripta:
	var c := Cripta.new()
	c.origine = Vector2(ox, oz)
	c.id_prova = id if Dati.gioco.get("PIANTE", {}).has(id) else "cripta"
	c.definizione = Dati.gioco.get("PROVE", {}).get(c.id_prova, Dati.gioco.DUNGEON)
	c.pianta = Dati.gioco.PIANTE[c.id_prova]
	c.variante = clampi(int(stato.get("v", 0)), 0, (c.pianta.composte as Array).size() - 1)
	c.composta = c.pianta.composte[c.variante]
	c._T = TEMI.get(c.id_prova, TEMI.cripta)
	c.position = Vector3(ox, 0, oz)
	for k in c.composta.porte:
		c.porte[k] = int(c.composta.porte[k])
	var per_id := {}
	for s in c.pianta.stanze:
		per_id[String(s.id)] = s
	for sid in c.composta.stanze:
		c._stanze.append(per_id[String(sid)])
	return c


## La Prova è all'aperto (il giardino): si vede il cielo e resta accesa la luce della luna.
static func all_aperto(id: String) -> bool:
	return bool((TEMI.get(id, {}) as Dictionary).get("aperto", false))


## Colore ed energia della luna nelle Prove all'aperto.
static func luna(id: String) -> Array:
	var t: Dictionary = TEMI.get(id, TEMI.cripta)
	return [t.get("luna", Color(0.75, 0.82, 1.0)), float(t.get("luna_e", 0.7))]


## Ambiente di una Prova: buio, foschia nel colore del tema, bagliore.
## Le luci delle Prove erano tarate col motore Compatibilità, che ne dà al più 8 a ogni mesh (e le stanze sono mesh
## fuse, grandi): con Forward+ ogni punto prende TUTTE le lanterne a portata e le sale venivano abbagliate.
const LUCE_PIENA := 0.42


static func ambiente(id: String) -> Environment:
	if SaleEsattori.ARENE.has(id):
		return SaleEsattori.aria(id)               # le arene degli Esattori (incursione.gd)
	if Antico.qui(id):
		return Antico.ambiente()
	var t: Dictionary = TEMI.get(id, TEMI.cripta)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = t.sfondo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = t.ambiente
	e.ambient_light_energy = float(t.amb_forza)
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_hdr_threshold = 1.2
	e.fog_enabled = true
	e.fog_light_color = t.foschia
	e.fog_density = float(t.densita)
	e.fog_sky_affect = 1.0
	# la nebbia vera (solo qualità Media e Alta): un velo appena accennato che fa l'alone alle luci, e i banchi bassi
	# stanza per stanza (`_aria`); al chiuso il chiarore suo è quasi nullo, sennò le sale tornano piatte
	if Impostazioni.qualita >= 1 and not bool(t.get("aperto", false)):
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = 0.006
		e.volumetric_fog_albedo = (t.nebbia as Color).lerp(Color(0.75, 0.75, 0.8), 0.6)
		e.volumetric_fog_emission = t.nebbia
		e.volumetric_fog_emission_energy = 0.05
		e.volumetric_fog_ambient_inject = 0.4
		e.volumetric_fog_length = 72.0
	return e


# ------------------------------------------------------------------ dove si cammina
func _locale(x: float, z: float) -> Vector2:
	return Vector2(x - origine.x, z - origine.y)


## Il punto (coordinate del mondo) è calpestabile? Come dungeonWalkable del server: stanze aperte e ostacoli.
func calpestabile(x: float, z: float, margine := 0.5) -> bool:
	var p := _locale(x, z)
	var dentro := false
	for r in _vive:
		if p.x >= float(r[0]) + margine and p.x <= float(r[2]) - margine and p.y >= float(r[1]) + margine and p.y <= float(r[3]) - margine:
			dentro = true
			break
	if not dentro or _fuori_dal_tondo(p, margine):
		return false
	for o in _ostacoli:
		var lim := float(o[2]) + margine * 0.5
		if Vector2(p.x - float(o[0]), p.y - float(o[1])).length_squared() < lim * lim:
			return false
	return true


## Un pavimento rotondo (l'Isola dei Nomi) finisce prima del suo rettangolo.
func _fuori_dal_tondo(p: Vector2, margine: float) -> bool:
	var t := float(pianta.get("tondo", 0))
	return t > 0.0 and p.length() > t - margine


## La visuale può stare qui? Stanze (anche dietro una porta chiusa) e vuoti: i muri no.
func visuale_libera(x: float, z: float) -> bool:
	if SaleEsattori.ARENE.has(id_prova):
		return true                                # attorno alle arene c'è solo il buio
	var p := _locale(x, z)
	for s in _stanze:
		var r: Array = s.r
		if p.x >= float(r[0]) + 0.8 and p.x <= float(r[2]) - 0.8 and p.y >= float(r[1]) + 0.8 and p.y <= float(r[3]) - 0.8:
			return true
	for r in composta.vuoti:
		if p.x >= float(r[0]) and p.x <= float(r[2]) and p.y >= float(r[1]) and p.y <= float(r[3]):
			return true
	return false


## Il punto calpestabile più vicino a (x, z): serve a liberare chi è finito dentro un muro o un ostacolo.
func piu_vicino(x: float, z: float, margine := 0.6) -> Vector2:
	var p := _locale(x, z)
	var meglio := p
	var md := INF
	for r in _vive:
		var q := Vector2(clampf(p.x, float(r[0]) + margine, float(r[2]) - margine), clampf(p.y, float(r[1]) + margine, float(r[3]) - margine))
		var d := q.distance_squared_to(p)
		if d < md:
			md = d
			meglio = q
	if _fuori_dal_tondo(meglio, margine):
		meglio = meglio.normalized() * (float(pianta.tondo) - margine - 0.05)
	for o in _ostacoli:
		var c := Vector2(float(o[0]), float(o[1]))
		var lim := float(o[2]) + margine * 0.5 + 0.05
		var dd := meglio.distance_to(c)
		if dd < lim:
			meglio = c + ((meglio - c) / dd if dd > 0.01 else Vector2(1, 0)) * lim
	return meglio + origine


## Un passo da «da» verso «a» (coordinate del mondo): si scivola lungo i muri e attorno agli ostacoli.
func passo(da: Vector2, a: Vector2) -> Vector2:
	if not calpestabile(da.x, da.y):
		return piu_vicino(da.x, da.y)        # finito dentro un muro (scatto, spinta, ritardo di rete): si esce
	if calpestabile(a.x, a.y):
		return a
	# attorno a un ostacolo tondo: il punto si sposta sul suo bordo
	var p := _locale(a.x, a.y)
	for o in _ostacoli:
		var c := Vector2(float(o[0]), float(o[1]))
		var lim := float(o[2]) + 0.26
		if p.distance_to(c) < lim:
			var q := c + (p - c).normalized() * (lim + 0.01) + origine
			if calpestabile(q.x, q.y):
				return q
	if calpestabile(a.x, da.y):
		return Vector2(a.x, da.y)
	if calpestabile(da.x, a.y):
		return Vector2(da.x, a.y)
	return da


## Stato mandato dal server: porte aperte, braciere acceso, scrigno. Le porte che cambiano si animano.
func aggiorna_stato(nuove: Dictionary, rit: String, tes: bool, subito := false) -> void:
	var cambiato := not _pronta
	for k in nuove:
		var v := int(nuove[k])
		if int(porte.get(k, 0)) != v:
			porte[k] = v
			cambiato = true
			for m in _mobili.get(k, []):
				var nodo: Node3D = m.nodo
				if not is_instance_valid(nodo):
					continue
				var meta: Vector3 = m.aperto if v == 1 else m.chiuso
				if subito or not is_inside_tree():
					nodo.position = meta
					nodo.visible = not (v == 1 and m.sparisce)
				else:
					nodo.visible = true
					var tw := create_tween()
					tw.tween_property(nodo, "position", meta, 2.2).set_trans(Tween.TRANS_SINE)
					if v == 1 and m.sparisce:
						tw.tween_callback(nodo.hide)
					Suoni.qui("porta", nodo.global_position, 0.0, 1.0, 2)
	if rit != ritorno:
		ritorno = rit
		for n in _accesi.get("rit:" + rit, []):
			(n as Node3D).visible = true
	if tes != scrigno:
		scrigno = tes
		for n in _accesi.get("tes", []):
			(n as Node3D).visible = tes
		for m in _mobili.get("__scrigno", []):
			var coperchio: Node3D = m.nodo
			if subito or not is_inside_tree():
				coperchio.rotation = m.aperto if tes else m.chiuso
			else:                                            # si alza piano: è pesante
				create_tween().tween_property(coperchio, "rotation", m.aperto if tes else m.chiuso, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if cambiato:
		_vive.clear()
		for s in _stanze:
			if not s.has("porta") or int(porte.get(String(s.porta), 0)) == 1:
				_vive.append(s.r)
	_pronta = true


## Il preavviso di una trappola a tempo: `fra` secondi e colpisce (le forme scolpite si muovono, il resto lo fa `gioco.gd`).
func scatta(id: String, fra: float) -> void:
	_sale.scatta(self, id, fra)


# ------------------------------------------------------------------ costruzione
func _costruisci() -> void:
	_rng.seed = hash(id_prova) + variante * 977
	_ostacoli = composta.ostacoli
	_materiali()
	if SaleEsattori.ARENE.has(id_prova):
		_sale = SaleEsattori.new()
		(_sale as SaleEsattori).costruisci(self)
		return
	if Antico.qui(id_prova):
		_verso_il_boss()
		_sale = SaleAntiche.new()               # lo stile antico: stessa pianta, un altro vestito
		(_sale as SaleAntiche).costruisci(self)
		return
	_sale = Sale.per(id_prova)
	if _sale == null:
		_sale = Sale.new()
	_verso_il_boss()
	for s in _stanze:
		_chiave = String(s.id)
		_usa_tema(s)
		_pavimento(s)
		_arredo_stanza(s)
		_segna()
	for w in composta.walls:
		_muro(w)
		_segna()
	for i in range(_stanze.size()):
		for j in range(i + 1, _stanze.size()):
			var ov := _sovrapposizione(_stanze[i].r, _stanze[j].r)
			if not ov.is_empty():
				_varco(_stanze[i], _stanze[j], ov)
	_usa_tema({})
	_chiave = "vuoti"
	for r in composta.vuoti:
		_vuoto(r)
	_segna()
	for o in _ostacoli:
		var so := _stanza_a(Vector2(float(o[0]), float(o[1])))
		_chiave = String(so.get("id", "resto"))
		_usa_tema(so)
		_ostacolo(o)
		_segna()
	_usa_tema({})
	_chiave = "resto"
	for f in composta.frane:
		_frana(f)
	for t in composta.pericoli:
		_pericolo(t)
	_porte_e_leve()
	_tesoro_e_ritorni()
	if all_aperto(id_prova):
		if not _sale.fuori(self):
			_fuori_giardino()
	else:
		ArrediProva.arreda(self)
		_aria()
	# fusione per stanza e per materiale, poi i mucchi dei pezzi scolpiti e le luci finte in MultiMesh
	for k in _radici:
		Edifici.fondi(_radici[k], VISTA)
	_sale.chiudi(self)
	_multimesh()


## I corridoi che portano alla sala del boss: i loro varchi hanno il colore del boss.
func _verso_il_boss() -> void:
	for s in _stanze:
		if String(s.tipo) != "boss":
			continue
		for q in _stanze:
			if q != s and String(q.tipo) == "corridoio" and not _sovrapposizione(s.r, q.r).is_empty():
				_verso_boss[String(q.id)] = true


func _materiali() -> void:
	var o3 := Vector3(origine.x, 0, origine.y)
	var muro := ShaderMaterial.new()
	muro.shader = preload("res://shader/prova_muro.gdshader")
	muro.set_shader_parameter("colore", _T.muro)
	muro.set_shader_parameter("fregio", _T.fregio)
	muro.set_shader_parameter("brace", _T.lume)
	muro.set_shader_parameter("origine", o3)
	muro.set_shader_parameter("altezza", float(_T.alt))
	muro.set_shader_parameter("stile", int(_T.stile))
	_mat.muro = muro
	var pav := ShaderMaterial.new()
	pav.shader = preload("res://shader/prova_pavimento.gdshader")
	pav.set_shader_parameter("colore", _T.pav)
	pav.set_shader_parameter("brace", _T.lume)
	pav.set_shader_parameter("stile", int(_T.stile))
	_mat.pav = pav
	_base = {"muro": muro, "pav": pav}
	var fluido := ShaderMaterial.new()
	fluido.shader = preload("res://shader/prova_fluido.gdshader")
	fluido.set_shader_parameter("colore", _T.vuoto)
	fluido.set_shader_parameter("tipo", int(_T.fluido))
	fluido.set_shader_parameter("origine", o3)
	_mat.fluido = fluido
	var cascata := fluido.duplicate() as ShaderMaterial
	cascata.set_shader_parameter("tipo", 0)
	cascata.set_shader_parameter("colore", Color(1.0, 0.36, 0.06))
	cascata.set_shader_parameter("scorre", Vector2(0.0, 0.3))
	cascata.set_shader_parameter("scala", Vector2(0.55, 0.2))
	_mat.cascata = cascata
	var roccia := ShaderMaterial.new()
	roccia.shader = preload("res://shader/roccia.gdshader")
	roccia.set_shader_parameter("muschio_forza", 0.0)
	roccia.set_shader_parameter("tinta", (_T.muro as Color).darkened(0.25))
	roccia.set_shader_parameter("origine", o3)
	_mat.roccia = roccia
	_mat.ferro = Edifici.mat(_T.ferro, 0.55, 0.6)
	_mat.bronzo = Edifici.mat(Color(0.36, 0.25, 0.12), 0.5, 0.7)
	_mat.oro = Edifici.mat(Color(0.95, 0.72, 0.25), 0.4, 0.8, 0.5)
	_mat.buio = Edifici.mat(Color(0.02, 0.02, 0.025), 1.0)
	_mat.legno = Edifici.legno(Color(0.16, 0.10, 0.07))
	_mat.cuoio = Edifici.mat(Color(0.30, 0.17, 0.10), 0.85)
	_mat.osso = Edifici.mat(Color(0.62, 0.58, 0.48), 0.9)
	_mat.radice = Edifici.legno(Color(0.13, 0.10, 0.07))
	var statua := ShaderMaterial.new()
	statua.shader = preload("res://shader/statua.gdshader")
	statua.set_shader_parameter("colore", Color(0.46, 0.33, 0.27))
	statua.set_shader_parameter("materia", 0)
	_mat.statua = statua
	_mat.pietra = muro
	if int(_T.stile) == 2:
		var sasso := statua.duplicate() as ShaderMaterial
		sasso.set_shader_parameter("materia", 3)
		sasso.set_shader_parameter("colore", Color(0.34, 0.36, 0.44))
		_mat.statua = sasso
		_mat.gambo = Edifici.mat(Color(0.62, 0.6, 0.66), 0.8)


## Quale tema di ALI_TEMI tocca a una stanza: boss, tesoro, la sua ala, oppure "" (sale comuni).
func _chiave_tema(s: Dictionary) -> String:
	if s.is_empty():
		return ""
	if String(s.get("tipo", "")) == "boss" or _verso_boss.has(String(s.get("id", ""))):
		return "boss"
	if String(s.get("ala", "")) == "tesoro" or String(s.get("tipo", "")) == "tesoro":
		return "tesoro"
	return String(s.get("ala", ""))


func _tema_ala(s: Dictionary) -> Dictionary:
	var t: Dictionary = ALI_TEMI.get(id_prova, {})
	return t.get(_chiave_tema(s), t.get("", {}))


## Da qui in poi muri e pavimenti prendono i materiali dell'ala di questa stanza (dizionario vuoto = sale comuni).
func _usa_tema(s: Dictionary) -> void:
	var k := _chiave_tema(s)
	if not _mat_ala.has(k):
		var t := _tema_ala(s)
		var muro := (_base.muro as ShaderMaterial).duplicate() as ShaderMaterial
		var pav := (_base.pav as ShaderMaterial).duplicate() as ShaderMaterial
		if t.has("muro"):
			muro.set_shader_parameter("colore", t.muro)
			pav.set_shader_parameter("colore", t.pav)
		if t.has("fregio"):
			muro.set_shader_parameter("fregio", t.fregio)
			muro.set_shader_parameter("fregio_luce", 0.24)
		muro.set_shader_parameter("variante", int(t.get("var", 0)))
		pav.set_shader_parameter("motivo", int(t.get("motivo", 0)))
		pav.set_shader_parameter("emblema", int(t.get("emblema", 0)))
		var pietra := muro
		if int(_T.stile) == 2:
			# nel giardino il muro è siepe sopra lo zoccolo: pilastri e architravi vogliono la pietra fino in cima
			pav.set_shader_parameter("brace", t.get("fregio", _T.lume))
			pietra = muro.duplicate() as ShaderMaterial
			pietra.set_shader_parameter("siepe", 0.0)
			if int(t.get("var", 0)) in [8, 11]:
				pietra.set_shader_parameter("variante", 0)
				pietra.set_shader_parameter("colore", (ALI_TEMI.giardino[""] as Dictionary).muro)
		_mat_ala[k] = {"muro": muro, "pav": pav, "pietra": pietra}
	_mat.muro = _mat_ala[k].muro
	_mat.pav = _mat_ala[k].pav
	_mat.pietra = _mat_ala[k].pietra


func _luce_mat(tipo: int, verso: bool, forza := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/prova_luce.gdshader")
	m.set_shader_parameter("tipo", tipo)
	m.set_shader_parameter("verso_visuale", verso)
	m.set_shader_parameter("forza", forza)
	return m


func _emissivo(c: Color, forza := 3.0) -> StandardMaterial3D:
	return Edifici.mat(c, 0.5, 0.0, forza)


## Il disco inciso delle ali e dei cancelli (sopra le porte, sui sigilli), su un cilindro coricato lungo z (`lungo_x`: la porta è
## larga in x) o lungo x.
func _emblema(c: Color, lungo_x: bool) -> ShaderMaterial:
	var k := "%s:%s" % [c.to_html(false), lungo_x]
	if not _emblemi.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/prova_emblema.gdshader")
		m.set_shader_parameter("colore", c)
		m.set_shader_parameter("su", Vector2(0, -1) if lungo_x else Vector2(1, 0))
		_emblemi[k] = m
	return _emblemi[k]


## Lanterne e fili aggiunti dall'ultima chiamata prendono la stanza corrente: così ogni stanza ha il suo MultiMesh
## (si scarta fuori vista, a differenza di uno solo per tutta la Prova).
func _segna() -> void:
	for elenco in [_lanterne, _fili, _cespi]:
		var i: int = (elenco as Array).size() - 1
		while i >= 0 and (elenco[i] as Array).size() < 3:
			(elenco[i] as Array).append(_chiave)
			i -= 1


func _radice(nome: String) -> Node3D:
	if not _radici.has(nome):
		var n := Node3D.new()
		n.name = "Stanza_" + nome
		add_child(n)
		_radici[nome] = n
	return _radici[nome]


func _sovrapposizione(a: Array, b: Array) -> Array:
	var x1 := maxf(float(a[0]), float(b[0]))
	var z1 := maxf(float(a[1]), float(b[1]))
	var x2 := minf(float(a[2]), float(b[2]))
	var z2 := minf(float(a[3]), float(b[3]))
	if x2 - x1 <= 0.01 or z2 - z1 <= 0.01:
		return []
	return [x1, z1, x2, z2]


func _stanza_a(p: Vector2) -> Dictionary:
	for s in _stanze:
		var r: Array = s.r
		if p.x >= float(r[0]) and p.x <= float(r[2]) and p.y >= float(r[1]) and p.y <= float(r[3]):
			return s
	return {}


func _in_vuoto(p: Vector2) -> bool:
	for r in composta.vuoti:
		if p.x >= float(r[0]) and p.x <= float(r[2]) and p.y >= float(r[1]) and p.y <= float(r[3]):
			return true
	return false


## Colore del segno di una stanza: quello della sua ala, del boss, o il lume del tema.
func _colore_stanza(s: Dictionary) -> Color:
	if String(s.get("tipo", "")) == "boss" or _verso_boss.has(String(s.get("id", ""))):
		return _T.boss
	var ala := String(s.get("ala", ""))
	if ala == "tesoro" or String(s.get("tipo", "")) == "tesoro":
		return Color(1.0, 0.8, 0.3)
	if ala != "" and pianta.ali.has(ala):
		return Color.html(String(pianta.ali[ala].colore))
	return _T.lume


func _box(root: Node3D, dim: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := Edifici.scatola(dim, pos, m, root)
	if rot != Vector3.ZERO:
		mi.rotation = rot
	return mi


func _cil(root: Node3D, r_alto: float, r_basso: float, h: float, pos: Vector3, m: Material, lati := 10, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := Edifici.cilindro(r_alto, r_basso, h, pos, m, root, lati)
	(mi.mesh as CylinderMesh).rings = 0          # pochi triangoli: una fascia sola
	if rot != Vector3.ZERO:
		mi.rotation = rot
	return mi


func _luce(pos: Vector3, colore: Color, energia: float, raggio: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = energia * LUCE_PIENA
	l.omni_range = raggio
	l.omni_attenuation = 0.9
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 0.35
	l.position = pos
	add_child(l)
	_luci.append(l)
	return l


## Fiamma (quadrato rivolto alla visuale) con il suo alone a terra.
func _fiamma(pos: Vector3, colore: Color, alta := 0.9, alone := 2.6) -> void:
	_fiamme.append([Transform3D(Basis().scaled(Vector3(alta * 0.75, alta, alta * 0.75)), pos + Vector3(0, alta * 0.5, 0)), colore])
	_aloni_su.append([Transform3D(Basis().scaled(Vector3(alta * 2.6, alta * 2.6, alta * 2.6)), pos + Vector3(0, alta * 0.45, 0)), Color(colore.r, colore.g, colore.b, 0.28)])
	if alone > 0.0:
		_alone(Vector3(pos.x, 0.03, pos.z), colore, alone, 0.3)


func _alone(pos: Vector3, colore: Color, raggio: float, forza := 0.35) -> void:
	var b := Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(raggio * 2.0, raggio * 2.0, raggio * 2.0))
	_aloni.append([Transform3D(b, pos), Color(colore.r, colore.g, colore.b, forza)])


# ------------------------------------------------------------------ l'aria
static var _rumore3d: NoiseTexture3D


static func rumore3d() -> NoiseTexture3D:
	if _rumore3d == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.045
		fn.fractal_octaves = 3
		_rumore3d = NoiseTexture3D.new()
		_rumore3d.width = 48
		_rumore3d.height = 48
		_rumore3d.depth = 48
		_rumore3d.seamless = true
		_rumore3d.noise = fn
	return _rumore3d


func _volume_nebbia(centro: Vector3, misura: Vector3, colore: Color, densita: float, spessore: float, luce := Color.BLACK, sale := 0.0, base := 0.0, grana := 0.035, contrasto := 0.35) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/prova_nebbia.gdshader")
	m.set_shader_parameter("rumore", rumore3d())
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("luce", luce)
	m.set_shader_parameter("densita", densita)
	m.set_shader_parameter("spessore", spessore)
	m.set_shader_parameter("sale", sale)
	m.set_shader_parameter("base", base)
	if sale > 0.0:
		# vapori di lava e d'abisso: masse grandi e morbide (banchi piccoli e luminosi, da lontano, si vedevano a blocchi)
		m.set_shader_parameter("grana", grana)
		m.set_shader_parameter("contrasto", contrasto)
	var v := FogVolume.new()
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	v.size = misura
	v.material = m
	v.position = centro
	add_child(v)


## L'aria delle Prove al chiuso (qualità Media e Alta): banchi di nebbia bassa in ogni stanza, nel colore della sua
## ala; sopra l'abisso una foschia fredda che sale, sopra la lava un'aria rovente che fa luce.
func _aria() -> void:
	if Impostazioni.qualita < 1:
		return
	for s in _stanze:
		var r: Array = s.r
		var lx := float(r[2]) - float(r[0])
		var lz := float(r[3]) - float(r[1])
		var c := Vector3((float(r[0]) + float(r[2])) * 0.5, 1.6, (float(r[1]) + float(r[3])) * 0.5)
		var nb: Color = _tema_ala(s).get("nebbia", _T.nebbia)
		var tipo := String(s.tipo)
		var fitta := 1.0
		if tipo in ["corridoio", "cancello"]:
			fitta = 0.7
		elif tipo == "boss":
			fitta = 1.25
		elif tipo in ["ponte", "passerella"]:
			fitta = 0.5
		if int(_T.stile) == 1:
			# la fucina: meno nebbia a terra, calda, con un po' di luce sua
			_volume_nebbia(c, Vector3(lx + 1.0, 3.2, lz + 1.0), nb.lerp(Color(0.5, 0.3, 0.25), 0.4), 0.3 * fitta, 1.2, nb * 0.3)
		else:
			_volume_nebbia(c, Vector3(lx + 1.0, 3.2, lz + 1.0), nb.lerp(Color(0.6, 0.62, 0.75), 0.35), 0.7 * fitta, 1.6, nb * 0.32)
	for r in composta.vuoti:
		var lx2 := float(r[2]) - float(r[0])
		var lz2 := float(r[3]) - float(r[1])
		var fondo: float = _T.fondo
		var cv := Vector3((float(r[0]) + float(r[2])) * 0.5, 0.0, (float(r[1]) + float(r[3])) * 0.5)
		var vc: Color = _T.vuoto
		if int(_T.fluido) == 0:
			# lava: aria rovente che sale dal lago e lo fa vedere da lontano
			_volume_nebbia(cv + Vector3(0, fondo + 3.5, 0), Vector3(lx2, 7.0, lz2), vc.lerp(Color(0.4, 0.2, 0.15), 0.5), 0.3, 2.4, vc * 0.36, 0.8, fondo)
		else:
			# abisso: una foschia fredda che trabocca dal bordo
			_volume_nebbia(cv + Vector3(0, -4.0, 0), Vector3(lx2, 9.0, lz2), vc.lerp(Color(0.5, 0.55, 0.8), 0.4), 0.3, 6.8, vc * 0.6, 0.6, -8.0, 0.05, 0.85)


# ------------------------------------------------------------------ pavimenti
## Rettangolo del pavimento: quello della stanza, accorciato dove un'estremità sta dentro una sala più importante
## (così due pavimenti con disegni diversi non si sovrappongono).
func _rett_pavimento(s: Dictionary) -> Array:
	var r: Array = [float(s.r[0]), float(s.r[1]), float(s.r[2]), float(s.r[3])]
	var mio := float(TIPI_PAV.get(String(s.tipo), 0.2))
	var io := _stanze.find(s)
	for k in range(_stanze.size()):
		var q: Dictionary = _stanze[k]
		if q == s:
			continue
		var suo := float(TIPI_PAV.get(String(q.tipo), 0.2))
		var conta := (suo > 0.1 and mio < 0.1) or (is_equal_approx(minf(suo, 0.1), minf(mio, 0.1)) and k < io)
		if String(s.tipo) in ["ponte", "passerella"]:
			conta = String(q.tipo) not in ["ponte", "passerella"]
		elif String(q.tipo) in ["ponte", "passerella"]:
			conta = false
		if not conta:
			continue
		var ov := _sovrapposizione(r, q.r)
		if ov.is_empty():
			continue
		if float(ov[0]) <= r[0] + 0.01 and float(ov[2]) >= r[2] - 0.01:      # tutta la larghezza: si accorcia in z
			if float(ov[1]) <= r[1] + 0.01:
				r[1] = float(ov[3])
			elif float(ov[3]) >= r[3] - 0.01:
				r[3] = float(ov[1])
		elif float(ov[1]) <= r[1] + 0.01 and float(ov[3]) >= r[3] - 0.01:    # tutta la profondità: si accorcia in x
			if float(ov[0]) <= r[0] + 0.01:
				r[0] = float(ov[2])
			elif float(ov[2]) >= r[2] - 0.01:
				r[2] = float(ov[0])
	return r


func _mesh_pavimento(r: Array, tipo: float, segno: Color, y: float) -> ArrayMesh:
	# a riquadri di 8 m al più: con triangoli enormi visti di taglio l'interpolazione delle coordinate perde precisione
	var hx := (float(r[2]) - float(r[0])) * 0.5
	var hz := (float(r[3]) - float(r[1])) * 0.5
	var cx := (float(r[0]) + float(r[2])) * 0.5
	var cz := (float(r[1]) + float(r[3])) * 0.5
	var nx := maxi(1, int(ceil(hx * 2.0 / 8.0)))
	var nz := maxi(1, int(ceil(hz * 2.0 / 8.0)))
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var u2 := PackedVector2Array()
	var cc := PackedColorArray()
	var ii := PackedInt32Array()
	var c := Color(tipo, segno.r, segno.g, segno.b)
	for j in range(nz + 1):
		for i in range(nx + 1):
			var lx := -hx + 2.0 * hx * i / nx
			var lz := -hz + 2.0 * hz * j / nz
			vv.append(Vector3(cx + lx, y, cz + lz))
			nn.append(Vector3.UP)
			uu.append(Vector2(lx, lz))
			u2.append(Vector2(hx, hz))
			cc.append(c)
	for j in range(nz):
		for i in range(nx):
			var a := j * (nx + 1) + i
			ii.append_array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vv
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uu
	arr[Mesh.ARRAY_TEX_UV2] = u2
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_INDEX] = ii
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _pavimento(s: Dictionary) -> void:
	if s.has("porta") and String(s.tipo) == "ponte":
		return                                   # il ponte mobile porta il suo impalcato (vedi _porte_e_leve)
	var tipo := float(TIPI_PAV.get(String(s.tipo), 0.2))
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_pavimento(_rett_pavimento(s), tipo, _colore_stanza(s), -0.008 if tipo < 0.1 else 0.0)
	mi.material_override = _mat.pav
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = VISTA
	add_child(mi)


# ------------------------------------------------------------------ muri
func _muro(w: Array) -> void:
	var a := Vector2(float(w[0]), float(w[1]))
	var b := Vector2(float(w[2]), float(w[3]))
	var tipo := int(w[4]) if w.size() > 4 else 0
	var oriz := absf(a.y - b.y) < 0.01
	var t := {"c": (a + b) * 0.5, "d": Vector2(1, 0) if oriz else Vector2(0, 1), "n": Vector2(0, 1) if oriz else Vector2(1, 0), "oriz": oriz, "lung": a.distance_to(b)}
	if tipo == 2:
		if not _in_vuoto(t.c + t.n * 0.6):
			t.n = -t.n
		_muro_roccia(t)
		return
	var st := _stanza_a(t.c + t.n * 0.6)
	if st.is_empty():
		t.n = -t.n
		st = _stanza_a(t.c + t.n * 0.6)
	t["stanza"] = st
	_usa_tema(st)
	t["root"] = _radice(String(st.get("id", "resto")))
	_chiave = String(st.get("id", "resto"))
	if tipo == 1:
		if st.has("porta") and String(st.tipo) == "ponte":
			return                                # il ponte mobile porta le sue sponde
		_parapetto(t)
	else:
		_muro_pieno(t)


## Punto nello spazio a partire dal telaio di un muro: lungo il muro, verso l'interno della stanza, altezza.
func _pm(t: Dictionary, lungo: float, dentro: float, y: float) -> Vector3:
	var q: Vector2 = t.c + t.d * lungo + t.n * dentro
	return Vector3(q.x, y, q.y)


func _dm(t: Dictionary, lungo: float, alto: float, spesso: float) -> Vector3:
	return Vector3(lungo, alto, spesso) if t.oriz else Vector3(spesso, alto, lungo)


func _yaw_muro(t: Dictionary) -> float:
	return atan2(t.n.x, t.n.y)       # un oggetto con il davanti verso +z guarda dentro la stanza


func _muro_pieno(t: Dictionary) -> void:
	var H: float = _T.alt
	var root: Node3D = t.root
	var L: float = t.lung
	if int(_T.stile) == 2:
		_muro_giardino(t)
		return
	_telai.append(t)
	if _sale.muro(self, t):
		return
	_box(root, _dm(t, L + 0.9, H, 0.9), _pm(t, 0, -0.3, H * 0.5), _mat.muro)
	_box(root, _dm(t, L + 0.9, 0.55, 1.1), _pm(t, 0, -0.3, 0.275), _mat.muro)
	_box(root, _dm(t, L + 0.9, 0.3, 1.24), _pm(t, 0, -0.25, 4.55), _mat.muro)
	if L < 4.0:
		return
	var q := maxi(1, int(round(L / 7.0)))
	var passo_c := (L - 0.8) / q
	for k in range(q + 1):
		var al := -L * 0.5 + 0.4 + passo_c * k
		if _davanti_porta(t, al) or _sale.pilastrino(self, t, al):
			continue
		_box(root, _dm(t, 0.8, 4.4, 0.3), _pm(t, al, 0.28, 2.2), _mat.muro)
		_box(root, _dm(t, 1.06, 0.3, 0.42), _pm(t, al, 0.28, 4.25), _mat.muro)
	for k in range(q):
		_campata(t, -L * 0.5 + 0.4 + passo_c * (k + 0.5), passo_c, k)


## Il posto del portone (o della bocca della galleria) è già preso: lì niente pilastri, nicchie o colate.
func _davanti_porta(t: Dictionary, al: float) -> bool:
	var st: Dictionary = t.stanza
	if String(st.get("tipo", "")) != "ingresso":
		return false
	var r: Array = st.r
	return _pm(t, al, 0.0, 0.0).distance_to(Vector3((float(r[0]) + float(r[2])) * 0.5, 0.0, float(r[1]))) < 2.6


## Fra due pilastri: torce, nicchie con statue, radici (Cripta); bracieri a gabbia, catene, colate (Forgia).
func _campata(t: Dictionary, al: float, larga: float, k: int) -> void:
	var st: Dictionary = t.stanza
	var root: Node3D = t.root
	var tipo := String(st.get("tipo", ""))
	var ala := String(st.get("ala", ""))
	var col := _colore_stanza(st).lerp(_T.lume, 0.45)
	var caso := _rng.randf()
	if larga < 3.0:
		return
	if _davanti_porta(t, al) or _sale.campata(self, t, al, larga, k):
		return
	if int(_T.stile) == 0:
		if tipo == "corridoio" or tipo == "cancello":
			if k % 2 == 0:
				_torcia(t, al, col)
			elif ala == "ovest":
				_radice_muro(t, al)
			return
		if (ala == "ovest" or tipo == "boss" or tipo == "ingresso") and k % 2 == 1:
			_nicchia(t, al, tipo == "boss")
		elif tipo == "boss":
			_torcia(t, al, _T.boss)
		elif k % 2 == 0:
			_torcia(t, al, col)
		elif caso < 0.5:
			_nicchia(t, al, false)
		elif ala == "ovest" or caso < 0.75:
			_radice_muro(t, al)
		else:
			_stendardo(t, al, _colore_stanza(st))
	else:
		if tipo == "corridoio":
			if k % 2 == 0:
				_torcia(t, al, col)
			else:
				_catene(t, al, 2)
			return
		if k % 3 == 1 or (tipo == "boss" and k % 2 == 0):
			_colata(t, al)
		elif k % 3 == 0:
			_torcia(t, al, col)
			_catene(t, al + larga * 0.3, 2)
		else:
			_tubi(t, al)


func _torcia(t: Dictionary, al: float, colore: Color) -> void:
	if _sale.torcia(self, t, al, colore):
		return
	var root: Node3D = t.root
	_box(root, _dm(t, 0.1, 0.1, 0.34), _pm(t, al, 0.3, 2.35), _mat.ferro)
	_cil(root, 0.2, 0.08, 0.32, _pm(t, al, 0.42, 2.5), _mat.ferro, 6)
	_fiamma(_pm(t, al, 0.42, 2.6), colore, 1.05, 2.6)


func _stendardo(t: Dictionary, al: float, colore: Color) -> void:
	if _sale.stendardo(self, t, al, colore):
		return
	var root: Node3D = t.root
	_box(root, _dm(t, 1.5, 0.09, 0.12), _pm(t, al, 0.24, 4.15), _mat.legno)
	_telo(root, _pm(t, al, 0.22, 2.75), 1.3, 2.8, colore, _yaw_muro(t))


func _telo(root: Node3D, pos: Vector3, larga: float, alta: float, colore: Color, yaw: float, spento := false) -> void:
	var k := "telo%s%s" % [colore.to_html(), spento]
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/prova_stendardo.gdshader")
		m.set_shader_parameter("colore", colore)
		m.set_shader_parameter("spento", 1.0 if spento else 0.0)
		_mat[k] = m
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(larga, alta)
	mi.mesh = q
	mi.material_override = _mat[k]
	mi.position = pos
	mi.rotation.y = yaw
	root.add_child(mi)


## Nicchia ad arco con una statua di terracotta (nella sala del boss: guerrieri di bronzo più grandi).
func _nicchia(t: Dictionary, al: float, grande: bool) -> void:
	if _sale.nicchia(self, t, al, grande):
		return
	var root: Node3D = t.root
	var s := 1.25 if grande else 1.0
	_box(root, _dm(t, 1.9 * s, 3.3 * s, 0.06), _pm(t, al, 0.17, 0.5 + 1.65 * s), _mat.buio)
	for lato in [-1.0, 1.0]:
		_box(root, _dm(t, 0.16, 3.3 * s, 0.26), _pm(t, al + lato * 1.0 * s, 0.26, 0.5 + 1.65 * s), _mat.muro)
	_box(root, _dm(t, 2.3 * s, 0.24, 0.3), _pm(t, al, 0.27, 0.5 + 3.4 * s), _mat.muro)
	_box(root, _dm(t, 2.3 * s, 0.5, 0.62), _pm(t, al, 0.42, 0.3), _mat.muro)
	var lume: Color = _T.boss.lightened(0.25) if grande else _T.lume.lightened(0.12)
	var st := _statua(1.9 * s, grande, lume)
	st.position = _pm(t, al, 0.36, 0.55)
	st.rotation.y = _yaw_muro(t)
	st.scale = Vector3(1, 1, 0.82 if grande else 0.9)
	root.add_child(st)
	_ceri(_pm(t, al, 0.62, 0.55), (_pm(t, al + 1.0, 0.62, 0.55) - _pm(t, al, 0.62, 0.55)).normalized(), 5, 0.42 * s, lume)
	if grande:
		_alone(_pm(t, al, 1.2, 0.03), _T.boss, 2.2, 0.22)


## Un guerriero di terracotta con la spada piantata davanti (nel Giardino di pietra muschiosa); `guardiano`: di bronzo, con l'elmo e le corna.
## `luce`: il colore dei ceri che gli bruciano ai piedi e lo rischiarano dal basso (nero = nessuno). Le forme sono scolpite: statue.glb, alte 1,95 m.
func _statua(alta: float, guardiano := false, luce := Color.BLACK) -> Node3D:
	var n := Node3D.new()
	var ricetta: Dictionary = PIETRE["bronzo" if guardiano else ("muschiosa" if int(_T.stile) == 2 else "terracotta")]
	if luce != Color.BLACK:
		ricetta = ricetta.merged({"fiamma": Vector4(0, 0.12, 0.62, 2.5), "fiamma_colore": luce})
	Statue.crea("guardiano" if guardiano else "guerriero", ricetta, n, Vector3.ZERO, 0.0, alta / 1.95, VISTA)
	return n


## Ceri accesi ai due lati di una statua, tutti nei mucchi (non pesano): `lato` la direzione della fila, `da` quanto distano dal centro i primi due.
func _ceri(piede: Vector3, lato: Vector3, quanti: int, da: float, col: Color, s := 1.0) -> void:
	for i in range(quanti):
		var alto := (0.10 + 0.075 * float((i * 5 + quanti) % 3)) * s
		var p := piede + lato * ((da + 0.17 * s * floorf(i * 0.5)) * (1.0 if i % 2 == 0 else -1.0))
		_fili.append([Transform3D(Basis().scaled(Vector3(0.062 * s, alto, 0.062 * s)), p + Vector3(0, alto * 0.5, 0)), Color(0.86, 0.78, 0.64)])
		_fiamma(p + Vector3(0, alto - 0.01, 0), col, 0.15 * s, 0.0)


## Radici che scendono lungo il muro (catacombe).
func _radice_muro(t: Dictionary, al: float) -> void:
	if _sale.radici(self, t, al):
		return
	var root: Node3D = t.root
	for i in range(3):
		var x := al + _rng.randf_range(-0.8, 0.8)
		var y := float(_T.alt) * 0.75
		var spess := _rng.randf_range(0.07, 0.13)
		while y > 0.6:
			var h := _rng.randf_range(0.8, 1.5)
			var dx := _rng.randf_range(-0.35, 0.35)
			var inc := atan2(dx, h)
			_cil(root, spess, spess * 1.15, h * 1.05, _pm(t, x + dx * 0.5, 0.22, y - h * 0.5), _mat.radice, 5, Vector3(0, 0, inc) if t.oriz else Vector3(-inc, 0, 0))
			x += dx
			y -= h
			spess *= 0.85


func _catene(t: Dictionary, al: float, quante: int) -> void:
	if _sale.catene(self, t, al, quante):
		return
	for i in range(quante):
		var lunga := _rng.randf_range(2.5, 5.5)
		var p := _pm(t, al + (i - (quante - 1) * 0.5) * 0.5, 0.3, float(_T.alt) - lunga * 0.5)
		_fili.append([Transform3D(Basis().scaled(Vector3(0.07, lunga, 0.07)), p), Color(0.5, 0.45, 0.42)])
		if i == 0:
			_box(t.root, Vector3(0.3, 0.34, 0.12), p - Vector3(0, lunga * 0.5 + 0.12, 0), _mat.ferro)


func _tubi(t: Dictionary, al: float) -> void:
	if _sale.tubi(self, t, al):
		return
	var root: Node3D = t.root
	for i in range(2):
		var x := al + (i - 0.5) * 0.7
		_cil(root, 0.16, 0.16, 5.6, _pm(t, x, 0.3, 2.8), _mat.bronzo, 8)
		_cil(root, 0.21, 0.21, 0.14, _pm(t, x, 0.3, 1.6 + i * 1.9), _mat.ferro, 8)
	_box(root, _dm(t, 1.5, 0.2, 0.3), _pm(t, al, 0.3, 5.5), _mat.ferro)


## Colata di lava da una bocca nel muro fino a una vasca: illumina (alone e, in poche, una luce vera).
func _colata(t: Dictionary, al: float) -> void:
	if _sale.colata(self, t, al):
		return
	var root: Node3D = t.root
	_box(root, _dm(t, 1.5, 0.7, 0.4), _pm(t, al, 0.28, 4.0), _mat.ferro)
	_box(root, _dm(t, 1.9, 0.5, 0.5), _pm(t, al, 0.3, 0.25), _mat.ferro)
	var lava := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 3.7)
	lava.mesh = q
	lava.material_override = _mat.cascata
	lava.position = _pm(t, al, 0.5, 2.1)
	lava.rotation.y = _yaw_muro(t)
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lava)
	_box(root, _dm(t, 1.5, 0.06, 0.34), _pm(t, al, 0.32, 0.5), _emissivo(Color(1.0, 0.4, 0.08), 4.0))
	_alone(_pm(t, al, 1.6, 0.03), Color(1.0, 0.4, 0.1), 3.4, 0.5)
	_aloni_su.append([Transform3D(Basis().scaled(Vector3(4.5, 5.5, 4.5)), _pm(t, al, 0.6, 2.2)), Color(1.0, 0.35, 0.08, 0.16)])


func _parapetto(t: Dictionary) -> void:
	if _sale.parapetto(self, t):
		return
	var root: Node3D = t.root
	var L: float = t.lung
	var m: Material = _mat.ferro if int(_T.stile) == 1 else (_mat.legno if int(_T.stile) == 2 else _mat.muro)
	# il fianco sotto il pavimento, verso il vuoto
	_box(root, _dm(t, L + 0.2, absf(float(_T.fondo)) + 0.5, 1.0), _pm(t, 0, 0.5, float(_T.fondo) * 0.5 - 0.25), _mat.roccia)
	if int(_T.stile) >= 1:
		_box(root, _dm(t, L, 0.09, 0.09), _pm(t, 0, 0.12, 1.05), m)
		_box(root, _dm(t, L, 0.06, 0.06), _pm(t, 0, 0.12, 0.55), m)
		_box(root, _dm(t, L, 0.14, 0.5), _pm(t, 0, 0.2, 0.07), m)
	else:
		_box(root, _dm(t, L, 0.5, 0.4), _pm(t, 0, 0.18, 0.25), m)
		_box(root, _dm(t, L, 0.14, 0.5), _pm(t, 0, 0.18, 0.95), m)
	var q := maxi(1, int(round(L / 3.0)))
	for k in range(q + 1):
		var al := -L * 0.5 + L * float(k) / q
		if int(_T.stile) == 2:
			# pali di legno; su uno ogni due una lanterna di carta
			_box(root, _dm(t, 0.16, 1.35, 0.16), _pm(t, al, 0.12, 0.62), m)
			if k % 2 == 0 and L > 5.0:
				_lanterne.append([Transform3D(Basis().scaled(Vector3(0.3, 0.42, 0.3)), _pm(t, al, 0.12, 1.55)), Color(1.0, 0.72, 0.36, 0.95)])
				_alone(_pm(t, al, 0.6, 0.035), Color(1.0, 0.7, 0.35), 1.8, 0.22)
		elif int(_T.stile) == 1:
			_box(root, _dm(t, 0.12, 1.1, 0.12), _pm(t, al, 0.12, 0.55), m)
		else:
			_box(root, _dm(t, 0.34, 1.25, 0.44), _pm(t, al, 0.18, 0.62), m)
			if k % 2 == 0 and L > 5.0:
				_lanterne.append([Transform3D(Basis().scaled(Vector3(0.3, 0.42, 0.3)), _pm(t, al, 0.18, 1.5)), Color(_T.lume.r, _T.lume.g, _T.lume.b, 0.9)])


## Parete di roccia che chiude un vuoto (abisso, lago) dove non c'è una stanza.
func _muro_roccia(t: Dictionary) -> void:
	var fondo: float = _T.fondo
	var H: float = float(_T.alt) + 2.0
	if int(_T.stile) == 2:
		H = 1.5                                   # la riva dello stagno: un argine basso, dietro c'è il bosco
	_box(_radice("vuoti"), _dm(t, float(t.lung) + 1.6, H - fondo + 1.0, 1.6), _pm(t, 0, -0.8, (H + fondo - 1.0) * 0.5), _mat.roccia)


# ------------------------------------------------------------------ varchi fra le stanze
## Architrave e muro sopra il passaggio; i varchi che contano portano un segno: colore dell'ala (due grandi fiamme,
## disco con l'emblema, chiazza di luce sulla soglia) o del boss (portale più grande).
func _varco(sa: Dictionary, sb: Dictionary, ov: Array) -> void:
	var w := float(ov[2]) - float(ov[0])
	var h := float(ov[3]) - float(ov[1])
	if minf(w, h) > 2.5:
		return                                    # gomito di un corridoio
	var lungo_x := w > h                          # il varco è largo in x: si passa lungo z
	var larg := maxf(w, h)
	# la sala è la stanza più larga del varco; l'altra è quella che ci entra
	var est_a := (float(sa.r[2]) - float(sa.r[0])) if lungo_x else (float(sa.r[3]) - float(sa.r[1]))
	var est_b := (float(sb.r[2]) - float(sb.r[0])) if lungo_x else (float(sb.r[3]) - float(sb.r[1]))
	var sala: Dictionary = sa if est_a >= est_b else sb
	var entra: Dictionary = sb if est_a >= est_b else sa
	_usa_tema(entra if _chiave_tema(entra) != "" else sala)      # il varco annuncia l'ala in cui porta
	# il bordo della sala dentro la sovrapposizione
	var bordo := 0.0
	var fuori := 1.0                              # verso di chi esce dalla sala
	var i1 := 1 if lungo_x else 0
	var i2 := 3 if lungo_x else 2
	if float(sala.r[i1]) >= float(ov[i1]) - 0.01 and float(sala.r[i1]) <= float(ov[i2]) + 0.01:
		bordo = float(sala.r[i1])
		fuori = -1.0
	else:
		bordo = float(sala.r[i2])
	var c := Vector2((float(ov[0]) + float(ov[2])) * 0.5, bordo) if lungo_x else Vector2(bordo, (float(ov[1]) + float(ov[3])) * 0.5)
	var t := {"c": c, "d": Vector2(1, 0) if lungo_x else Vector2(0, 1), "n": (Vector2(0, -fuori) if lungo_x else Vector2(-fuori, 0)), "oriz": lungo_x, "lung": larg}
	var root := _radice(String(sala.id))
	t["root"] = root
	var H: float = _T.alt
	var tipi := [String(sa.tipo), String(sb.tipo)]
	var sul_vuoto := "ponte" in tipi or "passerella" in tipi
	var boss := "boss" in tipi or (_verso_boss.has(String(entra.id)) or _verso_boss.has(String(sala.id)))
	var alto := 5.4 if boss else 4.6
	var su_parapetto := _in_vuoto(c + t.d * (larg * 0.5 + 1.0) - t.n * 0.6) or _in_vuoto(c - t.d * (larg * 0.5 + 1.0) - t.n * 0.6)
	# che segno porta?
	var ala := ""
	if String(sala.tipo) in ["bivio", "sala", "ingresso"] and String(sala.get("ala", "")) == "" and String(entra.get("ala", "")) != "":
		ala = String(entra.ala)
	var colore := Color(0, 0, 0, 0)
	if boss:
		colore = _T.boss
	elif ala == "tesoro":
		colore = Color(1.0, 0.8, 0.3)
	elif ala != "" and pianta.ali.has(ala):
		colore = Color.html(String(pianta.ali[ala].colore))
	if _sale.varco(self, t, {"larg": larg, "alto": alto, "boss": boss, "ala": ala, "colore": colore, "su_parapetto": su_parapetto, "sul_vuoto": sul_vuoto, "entra": entra, "sala": sala}):
		return
	if not su_parapetto and not (sul_vuoto and larg > 7.0):
		_box(root, _dm(t, larg + 0.9, H - alto, 0.9), _pm(t, 0, -0.3, (H + alto) * 0.5), _mat.muro)
		_box(root, _dm(t, larg + 1.2, 0.5, 1.3), _pm(t, 0, -0.3, alto - 0.05), _mat.ferro if int(_T.stile) == 1 else _mat.pietra)
		for lato in [-1.0, 1.0]:
			_box(root, _dm(t, 0.5, 0.9, 1.2), _pm(t, lato * (larg * 0.5 - 0.1), -0.3, alto - 0.7), _mat.muro, Vector3.ZERO)
	if colore.a <= 0.0:
		return
	var grande := 1.5 if boss else 1.0
	# due grandi fiamme ai lati, dal lato della sala (e due più piccole dall'altro)
	for lato in [-1.0, 1.0]:
		var al: float = lato * (larg * 0.5 + 0.75)
		if su_parapetto:
			# niente muro ai lati (parapetto sul vuoto): due pali con il braciere
			_box(root, _dm(t, 0.3, 3.4 * grande, 0.3), _pm(t, al, 0.2, 1.7 * grande), _mat.ferro)
			_cil(root, 0.42 * grande, 0.16, 0.45, _pm(t, al, 0.2, 3.5 * grande), _mat.bronzo, 8)
			_fiamma(_pm(t, al, 0.2, 3.7 * grande), colore, 1.6 * grande, 4.2)
			continue
		_box(root, _dm(t, 0.14, 0.14, 0.5), _pm(t, al, 0.34, 2.9 * grande), _mat.ferro)
		_cil(root, 0.3 * grande, 0.12, 0.4, _pm(t, al, 0.52, 3.1 * grande), _mat.bronzo, 8)
		_fiamma(_pm(t, al, 0.52, 3.25 * grande), colore, 1.5 * grande, 4.2)
		_fiamma(_pm(t, lato * (larg * 0.5 - 0.5), -0.95, 3.0), colore, 0.9, 0.0)
	# il disco con l'emblema sopra l'architrave, visibile dalle due parti
	if su_parapetto:
		_alone(_pm(t, 0, 0.4, 0.035), colore, larg * 0.75, 0.55)
		return
	for faccia in [0.2, -0.82]:
		_cil(root, 0.72 * grande, 0.72 * grande, 0.08, _pm(t, 0, faccia, alto + 0.85 * grande), _emblema(colore, lungo_x), 24, Vector3(PI * 0.5, 0, 0) if lungo_x else Vector3(0, 0, PI * 0.5))
		_cil(root, 0.82 * grande, 0.82 * grande, 0.06, _pm(t, 0, faccia - 0.03 * signf(faccia), alto + 0.85 * grande), _mat.bronzo, 24, Vector3(PI * 0.5, 0, 0) if lungo_x else Vector3(0, 0, PI * 0.5))
	# stendardi ai lati e luce sulla soglia
	for lato in [-1.0, 1.0]:
		var al2: float = lato * (larg * 0.5 + 1.9)
		_telo(root, _pm(t, al2, 0.2, 2.9 * grande), 1.2 * grande, 3.0 * grande, colore, _yaw_muro(t))
		_box(root, _dm(t, 1.4 * grande, 0.09, 0.12), _pm(t, al2, 0.22, 2.9 * grande + 1.53 * grande), _mat.legno)
	_alone(_pm(t, 0, 0.4, 0.035), colore, larg * 0.75, 0.55)
	_alone(_pm(t, 0, -1.6, 0.035), colore, larg * 0.6, 0.35)
	if boss:
		_luce(_pm(t, 0, 2.5, 3.6), colore, 3.0, 13.0)


# ------------------------------------------------------------------ vuoti: abisso e lago di lava
func _vuoto(r: Array) -> void:
	if _sale.vuoto(self, r):
		return
	var x1 := float(r[0])
	var z1 := float(r[1])
	var x2 := float(r[2])
	var z2 := float(r[3])
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(x2 - x1 + 2.0, z2 - z1 + 2.0)
	q.subdivide_width = int(q.size.x / 10.0)
	q.subdivide_depth = int(q.size.y / 10.0)
	mi.mesh = q
	mi.material_override = _mat.fluido
	mi.position = Vector3((x1 + x2) * 0.5, float(_T.fondo), (z1 + z2) * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var area := (x2 - x1) * (z2 - z1)
	if int(_T.fluido) == 2:
		# lo stagno: la luna riflessa (dalla parte più larga), un velo di nebbia azzurra, lucciole sull'acqua
		var acqua := (_mat.fluido as ShaderMaterial).duplicate() as ShaderMaterial
		var luna_qui := Vector2((x1 + x2) * 0.5 + (x2 - x1) * 0.23, (z1 + z2) * 0.5)
		acqua.set_shader_parameter("centro", luna_qui)
		acqua.set_shader_parameter("raggio", minf(x2 - x1, z2 - z1) * 0.19)
		mi.material_override = acqua
		_nebbie.append([Transform3D(Basis().scaled(Vector3(x2 - x1 + 2.0, 1, z2 - z1 + 2.0)), Vector3((x1 + x2) * 0.5, 0.2, (z1 + z2) * 0.5)), Color(_T.nebbia.r, _T.nebbia.g, _T.nebbia.b, 0.3)])
		for i in range(int(area / 12.0)):
			var pl := Vector3(_rng.randf_range(x1, x2), _rng.randf_range(0.2, 2.6), _rng.randf_range(z1, z2))
			var kl := _rng.randf_range(0.14, 0.26)
			_aloni_su.append([Transform3D(Basis().scaled(Vector3(kl, kl, kl)), pl), Color(0.85, 1.0, 0.5, 0.95)])
		_luce(Vector3(luna_qui.x, 2.2, luna_qui.y), Color(0.65, 0.78, 1.0), 3.2, 22.0)
		_aloni_su.append([Transform3D(Basis().scaled(Vector3(11.0, 5.0, 11.0)), Vector3(luna_qui.x, 0.6, luna_qui.y)), Color(0.5, 0.65, 1.0, 0.16)])
		return
	if int(_T.fluido) == 0:
		# il lago scalda l'aria: veli arancio bassi, bagliori, poche luci vere e qualche catena che pende
		var passo_v := 13.0
		var nx := maxi(1, int(round((x2 - x1) / passo_v)))
		var nz := maxi(1, int(round((z2 - z1) / passo_v)))
		for i in range(nx):
			for j in range(nz):
				var p := Vector3(x1 + (i + 0.5) * (x2 - x1) / nx, 0.0, z1 + (j + 0.5) * (z2 - z1) / nz)
				_nebbie.append([Transform3D(Basis().scaled(Vector3(passo_v * 1.5, 1, passo_v * 1.5)), p + Vector3(0, 0.5, 0)), Color(1.0, 0.32, 0.06, 0.5)])
				if (i + j) % 2 == 0:
					_luce(p + Vector3(0, 1.5, 0), Color(1.0, 0.42, 0.12), 3.2, 20.0)
		for i in range(int(area / 160.0)):
			var p2 := Vector3(_rng.randf_range(x1 + 2, x2 - 2), 0, _rng.randf_range(z1 + 2, z2 - 2))
			if not _stanza_a(Vector2(p2.x, p2.z)).is_empty():
				continue
			var lunga := _rng.randf_range(5.0, 11.0)
			_fili.append([Transform3D(Basis().scaled(Vector3(0.09, lunga, 0.09)), p2 + Vector3(0, float(_T.alt) + 3.0 - lunga * 0.5, 0)), Color(0.45, 0.4, 0.38)])
	else:
		# l'abisso: lanterne che galleggiano nel buio, sempre più piccole e lontane, e veli di nebbia
		for i in range(int(area / 7.0)):
			var p := Vector3(_rng.randf_range(x1, x2), _rng.randf_range(float(_T.fondo) + 1.0, -1.0), _rng.randf_range(z1, z2))
			if not _stanza_a(Vector2(p.x, p.z)).is_empty() and p.y > -3.0:
				continue
			var k := _rng.randf_range(0.25, 0.5)
			var c: Color = (_T.lume as Color).lerp(_T.boss, _rng.randf() * 0.5)
			_lanterne.append([Transform3D(Basis().scaled(Vector3(k, k * 1.3, k)), p), Color(c.r, c.g, c.b, clampf(1.0 + p.y / 22.0, 0.35, 1.0))])
		_nebbie.append([Transform3D(Basis().scaled(Vector3(x2 - x1 + 6.0, 1, z2 - z1 + 6.0)), Vector3((x1 + x2) * 0.5, -1.5, (z1 + z2) * 0.5)), Color(_T.nebbia.r, _T.nebbia.g, _T.nebbia.b, 0.8)])
		_nebbie.append([Transform3D(Basis().scaled(Vector3(x2 - x1 + 6.0, 1, z2 - z1 + 6.0)), Vector3((x1 + x2) * 0.5, -5.0, (z1 + z2) * 0.5)), Color(_T.nebbia.r, _T.nebbia.g, _T.nebbia.b, 0.8)])


# ------------------------------------------------------------------ arredo delle stanze
func _arredo_stanza(s: Dictionary) -> void:
	var r: Array = s.r
	var x1 := float(r[0])
	var z1 := float(r[1])
	var x2 := float(r[2])
	var z2 := float(r[3])
	var c := Vector3((x1 + x2) * 0.5, 0, (z1 + z2) * 0.5)
	var tipo := String(s.tipo)
	var col := _colore_stanza(s)
	var root := _radice(String(s.id))
	var H: float = _T.alt
	var area := (x2 - x1) * (z2 - z1)
	var stretto := minf(x2 - x1, z2 - z1) < 9.0
	# luci vere: una ogni ~16 m, nel colore della stanza mischiato al lume
	var lc := col.lerp(_T.lume, 0.55)
	var nx := maxi(1, int(round((x2 - x1) / 17.0)))
	var nz := maxi(1, int(round((z2 - z1) / 17.0)))
	if not (tipo in ["ponte", "passerella"] and int(_T.fluido) == 0):
		for i in range(nx):
			for j in range(nz):
				_luce(Vector3(x1 + (i + 0.5) * (x2 - x1) / nx, 3.4, z1 + (j + 0.5) * (z2 - z1) / nz), lc, (4.2 if stretto else 5.5) * (0.55 if int(_T.stile) == 2 else 1.0), 13.0 if stretto else 17.0)
	if int(_T.stile) == 0:
		# lanterne appese: tante, a grappoli, nel colore dell'ala; i fili salgono nel buio
		var quante := int(area / (22.0 if tipo == "boss" else 30.0))
		if tipo in ["ponte"]:
			quante = int(area / 50.0)
		for i in range(quante):
			var p := Vector3(_rng.randf_range(x1 + 0.9, x2 - 0.9), _rng.randf_range(3.6, H - 0.2), _rng.randf_range(z1 + 0.9, z2 - 0.9))
			if tipo == "boss":
				p.y = _rng.randf_range(4.8, H + 1.5)
			var k := _rng.randf_range(0.34, 0.62)
			var cl := col.lerp(_T.lume, _rng.randf_range(0.15, 0.8))
			_lanterne.append([Transform3D(Basis().scaled(Vector3(k, k * 1.25, k)), p), Color(cl.r, cl.g, cl.b, _rng.randf_range(0.7, 1.0))])
			if i % 3 == 0:
				_fili.append([Transform3D(Basis().scaled(Vector3(0.018, 6.0, 0.018)), p + Vector3(0, 3.0 + k * 0.6, 0)), Color(0.2, 0.18, 0.2)])
		# nebbia bassa nelle sale, lame di luce polverosa in quelle grandi
		if not stretto:
			var nb: Color = _tema_ala(s).get("nebbia", _T.nebbia)
			_nebbie.append([Transform3D(Basis().scaled(Vector3(x2 - x1 - 1.0, 1, z2 - z1 - 1.0)), c + Vector3(0, 0.35, 0)), Color(nb.r, nb.g, nb.b, 0.55)])
			for i in range(1 + int(area / 420.0)):
				var p2 := Vector3(_rng.randf_range(x1 + 4, x2 - 4), 0, _rng.randf_range(z1 + 4, z2 - 4))
				_fasci.append([Transform3D(Basis().scaled(Vector3(_rng.randf_range(2.2, 3.6), H + 3.0, 1)), p2 + Vector3(0, (H + 3.0) * 0.5, 0)), Color(_T.fascio.r, _T.fascio.g, _T.fascio.b, 0.5)])
				_alone(p2 + Vector3(0, 0.03, 0), _T.fascio, 2.4, 0.25)
	elif int(_T.stile) == 2:
		# il giardino: lucciole, un velo di nebbia nel colore dell'ala, un raggio di luna nelle sale grandi
		for i in range(int(area / 15.0)):
			var pg := Vector3(_rng.randf_range(x1 + 0.8, x2 - 0.8), _rng.randf_range(0.4, 3.4), _rng.randf_range(z1 + 0.8, z2 - 0.8))
			var kg := _rng.randf_range(0.12, 0.24)
			_aloni_su.append([Transform3D(Basis().scaled(Vector3(kg, kg, kg)), pg), Color(0.85, 1.0, 0.55, 0.95)])
		if not stretto:
			var ng: Color = _tema_ala(s).get("nebbia", _T.nebbia)
			_nebbie.append([Transform3D(Basis().scaled(Vector3(x2 - x1 - 1.0, 1, z2 - z1 - 1.0)), c + Vector3(0, 0.3, 0)), Color(ng.r, ng.g, ng.b, 0.4)])
			for i in range(1 + int(area / 520.0)):
				var p3 := Vector3(_rng.randf_range(x1 + 4, x2 - 4), 0, _rng.randf_range(z1 + 4, z2 - 4))
				_fasci.append([Transform3D(Basis().scaled(Vector3(_rng.randf_range(2.6, 4.0), 16.0, 1)), p3 + Vector3(0, 8.0, 0)), Color(_T.fascio.r, _T.fascio.g, _T.fascio.b, 0.32)])
				_alone(p3 + Vector3(0, 0.03, 0), _T.fascio, 2.8, 0.2)
	else:
		# la fucina: catene dal buio, bagliore basso, grate sopra canali di lava lungo le sale
		for i in range(int(area / 55.0)):
			var p := Vector3(_rng.randf_range(x1 + 1.5, x2 - 1.5), 0, _rng.randf_range(z1 + 1.5, z2 - 1.5))
			var lunga := _rng.randf_range(2.5, 5.0)
			_fili.append([Transform3D(Basis().scaled(Vector3(0.08, lunga, 0.08)), p + Vector3(0, H + 1.5 - lunga * 0.5, 0)), Color(0.45, 0.4, 0.38)])
			if i % 2 == 0:
				# una gabbia di braci in fondo alla catena
				_lanterne.append([Transform3D(Basis().scaled(Vector3(0.42, 0.5, 0.42)), p + Vector3(0, H + 1.5 - lunga - 0.2, 0)), Color(1.0, 0.45, 0.12, 0.9)])
		if not stretto and tipo in ["sala", "bivio", "boss"]:
			_canale(s, root)
			var nf: Color = _tema_ala(s).get("nebbia", Color(0.8, 0.25, 0.05))
			_nebbie.append([Transform3D(Basis().scaled(Vector3(x2 - x1 - 1.0, 1, z2 - z1 - 1.0)), c + Vector3(0, 0.3, 0)), Color(nf.r, nf.g, nf.b, 0.3)])
	match tipo:
		"ingresso": _ingresso(s, root)
		"boss": _sala_boss(s, root)
		"bivio": _bivio(s, root)


## Canale di lava coperto da una grata, lungo il lato lungo della sala (si cammina sopra).
func _canale(s: Dictionary, root: Node3D) -> void:
	if _sale.canale(self, s, root):
		return
	var r: Array = s.r
	var x1 := float(r[0])
	var z1 := float(r[1])
	var x2 := float(r[2])
	var z2 := float(r[3])
	var lungo_z := (z2 - z1) >= (x2 - x1)
	for lato in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		var lung := ((z2 - z1) if lungo_z else (x2 - x1)) - 7.0
		q.size = Vector2(1.1, lung) if lungo_z else Vector2(lung, 1.1)
		mi.mesh = q
		mi.material_override = _mat.cascata
		var off := ((x2 - x1) if lungo_z else (z2 - z1)) * 0.5 - 2.6
		mi.position = Vector3((x1 + x2) * 0.5 + (lato * off if lungo_z else 0.0), 0.012, (z1 + z2) * 0.5 + (0.0 if lungo_z else lato * off))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		# traverse della grata e cordoli
		var n := int(lung / 1.8)
		for k in range(n):
			var al := -lung * 0.5 + (k + 0.5) * lung / n
			var p := mi.position + (Vector3(0, 0.02, al) if lungo_z else Vector3(al, 0.02, 0))
			_box(root, Vector3(1.3, 0.05, 0.22) if lungo_z else Vector3(0.22, 0.05, 1.3), p, _mat.ferro)
		for b in [-1.0, 1.0]:
			_box(root, Vector3(0.12, 0.06, lung) if lungo_z else Vector3(lung, 0.06, 0.12), mi.position + (Vector3(b * 0.62, 0.02, 0) if lungo_z else Vector3(0, 0.02, b * 0.62)), _mat.ferro)
		for k in range(maxi(1, int(lung / 9.0))):
			var al2 := -lung * 0.5 + (k + 0.5) * lung / maxi(1, int(lung / 9.0))
			_alone(mi.position + (Vector3(0, 0.03, al2) if lungo_z else Vector3(al2, 0.03, 0)), Color(1.0, 0.4, 0.1), 3.2, 0.4)


## Il portone sigillato: due battenti di bronzo con le fasce e le borchie, quattro catene tirate dagli angoli e in mezzo il sigillo:
## l'anello spezzato in alto con la falce di luna dentro (il segno del gioco), inciso e acceso. Solo linee di luce, mai superfici.
func _portone(root: Node3D, cx: float, z: float) -> void:
	if _sale.portone(self, root, cx, z):
		return
	var luce := _emissivo(_T.fregio, 1.7)
	for lato in [-1.0, 1.0]:
		_box(root, Vector3(0.46, 4.7, 0.5), Vector3(cx + lato * 1.98, 2.35, z + 0.06), _mat.muro)
		_box(root, Vector3(1.70, 4.6, 0.16), Vector3(cx + lato * 0.87, 2.3, z), _mat.bronzo)
		for b in [0.10, 1.60]:                                   # i due montanti del battente
			_box(root, Vector3(0.17, 4.6, 0.10), Vector3(cx + lato * (b + 0.02), 2.3, z + 0.10), _mat.ferro)
		for y in [0.14, 1.18, 2.24, 3.40, 4.46]:                 # le fasce con le borchie
			_box(root, Vector3(1.66, 0.20, 0.08), Vector3(cx + lato * 0.87, y, z + 0.10), _mat.ferro)
			for k in 5:
				_cil(root, 0.025, 0.065, 0.06, Vector3(cx + lato * (0.27 + k * 0.30), y, z + 0.16), _mat.oro, 6, Vector3(PI * 0.5, 0, 0))
		# l'anello per tirarlo, sulla sua rosetta
		_cil(root, 0.13, 0.17, 0.07, Vector3(cx + lato * 0.62, 1.70, z + 0.12), _mat.oro, 8, Vector3(PI * 0.5, 0, 0))
		for k in 10:
			var g := TAU * k / 10.0
			_box(root, Vector3(0.115, 0.045, 0.045), Vector3(cx + lato * 0.62 + sin(g) * 0.17, 1.52 + cos(g) * 0.17, z + 0.19), _mat.oro, Vector3(0, 0, -g))
	var c := Vector3(cx, 2.82, z + 0.14)
	# le catene, anello per anello: uno di piatto e uno di taglio
	for q in [Vector2(-1.62, 4.30), Vector2(1.62, 4.30), Vector2(-1.62, 0.55), Vector2(1.62, 0.55)]:
		var da := Vector2(q.x, q.y - c.y)
		var dir := da.normalized()
		var lung := da.length() - 1.0
		var n := int(lung / 0.15)
		for k in n:
			var p := dir * (1.0 + (k + 0.5) * lung / n)
			_box(root, Vector3(0.19, 0.095 if k % 2 == 0 else 0.03, 0.03 if k % 2 == 0 else 0.095), c + Vector3(p.x, p.y, 0.06), _mat.ferro, Vector3(0, 0, dir.angle()))
	# il disco del sigillo col suo orlo d'oro
	_cil(root, 1.0, 1.05, 0.14, c, _mat.ferro, 24, Vector3(PI * 0.5, 0, 0))
	for k in 24:
		var g := TAU * k / 24.0
		_box(root, Vector3(0.28, 0.09, 0.10), c + Vector3(sin(g) * 1.0, cos(g) * 1.0, 0.07), _mat.oro, Vector3(0, 0, -g))
	for k in range(1, 27):                                       # l'anello di giada, spezzato in alto
		var g := TAU * (k + 0.5) / 28.0
		_box(root, Vector3(0.165, 0.055, 0.03), c + Vector3(sin(g) * 0.72, cos(g) * 0.72, 0.085), luce, Vector3(0, 0, -g))
	for k in 8:                                                  # le tacche fra l'anello e l'orlo
		var g := TAU * (k + 0.5) / 8.0
		_box(root, Vector3(0.028, 0.10, 0.03), c + Vector3(sin(g) * 0.855, cos(g) * 0.855, 0.085), luce, Vector3(0, 0, -g))
	for k in 13:                                                 # la falce di luna: larga in mezzo, sottile alle punte
		var u := (k - 6.0) / 6.0
		var g := -PI * 0.5 + u * PI * 0.64
		_box(root, Vector3(0.115, 0.018 + 0.135 * (1.0 - u * u), 0.03), c + Vector3(sin(g) * 0.33 + 0.05, cos(g) * 0.33, 0.085), luce, Vector3(0, 0, -g))
	for q in [[3.86, 1.0], [0.88, 1.6]]:                         # la fessura fra i battenti lascia passare un filo di luce
		_box(root, Vector3(0.03, float(q[1]), 0.03), Vector3(cx, float(q[0]), z + 0.09), luce)


## L'ingresso: nella Cripta il portone sigillato alle spalle con due guardiani di bronzo; nella Forgia la bocca della
## montagna, da cui entra la luce del giorno.
func _ingresso(s: Dictionary, root: Node3D) -> void:
	if _sale.ingresso(self, s, root):
		return
	var r: Array = s.r
	var cx := (float(r[0]) + float(r[2])) * 0.5
	var z1 := float(r[1])
	if int(_T.stile) == 0:
		_portone(root, cx, z1 + 0.26)
		for lato in [-1.0, 1.0]:
			var st := _statua(3.3, true, _T.lume.lightened(0.12))
			st.position = Vector3(cx + lato * 3.6, 0.24, z1 + 0.85)
			root.add_child(st)
			_ceri(Vector3(cx + lato * 3.6, 0.25, z1 + 1.35), Vector3.RIGHT, 4, 0.60, _T.lume.lightened(0.12), 1.15)
			_box(root, Vector3(1.6, 0.5, 1.4), Vector3(cx + lato * 3.6, 0.0, z1 + 0.95), _mat.muro)
		_box(root, Vector3(4.6, 0.6, 0.6), Vector3(cx, 4.9, z1 + 0.32), _mat.muro)
		_alone(Vector3(cx, 0.03, z1 + 2.2), _T.fregio, 3.0, 0.22)
	elif int(_T.stile) == 2:
		# il cancello del giardino alle spalle: due pilastri col lume, le sbarre di ferro, i rovi che lo hanno chiuso
		for lato in [-1.0, 1.0]:
			_box(root, Vector3(1.1, 5.4, 1.1), Vector3(cx + lato * 2.9, 2.7, z1 + 0.6), _mat.pietra)
			_box(root, Vector3(1.45, 0.3, 1.45), Vector3(cx + lato * 2.9, 5.5, z1 + 0.6), _mat.pietra)
			_lanterne.append([Transform3D(Basis().scaled(Vector3(0.52, 0.74, 0.52)), Vector3(cx + lato * 2.9, 6.1, z1 + 0.6)), Color(_T.lume.r, _T.lume.g, _T.lume.b, 1.0)])
			_aloni_su.append([Transform3D(Basis().scaled(Vector3(3.2, 3.2, 3.2)), Vector3(cx + lato * 2.9, 6.1, z1 + 0.6)), Color(_T.lume.r, _T.lume.g, _T.lume.b, 0.25)])
		for i in range(11):
			var alta := 4.0 + 0.6 * sin(float(i) * PI / 10.0)
			_box(root, Vector3(0.08, alta, 0.08), Vector3(cx - 2.25 + i * 0.45, alta * 0.5, z1 + 0.55), _mat.ferro)
			_cil(root, 0.0, 0.07, 0.3, Vector3(cx - 2.25 + i * 0.45, alta + 0.15, z1 + 0.55), _mat.ferro, 4)
		for y in [0.45, 2.2, 3.7]:
			_box(root, Vector3(4.7, 0.1, 0.1), Vector3(cx, float(y), z1 + 0.55), _mat.ferro)
		for i in range(9):
			var fiore := i % 4 == 1
			var cr: Color = Color(0.85, 0.3, 0.6) if fiore else Color(0.05, 0.13, 0.08)
			_cespi.append([Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3(1.3, 1.5, 0.9)), Vector3(cx - 2.6 + i * 0.65, 0.2 + 1.0 * float(i % 3), z1 + 0.8)), Color(cr.r, cr.g, cr.b, 0.0)])
		_alone(Vector3(cx, 0.03, z1 + 2.6), _T.lume, 3.6, 0.3)
	else:
		# bocca della galleria: cornice di travi, luce fredda da fuori
		for lato in [-1.0, 1.0]:
			_box(root, Vector3(0.6, 5.0, 0.6), Vector3(cx + lato * 2.6, 2.5, z1 + 0.5), _mat.legno)
		_box(root, Vector3(6.4, 0.6, 0.7), Vector3(cx, 5.2, z1 + 0.5), _mat.legno)
		var fuori := ShaderMaterial.new()
		fuori.shader = load("res://shader/prova_bocca.gdshader")
		_box(root, Vector3(4.6, 4.9, 0.1), Vector3(cx, 2.45, z1 + 0.22), fuori)
		# (il fascio era largo e forte: con la visuale alle spalle di chi entra velava di latte tutta la sala)
		_fasci.append([Transform3D(Basis().scaled(Vector3(3.4, 5.6, 1)), Vector3(cx, 2.6, z1 + 1.2)), Color(0.6, 0.75, 1.0, 0.2)])
		_alone(Vector3(cx, 0.03, z1 + 2.6), Color(0.6, 0.75, 1.0), 3.8, 0.3)
		# binari e un carrello di minerale
		for lato in [-1.0, 1.0]:
			_box(root, Vector3(0.1, 0.08, 9.0), Vector3(cx + lato * 0.6, 0.04, z1 + 5.0), _mat.ferro)
		_box(root, Vector3(1.5, 0.8, 2.0), Vector3(cx, 0.75, z1 + 4.4), _mat.ferro)
		# il minerale nel carrello: pezzi scuri e qualcuno ancora rovente
		for i in range(11):
			var pm_ := Vector3(cx + _rng.randf_range(-0.5, 0.5), 1.18 + _rng.randf_range(0.0, 0.22), z1 + 4.4 + _rng.randf_range(-0.7, 0.7))
			var km := _rng.randf_range(0.22, 0.4)
			_box(root, Vector3(km, km * 0.8, km), pm_, _emissivo(Color(1.0, 0.4, 0.08), 2.2) if i % 4 == 0 else Edifici.mat(Color(0.1, 0.09, 0.09), 0.9), Vector3(_rng.randf(), _rng.randf() * 3.0, _rng.randf()))


## Il bivio: al centro una stele che indica le strade (un lume per ala, nel suo colore, dal lato della sua porta).
func _bivio(s: Dictionary, root: Node3D) -> void:
	if _sale.bivio(self, s, root):
		return
	var r: Array = s.r
	var c := Vector3((float(r[0]) + float(r[2])) * 0.5, 0, (float(r[1]) + float(r[3])) * 0.5)
	_alone(c + Vector3(0, 0.03, 0), _T.lume, 7.5, 0.3)


## La sala del boss: pedana, trono o fornace in fondo, grandi bracieri, il segno che la rende riconoscibile da lontano.
func _sala_boss(s: Dictionary, root: Node3D) -> void:
	if _sale.sala_boss(self, s, root):
		return
	var r: Array = s.r
	var x1 := float(r[0])
	var x2 := float(r[2])
	var z2 := float(r[3])
	var cx := (x1 + x2) * 0.5
	var H: float = _T.alt
	var boss: Dictionary = composta.boss
	var col: Color = _T.boss
	_luce(Vector3(float(boss.x), 5.0, float(boss.z)), col, 6.5, 24.0)
	if int(_T.stile) == 0:
		# gradoni e trono del Custode, con un guardiano gigantesco alle spalle
		for k in range(3):
			_box(root, Vector3(20.0 - k * 4.0, 0.4, 7.0 - k * 1.6), Vector3(cx, 0.2 + k * 0.4, z2 - 3.9 + k * 0.6), _mat.muro)
		var st := _statua(8.5, true, col.lightened(0.25))
		st.position = Vector3(cx, 1.2, z2 - 2.2)
		st.rotation.y = PI
		root.add_child(st)
		# l'aureola dietro la testa e gli occhi accesi: si vedono dalla porta
		_cil(root, 2.5, 2.5, 0.1, Vector3(cx, 8.9, z2 - 1.3), _emissivo(col, 0.9), 20, Vector3(PI * 0.5, 0, 0))
		_cil(root, 2.05, 2.05, 0.14, Vector3(cx, 8.9, z2 - 1.32), _mat.buio, 20, Vector3(PI * 0.5, 0, 0))
		for lato in [-1.0, 1.0]:
			_box(root, Vector3(0.17, 0.065, 0.06), Vector3(cx + lato * 0.161, 8.78, z2 - 2.62), _emissivo(col.lightened(0.4), 3.0))
		_aloni_su.append([Transform3D(Basis().scaled(Vector3(16.0, 16.0, 16.0)), Vector3(cx, 7.0, z2 - 2.0)), Color(col.r, col.g, col.b, 0.3)])
		_luce(Vector3(cx, 5.5, z2 - 6.5), col.lightened(0.35), 6.0, 16.0)
		for lato in [-1.0, 1.0]:
			_cil(root, 0.9, 0.5, 1.5, Vector3(cx + lato * 7.0, 1.55, z2 - 4.6), _mat.bronzo, 10)
			_cil(root, 0.5, 0.7, 0.8, Vector3(cx + lato * 7.0, 0.8, z2 - 4.6), _mat.muro, 10)
			_fiamma(Vector3(cx + lato * 7.0, 2.2, z2 - 4.6), col, 2.6, 6.0)
		# un cerchio di lanterne sopra il centro della sala
		for k in range(20):
			var a := TAU * k / 20.0
			var p := Vector3(float(boss.x) + cos(a) * 10.5, 5.6 + sin(a * 3.0) * 0.4, float(boss.z) + sin(a) * 10.5)
			_lanterne.append([Transform3D(Basis().scaled(Vector3(0.45, 0.62, 0.45)), p), Color(col.r, col.g, col.b, 1.0)])
			_fili.append([Transform3D(Basis().scaled(Vector3(0.015, 6.0, 0.015)), p + Vector3(0, 3.3, 0)), Color(0.2, 0.18, 0.2)])
		_fasci.append([Transform3D(Basis().scaled(Vector3(7.0, H + 5.0, 1)), Vector3(float(boss.x), (H + 5.0) * 0.5, float(boss.z))), Color(col.r, col.g, col.b, 0.4)])
	elif int(_T.stile) == 2:
		_boss_giardino(s, root)
	else:
		# la grande fornace: bocca ardente, colata che scende in una vasca, e sopra gli occhi socchiusi del drago
		_box(root, Vector3(18.0, 11.0, 2.4), Vector3(cx, 5.5, z2 - 1.0), _mat.muro)
		_box(root, Vector3(9.0, 0.8, 3.0), Vector3(cx, 6.4, z2 - 1.3), _mat.ferro)
		for lato in [-1.0, 1.0]:
			_box(root, Vector3(1.2, 6.4, 3.0), Vector3(cx + lato * 4.6, 3.2, z2 - 1.3), _mat.ferro)
			_box(root, Vector3(2.4, 0.22, 0.12), Vector3(cx + lato * 3.3, 8.6, z2 - 2.26), _emissivo(Color(1.0, 0.6, 0.1), 3.5), Vector3(0, 0, -lato * 0.22))
			_cil(root, 0.5, 0.2, 4.2, Vector3(cx + lato * 7.4, 10.4, z2 - 1.9), _mat.muro, 6, Vector3(-0.5, 0, -lato * 0.5))
		var bocca := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(8.0, 6.0)
		bocca.mesh = q
		bocca.material_override = _mat.cascata
		bocca.position = Vector3(cx, 3.0, z2 - 2.3)
		bocca.rotation.y = PI
		bocca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bocca)
		_box(root, Vector3(10.5, 0.7, 2.2), Vector3(cx, 0.35, z2 - 3.4), _mat.ferro)
		_box(root, Vector3(9.6, 0.08, 1.6), Vector3(cx, 0.72, z2 - 3.4), _emissivo(Color(1.0, 0.42, 0.08), 4.0))
		_alone(Vector3(cx, 0.03, z2 - 7.0), Color(1.0, 0.4, 0.1), 9.0, 0.6)
		_aloni_su.append([Transform3D(Basis().scaled(Vector3(20.0, 14.0, 20.0)), Vector3(cx, 4.0, z2 - 3.0)), Color(1.0, 0.3, 0.06, 0.22)])
		_luce(Vector3(cx, 3.0, z2 - 6.0), Color(1.0, 0.4, 0.1), 7.0, 24.0)
		for lato in [-1.0, 1.0]:
			_fili.append([Transform3D(Basis().scaled(Vector3(0.22, 9.0, 0.22)), Vector3(cx + lato * 9.5, H + 4.0 - 4.5, z2 - 3.5)), Color(0.45, 0.4, 0.38)])


# ------------------------------------------------------------------ ostacoli
func _ostacolo(o: Array) -> void:
	var p := Vector3(float(o[0]), 0, float(o[1]))
	var rg := float(o[2])
	var forma := String(o[3]) if o.size() > 3 else "pilastro"
	var st := _stanza_a(Vector2(p.x, p.z))
	var root := _radice(String(st.get("id", "resto")))
	var col := _colore_stanza(st) if not st.is_empty() else (_T.lume as Color)
	var H: float = _T.alt
	if _sale.ostacolo(self, forma, p, rg, root, col):
		return
	if int(_T.stile) == 2 and _ostacolo_giardino(forma, p, rg, root, col):
		return
	match forma:
		"pilastro", "colonna":
			var grossa := forma == "colonna"
			var lati := 12 if grossa else 8
			_cil(root, rg * 1.02, rg * 1.08, 0.5, p + Vector3(0, 0.25, 0), _mat.muro, lati)
			_cil(root, rg * 0.82, rg * 0.9, H + 1.0, p + Vector3(0, (H + 1.0) * 0.5, 0), _mat.muro, lati)
			_cil(root, rg * 0.98, rg * 0.86, 0.35, p + Vector3(0, 4.3, 0), _mat.ferro if int(_T.stile) == 1 else _mat.muro, lati)
			_cil(root, rg * 0.92, rg * 0.92, 0.22, p + Vector3(0, 1.5, 0), _mat.bronzo if grossa else _mat.muro, lati)
			# quattro lumi attorno al pilastro
			for k in range(4):
				var a := PI * 0.25 + k * PI * 0.5
				var q := p + Vector3(cos(a) * (rg * 0.95), 2.7, sin(a) * (rg * 0.95))
				if grossa or k % 2 == 0:
					_lanterne.append([Transform3D(Basis().scaled(Vector3(0.3, 0.42, 0.3)), q), Color(col.r, col.g, col.b, 1.0)])
			_alone(p + Vector3(0, 0.03, 0), col, rg + 2.6, 0.3)
		"sarcofago":
			var lungo_x := _rng.randf() < 0.5
			var d := Vector3(2.5, 0.85, 1.2) if lungo_x else Vector3(1.2, 0.85, 2.5)
			_box(root, d + Vector3(0.3, -0.5, 0.3), p + Vector3(0, 0.18, 0), _mat.muro)
			_box(root, d, p + Vector3(0, 0.75, 0), _mat.muro)
			_box(root, d + Vector3(0.16, -0.6, 0.16), p + Vector3(0, 1.28, 0), _mat.muro, Vector3(0, _rng.randf_range(-0.12, 0.12), 0))
			_box(root, Vector3(d.x * 0.6, 0.06, d.z * 0.6), p + Vector3(0, 1.44, 0), _emissivo(col, 0.9))
			_alone(p + Vector3(0, 0.03, 0), col, 2.8, 0.22)
		"urna":
			_cil(root, rg * 0.55, rg * 0.4, 0.3, p + Vector3(0, 0.15, 0), _mat.bronzo, 10)
			_cil(root, rg * 0.95, rg * 0.55, 1.1, p + Vector3(0, 0.85, 0), _mat.statua, 10)
			_cil(root, rg * 0.6, rg * 0.95, 0.7, p + Vector3(0, 1.75, 0), _mat.statua, 10)
			_cil(root, rg * 0.7, rg * 0.6, 0.16, p + Vector3(0, 2.18, 0), _mat.bronzo, 10)
			_fiamma(p + Vector3(0, 2.2, 0), col, 1.1, 3.4)
		"incudine":
			_box(root, Vector3(1.9, 0.5, 1.5), p + Vector3(0, 0.25, 0), _mat.muro)
			_box(root, Vector3(1.1, 0.8, 0.9), p + Vector3(0, 0.9, 0), _mat.ferro)
			_box(root, Vector3(2.9, 0.55, 1.2), p + Vector3(0, 1.55, 0), _mat.ferro)
			_cil(root, 0.05, 0.45, 1.3, p + Vector3(1.95, 1.6, 0), _mat.ferro, 8, Vector3(0, 0, -PI * 0.5))
			_box(root, Vector3(1.0, 0.07, 0.6), p + Vector3(-0.3, 1.86, 0), _emissivo(Color(1.0, 0.5, 0.1), 2.6))
			_alone(p + Vector3(0, 0.03, 0), Color(1.0, 0.45, 0.1), 3.4, 0.3)
		"crogiolo":
			_cil(root, rg * 0.95, rg * 0.7, 1.5, p + Vector3(0, 0.95, 0), _mat.ferro, 12)
			_cil(root, rg * 1.02, rg * 1.02, 0.16, p + Vector3(0, 1.72, 0), _mat.bronzo, 12)
			_cil(root, rg * 0.84, rg * 0.84, 0.06, p + Vector3(0, 1.74, 0), _emissivo(Color(1.0, 0.45, 0.08), 5.0), 12)
			for k in range(3):
				var a := k * TAU / 3.0
				_box(root, Vector3(0.22, 0.5, 0.22), p + Vector3(cos(a) * rg * 0.7, 0.25, sin(a) * rg * 0.7), _mat.ferro)
			_alone(p + Vector3(0, 0.03, 0), Color(1.0, 0.42, 0.1), rg + 3.0, 0.4)
			_aloni_su.append([Transform3D(Basis().scaled(Vector3(5.0, 5.0, 5.0)), p + Vector3(0, 2.3, 0)), Color(1.0, 0.4, 0.08, 0.22)])
		"mantice":
			var m := Mantice.new()
			m.costruisci(_mat.cuoio, _mat.ferro, _mat.legno, 1.0)
			m.position = p
			m.rotation.y = -PI * 0.5
			add_child(m)
			_alone(p + Vector3(-1.6, 0.03, 0), Color(1.0, 0.45, 0.1), 2.6, 0.35)
		"scrigno", "braciere", "leva":
			pass                                  # hanno una parte che si muove: vedi _tesoro_e_ritorni e _porte_e_leve


# ------------------------------------------------------------------ frane, trappole, porte, tesoro
## Il varco di un'ala chiusa questa settimana: arco crollato, massi, assi inchiodate, lo stendardo dell'ala a terra.
func _frana(f: Dictionary) -> void:
	var c := Vector2(float(f.x), float(f.z))
	var oriz := int(f.oriz) == 1
	var larg := float(f.w)
	# da che parte sta la stanza rimasta?
	var n := Vector2(0, 1) if oriz else Vector2(1, 0)
	var st := _stanza_a(c + n * 1.2)
	if st.is_empty():
		n = -n
		st = _stanza_a(c + n * 1.2)
	if st.is_empty():
		return
	# il muro della sala passa a mezzo metro dal centro della sovrapposizione, dalla parte della strada chiusa
	var bordo := c - n * 0.5
	var t := {"c": bordo, "d": Vector2(1, 0) if oriz else Vector2(0, 1), "n": n, "oriz": oriz, "lung": larg, "root": _radice(String(st.id))}
	var root: Node3D = t.root
	var col := Color(0.5, 0.5, 0.5)
	var ala := String(f.get("ala", ""))
	if pianta.ali.has(ala):
		col = Color.html(String(pianta.ali[ala].colore))
	if _sale.frana(self, f, t, col):
		return
	var tavola := Edifici.legno(Color(0.34, 0.24, 0.15))
	_box(root, _dm(t, larg + 0.4, 4.4, 0.1), _pm(t, 0, 0.17, 2.2), _mat.buio)
	for lato in [-1.0, 1.0]:
		_box(root, _dm(t, 0.8, 4.9, 0.36), _pm(t, lato * (larg * 0.5 + 0.25), 0.3, 2.45), _mat.muro)
	# l'architrave spezzato: un pezzo ancora su, l'altro caduto di traverso
	_box(root, _dm(t, larg * 0.6, 0.65, 0.55), _pm(t, -larg * 0.24, 0.36, 4.55), _mat.muro, Vector3(0, 0, 0.12) if oriz else Vector3(0.12, 0, 0))
	_box(root, _dm(t, larg * 0.55, 0.65, 0.55), _pm(t, larg * 0.2, 0.5, 2.6), _mat.muro, Vector3(0, 0, -0.62) if oriz else Vector3(-0.62, 0, 0))
	# il cumulo: file di blocchi grandi appena smossi che riempiono il varco, pietrame ai piedi
	var y := 0.0
	var fila := 0
	while y < 3.6:
		var alto := _rng.randf_range(0.8, 1.15)
		var x := -larg * 0.5 + (0.0 if fila % 2 == 0 else -0.5)
		while x < larg * 0.5 - 0.2:
			var lungo := _rng.randf_range(1.0, 1.7)
			if y > 2.2 and _rng.randf() < 0.3:
				x += lungo
				continue
			_box(root, _dm(t, lungo - 0.06, alto - 0.05, 0.75), _pm(t, clampf(x + lungo * 0.5, -larg * 0.5 + 0.4, larg * 0.5 - 0.4), 0.42 + _rng.randf_range(-0.08, 0.16), y + alto * 0.5), _mat.roccia, Vector3(0, _rng.randf_range(-0.22, 0.22), _rng.randf_range(-0.09, 0.09)) if oriz else Vector3(_rng.randf_range(-0.09, 0.09), _rng.randf_range(-0.22, 0.22), 0))
			x += lungo
		y += alto
		fila += 1
	for i in range(9):
		var k := _rng.randf_range(0.35, 0.7)
		_box(root, Vector3(k, k * 0.7, k), _pm(t, _rng.randf_range(-larg * 0.5, larg * 0.5), _rng.randf_range(0.85, 1.15), k * 0.3), _mat.muro, Vector3(0, _rng.randf() * 3.0, 0))
	for i in range(2):
		_box(root, _dm(t, larg * 1.25, 0.34, 0.1), _pm(t, 0, 0.86, 2.0), tavola, (Vector3(0, 0, 0.55 - i * 1.1) if oriz else Vector3(0.55 - i * 1.1, 0, 0)))
	# lo stendardo dell'ala, stinto e strappato; il disco senza luce; una lama di luce fredda dalla volta crollata
	for lato in [-1.0, 1.0]:
		_telo(root, _pm(t, lato * (larg * 0.5 + 1.9), 0.2, 2.9), 1.2, 3.0, col, _yaw_muro(t), true)
	_fasci.append([Transform3D(Basis().scaled(Vector3(3.2, float(_T.alt) + 3.0, 1)), _pm(t, 0, 1.6, (float(_T.alt) + 3.0) * 0.5)), Color(_T.fascio.r, _T.fascio.g, _T.fascio.b, 0.7)])
	_alone(_pm(t, 0, 1.6, 0.035), _T.fascio, 3.0, 0.4)
	if int(_T.stile) == 2:
		# nel giardino la strada chiusa è presa dai rovi: un groviglio scuro con qualche fiore sopra i massi
		for i in range(14):
			var fiore := i % 5 == 2
			var cr: Color = col.lerp(Color(1.0, 0.4, 0.7), 0.4) if fiore else Color(0.04, 0.11, 0.07)
			_cespi.append([Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3(1.5, 1.7, 1.1)), _pm(t, _rng.randf_range(-larg * 0.55, larg * 0.55), _rng.randf_range(0.7, 1.3), _rng.randf_range(0.0, 3.8))), Color(cr.r, cr.g, cr.b, 0.0), String(st.id)])


## Bocca di una trappola a tempo: una grata tonda nel pavimento con un filo di luce (il preavviso lo dà il server).
func _pericolo(tr: Dictionary) -> void:
	var p := Vector3(float(tr.x), 0, float(tr.z))
	var rg := float(tr.r)
	var st := _stanza_a(Vector2(p.x, p.z))
	var root := _radice(String(st.get("id", "resto")))
	var col: Color = _T.boss if int(_T.stile) == 0 else (Color(1.0, 0.45, 0.1) if int(_T.stile) == 1 else _colore_stanza(st))
	if _sale.pericolo(self, tr, root, col):
		return
	_cil(root, rg * 0.55, rg * 0.55, 0.05, p + Vector3(0, 0.025, 0), _mat.ferro, 14)
	_cil(root, rg * 0.42, rg * 0.42, 0.052, p + Vector3(0, 0.027, 0), _emissivo(col.darkened(0.65 if int(_T.stile) == 2 else 0.3), 0.55), 14)
	for k in range(4):
		_box(root, Vector3(rg * 1.1, 0.07, 0.1), p + Vector3(0, 0.04, 0), _mat.ferro, Vector3(0, k * PI * 0.25, 0))
	_alone(p + Vector3(0, 0.035, 0), col, rg, 0.3)
	if String(tr.id).begins_with("maglio"):
		# il maglio sospeso sopra la passerella
		_box(root, Vector3(1.8, 2.2, 1.8), p + Vector3(0, 6.4, 0), _mat.ferro)
		_cil(root, 0.3, 0.3, 4.0, p + Vector3(0, 9.4, 0), _mat.bronzo, 8)


func _mobile(porta: String, nodo: Node3D, chiuso: Vector3, aperto: Vector3, sparisce := false) -> void:
	if not _mobili.has(porta):
		_mobili[porta] = []
	(_mobili[porta] as Array).append({"nodo": nodo, "chiuso": chiuso, "aperto": aperto, "sparisce": sparisce})
	var aperta := int(porte.get(porta, 0)) == 1
	nodo.position = aperto if aperta else chiuso
	nodo.visible = not (aperta and sparisce)


func _porte_e_leve() -> void:
	for s in _stanze:
		if not s.has("porta"):
			continue
		var pid := String(s.porta)
		var r: Array = s.r
		var x1 := float(r[0])
		var z1 := float(r[1])
		var x2 := float(r[2])
		var z2 := float(r[3])
		var c := Vector3((x1 + x2) * 0.5, 0, (z1 + z2) * 0.5)
		var col := _colore_stanza(s)
		var n := Node3D.new()
		add_child(n)
		if String(s.tipo) == "ponte":
			# il ponte mobile: impalcato di ferro con le sponde; chiuso è sommerso nel lago, aperto emerge
			var lungo_z := (z2 - z1) >= (x2 - x1)
			var d := Vector3(x2 - x1, 0.5, z2 - z1)
			if not _sale.ponte(self, n, d, lungo_z, col):
				_box(n, d, Vector3(0, -0.27, 0), _mat.ferro)
				for lato in [-1.0, 1.0]:
					var off := Vector3(lato * (x2 - x1) * 0.5, 0, 0) if lungo_z else Vector3(0, 0, lato * (z2 - z1) * 0.5)
					_box(n, Vector3(0.1, 0.1, z2 - z1) if lungo_z else Vector3(x2 - x1, 0.1, 0.1), off + Vector3(0, 1.05, 0), _mat.ferro)
					var lung := (z2 - z1) if lungo_z else (x2 - x1)
					for k in range(int(lung / 3.0) + 1):
						var al := -lung * 0.5 + k * lung / int(lung / 3.0)
						_box(n, Vector3(0.12, 1.1, 0.12), off + (Vector3(0, 0.55, al) if lungo_z else Vector3(al, 0.55, 0)), _mat.ferro)
				Edifici.fondi(n)
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh_pavimento([x1 - c.x, z1 - c.z, x2 - c.x, z2 - c.z], 0.8, col, 0.0)
			mi.material_override = _mat.pav
			n.add_child(mi)
			_mobile(pid, n, c + Vector3(0, float(_T.fondo) - 0.55, 0), c)   # sommerso: dal lago spuntano solo le sponde
			# la catena che sbarra l'imbocco dal lato di terra finché il ponte è sotto
			for q in _stanze:
				if q == s or String(q.tipo) in ["ponte", "tesoro"]:
					continue
				var ov := _sovrapposizione(r, q.r)
				if ov.is_empty():
					continue
				var pc := Vector3((float(ov[0]) + float(ov[2])) * 0.5, 0, (float(ov[1]) + float(ov[3])) * 0.5)
				var sbarra := Node3D.new()
				add_child(sbarra)
				var larga := (x2 - x1) if lungo_z else (z2 - z1)
				if not _sale.sbarra(self, sbarra, larga, lungo_z, col):
					for y in [0.5, 1.0]:
						_box(sbarra, Vector3(larga - 0.4, 0.12, 0.12) if lungo_z else Vector3(0.12, 0.12, larga - 0.4), Vector3(0, y, 0), _mat.ferro)
					_box(sbarra, Vector3(0.8, 0.8, 0.08) if lungo_z else Vector3(0.08, 0.8, 0.8), Vector3(0, 0.9, 0), _emissivo(col, 2.2), Vector3(0, 0, PI * 0.25) if lungo_z else Vector3(PI * 0.25, 0, 0))
				_mobile(pid, sbarra, pc, pc + Vector3(0, -2.5, 0), true)
		else:
			# cancello a sbarre con il sigillo: aperto, scende nel pavimento
			var lungo_x := (x2 - x1) <= (z2 - z1)          # la stanza è un corridoio lungo z: il cancello è largo in x
			var larg := (x2 - x1) if lungo_x else (z2 - z1)
			if not _sale.cancello(self, n, larg, lungo_x, col):
				var nb := int(larg / 0.55)
				for k in range(nb + 1):
					var al := -larg * 0.5 + 0.25 + k * (larg - 0.5) / nb
					_cil(n, 0.07, 0.07, 4.5, Vector3(al, 2.25, 0) if lungo_x else Vector3(0, 2.25, al), _mat.ferro, 6)
					_cil(n, 0.0, 0.1, 0.3, Vector3(al, 4.65, 0) if lungo_x else Vector3(0, 4.65, al), _mat.bronzo, 6)
				for y in [0.5, 2.3, 4.1]:
					_box(n, Vector3(larg - 0.3, 0.16, 0.16) if lungo_x else Vector3(0.16, 0.16, larg - 0.3), Vector3(0, y, 0), _mat.ferro)
				_cil(n, 1.0, 1.0, 0.12, Vector3(0, 2.4, 0), _mat.bronzo, 24, Vector3(PI * 0.5, 0, 0) if lungo_x else Vector3(0, 0, PI * 0.5))
				_cil(n, 0.86, 0.86, 0.16, Vector3(0, 2.4, 0), _emblema(col, lungo_x), 24, Vector3(PI * 0.5, 0, 0) if lungo_x else Vector3(0, 0, PI * 0.5))
				Edifici.fondi(n)
			_mobile(pid, n, c, c + Vector3(0, -5.2, 0), true)
			_alone(c + Vector3(0, 0.03, 0), col, 3.0, 0.4)
	for l in composta.leve:
		var p := Vector3(float(l.x), 0, float(l.z))
		var root := _radice(String(_stanza_a(Vector2(p.x, p.z)).get("id", "resto")))
		var col2: Color = Color.html(String(pianta.ali[String(l.porta)].colore)) if pianta.ali.has(String(l.porta)) else (_T.boss as Color)
		if _sale.leva(self, l, p, root, col2):
			continue
		_box(root, Vector3(0.9, 0.35, 0.9), p + Vector3(0, 0.17, 0), _mat.ferro)
		_box(root, Vector3(0.3, 1.0, 0.5), p + Vector3(0, 0.8, 0), _mat.ferro)
		var asta := Node3D.new()
		add_child(asta)
		_box(asta, Vector3(0.1, 1.5, 0.1), Vector3(0, 0.75, 0), _mat.bronzo)
		_cil(asta, 0.16, 0.16, 0.3, Vector3(0, 1.5, 0), _emissivo(col2, 3.0), 8, Vector3(0, 0, PI * 0.5))
		asta.position = p + Vector3(0, 1.0, 0)
		asta.rotation.x = -0.7
		if not _mobili.has("__leva:" + String(l.porta)):
			_mobili["__leva:" + String(l.porta)] = []
		(_mobili["__leva:" + String(l.porta)] as Array).append(asta)
		_alone(p + Vector3(0, 0.03, 0), col2, 2.8, 0.5)
		_aloni_su.append([Transform3D(Basis().scaled(Vector3(2.6, 2.6, 2.6)), p + Vector3(0, 2.4, 0)), Color(col2.r, col2.g, col2.b, 0.3)])


func _tesoro_e_ritorni() -> void:
	# lo scrigno: chiuso finché il suo guardiano è in piedi, poi il coperchio si alza e l'oro brilla
	var T: Dictionary = composta.tesoro if composta.get("tesoro") is Dictionary else {}
	var p := Vector3(float(T.get("x", 0.0)), 0, float(T.get("z", 0.0)))
	var root: Node3D = null
	if not T.is_empty():
		root = _radice(String(_stanza_a(Vector2(p.x, p.z)).get("id", "resto")))
	if not T.is_empty() and not _sale.tesoro(self, p, root):
		var oro := Color(1.0, 0.8, 0.3)
		_box(root, Vector3(3.2, 0.3, 2.4), p + Vector3(0, 0.15, 0), _mat.muro)
		_box(root, Vector3(1.9, 0.9, 1.2), p + Vector3(0, 0.75, 0), _mat.legno)
		for lato in [-1.0, 1.0]:
			_box(root, Vector3(0.14, 0.94, 1.24), p + Vector3(lato * 0.7, 0.75, 0), _mat.oro)
			_box(root, Vector3(0.2, 0.2, 0.2), p + Vector3(lato * 0.9, 0.45, 0.66), _mat.oro)
		_box(root, Vector3(1.94, 0.12, 1.24), p + Vector3(0, 0.36, 0), _mat.oro)
		# offerte: mucchietti d'oro, ciotole e candele ai lati
		for i in range(7):
			var a := _rng.randf() * TAU
			var q := p + Vector3(cos(a) * _rng.randf_range(1.2, 2.3), 0, absf(sin(a)) * _rng.randf_range(0.5, 2.0) + 0.3)
			if i % 2 == 0:
				_cil(root, 0.05, 0.42, 0.3, q + Vector3(0, 0.15, 0), _mat.oro, 8)
			else:
				_cil(root, 0.34, 0.16, 0.2, q + Vector3(0, 0.1, 0), _mat.bronzo, 8)
				_fiamma(q + Vector3(0, 0.2, 0), oro, 0.4, 1.2)
		var coperchio := Node3D.new()
		add_child(coperchio)
		coperchio.position = p + Vector3(0, 1.2, -0.6)
		_box(coperchio, Vector3(1.96, 0.3, 1.26), Vector3(0, 0.15, 0.6), _mat.legno)
		_box(coperchio, Vector3(2.0, 0.1, 0.16), Vector3(0, 0.32, 0.6), _mat.bronzo)
		_box(coperchio, Vector3(0.3, 0.34, 0.1), Vector3(0, 0.1, 1.24), _mat.oro)
		_mobili["__scrigno"] = [{"nodo": coperchio, "chiuso": Vector3.ZERO, "aperto": Vector3(-1.25, 0, 0)}]
		var luce_oro := Node3D.new()
		add_child(luce_oro)
		_box(luce_oro, Vector3(1.7, 0.2, 1.0), p + Vector3(0, 1.15, 0), _emissivo(oro, 4.0))
		var l := OmniLight3D.new()
		l.light_color = oro
		l.light_energy = 5.0
		l.omni_range = 9.0
		l.position = p + Vector3(0, 2.0, 0.5)
		luce_oro.add_child(l)
		luce_oro.visible = false
		_accesi["tes"] = [luce_oro]
		_alone(p + Vector3(0, 0.03, 0.4), oro, 3.2, 0.4)
	# i Bracieri del Ritorno: spenti finché il gruppo non ci arriva
	for rt in composta.ritorni:
		var p2 := Vector3(float(rt.x), 0, float(rt.z))
		if _stanza_a(Vector2(p2.x, p2.z)).is_empty():
			continue
		var root2 := _radice(String(_stanza_a(Vector2(p2.x, p2.z)).get("id", "resto")))
		if _sale.ritorno(self, rt, p2, root2):
			continue
		_cil(root2, 0.5, 0.65, 0.3, p2 + Vector3(0, 0.15, 0), _mat.muro, 10)
		for k in range(3):
			var a := k * TAU / 3.0
			_box(root2, Vector3(0.1, 1.2, 0.1), p2 + Vector3(cos(a) * 0.32, 0.8, sin(a) * 0.32), _mat.ferro, Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25))
		_cil(root2, 0.72, 0.3, 0.42, p2 + Vector3(0, 1.5, 0), _mat.bronzo, 12)
		var acceso := Node3D.new()
		add_child(acceso)
		var col := Color(0.45, 0.85, 1.0)
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		_multi(q, _luce_mat(0, true, 1.3), [[Transform3D(Basis().scaled(Vector3(1.5, 2.1, 1.5)), p2 + Vector3(0, 2.7, 0)), col]], acceso)
		_multi(q, _luce_mat(1, false, 1.0), [[Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(9, 9, 9)), p2 + Vector3(0, 0.04, 0)), Color(col.r, col.g, col.b, 0.5)]], acceso)
		var fl := OmniLight3D.new()
		fl.light_color = col
		fl.light_energy = 5.0
		fl.omni_range = 11.0
		fl.position = p2 + Vector3(0, 2.4, 0)
		acceso.add_child(fl)
		_box(acceso, Vector3(0.7, 0.08, 0.7), p2 + Vector3(0, 1.72, 0), _emissivo(col, 4.0))
		acceso.visible = false
		_accesi["rit:" + String(rt.id)] = [acceso]


# ------------------------------------------------------------------ luci finte in MultiMesh
func _multi(mesh: Mesh, mat: Material, voci: Array, genitore: Node3D = null, vista := 0.0) -> void:
	if voci.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, voci[i][0])
		mm.set_instance_color(i, voci[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vista > 0.0:
		mi.visibility_range_end = vista
	(genitore if genitore != null else self).add_child(mi)


func _multimesh() -> void:
	var quadrato := QuadMesh.new()
	quadrato.size = Vector2(1, 1)
	_multi(quadrato, _luce_mat(0, true, 1.0), _fiamme)
	_multi(quadrato, _luce_mat(1, false, 1.0), _aloni)
	_multi(quadrato, _luce_mat(1, true, 1.0), _aloni_su)
	_multi(quadrato, _luce_mat(2, true, 0.5), _fasci)
	var steso := PlaneMesh.new()
	steso.size = Vector2(1, 1)
	steso.subdivide_width = 5
	steso.subdivide_depth = 5
	if Impostazioni.qualita < 1 or all_aperto(id_prova):
		_multi(steso, _luce_mat(3, false, 1.0), _nebbie)         # la nebbia finta: dove c'è quella vera non serve
	var lume := CylinderMesh.new()
	lume.top_radius = 0.38
	lume.bottom_radius = 0.38
	lume.height = 1.0
	lume.radial_segments = 6
	lume.rings = 1
	lume.cap_top = false
	lume.cap_bottom = false
	var ml := ShaderMaterial.new()
	ml.shader = preload("res://shader/prova_lanterna.gdshader")
	_per_stanza(lume, ml, _lanterne)
	var filo := BoxMesh.new()
	filo.size = Vector3(1, 1, 1)
	var mf := StandardMaterial3D.new()
	mf.vertex_color_use_as_albedo = true
	mf.albedo_color = Color(0.3, 0.3, 0.3)
	mf.roughness = 0.7
	mf.metallic = 0.4
	_per_stanza(filo, mf, _fili)
	if not _cespi.is_empty():
		var mc := ShaderMaterial.new()
		mc.shader = preload("res://shader/tenebra_fungo.gdshader")
		_per_stanza(Tenebra.mesh_cespo(), mc, _cespi)


## Un MultiMesh per stanza (voci = [trasformazione, colore, stanza]).
func _per_stanza(mesh: Mesh, mat: Material, voci: Array) -> void:
	var gruppi := {}
	for v in voci:
		var k := String(v[2]) if (v as Array).size() > 2 else "resto"
		if not gruppi.has(k):
			gruppi[k] = []
		(gruppi[k] as Array).append(v)
	for k in gruppi:
		_multi(mesh, mat, gruppi[k], null, VISTA + 30.0)


## Il renderer leggero regge poche luci insieme: restano accese solo quelle vicine alla visuale.
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var qui := cam.global_position
	if _pulviscolo != null:
		# attorno a dove si guarda (la visuale sta in alto e indietro), alla quota della gente
		var avanti := -cam.global_transform.basis.z
		var sotto := qui + Vector3(avanti.x, 0, avanti.z).normalized() * 9.0
		_pulviscolo.global_position = Vector3(sotto.x, global_position.y + _pulviscolo_y, sotto.z)
	for l: OmniLight3D in _luci:
		l.visible = l.global_position.distance_squared_to(qui) < 46.0 * 46.0
	# la leva resta tirata quando la sua porta è aperta
	for k in _mobili:
		if String(k).begins_with("__leva:"):
			var aperta := int(porte.get(String(k).substr(7), 0)) == 1
			for a in _mobili[k]:
				(a as Node3D).rotation.x = lerpf((a as Node3D).rotation.x, 0.7 if aperta else -0.7, minf(1.0, _dt * 4.0))


# ------------------------------------------------------------------ il giardino (stile 2)
## Muro del giardino: zoccolo di pietra e siepe (la disegna prova_muro), pilastri di pietra con un lume in cima.
func _muro_giardino(t: Dictionary) -> void:
	var H: float = _T.alt
	var root: Node3D = t.root
	var L: float = t.lung
	var st: Dictionary = t.stanza
	var col := _colore_stanza(st).lerp(_T.lume, 0.35)
	_telai.append(t)
	if _sale.muro(self, t):
		return
	_box(root, _dm(t, L + 0.9, H, 0.9), _pm(t, 0, -0.3, H * 0.5), _mat.muro)
	_box(root, _dm(t, L + 0.9, 1.12, 1.14), _pm(t, 0, -0.3, 0.56), _mat.muro)
	_box(root, _dm(t, L + 0.9, 0.14, 1.26), _pm(t, 0, -0.28, 1.17), _mat.pietra)
	if L < 4.0:
		return
	var q := maxi(1, int(round(L / 7.0)))
	var passo_c := (L - 0.8) / q
	for k in range(q + 1):
		var al := -L * 0.5 + 0.4 + passo_c * k
		_box(root, _dm(t, 0.86, H + 0.35, 0.5), _pm(t, al, 0.2, (H + 0.35) * 0.5), _mat.pietra)
		_box(root, _dm(t, 1.1, 0.22, 0.74), _pm(t, al, 0.2, H + 0.42), _mat.pietra)
		_lanterne.append([Transform3D(Basis().scaled(Vector3(0.42, 0.6, 0.42)), _pm(t, al, 0.2, H + 0.86)), Color(col.r, col.g, col.b, 1.0)])
		_aloni_su.append([Transform3D(Basis().scaled(Vector3(2.4, 2.4, 2.4)), _pm(t, al, 0.2, H + 0.86)), Color(col.r, col.g, col.b, 0.22)])
	for k in range(q):
		_campata_giardino(t, -L * 0.5 + 0.4 + passo_c * (k + 0.5), passo_c, k)


## Fra due pilastri del giardino: cespi di fiori ai piedi della siepe e ciò che dice l'ala (funghi nel bosco, lanterne
## di carta fra i glicini, lapidi e ceri nel campo, statue muschiose e lanterne di pietra nelle sale comuni).
func _campata_giardino(t: Dictionary, al: float, larga: float, k: int) -> void:
	var st: Dictionary = t.stanza
	var root: Node3D = t.root
	var tipo := String(st.get("tipo", ""))
	var chiave := _chiave_tema(st)
	var col := _colore_stanza(st)
	if larga < 3.0:
		return
	var tinte: Array[Color] = [col, col.lerp(Color(1.0, 0.5, 0.85), 0.5), col.lerp(Color(0.6, 0.6, 1.0), 0.5)]
	if chiave != "ovest" and chiave != "tesoro":
		for i in range(3):
			var x := al + (i - 1) * larga * 0.27 + _rng.randf_range(-0.3, 0.3)
			var sc := _rng.randf_range(0.7, 1.1)
			_cespi.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(sc, sc * 0.9, sc)), _pm(t, x, 0.5, 0.0)), Color(tinte[i].r, tinte[i].g, tinte[i].b, 0.5 if i == 1 else 0.0)])
	match chiave:
		"ovest":
			for i in range(3):
				var grande := i == 1 and k % 2 == 0
				_fungo(root, _pm(t, al + (i - 1) * larga * 0.3 + _rng.randf_range(-0.4, 0.4), _rng.randf_range(0.45, 0.8), 0.0), _rng.randf_range(0.45, 0.8) * (1.7 if grande else 1.0), tinte[(i + k) % 3])
		"centro":
			if k % 2 == 0:
				_lanterne.append([Transform3D(Basis().scaled(Vector3(0.4, 0.56, 0.4)), _pm(t, al, 0.55, 3.2)), Color(col.r, col.g, col.b, 1.0)])
				_fili.append([Transform3D(Basis().scaled(Vector3(0.015, 2.4, 0.015)), _pm(t, al, 0.55, 4.6)), Color(0.2, 0.18, 0.2)])
				_alone(_pm(t, al, 0.7, 0.03), col, 2.4, 0.25)
		"est":
			if k % 2 == 0:
				_lapide(root, _pm(t, al, 0.45, 0.0), _yaw_muro(t) + _rng.randf_range(-0.2, 0.2), _rng.randf_range(0.85, 1.15))
				_fiamma(_pm(t, al + 0.75, 0.5, 0.1), col, 0.42, 1.4)
		"tesoro":
			# vasi di fiori di vetro: steli e corolle che fanno luce
			for i in range(2):
				var pv := _pm(t, al + (i - 0.5) * larga * 0.4, 0.5, 0.0)
				_cil(root, 0.34, 0.24, 0.5, pv + Vector3(0, 0.25, 0), _mat.pietra, 8)
				_cespi.append([Transform3D(Basis(Vector3.UP, float(i + k)).scaled(Vector3(0.8, 1.5, 0.8)), pv + Vector3(0, 0.45, 0)), Color(0.5, 0.9, 1.0, 1.0)])
		_:
			if tipo == "boss":
				if k % 2 == 0:
					_cil(root, 0.2, 0.26, 2.0, _pm(t, al, 0.5, 1.0), _mat.pietra, 6)
					_cil(root, 0.5, 0.2, 0.36, _pm(t, al, 0.5, 2.15), _mat.pietra, 8)
					_fiamma(_pm(t, al, 0.5, 2.3), _T.boss, 1.3, 3.4)
			elif tipo in ["corridoio", "cancello"]:
				if k % 2 == 0:
					_lanterna_pietra(root, _pm(t, al, 0.5, 0.0), col)
			elif k % 2 == 0:
				# una statua da giardino sul piedistallo
				_box(root, _dm(t, 1.0, 0.7, 0.8), _pm(t, al, 0.42, 0.35), _mat.pietra)
				var sta := _statua(1.9, false, _T.lume)
				sta.position = _pm(t, al, 0.42, 0.7)
				sta.rotation.y = _yaw_muro(t)
				sta.scale = Vector3(1, 1, 0.9)
				root.add_child(sta)
				_ceri(_pm(t, al, 0.62, 0.7), (_pm(t, al + 1.0, 0.62, 0.7) - _pm(t, al, 0.62, 0.7)).normalized(), 2, 0.41, _T.lume)
			else:
				_lanterna_pietra(root, _pm(t, al, 0.5, 0.0), col)


## Fungo: gambo chiaro e cappello a cupola che fa un po' di luce, lamelle accese sotto (s = 1 è alto poco più di un metro).
func _fungo(root: Node3D, pos: Vector3, s: float, col: Color) -> void:
	_cil(root, 0.08 * s, 0.14 * s, 1.1 * s, pos + Vector3(0, 0.55 * s, 0), _mat.gambo, 7)
	var cap := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = 0.7 * s
	sf.height = 0.7 * s
	sf.is_hemisphere = true
	sf.radial_segments = 14 if s > 1.6 else 9
	sf.rings = 5 if s > 1.6 else 3
	cap.mesh = sf
	cap.material_override = _emissivo(col.darkened(0.3), 0.45)
	cap.position = pos + Vector3(0, 1.06 * s, 0)
	cap.scale = Vector3(1.0, 0.62, 1.0)
	root.add_child(cap)
	_cil(root, 0.64 * s, 0.56 * s, 0.04 * s, pos + Vector3(0, 1.05 * s, 0), _emissivo(col, 1.8), 12)
	if s > 1.6:
		# le macchie chiare del cappello dei grandi
		for i in range(5):
			var a := i * TAU / 5.0 + pos.x
			var q := Vector3(cos(a) * 0.42 * s, 1.06 * s + 0.3 * s, sin(a) * 0.42 * s)
			_cil(root, 0.09 * s, 0.11 * s, 0.03 * s, pos + q, _emissivo(col.lightened(0.5), 1.4), 7, Vector3(sin(a) * -0.75, 0, cos(a) * 0.75))
	_alone(Vector3(pos.x, 0.03, pos.z), col, 1.2 * s + 0.4, 0.3)


func _lapide(root: Node3D, pos: Vector3, yaw: float, s: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation = Vector3(_rng.randf_range(-0.1, 0.1), yaw, _rng.randf_range(-0.1, 0.1))
	root.add_child(n)
	_box(n, Vector3(0.8, 1.1, 0.22) * s, Vector3(0, 0.55, 0) * s, _mat.pietra)
	_cil(n, 0.4 * s, 0.4 * s, 0.22 * s, Vector3(0, 1.1, 0) * s, _mat.pietra, 10, Vector3(PI * 0.5, 0, 0))
	_box(n, Vector3(1.0, 0.16, 0.5) * s, Vector3(0, 0.08, 0) * s, _mat.pietra)


func _lanterna_pietra(root: Node3D, pos: Vector3, col: Color) -> void:
	_box(root, Vector3(0.6, 0.2, 0.6), pos + Vector3(0, 0.1, 0), _mat.pietra)
	_cil(root, 0.12, 0.17, 1.1, pos + Vector3(0, 0.75, 0), _mat.pietra, 6)
	_box(root, Vector3(0.52, 0.1, 0.52), pos + Vector3(0, 1.35, 0), _mat.pietra)
	_box(root, Vector3(0.34, 0.36, 0.34), pos + Vector3(0, 1.58, 0), _emissivo(col, 2.4))
	_cil(root, 0.0, 0.46, 0.34, pos + Vector3(0, 1.93, 0), _mat.pietra, 4, Vector3(0, PI * 0.25, 0))
	_alone(Vector3(pos.x, 0.03, pos.z), col, 2.0, 0.28)
	_aloni_su.append([Transform3D(Basis().scaled(Vector3(1.6, 1.6, 1.6)), pos + Vector3(0, 1.58, 0)), Color(col.r, col.g, col.b, 0.22)])


## Gli ostacoli del giardino. Vero se la forma è stata costruita qui.
func _ostacolo_giardino(forma: String, p: Vector3, rg: float, root: Node3D, col: Color) -> bool:
	match forma:
		"pilastro":
			# pilastro della pergola: fusto di pietra, travi di legno in cima, glicini che pendono, una lanterna
			_cil(root, rg * 1.05, rg * 1.1, 0.5, p + Vector3(0, 0.25, 0), _mat.pietra, 8)
			_cil(root, rg * 0.72, rg * 0.82, 3.9, p + Vector3(0, 2.45, 0), _mat.pietra, 8)
			_box(root, Vector3(rg * 2.2, 0.3, rg * 2.2), p + Vector3(0, 4.5, 0), _mat.pietra)
			for a in [0.0, PI * 0.5]:
				_box(root, Vector3(4.6, 0.22, 0.22), p + Vector3(0, 4.78, 0), _mat.legno, Vector3(0, float(a), 0))
			for i in range(5):
				var an := i * TAU / 5.0
				_cespi.append([Transform3D(Basis(Vector3.UP, an).scaled(Vector3(1.2, 1.5, 1.2)), p + Vector3(cos(an) * 1.1, 4.4 - 0.5 * float(i % 2), sin(an) * 1.1)), Color(0.72, 0.5, 1.0, 0.45 if i % 2 == 0 else 0.0)])
			_lanterne.append([Transform3D(Basis().scaled(Vector3(0.34, 0.48, 0.34)), p + Vector3(rg + 0.25, 3.0, 0)), Color(col.r, col.g, col.b, 1.0)])
			_alone(p + Vector3(0, 0.03, 0), col, rg + 2.4, 0.28)
		"colonna":
			# colonna spezzata: ognuna a un'altezza diversa, un rocchio caduto ai piedi, l'edera che sale
			var alta := _rng.randf_range(3.0, 6.4)
			_cil(root, rg * 1.08, rg * 1.14, 0.5, p + Vector3(0, 0.25, 0), _mat.pietra, 12)
			_cil(root, rg * 0.8, rg * 0.9, alta, p + Vector3(0, 0.5 + alta * 0.5, 0), _mat.pietra, 12)
			_cil(root, rg * 0.55, rg * 0.8, 0.5, p + Vector3(rg * 0.12, 0.6 + alta, 0), _mat.pietra, 7, Vector3(0.22, _rng.randf() * 3.0, 0.16))
			var an2 := _rng.randf() * TAU
			_cil(root, rg * 0.8, rg * 0.8, 1.1, p + Vector3(cos(an2) * (rg + 1.0), rg * 0.8, sin(an2) * (rg + 1.0)), _mat.pietra, 10, Vector3(PI * 0.5, an2, 0))
			for i in range(3):
				_cespi.append([Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3(1.0, 1.6, 1.0)), p + Vector3(cos(i * 2.1) * rg * 0.8, 0.3 + i * 0.9, sin(i * 2.1) * rg * 0.8)), Color(0.07, 0.24, 0.12, 0.0)])
			_alone(p + Vector3(0, 0.03, 0), col, rg + 2.2, 0.2)
		"fontana":
			# la Fonte Lunare: vasca tonda, acqua accesa, stelo con la coppa, una colonna di luce
			var acqua := Color(0.3, 0.62, 1.0)
			_cil(root, rg * 1.12, rg * 1.2, 0.2, p + Vector3(0, 0.1, 0), _mat.pietra, 20)
			_cil(root, rg * 0.98, rg * 1.04, 0.62, p + Vector3(0, 0.5, 0), _mat.pietra, 20)
			_cil(root, rg * 0.84, rg * 0.84, 0.06, p + Vector3(0, 0.8, 0), _emissivo(acqua, 2.6), 20)
			_cil(root, 0.3, 0.45, 1.3, p + Vector3(0, 1.3, 0), _mat.pietra, 8)
			_cil(root, 1.0, 0.36, 0.3, p + Vector3(0, 2.05, 0), _mat.pietra, 12)
			_cil(root, 0.86, 0.86, 0.05, p + Vector3(0, 2.2, 0), _emissivo(acqua.lightened(0.3), 3.2), 12)
			_fasci.append([Transform3D(Basis().scaled(Vector3(1.5, 11.0, 1)), p + Vector3(0, 7.6, 0)), Color(0.45, 0.7, 1.0, 0.75)])
			_aloni_su.append([Transform3D(Basis().scaled(Vector3(7.0, 6.0, 7.0)), p + Vector3(0, 2.2, 0)), Color(0.35, 0.6, 1.0, 0.3)])
			_alone(p + Vector3(0, 0.035, 0), acqua, rg + 5.0, 0.4)
			_luce(p + Vector3(0, 3.0, 0), acqua, 3.6, 18.0)
		"lanterna":
			_lanterna_pietra(root, p, col)
		"fungo":
			# fungo gigante, con due piccoli ai piedi
			var cf := col.lerp(Color(0.35, 0.55, 1.0), 0.3 * float(int(p.x + p.z) % 3))
			_fungo(root, p, 2.1 * rg / 1.4, cf)             # non più alto di tre metri: sopra coprirebbe la visuale
			for i in range(2):
				var af := _rng.randf() * TAU
				_fungo(root, p + Vector3(cos(af) * (rg + 0.2), 0, sin(af) * (rg + 0.2)), _rng.randf_range(0.5, 0.9), col)
			_aloni_su.append([Transform3D(Basis().scaled(Vector3(5.0, 5.0, 5.0)), p + Vector3(0, 2.5, 0)), Color(cf.r, cf.g, cf.b, 0.2)])
			_alone(p + Vector3(0, 0.035, 0), cf, rg + 3.2, 0.4)
		"aiuola":
			# aiuola tonda col cordolo di pietra: rose scure e qualche fiore acceso
			_cil(root, rg, rg + 0.08, 0.45, p + Vector3(0, 0.22, 0), _mat.pietra, 14)
			_cil(root, rg - 0.2, rg - 0.2, 0.05, p + Vector3(0, 0.46, 0), Edifici.mat(Color(0.05, 0.04, 0.04), 1.0), 14)
			for i in range(6):
				var aa := i * TAU / 6.0 + p.x
				var rr := (rg - 0.75) * (0.0 if i == 0 else 1.0)
				var rosa := i % 2 == 0
				var cr: Color = col.lerp(Color(1.0, 0.25, 0.5), 0.55) if rosa else Color(0.05, 0.16, 0.09)
				_cespi.append([Transform3D(Basis(Vector3.UP, aa).scaled(Vector3(1.0, 1.5 if i == 0 else 1.1, 1.0)), p + Vector3(cos(aa) * rr, 0.4, sin(aa) * rr)), Color(cr.r, cr.g, cr.b, 0.5 if rosa else 0.0)])
			_alone(p + Vector3(0, 0.03, 0), col, rg + 1.4, 0.2)
		"lapide":
			_lapide(root, p, _rng.randf_range(-0.3, 0.3), 1.45)
			_box(root, Vector3(1.3, 0.14, 2.2), p + Vector3(0, 0.07, 1.25), Edifici.mat(Color(0.08, 0.07, 0.07), 1.0))
			if int(p.x) % 2 == 0:
				_fiamma(p + Vector3(0.75, 0.05, 0.3), col, 0.45, 1.5)
		"albero":
			# albero secco: tronco storto e rami nudi
			_cil(root, 0.34, 0.62, 3.6, p + Vector3(0, 1.8, 0), _mat.radice, 8)
			for q in [[0.9, 0.5, 2.8], [-0.8, 2.4, 2.4], [0.6, 4.1, 2.1], [-0.5, 5.5, 1.6], [0.25, 1.4, 2.2]]:
				var ramo := _cil(root, 0.04, 0.17, float(q[2]), p + Vector3(0, 3.6, 0), _mat.radice, 6)
				ramo.rotation = Vector3(0, float(q[1]), float(q[0]))
				ramo.position += Basis.from_euler(ramo.rotation) * Vector3(0, float(q[2]) * 0.45, 0)
			_lanterne.append([Transform3D(Basis().scaled(Vector3(0.3, 0.42, 0.3)), p + Vector3(1.1, 3.3, 0.5)), Color(col.r, col.g, col.b, 0.95)])
			_alone(p + Vector3(0, 0.03, 0), col, 3.0, 0.22)
		"altare":
			_box(root, Vector3(3.2, 0.3, 2.2), p + Vector3(0, 0.15, 0), _mat.pietra)
			_box(root, Vector3(2.5, 0.9, 1.4), p + Vector3(0, 0.75, 0), _mat.pietra)
			_box(root, Vector3(2.8, 0.16, 1.7), p + Vector3(0, 1.28, 0), _mat.pietra)
			_box(root, Vector3(1.5, 0.05, 0.9), p + Vector3(0, 1.38, 0), _emissivo(col, 1.0))
			for lato in [-1.0, 1.0]:
				_fiamma(p + Vector3(lato * 1.05, 1.36, 0), col, 0.5, 0.0)
			_alone(p + Vector3(0, 0.03, 1.6), col, 3.2, 0.3)
		_:
			return false
	return true


## La Terrazza dell'Eclissi: gradoni, la Porta della Luna (un grande anello di pietra col disco acceso, a falce),
## due bracieri d'argento, un giro di lumi sospesi sopra il centro, un raggio di luna dove aspetta la Dama.
func _boss_giardino(s: Dictionary, root: Node3D) -> void:
	var r: Array = s.r
	var cx := (float(r[0]) + float(r[2])) * 0.5
	var z2 := float(r[3])
	var boss: Dictionary = composta.boss
	var col: Color = _T.boss
	for k in range(3):
		_box(root, Vector3(22.0 - k * 4.0, 0.36, 7.4 - k * 1.7), Vector3(cx, 0.18 + k * 0.36, z2 - 4.1 + k * 0.6), _mat.pietra)
	var anello := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 4.4
	tor.outer_radius = 5.5
	tor.rings = 30
	tor.ring_segments = 8
	anello.mesh = tor
	anello.material_override = _mat.pietra
	anello.position = Vector3(cx, 6.9, z2 - 2.3)
	anello.rotation.x = PI * 0.5
	root.add_child(anello)
	for lato in [-1.0, 1.0]:
		_box(root, Vector3(1.6, 2.4, 1.5), Vector3(cx + lato * 4.6, 2.2, z2 - 2.3), _mat.pietra)
	# la luna dentro la porta: il disco chiaro e, davanti, l'ombra che la riduce a una falce
	var faccia := Vector3(PI * 0.5, 0, 0)
	_cil(root, 4.45, 4.45, 0.08, Vector3(cx, 6.9, z2 - 2.1), _emissivo(Color(0.84, 0.9, 1.0), 1.5), 30, faccia)
	_cil(root, 4.1, 4.1, 0.1, Vector3(cx + 1.7, 7.3, z2 - 2.2), _mat.buio, 30, faccia)
	_aloni_su.append([Transform3D(Basis().scaled(Vector3(22.0, 22.0, 22.0)), Vector3(cx, 6.9, z2 - 2.6)), Color(col.r, col.g, col.b, 0.3)])
	_luce(Vector3(cx, 5.5, z2 - 6.5), Color(0.8, 0.86, 1.0), 6.0, 18.0)
	for lato in [-1.0, 1.0]:
		_cil(root, 0.5, 0.7, 0.8, Vector3(cx + lato * 8.2, 0.8, z2 - 4.8), _mat.pietra, 10)
		_cil(root, 0.95, 0.5, 0.7, Vector3(cx + lato * 8.2, 1.55, z2 - 4.8), Edifici.mat(Color(0.72, 0.76, 0.86), 0.3, 0.8), 10)
		_fiamma(Vector3(cx + lato * 8.2, 1.85, z2 - 4.8), col, 2.6, 6.0)
	for k in range(18):
		var a := TAU * k / 18.0
		var p := Vector3(float(boss.x) + cos(a) * 10.5, 5.2 + sin(a * 3.0) * 0.5, float(boss.z) + sin(a) * 10.5)
		_lanterne.append([Transform3D(Basis().scaled(Vector3(0.42, 0.6, 0.42)), p), Color(col.r, col.g, col.b, 1.0)])
	_fasci.append([Transform3D(Basis().scaled(Vector3(7.0, 18.0, 1)), Vector3(float(boss.x), 9.0, float(boss.z))), Color(0.7, 0.78, 1.0, 0.4)])
	_alone(Vector3(float(boss.x), 0.035, float(boss.z)), Color(0.7, 0.78, 1.0), 7.0, 0.3)


## All'aperto: fuori dalle siepi un prato scuro e un bosco fitto di pini (un MultiMesh), così sopra i muri e oltre
## lo stagno non c'è il vuoto ma una quinta di alberi sotto il cielo.
func _fuori_giardino() -> void:
	var mn: Array = composta.boundsMin
	var mx: Array = composta.boundsMax
	var bordo := 34.0
	var x1 := float(mn[0]) - bordo
	var z1 := float(mn[1]) - bordo
	var x2 := float(mx[0]) + bordo
	var z2 := float(mx[1]) + bordo
	var rett: Array = []
	for st in _stanze:
		rett.append(st.r)
	# il suolo: riquadri di 4 m, saltando quelli che toccano uno stagno
	var passo := 4.0
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var ii := PackedInt32Array()
	var x := floorf(x1 / passo) * passo
	while x < x2:
		var z := floorf(z1 / passo) * passo
		while z < z2:
			var salta := false
			for v in composta.vuoti:
				if x < float(v[2]) and x + passo > float(v[0]) and z < float(v[3]) and z + passo > float(v[1]):
					salta = true
			if not salta:
				var b := vv.size()
				vv.append_array([Vector3(x, -0.06, z), Vector3(x + passo, -0.06, z), Vector3(x + passo, -0.06, z + passo), Vector3(x, -0.06, z + passo)])
				nn.append_array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
				ii.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
			z += passo
		x += passo
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vv
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = ii
	var suolo := ArrayMesh.new()
	suolo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var ms := MeshInstance3D.new()
	ms.mesh = suolo
	ms.material_override = Edifici.mat(Color(0.03, 0.075, 0.06), 1.0)
	ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ms)
	# il pino: tronco e tre palchi in una mesh sola
	var stp := SurfaceTool.new()
	stp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.12
	tronco.bottom_radius = 0.3
	tronco.height = 3.0
	tronco.radial_segments = 5
	tronco.rings = 0
	stp.append_from(tronco, 0, Transform3D(Basis(), Vector3(0, 1.5, 0)))
	for k in range(3):
		var cono := CylinderMesh.new()
		cono.top_radius = 0.0
		cono.bottom_radius = 2.3 - k * 0.6
		cono.height = 3.4 - k * 0.4
		cono.radial_segments = 7
		cono.rings = 0
		stp.append_from(cono, 0, Transform3D(Basis(Vector3.UP, k * 0.5), Vector3(0, 3.4 + k * 2.1, 0)))
	var pino := stp.commit()
	var voci: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id_prova) + 77
	for i in range(1500):
		var q := Vector2(rng.randf_range(x1, x2), rng.randf_range(z1, z2))
		var vicino := 1e9
		for rr in rett + composta.vuoti:
			var dx := maxf(maxf(float(rr[0]) - q.x, q.x - float(rr[2])), 0.0)
			var dz := maxf(maxf(float(rr[1]) - q.y, q.y - float(rr[3])), 0.0)
			vicino = minf(vicino, Vector2(dx, dz).length())
		if vicino < 2.6 or vicino > 30.0:
			continue
		var sc := rng.randf_range(0.8, 1.5) * (1.0 + 0.25 * clampf(vicino / 30.0, 0.0, 1.0))
		var verde := Color(0.03, 0.10, 0.09).lerp(Color(0.05, 0.16, 0.16), rng.randf())
		voci.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.25), sc)), Vector3(q.x, -0.1, q.y)), verde])
	var mp := StandardMaterial3D.new()
	mp.vertex_color_use_as_albedo = true
	mp.roughness = 1.0
	_multi(pino, mp, voci, null, 150.0)


## Il «Fiore di Luna» che la Dama fa sbocciare a metà scontro (lo usa Entita per il mostro `fiore_luna`): un bocciolo
## alto su uno stelo, petali chiari che fanno luce.
static func fiore_luna(scala: float) -> Personaggio:
	var p := Personaggio.new()
	var k := 2.0 * scala
	var stelo := Edifici.mat(Color(0.1, 0.3, 0.2), 0.8)
	var petalo := Edifici.mat(Color(0.72, 0.8, 1.0), 0.4, 0.0, 2.2)
	var cuore := Edifici.mat(Color(1.0, 0.8, 1.0), 0.4, 0.0, 4.0)
	Edifici.cilindro(0.1 * k, 0.16 * k, 1.5 * k, Vector3(0, 0.75, 0) * k, stelo, p, 6)
	for i in range(3):
		var foglia := Edifici.cilindro(0.0, 0.3 * k, 0.9 * k, Vector3(0, 0.25 * k, 0), stelo, p, 4)
		foglia.rotation = Vector3(0, i * TAU / 3.0, 1.15)
		foglia.position += Basis.from_euler(foglia.rotation) * Vector3(0, 0.45 * k, 0)
	for i in range(6):
		var pe := Edifici.cilindro(0.0, 0.26 * k, 1.0 * k, Vector3(0, 1.5 * k, 0), petalo, p, 5)
		pe.rotation = Vector3(0, i * TAU / 6.0, 0.62)
		pe.position += Basis.from_euler(pe.rotation) * Vector3(0, 0.5 * k, 0)
	var sf := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3 * k
	sm.height = 0.6 * k
	sm.radial_segments = 10
	sm.rings = 5
	sf.mesh = sm
	sf.material_override = cuore
	sf.position = Vector3(0, 1.75 * k, 0)
	p.add_child(sf)
	p.altezza = 2.6 * k + 0.3
	return p


# ------------------------------------------------------------------ la mappa della Prova (minimappa e mappa grande)
## Le strade della Prova per chi le racconta (la mappa grande): [{ nome, nota, colore, forze, aperta }], prima le ali.
func strade() -> Array:
	var per_ala := {}
	for b in composta.packs:
		var n := 0.0
		for m in b.mobs:
			n += float(composta.forces.get(String(m), 0))
		var k := String(b.get("ala", "tronco"))
		per_ala[k] = float(per_ala.get(k, 0.0)) + n
	var out: Array = []
	for ala in pianta.ali:
		var A: Dictionary = pianta.ali[ala]
		out.append({"nome": String(A.nome), "nota": String(A.nota), "colore": Color.html(String(A.colore)), "forze": int(per_ala.get(ala, 0.0)), "aperta": per_ala.has(ala)})
	out.append({"nome": "Sale comuni", "nota": "", "colore": Color(0.62, 0.65, 0.78), "forze": int(per_ala.get("tronco", 0.0)), "aperta": true})
	if per_ala.has("tesoro"):
		out.append({"nome": "Tesoro, se si vuole", "nota": "", "colore": Color(1.0, 0.82, 0.30), "forze": int(per_ala.tesoro), "aperta": true})
	return out


## Disegna la pianta nel rettangolo dato: stanze nel colore della loro ala, vuoti, porte chiuse, ali franate, boss,
## tesoro, braciere, la propria posizione e quella dei compagni. `io` in coordinate del mondo. `grande` = con i nomi delle sale.
func disegna_pianta(ci: CanvasItem, rett: Rect2, io: Vector3, rot: float, grande := false, _forze := -1.0) -> void:
	var b1: Array = composta.boundsMin
	var b2: Array = composta.boundsMax
	var lx := float(b2[0]) - float(b1[0])
	var lz := float(b2[1]) - float(b1[1])
	var sc := minf(rett.size.x / lx, rett.size.y / lz)
	var o := rett.position + (rett.size - Vector2(lx, lz) * sc) * 0.5
	var rid := ci.get_canvas_item()
	var su := func(x: float, z: float) -> Vector2: return o + Vector2(float(b2[0]) - x, float(b2[1]) - z) * sc     # nord (il boss) in alto, come si guarda entrando
	var rr := func(r: Array) -> Rect2:
		var a: Vector2 = su.call(float(r[2]), float(r[3]))
		var b: Vector2 = su.call(float(r[0]), float(r[1]))
		return Rect2(a, b - a)
	var lava := int(_T.fluido) == 0
	for r in (composta.vuoti if not SaleEsattori.ARENE.has(id_prova) else []):
		var q: Rect2 = rr.call(r)
		var q4 := PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)])
		Stile.d_riempi(rid, q4, Color(0.72, 0.24, 0.06, 0.8) if lava else Color(0.10, 0.12, 0.34, 0.85), Color(0.36, 0.08, 0.03, 0.85) if lava else Color(0.03, 0.03, 0.12, 0.9))
	# prima l'orlo scuro, poi il filo d'oro, poi i pavimenti: le stanze che si toccano diventano una sagoma sola
	for s in _stanze:
		ci.draw_rect((rr.call(s.r) as Rect2).grow(3.6 if grande else 1.6), Color(0.008, 0.012, 0.04, 0.95))
	if grande:
		for s in _stanze:
			ci.draw_rect((rr.call(s.r) as Rect2).grow(1.5), Stile.ORO.darkened(0.12))
	for s in _stanze:
		var chiusa: bool = s.has("porta") and int(porte.get(String(s.porta), 0)) != 1
		var col := Color(0.36, 0.38, 0.50)
		var tipo := String(s.tipo)
		if tipo == "boss":
			col = Color(0.62, 0.17, 0.17)
		elif String(s.get("ala", "")) != "" or tipo == "tesoro":
			col = _colore_stanza(s).darkened(0.32)
		if chiusa:
			col = col.darkened(0.6)
		var q: Rect2 = rr.call(s.r)
		if grande:
			Stile.d_riempi(rid, PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]), col.lightened(0.10), col.darkened(0.18))
		else:
			ci.draw_rect(q, col)
		if chiusa:
			for d in [[q.position, q.end], [Vector2(q.end.x, q.position.y), Vector2(q.position.x, q.end.y)]]:
				ci.draw_line(d[0], d[1], Color(1, 0.88, 0.58, 0.9), 1.6, true)
	var e: Pezzi.Etichette = Pezzi.Etichette.new(rett.grow(14.0)) if grande else null
	for f in composta.frane:
		var p: Vector2 = su.call(float(f.x), float(f.z))
		var k := 6.0 if grande else 2.8
		for g in [[k * 0.9, Color(0.01, 0.01, 0.04, 0.9)], [2.2 if grande else 1.6, Color(1.0, 0.42, 0.34)]]:
			ci.draw_line(p - Vector2(k, k), p + Vector2(k, k), g[1], g[0], true)
			ci.draw_line(p - Vector2(k, -k), p + Vector2(k, -k), g[1], g[0], true)
		if grande:
			e.tieni(p, k + 2.0)
	for t in composta.pericoli:
		ci.draw_arc(su.call(float(t.x), float(t.z)), float(t.r) * sc, 0.0, TAU, 20, Color(1.0, 0.58, 0.28, 0.85), 1.4, true)
	# leve, bracieri, tesoro, boss
	for l in composta.leve:
		var pl: Vector2 = su.call(float(l.x), float(l.z))
		var aperta := int(porte.get(String(l.porta), 0)) == 1
		var kl := 6.0 if grande else 3.2
		Stile.d_riempi(rid, Stile.d_rombo(pl, kl + 2.0, kl + 2.0), Pezzi.BUIO, Pezzi.BUIO)
		Stile.d_riempi(rid, Stile.d_rombo(pl, kl, kl), Color(0.70, 1.0, 0.74) if aperta else Color(1.0, 0.82, 0.46), Color(0.24, 0.66, 0.36) if aperta else Color(0.80, 0.44, 0.12))
		if grande:
			e.tieni(pl, kl + 3.0)
			e.metti(ci, pl, [["leva" if not aperta else "leva tirata", 15, Color(1.0, 0.88, 0.62) if not aperta else Color(0.72, 1.0, 0.78), false]], kl + 2.0)
	for rt in composta.ritorni:
		var pr: Vector2 = su.call(float(rt.x), float(rt.z))
		var acceso := ritorno == String(rt.id)
		if grande:
			_tondo_pianta(ci, "fuoco", pr, 11.0, Color(1.0, 0.56, 0.20) if acceso else Color(0.30, 0.34, 0.44))
			e.tieni(pr, 12.0)
		else:
			ci.draw_circle(pr, 2.8, Color(1.0, 0.70, 0.30) if acceso else Color(0.34, 0.38, 0.48), true, -1.0, true)
	if composta.get("tesoro") is Dictionary:
		var pt: Vector2 = su.call(float(composta.tesoro.x), float(composta.tesoro.z))
		if grande:
			_tondo_pianta(ci, "scrigno", pt, 12.0, Color(0.95, 0.72, 0.24) if not scrigno else Color(0.36, 0.34, 0.30))
			e.tieni(pt, 13.0)
		else:
			ci.draw_rect(Rect2(pt - Vector2(3, 2.4), Vector2(6, 4.8)), Color(0.5, 0.42, 0.2) if scrigno else Color(1.0, 0.82, 0.25))
	var boss: Dictionary = composta.boss
	var pb: Vector2 = su.call(float(boss.x), float(boss.z))
	Pezzi.rango(ci, pb, 13.0 if grande else 5.5, 2, Color(1.0, 0.40, 0.30))
	# l'ingresso
	var pi: Vector2 = su.call(float(composta.spawn[0]), float(composta.spawn[1]))
	if grande:
		_tondo_pianta(ci, "bussola", pi, 10.0, Color(0.24, 0.62, 0.44))
		e.tieni(pi, 11.0)
		e.tieni(pb, 14.0)
	else:
		ci.draw_circle(pi, 2.4, Color(0.66, 1.0, 0.76), true, -1.0, true)
	var p_io: Vector2 = su.call(io.x - origine.x, io.z - origine.y)
	if grande:
		e.tieni(p_io, 13.0)
		# i nomi delle sale, ognuno una volta sola: prima le sale grandi
		var visti := {}
		var sale: Array = _stanze.duplicate()
		sale.sort_custom(func(a, b) -> bool: return (rr.call(a.r) as Rect2).get_area() > (rr.call(b.r) as Rect2).get_area())
		for s in sale:
			var nome := String(s.nome)
			if String(s.tipo) in ["corridoio", "cancello"] or visti.has(nome):
				continue
			var q: Rect2 = rr.call(s.r)
			for d: float in [0.0, -0.32, 0.32, -0.62, 0.62]:
				if e.metti(ci, q.get_center() + Vector2(0, q.size.y * d), [[nome, 16, Color(1.0, 0.96, 0.84), true]]):
					visti[nome] = true
					break
	# compagni e io
	for c in compagni:
		var pc: Vector2 = su.call(float(c[1]), float(c[2]))
		if Vector2(float(c[1]) + origine.x - io.x, float(c[2]) + origine.y - io.z).length() < 0.6:
			continue
		var kc := 5.0 if grande else 3.0
		ci.draw_circle(pc, kc + 1.6, Pezzi.BUIO, true, -1.0, true)
		ci.draw_circle(pc, kc, Color(0.46, 0.48, 0.55) if int(c[3]) == 1 else Color(0.48, 0.92, 1.0), true, -1.0, true)
	if grande:
		var bat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
		ci.draw_arc(p_io, 14.0 + 4.0 * bat, 0.0, TAU, 32, Color(1.0, 0.94, 0.62, 0.95 - 0.45 * bat), 2.0, true)
	Minimappa.freccia(ci, p_io, rot + PI, 11.0 if grande else 7.0)


## Un emblema su un dischetto, nella pianta grande.
static func _tondo_pianta(ci: CanvasItem, id: String, p: Vector2, r: float, colore: Color) -> void:
	ci.draw_circle(p, r + 1.6, Pezzi.BUIO, true, -1.0, true)
	ci.draw_circle(p, r, colore.darkened(0.55), true, -1.0, true)
	ci.draw_circle(p - Vector2(0, r * 0.22), r * 0.72, Color(colore, 0.40), true, -1.0, true)
	ci.draw_arc(p, r - 0.4, 0.0, TAU, 32, Stile.ORO, 1.5, true)
	var g := r * 1.36
	Emblemi.disegna(ci, id, Rect2(p - Vector2(g, g) * 0.5, Vector2(g, g)))


## Il «Mantice Ardente» che Yan chiama a metà scontro: un mantice vero di cuoio e ferro con la brace viva sotto, al
## posto dell'obelisco rimpicciolito di prima (lo usa Entita per il mostro `mantice_forgia`).
static func mantice_ardente(scala: float) -> Personaggio:
	var p := Personaggio.new()
	var m := Mantice.new()
	m.costruisci(Edifici.mat(Color(0.36, 0.17, 0.08), 0.85), Edifici.mat(Color(0.09, 0.08, 0.08), 0.5, 0.6), Edifici.legno(Color(0.18, 0.11, 0.07)), 1.6 * scala)
	p.add_child(m)
	Edifici.scatola(Vector3(3.0, 0.12, 1.7) * scala, Vector3(0, 0.36, 0) * scala, Edifici.mat(Color(1.0, 0.45, 0.1), 0.5, 0.0, 4.0), p)
	p.altezza = 3.2 * scala + 0.4
	return p


## Mantice di cuoio e ferro che soffia (arredo della Galleria dei Mantici; la stessa forma, più piccola, è il
## «Mantice Ardente» che Yan chiama a metà scontro: vedi mostri.gd).
class Mantice:
	extends Node3D
	var _soffietto: Node3D
	var _t := 0.0
	var _brace: MeshInstance3D

	func costruisci(cuoio: Material, ferro: Material, legno: Material, k: float) -> void:
		# telaio, ugello verso -x, soffietto a pieghe fra due tavole a goccia
		Edifici.scatola(Vector3(3.0, 0.3, 1.8) * k, Vector3(0, 0.15, 0) * k, ferro, self)
		for lato in [-1.0, 1.0]:
			Edifici.scatola(Vector3(0.18, 1.5, 0.18) * k, Vector3(0.9, 0.9, lato * 0.8) * k, ferro, self)
		Edifici.scatola(Vector3(0.2, 0.2, 1.9) * k, Vector3(0.9, 1.65, 0) * k, ferro, self)
		var ug := Edifici.cilindro(0.12 * k, 0.3 * k, 1.3 * k, Vector3(-1.9, 0.7, 0) * k, ferro, self, 8)
		ug.rotation.z = -PI * 0.5
		_brace = Edifici.cilindro(0.11 * k, 0.11 * k, 0.05 * k, Vector3(-2.56, 0.7, 0) * k, Edifici.mat(Color(1.0, 0.5, 0.12), 0.5, 0.0, 4.0), self, 8)
		_brace.rotation.z = -PI * 0.5
		Edifici.scatola(Vector3(2.5, 0.12, 1.5) * k, Vector3(-0.1, 0.42, 0) * k, legno, self)
		_soffietto = Node3D.new()
		_soffietto.position = Vector3(-1.3, 0.48, 0) * k
		add_child(_soffietto)
		for i in range(5):
			var q := Edifici.scatola(Vector3(2.4 - i * 0.1, 0.2, 1.4 - i * 0.06) * k, Vector3(1.2, 0.1 + i * 0.2, 0) * k, cuoio, _soffietto)
			q.set_meta("i", i)
		Edifici.scatola(Vector3(2.5, 0.12, 1.5) * k, Vector3(1.2, 1.1, 0) * k, legno, _soffietto)
		Edifici.scatola(Vector3(1.5, 0.1, 0.1) * k, Vector3(2.9, 1.2, 0) * k, ferro, _soffietto)
		for lato in [-1.0, 1.0]:
			for i in range(4):
				Edifici.cilindro(0.05 * k, 0.05 * k, 0.03 * k, Vector3(0.3 + i * 0.6, 1.17, lato * 0.62) * k, ferro, _soffietto, 6)
		_t = randf() * 6.0

	func _process(dt: float) -> void:
		_t += dt
		var s := 0.62 + 0.38 * (0.5 + 0.5 * sin(_t * 2.2))
		_soffietto.scale.y = s
		_soffietto.rotation.z = (1.0 - s) * 0.12
		if _brace != null:
			(_brace as MeshInstance3D).transparency = clampf(s - 0.55, 0.0, 0.6)

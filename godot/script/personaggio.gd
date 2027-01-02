class_name Personaggio
extends Node3D
## Aspetto di una creatura: modello con scheletro, capi indossati, arma e animazioni.
## Umani: corpo base di modelli/ + animazioni condivise di mixamo_anim.glb. Animali: animali.glb.

const CICLICHE := ["fermo", "camminata", "corsa", "sella", "passo", "guardia", "lancio"]
const ATTACCHI := {
	"sword": ["spada_1", "spada_2", "spada_3"], "daggers": ["pugnali", "pugni", "pugni_2"], "bow": ["arco"],
	"fists": ["pugni", "calcio"], "staff": ["magia"], "scythe": ["spada_1"],
}
## Dopo quanti secondi, da quando parte, un gesto arriva a segno: l'istante in cui la mano, la zampa o il morso va più veloce (misurato
## sulle ossa di ogni figura; l'arco: quando la corda scatta). Le bestie hanno tutte «attacco»: si distinguono dalla durata.
const A_SEGNO := {"spada_1": 0.25, "spada_2": 0.25, "spada_3": 0.25, "pugnali": 0.25, "pugni": 0.13, "pugni_2": 0.15, "calcio": 0.25, "arco": 0.34, "magia": 0.16}
const NOMI_ARMI := {"sword": "spada", "daggers": "pugnali", "bow": "arco", "fists": "pugni", "staff": "bastone", "scythe": "falce"}      # guardia_spada, spada_1…, sella_spada
const IN_LOTTA := 4500           # millisecondi in cui, dopo l'ultimo gesto, si resta in guardia
## Come un corpo umano prepara il colpo grosso di un mostro (`carica_colpo`), secondo l'arma: il gesto e [da, a] il tratto in cui resta in posa, tendendosi,
## finché il server non lo fa partire. `area`: schianto attorno a sé; `mira`: contro uno solo.
const CARICHE := {
	"sword": {"area": ["martello_monte", 0.17, 0.23], "mira": ["spada_3", 0.28, 0.35]},
	"staff": {"area": ["fauci_tomba", 0.27, 0.36], "mira": ["bastone_1", 0.26, 0.31]},
	"bow": {"area": ["arco_1", 0.40, 0.46], "mira": ["arco_1", 0.40, 0.46]},
	# le armi lunghe dei mostri (famiglia_arma): cariche disegnate apposta, con un tratto lungo in cui l'arma trema
	"asta": {"area": ["asta_area", 0.40, 1.20], "mira": ["asta_mira", 0.40, 1.20]},
	"falce": {"area": ["falce_area", 0.40, 1.20], "mira": ["falce_mira", 0.56, 1.20]},          # (`mira` leva l'arma in due tempi: arriva in cima a 0,56)
	"maglio": {"area": ["maglio_area", 0.40, 1.20], "mira": ["maglio_mira", 0.40, 1.20]},
	"cerbottana": {"mira": ["cerbottana_1", 0.36, 0.46]},          # la canna alla bocca, il petto che si gonfia
}
const SU := [
	["parameters/su_0/active", "parameters/su_0/internal_active", "parameters/su_0/fade_in_remaining", "parameters/su_0/fade_out_remaining", "parameters/gesto_su_0/current_position"],
	["parameters/su_1/active", "parameters/su_1/internal_active", "parameters/su_1/fade_in_remaining", "parameters/su_1/fade_out_remaining", "parameters/gesto_su_1/current_position"],
]
const PosaArmaScript := preload("res://script/posa_arma.gd")
const SPECIE := {"wolf": "lupo", "boar": "cinghiale", "bear": "orso", "tiger": "tigre", "horse": "cavallo"}
## motivo ornamentale degli orli dei completi (ornati.gdshaderinc): onde e nuvole, denti, grani, rombi ricamati
const MOTIVI := {"lama": 0, "ombra": 1, "monaco": 2, "mistico": 3, "dama": 3, "mietitore": 1, "negromante": 3, "gente": 0}      # (monaco e mistico: le vesti di novizi, maestri e sacerdoti; gente: i mestieri dei villaggi)
const RICAMO_ORO := Color(0.85, 0.62, 0.25)

static var _scene: Dictionary = {}
static var _librerie: Dictionary = {}
static var _tinte: Dictionary = {}      # materiali tinti delle creature (uno per file, superficie e tinta)

var player: AnimationPlayer
var scheletro: Skeleton3D
var altezza := 2.2
var modello := ""         # nome del modello in indice.json (per le misure della testa)
var morto := false
var cavo := ""                            # un guerriero vuoto (Mostri.CAVI): di che cosa è fatto. Non cade, va in pezzi (cocci.gd)
var _vita_vista := 1.0                    # quanta ne aveva l'ultima volta
var _soffio: Tween = null
var colpito_forza := 1.0                  # quanto forte (sbalzo.gd): serve ai cocci
var colpito_da := Vector3.INF             # da dove è arrivato l'ultimo colpo, se si sa
var attacchi: Array = ["spada_1", "spada_2", "spada_3"]
var _lancio := "magia"
var famiglia := ""               # di chi sono i gesti: "" le persone, sennò la specie o il file della creatura (gesti.gd)
var famiglia_arma := ""          # l'arma lunga di un mostro: `asta`, `falce`, `maglio` o `cerbottana` (arma_lunga). In mano sta come un bastone, ma colpisce coi gesti suoi
var ritmo := 0.0                 # ogni quanti secondi attacca (0 = non si sa): un gesto più lungo si affretta, uno più corto resta com'è
var _a_segno := 0                # millisecondi dell'orologio: quando il gesto in corso arriva a segno
var _a_terra := 0                # … quando il ferro batte a terra (gesti.json, `terra`; 0 = non ci arriva)
var batte := Callable()          # chi vuole saperlo in quell'istante: polvere, sassi e tonfo (Gioco._ferro_a_terra)
var _fine_gesto := -100000       # … quando finisce (lontano: con zero, nei primi secondi dall'avvio tutti si credevano appena usciti da uno scontro e stavano in guardia)
var _da_libero := 0              # … da quando può partirne un altro senza tagliare niente che conti
var _tecnica_fino := 0           # … lo stesso, se è il gesto di una tecnica
var _scia := Vector2i.ZERO       # … fra quando e quando l'arma lascia la scia
var _sosta := 0                   # il colpo è arrivato: fino a questo istante il gesto resta fermo contro ciò che ha colpito (vedi ferma_sul_colpo)
var _sosta_data := false          # … una volta sola per gesto
var _tende := Vector2.ZERO        # il gesto in corso è una carica tenuta: da quando a quando il disegno si stira (ZERO = no; vedi carica_colpo)
var _vel_gesto := 1.0            # a che velocità sta andando il gesto in corso
var ritto := 0.0                 # in sella: quanto è in piedi (0 seduto, 1 in piedi sulla sella), quando il gesto comanda anche le gambe
var di_corsa := false            # sta attraversando metri in un attimo (Entita.scatta): niente scia dell'arma
var _cammina := "camminata"
var _corsa := "corsa"
var _blocco := 0.0         # secondi rimasti di un'animazione singola (attacco, colpito)
var _base := ""
var _att_i := 0
var armi: Array = []
var _scie: Array = []
var _piedi: PiediDritti = null
var _tiro := 0.0
var _tipo_arma := ""
var _tema_arma := ""                     # il tipo per i colori: con `_u` in fondo se l'arma è unica (Equip.STILE_DI)
var _tween_tiro: Tween = null
var _posa: SkeletonModifier3D = null    # chiude le dita sull'arma, ruota il polso, piega il gomito (posa_arma.gd)
var _albero: AnimationTree = null      # solo umani: movimento sotto, colpi sulla parte alta del corpo
var _posti: Array = []                 # i due posti dei gesti: { su, giu, entra: [i due OneShot] } (vedi _crea_albero)
var _entra := [0.1, 0.1]               # in quanti secondi entra il gesto di ogni posto
var _posto := 0                        # … e quale è in uso
var _gambe := false                    # il gesto in corso muove anche le gambe
var _intero := 0                       # … e le muove fino a questo istante anche se si cammina o si è in sella (scatti, salti, giri)
var _inizio := 0                       # quando è partito il gesto in corso
var bersaglio_a := 0.0                 # quanto dista chi sta per colpire, in metri della figura a scala 1 (Entita.guarda; 0 = non si sa) …
var bersaglio_scappa := false          # … e se gli sta correndo via
var _prepara := false                  # sta preparando un incantesimo (gesto ad anello)
var _nei_posti := ["", ""]             # il gesto che sta in ogni posto (vedi _dopo_animazione)
var _i_hips := -1
var _i_spine := -1
var _i_spine_1 := -1
var _corda_era := false
var _stato := ""
var _muove := false
## stoffe sciolte (mantelli, sopravvesti, stole, capelli lunghi) e il vento della corsa che le muove: vedi _soffia
var _stoffe: Array[MeshInstance3D] = []
var _spinta := Vector2.ZERO
var _spinta_v := Vector2.ZERO
var _spinta_data := Vector2.ZERO
var _fase_onde := 0.0
var _ultimo_qui := Vector3.INF
var _ultimo_giro := 0.0
var _conto_lontano := 0.0
var _lontano := false
var _ombre_fini: Array[GeometryInstance3D] = []       # i pezzi che fanno ombra soltanto da vicino (vedi alleggerisci)
var _ombre_panni: Array[GeometryInstance3D] = []
var _grande := 1.0
var _ombre_vesti := true
var _ombre_piene := true
static var vento := Vector2.ZERO      # vento del tempo che fa (x, z nel mondo, 0-1): lo aggiorna Cielo
var in_sella := false
var _terra: Node3D
var sottoveste := Color(0, 0, 0, 0)       # colore della veste di sotto (vedi Aspetto.base)
var da_ritoccare := false      # tiene pronte tutte le capigliature e le barbe (creazione del personaggio)
var coperto := 0.0                   # quanto maschere ed elmi chiusi nascondono la parte bassa del viso (vedi Aspetto.applica)

const PARTE_ALTA := ["spine", "spine_1", "chest", "neck", "head", "shoulder_L", "upper_arm_L", "forearm_L", "hand_L", "shoulder_R", "upper_arm_R", "forearm_R", "hand_R"]


static func _scena(nome: String) -> PackedScene:
	if not _scene.has(nome):
		_scene[nome] = load("res://modelli/%s.glb" % nome)
		_in_arrivo.erase(nome)
	return _scene[nome]


## Modelli da caricare un poco alla volta sotto il velo: `prepara` li mette in fila, ogni chiamata ad `arrivati` ne carica
## uno, così fra l'uno e l'altro lo schermo si ridisegna. Chi ne ha bisogno prima li chiede a `_scena` come sempre.
## **Nel filo principale, mai con `load_threaded_request`**: in Godot 4.4.1 un modello che arriva in un altro filo crea lì i
## suoi materiali, e l'elenco dei materiali di uno shader non ha blocchi. Se nello stesso istante ne crea un altro file, o il
## gioco che costruisce il mondo, l'elenco si rovina: all'avvio il gioco crollava o restava fermo per sempre (1 volta su 3).
static var _in_arrivo: Array = []
static func prepara(nomi: Array) -> void:
	for nome in nomi:
		if not _scene.has(nome) and not _in_arrivo.has(nome):
			_in_arrivo.append(nome)


## Carica il prossimo. Vero quando ci sono tutti.
static func arrivati() -> bool:
	if not _in_arrivo.is_empty():
		_scena(_in_arrivo[0])
	return _in_arrivo.is_empty()


static func _dipinto(nome: String, c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/%s.gdshader" % nome)
	m.set_shader_parameter("colore", c)
	return m


# ------------------------------------------------------------------ umani
## wear: quali capi mostrare — { "veste": Color, "lamellare": { "stoffa": Color }, "elmo_bronzo": true }
static func umano(modello: String, wear: Dictionary, tipo_arma := "sword", grado_arma := 1, pelle := Color(0.86, 0.66, 0.52), ricamo := Color(0.75, 0.6, 0.3)) -> Personaggio:
	var p := Personaggio.new()
	p.modello = modello
	var radice: Node3D = _scena(modello).instantiate()
	p.add_child(radice)
	p.scheletro = radice.find_children("*", "Skeleton3D", true, false)[0]
	# «dipinto»: corpo con le sue texture dipinte a mano (modelli/eroi): non gli si mette la pelle da shader
	var dipinto := bool(Dati.indice.get("modelli", {}).get(modello, {}).get("dipinto", false))
	Antiche.aggiungi(p.scheletro, modello, wear)
	for c in wear:
		if String(c).ends_with("_base") and wear[c] is Dictionary and wear[c].has("stoffa"):
			p.sottoveste = Color(wear[c].stoffa, 1.0)
	for n in p.scheletro.get_children():
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		var nome := String(mi.name)
		if dipinto and not nome.begins_with("capo_"):
			# sotto i pantaloni dei completi la pelle rientra (chiave di forma «sotto_gambe», importa_eroi.py): piegando
			# la gamba non buca più la stoffa. Gli abiti a gambe nude (dama) non hanno il capo `_base`: resta com'è.
			var chiave := mi.find_blend_shape_by_name("sotto_gambe")
			if chiave >= 0:
				var coperte := false
				for c in wear:
					coperte = coperte or String(c).ends_with("_base") or String(c).begins_with("gente_")
				mi.set_blend_shape_value(chiave, 1.0 if coperte else 0.0)
			# lo stesso ai gomiti, per chi porta le maniche lunghe
			chiave = mi.find_blend_shape_by_name("sotto_braccia")
			if chiave >= 0:
				var maniche := Guardaroba.maniche(wear)
				for c in ["mistico_base", "lama_n2", "lama_n3", "lama_n4", "gente_erbe", "gente_scriba", "gente_vedova", "gente_sarta"]:
					maniche = maniche or wear.has(c)
				mi.set_blend_shape_value(chiave, 1.0 if maniche else 0.0)
			# e ai piedi, per chi porta gli stivali veri (completi dello stile nuovo: `lama_n2`, `ombra_x1`…)
			chiave = mi.find_blend_shape_by_name("sotto_piedi")
			if chiave >= 0:
				var stivali := false
				for c in wear:
					var g := String(c).get_slice("_", 1)
					stivali = stivali or (g.length() == 2 and g[0] in ["n", "x", "a"] and g[1].is_valid_int()) or String(c).begins_with("gente_")
				mi.set_blend_shape_value(chiave, 1.0 if stivali else 0.0)
			Aspetto.base(modello, mi, p.sottoveste)          # pelle e occhi (aspetto.gd): poi chi ha scelto il suo volto li ricolora
			continue
		if not nome.begins_with("capo_"):
			# corpo: pelle dipinta; gli occhi (superficie «occhi» dei corpi fatti con corpo_base.py) hanno il loro shader
			var mat_pelle := _dipinto("pelle", pelle)
			for si in range(mi.mesh.get_surface_count()):
				var mo := mi.mesh.surface_get_material(si)
				var e_occhio := mo != null and String(mo.resource_name).begins_with("occhi")
				mi.set_surface_override_material(si, _dipinto("occhio", Color(0.2, 0.12, 0.07)) if e_occhio else mat_pelle)
			continue
		var parti := nome.trim_prefix("capo_").split("__")
		var capo := parti[0]
		var parte := parti[1] if parti.size() > 1 else ""
		if not wear.has(capo) or (wear[capo] is Dictionary and parte in wear[capo].get("senza", [])):
			mi.visible = false
			continue
		var v = wear[capo]
		var c = null
		if v is Color:
			c = v
		elif v is Dictionary and v.has(parte):
			c = v[parte]
		elif v is Dictionary and parte in ["cordone", "nappa"] and v.has("regno"):
			c = v.regno           # cordoni e nappe dei completi: seta nel colore del regno
		# colore e lucentezza di partenza: quelli del modello, se il capo non ne impone uno
		var orig := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var colore: Color = c if c != null else (orig.albedo_color if orig != null else Color(0.5, 0.5, 0.5))
		# parti dei completi (tools/blender/completi.py): metalli, cuoio, stoffe tinte dal gioco, pietre luminose.
		# I completi portano orli (seconda UV) e occlusione dipinta (colore dei vertici): motivo ornamentale per classe.
		var classe_c: String = capo.get_slice("_", 0)
		var motivo: int = MOTIVI.get(classe_c, -1) if capo.get_slice_count("_") == 2 else -1
		var orlato := motivo >= 0
		if parte in ["piastre", "bordo", "acciaio", "lamelle", "grani"]:
			var met := _dipinto("metallo", colore)
			met.set_shader_parameter("metallico", orig.metallic if orig != null else 0.3)
			met.set_shader_parameter("ruvido", orig.roughness if orig != null else 0.5)
			if parte == "lamelle":
				met.set_shader_parameter("lamelle", 0.045 if orlato else 0.12)
				met.set_shader_parameter("laccio", v.regno if v is Dictionary and v.has("regno") else ricamo)
			if orlato:
				met.set_shader_parameter("usa_orlo", true)
				met.set_shader_parameter("motivo_classe", motivo)
				met.set_shader_parameter("fascia", 0.022 if parte == "piastre" else (0.014 if parte == "bordo" else 0.0))
				met.set_shader_parameter("ribattini", 0.0 if parte in ["lamelle", "grani"] else 0.045)
			if parte == "bordo" and colore.r > colore.b * 1.6:
				met.set_shader_parameter("oro", 1.0)
			if parte == "grani":
				met.set_shader_parameter("grani", 1.0)
			mi.material_override = met
		elif parte == "osso":
			var os := _dipinto("osso", colore)
			os.set_shader_parameter("osso", colore)
			os.set_shader_parameter("orbite", 0.0)
			mi.material_override = os
		elif parte.begins_with("gemma"):             # (gemma2, gemma3: in un capo ogni parte ha un colore solo)
			var gm := _dipinto("gemma", colore)
			gm.set_shader_parameter("appesa", orlato)
			mi.material_override = gm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif parte == "carta":
			# carta gialla da talismano: quella del modello, quasi bianca, sulla veste chiara del Mistico non si vedeva
			mi.material_override = _dipinto("carta", c if c != null else Color(0.88, 0.70, 0.37))
		else:
			if parte == "regno" and classe_c != "gente" and Antiche.ha(modello, capo):
				colore = Color.from_hsv(colore.h, colore.s * 0.92, colore.v * 0.50)       # il drappo del regno, ma lavato, bruciato e portato in guerra (la gente dei villaggi ha già il suo panno: Entita.PANNO)
			var st := _dipinto("stoffa", colore)
			# il ricamo delle stoffe è nel colore delle finiture; sulle finiture stesse e sul colore del regno è d'oro
			st.set_shader_parameter("ricamo", RICAMO_ORO if parte in ["fascia", "regno"] else ricamo)
			if parte in ["cuoio", "cuoio2", "suola", "legno"]:
				st.set_shader_parameter("cuoio", 1.0)
			elif parte == "piume":
				st.set_shader_parameter("piume", 1.0)
			elif parte in ["cordone", "corda"]:
				st.set_shader_parameter("ritorto", 0.012)
			elif parte == "nappa":
				st.set_shader_parameter("frange", 1.0)
			if orlato:
				st.set_shader_parameter("usa_orlo", true)
				st.set_shader_parameter("motivo_classe", motivo)
				# (i brandelli delle armature antiche non hanno ricami: larghi una spanna, sarebbero tutto orlo)
				st.set_shader_parameter("fascia", 0.0 if parte in ["cuoio", "suola", "piume", "cordone", "nappa"] or Antiche.ha(modello, capo) else (0.02 if parte == "stoffa2" else 0.028))
			mi.material_override = st
		if orlato and not parte in ["cuoio", "cuoio2", "suola", "legno", "corda", "erba", "secca", "lamelle", "grani", "piume", "osso"]:
			p._stoffe.append(mi)
			mi.extra_cull_margin = 1.2          # la stoffa che vola esce dalla scatola del modello
	var testa := p.scheletro.find_bone("head")
	if testa >= 0:
		p.altezza = p.scheletro.get_bone_global_rest(testa).origin.y + 0.28
	p.player = AnimationPlayer.new()
	radice.add_child(p.player)
	p.player.add_animation_library("", _libreria_umani(modello, p.scheletro))
	p.attacchi = p._attacchi_di(tipo_arma)
	if not p.player.has_animation(p._lancio):
		p._lancio = "dardo_osso"
	p._metti_arma(tipo_arma, grado_arma)
	p._crea_albero(radice)
	p.sfoltisci.call_deferred()       # dopo che chi lo crea ha scelto capelli e accessori
	if not dipinto:
		p._piedi = PiediDritti.new()      # la corsa di Mixamo ruota i piedi in fuori; le animazioni dei corpi dipinti no
		p.scheletro.add_child(p._piedi)
	return p


## Animazioni condivise adattate a un corpo: solo rotazioni, più il bacino riscalato e tenuto sul posto.
static func _libreria_umani(modello: String, sk: Skeleton3D) -> AnimationLibrary:
	if _librerie.has(modello):
		return _librerie[modello]
	var lib := AnimationLibrary.new()
	var file_anim := String(Dati.indice.get("modelli", {}).get(modello, {}).get("anim", "mixamo_anim.glb")).trim_suffix(".glb")
	var sorgente: Node = _scena(file_anim).instantiate()
	var ap: AnimationPlayer = sorgente.find_children("*", "AnimationPlayer", true, false)[0]
	var sk_src: Skeleton3D = sorgente.find_children("*", "Skeleton3D", true, false)[0]
	# stesso scheletro della libreria (bacino sotto un osso «root»): il movimento del bacino si tiene intero, solo riscalato
	var intero := sk_src.find_bone("root") >= 0
	var h_src := sk_src.get_bone_rest(sk_src.find_bone("hips")).origin.length() if intero else sk_src.get_bone_rest(sk_src.find_bone("hips")).origin.y
	var h_dst := sk.get_bone_rest(sk.find_bone("hips")).origin.length() if intero else sk.get_bone_rest(sk.find_bone("hips")).origin.y
	var fatt := h_dst / h_src if absf(h_src) > 1e-6 else 1.0
	for nome in ap.get_animation_list():
		var a: Animation = ap.get_animation(nome).duplicate(true)
		for i in range(a.get_track_count() - 1, -1, -1):
			var tipo := a.track_get_type(i)
			var bacino := String(a.track_get_path(i)).ends_with(":hips")
			if tipo == Animation.TYPE_SCALE_3D or (tipo == Animation.TYPE_POSITION_3D and not bacino):
				a.remove_track(i)
			elif tipo == Animation.TYPE_POSITION_3D:
				for k in range(a.track_get_key_count(i)):
					var v: Vector3 = a.track_get_key_value(i, k)
					a.track_set_key_value(i, k, v * fatt if intero else Vector3(0.0, v.y * fatt, 0.0))
		a.loop_mode = Animation.LOOP_LINEAR if nome in CICLICHE or String(nome).begins_with("guardia_") else Animation.LOOP_NONE
		lib.add_animation(nome, a)
	sorgente.free()
	_librerie[modello] = lib
	return lib


## Albero di animazione degli umani: fermo/camminata/corsa/morte sfumati fra loro e, sopra, i gesti singoli (attacchi, tecniche, colpi presi).
## I gesti hanno **due posti** che si alternano: quello nuovo sale mentre il vecchio scende, sennò passando dall'uno all'altro la figura scattava.
## In ogni posto il gesto gira due volte insieme: `su` dalla vita in su, `giu` bacino e gambe. Così chi comincia a camminare a metà di un colpo
## lo finisce con le braccia mentre le gambe passano, sfumando, alla camminata.
func _crea_albero(radice: Node3D) -> void:
	var bt := AnimationNodeBlendTree.new()
	var tr := AnimationNodeTransition.new()
	tr.xfade_time = 0.2
	var stati := ["fermo", "camminata", "corsa", "morte", "sella", "guardia"]
	tr.input_count = stati.size()
	bt.add_node("base", tr)
	for i in range(stati.size()):
		tr.set_input_name(i, stati[i])
		var an := AnimationNodeAnimation.new()
		an.animation = stati[i] if stati[i] != "guardia" else _guardia()
		bt.add_node("a_" + stati[i], an)
		bt.connect_node("base", i, "a_" + stati[i])
	bt.add_node("vel_base", AnimationNodeTimeScale.new())
	bt.connect_node("vel_base", 0, "base")
	var percorso := String(radice.get_path_to(scheletro))
	var alte: Array[NodePath] = []
	var basse: Array[NodePath] = []
	for i in range(scheletro.get_bone_count()):
		var nome := scheletro.get_bone_name(i)
		var alta := nome in PARTE_ALTA or nome.begins_with("hand_L_") or nome.begins_with("hand_R_")
		(alte if alta else basse).append(NodePath("%s:%s" % [percorso, nome]))
	var sotto := "vel_base"
	for strato in ["giu", "su"]:
		for k in range(2):
			if strato == "giu":
				_posti.append({"entra": []})
			var gesto := AnimationNodeAnimation.new()
			gesto.animation = "colpito"
			var sigla := "%s_%d" % [strato, k]
			bt.add_node("gesto_" + sigla, gesto)
			bt.add_node("vel_" + sigla, AnimationNodeTimeScale.new())
			bt.connect_node("vel_" + sigla, 0, "gesto_" + sigla)
			var uno := AnimationNodeOneShot.new()
			uno.fadein_time = 0.1
			uno.fadeout_time = 0.2
			uno.filter_enabled = true
			for osso in (alte if strato == "su" else basse):
				uno.set_filter_path(osso, true)
			bt.add_node(sigla, uno)
			bt.connect_node(sigla, 0, sotto)
			bt.connect_node(sigla, 1, "vel_" + sigla)
			sotto = sigla
			_posti[k][strato] = gesto
			(_posti[k].entra as Array).append(uno)
	bt.connect_node("output", 0, sotto)
	_albero = AnimationTree.new()
	_albero.tree_root = bt
	radice.add_child(_albero)
	_albero.anim_player = _albero.get_path_to(player)
	_albero.active = true
	_stato = "fermo"
	_albero.set("parameters/base/transition_request", "fermo")


## Gli attacchi normali di un'arma: `spada_1`, `spada_2`…, quanti ce ne sono; se non sono ancora disegnati, quelli di una volta.
func _attacchi_di(tipo: String) -> Array:
	var r: Array = []
	var nome := String(NOMI_ARMI.get(tipo, "spada"))
	if famiglia_arma != "" and player.has_animation(famiglia_arma + "_1"):
		nome = famiglia_arma
	while player.has_animation("%s_%d" % [nome, r.size() + 1]):
		r.append("%s_%d" % [nome, r.size() + 1])
	return r if not r.is_empty() else ATTACCHI.get(tipo, ATTACCHI.sword)


## La posa di chi è pronto a colpire, con la sua arma in mano.
func _guardia() -> String:
	for quale in [famiglia_arma, String(NOMI_ARMI.get(_tipo_arma, "")), "bastone" if _tipo_arma == "scythe" else ""]:      # la falce si aspetta dritta, come il bastone
		if player.has_animation("guardia_" + quale):
			return "guardia_" + quale
	return "guardia" if player.has_animation("guardia") else "fermo"


# ------------------------------------------------------------------ animali
## Animazioni di una sola specie, con i percorsi delle tracce puntati al suo scheletro (animali.glb e mostri.glb contengono
## più scheletri e un solo AnimationPlayer: all'importazione i percorsi non sempre indicano quello giusto).
const AZIONI_ANIMALI := ["fermo", "passo", "corsa", "attacco", "attacco_2", "lancio", "colpito", "morte"]


static func _libreria_animale(file: String, specie: String, ap: AnimationPlayer, sk: Skeleton3D) -> AnimationLibrary:
	var chiave := "animale:%s:%s" % [file, specie]
	if _librerie.has(chiave):
		return _librerie[chiave]
	var lib := AnimationLibrary.new()
	for nome in ap.get_animation_list():
		if not String(nome).begins_with(specie + "_"):
			continue
		var corta := String(nome).trim_prefix(specie + "_")
		if not corta in AZIONI_ANIMALI:
			continue            # «lupo_capo_fermo» non è un'azione di «lupo»
		var a: Animation = ap.get_animation(nome).duplicate(true)
		for i in range(a.get_track_count() - 1, -1, -1):
			var osso := String(a.track_get_path(i).get_concatenated_subnames())
			if sk.find_bone(osso) < 0:
				a.remove_track(i)
			else:
				a.track_set_path(i, NodePath("%s_scheletro/Skeleton3D:%s" % [specie, osso]))
		a.loop_mode = Animation.LOOP_LINEAR if corta in ["fermo", "passo", "corsa"] else Animation.LOOP_NONE
		lib.add_animation(corta, a)
	_librerie[chiave] = lib
	return lib


static func animale(modello: String, tinta: Color, scala := 1.0) -> Personaggio:
	var specie: String = SPECIE.get(modello, "")
	if specie.is_empty():
		return null
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/pelo.gdshader")
	m.set_shader_parameter("colore", tinta)
	m.set_shader_parameter("strisce", 1.0 if specie == "tigre" else 0.0)
	return quadrupede("animali", specie, m, scala)


## Quadrupede con lo scheletro degli animali (19 ossa): file = animali o mostri (modelli/<file>.glb), specie = nome
## dello scheletro nel file, mat = materiale di tutto il corpo (condiviso fra le figure dello stesso tipo).
static func quadrupede(file: String, specie: String, mat: Material, scala := 1.0) -> Personaggio:
	var p := Bestia.new()
	var radice: Node3D = _scena(file).instantiate()
	p.add_child(radice)
	for n in radice.get_children():
		if n is Node3D and String(n.name) != specie + "_scheletro" and not n is AnimationPlayer:
			radice.remove_child(n)
			n.free()
	var sk := radice.get_node_or_null(specie + "_scheletro/Skeleton3D") as Skeleton3D
	if sk == null:
		p.free()
		return null
	p.scheletro = sk
	for n in p.scheletro.get_children():
		if n is MeshInstance3D:
			n.material_override = mat
	var sorgente: AnimationPlayer = radice.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := _libreria_animale(file, specie, sorgente, p.scheletro)
	radice.remove_child(sorgente)
	sorgente.free()
	p.player = AnimationPlayer.new()
	radice.add_child(p.player)
	p.player.add_animation_library("", lib)
	p._cammina = "passo"
	p._lancio = "lancio" if lib.has_animation("lancio") else "attacco"
	p.famiglia = specie
	p.attacchi = ["attacco", "attacco_2"] if lib.has_animation("attacco_2") else ["attacco"]
	radice.scale = Vector3.ONE * scala
	p.ingrandita = scala if file == "mostri" else 0.0
	var testa := p.scheletro.find_bone("head")
	p.altezza = (p.scheletro.get_bone_global_rest(testa).origin.y + 0.35) * scala if testa >= 0 else 1.3 * scala
	p._suona("fermo", 0.0)
	return p


## Creatura di terzi con le sue texture e le sue azioni (tools/blender/importa_creature.py → `creatura_<nome>.glb`):
## fermo, passo, corsa, attacco, attacco_2, lancio, colpito, morte. `alta` = altezza voluta in metri (0 = quella del modello);
## `aspetto`: i parametri di `creatura.gdshader` (tinta, parti accese, crepe che ardono, bordo di luce di notte);
## vuoto = il modello resta coi suoi materiali.
static func creatura(file: String, alta := 0.0, aspetto := {}) -> Personaggio:
	var p := Bestia.new()
	var radice: Node3D = _scena(file).instantiate()
	p.add_child(radice)
	var sks := radice.find_children("*", "Skeleton3D", true, false)
	var aps := radice.find_children("*", "AnimationPlayer", true, false)
	if sks.is_empty() or aps.is_empty():
		p.free()
		return null
	p.scheletro = sks[0]
	p.player = aps[0]
	for n in p.player.get_animation_list():
		p.player.get_animation(n).loop_mode = Animation.LOOP_LINEAR if String(n) in ["fermo", "passo", "corsa"] else Animation.LOOP_NONE
	p._cammina = "passo"
	p.famiglia = file.trim_prefix("creatura_")
	p._lancio = "lancio" if p.player.has_animation("lancio") else "attacco"
	p.attacchi = ["attacco", "attacco_2"] if p.player.has_animation("attacco_2") else ["attacco"]
	# l'altezza vera si misura sulla pelle (lo scheletro di questi modelli è in centimetri, scalato da un nodo)
	var cima := 0.01
	for nodo in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := nodo as MeshInstance3D
		var t := Transform3D.IDENTITY
		var su: Node = mi
		while su != radice and su != null:
			t = (su as Node3D).transform * t
			su = su.get_parent()
		# la pelle segue le ossa, non il suo nodo: di solito la sua scatola è già in metri (se non lo è, vale quella trasformata)
		var grezza := mi.get_aabb().end.y
		cima = maxf(cima, grezza if (grezza > 0.3 and grezza < 30.0) else (t * mi.get_aabb()).end.y)
		if not aspetto.is_empty():
			for si in range(mi.mesh.get_surface_count()):
				var m := mi.mesh.surface_get_material(si)
				if m is StandardMaterial3D:
					var k := "%s:%d:%d" % [file, si, aspetto.hash()]
					if not _tinte.has(k):
						var sm := ShaderMaterial.new()
						sm.shader = load("res://shader/creatura.gdshader")
						sm.set_shader_parameter("albedo_tex", (m as StandardMaterial3D).albedo_texture)
						sm.set_shader_parameter("normale_tex", (m as StandardMaterial3D).normal_texture)
						for chiave in aspetto:
							sm.set_shader_parameter(String(chiave), aspetto[chiave])
						_tinte[k] = sm
					mi.set_surface_override_material(si, _tinte[k])
	var scala := alta / cima if alta > 0.0 else 1.0
	radice.scale = Vector3.ONE * scala
	p.altezza = cima * scala + 0.3
	p._suona("fermo", 0.0)
	return p


## Sagoma provvisoria per i mostri che non hanno ancora un modello.
static func sagoma(colore: Color, scala := 1.0, alta := 1.8) -> Personaggio:
	var p := Personaggio.new()
	var m := Edifici.mat(colore, 0.8)
	var corpo := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.42 * scala
	c.height = alta * scala
	corpo.mesh = c
	corpo.material_override = m
	corpo.position.y = alta * scala * 0.5
	p.add_child(corpo)
	for sx in [-1.0, 1.0]:
		var o := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.07 * scala
		s.height = 0.14 * scala
		o.mesh = s
		o.material_override = Edifici.mat(Color(1.0, 0.85, 0.3), 0.4, 0.0, 3.0)
		o.position = Vector3(sx * 0.16 * scala, alta * scala * 0.82, 0.36 * scala)
		p.add_child(o)
	p.altezza = alta * scala + 0.1
	return p


# ------------------------------------------------------------------ capelli e volto
## Acconciatura: sui corpi con le capigliature modellate (base_uomo, base_donna) accende quella dello stile, sugli altri la
## costruisce attorno all'osso della testa. stile: short, long (caschetto), chioma, coda, nodo, treccia, topknot, hood
## (rasati), bald. laccio: la seta che lega code e trecce.
func metti_testa(stile: String, capelli: Color, cappuccio := Color(0.15, 0.15, 0.2), laccio := Aspetto.SETA) -> void:
	if scheletro == null or scheletro.find_bone("head") < 0:
		return
	var capi_modello: Array = Dati.indice.get("modelli", {}).get(modello, {}).get("capi", [])
	if capi_modello.has("capelli_corti"):
		_acconcia(stile, capelli, laccio, capi_modello)
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = "head"
	scheletro.add_child(ba)
	var su := altezza - 0.28 - scheletro.get_bone_global_rest(scheletro.find_bone("head")).origin.y   # 0: l'osso è alla base del cranio
	var r := 0.135
	var centro := Vector3(0, 0.125 + su, 0.012)
	var fronte := 1.0            # quanto la calotta scende sul davanti (1 = come sul manichino)
	var mis: Dictionary = Dati.indice.get("modelli", {}).get(modello, {}).get("testa", {})
	if not mis.is_empty():
		# cranio misurato da corpo_base.py: i capelli lo seguono e lasciano libera la fronte
		r = float(mis.raggio) * 1.04
		centro = Vector3(0, float(mis.su), float(mis.avanti) - 0.012)
		fronte = 0.0
	if stile == "bald":
		return
	if stile == "hood":
		var stoffa := Edifici.mat(cappuccio, 0.9)
		_sfera(ba, centro + Vector3(0, 0.02, -0.03), r * 1.22, stoffa, Vector3(1.0, 1.05, 1.08), true)
		_sfera(ba, centro + Vector3(0, -0.06, -0.05), r * 1.12, stoffa, Vector3(1.05, 1.0, 0.95))
		return
	var m := Edifici.mat(capelli, 0.55)
	if fronte < 0.5:
		# testa vera: la chioma è una mesh del modello (capo_capelli), ricavata dal suo cuoio capelluto
		for n in scheletro.get_children():
			if n is MeshInstance3D and String(n.name) == "capo_capelli":
				n.visible = true
				n.material_override = m
	else:
		_sfera(ba, centro + Vector3(0, 0.012, -0.012), r * 1.07, m, Vector3(1.0, 1.0, 1.06), true)          # calotta
		_sfera(ba, centro + Vector3(0, -0.02, -0.05), r * 1.0, m, Vector3(1.03, 0.95, 0.9))                 # nuca
		for sx in [-1.0, 1.0]:
			Edifici.scatola(Vector3(0.02, 0.1, 0.07), centro + Vector3(sx * r * 0.98, -0.03, 0.01), m, ba)  # basette
	match stile:
		"topknot":
			_sfera(ba, centro + Vector3(0, r * 1.18, -0.03), 0.05, m, Vector3(1, 1.15, 1))
			Edifici.cilindro(0.028, 0.03, 0.03, centro + Vector3(0, r * 0.98, -0.03), Edifici.mat(Color(0.7, 0.12, 0.1), 0.7), ba, 8)
		"long":
			if fronte < 0.5:
				# chioma lunga sulla schiena: due volumi morbidi che scendono dalla nuca
				var dietro := float(mis.profondo)
				_sfera(ba, centro + Vector3(0, -r * 1.3, -dietro * 0.8), r * 0.95, m, Vector3(1.05, 2.1, 0.5))
				_sfera(ba, centro + Vector3(0, -r * 3.2, -dietro * 0.72), r * 0.8, m, Vector3(0.95, 2.3, 0.4))
			else:
				var coda := Edifici.scatola(Vector3(0.2, 0.42, 0.06), centro + Vector3(0, -0.24, -0.115), m, ba)
				coda.rotation.x = -0.12
				for sx in [-1.0, 1.0]:
					Edifici.scatola(Vector3(0.035, 0.26, 0.05), centro + Vector3(sx * r * 0.95, -0.16, 0.03), m, ba)


## Capigliature del modello (capo_capelli_*): una accesa, le altre spente; sopracciglia nella stessa tinta, ciglia sempre scure.
func _acconcia(stile: String, capelli: Color, laccio: Color, capi_modello: Array) -> void:
	var quale: String = Aspetto.CAPI.get(stile, "capelli_corti")
	if stile == "topknot" and not modello.contains("donna"):
		quale = "capelli_nodo"          # le due crocchie sono da donna: su predoni e soldati di terracotta ci va il nodo solo
	if quale != "" and not capi_modello.has(quale):
		quale = "capelli_lunghi" if stile == "chioma" else "capelli_corti"
	for n in scheletro.get_children():
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		var nome := String(mi.name)
		if nome == "sopracciglia":
			mi.material_override = Aspetto.pelo(mi, capelli.darkened(0.15), 0.3)
		elif nome == "ciglia":
			mi.material_override = Aspetto.pelo(mi, Color(0.035, 0.025, 0.025), 0.2)
		if not nome.begins_with("capo_capelli_"):
			continue
		mi.visible = quale != "" and nome.begins_with("capo_%s__" % quale)
		if not mi.visible:
			continue
		match nome.get_slice("__", 1):
			"ciocche":
				# acconciature fatte da codice: fili disegnati dallo shader, ciocche sciolte che si muovono in corsa
				var fili := _dipinto("ciocche", capelli)
				Aspetto.scosta(fili, self, quale)          # sopra mantello e corazza
				mi.material_override = fili
				mi.extra_cull_margin = 0.8
				if not _stoffe.has(mi):
					_stoffe.append(mi)
			"laccio" when stile == "treccia":
				# sta in fondo alla treccia: si scosta e ondeggia con lei
				var nastro := _dipinto("ciocche", laccio)
				Aspetto.scosta(nastro, self, quale)
				mi.material_override = nastro
				mi.extra_cull_margin = 0.8
				if not _stoffe.has(mi):
					_stoffe.append(mi)
			"laccio":
				var seta := _dipinto("stoffa", laccio)
				seta.set_shader_parameter("ritorto", 0.008)
				mi.material_override = seta
			"fermaglio":
				var oro := _dipinto("metallo", Color(0.86, 0.62, 0.24))
				oro.set_shader_parameter("metallico", 0.8)
				oro.set_shader_parameter("ruvido", 0.3)
				oro.set_shader_parameter("oro", 1.0)
				mi.material_override = oro
			_:
				mi.material_override = Aspetto.pelo(mi, capelli)
				if quale == "capelli_rasati":
					mi.material_override.set_shader_parameter("ombre", 0.15)


func _sfera(genitore: Node3D, pos: Vector3, raggio: float, m: Material, scala := Vector3.ONE, mezza := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = raggio
	s.height = raggio if mezza else raggio * 2.0
	s.is_hemisphere = mezza
	s.radial_segments = 20
	s.rings = 10
	mi.mesh = s
	mi.material_override = m
	mi.position = pos
	mi.scale = scala
	genitore.add_child(mi)
	return mi


# ------------------------------------------------------------------ armi ed effetti dell'equipaggiamento
func _metti_arma(tipo: String, grado: int) -> void:
	armi = Equip.metti(scheletro, tipo, grado)
	_tipo_arma = tipo
	_tema_arma = tipo + "_u" if grado >= Unici.UNICO and Equip.STILE_DI.has(tipo + "_u") else tipo
	_posa = PosaArmaScript.new()
	_posa.braccia = Equip.POSE.get(tipo, {}).duplicate(true)
	_posa.prima = _dopo_animazione
	_i_hips = scheletro.find_bone("hips")
	_i_spine = scheletro.find_bone("spine")
	_i_spine_1 = scheletro.find_bone("spine_1")
	_posa.arco = tipo == "bow"
	if _posa.arco and not armi.is_empty():
		_posa.presa_arco = (armi[0] as Node3D).get_parent().transform
	scheletro.add_child(_posa)
	for a in armi:
		if tipo == "bow":
			break          # l'arco non fende: niente scia (era un velo bianco attorno a chi tira)
		var sc := Equip.Scia.new()
		sc.arma = a
		sc.colore = Equip.SCIA_DI.get(_tema_arma, Color(0.50, 0.58, 0.66))
		add_child(sc)
		_scie.append(sc)


## Un'arma lunga da mostro (Mostri.LUNGHE): attacchi, cariche e guardia sono quelli della `quale` famiglia; quelli che non ci sono restano del bastone.
## ferro: da dove a dove va il ferro lungo l'asta (metri dalla presa): la scia nasce lì, d'acciaio e più lenta a svanire. `volta`: di quanto l'arma gira
## su sé stessa mentre colpisce (radianti), quando il suo filo sta da un'altra parte.
func arma_lunga(quale: String, ferro: Vector2, volta := 0.0) -> void:
	famiglia_arma = quale
	attacchi = _attacchi_di(_tipo_arma)
	for a: Node3D in armi:
		a.set_meta("lama", [Vector3(0, ferro.x, 0), Vector3(0, ferro.y, 0)])
		if a is Equip.Piombo:
			(a as Equip.Piombo).volta = volta
	for sc: Equip.Scia in _scie:
		sc.colore = Equip.SCIA_LUNGA
		sc.vita = 0.26
		sc.scheletro = scheletro
	if _albero != null:
		((_albero.tree_root as AnimationNodeBlendTree).get_node("a_guardia") as AnimationNodeAnimation).animation = _guardia()


## Dov'è adesso la cima dell'arma lunga, nel mondo.
func ferro() -> Vector3:
	return (armi[0] as Node3D).to_global((armi[0].get_meta("lama") as Array)[1]) if famiglia_arma != "" and not armi.is_empty() else global_position


## Tensione dell'arco (0 = a riposo, 1 = teso alla guancia): muove le braccia e la corda.
func imposta_tiro(v: float) -> void:
	_tiro = v
	if _posa != null:
		_posa.tiro = v
	for a in armi:
		if a.has_meta("corda"):
			(a.get_meta("corda") as Equip.Corda).tiro = v


## Tiro con l'arco: si tende in fretta, si rilascia di colpo, poi le braccia tornano alla posa libera.
func tira_arco() -> void:
	if _tween_tiro != null and _tween_tiro.is_valid():
		_tween_tiro.kill()
	_tween_tiro = create_tween()
	_tween_tiro.tween_method(imposta_tiro, _tiro, 1.0, 0.22)
	_tween_tiro.tween_interval(0.12)
	_tween_tiro.tween_method(imposta_tiro, 1.0, 0.0, 0.2)


## Effetti per livello di potenziamento e rarità: wu/wr dell'arma, bu/br dell'armatura. mio = è il proprio personaggio.
func metti_effetti(wu: int, wr: int, bu: int, br: int, mio: bool, gr := {}) -> void:
	# il bagliore scelto al posto del suo (Equip.TEMI), o niente
	var corpo := String(gr.get("bc", _tipo_arma))
	_tema_arma = String(gr.get("ba", _tema_arma))
	if _tema_arma == "-":
		_tema_arma = _tipo_arma
		wu = 0
		wr = 0
	var l := Equip.tema(_tema_arma, wu)
	for a in armi:
		Equip.effetti_arma(a, wu, wr, mio, _tema_arma)
	for sc in _scie:
		(sc as Equip.Scia).colore = l.c1.lightened(0.15) if not l.is_empty() else Equip.SCIA_DI.get(_tema_arma, Color(0.50, 0.58, 0.66))
	if corpo != "-":
		Equip.aura_armatura(self, bu, br, corpo)


## Ha in mano un'arma che tocca chi colpisce?
func da_vicino() -> bool:
	return _tipo_arma in ["sword", "daggers", "fists"] or batte_col_ferro()


## Ha un'arma lunga che batte? La cerbottana soffia.
func batte_col_ferro() -> bool:
	return famiglia_arma in ["asta", "falce", "maglio"] or _tipo_arma == "scythe"


## Da dove parte quello che lancia, nel mondo: la cima del bastone, l'arco, la lama destra, in mezzo ai pugni. Vector3.INF se non si sa.
func da_dove() -> Vector3:
	if armi.is_empty() or not is_instance_valid(armi[0]) or not (armi[0] as Node3D).is_inside_tree():
		return Vector3.INF
	var a := armi[0] as Node3D
	match _tipo_arma:
		"staff", "daggers":
			var l: Array = a.get_meta("lama", [])
			if l.size() == 2:
				return a.to_global(l[1] if _tipo_arma == "daggers" else (l[0] as Vector3).lerp(l[1], 0.4))
		"scythe":
			var l: Array = a.get_meta("lama", [])
			if l.size() == 2:
				return a.to_global((l[0] as Vector3).lerp(l[1], 0.6))
		"fists":
			if armi.size() > 1 and is_instance_valid(armi[1]):
				return a.global_position.lerp((armi[1] as Node3D).global_position, 0.5)
	return a.global_position


## Il nodo di ciò che sta sul terreno sotto la figura (gli oggetti attorno alle caviglie, scintille e fumo ai piedi).
func terra() -> Node3D:
	if _terra == null:
		_terra = Node3D.new()
		_terra.name = "Terra"
		add_child(_terra)
	return _terra


func ha_segni() -> bool:
	return _terra != null


## Dove stanno i segni a terra rispetto al corpo: in sella Entita li riporta sotto il cavallo, e più larghi.
func segni_a_terra(dove: Transform3D) -> void:
	if _terra != null:
		_terra.transform = dove


## Aura di classe (effetto permanente, id in BUFFS): la accende attorno al corpo, o la spegne con id vuoto. Chi gioca può averne scelta un'altra, di un altro colore, o nessuna.
var aura_scelta := {}                     # { au, ac } di shared/guardaroba.js
func metti_aura(id: String, adesso := true) -> void:
	var vecchia := get_node_or_null("AuraClasse")
	if vecchia != null:
		vecchia.name = "AuraSpenta"
		if vecchia is AuraVia:
			(vecchia as AuraVia).spegni()
		else:
			vecchia.queue_free()
	if id != "":
		var a := Tecniche.aura(id, aura_scelta)            # oggetti che girano attorno al corpo (tecniche.gd)
		if a != null:
			a.name = "AuraClasse"
			(a as AuraVia).chi = self
			add_child(a)
			(a as AuraVia).accendi(adesso)


## Posa da cavaliere sopra l'animazione «sella»: gambe aperte attorno al destriero (posa_sella.gd).
var _posa_sella: SkeletonModifier3D = null
func metti_posa_sella(attiva: bool) -> void:
	# in sella l'arma sta di traverso sulle gambe: con la luce piena di una spada potenziata il cavaliere diventava tutto viola
	for a in armi:
		for l in a.find_children("*", "OmniLight3D", true, false):
			if not l.has_meta("piena"):
				l.set_meta("piena", (l as OmniLight3D).light_energy)
			(l as OmniLight3D).light_energy = float(l.get_meta("piena")) * (0.25 if attiva else 1.0)
	if not attiva:
		segni_a_terra(Transform3D.IDENTITY)
	if scheletro == null:
		return
	if attiva and _posa_sella == null:
		_posa_sella = (load("res://script/posa_sella.gd") as GDScript).new()
		scheletro.add_child(_posa_sella)
	elif not attiva and _posa_sella != null:
		_posa_sella.queue_free()
		_posa_sella = null


## Toglie i capi non indossati: ogni modello ne porta un centinaio nascosti (tutti i completi di tutte le classi);
## tenerli costa memoria e tempo a ogni personaggio in vista. Quando cambia l'equipaggiamento il personaggio viene rifatto.
func sfoltisci() -> void:
	if scheletro == null or not is_instance_valid(scheletro):
		return
	for n in scheletro.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.visible or not String(mi.name).begins_with("capo_"):
			continue
		if da_ritoccare and String(mi.name).get_slice("_", 1) in ["capelli", "baffi", "pizzetto", "barba", "eremita"]:
			continue                    # schermata di creazione: capelli e barbe si cambiano dal vivo
		mi.queue_free()


## Quanto si disegna di una figura secondo la distanza. Ogni pezzo in vista costa due disegni (profondità e colore), ogni pezzo che fa ombra uno o due in più, e una
## figura vestita ne ha fra dodici e venticinque: i quaranta banditi di un prato erano millecinquecento disegni. Da vicino non cambia nulla; da lontano spariscono i
## pezzi più piccoli di un punto dello schermo, e l'ombra la fanno il corpo e la veste, che da soli ne danno già la sagoma.
const MINUTI := ["ciglia", "sopracciglia", "occhi", "gemma", "nappa", "cordone", "laccio", "fermaglio", "carta", "grani"]
const ORLI := ["bordo", "regno", "suola"]                    # liste sottili sopra un pezzo più grande: la loro ombra cade dentro la sua
const VISTA_MINUTI := 40.0
const VISTA_ORLI := 60.0
const OMBRE_FINI := 34.0
const OMBRE_VESTI := 52.0
func alleggerisci() -> void:
	if not is_inside_tree():
		return
	var grande := maxf(1.0, (scheletro if scheletro != null and is_instance_valid(scheletro) else self as Node3D).global_basis.get_scale().x)      # un boss si vede da più lontano
	_grande = maxf(grande, altezza / 2.4)
	_ombre_fini.clear()
	_ombre_panni.clear()
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.is_queued_for_deletion() or mi.mesh == null or mi.visibility_range_end > 0.0:
			continue
		var nome := String(mi.name)
		var parte := nome.get_slice("__", 1) if nome.contains("__") else nome
		var vista := 0.0
		if parte in MINUTI:
			vista = VISTA_MINUTI * grande
		elif parte in ORLI:
			vista = VISTA_ORLI * grande
		elif nome.begins_with("capo_"):
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				(_ombre_panni if parte.begins_with("stoffa") else _ombre_fini).append(mi)
		elif not mi.get_parent() is Skeleton3D:              # le cose appese alle ossa: armi, fregi, accessori
			var misura := (mi.global_basis * mi.get_aabb().size).length()
			if misura < 0.35:
				vista = maxf(30.0, misura * 300.0)
			elif mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				_ombre_fini.append(mi)
		if vista > 0.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = vista
			mi.visibility_range_end_margin = 2.0
	_ombre_piene = true                          # (appena vestita le ha tutte: al prossimo sguardo si tolgono quelle di troppo)
	_ombre_vesti = true
	_conto_lontano = 0.0


## Ogni mezzo secondo guarda quanto è lontana la telecamera: oltre OMBRE_FINI fanno ombra solo il corpo e la veste, oltre OMBRE_VESTI solo il corpo, oltre i 55 metri le stoffe smettono di seguire la corsa.
func _da_lontano(dt: float) -> void:
	_conto_lontano -= dt
	if _conto_lontano > 0.0 or not is_inside_tree():
		return
	_conto_lontano = randf_range(0.4, 0.6)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := cam.global_position.distance_to(global_position)
	_lontano = d > 55.0
	_ombre_piene = _fanno_ombra(_ombre_fini, d < OMBRE_FINI * _grande + (4.0 if _ombre_piene else 0.0), _ombre_piene)
	_ombre_vesti = _fanno_ombra(_ombre_panni, d < OMBRE_VESTI * _grande + (4.0 if _ombre_vesti else 0.0), _ombre_vesti)
	if scheletro == null:                  # spiriti e armi volanti: il contorno acceso è quasi tutto quello che se ne vede
		return
	# il velo che accende il contorno (Tenebra.vela_corpo) è un disegno in più per pezzo: da lontano lo tengono corpo e veste. Arriva quando vuole, perciò si guarda ogni volta
	for mi in _ombre_fini:
		if not is_instance_valid(mi):
			continue
		if not _ombre_piene and mi.material_overlay != null:
			mi.set_meta("velo", mi.material_overlay)
			mi.material_overlay = null
		elif _ombre_piene and mi.has_meta("velo"):
			mi.material_overlay = mi.get_meta("velo")
			mi.remove_meta("velo")


static func _fanno_ombra(pezzi: Array[GeometryInstance3D], ora: bool, prima: bool) -> bool:
	if ora != prima:
		for mi in pezzi:
			if is_instance_valid(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ora else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ora


# ------------------------------------------------------------------ animazioni
func _nome(n: String) -> String:
	return n


func _suona(n: String, sfuma := 0.18, velocita := 1.0) -> void:
	if player == null:
		return
	var nome := _nome(n)
	if not player.has_animation(nome):
		return
	player.play(nome, sfuma, velocita)


## Da chiamare a ogni fotogramma con la velocità di spostamento (m/s).
## Il vento della corsa sulle stoffe sciolte (panno.gdshaderinc). Viene dallo spostamento vero del personaggio, quindi vale
## per corsa, passi di lato, scatti e sella; la stoffa ha un po' di inerzia (si alza in ritardo, ricade oltre e si calma)
## e nelle svolte resta indietro. Dove il personaggio corre sul posto (vetrina) conta la velocità dell'animazione.
func _soffia(velocita: float, dt: float) -> void:
	if _stoffe.is_empty() or dt <= 0.0 or not is_inside_tree():
		return
	var qui := scheletro.global_transform
	var giro := qui.basis.get_euler().y
	if _ultimo_qui == Vector3.INF:
		_ultimo_qui = qui.origin
		_ultimo_giro = giro
	var moto := (qui.origin - _ultimo_qui) / dt
	var svolta := clampf(angle_difference(_ultimo_giro, giro) / dt, -9.0, 9.0)
	_ultimo_qui = qui.origin
	_ultimo_giro = giro
	if _lontano:
		return
	var loc := qui.basis.inverse() * moto
	if Vector2(loc.x, loc.z).length() < velocita * 0.4:
		loc = Vector3(0, 0, velocita)
	var aria := qui.basis.orthonormalized().inverse() * Vector3(vento.x, 0, vento.y)
	var raffica := 0.55 + 0.45 * sin(_fase_onde * 0.31 + qui.origin.x)
	var voluta := Vector2(-loc.x / 8.0 + svolta * 0.07 + aria.x * raffica, -loc.z / 8.0 + aria.z * raffica).limit_length(1.3)
	var h := minf(dt, 0.05)
	_spinta_v += ((voluta - _spinta) * 46.0 - _spinta_v * 8.0) * h
	_spinta = (_spinta + _spinta_v * h).limit_length(1.4)
	var f := _spinta.length()
	if f > 0.02:
		_fase_onde = fmod(_fase_onde + h * (3.0 + 8.0 * f), TAU * 10.0)
	elif _spinta.distance_to(_spinta_data) < 0.004:
		return          # ferma e senza vento: ondeggia da sola nello shader, non serve mandare nulla
	_spinta_data = _spinta
	var s := Vector3(_spinta.x, _fase_onde, _spinta.y)
	for i in range(_stoffe.size() - 1, -1, -1):
		var mi := _stoffe[i]
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter("spinta", s)
		else:
			_stoffe.remove_at(i)


## Come sta quando è ferma: "fermo", o un'altra animazione a ciclo ("guardia": quella dell'arma che ha in mano).
func riposo(quale: String) -> void:
	if quale == "guardia" and player != null:
		quale = _guardia()
	if _albero == null or player == null or not player.has_animation(quale):
		return
	var a := (_albero.tree_root as AnimationNodeBlendTree).get_node("a_fermo") as AnimationNodeAnimation
	if a.animation != quale:
		a.animation = quale


func muovi(velocita: float, dt: float) -> void:
	_da_lontano(dt)
	_soffia(velocita, dt)
	if player == null or morto:
		return
	_muove = velocita > 0.3
	if _piedi != null:
		# piedi dritti in cammino e in corsa; da fermi resta un filo dell'apertura naturale
		_piedi.peso = lerpf(_piedi.peso, 0.0 if in_sella else (1.0 if _muove else 0.7), minf(1.0, dt * 8.0))
	var adesso := Gesti.ora()
	if not _scie.is_empty() and _albero != null:
		var colpisce := adesso >= _scia.x and adesso < _scia.y and not morto and not di_corsa
		for sc in _scie:
			(sc as Equip.Scia).attiva = colpisce
	if _tende != Vector2.ZERO and _albero != null and not morto:
		_tendi(adesso)
	if _a_terra > 0 and adesso >= _a_terra:
		_a_terra = 0
		if batte.is_valid():
			batte.call()
	if _sosta > 0 and adesso >= _sosta:
		_sosta = 0
		_andatura(1.0)
	if adesso > _fine_gesto + 400:
		for a in armi:
			if a is Equip.Piombo:
				(a as Equip.Piombo).quanto = _a_piombo(0.0)
	# in sella un gesto a corpo intero si fa in piedi: si alza, e verso la fine torna a sedersi
	ritto = move_toward(ritto, 1.0 if in_sella and _gambe and adesso < _intero - 160 else 0.0, dt / 0.13)
	if _posa_sella != null:
		_posa_sella.set("peso", 1.0 - ritto)
	if _prepara and adesso > _fine_gesto + 150:
		smetti()                              # il lancio è finito e nessuna tecnica ne ha preso il posto
	if _gambe and (_muove or in_sella) and adesso >= _intero:
		_gambe = false                        # si è messo a camminare a metà del gesto: le braccia lo finiscono, le gambe camminano
		_chiedi("giu", _posto, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	if in_sella:
		if _stato != "sella" and _albero != null:
			_stato = "sella"
			_albero.set("parameters/vel_base/scale", 1.0)
			_albero.set("parameters/base/transition_request", "sella")
		return
	if _albero != null:
		var stato := "fermo"
		var passo := 1.0
		if velocita > 3.6:
			stato = "corsa"
			passo = clampf(velocita / 6.5, 0.8, 1.5)
		elif _muove:
			stato = "camminata"
			passo = clampf(velocita / 2.0, 0.7, 1.6)
		elif adesso < _fine_gesto + IN_LOTTA:
			stato = "guardia"
		if stato != _stato:
			_stato = stato
			_albero.set("parameters/base/transition_request", stato)
		_albero.set("parameters/vel_base/scale", passo)
		return
	if _blocco > 0.0:
		_blocco -= dt
		if _blocco > 0.0:
			return
		_base = ""
	var voglio := "fermo"
	var ritmo := 1.0
	if velocita > 0.3:
		voglio = andatura(velocita)
		ritmo = ritmo_di(voglio, velocita)
	if voglio != _base:
		_base = voglio
		_suona(voglio, 0.2, ritmo)
	elif voglio != "fermo":
		player.speed_scale = ritmo


## La lotta è finita: si torna dritti subito. Dopo l'ultimo gesto la guardia si terrebbe ancora qualche secondo (IN_LOTTA).
func giu_la_guardia() -> void:
	smetti()
	_fine_gesto = 0


## Sta fermo e non fa niente.
func quieto() -> bool:
	return Gesti.ora() > _fine_gesto and not in_sella


## L'animazione va avanti solo quando lo dice chi la guida: Entita, che muove di rado chi è lontano. Fuori dal gioco (vetrina, banchi) ci pensa Godot da sé.
var _guidato := 0
func avanza(dt: float) -> void:
	var m: AnimationMixer = _albero if _albero != null else player
	if m == null:
		return
	if _guidato != m.get_instance_id():
		_guidato = m.get_instance_id()
		m.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if scheletro != null:
			# gli scheletri di Godot rifanno da capo tutte le ossa a ogni fotogramma se hanno un figlio che le ritocca, e di serie ne hanno uno (le ossa fisiche)
			for n in scheletro.get_children(true):
				if n is PhysicalBoneSimulator3D:
					scheletro.remove_child(n)
					n.queue_free()
			scheletro.set_process_internal(false)
	m.advance(dt)


## Passo o corsa, secondo quanto va svelto …
func andatura(velocita: float) -> String:
	return _corsa if velocita > 3.6 else _cammina


## … e a che ritmo (1 = com'è disegnata). Le bestie hanno le loro misure (bestia.gd).
func ritmo_di(quale: String, velocita: float) -> float:
	return clampf(velocita / 6.5, 0.8, 1.5) if quale == _corsa else clampf(velocita / 2.0, 0.7, 1.6)


## Fa un gesto alla velocità in cui è disegnato, o più in fretta se ha meno tempo (`entro` secondi), mai oltre Gesti.FRETTA. Quelli non ancora
## misurati (gesti.json) si stringono come prima dentro `entro`. Rende fra quanti secondi arriva a segno (0 = non si fa).
func fai(n: String, entro := 0.0) -> float:
	var nome := _nome(n)
	if player == null or morto or not player.has_animation(nome):
		return 0.0
	var m := Gesti.di(nome, famiglia)
	var lunga := player.get_animation(nome).length
	var serve := float(m.get("libero", lunga))        # quello che deve starci è il colpo: il ritorno in guardia può finire sotto il gesto dopo
	var vel := maxf(1.0, serve / entro) if entro > 0.0 else 1.0
	if not m.is_empty():
		vel = minf(vel, Gesti.FRETTA)
	var ora := Gesti.ora()
	_inizio = ora
	var in_corso := ora < _fine_gesto
	var segno := Gesti.segno(nome, famiglia)
	segno = (segno if segno >= 0.0 else A_SEGNO.get(nome, 0.25) * vel) / vel
	_a_segno = ora + int(1000.0 * segno)
	_a_terra = ora + int(1000.0 * float(m.terra) / vel) if m.has("terra") else 0
	_fine_gesto = ora + int(1000.0 * lunga / vel)
	_da_libero = ora + int(1000.0 * float(m.get("libero", lunga * 0.8)) / vel)
	var scia: Array = m.get("scia", [])
	_scia = Vector2i(ora + int(1000.0 * float(scia[0]) / vel), ora + int(1000.0 * float(scia[1]) / vel)) if scia.size() == 2 else Vector2i(ora, _fine_gesto)
	_prepara = false
	_vel_gesto = vel
	_tende = Vector2.ZERO
	_sosta = 0
	_sosta_data = (m.get("segni", []) as Array).size() != 1       # chi colpisce più volte ha i tempi contati: non si ferma
	if _albero != null:
		var prima := _posto
		_posto = 1 - _posto
		# un mostro con l'arma lunga pianta i piedi anche se è appena arrivato di corsa, ma non se deve ancora rincorrere (vedi `spostato`)
		_intero = 0 if famiglia_arma != "" and bersaglio_scappa else ora + int(1000.0 * float(m.get("intero", 0.0)) / vel)
		_gambe = not (_muove or in_sella) or _intero > ora      # in sella e camminando il gesto prende solo la parte alta: le gambe restano dove sono
		# chi taglia a metà un altro gesto ci mette un po' di più a entrare, sennò l'arma tornava in guardia in un lampo; mai però oltre metà della carica
		_entra[_posto] = clampf(segno * 0.4, 0.1, 0.18) if in_corso else 0.1
		for uno: AnimationNodeOneShot in _posti[_posto].entra:
			uno.fadein_time = _entra[_posto]
		for strato in ["giu", "su"]:
			_chiedi(strato, prima, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
			if strato == "giu" and not _gambe:
				continue
			(_posti[_posto][strato] as AnimationNodeAnimation).animation = nome
			_nei_posti[_posto] = nome
			_albero.set("parameters/vel_%s_%d/scale" % [strato, _posto], vel)
			_chiedi(strato, _posto, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		return segno
	player.speed_scale = 1.0
	player.play(nome, 0.1, vel)
	if player.current_animation_position > 0.0:
		player.seek(0.0)                       # lo stesso gesto due volte di fila: riparte
	_blocco = lunga / vel
	_base = ""
	return segno


## Il colpo è arrivato addosso a qualcuno: per `secondi` il gesto resta fermo lì, poi riprende. È quello che dà peso ai colpi da vicino.
func ferma_sul_colpo(secondi: float) -> void:
	var ora := Gesti.ora()
	if _albero == null or morto or _sosta_data or ora >= _fine_gesto or absf(ora - _a_segno) > 120:
		return
	_sosta_data = true
	var ms := int(secondi * 1000.0)
	_sosta = ora + ms
	_fine_gesto += ms
	_da_libero += ms
	_scia.y += ms
	if _a_terra > ora:
		_a_terra += ms
	if _tecnica_fino > ora:
		_tecnica_fino += ms
	if _intero > ora:
		_intero += ms
	_andatura(0.04)


## Il server l'ha mosso: chi sta colpendo con un'arma lunga sta ancora rincorrendo, e le gambe tornano a correre. Nei primi due decimi no: è la strada con cui è arrivato.
func spostato() -> void:
	if famiglia_arma != "" and _intero > 0 and Gesti.ora() > _inizio + 200:
		_intero = 0


## Il gesto in corso va a `quanto` della sua velocità.
func _andatura(quanto: float) -> void:
	for strato in ["giu", "su"]:
		_albero.set("parameters/vel_%s_%d/scale" % [strato, _posto], _vel_gesto * quanto)


## Il colpo grosso di un mostro, che parte fra `ms`: il gesto dell'arma si carica, resta in posa tendendosi e scatta in modo da arrivare a segno
## proprio allora. Chi non ha un gesto adatto (o non ha un corpo umano) fa il suo lancio.
func carica_colpo(ms: float, area := false) -> void:
	var come := "area" if area else "mira"
	var c: Array = CARICHE.get(famiglia_arma, {}).get(come, [])
	if player == null or c.is_empty() or not player.has_animation(String(c[0])):
		c = CARICHE.get(_tipo_arma, {}).get(come, [])
	if _albero == null or morto or c.is_empty() or not player.has_animation(String(c[0])):
		prepara_lancio(ms)
		return
	bersaglio_scappa = false                  # chi carica il colpo grosso sta fermo
	var dopo := maxi(0, int(ms - fai(String(c[0])) * 1000.0))
	_tende = Vector2(float(c[1]), float(c[2]))
	_a_segno += dopo
	_fine_gesto += dopo
	_da_libero += dopo
	_scia += Vector2i(dopo, dopo)
	_sosta_data = true
	_tecnica_fino = _da_libero
	scuoti(0.0, -5.0)


## La Postura si è spezzata: in ginocchio per `ms` millesimi, poi si rialza. Chi ha un'arma lunga ci si appoggia (tools/gesti/lunghe.py); le creature importate e le bestie fanno il principio del loro
## cadere, restano lì e tornano su; chi non ha niente di suo si piega e basta.
## Fin dove arriva il gesto della morte di chi non ne ha uno suo per cedere (parte della sua durata): lì è in ginocchio, o accucciato.
const CEDE := {"golem": 0.32, "yeti": 0.42, "mannaro": 0.33}
var _in_ginocchio := 0                   # fin quando
func cede(ms: float) -> void:
	if morto or not is_inside_tree():
		return
	_in_ginocchio = 0
	var gesto := famiglia_arma + "_cede"
	if _albero != null and famiglia_arma != "" and player.has_animation(gesto):
		smetti()
		bersaglio_scappa = false
		var dopo := maxi(0, int(ms - fai(gesto) * 1000.0))
		_tende = Vector2(0.62, 2.08)
		_a_segno += dopo
		_fine_gesto += dopo
		_da_libero += dopo
		_sosta_data = true
		_tecnica_fino = _da_libero
		_in_ginocchio = Gesti.ora() + int(ms)
		return
	var resta := ms / 1000.0
	_in_ginocchio = Gesti.ora() + int(ms)
	if _albero == null and player != null and player.has_animation(_nome("morte")):
		var nome := _nome("morte")
		var giu := player.get_animation(nome).length * float(CEDE.get(famiglia, 0.5)) / 1.25
		player.speed_scale = 1.0
		player.play(nome, 0.14, 1.25)
		_blocco = resta
		_base = ""
		_fine_gesto = Gesti.ora() + int(ms)
		var t := create_tween()
		t.tween_interval(giu)
		t.tween_callback(_cede_ferma.bind(nome, 0.0))
		t.tween_interval(maxf(0.1, resta - giu * 2.6))
		t.tween_callback(_cede_ferma.bind(nome, -0.8))
		return
	var p := create_tween()
	p.tween_property(self, "rotation:x", 0.32, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.parallel().tween_property(self, "position:y", -0.10 * altezza * scale.y, 0.30)
	p.tween_interval(maxf(0.1, resta - 0.85))
	p.tween_property(self, "rotation:x", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
	p.parallel().tween_property(self, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_SINE)


func _cede_ferma(nome: String, vel: float) -> void:
	if morto or player.current_animation != nome:
		return
	if vel == 0.0:
		player.speed_scale = 0.0
	else:
		player.speed_scale = 1.0
		player.play(nome, -1.0, vel)


## Il disegno di una carica si stira solo fra `_tende`: prima e dopo va alla sua velocità, lì in mezzo quanto basta per arrivare in tempo.
func _tendi(adesso: int) -> void:
	var p := float(_albero.get(SU[_posto][4]))
	var segno := Gesti.segno(_nei_posti[_posto])
	var manca := (_a_segno - adesso) / 1000.0
	var vel := 1.0
	if p < _tende.y:
		if p >= _tende.x:
			vel = clampf((_tende.y - p) / maxf(manca - (segno - _tende.y), 0.01), 0.02, 1.5)
	elif p < segno:
		vel = clampf((segno - p) / maxf(manca, 0.01), 0.7, 1.5)
	else:
		_tende = Vector2.ZERO
	_andatura(vel)


## Quanto pesa adesso, dalla vita in su, il gesto di un posto (0 = niente, 1 = tutto): come lo sfuma l'albero.
func _peso_gesto(k: int) -> float:
	var b: Array = SU[k]
	if not _albero.get(b[0]):
		return 0.0
	if _albero.get(b[1]):
		return clampf(1.0 - float(_albero.get(b[2])) / float(_entra[k]), 0.0, 1.0)
	return clampf(float(_albero.get(b[3])) / 0.2, 0.0, 1.0)


## A ogni fotogramma, fra l'animazione e i ritocchi di posa_arma.gd, finché c'è un gesto in corso:
## - **il busto resta dove il gesto lo vuole** anche se le gambe camminano o si è in sella. Le ossa della schiena sono disegnate sopra il
##   bacino del gesto (voltato, chinato); sopra quello della corsa il colpo partiva storto. La vita si torce di quanto manca;
## - il bastone segue la mano invece di stare a piombo, e la mano tiene la corda dell'arco da quando a quando dice il gesto (`corda`);
## - nei colpi a due mani la sinistra sta davvero sull'arma, su ogni corpo (`due`: vedi PosaArma._seconda_mano).
func _dopo_animazione(sk: Skeleton3D) -> void:
	if sk == null or _albero == null:
		return
	if not _albero.active and famiglia_arma != "" and not armi.is_empty():        # le strisce del bestiario tengono fermo il gesto nudo: anche lì l'arma segue la mano
		(armi[0] as Equip.Piombo).quanto = _a_piombo(0.0 if Gesti.di(player.assigned_animation).is_empty() else 1.0)
		return
	if Gesti.ora() > _fine_gesto + 400 and not _corda_era:
		return
	var qui := sk.get_bone_pose_rotation(_i_hips)
	var voluto := qui
	var disegnato := 0.0          # quanto pesa un gesto di quelli nuovi, che comandano anche l'arma
	var corda := 0.0
	var freccia := false
	var due := 0.0
	for k in range(2):
		var w := _peso_gesto(k)
		if w <= 0.001 or _nei_posti[k] == "":
			disegnato *= 1.0 - w
			continue
		var a := player.get_animation(_nei_posti[k])
		var t := float(_albero.get(SU[k][4]))
		var traccia: int = _traccia_bacino(_nei_posti[k], a)
		if traccia >= 0:
			voluto = voluto.slerp(a.rotation_track_interpolate(traccia, t), w)
		var m := Gesti.di(_nei_posti[k])
		disegnato = lerpf(disegnato, 0.0 if m.is_empty() else 1.0, w)
		var d: Array = m.get("due", [])
		if d.size() == 2:
			due = maxf(due, w * smoothstep(float(d[0]) - 0.14, float(d[0]), t) * (1.0 - smoothstep(float(d[1]), float(d[1]) + 0.14, t)))
		var c: Array = m.get("corda", [])
		if c.size() == 2 and w > 0.5:
			corda = 1.0 if t >= float(c[0]) and t < float(c[1]) else 0.0
			freccia = t >= float(m.get("freccia", c[0])) and t < float(c[1])
	_posa.set("seconda", due if _tipo_arma in ["sword", "staff", "scythe"] else 0.0)
	_posa.set("bastone", _tipo_arma in ["staff", "scythe"])
	var torta := qui.angle_to(voluto)
	if torta > 1.4:
		voluto = qui.slerp(voluto, 1.4 / torta)                # la vita non si torce oltre 80 gradi (chi gira su sé stesso muove anche le gambe: `intero`)
	if torta > 0.01 and _i_spine_1 >= 0:
		var s := sk.get_bone_pose_rotation(_i_spine)
		var s1 := sk.get_bone_pose_rotation(_i_spine_1)
		var meta := voluto * s                                 # come deve stare la schiena, visto dall'osso sotto il bacino
		var mezzo := Quaternion.IDENTITY.slerp(qui.inverse() * voluto, 0.5) * s
		sk.set_bone_pose_rotation(_i_spine, mezzo)
		sk.set_bone_pose_rotation(_i_spine_1, (qui * mezzo).inverse() * meta * s1)
	for a in armi:
		if a is Equip.Piombo:
			(a as Equip.Piombo).quanto = _a_piombo(disegnato)
		elif a.has_meta("corda") and (disegnato > 0.0 or _corda_era):
			var cd := a.get_meta("corda") as Equip.Corda
			cd.tiro = corda
			cd.in_mano = freccia
			_corda_era = corda > 0.0 or freccia


## Quanto sta a piombo il bastone mentre un gesto pesa `gesto` (0-1). Lascia la verticale solo quando il gesto comanda quasi del tutto: a mezza
## strada la cima sbandava di sessanta gradi. In sella, fermo, è dritto del tutto: inclinato come a piedi passava a un palmo dalla testa.
func _a_piombo(gesto: float) -> float:
	return (1.0 if in_sella else 0.85) * (1.0 - pow(gesto, 5.0))


static var _bacini: Dictionary = {}
func _traccia_bacino(nome: String, a: Animation) -> int:
	var chiave := modello + "|" + nome
	if not _bacini.has(chiave):
		_bacini[chiave] = -1
		for i in range(a.get_track_count()):
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(i)).ends_with(":hips"):
				_bacini[chiave] = i
	return _bacini[chiave]


## Le tecniche delle Vie che si fanno col gesto di un'altra (le due Vie di una classe non si vedono mai sulla stessa persona).
const GESTO_COME := {"cerchio_saette": "fendente", "cavalca_fulmine": "carica", "colpo_roccia": "martello_monte", "cuore_monte": "grido_guerra",
	"freccia_piantata": "colpo_rapido", "ventaglio_frecce": "ventaglio", "luna_cacciatore": "eclissi", "cielo_frecce": "pioggia_frecce",
	"andana": "mulinello", "cerchio_sangue": "mulinello", "sete_rossa": "luna_rossa",
	"punta_osso": "dardo_osso", "eruzione_ossa": "teschio_urlante", "filo_anime": "dardo_osso", "corteo_perduti": "teschio_urlante", "ponte_vivi": "ora_morti", "traghettatore": "signore_ossa"}


## I colpi base fatti di fila: ogni gesto comincia dove quello prima è finito (tools/gesti: «la catena» di lama.py, ombra.py, mietitore.py). Dopo CATENA_MS senza colpire si ricomincia dal primo.
const CATENE := {"squarcio": ["squarcio", "strappo", "calata"], "folgorata": ["folgorata", "strappo", "calata"], "martello_monte": ["martello_monte", "rimbalzo"],
	"colpo_rapido": ["colpo_rapido", "ritorno_lame", "affondo_ombra"],
	"falciata": ["falciata", "giro_falce"], "primo_taglio": ["primo_taglio", "giro_falce", "calata_falce"], "mulinello": ["mulinello", "mulinello_via"], "vena_aperta": ["vena_aperta", "vena_lama"]}
const CATENA_DA := {"mulinello": 1}          # finita la catena si riparte da qui, non dal primo: la falce che gira non torna in guardia fra un giro e l'altro
const CATENA_MS := 1900
var _catena_i := 0
var _catena_di := ""
var _catena_fino := 0


## Va chiamata una volta per tecnica, prima di chiedere tempi e gesto: chi colpisce ancora con la stessa va avanti di un anello.
func incatena(id: String) -> void:
	id = GESTO_COME.get(id, id)
	if not CATENE.has(id):
		return
	_catena_i = _catena_i + 1 if _catena_di == id and Gesti.ora() < _catena_fino else 0
	if _catena_i >= (CATENE[id] as Array).size():
		_catena_i = int(CATENA_DA.get(id, 0))
	_catena_di = id
	_catena_fino = Gesti.ora() + CATENA_MS


## A che anello della catena è arrivata questa tecnica (0 = il primo, o non ne ha una).
func anello(id: String) -> int:
	return _catena_i if _catena_di == GESTO_COME.get(id, id) else 0


## Il gesto disegnato per una tecnica: il suo id, o `id__arco` con l'arco in mano. "" = non ce n'è uno.
func gesto_di(id: String) -> String:
	if player == null or _albero == null:
		return ""
	id = GESTO_COME.get(id, id)
	if CATENE.has(id) and _catena_di == id:
		id = CATENE[id][_catena_i]
	if _tipo_arma == "bow" and player.has_animation(id + "__arco"):
		return id + "__arco"
	return id if player.has_animation(id) else ""


## Fa il gesto di una tecnica; se non ne ha uno suo, uno dell'attacco normale (`colpo`) o quello del lancio.
func tecnica(id: String, colpo: bool) -> void:
	var g := gesto_di(id)
	if g != "":
		fai(g)
		scuoti(3.0 if _att_i % 2 == 0 else -3.0, -6.0)
	elif colpo:
		attacca()
	else:
		lancia()
	_tecnica_fino = _da_libero


## Quanto deve aspettare la regia di una tecnica (effetti, suoni, colpi) perché il gesto arrivi a segno: la regia, da sola, fa cadere il
## suo colpo dopo `arriva` secondi (SuoniLotta.ARRIVO).
func ritardo(id: String, arriva: float) -> float:
	var g := gesto_di(id)
	return maxf(0.0, Gesti.segno(g) - arriva) if g != "" else 0.0


## Quanto dopo il primo arriva l'i-esimo colpo di una tecnica che ne dà più d'uno.
func colpo_dopo(id: String, i: int) -> float:
	# (quelle a ondate le conta il server: i loro `segni` sono le ondate, non i colpi di una)
	var segni: Array = Gesti.di(gesto_di(id)).get("segni", []) if i > 0 and int(Dati.SKILLS.get(id, {}).get("waves", 1)) <= 1 else []
	return float(segni[mini(i, segni.size() - 1)]) - float(segni[0]) + 0.09 * maxi(0, i - segni.size() + 1) if segni.size() > 1 else 0.09 * i


## Mentre si prepara un incantesimo: le mani raccolgono la luce, ad anello, finché `smetti` o il gesto della tecnica non lo interrompe.
func prepara_lancio(ms: float) -> void:
	if _albero == null or not player.has_animation("lancio"):
		lancia()
		return
	fai("lancio")
	_prepara = true
	_fine_gesto = Gesti.ora() + int(ms)
	_da_libero = 0
	_scia = Vector2i.ZERO
	scuoti(0.0, -4.0)


## Lascia a metà il gesto in corso (un lancio interrotto): si torna in guardia sfumando.
func smetti() -> void:
	if Gesti.ora() < _in_ginocchio:            # il lancio che lo Squilibrio ha interrotto: è già andato giù
		return
	if _albero != null:
		for strato in ["giu", "su"]:
			_chiedi(strato, _posto, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	_fine_gesto = mini(_fine_gesto, Gesti.ora())
	_a_terra = 0
	_tende = Vector2.ZERO
	_prepara = false
	_tecnica_fino = 0
	_scia = Vector2i.ZERO


func _chiedi(strato: String, posto: int, che: int) -> void:
	if che == AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT and not _albero.get("parameters/%s_%d/active" % [strato, posto]):
		return
	_albero.set("parameters/%s_%d/request" % [strato, posto], che)


## È in corso il gesto di una tecnica che non va ancora tagliato? Un attacco normale, intanto, non fa il suo.
func impegnato() -> bool:
	return Gesti.ora() < _tecnica_fino


## Il colpo finale non era pronto e la lama scivola via, o l'ha preso una botta (`botta`): il corpo cede un istante e si riprende. Finché dura l'attacco normale non fa il suo gesto.
func inciampa(botta := false) -> void:
	if morto or player == null or in_sella:
		return
	var g := ("barcolla_" if botta else "inciampo_") + String(NOMI_ARMI.get(_tipo_arma, "pugni"))
	if _albero != null and player.has_animation(g):
		fai(g)
		_tecnica_fino = _da_libero
	else:
		fai("colpito", 0.45)
	scuoti(4.0 if _att_i % 2 == 0 else -4.0, 7.0)


## Si raccoglie: un ginocchio a terra e la mano libera che cerca (tools/gesti/raccolta.py). Vene e cristalli invece si spaccano con l'arma: `attacca`.
func cogli() -> void:
	if morto or player == null or in_sella:
		return
	var g := "cogli_" + String(NOMI_ARMI.get(_tipo_arma, "pugni"))
	if _albero != null and player.has_animation(g):
		fai(g)


func con_arco() -> bool:
	return _tipo_arma == "bow"


## Uno strattone alle stoffe sciolte (un colpo dato, un lancio, un colpo preso): x di lato, y avanti (negativo = la stoffa
## va indietro). La molla di _soffia lo smorza in mezzo secondo.
func scuoti(x: float, y: float) -> void:
	_spinta_v += Vector2(x, y)


## Chi sta più in là di dove arriva questo attacco (`fino`, in gesti.json) si colpisce con uno che ci arriva: l'affondo dell'arma, o quello lungo.
func _che_arriva(gesto: String) -> String:
	if famiglia_arma == "" or player == null:
		return gesto
	for quale: String in [gesto, famiglia_arma + "_1", famiglia_arma + "_1_lungo"]:
		if player.has_animation(quale) and bersaglio_a <= float(Gesti.di(quale).get("fino", INF)):
			return quale
	return gesto


## L'attacco normale: i gesti dell'arma uno dopo l'altro. Rende fra quanti secondi arriva a segno.
func attacca() -> float:
	if attacchi.is_empty():
		return 0.0
	var gesto := _che_arriva(attacchi[_att_i % attacchi.size()])
	if in_sella and player != null and player.has_animation("sella_" + String(NOMI_ARMI.get(_tipo_arma, ""))):
		gesto = "sella_" + String(NOMI_ARMI[_tipo_arma])
	_att_i += 1
	var misurato := not Gesti.di(gesto, famiglia).is_empty()
	var segno := fai(gesto, ritmo * 0.96 if misurato else 0.8)
	scuoti(3.5 if _att_i % 2 == 0 else -3.5, -5.5)
	if _tipo_arma == "bow" and not misurato:
		tira_arco()
	return segno


## Quanti secondi mancano perché il gesto in corso arrivi a segno (0 = già arrivato, o niente in corso).
func manca_al_colpo() -> float:
	return clampf((_a_segno - Gesti.ora()) / 1000.0, 0.0, 0.8)


func lancia() -> float:
	scuoti(0.0, -6.0)
	return fai(_lancio, 0.9)


func colpito() -> void:
	scuoti(0.0, 3.0)
	if Gesti.ora() >= _fine_gesto and (_albero != null or _blocco <= 0.0):
		var fine := _fine_gesto
		fai("colpito", 0.45)
		_da_libero = fine              # un sobbalzo si può sempre interrompere


## Un guerriero vuoto che perde vita (`vita` = quanta gliene resta, 0…1) si apre: più crepe, più larghe, con il fuoco che ci passa.
func stato(vita: float) -> void:
	if cavo == "" or morto or absf(vita - _vita_vista) < 0.004:
		return
	var preso := vita < _vita_vista
	_vita_vista = vita
	var mi := scheletro.get_node_or_null("personaggio") as MeshInstance3D
	if mi == null:
		return
	mi.set_instance_shader_parameter("ferite", clampf(1.0 - vita, 0.0, 1.0))
	if preso and is_inside_tree():
		if _soffio != null:
			_soffio.kill()
		_soffio = create_tween()                  # e a ogni colpo la brace soffia
		_soffio.tween_method(func(x: float) -> void: mi.set_instance_shader_parameter("fuoco", x), 2.3, 1.0, 0.5)


func muori() -> void:
	if morto:
		return
	if has_meta("colosso"):                    # un Esattore si dissolve da sé (incursione.gd); le sue cose vanno giù nel pavimento
		morto = true
		if not has_meta("esattore") and is_inside_tree():
			var via := create_tween()
			via.tween_property(self, "scale", Vector3(1.15, 0.02, 1.15), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			via.parallel().tween_property(self, "rotation:y", rotation.y + 0.7, 0.45)
		return
	_segno_elite(false)
	if cavo != "" and Cocci.rompi(self, colpito_da, colpito_forza) != null:
		morto = true
		return
	if _albero != null:
		for strato in ["giu", "su"]:
			for k in range(2):
				_chiedi(strato, k, AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
		_albero.set("parameters/vel_base/scale", 1.0)
		_albero.set("parameters/base/transition_request", "morte")
		_stato = "morte"
		morto = true
		return
	if player != null and player.has_animation(_nome("morte")):
		player.speed_scale = 1.0
		player.play(_nome("morte"), 0.1)
	else:
		var t := create_tween()
		t.tween_property(self, "rotation:x", -PI * 0.5, 0.5)
	morto = true


## Chi è scaraventato via non si accascia piano: il gesto della morte va più svelto (sbalzo.gd).
## La prima parte, in cui chi muore sta ancora in piedi, si salta: in aria non c'è tempo.
func crolla(svelto: float) -> void:
	if _albero == null:
		_svelto(svelto)                       # le bestie cominciano subito a cadere
		return
	_svelto(SALTA_MORTE / 0.09)
	create_tween().tween_callback(_svelto.bind(svelto)).set_delay(0.09)


const SALTA_MORTE := 0.42                 # secondi del gesto della morte prima che le gambe cedano
func _svelto(v: float) -> void:
	if not morto:
		return
	if _albero != null:
		_albero.set("parameters/vel_base/scale", v)
	elif player != null:
		player.speed_scale = v


func rialza() -> void:
	morto = false
	_segno_elite(true)
	if cavo != "":
		Cocci.ricomponi(self)
	if _albero != null:
		_stato = "fermo"
		_albero.set("parameters/base/transition_request", "fermo")
		return
	rotation.x = 0.0
	_blocco = 0.0
	_base = ""
	_suona("fermo", 0.2)


## Le pietre sollevate attorno a élite e capi (segno_terra.gd) cadono quando muore.
func _segno_elite(acceso: bool) -> void:
	var s := SegnoTerra.di(self)
	if s != null:
		if acceso:
			s.accendi()
		else:
			s.spegni()


# ------------------------------------------------------------------ figure dei mostri senza modello
## Lanterna spettrale che fluttua.
static func lanterna_spettrale(colore: Color, scala := 1.0) -> Personaggio:
	var p := Personaggio.new()
	var corpo := Node3D.new()
	corpo.position.y = 1.5 * scala
	p.add_child(corpo)
	var ferro := Edifici.mat(Color(0.1, 0.08, 0.08), 0.6, 0.5)
	Edifici.scatola(Vector3(0.5, 0.7, 0.5) * scala, Vector3.ZERO, Edifici.mat(colore.lightened(0.3), 0.5, 0.0, 4.0), corpo)
	Edifici.cilindro(0.0, 0.45 * scala, 0.3 * scala, Vector3(0, 0.5 * scala, 0), ferro, corpo, 4).rotation.y = PI / 4.0
	Edifici.scatola(Vector3(0.6, 0.08, 0.6) * scala, Vector3(0, -0.38 * scala, 0), ferro, corpo)
	for i in range(3):
		Edifici.scatola(Vector3(0.05, 0.5 - i * 0.1, 0.05) * scala, Vector3((i - 1) * 0.16, -0.7 + i * 0.03, 0) * scala, Edifici.mat(Color(0.7, 0.15, 0.1), 0.8), corpo)
	var t := p.create_tween().set_loops()
	t.tween_property(corpo, "position:y", 1.75 * scala, 1.1).set_trans(Tween.TRANS_SINE)
	t.tween_property(corpo, "position:y", 1.5 * scala, 1.1).set_trans(Tween.TRANS_SINE)
	p.altezza = 2.3 * scala
	return p


## Ombra: sagoma scura semitrasparente con occhi accesi.
static func ombra(colore: Color, scala := 1.0) -> Personaggio:
	var p := Personaggio.sagoma(colore, scala, 1.9)
	for n in p.get_children():
		var mi := n as MeshInstance3D
		if mi != null and mi.mesh is CapsuleMesh:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(colore.r * 0.4, colore.g * 0.4, colore.b * 0.5, 0.72)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.emission_enabled = true
			m.emission = Color(0.25, 0.1, 0.45)
			m.emission_energy_multiplier = 0.6
			mi.material_override = m
	return p


## Obelisco: monolite con rune, schegge in orbita e frantumazione (vedi `obelischi.gd`).
static func obelisco(colore: Color, scala := 1.0) -> Personaggio:
	var o: Personaggio = load("res://script/obelischi.gd").crea(colore, scala)
	return o

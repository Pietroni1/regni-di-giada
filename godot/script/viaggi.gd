class_name Viaggi
extends Control
## Viaggi verso le mappe lontane e Arena. Messaggi del server: `viaggio` (la Viandante Lu e l'Araldo dell'Arena), `arena`
## (classifica della sessione), `arena_k` (uccisioni).   sentieri.gd = la finestra delle mete · riquadro_arena.gd = la classifica

var gioco
var sentieri: Sentieri
var riquadro_arena: RiquadroArena
var _in_arena := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	riquadro_arena = RiquadroArena.new()
	riquadro_arena.gioco = gioco
	add_child(riquadro_arena)
	sentieri = Sentieri.new()
	gioco.hud.finestre.aggiungi(sentieri)
	Rete.su("viaggio", _su_viaggio)
	Rete.su("arena", _su_arena)
	Rete.su("arena_k", _su_uccisione)
	Rete.su("pos", _su_arrivo)


func _su_arena(m: Dictionary) -> void:
	_in_arena = int(m.get("fuori", 0)) != 1
	riquadro_arena.metti(m if _in_arena else {})


## Chi arriva a una porta dell'Arena, o ci rinasce, guarda il campo: la visuale gli va alle spalle, fuori dalla nicchia. Rimasta girata com'era, una volta su
## quattro aveva la porta davanti agli occhi.
func _su_arrivo(m: Dictionary) -> void:
	if gioco.me == null or not Mappe.in_arena(float(m.x), float(m.z)) or (_in_arena and not m.has("alive")):          # (dentro, `pos` senza `alive` è solo il server che corregge un passo)
		return
	var arena: Dictionary = Mappe.definizioni().arena
	var d := Vector2(float(m.x) - float(arena.cx), float(m.z) - float(arena.cz))
	if absf(d.length() - float(arena.distNicchia)) < float(arena.nicchia):
		gioco.yaw = atan2(d.x, d.y)
		gioco.me.r = gioco.yaw + PI


func _su_viaggio(m: Dictionary) -> void:
	sentieri.metti(m)
	var png = gioco.ents.get(int(m.get("npc", 0)))
	if png != null and String(png.info.get("role", "")) == "araldo":
		return                                   # l'Araldo parla prima dell'Arena: ai viaggi si arriva dal suo pulsante (onori.gd)
	gioco.hud.finestre.servizio(m, "Ai Sentieri Lontani", sentieri, sentieri.apri)


func _su_uccisione(m: Dictionary) -> void:
	var io_nome: String = gioco.me.nome if gioco.me != null else ""
	var testo := String(m.get("m", ""))
	var colore := Color(1.0, 0.7, 0.45)
	if String(m.get("a", "")) == io_nome:
		colore = Color(1.0, 0.85, 0.35)
		Suoni.suona("critico", -4.0, 0.8)
	elif String(m.get("v", "")) == io_nome:
		colore = Color(1.0, 0.45, 0.4)
	gioco.hud.riga_chat(testo, colore)
	ArenaLoto.onda()
	if String(m.get("a", "")) == io_nome or String(m.get("v", "")) == io_nome or int(m.get("s", 0)) >= 3:
		gioco.hud.avvisa(testo)

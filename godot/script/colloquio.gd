class_name Colloquio
extends Finestra
## Quello che dice un abitante che non vende e non affida missioni (guardie, veterano, altare, maestro).

var gioco
var _ruolo: Label
var _testo: Label
var _cambia: Control = null              # «Passa alla Via…»: solo dal Maestro, per chi ne ha già una


func _init() -> void:
	super("dialogo", "", "voce", 520)
	posto = Vector2(0.5, 0.86)


func costruisci() -> void:
	_ruolo = Stile.una_riga("", 16, Stile.GIADA_CHIARA)
	corpo.add_child(_ruolo)
	_testo = Stile.testo("", 18, Stile.TESTO)
	corpo.add_child(_testo)


## `n` arriva come «Nome — Mestiere».
func mostra(m: Dictionary) -> void:
	var n := String(m.get("n", ""))
	titolo.text = n.get_slice(" — ", 0)
	_ruolo.text = n.get_slice(" — ", 1) if n.contains(" — ") else ""
	_ruolo.visible = _ruolo.text != ""
	_testo.text = String(m.get("m", ""))
	if _cambia != null:
		_cambia.queue_free()
		_cambia = null
	var via: Dictionary = Dati.VIE.get(String(m.get("via", "")), {}) if m.get("via") != null else {}
	if not via.is_empty():
		var v := Stile.colonna(6)
		v.add_child(Stile.testo("%s: %s" % [via.name, via.get("gioca", "")], 16, Stile.GIADA_CHIARA))
		var quale := String(m.via)
		var b := Pezzi.sicuro("Passa alla %s" % via.name, "", "Sicuro? Premi ancora", func() -> void:
			Rete.manda({"t": "via", "v": quale})
			chiudi())
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
		corpo.add_child(v)
		_cambia = v
	apri()

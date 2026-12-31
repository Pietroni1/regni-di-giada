class_name Colloquio
extends Finestra
## Quello che dice un abitante che non vende e non affida missioni (guardie, veterano, altare, maestro).

var gioco
var _ruolo: Label
var _testo: Label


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
	apri()

class_name Gesti
## Le misure dei gesti d'attacco, alla velocità in cui sono disegnati (vedi note/gesti.md): quanto durano (`dura`), quando arrivano a segno
## (`segni`), da quando se ne può attaccare un altro (`libero`), quando l'arma lascia la scia (`scia`: [da, a]), la corda dell'arco (`corda`,
## `freccia`), fino a quando comanda anche le gambe di chi cammina (`intero`).
## Le scrivono gli attrezzi che fanno i gesti: `dati/gesti.json` le persone (tools/gesti/), `dati/gesti_bestie.json` bestie e mostri.

const FRETTA := 1.35               # un gesto non si accelera mai più di così
static var _misure: Dictionary = {}
static var _letti := false
static var _t := 0.0


## L'orologio dei combattimenti, in millisecondi: scorre col gioco, non col computer. Così gesti, scie e colpi in volo restano insieme anche
## quando l'immagine si ferma un istante sul colpo, e nei filmati, dove ogni fotogramma costa più di quanto dura. Lo manda avanti Rete.
static func ora() -> int:
	return int(_t)


static func passa(dt: float) -> void:
	_t += dt * 1000.0


## Le misure di un gesto; vuoto se nessuno l'ha misurato. `famiglia`: "" le persone, sennò la specie («lupo») o il file della creatura.
static func di(nome: String, famiglia := "") -> Dictionary:
	if not _letti:
		_letti = true
		for f in ["gesti", "gesti_bestie"]:
			var testo := FileAccess.get_file_as_string("res://dati/%s.json" % f) if FileAccess.file_exists("res://dati/%s.json" % f) else ""
			var letto: Variant = JSON.parse_string(testo) if testo != "" else null
			if letto is Dictionary:
				_misure.merge(letto, true)
	return _misure.get(nome if famiglia == "" else famiglia + ":" + nome, {})


## Quando arriva a segno la prima volta, a velocità naturale (-1 = non si sa).
static func segno(nome: String, famiglia := "") -> float:
	var s: Array = di(nome, famiglia).get("segni", [])
	return float(s[0]) if not s.is_empty() else -1.0

class_name Gesti
## Le misure dei gesti d'attacco, alla velocità in cui sono disegnati (vedi note/gesti.md): quanto durano (`dura`), quando arrivano a segno
## (`segni`), da quando se ne può attaccare un altro (`libero`), quando l'arma lascia la scia (`scia`: [da, a]).
## Le scrivono gli attrezzi che fanno i gesti: `dati/gesti.json` le persone (tools/gesti/), `dati/gesti_bestie.json` bestie e mostri.

const FRETTA := 1.35               # un gesto non si accelera mai più di così
static var _misure: Dictionary = {}
static var _letti := false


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

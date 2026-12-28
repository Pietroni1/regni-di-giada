class_name SuoniLotta
extends Node
## Che cosa si sente quando si combatte: il gesto (l'arma nell'aria), il colpo (l'arma su ciò di cui è fatto chi lo prende), e per ogni
## tecnica la sua ricetta, a tempo con la regia che si vede (tecniche.gd, tecniche_destriero.gd, effetti.gd).
## I suoni sono in res://suoni/lotta, fatti da tools/suoni/lotta.py; qui si decide quali, dove, quando e quanto forte.
## Nelle tabelle i tempi dicono **quando si deve sentire il culmine**, contando da quando arriva l'evento: quanto prima far partire
## il file lo sa CULMINE. Chi gioca si sente addosso; gli altri nel punto dove sono, più piano.

var gioco

## Dove sta il colpo dentro ogni file (secondi; misurati: gli altri cominciano già col colpo). Se manca il tempo si parte da metà file.
const CULMINE := {
	"fendente": 0.10, "pugnale": 0.05, "pugno": 0.06, "arco": 0.06, "lama_cade": 0.15, "lancia_luce": 0.13, "ombra_passo": 0.25,
	"ombra_lama": 0.06, "luce_dardo": 0.04, "carica": 0.20, "ventaglio": 0.08, "sigillo": 0.42, "marchio_scoppia": 0.07, "esecuzione": 0.12,
	"vortice": 1.10, "scudo": 0.16, "onda": 0.11, "fiamma": 0.10, "bronzo": 0.30, "cura": 0.16, "ciclone": 0.70, "meditazione": 0.50, "terra": 0.12,
	"stelle": 0.14, "frecce_pioggia": 0.12, "drago_ruggito": 0.28, "suprema_carica": 0.93, "suprema_lama": 0.04, "suprema_ombra": 0.10,
	"suprema_mistico": 0.12, "risveglio_lama": 0.42, "risveglio_ombra": 0.72, "risveglio_monaco": 0.78, "risveglio_mistico": 0.85, "raccoglie": 1.15,
}

## Le tecniche: [quando, suono, dB, dove, intonazione]. Dove: "io" chi la usa, "lui" il bersaglio o il centro dell'area, "la" dove finisce
## uno scatto. L'arrivo dell'arma sul bersaglio non sta qui ma in ARRIVO (si sente solo se il colpo prende qualcuno).
const TECNICHE := {
	# — Lama
	"squarcio": [[0.06, "fendente", -4.5, "io", 1.0], [0.16, "fendente", -11.5, "io", 1.14]],
	"fendente": [[0.08, "fendente", -3.5, "io", 0.84], [0.20, "fendente", -7.5, "io", 0.96]],
	"affondo_ira": [[0.16, "carica", -5.0, "io", 1.0], [0.20, "martello", -7.0, "lui", 1.25], [0.22, "scossa", -9.0, "lui", 0.8]],
	"carica": [[0.13, "carica", -2.0, "io", 0.95], [0.16, "roccia", -9.0, "la", 1.15]],
	"lama_tuono": [[0.10, "fendente", -5.5, "io", 0.9], [0.20, "tuono_colpo", -1.5, "lui", 1.0], [0.32, "scossa", -6.5, "lui", 1.0], [0.54, "scossa", -10.5, "lui", 1.1], [0.86, "scossa", -11.5, "lui", 1.2]],
	"radici_monte": [[0.02, "roccia", -5.5, "io", 1.1], [0.22, "terra", -0.5, "io", 1.0], [0.40, "bronzo", -12.5, "io", 0.7]],
	"martello_monte": [[0.20, "martello", -1.0, "lui", 1.0], [0.62, "roccia", -10.0, "lui", 1.1]],
	"falciata_sella": [[0.09, "fendente", -4.0, "io", 0.8], [0.18, "fendente", -10.0, "io", 0.95]],
	"carica_travolgente": [[0.15, "carica", -2.5, "io", 0.85], [0.24, "roccia", -7.5, "la", 1.0], [0.26, "scossa", -8.5, "la", 1.0]],
	"impennata_ferro": [[0.40, "martello", -3.0, "io", 0.95], [0.44, "scossa", -8.0, "io", 1.0], [0.62, "roccia", -12.0, "io", 1.0]],
	"galoppo_tuono": [[0.15, "carica", -3.0, "io", 0.85], [0.27, "tuono_colpo", -4.0, "la", 1.0], [0.67, "tuono_colpo", -7.0, "la", 1.06], [1.07, "tuono_colpo", -6.0, "la", 0.94]],
	# — Ombra, coi pugnali
	"colpo_rapido": [[0.03, "pugnale", -3.0, "io", 1.0]],
	"ventaglio": [[0.06, "ventaglio", -3.0, "io", 1.0]],
	"taglio_netto": [[0.07, "pugnale", -5.0, "io", 0.9], [0.12, "ombra_lama", 0.0, "lui", 0.9]],
	"colpo_gola": [[0.03, "pugnale", -3.0, "io", 1.15], [0.05, "ombra_lama", -4.0, "lui", 1.2]],
	"taglio_finale": [[0.12, "esecuzione", -1.0, "lui", 1.0]],
	"danza_lame": [[0.04, "ombra_lama", -4.0, "lui", 1.0], [0.02, "pugnale", -7.0, "io", 1.0], [0.34, "ombra_lama", -5.0, "lui", 1.06], [0.32, "pugnale", -8.0, "io", 1.05],
		[0.64, "ombra_lama", -4.0, "lui", 0.97], [0.62, "pugnale", -8.0, "io", 0.95], [0.94, "ombra_lama", -2.0, "lui", 0.86], [0.92, "pugnale", -6.0, "io", 0.9]],
	"passo_ombra": [[0.12, "ombra_passo", -3.5, "la", 1.0], [0.16, "ombra_lama", -7.5, "lui", 1.05]],
	"freccia_perforante": [[0.07, "pugnale", -5.0, "io", 0.9], [0.12, "ombra_lama", 0.0, "lui", 0.95]],
	"pioggia_frecce": [[0.04, "ombra_lama", -2.0, "lui", 1.05], [0.34, "ombra_lama", -3.0, "lui", 1.0], [0.64, "ombra_lama", -3.0, "lui", 1.08], [0.94, "ombra_lama", -1.0, "lui", 0.9]],
	"ala_vento": [[0.12, "carica", 2.5, "io", 1.15]],
	"lame_galoppo": [[0.06, "ventaglio", -3.0, "io", 1.05]],
	"passaggio_tagliente": [[0.12, "carica", -4.5, "io", 1.05], [0.14, "ombra_lama", -2.5, "lui", 1.0], [0.24, "ombra_lama", -6.5, "la", 1.1]],
	"agguato_buio": [[0.17, "ombra_passo", -2.5, "la", 0.95], [0.21, "ombra_lama", -2.5, "lui", 0.85]],
	"branco_ombre": [[0.10, "ombra_passo", -3.5, "lui", 1.1], [0.14, "ombra_lama", -3.5, "lui", 1.0], [0.52, "ombra_lama", -2.5, "lui", 0.94], [0.92, "ombra_lama", -2.5, "lui", 1.06], [1.32, "ombra_lama", -0.5, "lui", 0.88], [1.30, "ombra_passo", -5.5, "lui", 0.95]],
	# — Monaco
	"pugno_ferro": [[0.04, "pugno", -8.0, "io", 1.0], [0.07, "pugno_fuoco", -8.0, "lui", 1.05]],
	"calcio_gru": [[0.07, "pugno", -5.0, "io", 0.82], [0.14, "fiamma", -14.0, "io", 1.2]],
	"onda_chi": [[0.15, "onda", 1.0, "io", 1.0]],
	"calcio_volante": [[0.13, "carica", -7.5, "io", 1.1], [0.25, "pugno_fuoco", -3.5, "la", 0.85], [0.25, "roccia", -14.5, "la", 1.2]],
	"palmo_chi": [[0.08, "pugno", -8.5, "io", 0.9], [0.13, "pugno_fuoco", -3.5, "lui", 0.92], [0.15, "onda", -10.5, "lui", 1.2]],
	"raffica": [[0.06, "pugno", -10.5, "io", 1.0], [0.08, "percossa", -11.5, "lui", 1.1], [0.17, "percossa", -11.5, "lui", 1.02], [0.25, "pugno", -10.5, "io", 1.08], [0.27, "percossa", -10.5, "lui", 1.12],
		[0.36, "percossa", -9.5, "lui", 1.06], [0.45, "percossa", -9.5, "lui", 1.16], [0.56, "pugno_fuoco", -2.5, "lui", 0.82], [0.56, "onda", -7.5, "lui", 0.95]],
	"pelle_bronzo": [[0.34, "bronzo", -1.0, "io", 1.0]],
	"vortice_interiore": [[0.55, "vortice", 2.5, "lui", 1.0]],
	"meditazione": [[0.50, "meditazione", 0.0, "io", 1.0]],
	"onda_ardente": [[0.12, "onda", -2.5, "io", 0.95], [0.30, "fiamma", -7.5, "lui", 1.0]],
	"zoccoli_fiamma": [[0.10, "fiamma", 0.0, "io", 1.0], [0.62, "fiamma", -6.0, "io", 0.9]],
	"balzo_gru": [[0.10, "carica", -6.0, "io", 1.1], [0.34, "martello", -5.0, "la", 1.2], [0.40, "fiamma", -6.0, "la", 1.0]],
	"ruota_sole": [[0.08, "fendente", -8.0, "io", 1.1], [0.12, "fiamma", -3.0, "io", 1.0], [0.38, "fendente", -8.0, "io", 1.16], [0.42, "fiamma", -6.0, "io", 1.1], [0.68, "fendente", -7.0, "io", 1.05], [0.72, "fiamma", -4.0, "io", 0.92]],
	# — Mistico
	"dardo_luce": [[0.04, "luce_dardo", -0.5, "io", 1.0]],
	"sfera_celeste": [[0.05, "luce_dardo", -5.0, "io", 0.85], [0.30, "luce_colpo", 0.0, "lui", 0.78], [0.44, "stelle", -9.0, "lui", 1.0]],
	"lancia_luce": [[0.20, "lancia_luce", 1.0, "lui", 1.0]],
	"passo_luce": [[0.05, "luce_dardo", 1.5, "io", 1.2], [0.20, "stelle", -5.5, "io", 1.15]],
	"sigillo_silenzio": [[0.18, "sigillo", 2.0, "lui", 1.0]],
	"giudizio_cielo": [[0.26, "raggio", 2.0, "lui", 1.0]],
	"occhio_ciclone": [[0.70, "ciclone", -1.0, "io", 1.0]],
	"tocco_curativo": [[0.20, "cura", 2.0, "lui", 1.0]],
	"scudo_giada": [[0.30, "scudo", -1.0, "lui", 1.0]],
	"dardi_astri": [[0.04, "luce_dardo", -0.5, "io", 1.05], [0.16, "luce_dardo", -3.5, "io", 1.18]],
	"velo_stelle": [[0.22, "scudo", -2.0, "io", 1.12], [0.40, "stelle", -6.0, "io", 1.0]],
	"cometa": [[0.42, "raggio", -1.5, "lui", 0.82], [0.42, "tuono_colpo", -6.5, "lui", 0.9], [0.60, "stelle", -9.5, "lui", 1.0]],
	"pioggia_stelle": [[0.06, "luce_colpo", -1.0, "io", 1.1], [0.16, "stelle", -2.0, "io", 1.0], [0.54, "luce_colpo", -3.0, "io", 1.2], [1.04, "luce_colpo", -2.0, "io", 1.06], [1.10, "stelle", -4.0, "io", 1.08],
		[1.54, "luce_colpo", -3.0, "io", 1.16], [2.04, "luce_colpo", -2.0, "io", 1.1], [2.54, "luce_colpo", -1.0, "io", 0.98]],
}

## Le stesse tecniche dell'Ombra quando in mano c'è l'arco.
const CON_ARCO := {
	"colpo_rapido": [[0.04, "arco", -3.0, "io", 1.0]],
	"ventaglio": [[0.04, "arco", -1.5, "io", 0.95], [0.08, "ventaglio", -7.5, "io", 1.1]],
	"taglio_netto": [[0.0, "freccia_potente", -1.0, "io", 1.05]],
	"colpo_gola": [[0.04, "arco", -1.5, "io", 1.15]],
	"taglio_finale": [[0.0, "freccia_potente", -0.5, "io", 0.94]],
	"danza_lame": [[0.04, "arco", -2.0, "io", 0.9], [0.52, "frecce_pioggia", 0.0, "lui", 1.0]],
	"freccia_perforante": [[0.0, "freccia_potente", -1.0, "io", 1.0]],
	"pioggia_frecce": [[0.04, "arco", -2.0, "io", 0.9], [0.52, "frecce_pioggia", 0.0, "lui", 1.0]],
}

## Quando l'arma arriva su chi è preso: [secondi, metri al secondo del volo (0 = non vola), suono ("" = quello dell'arma che ha in mano),
## dB dell'arma, dB della materia di chi è colpito]. Vale anche per i numeri, le scintille e il sobbalzo di chi è colpito (gioco.gd).
const ARRIVO := {
	"squarcio": [0.08, 0.0, "", -2.5, -5.5], "fendente": [0.10, 0.0, "", -4.5, -7.5], "affondo_ira": [0.20, 0.0, "", 1.0, -1.0], "carica": [0.16, 0.0, "", -3.0, -4.0],
	"lama_tuono": [0.20, 0.0, "", -4.5, -3.5], "martello_monte": [0.20, 0.0, "percossa", -5.0, -2.0], "falciata_sella": [0.11, 0.0, "", -4.0, -7.0],
	"carica_travolgente": [0.24, 0.0, "", -3.5, -4.5], "impennata_ferro": [0.40, 0.0, "percossa", -8.0, -6.0], "galoppo_tuono": [0.27, 0.0, "", -7.0, -7.0], "giudizio_tuoni": [0.33, 0.0, "", -5.0, -4.0],
	"colpo_rapido": [0.05, 0.0, "", -1.0, -4.0], "ventaglio": [0.10, 34.0, "punta", -4.0, -9.0], "taglio_netto": [0.13, 0.0, "", -1.0, -3.0], "colpo_gola": [0.05, 0.0, "", 0.0, -4.0],
	"taglio_finale": [0.14, 0.0, "", -3.0, -4.0], "danza_lame": [0.06, 0.0, "", -8.0, -9.0], "passo_ombra": [0.16, 0.0, "", -4.5, -6.5], "freccia_perforante": [0.13, 0.0, "", -1.0, -3.0],
	"pioggia_frecce": [0.06, 0.0, "", -6.0, -7.0], "mille_ombre": [0.12, 0.0, "", -5.0, -5.0], "lame_galoppo": [0.06, 34.0, "punta", -3.0, -7.0],
	"passaggio_tagliente": [0.16, 0.0, "", -3.5, -5.5], "agguato_buio": [0.21, 0.0, "", -3.5, -5.5], "branco_ombre": [0.14, 0.0, "punta", -4.5, -6.5],
	"pugno_ferro": [0.07, 0.0, "", -3.0, -6.0], "calcio_gru": [0.10, 0.0, "", -4.0, -8.0], "onda_chi": [0.19, 0.0, "", -4.0, -3.0], "calcio_volante": [0.25, 0.0, "", -3.5, -5.5],
	"palmo_chi": [0.13, 0.0, "", -3.5, -5.5], "raffica": [0.56, 0.0, "", -2.5, -3.5], "vortice_interiore": [0.22, 0.0, "", -5.5, -5.5], "drago_celeste": [0.10, 0.0, "", -6.0, -5.0],
	"onda_ardente": [0.20, 0.0, "", -8.5, -7.5], "zoccoli_fiamma": [0.10, 0.0, "", -8.0, -8.0], "balzo_gru": [0.34, 0.0, "", -5.0, -5.0], "ruota_sole": [0.10, 0.0, "", -7.0, -8.0],
	"dardo_luce": [0.0, 34.0, "luce_colpo", 0.5, -5.5], "sfera_celeste": [0.30, 0.0, "luce_colpo", -9.0, -8.0], "lancia_luce": [0.20, 0.0, "luce_colpo", -7.0, -3.0], "giudizio_cielo": [0.26, 0.0, "luce_colpo", -6.0, -3.0],
	"occhio_ciclone": [0.20, 0.0, "", -30.0, -11.0], "sigillo_silenzio": [0.18, 0.0, "", -30.0, -10.0], "collera_cielo": [0.27, 0.0, "luce_colpo", -8.0, -7.0],
	"dardi_astri": [0.02, 34.0, "luce_colpo", -0.5, -5.5], "cometa": [0.42, 0.0, "luce_colpo", -9.5, -5.5], "pioggia_stelle": [0.20, 0.0, "luce_colpo", -4.0, -5.0],
}
const ARRIVO_ARCO := {
	"colpo_rapido": [0.0, 52.0, "", -1.0, -5.0], "ventaglio": [0.0, 50.0, "", -3.5, -7.5], "taglio_netto": [0.0, 64.0, "", 1.0, -2.0], "colpo_gola": [0.0, 60.0, "", 0.5, -3.5], "taglio_finale": [0.0, 64.0, "", 0.5, -2.5],
	"danza_lame": [0.50, 0.0, "", -6.0, -8.0], "freccia_perforante": [0.0, 64.0, "", 0.0, -3.0], "pioggia_frecce": [0.50, 0.0, "", -6.0, -8.0],
	"ala_vento": [0.15, 34.0, "", -2.5, -6.0],
}

const SENZA_ARRIVO := 0.15       # auree, cure, scudi: quando «succede» la regia di chi non colpisce nessuno

const GESTO := {"sword": "fendente", "daggers": "pugnale", "bow": "arco", "fists": "pugno", "staff": "luce_dardo"}       # l'arma nell'aria
const ARMA := {"sword": "taglio", "daggers": "punta", "bow": "freccia", "fists": "percossa", "staff": "luce_colpo"}       # e quando arriva
## Di che cosa sono fatti i mostri («» = carne: basta il colpo). I nomi sono i `model` di MOBS; sotto, i tipi che fanno eccezione.
const MATERIA := {"arma_errante": "su_metallo", "terracotta": "su_pietra", "general": "su_pietra", "custode": "su_metallo", "obelisk": "su_pietra", "lantern": "su_spirito", "shade": "su_spirito",
	"dummy": "su_legno", "fungo": "su_molle"}
const MATERIA_DI := {"stendardo_caduti": "su_legno", "lanciere_bronzo": "su_metallo", "martellatore_bronzo": "su_metallo", "armigero_trono": "su_metallo", "giurato_caduto": "su_pietra", "custode_serra": "su_pietra", "custode_insonne": "su_pietra", "guardia_portali": "su_metallo",
	"cavaliere_giuramento": "su_metallo", "colui_che_sedeva": "su_pietra", "yan_fornace": "su_metallo", "campana_errante": "su_metallo", "fiore_luna": "su_molle", "statua_muschio": "su_pietra", "giardiniere_rovi": "su_legno"}
## Con che cosa colpiscono i mostri, sotto al colpo preso da chi gioca: [suono, dB, intonazione].
const COLPO_DEI := {"bandit": ["taglio", -8.0, 1.0], "terracotta": ["percossa", -6.0, 0.8], "general": ["taglio", -4.0, 0.85], "custode": ["taglio", -4.0, 0.85], "arma_errante": ["taglio", -6.0, 1.1], "bandit_archer": ["freccia", -3.0, 1.0],
	"lantern": ["luce_colpo", -9.0, 0.7], "shade": ["ombra_lama", -8.0, 0.8], "fungo": ["su_molle", -6.0, 1.0], "serpe": ["punta", -6.0, 0.9]}
const AURE := {"grido_guerra": "aura_lama", "velo_ombra": "aura_ombra", "respiro_drago": "aura_monaco", "benedizione_astri": "aura_mistico"}
const RISVEGLI := {"risveglio_drago": "risveglio_lama", "eclissi": "risveglio_ombra", "cuore_sole": "risveglio_monaco", "congiunzione": "risveglio_mistico"}
const RISVEGLIO_FRA := 0.35       # il fiato trattenuto prima che il Risveglio divampi (effetti.gd)
## Quando culmina il suono: subito per il drago e il sole, più tardi per l'eclissi che si chiude e la luce che scende (tecniche.gd).
const CULMINA_RISVEGLIO := {"risveglio_lama": 0.36, "risveglio_ombra": 0.77, "risveglio_monaco": 0.45, "risveglio_mistico": 0.77}
## In più, sui colpi base durante il Risveglio.
const RISVEGLIATO := {"lama": ["fiamma", -8.0, 1.1], "ombra": ["marchio", -4.0, 0.9], "monaco": ["fiamma", -7.0, 1.0], "mistico": ["stelle", -10.0, 1.2]}

var _raccoglie: AudioStreamPlayer = null       # il lancio in corso di chi gioca
var _cura_t := 0                               # quando si è sentita l'ultima cura ricevuta
var _cura_mia := 0                             # quando una tecnica di cura si è fatta sentire da sé
var _presi := {}                               # colpi dello stesso istante, per non sommarne dieci: "chi tecnica" → [quando, quanti]


# ------------------------------------------------------------------ strumenti
func _me() -> Entita:
	return gioco.me


## Fa sentire `nome` in modo che il culmine cada fra `fra` secondi. `chi` = di chi è il suono, `punto` = dove.
func _metti(fra: float, nome: String, chi: Entita, punto: Vector3, volume_db: float, intonazione := 1.0, peso := -1) -> void:
	var prima := float(CULMINE.get(nome, 0.0)) / intonazione
	var parte := fra - prima
	if parte > 0.012:
		get_tree().create_timer(parte).timeout.connect(_suona.bind(nome, chi == _me(), punto, volume_db, intonazione, peso, 0.0))
	else:
		_suona(nome, chi == _me(), punto, volume_db, intonazione, peso, maxf(0.0, -parte) * intonazione)


func _suona(nome: String, mio: bool, punto: Vector3, volume_db: float, intonazione: float, peso: int, da: float) -> void:
	if punto == Vector3.INF:
		Suoni.addosso(nome, volume_db, intonazione, peso if peso >= 0 else 2, da)
	else:
		Suoni.qui(nome, punto, volume_db if mio else volume_db - 7.0, intonazione, peso if peso >= 0 else (2 if mio else 0), da)


## Il punto di «io»: addosso, se è chi gioca (INF = nessun punto), altrimenti dov'è lui.
func _io(chi: Entita) -> Vector3:
	return Vector3.INF if chi == _me() else chi.petto()


static func arma_di(e: Entita) -> String:
	if e == null:
		return ""
	if e.tipo == "p":
		return String(Dati.ITEMS.get(String(e.info.get("w", "")), {}).get("wt", "fists")) if e.info.get("w") != null else "fists"
	return ""


static func _modello(e: Entita) -> String:
	return String(Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("model", ""))


## Di che cosa è fatto chi prende il colpo. Fra chi gioca, l'armatura della Lama è di ferro.
static func materia_di(e: Entita) -> String:
	if e.tipo == "p":
		return "su_metallo" if String(e.info.get("cls", "")) == "lama" else ""
	return String(MATERIA_DI.get(String(e.info.get("ty", "")), MATERIA.get(_modello(e), "")))


# ------------------------------------------------------------------ gesti e colpi
## L'arma nell'aria di un attacco normale: il fischio cade quando la mano va più veloce (`fra` secondi da adesso).
func gesto(chi: Entita, fra: float) -> void:
	if chi.tipo != "p":
		_fischio(chi, fra)
		return
	var nome: String = GESTO.get(arma_di(chi), "")
	if nome != "":
		_metti(fra, nome, chi, _io(chi), -8.0 if nome != "luce_dardo" else -9.0)


## L'arma lunga di un mostro che passa: il fendente, tanto più grave e lento quanto più lui è grande. Si sente solo da vicino.
func _fischio(chi: Entita, fra: float) -> void:
	if chi.corpo == null or chi.corpo.famiglia_arma == "" or _me() == null:
		return
	var grande := chi.corpo.scale.x
	var lontano := chi.global_position.distance_to(_me().global_position)
	if not chi.corpo.batte_col_ferro():
		if lontano < 18.0:
			_metti(fra, "pugnale", chi, chi.petto(), 0.0, 1.35)          # il soffio nella cerbottana
	elif lontano < 9.0 + 4.0 * grande:
		_metti(fra, "fendente", chi, chi.petto(), clampf(-3.5 + 2.5 * grande, -1.0, 4.0), clampf(0.98 - 0.16 * grande, 0.55, 0.84))


## Lo stesso per il colpo grosso che si carica: arriva fra `fra` secondi, se nel frattempo nessuno lo interrompe.
func fischio_carica(chi: Entita, fra: float) -> void:
	get_tree().create_timer(maxf(0.01, fra - 0.3)).timeout.connect(func() -> void:
		if is_instance_valid(chi) and not chi.morto and gioco.lanci_nemici.has(chi.id):
			_fischio(chi, 0.3))


## Fra quanti secondi un colpo di tecnica arriva su chi lo prende, contando da quando parte la sua regia (`aspetta`: il gesto che la precede).
func arrivo(sk: String, s: Entita, d: Entita, ve := 1.0) -> float:
	var a := _voce_arrivo(sk, s)
	if a.is_empty():
		return aspetta(sk, s, ve)
	return aspetta(sk, s, ve) + float(a[0]) + (s.global_position.distance_to(d.global_position) / float(a[1]) if float(a[1]) > 0.0 else 0.0)


## Quanto aspettano effetti, suoni e colpi di una tecnica perché il gesto di chi la fa arrivi a segno insieme a loro.
## `ve`: a quanto va il gesto (chi va a tempo lo fa più svelto).
func aspetta(sk: String, s: Entita, ve := 1.0) -> float:
	if s == null or s.corpo == null:
		return 0.0
	return s.corpo.ritardo(sk, arrivo_nudo(sk, s), ve)


## Quando arriva il colpo contando da quando comincia la regia, senza il gesto che la precede né il volo.
func arrivo_nudo(sk: String, s: Entita) -> float:
	var a := _voce_arrivo(sk, s)
	return float(a[0]) if not a.is_empty() else SENZA_ARRIVO


static func _voce_arrivo(sk: String, s: Entita) -> Array:
	if ARRIVO_ARCO.has(sk) and arma_di(s) == "bow":
		return ARRIVO_ARCO[sk]
	return ARRIVO.get(sk, [])


## Un colpo a segno, nell'istante in cui l'arma arriva: l'arma, la materia di chi lo prende, e lo schianto dei critici.
func colpo(s: Entita, d: Entita, sk: String, danno: int, critico: bool, assorbito: int) -> void:
	var me := _me()
	if d == null or me == null:
		return
	if d == me:
		_subisco(s, danno, assorbito)
		return
	var mio := s == me
	if not mio and (s == null or d.global_position.distance_to(me.global_position) > 34.0):
		return
	# molti presi insieme dalla stessa tecnica: il primo pieno, altri due più piano, gli altri taciuti
	var chi := "%d %s" % [s.id, sk]
	var ora := Gesti.ora()
	var gia: Array = _presi.get(chi, [0, 0])
	var n: int = int(gia[1]) + 1 if ora - int(gia[0]) < 90 else 0
	_presi[chi] = [ora if n == 0 else gia[0], n]
	if n > 2:
		return
	var piano := -5.0 * n
	var fra := 0.045 * n
	var a := _voce_arrivo(sk, s)
	var punto := d.petto()
	var arma := String(a[2]) if not a.is_empty() and String(a[2]) != "" else String(ARMA.get(arma_di(s), ""))
	var auto := sk == "auto"
	if arma == "" and s.tipo == "m":
		var c: Array = COLPO_DEI.get(_modello(s), ["percossa", -6.0, 1.0])
		_metti(fra, c[0], s, punto, float(c[1]) + 2.0 + piano, c[2])
	elif arma != "":
		var forza := (-4.0 if auto else 0.0) if a.is_empty() else float(a[3])        # (gli attacchi normali: pochi e pesanti, vedi `ritmo` in shared/data.js)
		if forza > -20.0:
			_metti(fra, arma, s, punto, forza + piano)
	var materia := materia_di(d)
	if materia != "":
		_metti(fra, materia, s, punto, (-7.0 if auto else -4.0 if a.is_empty() else float(a[4])) + piano)
	if critico and n == 0:
		_metti(fra, "critico", s, punto, -5.5 if auto else -3.0)


## Un colpo preso da chi gioca: più toglie vita più si sente; se lo scudo lo ferma si sente lo scudo.
func _subisco(s: Entita, danno: int, assorbito: int) -> void:
	if assorbito > 0 and assorbito >= danno:
		Suoni.addosso("parata", -5.0, 1.1)
		return
	var quanto := clampf(float(danno) / maxf(1.0, _me().mhp) / 0.12, 0.0, 1.0)
	Suoni.addosso("subito", lerpf(-8.0, 0.0, sqrt(quanto)), lerpf(1.08, 0.92, quanto))
	if s != null and s.tipo == "m" and COLPO_DEI.has(_modello(s)):
		var c: Array = COLPO_DEI[_modello(s)]
		Suoni.addosso(c[0], float(c[1]) - 2.0, c[2], 1)
	elif s != null and s.tipo == "p":
		Suoni.addosso(ARMA.get(arma_di(s), "percossa"), -5.0, 1.0, 1)


## Il colpo che va a vuoto: solo l'aria, vicino a chi l'ha schivato.
func a_vuoto(s: Entita, d: Entita) -> void:
	if d != null and (s == _me() or d == _me()):
		_metti(0.05, "pugno", s, d.testa(), -6.0, 1.15)


# ------------------------------------------------------------------ tecniche
func tecnica(sk: Dictionary, s: Entita, d: Entita, m: Dictionary) -> void:
	var id := String(sk.get("id", ""))
	var lui := (d if d != null else s).petto()
	if m.has("x") and m.has("z"):
		lui = Dati.suolo(float(m.x), float(m.z)) + Vector3(0, 1.0, 0)
	var la := Dati.suolo(float(m.tx), float(m.tz)) + Vector3(0, 1.0, 0) if m.has("tx") and m.has("tz") else lui
	if sk.get("sup", false):
		_suprema(sk, s, lui, la)
		return
	if String(sk.get("fx", "")).begins_with("buff_") or sk.get("risveglio", false):
		return                              # auree e Risvegli: li dicono i loro eventi (`aura`, `risveglio`)
	if String(sk.get("fx", "")) == "heal":
		_cura_mia = Gesti.ora()
	var voci: Array = CON_ARCO[id] if CON_ARCO.has(id) and arma_di(s) == "bow" else TECNICHE.get(id, [])
	for v in voci:
		_voce(v, s, lui, la)
	if int(m.get("pot", 0)) == 1 and RISVEGLIATO.has(String(sk.get("cls", ""))):
		var r: Array = RISVEGLIATO[String(sk.cls)]
		_metti(0.10, r[0], s, lui, r[1], r[2])
	if int(m.get("ris", 0)) == 1:
		_metti(0.20, "onda", s, lui, -4.0, 0.85)


func _voce(v: Array, s: Entita, lui: Vector3, la: Vector3) -> void:
	var punto := lui
	match String(v[3]):
		"io": punto = _io(s)
		"la": punto = _io(s) if s == _me() else la       # dove finisce lo scatto ci siamo noi
	_metti(float(v[0]), String(v[1]), s, punto, float(v[2]), float(v[4]))


## Quando arriva il colpo finale di una Suprema (tecniche.gd: il «fine» di ogni regia).
static func fine_suprema(sk: Dictionary) -> float:
	var onde := int(sk.get("waves", 4))
	var passo := float(sk.get("waveGap", 0.3))
	match String(sk.get("cls", "")):
		"lama": return 0.30 + onde * passo
		"ombra": return 0.32 + onde * passo
		"monaco": return 0.20 + maxi(onde, 3) * passo
	return 0.35 + onde * passo


## Le quattro Supreme, coi tempi delle regie di tecniche.gd: la carica culmina quando arriva il colpo finale.
func _suprema(sk: Dictionary, s: Entita, lui: Vector3, la: Vector3) -> void:
	var io := _io(s)
	var onde := int(sk.get("waves", 4))
	var passo := float(sk.get("waveGap", 0.3))
	var tot := onde * passo
	var fine := fine_suprema(sk)
	match String(sk.get("cls", "")):
		"lama":
			_metti(0.13, "carica", s, io, -2.0, 0.9)
			for k in range(6):
				var q := 0.18 + tot * k / 6.0 + 0.15
				_metti(q, "lama_cade", s, lui, -5.0 + 0.5 * k, 1.12 - 0.04 * k)
				if k % 2 == 1:
					_metti(q + 0.02, "tuono_colpo", s, lui, -8.0, 1.1)
			_metti(fine, "suprema_carica", s, io, -3.0, 0.9, 3)
			_metti(fine, "suprema_lama", s, io if s == _me() else lui, 0.0, 1.0, 3)
		"ombra":
			_metti(0.12, "ombra_passo", s, io, -1.0)
			var copie := 8
			for i in range(copie):
				_metti(0.2 + tot * i / copie, "pugnale_pianta", s, lui, -5.0, randf_range(0.92, 1.1))
				if i % 2 == 0:
					_metti(0.27 + tot * i / copie, "ombra_lama", s, lui, -5.0, randf_range(0.95, 1.1))
			_metti(fine, "suprema_carica", s, io, -5.0, 1.1, 3)
			_metti(fine, "suprema_ombra", s, io if s == _me() else lui, 0.0, 1.0, 3)
		"monaco":
			onde = maxi(onde, 3)
			for i in range(onde):
				_metti(0.06 + passo * i, "onda", s, io, -4.0 + i, 1.05 - 0.08 * i)
				_metti(0.10 + passo * i, "fiamma", s, io, -6.0 + i, 1.0 - 0.05 * i)
			_metti(fine, "suprema_carica", s, io, -5.0, 0.85, 3)
			_metti(fine, "suprema_monaco", s, io, 0.0, 1.0, 3)
		"mistico":
			for i in range(onde * 3):
				var q := 0.27 + tot * i / (onde * 3)
				if i % 3 == 0:
					_metti(q, "lancia_luce", s, lui, -5.0, randf_range(0.95, 1.1))
				else:
					_metti(q, "luce_colpo", s, lui, -9.0, randf_range(1.0, 1.25))
			_metti(fine, "suprema_carica", s, io, -3.0, 1.0, 3)
			_metti(fine, "suprema_mistico", s, io if s == _me() else lui, 0.0, 1.0, 3)


## L'aura di classe che si accende o si spegne.
func aura(chi: Entita, id: String) -> void:
	if id == "":
		_suona("aura_spenta", chi == _me(), _io(chi), -3.0, 1.0, -1, 0.0)
	elif AURE.has(id):
		_suona(AURE[id], chi == _me(), _io(chi), 0.0, 1.0, -1, 0.0)


func risveglio(chi: Entita, id: String) -> void:
	if RISVEGLI.has(id):
		_metti(CULMINA_RISVEGLIO[RISVEGLI[id]], RISVEGLI[id], chi, _io(chi), 2.0, 1.0, 3)


## I Marchi dell'Ombra: un battito quando se ne posa uno, uno strappo quando l'Esecuzione li fa scoppiare.
func marchi(chi: Entita, su: Entita, quanti: int, scoppiano: int) -> void:
	if scoppiano > 0:
		var k := float(clampi(scoppiano, 1, 5))
		_metti(0.035 * k + 0.03, "marchio_scoppia", chi, su.petto(), -5.0 + k, 1.12 - 0.05 * k)
	elif quanti > 0:
		_metti(0.12, "marchio", chi, su.petto(), -5.0, 0.92 + 0.04 * quanti)


# ------------------------------------------------------------------ la Cadenza (cadenza.gd)
## Ogni classe suona la frase col suo strumento: i file sono `cad_STRUMENTO_NOTA`, fatti da tools/suoni/cadenza.py.
const STRUMENTO := {"lama": "cetra", "ombra": "liuto", "monaco": "legni", "mistico": "campane"}
const PIU_SU := {"la3": "la4", "do4": "do5", "re4": "re5", "mi4": "mi5", "fa4": "fa5", "sol4": "sol5", "la4": "la5", "do5": "do6", "re5": "re6", "fa5": "fa6"}


func _strumento(chi: Entita) -> String:
	return STRUMENTO.get(String(chi.info.get("cls", gioco.classe)), "cetra")


## Le note passano di qui: quanto si sentono lo sceglie chi gioca (Impostazioni.volume_note, 0,8 = come sono fatte).
func _corda(nome: String, mio: bool, punto: Vector3, piano: float, peso: int, tono := 1.0) -> void:
	if Impostazioni.volume_note > 0.01:
		_suona(nome, mio, punto, piano + linear_to_db(Impostazioni.volume_note / 0.8), tono, peso, 0.0)


## Una premuta: la nota della frase. `come`: p preciso (con l'ottava sopra), t a tempo, "" la prima, l e q appena sfiorata, x la corda che si strozza.
## Chi è dentro (`forza` 0-1) ha sotto anche il tamburo.
func nota(chi: Entita, quale: String, come: String, quante: int, forza: float) -> void:
	if chi == null:
		return
	var st := _strumento(chi)
	var mio := chi == _me()
	var punto := _io(chi)
	if come == "x":
		_corda("cad_%s_rotta" % st, mio, punto, -2.0, 3)
		return
	var piano: float = {"p": 0.0, "t": -2.0, "": -6.0}.get(come, -13.0)
	_corda("cad_%s_%s" % [st, quale], mio, punto, piano, 3 if mio else 0)
	if not mio:
		return
	if come == "p" and PIU_SU.has(quale):
		_corda("cad_%s_%s" % [st, PIU_SU[quale]], true, punto, -11.0, 2)
	if come in ["p", "t"]:
		if forza >= 0.55:
			_corda("cad_pelle", true, punto, lerpf(-13.0, -7.0, forza), 2, 1.0 if quante % 2 == 0 else 1.12)
		if forza >= 0.95:                      # Slancio pieno: anche i sonagli, in levare
			var passo: float = float(gioco.cadenza.b.get("svelto", 720.0)) / 1000.0
			get_tree().create_timer(passo * 0.5).timeout.connect(func() -> void:
				if gioco.cadenza.conta > 0:           # se intanto si è inciampato, silenzio
					_corda("cad_sonagli", true, punto, -15.0, 1))


## Il finale è arrivato, a tempo: il motivo torna a casa. Tanto più pieno quante più note aveva la frase.
func chiusa(chi: Entita, note: int) -> void:
	var mio := chi == _me()
	_corda("cad_%s_chiusa" % _strumento(chi), mio, _io(chi), -7.0 + 1.2 * clampi(note, 1, 5), 3)


## Una botta l'ha preso in pieno: tutto si ferma.
func barcolla(chi: Entita) -> void:
	_corda("cad_%s_rotta" % _strumento(chi), chi == _me(), _io(chi), -1.0, 3, 0.84)
	_suona("cad_botta", chi == _me(), _io(chi), 0.0, 1.0, 3, 0.0)


## Preso nel varco: un ferro che canta, alto e breve, sopra al colpo.
func varco(chi: Entita) -> void:
	_suona("cad_varco", chi == _me(), _io(chi), 0.0, 1.0, 2, 0.0)


func contrattempo(chi: Entita, _su: Entita) -> void:
	_suona("cad_contrattempo", chi == _me(), _io(chi), 1.0, 1.0, 3, 0.0)


# ------------------------------------------------------------------ il lancio
## Mentre si lancia, la luce si raccoglie nelle mani: il suono finisce quando il dardo parte.
func raccoglie(chi: Entita, ms: float) -> void:
	if chi != _me():
		Suoni.qui("raccoglie", chi.petto(), -6.0, 1.0, 0, maxf(0.0, CULMINE.raccoglie - ms / 1000.0))
		return
	Suoni.taci(_raccoglie)
	_raccoglie = Suoni.addosso("raccoglie", 0.0, 1.0, 2, maxf(0.0, CULMINE.raccoglie - ms / 1000.0))


func lancio_finito(riuscito: bool) -> void:
	if not riuscito:
		Suoni.taci(_raccoglie)
	_raccoglie = null


# ------------------------------------------------------------------ il resto della lotta
## Una cura ricevuta che non viene da una tecnica già sentita: al più una ogni secondo e mezzo.
func cura() -> void:
	var ora := Gesti.ora()
	if ora - _cura_t > 1500:
		_cura_t = ora
		await get_tree().create_timer(0.06).timeout       # il server manda la cura un attimo prima della tecnica che la fa
		if ora - _cura_mia > 150:
			Suoni.addosso("cura", -9.0, 1.12, 1)


## La Postura che cede: un gong e qualcosa che si spezza.
func squilibrio(d: Entita) -> void:
	Suoni.qui("scudo_rompe", d.petto(), -4.0, 0.8, 2)
	Suoni.qui("bronzo", d.petto(), -1.0, 1.15, 2, 0.12)


func interrotto(d: Entita) -> void:
	Suoni.qui("scudo_rompe", d.petto(), -4.0, 1.25, 2)


## La botta a terra di un boss: più larga, più grave.
func schianto(punto: Vector3, raggio: float) -> void:
	Suoni.qui("martello", punto, 0.0, clampf(1.25 - raggio * 0.04, 0.72, 1.15), 3)
	Suoni.qui("roccia", punto, -6.0, 1.0, 1)


## La testa di un maglio che batte a terra dopo un attacco normale: meno di uno schianto, e più grave se chi lo porta è grande.
func tonfo(punto: Vector3, grande: float) -> void:
	Suoni.qui("martello", punto, -8.0 + 2.5 * grande, clampf(1.16 - 0.2 * grande, 0.7, 1.0), 1)
	Suoni.qui("roccia", punto, -12.0 + 2.5 * grande, clampf(1.1 - 0.15 * grande, 0.75, 1.0), 0)


func pozza(punto: Vector3) -> void:
	Suoni.qui("fiamma", punto, -3.0, 0.9)


## Un effetto che si accende da sé (Risonanza, prossimo colpo istantaneo…): un tocco di cristallo.
func acceso() -> void:
	Suoni.addosso("stelle", -5.0, 1.2, 1)

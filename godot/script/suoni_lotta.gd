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
	"suprema_negromante": 0.03, "suprema_mietitore": 0.03, "falce": 0.14, "catena": 0.11, "osso_vola": 0.045, "terra_ossa": 0.02, "urlo_teschio": 0.10, "sangue_cura": 0.10, "gabbia": 0.04, "risveglio_lama": 0.42, "risveglio_ombra": 0.72, "risveglio_mietitore": 0.78, "risveglio_negromante": 0.85, "raccoglie": 1.15,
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
	"folgorata": [[0.05, "fendente", -5.0, "io", 1.2], [0.08, "scossa", -3.5, "lui", 1.15], [0.18, "scossa", -9.0, "lui", 1.4]],
	"cerchio_saette": [[0.08, "fendente", -4.0, "io", 0.9], [0.12, "scossa", -4.0, "io", 1.0], [0.26, "scossa", -7.0, "io", 1.25], [0.34, "scossa", -10.0, "io", 0.9]],
	"cavalca_fulmine": [[0.02, "tuono_colpo", -4.0, "io", 1.2], [0.10, "scossa", -4.0, "lui", 1.0], [0.19, "scossa", -4.0, "lui", 1.15], [0.27, "scossa", -4.0, "lui", 0.95], [0.38, "tuono_colpo", -3.0, "la", 1.05]],
	"colpo_roccia": [[0.10, "roccia", -3.0, "lui", 1.05], [0.02, "fendente", -8.0, "io", 0.8]],
	"scossa_monte": [[0.04, "terra", -2.0, "io", 1.1], [0.14, "roccia", -5.0, "io", 0.95]],
	"frana": [[0.02, "carica", -7.0, "io", 0.8], [0.17, "roccia", -3.0, "lui", 0.95], [0.24, "roccia", -4.0, "lui", 1.1], [0.32, "martello", -3.0, "lui", 0.85], [0.50, "roccia", -10.0, "lui", 0.8]],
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
	"freccia_piantata": [[0.04, "arco", -3.0, "io", 1.0]],
	"ventaglio_frecce": [[0.04, "arco", -1.5, "io", 0.95], [0.08, "ventaglio", -7.5, "io", 1.1]],
	"richiamo": [[0.03, "catena", -5.0, "io", 1.5], [0.05, "ventaglio", -2.0, "lui", 0.9], [0.30, "ventaglio", -3.0, "io", 1.2], [0.36, "freccia", -7.0, "io", 1.1]],
	"danza_lame": [[0.04, "ombra_lama", -4.0, "lui", 1.0], [0.02, "pugnale", -7.0, "io", 1.0], [0.34, "ombra_lama", -5.0, "lui", 1.06], [0.32, "pugnale", -8.0, "io", 1.05],
		[0.64, "ombra_lama", -4.0, "lui", 0.97], [0.62, "pugnale", -8.0, "io", 0.95], [0.94, "ombra_lama", -2.0, "lui", 0.86], [0.92, "pugnale", -6.0, "io", 0.9]],
	"passo_ombra": [[0.12, "ombra_passo", -3.5, "la", 1.0], [0.16, "ombra_lama", -7.5, "lui", 1.05]],
	"pioggia_frecce": [[0.04, "ombra_lama", -2.0, "lui", 1.05], [0.34, "ombra_lama", -3.0, "lui", 1.0], [0.64, "ombra_lama", -3.0, "lui", 1.08], [0.94, "ombra_lama", -1.0, "lui", 0.9]],
	"ala_vento": [[0.12, "carica", 2.5, "io", 1.15]],
	"lame_galoppo": [[0.06, "ventaglio", -3.0, "io", 1.05]],
	"passaggio_tagliente": [[0.12, "carica", -4.5, "io", 1.05], [0.14, "ombra_lama", -2.5, "lui", 1.0], [0.24, "ombra_lama", -6.5, "la", 1.1]],
	"agguato_buio": [[0.17, "ombra_passo", -2.5, "la", 0.95], [0.21, "ombra_lama", -2.5, "lui", 0.85]],
	"branco_ombre": [[0.10, "ombra_passo", -3.5, "lui", 1.1], [0.14, "ombra_lama", -3.5, "lui", 1.0], [0.52, "ombra_lama", -2.5, "lui", 0.94], [0.92, "ombra_lama", -2.5, "lui", 1.06], [1.32, "ombra_lama", -0.5, "lui", 0.88], [1.30, "ombra_passo", -5.5, "lui", 0.95]],
	# — Mietitore
	"falciata": [[0.07, "falce", -2.0, "io", 1.0]],
	"mulinello": [[0.10, "falce", -2.0, "io", 0.88], [0.26, "falce", -7.0, "io", 1.02]],
	"mietitura": [[0.08, "falce", -1.0, "io", 0.8], [0.12, "roccia", -8.0, "lui", 1.1]],
	"balzo_corvo": [[0.02, "corvo", -4.0, "io", 1.0], [0.10, "corvo", -8.0, "io", 1.15], [0.13, "carica", -7.5, "io", 1.0], [0.27, "falce", -3.0, "la", 0.85], [0.28, "roccia", -7.0, "la", 1.0]],
	"uncino": [[0.05, "catena", -1.0, "io", 1.0], [0.40, "catena", -7.0, "io", 1.12]],
	"decapitazione": [[0.10, "falce", 0.0, "io", 0.74], [0.14, "esecuzione", -4.0, "lui", 0.9], [0.62, "ossa", -11.0, "lui", 1.2]],
	"primo_taglio": [[0.07, "falce", -2.0, "io", 0.95]],
	"andana": [[0.10, "falce", -2.0, "io", 0.82], [0.24, "falce", -5.0, "io", 0.95], [0.06, "corvo", -10.0, "io", 1.1]],
	"sudario": [[0.06, "catena", -1.0, "io", 0.85], [0.14, "catena", -5.0, "io", 1.1], [0.46, "bronzo", -5.0, "io", 0.8]],
	"vena_aperta": [[0.02, "pugnale", -6.0, "io", 0.8], [0.06, "falce", -4.0, "io", 1.2]],
	"cerchio_sangue": [[0.10, "falce", -2.5, "io", 1.0], [0.16, "sangue_cura", -9.0, "io", 0.7]],
	"luna_sangue": [[0.06, "falce", -2.0, "io", 1.05], [0.20, "onda", -5.0, "lui", 0.8]],
	"patto_sangue": [[0.35, "sangue_cura", 0.0, "io", 0.94]],
	"solco": [[0.10, "falce", -2.0, "io", 0.95], [0.24, "onda", -8.0, "lui", 0.85]],
	"zoccoli_pira": [[0.10, "fiamma", 0.0, "io", 0.9], [0.62, "fiamma", -6.0, "io", 0.82]],
	"calata_boia": [[0.10, "carica", -6.0, "io", 1.0], [0.30, "falce", -4.0, "la", 0.8], [0.34, "martello", -5.0, "la", 1.1], [0.36, "roccia", -7.0, "la", 0.95]],
	"ruota_falci": [[0.10, "falce", -3.0, "io", 1.0], [0.40, "falce", -4.0, "io", 1.08], [0.70, "falce", -2.0, "io", 0.9]],
	# — Negromante
	"dardo_osso": [[0.04, "osso_vola", 0.0, "io", 1.0]],
	"teschio_urlante": [[0.05, "urlo_teschio", -1.0, "io", 1.0], [0.30, "fiamma", -2.0, "lui", 0.95], [0.32, "ossa", -4.0, "lui", 0.95]],
	"lancia_osso": [[0.08, "terra_ossa", 0.0, "lui", 1.05]],
	"passo_nebbia": [[0.05, "ombra_passo", -2.0, "io", 1.05], [0.10, "urlo_teschio", -13.0, "io", 1.3]],
	"mano_sepolta": [[0.06, "terra_ossa", -4.0, "lui", 1.2], [0.20, "ossa", -5.0, "lui", 0.8]],
	"fauci_tomba": [[0.02, "terra_ossa", -1.0, "lui", 0.9], [0.24, "ossa", 1.0, "lui", 0.72], [0.26, "scossa", -14.0, "lui", 0.7]],
	"punta_osso": [[0.04, "osso_vola", 0.0, "io", 1.0], [0.30, "ossa", -9.0, "lui", 1.2]],
	"eruzione_ossa": [[0.05, "terra_ossa", -1.0, "lui", 1.0], [0.16, "ossa", -3.0, "lui", 0.9]],
	"evoca_servi": [[0.04, "terra", -6.0, "io", 1.1], [0.10, "urlo_teschio", -9.0, "io", 0.8]],
	"filo_anime": [[0.04, "osso_vola", -2.0, "io", 1.15], [0.16, "urlo_teschio", -9.0, "lui", 1.2]],
	"corteo_perduti": [[0.02, "terra_ossa", -10.0, "lui", 0.8], [0.06, "ombra_passo", -5.0, "lui", 0.72], [0.36, "urlo_teschio", -6.0, "lui", 0.78], [0.62, "ombra_passo", -9.0, "lui", 0.62]],
	"trasfusione": [[0.25, "sangue_cura", 2.0, "lui", 1.0]],
	"gabbia_ossa": [[0.06, "gabbia", 0.0, "lui", 1.0]],
	"dardi_ossa": [[0.04, "osso_vola", 0.0, "io", 1.05], [0.12, "osso_vola", -3.0, "io", 1.18]],
	"velo_anime": [[0.10, "aura_negromante", -4.0, "io", 1.15]],
	"teschio_cometa": [[0.10, "urlo_teschio", 0.0, "lui", 0.7], [0.42, "terra", -1.0, "lui", 0.9], [0.44, "ossa", -3.0, "lui", 0.8]],
	"pioggia_ossa": [[0.10, "ossa", -2.0, "io", 1.0], [0.56, "ossa", -4.0, "io", 1.1], [1.06, "ossa", -3.0, "io", 0.94], [1.56, "ossa", -4.0, "io", 1.06], [2.06, "ossa", -3.0, "io", 1.0], [2.56, "ossa", -2.0, "io", 0.88]],
}

## Le stesse tecniche dell'Ombra quando in mano c'è l'arco.
const CON_ARCO := {
	"colpo_rapido": [[0.04, "arco", -3.0, "io", 1.0]],
	"ventaglio": [[0.04, "arco", -1.5, "io", 0.95], [0.08, "ventaglio", -7.5, "io", 1.1]],
	"taglio_netto": [[0.0, "freccia_potente", -1.0, "io", 1.05]],
	"colpo_gola": [[0.04, "arco", -1.5, "io", 1.15]],
	"taglio_finale": [[0.0, "freccia_potente", -0.5, "io", 0.94]],
	"danza_lame": [[0.04, "arco", -2.0, "io", 0.9], [0.52, "frecce_pioggia", 0.0, "lui", 1.0]],
	"pioggia_frecce": [[0.04, "arco", -2.0, "io", 0.9], [0.52, "frecce_pioggia", 0.0, "lui", 1.0]],
}

## Quando l'arma arriva su chi è preso: [secondi, metri al secondo del volo (0 = non vola), suono ("" = quello dell'arma che ha in mano),
## dB dell'arma, dB della materia di chi è colpito]. Vale anche per i numeri, le scintille e il sobbalzo di chi è colpito (gioco.gd).
const ARRIVO := {
	"squarcio": [0.08, 0.0, "", -2.5, -5.5], "fendente": [0.10, 0.0, "", -4.5, -7.5], "affondo_ira": [0.20, 0.0, "", 1.0, -1.0], "carica": [0.16, 0.0, "", -3.0, -4.0],
	"lama_tuono": [0.20, 0.0, "", -4.5, -3.5], "folgorata": [0.06, 0.0, "", -3.0, -5.5], "cerchio_saette": [0.09, 0.0, "", -5.0, -7.5], "cavalca_fulmine": [0.03, 0.0, "", -4.0, -5.0],
	"colpo_roccia": [0.06, 0.0, "percossa", -4.0, -3.5], "scossa_monte": [0.05, 0.0, "percossa", -8.0, -6.0], "frana": [0.17, 0.0, "percossa", -4.0, -2.0], "radici_monte": [0.15, 0.0, "percossa", -8.0, -6.0], "monte_cade": [0.30, 0.0, "percossa", -3.0, -2.0], "falciata_sella": [0.11, 0.0, "", -4.0, -7.0],
	"carica_travolgente": [0.24, 0.0, "", -3.5, -4.5], "impennata_ferro": [0.40, 0.0, "percossa", -8.0, -6.0], "galoppo_tuono": [0.27, 0.0, "", -7.0, -7.0], "giudizio_tuoni": [0.33, 0.0, "", -5.0, -4.0],
	"colpo_rapido": [0.05, 0.0, "", -1.0, -4.0], "ventaglio": [0.10, 34.0, "punta", -4.0, -9.0], "taglio_netto": [0.13, 0.0, "", -1.0, -3.0], "colpo_gola": [0.05, 0.0, "", 0.0, -4.0],
	"taglio_finale": [0.14, 0.0, "", -3.0, -4.0], "danza_lame": [0.06, 0.0, "", -8.0, -9.0], "passo_ombra": [0.16, 0.0, "", -4.5, -6.5],
	"pioggia_frecce": [0.06, 0.0, "", -6.0, -7.0], "mille_ombre": [0.12, 0.0, "", -5.0, -5.0], "lame_galoppo": [0.06, 34.0, "punta", -3.0, -7.0],
	"passaggio_tagliente": [0.16, 0.0, "", -3.5, -5.5], "agguato_buio": [0.21, 0.0, "", -3.5, -5.5], "branco_ombre": [0.14, 0.0, "punta", -4.5, -6.5],
	"richiamo": [0.05, 0.0, "freccia", -2.0, -4.0],
	"primo_taglio": [0.08, 0.0, "", -2.0, -6.0], "andana": [0.10, 0.0, "", -4.0, -8.0], "sudario": [0.10, 0.0, "", -5.0, -7.0], "vena_aperta": [0.0, 30.0, "falce_colpo", -2.5, -5.5], "cerchio_sangue": [0.09, 0.0, "", -4.0, -8.0], "patto_sangue": [0.10, 0.0, "", -30.0, -7.0], "marea_rossa": [0.34, 0.0, "", -30.0, -5.0],
	"falciata": [0.08, 0.0, "", -2.0, -6.0], "mulinello": [0.10, 0.0, "", -4.0, -8.0], "mietitura": [0.10, 0.0, "", 0.0, -3.0], "balzo_corvo": [0.27, 0.0, "", -2.5, -5.0],
	"uncino": [0.11, 0.0, "", -3.5, -5.5], "decapitazione": [0.13, 0.0, "", 1.0, -2.0], "luna_sangue": [0.0, 34.0, "falce_colpo", -1.5, -4.5], "grande_messe": [0.10, 0.0, "", -5.0, -5.0],
	"solco": [0.20, 0.0, "", -4.5, -6.5], "zoccoli_pira": [0.10, 0.0, "", -8.0, -8.0], "calata_boia": [0.34, 0.0, "", -4.0, -5.0], "ruota_falci": [0.10, 0.0, "", -5.0, -7.0],
	"dardo_osso": [0.0, 34.0, "ossa", -2.0, -5.5], "teschio_urlante": [0.30, 0.0, "", -30.0, -8.0], "lancia_osso": [0.14, 0.0, "ossa", -5.0, -3.0], "fauci_tomba": [0.24, 0.0, "", -30.0, -3.0],
	"evoca_servi": [0.20, 0.0, "", -30.0, -11.0], "punta_osso": [0.0, 34.0, "ossa", -2.0, -5.5], "eruzione_ossa": [0.08, 0.0, "ossa", -5.0, -6.0], "filo_anime": [0.0, 34.0, "", -30.0, -7.0], "corteo_perduti": [0.40, 0.0, "", -30.0, -9.0], "traghettatore": [0.05, 0.0, "", -30.0, -9.0], "mano_sepolta": [0.18, 0.0, "", -30.0, -10.0], "signore_ossa": [0.27, 0.0, "", -30.0, -7.0],
	"dardi_ossa": [0.02, 34.0, "ossa", -3.0, -5.5], "teschio_cometa": [0.42, 0.0, "", -30.0, -5.5], "pioggia_ossa": [0.20, 0.0, "ossa", -7.0, -5.0],
}
const ARRIVO_ARCO := {
	"colpo_rapido": [0.0, 52.0, "", -1.0, -5.0], "ventaglio": [0.0, 50.0, "", -3.5, -7.5], "taglio_netto": [0.0, 64.0, "", 1.0, -2.0], "colpo_gola": [0.0, 60.0, "", 0.5, -3.5], "taglio_finale": [0.0, 64.0, "", 0.5, -2.5],
	"danza_lame": [0.50, 0.0, "", -6.0, -8.0], "pioggia_frecce": [0.50, 0.0, "", -6.0, -8.0],
	"ala_vento": [0.15, 34.0, "", -2.5, -6.0],
	"freccia_piantata": [0.0, 52.0, "", -1.0, -5.0], "ventaglio_frecce": [0.0, 50.0, "", -3.5, -7.5], "cielo_frecce": [0.24, 0.0, "", -5.0, -6.0],
}

const SENZA_ARRIVO := 0.15       # auree, cure, scudi: quando «succede» la regia di chi non colpisce nessuno

const GESTO := {"sword": "fendente", "daggers": "pugnale", "bow": "arco", "fists": "pugno", "staff": "osso_vola", "scythe": "falce"}       # l'arma nell'aria
const ARMA := {"sword": "taglio", "daggers": "punta", "bow": "freccia", "fists": "percossa", "staff": "ossa", "scythe": "falce_colpo"}       # e quando arriva
## Di che cosa sono fatti i mostri («» = carne: basta il colpo). I nomi sono i `model` di MOBS; sotto, i tipi che fanno eccezione.
const MATERIA := {"arma_errante": "su_metallo", "terracotta": "su_pietra", "general": "su_pietra", "custode": "su_metallo", "obelisk": "su_pietra", "lantern": "su_spirito", "shade": "su_spirito",
	"dummy": "su_legno", "fungo": "su_molle"}
const MATERIA_DI := {"stendardo_caduti": "su_legno", "madre_canne": "su_legno", "lanciere_bronzo": "su_metallo", "martellatore_bronzo": "su_metallo", "armigero_trono": "su_metallo", "giurato_caduto": "su_pietra", "custode_serra": "su_pietra", "custode_insonne": "su_pietra", "guardia_portali": "su_metallo",
	"cavaliere_giuramento": "su_metallo", "colui_che_sedeva": "su_pietra", "yan_fornace": "su_metallo", "campana_errante": "su_metallo", "fiore_luna": "su_molle", "statua_muschio": "su_pietra", "giardiniere_rovi": "su_legno"}
## Con che cosa colpiscono i mostri, sotto al colpo preso da chi gioca: [suono, dB, intonazione].
const COLPO_DEI := {"bandit": ["taglio", -8.0, 1.0], "terracotta": ["percossa", -6.0, 0.8], "general": ["taglio", -4.0, 0.85], "custode": ["taglio", -4.0, 0.85], "arma_errante": ["taglio", -6.0, 1.1], "bandit_archer": ["freccia", -3.0, 1.0],
	"lantern": ["luce_colpo", -9.0, 0.7], "shade": ["ombra_lama", -8.0, 0.8], "fungo": ["su_molle", -6.0, 1.0], "serpe": ["punta", -6.0, 0.9]}
const AURE := {"grido_guerra": "aura_lama", "velo_ombra": "aura_ombra", "ali_corvo": "aura_mietitore", "aura_anime": "aura_negromante"}
const RISVEGLI := {"risveglio_drago": "risveglio_lama", "cuore_monte": "risveglio_lama", "eclissi": "risveglio_ombra", "luna_cacciatore": "risveglio_ombra", "luna_rossa": "risveglio_mietitore", "sete_rossa": "risveglio_mietitore", "ora_morti": "risveglio_negromante", "ponte_vivi": "risveglio_negromante"}
const RISVEGLIO_FRA := 0.35       # il fiato trattenuto prima che il Risveglio divampi (effetti.gd)
## Quando culmina il suono: subito per il drago e il sole, più tardi per l'eclissi che si chiude e la luce che scende (tecniche.gd).
const CULMINA_RISVEGLIO := {"risveglio_lama": 0.36, "risveglio_ombra": 0.77, "risveglio_mietitore": 0.45, "risveglio_negromante": 0.77}
## In più, sui colpi base durante il Risveglio.
const RISVEGLIATO := {"lama": ["fiamma", -8.0, 1.1], "ombra": ["marchio", -4.0, 0.9], "mietitore": ["falce", -6.0, 1.2], "negromante": ["urlo_teschio", -11.0, 1.25]}

var _raccoglie: AudioStreamPlayer = null       # il lancio in corso di chi gioca
var _cura_t := 0                               # quando si è sentita l'ultima cura ricevuta
var _cura_mia := 0                             # quando una tecnica di cura si è fatta sentire da sé
var _presi := {}                               # colpi dello stesso istante, per non sommarne dieci: "chi tecnica" → [quando, quanti]


# ------------------------------------------------------------------ strumenti
func _me() -> Entita:
	return gioco.me


## Il passo di chi arriva dal nemico col colpo (Passi.porta): piano, sotto al colpo che segue. [quando, suono, dB, dove, intonazione]
const PASSO := {
	"lama": [[0.0, "carica", -13.0, "io", 1.25]],
	"ombra": [[0.0, "ombra_passo", -9.0, "io", 1.2], [0.06, "pugnale", -10.0, "la", 1.15]],
	"mietitore": [[0.0, "catena", -6.0, "io", 1.1], [0.05, "falce", -11.0, "la", 0.9]],
}


func passo(classe: String, s: Entita, m: Dictionary) -> void:
	var la := Dati.suolo(float(m.tx), float(m.tz)) + Vector3(0, 1.0, 0)
	for v: Array in PASSO.get(classe, []):
		_voce(v, s, la, la)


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
func pietre_tornano(chi: Entita) -> void:
	_suona("roccia", chi == _me(), _io(chi), -9.0, 1.15, 1, 0.0)
	_suona("terra", chi == _me(), _io(chi), -7.0, 0.9, 1, 0.0)


func lega(chi: Entita) -> void:
	_suona("catena", false, chi.petto(), -6.0, 0.72, 1, 0.0)
	_suona("aura_negromante", false, chi.petto(), -9.0, 0.8, 1, 0.05)


func fischio_carica(chi: Entita, fra: float) -> void:
	var lui := chi.id                          # il numero, non l'entità: se intanto sparisce, la funzione che la tiene si lamenta nel registro
	get_tree().create_timer(maxf(0.01, fra - 0.3)).timeout.connect(func() -> void:
		var c := gioco._ent(lui) as Entita
		if c != null and not c.morto and gioco.lanci_nemici.has(lui):
			_fischio(c, 0.3))


## Fra quanti secondi un colpo di tecnica arriva su chi lo prende, contando da quando parte la sua regia (`aspetta`: il gesto che la precede).
func arrivo(sk: String, s: Entita, d: Entita) -> float:
	var a := _voce_arrivo(sk, s)
	if a.is_empty():
		return aspetta(sk, s)
	return aspetta(sk, s) + float(a[0]) + (s.global_position.distance_to(d.global_position) / float(a[1]) if float(a[1]) > 0.0 else 0.0)


## Quanto aspettano effetti, suoni e colpi di una tecnica perché il gesto di chi la fa arrivi a segno insieme a loro.
func aspetta(sk: String, s: Entita) -> float:
	if s == null or s.corpo == null:
		return 0.0
	return s.corpo.ritardo(sk, arrivo_nudo(sk, s))


## Quando arriva il colpo contando da quando comincia la regia, senza il gesto che la precede né il volo.
static func arrivo_nudo(sk: String, s: Entita) -> float:
	var a := _voce_arrivo(sk, s)
	return float(a[0]) if not a.is_empty() else SENZA_ARRIVO


## Fra quanti secondi l'arma arriva, contando da adesso che il gesto parte.
func segno_di(sk: String, s: Entita) -> float:
	return aspetta(sk, s) + arrivo_nudo(sk, s)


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
	# colpi in catena (Personaggio.CATENE): ognuno un filo più alto di quello prima, si sente che si sta salendo
	var sale := 1.0 + 0.07 * (s.corpo as Personaggio).anello(id) if s.corpo is Personaggio else 1.0
	for v: Array in voci:
		_voce(v if sale == 1.0 or v.size() < 5 else [v[0], v[1], v[2], v[3], float(v[4]) * sale], s, lui, la)
	if int(m.get("pot", 0)) == 1 and RISVEGLIATO.has(String(sk.get("cls", ""))):
		var r: Array = RISVEGLIATO[String(sk.cls)]
		_metti(0.10, r[0], s, lui, r[1], r[2])
	if int(m.get("ris", 0)) == 1:
		_metti(0.20, "onda", s, lui, -4.0, 0.85)


## Scheletri che si rialzano: uno scricchiolio a testa.
func servi(s: Entita, quanti: int) -> void:
	for i in range(mini(quanti, 5)):
		_metti(0.08 + 0.10 * i, "terra_ossa", s, _io(s), -6.0, 1.0 + 0.07 * i)


## Un compagno riportato in piedi dal Traghettatore.
func riportato(chi: Entita) -> void:
	_metti(0.3, "sangue_cura", chi, _io(chi), 2.0, 1.2)
	_metti(0.1, "terra_ossa", chi, _io(chi), -2.0, 0.8)


## I poteri dei pezzi unici: [quando, suono, volume, intonazione].
const UNICI := {
	"prestito": [[0.0, "ombra_passo", -8.0, 0.75], [0.5, "raccoglie", -5.0, 0.8]],
	"riso": [[0.0, "su_legno", -4.0, 1.5], [0.12, "su_legno", -6.0, 1.7]],
	"pianto": [[0.0, "su_legno", -5.0, 0.7], [0.10, "taglio", -7.0, 0.8]],
	"sipario": [[0.0, "su_legno", 0.0, 1.25], [0.13, "su_legno", 0.0, 1.25], [0.20, "vortice", -4.0, 0.7], [0.24, "scossa", -5.0, 0.8]],
	"rintocco": [[0.10, "bronzo", 1.0, 0.72], [0.14, "scossa", -6.0, 0.9]],
	"campana_muta": [[0.10, "bronzo", -1.0, 1.0], [0.16, "scudo", -4.0, 0.9]],
	"pennello": [[0.0, "ventaglio", -7.0, 0.7], [0.08, "su_legno", -5.0, 1.1]],
	"schizzo": [[0.0, "su_legno", -2.0, 0.8], [0.03, "marchio_scoppia", -6.0, 0.6]],
	"registro": [[0.0, "ventaglio", -5.0, 0.8], [0.45, "su_legno", -3.0, 1.0]],
	"mai_scritto": [[0.0, "ombra_passo", 0.0, 0.6], [0.22, "esecuzione", -4.0, 0.7], [0.24, "su_legno", 1.0, 0.7]],
}
func unico(m: Dictionary, s: Entita, d: Entita) -> void:
	var quale := String(m.get("u", ""))
	if quale == "due_facce":
		quale = String(m.get("a", "riso"))
	var chi := s if s != null else d
	if chi == null:
		return
	var punto := d.petto() if d != null and quale in ["pianto", "sipario", "pennello", "schizzo"] else _io(chi)
	for v: Array in UNICI.get(quale, []):
		_metti(float(v[0]), String(v[1]), chi, punto, float(v[2]), float(v[3]))


## Il laccio dell'Ala di Vento è scattato.
func laccio(s: Entita, presi: Array) -> void:
	if not presi.is_empty():
		_metti(0.02, "catena", s, (presi[0] as Entita).petto(), -3.0, 1.35)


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
	match String(sk.get("id", "")):
		"giudizio_tuoni": return 0.30 + onde * passo
		"monte_cade": return 0.30                          # la prima caduta è la più forte
		"mille_ombre": return 0.32 + onde * passo
		"cielo_frecce": return 0.24 + (onde - 1) * passo
		"grande_messe": return 0.02 + (onde - 1) * passo
		"marea_rossa": return 0.34 + (onde - 1) * passo
		"signore_ossa": return 0.27 + (onde - 1) * passo
		"traghettatore": return 0.05 + (onde - 1) * passo
	return 0.35 + onde * passo


## Le otto Supreme, coi tempi delle loro regie: la carica culmina quando arriva il colpo finale.
func _suprema(sk: Dictionary, s: Entita, lui: Vector3, la: Vector3) -> void:
	var io := _io(s)
	var onde := int(sk.get("waves", 4))
	var passo := float(sk.get("waveGap", 0.3))
	var tot := onde * passo
	var fine := fine_suprema(sk)
	match String(sk.get("id", "")):
		"monte_cade":
			_metti(0.10, "suprema_carica", s, io, -4.0, 0.7, 3)
			for i in range(onde):
				var q := 0.30 + passo * i
				_metti(q, "martello", s, lui, 1.0 - 2.0 * i, 0.62 + 0.06 * i, 3)
				_metti(q + 0.02, "terra", s, lui, 1.0 - 1.5 * i, 0.7)
				_metti(q + 0.08, "roccia", s, lui, -1.0 - i, 0.75 + 0.1 * i)
			_metti(fine, "suprema_lama", s, io if s == _me() else lui, -2.0, 0.72, 3)
			_metti(tot + 0.55, "roccia", s, lui, -7.0, 0.7)
		"cielo_frecce":
			_metti(0.02, "freccia_potente", s, io, -1.0, 0.8)
			for i in range(onde):
				_metti(0.22 + passo * i, "frecce_pioggia", s, lui, 1.0, 0.92 + 0.05 * i)
				_metti(0.24 + passo * i, "roccia", s, lui, -7.0, 1.15)
			_metti(fine, "suprema_carica", s, io, -5.0, 1.1, 3)
			_metti(fine, "suprema_ombra", s, io if s == _me() else lui, -2.0, 1.15, 3)
		"marea_rossa":
			_metti(0.05, "sangue_cura", s, io, -2.0, 0.6)
			for i in range(onde):
				_metti(0.30 + passo * i, "onda", s, lui, 1.0, 0.62 + 0.03 * i)
				_metti(0.34 + passo * i, "terra", s, lui, -5.0, 0.85)
			_metti(fine, "suprema_carica", s, io, -5.0, 0.8, 3)
			_metti(fine, "suprema_mietitore", s, io, -1.0, 0.85, 3)
		"traghettatore":
			_metti(0.10, "urlo_teschio", s, lui, -3.0, 0.55)
			_metti(0.05, "terra_ossa", s, lui, -3.0, 0.6)
			for i in range(onde):
				_metti(0.10 + passo * i, "onda", s, lui, -4.0, 0.7)
				_metti(0.16 + passo * i, "sangue_cura", s, io, -3.0, 1.0 + 0.04 * i)
			_metti(fine, "suprema_negromante", s, io if s == _me() else lui, -5.0, 1.2, 3)
		"giudizio_tuoni":
			_metti(0.13, "carica", s, io, -2.0, 0.9)
			for k in range(6):
				var q := 0.18 + tot * k / 6.0 + 0.15
				_metti(q, "lama_cade", s, lui, -5.0 + 0.5 * k, 1.12 - 0.04 * k)
				if k % 2 == 1:
					_metti(q + 0.02, "tuono_colpo", s, lui, -8.0, 1.1)
			_metti(fine, "suprema_carica", s, io, -3.0, 0.9, 3)
			_metti(fine, "suprema_lama", s, io if s == _me() else lui, 0.0, 1.0, 3)
		"mille_ombre":
			_metti(0.12, "ombra_passo", s, io, -1.0)
			var copie := 8
			for i in range(copie):
				_metti(0.2 + tot * i / copie, "pugnale_pianta", s, lui, -5.0, randf_range(0.92, 1.1))
				if i % 2 == 0:
					_metti(0.27 + tot * i / copie, "ombra_lama", s, lui, -5.0, randf_range(0.95, 1.1))
			_metti(fine, "suprema_carica", s, io, -5.0, 1.1, 3)
			_metti(fine, "suprema_ombra", s, io if s == _me() else lui, 0.0, 1.0, 3)
		"grande_messe":
			_metti(0.0, "corvo", s, io, -3.0, 0.8)
			for i in range(onde):
				_metti(0.02 + passo * i, "falce", s, io, 1.0, 0.62 - 0.05 * i)
				_metti(0.06 + passo * i, "roccia", s, io, -5.0 + i, 0.8)
			_metti(fine, "suprema_carica", s, io, -5.0, 0.85, 3)
			_metti(fine, "suprema_mietitore", s, io, 0.0, 1.0, 3)
		"signore_ossa":
			_metti(0.04, "terra_ossa", s, lui, 2.0, 0.6)
			_metti(0.12, "urlo_teschio", s, lui, -2.0, 0.5)
			for i in range(onde - 1):
				_metti(0.27 + passo * i, "terra", s, lui, -3.0, 0.9)
				_metti(0.27 + passo * i, "ossa", s, lui, -4.0, 0.6)
			_metti(fine, "suprema_carica", s, io, -4.0, 0.9, 3)
			_metti(fine, "suprema_negromante", s, io if s == _me() else lui, 0.0, 1.0, 3)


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


## Uscita per un soffio: il vento dello scoppio che le passa accanto, e le schegge che si fermano a mezz'aria.
func soffio(s: Entita) -> void:
	var mio := s == _me()
	Suoni.qui("carica", s.petto(), -5.0 if mio else -13.0, 1.35, 2 if mio else 0)
	Suoni.qui("scudo_rompe", s.petto(), -11.0 if mio else -18.0, 1.6, 1 if mio else 0)


## Un boss che va altrove: stacca, corre, o si disfa.
func salta(e: Entita, come: String) -> void:
	match come:
		"miraggio":
			Suoni.qui("ombra_passo", e.petto(), 0.0, 0.7, 3)
			Suoni.qui("onda", e.petto(), -6.0, 0.8, 2)
		"carica":
			Suoni.qui("carica", e.petto(), 0.0, 0.7, 3)
			Suoni.qui("roccia", e.petto(), -4.0, 0.8, 2)
		_:
			Suoni.qui("roccia", e.petto(), 0.0, 0.7, 3)
			Suoni.qui("terra", e.petto(), -4.0, 0.7, 2)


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


## Un effetto che si accende da sé (Risonanza, prossimo colpo istantaneo…): un tocco di cristallo. Il lampo della Via (`pieno`) ha sotto anche la carica: si deve sentire
## senza guardare la barra.
func acceso(pieno := false) -> void:
	Suoni.addosso("stelle", -3.0 if pieno else -5.0, 1.2, 2 if pieno else 1)
	if pieno:
		Suoni.addosso("carica", -8.0, 1.5, 2)


# ------------------------------------------------------------------ la mano (mano.gd, scoppi.gd)
## Chi cade carico scoppia: [suono, dB, intonazione], e sotto un secondo strato.
const SCOPPI := {
	"statica": [["tuono_colpo", -3.5, 0.86], ["scossa", -6.0, 0.80]],
	"marchio": [["marchio_scoppia", -1.0, 0.82], ["ombra_lama", -6.0, 0.75]],
	"sangue": [["terra_ossa", -4.0, 0.72], ["sangue_cura", -4.0, 0.60]],
}


func scoppio(chi: Entita, dove: Vector3, tipo: String) -> void:
	if not _primi(chi, "scoppio", 3):          # dieci insieme sono rumore
		return
	for v: Array in SCOPPI.get(tipo, SCOPPI.statica):
		_suona(v[0], chi == _me(), dove, float(v[1]), float(v[2]) * randf_range(0.93, 1.05), 3, 0.0)


## Al più `quanti` uguali in un quarto di secondo.
func _primi(chi: Entita, che: String, quanti: int) -> bool:
	if chi == null:
		return false
	var k := "%d %s" % [chi.id, che]
	var ora := Gesti.ora()
	var era: Array = _presi.get(k, [0, 0])
	if ora - int(era[0]) > 250:
		era = [ora, 0]
	era[1] = int(era[1]) + 1
	_presi[k] = era
	return int(era[1]) <= quanti


## Il lampo è stato usato: le ali partono.
func lampo_preso(chi: Entita) -> void:
	_suona("carica", chi == _me(), _io(chi), -4.0, 1.3, 2, 0.0)


## Il colpo finale non era pronto: il ferro rimbalza, sordo.
func a_vuoto_finale(chi: Entita, dove: Vector3) -> void:
	_suona("parata", chi == _me(), dove, -3.0, 0.62, 2, 0.0)
	_suona("aura_spenta", chi == _me(), _io(chi), -6.0, 0.8, 1, 0.0)


## Un lume raccolto: di vita o di risorsa.
func lume(vita: bool) -> void:
	Suoni.addosso("cura" if vita else "stelle", -10.0, 1.35 if vita else 0.95, 1)


## Un colpo grosso l'ha preso in pieno: tutto si ferma.
func barcolla(chi: Entita) -> void:
	_suona("barcolla", chi == _me(), _io(chi), 0.0, 1.0, 3, 0.0)

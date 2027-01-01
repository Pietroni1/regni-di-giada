class_name Mostri
extends RefCounted
## Figure dei mostri: una ricetta per ogni tipo di MOBS (lupi, cinghiali, orsi, tigri, scimmie, spiriti delle lanterne,
## ombre, banditi, statue, capi) in modo che ogni famiglia si riconosca dalla sagoma e ogni élite dal suo segno.
##  - bestie a quattro zampe: mostri.glb (tools/blender/mostri.py, scheletro degli animali) + bestia.gdshader;
##  - lanterne e ombre: figure costruite da codice che si animano da sole (classi Lanterna e Ombra qui sotto);
##  - umanoidi: corpo base con i completi delle classi, accessori (maschere, turbanti, cappelli, stendardi), armi;
##    le statue con statua.gdshader su tutto il corpo.
## Materiali e mesh condivisi fra i mostri dello stesso tipo (un branco usa un materiale solo); nessuna luce dinamica.
## Élite (vita ≥ 1000, come il server) e capi: un po' più grandi e con le pietre che gli si staccano da sotto i piedi (segno_terra.gd).

const Forme := preload("res://script/forme_armi.gd")

static var _mat: Dictionary = {}       # materiali condivisi per chiave
static var _mesh: Dictionary = {}      # mesh condivise per chiave

## Bestie: specie di mostri.glb e parametri del mantello (bestia.gdshaderinc). colore = `color` di MOBS se manca.
const BESTIE := {
	"lupo": {"specie": "lupo", "colore": Color(0.4, 0.37, 0.34), "criniera": Color(0.13, 0.12, 0.13), "ventre": Color(0.6, 0.55, 0.47), "occhi": Color(0.95, 0.7, 0.2)},
	"lupo_branco": {"specie": "lupo", "colore": Color(0.42, 0.33, 0.24), "sella": 0.9, "segni": Color(0.1, 0.07, 0.06), "criniera": Color(0.17, 0.11, 0.075), "ventre": Color(0.62, 0.52, 0.39), "occhi": Color(0.95, 0.75, 0.25)},
	"lupo_canne": {"specie": "lupo", "ventre": Color(0.49, 0.47, 0.32), "colore": Color(0.31, 0.32, 0.2), "strisce": 0.7, "segni": Color(0.06, 0.07, 0.04), "criniera": Color(0.11, 0.125, 0.065), "occhi": Color(0.7, 1.0, 0.35)},
	"sciacallo_dune": {"specie": "sciacallo", "colore": Color(0.54, 0.37, 0.2), "raso": 1.0, "criniera": Color(0.12, 0.085, 0.075), "ventre": Color(0.72, 0.58, 0.39), "interno": Color(0.5, 0.24, 0.22), "occhi": Color(1.0, 0.6, 0.15), "occhi_luce": 2.0},
	"segugio_cenere": {"specie": "lupo_capo", "criniera": Color(0.1, 0.09, 0.1), "ventre": Color(0.3, 0.28, 0.3), "punte": Color(0.56, 0.52, 0.52), "faccia": Color(0.44, 0.33, 0.35), "sella": 0.8, "segni": Color(0.06, 0.05, 0.07),
			"occhi": Color(0.8, 0.55, 1.0), "occhi_luce": 3.2},
	"cane_brace": {"specie": "lupo", "colore": Color(0.13, 0.105, 0.105), "criniera": Color(0.06, 0.05, 0.055), "ventre": Color(0.2, 0.15, 0.14), "punte": Color(0.5, 0.45, 0.43), "segni": Color(1.0, 0.3, 0.05), "tizzone": 1.0,
			"scuro": Color(0.05, 0.04, 0.045), "occhi": Color(1.0, 0.7, 0.2), "occhi_luce": 3.0},
	"volpe_lumi": {"specie": "volpe", "raso": 0.5, "colore": Color(0.51, 0.23, 0.085), "criniera": Color(0.17, 0.055, 0.035), "ventre": Color(0.74, 0.62, 0.46), "cristallo": Color(1, 0.42, 0.07), "fuoco": 1.0,
			"occhi": Color(1.0, 0.72, 0.2), "occhi_luce": 1.7},
	"leone_giada": {"specie": "leone", "raso": 1.0, "giada": 1.0, "pennello": 0.3, "colore": Color(0.155, 0.225, 0.175), "ventre": Color(0.33, 0.35, 0.26), "criniera": Color(0.055, 0.09, 0.075), "punte": Color(0.16, 0.22, 0.17), "segni": Color(0.80, 0.52, 0.17), "segni_luce": 1.1,
			"scuro": Color(0.04, 0.08, 0.075), "faccia": Color(0.10, 0.17, 0.14), "interno": Color(0.42, 0.08, 0.06), "metallo": Color(0.56, 0.36, 0.12), "zanne": Color(0.66, 0.58, 0.4), "artigli": Color(0.42, 0.28, 0.1), "occhi": Color(1.0, 0.78, 0.25), "occhi_luce": 3.0},
	"lupo_alfa": {"specie": "lupo_capo", "criniera": Color(0.13, 0.12, 0.17), "ventre": Color(0.46, 0.43, 0.44), "punte": Color(0.34, 0.35, 0.46), "faccia": Color(0.46, 0.3, 0.31), "occhi": Color(1.0, 0.18, 0.1), "occhi_luce": 3.0},
	"lupo_anziano": {"specie": "lupo_capo", "criniera": Color(0.58, 0.57, 0.58), "ventre": Color(0.66, 0.64, 0.62), "sella": 0.5, "segni": Color(0.45, 0.47, 0.55),
			"occhi": Color(0.4, 0.8, 1.0), "occhi_luce": 3.0},
	"cinghiale": {"specie": "cinghiale", "raso": 0.8, "colore": Color(0.44, 0.28, 0.17), "criniera": Color(0.13, 0.085, 0.065), "ventre": Color(0.55, 0.4, 0.27), "punte": Color(0.58, 0.43, 0.28), "faccia": Color(0.62, 0.36, 0.33), "umida": 1.0,
			"interno": Color(0.42, 0.2, 0.19), "occhi": Color(0.95, 0.55, 0.12)},
	"cinghiale_zanne_ferro": {"specie": "cinghiale_ferro", "raso": 0.6, "colore": Color(0.38, 0.235, 0.16), "criniera": Color(0.165, 0.11, 0.095), "ventre": Color(0.49, 0.34, 0.235), "punte": Color(0.49, 0.34, 0.24), "metallo": Color(0.39, 0.37, 0.35), "ruggine": 1.0,
			"faccia": Color(0.62, 0.3, 0.26), "umida": 1.0, "interno": Color(0.3, 0.13, 0.1), "occhi": Color(1.0, 0.3, 0.1), "occhi_luce": 2.5},
	"orso_nero": {"specie": "orso", "colore": Color(0.2, 0.15, 0.125), "mezzaluna": 1.0, "luna": 1.6, "ventre": Color(0.42, 0.29, 0.18), "criniera": Color(0.115, 0.095, 0.1), "punte": Color(0.34, 0.245, 0.17), "faccia": Color(0.5, 0.31, 0.29),
			"scuro": Color(0.13, 0.11, 0.115), "zanne": Color(0.8, 0.7, 0.5), "artigli": Color(0.4, 0.32, 0.24), "occhi": Color(1.0, 0.45, 0.1)},
	"orso_ventre_giada": {"specie": "orso", "colore": Color(0.095, 0.105, 0.09), "ventre": Color(0.10, 0.20, 0.145), "ventre_luce": 1.1, "filtra": 1.0, "luna": 0.6, "criniera": Color(0.05, 0.06, 0.055), "punte": Color(0.17, 0.20, 0.155), "faccia": Color(0.20, 0.195, 0.165),
			"scuro": Color(0.1, 0.12, 0.115), "zanne": Color(0.8, 0.74, 0.56), "artigli": Color(0.22, 0.25, 0.20), "occhi": Color(0.4, 1.0, 0.6), "occhi_luce": 3.0},
	"tigre_spettrale": {"specie": "tigre", "spettro": Color(0.55, 0.8, 1.0), "raso": 1.0, "tigrato": 1.0, "segni_pieni": 1.0, "segni": Color(0.7, 0.9, 1.0), "segni_luce": 1.6, "occhi": Color(0.6, 0.9, 1.0), "occhi_luce": 4.0},
	"tigre_cenere": {"specie": "tigre", "raso": 1.0, "tigrato": 1.0, "colore": Color(0.34, 0.315, 0.30), "ventre": Color(0.50, 0.46, 0.42), "criniera": Color(0.085, 0.070, 0.075), "segni": Color(1.0, 0.27, 0.045), "segni_luce": 1.5,
			"faccia": Color(0.28, 0.22, 0.22), "interno": Color(0.40, 0.09, 0.06), "zanne": Color(0.80, 0.73, 0.58), "artigli": Color(0.95, 0.30, 0.06), "occhi": Color(1.0, 0.55, 0.12), "occhi_luce": 3.0},
	"tigre_smeraldo": {"specie": "tigre", "raso": 1.0, "tigrato": 1.0, "colore": Color(0.115, 0.185, 0.135), "ventre": Color(0.38, 0.38, 0.28), "criniera": Color(0.04, 0.075, 0.06), "segni": Color(0.16, 0.62, 0.34), "segni_luce": 1.3,
			"faccia": Color(0.28, 0.22, 0.22), "artigli": Color(0.1, 0.13, 0.12), "occhi": Color(0.3, 1.0, 0.5), "occhi_luce": 2.4},
	"tigre_sole_rovente": {"specie": "tigre", "raso": 1.0, "tigrato": 1.0, "colore": Color(0.50, 0.215, 0.075), "ventre": Color(0.56, 0.43, 0.29), "criniera": Color(0.26, 0.09, 0.035), "segni": Color(1.0, 0.27, 0.05), "segni_luce": 2.0,
			"faccia": Color(0.6, 0.3, 0.27), "artigli": Color(0.13, 0.1, 0.09), "occhi": Color(1.0, 0.58, 0.1), "occhi_luce": 2.2},
	"scimmia": {"specie": "scimmia", "colore": Color(0.34, 0.23, 0.135), "taglia": 1.5, "faccia": Color(0.34, 0.15, 0.11), "criniera": Color(0.37, 0.26, 0.15), "ventre": Color(0.44, 0.31, 0.2), "scuro": Color(0.17, 0.1, 0.08), "occhi": Color(0.98, 0.64, 0.14), "occhi_luce": 2.0, "coriacea": 0.155},
	"volpe_luna": {"specie": "volpe", "raso": 0.5, "colore": Color(0.55, 0.55, 0.58), "criniera": Color(0.14, 0.145, 0.25), "ventre": Color(0.7, 0.69, 0.68), "cristallo": Color(0.2, 0.44, 0.95), "fuoco": 1.0,
			"occhi": Color(0.42, 0.76, 1.0), "occhi_luce": 1.7},
	"scimmia_urlatrice": {"specie": "scimmia_urlatrice", "taglia": 1.5, "colore": Color(0.31, 0.19, 0.105), "faccia": Color(0.15, 0.085, 0.08), "criniera": Color(0.26, 0.075, 0.045), "ventre": Color(0.29, 0.12, 0.08), "interno": Color(0.52, 0.1, 0.09), "scuro": Color(0.1, 0.07, 0.06), "occhi": Color(1.0, 0.4, 0.1), "occhi_luce": 2.4, "coriacea": 0.20},
}
## Ripieghi per modello (mostri nuovi senza ricetta propria)
const SPECIE_DI := {"wolf": "lupo", "boar": "cinghiale", "bear": "orso", "tiger": "tigre", "monkey": "scimmia"}

## Lanterne: carta, fiamma, nastri e particolarità
const LANTERNE := {
	"spirito_lanterna": {"carta": Color(0.98, 0.6, 0.26), "fiamma": Color(1.0, 0.55, 0.15), "nastri": Color(0.75, 0.12, 0.08)},
	"lanterna_cripta": {"carta": Color(0.5, 0.42, 0.95), "fiamma": Color(0.55, 0.45, 1.0), "nastri": Color(0.12, 0.1, 0.16), "crepe": 1.0, "catene": true},
	"lanterna_instabile": {"carta": Color(1.0, 0.35, 0.22), "fiamma": Color(1.0, 0.3, 0.08), "nastri": Color(0.2, 0.08, 0.06), "crepe": 1.5, "tremolio": 1.0},
	"eco_spirito": {"carta": Color(0.75, 0.88, 1.0), "fiamma": Color(0.6, 0.85, 1.0), "nastri": Color(0.85, 0.9, 1.0), "luce": 1.0},
	"campana_errante": {"carta": Color(1.0, 0.66, 0.8), "fiamma": Color(1.0, 0.8, 0.5), "nastri": Color(0.9, 0.82, 0.6), "luce": 1.0},
	"lume_senza_nome": {"carta": Color(0.55, 1.0, 0.6), "fiamma": Color(0.45, 1.0, 0.5), "nastri": Color(0.1, 0.2, 0.12), "crepe": 0.8, "catene": true},
	"spirito_canna": {"carta": Color(0.62, 0.9, 0.42), "fiamma": Color(0.55, 1.0, 0.35), "nastri": Color(0.3, 0.45, 0.18), "canne": 1.0},
}
const OMBRE := {
	"ombra_cripta": {"veste": Color(0.07, 0.06, 0.1), "contorno": Color(0.45, 0.25, 0.95), "occhi": Color(0.75, 0.55, 1.0)},
	"velo_spore": {"veste": Color(0.03, 0.12, 0.11), "contorno": Color(0.25, 1.0, 0.85), "occhi": Color(0.6, 1.0, 0.9), "opacita": 0.55},
	"dama_luna": {"veste": Color(0.16, 0.14, 0.3), "contorno": Color(0.8, 0.75, 1.0), "occhi": Color(1.0, 0.95, 1.0), "opacita": 0.8},
	"anima_miraggio": {"veste": Color(0.5, 0.36, 0.2), "contorno": Color(1.0, 0.65, 0.25), "occhi": Color(1.0, 0.85, 0.4), "opacita": 0.5},
}

## Umanoidi. completo: [classe, grado]; arma: tipo del gioco o "lancia"/"falcione"/"cerbottana"; testa: stile di metti_testa;
## capi: capi extra del modello (elmi, cappelli); acc: accessori da codice; colori: stoffa, stoffa2, fascia, regno.
const UMANI := {
	"bandito": {"completo": ["ombra", 0], "elmo": 1, "arma": "sword", "stoffa": Color(0.36, 0.26, 0.18), "stoffa2": Color(0.2, 0.16, 0.12), "fascia": Color(0.55, 0.12, 0.08), "maschera": Color(0.6, 0.12, 0.08)},
	"arciere_bandito": {"completo": ["ombra", 1], "arma": "bow", "testa": "short", "capi": ["cappello_paglia"], "acc": ["fazzoletto"], "stoffa": Color(0.3, 0.32, 0.2), "stoffa2": Color(0.2, 0.18, 0.13), "fascia": Color(0.45, 0.35, 0.2), "maschera": Color(0.15, 0.13, 0.12)},
	"predone": {"completo": ["lama", 0], "arma": "daggers", "testa": "topknot", "acc": ["fascia_fronte", "pelliccia"], "stoffa": Color(0.48, 0.2, 0.12), "stoffa2": Color(0.18, 0.12, 0.1), "fascia": Color(0.25, 0.18, 0.12), "maschera": Color(0.85, 0.75, 0.55)},
	"razziatore_gola": {"completo": ["lama", 1], "elmo": 3, "arma": "sword", "acc": ["pelliccia"], "stoffa": Color(0.32, 0.36, 0.26), "stoffa2": Color(0.16, 0.15, 0.12), "fascia": Color(0.5, 0.4, 0.25), "cuoio": Color(0.3, 0.2, 0.13)},
	"brigante_selva": {"completo": ["ombra", 1], "elmo": 1, "arma": "daggers", "acc": ["foglie"], "stoffa": Color(0.16, 0.28, 0.14), "stoffa2": Color(0.12, 0.16, 0.1), "fascia": Color(0.4, 0.32, 0.15), "maschera": Color(0.1, 0.18, 0.08)},
	"il_quattro": {"completo": ["ombra", 2], "elmo": 1, "arma": "daggers", "capi": ["cappello_paglia"], "acc": ["fazzoletto", "foglie"], "stoffa": Color(0.17, 0.20, 0.12), "stoffa2": Color(0.09, 0.10, 0.07), "fascia": Color(0.46, 0.12, 0.08), "maschera": Color(0.34, 0.08, 0.06)},          # uno solo, e quattro cappelli (shared/incontri.js)
	"cerbottaniere_selva": {"completo": ["ombra", 0], "arma": "cerbottana", "testa": "short", "capi": ["cappello_paglia"], "acc": ["fazzoletto", "foglie"], "stoffa": Color(0.24, 0.32, 0.16), "stoffa2": Color(0.14, 0.18, 0.1), "fascia": Color(0.55, 0.45, 0.2), "maschera": Color(0.35, 0.42, 0.2)},
	"predone_dune": {"completo": ["lama", 1], "arma": "sword", "testa": "bald", "acc": ["turbante", "velo"], "stoffa": Color(0.72, 0.58, 0.38), "stoffa2": Color(0.45, 0.32, 0.2), "fascia": Color(0.6, 0.2, 0.1), "maschera": Color(0.82, 0.72, 0.52)},
	"arciere_simun": {"completo": ["ombra", 1], "arma": "bow", "testa": "bald", "acc": ["turbante", "velo"], "stoffa": Color(0.55, 0.3, 0.16), "stoffa2": Color(0.35, 0.22, 0.14), "fascia": Color(0.75, 0.6, 0.3), "maschera": Color(0.3, 0.12, 0.08)},
	"giardiniere_rovi": {"completo": ["mietitore", 3], "elmo": 3, "arma": "falcione", "acc": ["foglie"], "stoffa": Color(0.12, 0.22, 0.12), "stoffa2": Color(0.08, 0.1, 0.08), "fascia": Color(0.45, 0.25, 0.5), "maschera": Color(0.06, 0.1, 0.06)},
	# Lago del Cielo Capovolto: i custodi del santuario, in bianco, turchese e lacca rossa
	"novizio_sommerso": {"completo": ["mietitore", 1], "elmo": 1, "arma": "fists", "stoffa": Color(0.2, 0.5, 0.56), "stoffa2": Color(0.86, 0.88, 0.84), "fascia": Color(0.8, 0.66, 0.3), "regno": Color(0.16, 0.42, 0.5), "maschera": Color(0.85, 0.9, 0.9)},
	"guardia_portali": {"completo": ["lama", 3], "elmo": 3, "arma": "falcione", "stoffa": Color(0.86, 0.84, 0.78), "stoffa2": Color(0.24, 0.26, 0.3), "fascia": Color(0.72, 0.16, 0.12), "regno": Color(0.72, 0.14, 0.1)},
	"sacerdote_loto": {"completo": ["negromante", 3], "elmo": 2, "arma": "staff", "stoffa": Color(0.9, 0.9, 0.94), "stoffa2": Color(0.5, 0.72, 0.8), "fascia": Color(0.82, 0.68, 0.32), "regno": Color(0.86, 0.5, 0.66), "maschera": Color(0.95, 0.95, 1.0)},
	# Vestigia del Trono Vuoto: la corte caduta porta i completi scuri
	"pellegrino_cenere": {"completo": ["mietitore", 2], "elmo": 2, "arma": "fists", "testa": "short", "stoffa": Color(0.3, 0.28, 0.26), "stoffa2": Color(0.17, 0.16, 0.16), "fascia": Color(0.42, 0.38, 0.32), "regno": Color(0.3, 0.2, 0.42), "luce": Color(0.85, 0.6, 1.0)},
	"armigero_trono": {"completo": ["lama", 3], "elmo": 2, "arma": "lancia", "testa": "short", "regno": Color(0.24, 0.16, 0.36), "luce": Color(0.7, 0.5, 1.0)},
	"sicario_velato": {"completo": ["ombra", 3], "elmo": 3, "arma": "bow", "testa": "short", "regno": Color(0.3, 0.08, 0.14), "luce": Color(1.0, 0.3, 0.4)},
	# i due che si incontrano solo nelle missioni (shared/incontri.js)
	"passo_indietro": {"completo": ["ombra", 4], "elmo": 4, "arma": "daggers", "testa": "short", "regno": Color(0.42, 0.40, 0.46), "luce": Color(0.92, 0.88, 1.0)},
	"secondo_trono": {"completo": ["lama", 3], "elmo": 4, "arma": "sword", "testa": "short", "regno": Color(0.72, 0.70, 0.66), "piastre": Color(0.09, 0.08, 0.10), "bordo": Color(0.62, 0.60, 0.56), "luce": Color(0.95, 0.92, 0.84)},
	"officiante_cieco": {"completo": ["negromante", 3], "elmo": 3, "arma": "staff", "testa": "short", "regno": Color(0.26, 0.2, 0.4), "luce": Color(0.75, 0.6, 1.0)},
	"cavaliere_giuramento": {"completo": ["lama", 4], "elmo": 4, "arma": "falcione", "testa": "short", "acc": ["stendardi"], "regno": Color(0.34, 0.2, 0.5),
			"stendardo": Color(0.16, 0.12, 0.22), "stendardo_oro": Color(0.6, 0.5, 0.8),
			"piastre": Color(0.1, 0.09, 0.13), "bordo": Color(0.5, 0.42, 0.26), "luce": Color(0.85, 0.65, 1.0)},
}
## Statue (corpo base + statua.gdshader). materia: 0 argilla, 1 bronzo, 2 arenaria, 3 pietra scura.
## Creature di terzi (pubblico dominio, modelli/creature/LEGGIMI.md) portate nel gioco da tools/blender/
## importa_creature.py: tipo di mostro → file, altezza in metri, tinta facoltativa. Hanno la precedenza sulle ricette.
const CREATURE := {
	# lupo mannaro: pelo più freddo, occhi azzurri che di notte si accendono, taglio di luna sul pelo
	"lupo_anziano": {"file": "creatura_mannaro", "alta": 2.35, "aspetto": {
		"tinta": Color(0.92, 0.95, 1.08), "dipinto": 0.45,
		"accesi_tono": Vector3(0.1, 0.75, 1.0), "accesi_soglia": 0.6, "accesi_sat": 0.2, "accesi_col": Color(0.35, 0.9, 1.0),
		"accesi_giorno": 1.2, "accesi_notte": 5.0, "bordo": 0.8, "bordo_col": Color(0.5, 0.65, 1.0)}},
	# i servi delle Vestigia: il morto che cammina, ingrigito dalla cenere, con un chiarore viola negli occhi
	"servo_senza_nome": {"file": "creatura_servo", "alta": 2.15, "aspetto": {
		"tinta": Color(0.86, 0.8, 0.84), "grigio": 0.9, "dipinto": 0.3, "ruvido": 0.95,
		"bordo": 0.35, "bordo_col": Color(0.6, 0.5, 0.9)}},
	# Guardiano delle Porte: il golem in pietra nera, vene e gemma viola
	"guardiano_porte": {"file": "creatura_golem", "alta": 3.9, "aspetto": {
		"tinta": Color(0.5, 0.48, 0.56), "grigio": 0.9, "dipinto": 0.3,
		"accesi_tono": Vector3(0.0, 0.8, 0.7), "accesi_soglia": 0.72, "accesi_sat": 0.16,
		"accesi_col": Color(0.7, 0.4, 1.0), "accesi_giorno": 1.0, "accesi_notte": 3.4, "bordo": 0.16, "bordo_col": Color(0.6, 0.45, 1.0)}},
	# golem di pietra e muschio: vene e gemma turchesi che fanno luce (di più di notte)
	"statua_muschio": {"file": "creatura_golem", "alta": 2.7, "aspetto": {
		"tinta": Color(0.66, 0.62, 0.55), "grigio": 0.3, "dipinto": 0.4, "accesi_tono": Vector3(0.0, 0.8, 0.7), "accesi_soglia": 0.72, "accesi_sat": 0.16,
		"accesi_col": Color(0.25, 0.9, 0.6), "accesi_giorno": 0.25, "accesi_notte": 1.8, "bordo": 0.2, "bordo_col": Color(0.4, 0.8, 0.65)}},
	# yeti: il Vegliardo delle Nevi, pelle di ghiaccio che di notte ha un chiarore freddo
	"vegliardo_nevi": {"file": "creatura_yeti", "alta": 3.1, "aspetto": {
		"tinta": Color(0.52, 0.51, 0.49), "grigio": 0.45, "dipinto": 0.3, "ruvido": 0.9,
		"accesi_tono": Vector3(0.2, 0.55, 1.0), "accesi_soglia": 0.7, "accesi_sat": 0.14, "accesi_col": Color(0.35, 0.7, 1.0),
		"accesi_giorno": 0.0, "accesi_notte": 0.06, "bordo": 0.18, "bordo_col": Color(0.6, 0.8, 1.0)}},
}

const STATUE := {
	"soldato_terracotta": {"completo": ["lama", 2], "arma": "sword", "testa": "topknot", "materia": 0, "colore": Color(0.66, 0.4, 0.27)},
	"lanciere_bronzo": {"completo": ["lama", 2], "arma": "lancia", "capi": ["elmo_bronzo"], "materia": 1, "colore": Color(0.55, 0.4, 0.22)},
	"terracotta": {"completo": ["lama", 3], "arma": "sword", "testa": "topknot", "materia": 0, "colore": Color(0.62, 0.34, 0.22), "luce": Color(1.0, 0.42, 0.08)},
	"sentinella_cripta": {"completo": ["lama", 4], "arma": "lancia", "capi": ["elmo_cornuto"], "materia": 1, "colore": Color(0.38, 0.3, 0.2), "luce": Color(0.6, 0.35, 1.0)},
	"guerriero_arenaria": {"completo": ["lama", 1], "arma": "sword", "capi": ["elmo_bronzo"], "materia": 2, "colore": Color(0.8, 0.64, 0.42)},
	"campione_arenaria": {"completo": ["lama", 4], "arma": "falcione", "capi": ["elmo_drago"], "materia": 2, "colore": Color(0.78, 0.6, 0.38), "luce": Color(1.0, 0.7, 0.25), "oro": 1.0},
	# i capi che prima erano un bandito ingrandito: il resto della figura lo mette capi.gd
	"statua_muschio": {"completo": ["lama", 2], "arma": "lancia", "testa": "topknot", "materia": 3, "colore": Color(0.24, 0.34, 0.27), "luce": Color(0.35, 1.0, 0.6)},
}


## I guerrieri vuoti: vasi e bruciaprofumi a forma d'uomo, con la brace dentro (tools/effetti/terrecotte.py → modelli/terrecotte.glb, shader/cotto.gdshader). Camminano e
## combattono con lo scheletro e i gesti di tutti; quando muoiono vanno in cocci (cocci.gd). `figure`: le mesh fra cui si alternano; `materia`: 0 argilla dipinta, 1 bronzo,
## 2 arenaria; `mat`: gli altri numeri dello shader; `vesti`: le tinte della stoffa fra cui cambiano.
## I capi scolpiti (Blocco 33) stanno qui come gli altri, e in più dicono `file` (il loro modello, `capo_NOME`: si carica solo quando ci sono), `pelle` (il loro shader, se la
## materia è loro: `capo_NOME`) e `rompe` (il suono dei cocci: coccio, bronzo o arenaria).
const CAVI := {
	"soldato_terracotta": {"figure": ["coccio_1", "coccio_2", "coccio_1"], "arma": "sword", "lama": "arma_spada", "materia": 0,
		"vesti": [Color(0.46, 0.11, 0.08), Color(0.13, 0.27, 0.24), Color(0.44, 0.28, 0.09), Color(0.14, 0.17, 0.28)], "mat": {"nudo": Color(0.50, 0.34, 0.26)}},
	"terracotta": {"figure": ["coccio_2", "coccio_1"], "arma": "sword", "lama": "arma_spada", "materia": 0, "vesti": [Color(0.60, 0.13, 0.11)],
		"mat": {"accese": 0.8, "crepe": 0.9, "forza": 1.25, "nudo": Color(0.58, 0.38, 0.29)}},
	"soldato_brace": {"figure": ["coccio_2", "coccio_1"], "arma": "sword", "lama": "arma_spada", "materia": 0, "vesti": [Color(0.42, 0.14, 0.12), Color(0.36, 0.26, 0.24)],
		"mat": {"accese": 1.0, "crepe": 1.0, "forza": 1.45, "pittura": 0.46, "nudo": Color(0.47, 0.38, 0.35), "polvere": Color(0.50, 0.46, 0.45)}},
	"fabbro_cenere": {"figure": ["coccio_1"], "arma": "martello", "lama": "arma_maglio", "materia": 0, "vesti": [Color(0.47, 0.39, 0.38)],
		"mat": {"accese": 0.55, "crepe": 0.9, "forza": 1.3, "pittura": 0.40, "piastre": Color(0.46, 0.42, 0.44), "cuoio": Color(0.40, 0.35, 0.35), "nudo": Color(0.53, 0.50, 0.51), "polvere": Color(0.72, 0.70, 0.72), "laccio": Color(0.52, 0.40, 0.36)}},
	"lanciere_bronzo": {"figure": ["bronzo_1"], "arma": "lancia", "lama": "arma_lancia", "materia": 1, "mat": {"nudo": Color(0.72, 0.55, 0.34), "patina": 0.62, "crepe": 0.3}},
	"sentinella_cripta": {"figure": ["bronzo_2"], "arma": "lancia", "lama": "arma_alabarda", "materia": 1,
		"mat": {"nudo": Color(0.58, 0.47, 0.36), "patina": 0.85, "crepe": 0.35, "brace": Color(0.72, 0.50, 1.0), "forza": 1.2}},
	"martellatore_bronzo": {"figure": ["bronzo_2"], "arma": "martello", "lama": "arma_maglio", "materia": 1,
		"mat": {"nudo": Color(0.76, 0.52, 0.28), "patina": 0.28, "crepe": 0.6, "accese": 0.7, "forza": 1.35}},
	"guerriero_arenaria": {"figure": ["arenaria_1"], "arma": "sword", "lama": "arma_scimitarra", "materia": 2, "vesti": [Color(0.42, 0.11, 0.07), Color(0.08, 0.20, 0.21), Color(0.38, 0.22, 0.06)],
		"mat": {"nudo": Color(0.52, 0.37, 0.235), "polvere": Color(0.80, 0.65, 0.45), "brace": Color(1.0, 0.76, 0.36), "cuoio": Color(0.36, 0.25, 0.18), "piastre": Color(0.46, 0.33, 0.22)}},
	"campione_arenaria": {"figure": ["arenaria_2"], "arma": "falcione", "lama": "arma_falcione", "materia": 2, "vesti": [Color(0.07, 0.19, 0.21)],
		"mat": {"nudo": Color(0.50, 0.34, 0.205), "polvere": Color(0.80, 0.63, 0.42), "brace": Color(1.0, 0.74, 0.32), "accese": 0.75, "crepe": 0.95, "forza": 1.3, "cuoio": Color(0.32, 0.21, 0.15), "piastre": Color(0.40, 0.26, 0.17)}},
	# i soldati della fossa, a cui hanno portato via la faccia, e chi li mette in fila (note/incontri.md; tools/effetti/capo_fossa.py)
	"soldato_senza_viso": {"file": "capo_fossa", "figure": ["vuoto_1"], "arma": "sword", "lama": "arma_fossa", "materia": 0, "rompe": "coccio",
		"vesti": [Color(0.46, 0.11, 0.08), Color(0.13, 0.27, 0.24), Color(0.44, 0.28, 0.09), Color(0.14, 0.17, 0.28)], "mat": {"nudo": Color(0.50, 0.34, 0.26)}},
	"capofila": {"file": "capo_fossa", "figure": ["capofila_1"], "arma": "falcione", "lama": "arma_capofila", "materia": 0, "rompe": "coccio", "vesti": [Color(0.32, 0.06, 0.055)],
		"mat": {"nudo": Color(0.44, 0.275, 0.205), "accese": 0.75, "crepe": 0.85, "forza": 1.35, "piastre": Color(0.22, 0.18, 0.19)}},
	# gli élite delle Prove, uno solo ciascuno (tools/effetti/cavi_prove.py). `ferro`: ritocchi al materiale dell'arma; `monete`: quante ne saltano fuori
	"guardiano_cripta": {"figure": ["sigilli_1"], "arma": "martello", "lama": "arma_timbro", "materia": 1,
		"mat": {"nudo": Color(0.55, 0.46, 0.38), "patina": 0.6, "crepe": 0.35, "brace": Color(0.68, 0.46, 1.0), "forza": 1.35}},
	"avaro_cripta": {"figure": ["avaro_1"], "arma": "martello", "lama": "arma_stadera", "materia": 0, "vesti": [Color(0.36, 0.09, 0.17)], "monete": 26,
		"mat": {"nudo": Color(0.56, 0.36, 0.23), "piastre": Color(0.10, 0.36, 0.33), "cuoio": Color(0.23, 0.16, 0.14), "borchie": Color(0.96, 0.72, 0.27), "pittura": 0.93, "patina": 0.10,
			"brace": Color(1.0, 0.68, 0.22), "forza": 1.3, "crepe": 0.7, "accese": 0.3}},
	"scoria_vivente": {"figure": ["scoria_1"], "arma": "martello", "lama": "arma_incudine", "materia": 3,
		"mat": {"nudo": Color(0.24, 0.205, 0.20), "cuoio": Color(0.17, 0.15, 0.15), "borchie": Color(0.50, 0.48, 0.50), "polvere": Color(0.42, 0.39, 0.40), "patina": 0.3,
			"crepe": 1.45, "accese": 1.2, "forza": 1.5},
		"ferro": {"patina": 0.05, "cuoio": Color(0.17, 0.15, 0.15), "crepe": 1.35, "accese": 0.9}},
	# i capi, ognuno col suo modulo (tools/effetti/capo_NOME.py) e il suo file
	"custode_insonne": {"file": "capo_shen", "figure": ["shen_1"], "arma": "pastorale", "lama": "arma_pastorale", "materia": 1, "pelle": "capo_shen", "pelle_arma": "capo_shen", "rompe": "coccio",
		"mat": {"nudo": Color(0.52, 0.47, 0.40), "borchie": Color(0.78, 0.56, 0.24), "patina": 0.10, "crepe": 0.30, "brace": Color(0.60, 0.33, 1.0), "forza": 1.25, "polvere": Color(0.44, 0.41, 0.42)},
		"ferro": {"nudo": Color(0.52, 0.47, 0.40), "borchie": Color(0.78, 0.56, 0.24), "patina": 0.10}},
	"colui_che_sedeva": {"file": "capo_sedeva", "figure": ["sedeva_1"], "arma": "falcione", "lama": "arma_giuramento", "materia": 1, "pelle": "capo_sedeva", "pelle_arma": "capo_sedeva", "rompe": "arenaria",
		"schegge": {"chest": 11, "hips": 3},
		"mat": {"nudo": Color(0.46, 0.45, 0.52), "borchie": Color(0.78, 0.54, 0.22), "patina": 0.10, "crepe": 0.35, "brace": Color(0.62, 0.46, 1.0), "forza": 1.25, "polvere": Color(0.42, 0.40, 0.45)},
		"ferro": {"nudo": Color(0.46, 0.45, 0.52), "borchie": Color(0.78, 0.54, 0.22), "patina": 0.10}},
	"generale": {"file": "capo_generale", "figure": ["generale_1"], "arma": "falcione", "lama": "arma_urlo", "materia": 0, "pelle": "capo_generale", "pelle_arma": "capo_generale", "rompe": "coccio",
		"schegge": {"chest": 9, "hips": 3, "head": 4},
		"mat": {"nudo": Color(0.63, 0.45, 0.35), "borchie": Color(0.78, 0.55, 0.22), "patina": 0.05, "crepe": 0.35, "brace": Color(1.0, 0.36, 0.07), "forza": 1.25, "pittura": 0.55},
		"ferro": {"materia": 0, "nudo": Color(0.63, 0.45, 0.35), "borchie": Color(0.78, 0.55, 0.22), "patina": 0.05, "crepe": 0.25, "pittura": 0.55}},
	# -- Yan
	"yan_fornace": {"file": "capo_yan", "figure": ["yan_1"], "arma": "martello", "lama": "arma_yan", "materia": 1, "pelle": "capo_yan", "pelle_arma": "capo_yan", "rompe": "bronzo",
		"mat": {"polvere": Color(0.50, 0.46, 0.45), "brace": Color(1.0, 0.36, 0.07), "crepe": 0.4, "forza": 1.35}},
	# -- il Re del Miraggio
	"re_miraggio": {"figure": ["re_1"], "arma": "scettro", "lama": "arma_re", "file": "capo_re", "pelle": "capo_re", "pelle_arma": "capo_re", "rompe": "arenaria", "materia": 2, "grado": 4,
		"mat": {"brace": Color(1.0, 0.56, 0.20), "forza": 1.25, "polvere": Color(0.60, 0.44, 0.28), "crepe": 0.35, "accese": 0.25}},
	# -- il Custode della Serra
	"custode_serra": {"file": "capo_serra", "figure": ["serra_1"], "arma": "falcione", "lama": "arma_serra", "materia": 0, "pelle": "capo_serra", "pelle_arma": "capo_serra", "rompe": "coccio",
		"mat": {"nudo": Color(0.60, 0.585, 0.53), "stoffa": Color(0.10, 0.12, 0.28), "cuoio": Color(0.33, 0.20, 0.15), "borchie": Color(0.78, 0.55, 0.21), "polvere": Color(0.48, 0.47, 0.44),
			"brace": Color(1.0, 0.46, 0.30), "forza": 1.15, "crepe": 0.0},
		"ferro": {"materia": 0, "nudo": Color(0.60, 0.585, 0.53), "cuoio": Color(0.33, 0.20, 0.15), "borchie": Color(0.78, 0.55, 0.21)}},
	# -- il Giurato Senza Riposo
	"giurato_caduto": {"file": "capo_giurato", "figure": ["giurato_1"], "arma": "spadone", "lama": "arma_giurato", "materia": 2, "pelle": "capo_giurato", "pelle_arma": "capo_giurato", "rompe": "arenaria",
		"mat": {"nudo": Color(0.50, 0.524, 0.525), "brace": Color(0.18, 0.80, 0.66), "forza": 1.1, "crepe": 0.45, "accese": 0.25},
		"ferro": {"materia": 2, "nudo": Color(0.455, 0.478, 0.486), "crepe": 0.45}},
}
## I giganti scolpiti (Blocco 39, tools/effetti/giganti.py → `creatura_NOME.glb`). Il Colosso e il Dormiente hanno le ossa e i gesti pesanti del golem, e la pelle a gusci rigidi dei guerrieri vuoti (vanno in
## pezzi anche loro: `rompe`); la Madre delle Canne ha quelli della tigre, si piega, e quando muore cade come una bestia mentre la luce che ha dentro si spegne.
## `gesti`: di quale creatura sono le misure dei gesti e quanti metri fanno al secondo il passo e la corsa, nella taglia della scultura (se mancano valgono quelle di mostri.glb); `taglia`: quanto è ingrandita; `alta` e `cima`: fin dove arriva
## la testa, e tutta la figura, nella scultura; `dati`: la tabella che la pelle vuole (godot/dati/…json).
const GIGANTI := {
	"colosso_ardente": {"file": "creatura_colosso", "gesti": ["golem", 2.55, 8.9], "taglia": 2.214, "alta": 2.86, "cima": 3.30, "pelle": "capo_colosso", "rompe": "coccio", "schegge": {"Spine": 7, "Spine01": 2, "Hips": 3, "LeftArm": 2, "RightArm": 2, "LeftForeArm": 2, "RightForeArm": 2, "LeftUpLeg": 2, "RightUpLeg": 2, "LeftLeg": 2, "RightLeg": 2}, "dati": "gigante_colosso",
		"mat": {"materia": 0, "nudo": Color(0.60, 0.315, 0.185), "piastre": Color(0.22, 0.175, 0.17), "cuoio": Color(0.17, 0.13, 0.125), "borchie": Color(0.74, 0.50, 0.22), "laccio": Color(0.72, 0.28, 0.13), "polvere": Color(0.47, 0.38, 0.33),
			"pittura": 0.74, "patina": 0.80, "brace": Color(1.0, 0.36, 0.06), "forza": 1.3, "crepe": 0.55, "accese": 0.85}},
	"dormiente_lago": {"file": "creatura_dormiente", "gesti": ["golem", 2.55, 8.9], "taglia": 2.35, "alta": 2.95, "cima": 3.36, "pelle": "capo_dormiente", "rompe": "arenaria", "schegge": {"Spine": 6, "Spine01": 2, "Hips": 3, "Head": 2, "LeftArm": 2, "RightArm": 3, "LeftForeArm": 3, "RightForeArm": 2, "LeftUpLeg": 3, "RightUpLeg": 3, "LeftLeg": 3, "RightLeg": 3},
		"mat": {"materia": 0, "nudo": Color(0.46, 0.47, 0.41), "borchie": Color(0.66, 0.49, 0.20), "polvere": Color(0.46, 0.50, 0.48), "brace": Color(0.16, 0.56, 1.0), "forza": 1.0, "crepe": 0.30, "accese": 0.35}},
	"madre_canne": {"file": "creatura_madre", "gesti": ["tigre"], "taglia": 2.808, "alta": 1.32, "cima": 2.02, "pelle": "capo_madre", "rompe": "",
		"mat": {"materia": 0, "nudo": Color(0.38, 0.31, 0.15), "borchie": Color(0.62, 0.46, 0.22), "polvere": Color(0.38, 0.39, 0.27), "brace": Color(0.20, 1.0, 0.36), "forza": 1.0, "crepe": 0.0, "accese": 0.0}},
}
static var _gusci := {}                   # file → {nome: [mesh, pelle]}
static var _nati := 0                     # i cavi si alternano: figura, tinta, scrostature


static func cavo(ty: String, s: Dictionary, scala: float) -> Personaggio:
	var file := String(s.get("file", "terrecotte"))
	if not _gusci.has(file):
		var trovati := {}
		var sc: Node = Personaggio._scena(file).instantiate()
		for mi: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
			trovati[String(mi.name)] = [_da_ferma(mi.mesh as ArrayMesh), mi.skin]
		sc.free()
		_gusci[file] = trovati
	var gusci: Dictionary = _gusci[file]
	var arma := String(s.arma)
	var p := Personaggio.umano("base_uomo", {}, _arma_gioco(arma), int(s.get("grado", 2)))
	for n in p.scheletro.get_children():
		if n is MeshInstance3D:
			n.free()
	var k := "cavo:" + ty
	if not _mat.has(k):
		for x in ["", ":arma"]:                                  # il corpo, e l'arma: sempre di bronzo, con la stessa brace
			var m := ShaderMaterial.new()
			m.shader = load("res://shader/%s.gdshader" % String(s.get("pelle", "cotto") if x == "" else s.get("pelle_arma", "cotto")))
			m.set_shader_parameter("materia", int(s.materia) if x == "" else 1)
			for nome in s.get("mat", {}):
				if x == "" or nome in ["brace", "forza"]:
					m.set_shader_parameter(nome, s.mat[nome])
			if x != "":
				m.set_shader_parameter("nudo", Color(0.70, 0.56, 0.36))
				m.set_shader_parameter("patina", 0.55)
				m.set_shader_parameter("crepe", 0.0)
				for nome in s.get("ferro", {}):
					m.set_shader_parameter(nome, s.ferro[nome])
			_mat[k + x] = m
	_nati += 1
	var g: Array = gusci[(s.figure as Array)[_nati % (s.figure as Array).size()]]
	var mi := MeshInstance3D.new()
	mi.name = "personaggio"
	mi.mesh = g[0]
	mi.skin = g[1]
	mi.material_override = _mat[k]
	p.scheletro.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.set_instance_shader_parameter("suo", fposmod(_nati * 0.618, 1.0))
	if s.has("vesti"):
		var c: Color = (s.vesti as Array)[int(fposmod(_nati * 0.7549, 1.0) * (s.vesti as Array).size())]
		mi.set_instance_shader_parameter("veste", Color(c, 1.0))          # (un Color per istanza lo rende lineare Godot; un Vector3 no: vedi Drappo)
	for a in p.armi:
		var n := a as Node3D
		for c in n.get_children():
			c.free()
		var ferro := MeshInstance3D.new()
		ferro.mesh = (gusci[s.lama] as Array)[0]
		ferro.material_override = _mat[k + ":arma"]
		n.add_child(ferro)
		ferro.set_instance_shader_parameter("suo", fposmod(_nati * 0.37, 1.0))
	p.cavo = String(s.get("rompe", ["coccio", "bronzo", "arenaria", "arenaria"][int(s.materia)]))          # il suono di quando va in pezzi
	_lunga(p, arma)
	p.set_meta("monete", int(s.get("monete", 0)))
	Cocci.prepara(mi.mesh as ArrayMesh, mi.skin, p.scheletro, s.get("schegge", {}))
	p.scale = Vector3.ONE * scala
	return p


## Un gigante scolpito: le ossa e i gesti sono quelli di una creatura importata, il resto come i guerrieri vuoti. Le cose che nel file stanno fuori dallo scheletro (`_gusci`) le appende capi.gd.
static func gigante(ty: String, s: Dictionary) -> Personaggio:
	var file := String(s.file)
	var p := Personaggio.creatura(file) as Bestia
	if p == null:
		return null
	var pelle_di := p.scheletro.get_node("personaggio") as MeshInstance3D
	var sciolti := {}
	for n in p.get_child(0).find_children("*", "MeshInstance3D", true, false):
		if n != pelle_di:
			sciolti[String(n.name)] = [_da_ferma((n as MeshInstance3D).mesh as ArrayMesh), null]
			n.free()
	if not _gusci.has(file):
		_gusci[file] = sciolti
	var k := "cavo:" + ty
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/%s.gdshader" % String(s.pelle))
		for nome in s.get("mat", {}):
			m.set_shader_parameter(nome, s.mat[nome])
		if s.has("dati"):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/%s.json" % String(s.dati)))
			for nome in d:
				var righe: Array = d[nome]
				var v := PackedVector4Array()
				for r: Array in righe:
					v.append(Vector4(r[0], r[1], r[2], r[3] if r.size() > 3 else 1.0))
				m.set_shader_parameter(nome, v)
		_mat[k] = m
	pelle_di.mesh = _da_ferma(pelle_di.mesh as ArrayMesh)
	pelle_di.material_override = _mat[k]
	pelle_di.set_instance_shader_parameter("suo", 0.0)
	p.famiglia = String(s.gesti[0])
	if s.gesti.size() > 1:
		p._vanno = {"passo": float(s.gesti[1]) * float(s.taglia), "corsa": float(s.gesti[2]) * float(s.taglia)}
	else:
		p.ingrandita = float(s.taglia)
	p.cavo = String(s.rompe)
	p.altezza = float(s.alta) + 0.1
	p.set_meta("cima", float(s.cima))
	p.set_meta("metri", true)                                 # (gesti_bestie.json conta in centimetri: le ossa di queste creature sono scritte così, le nostre no)
	if p.cavo != "":
		Cocci.prepara(pelle_di.mesh as ArrayMesh, pelle_di.skin, p.scheletro, s.get("schegge", {}))
	else:
		p.set_meta("fuoco", "fuoco")                           # chi non va in pezzi si spegne (Bestia._vivi)
	p.scale = Vector3.ONE * float(s.taglia)
	return p


# ------------------------------------------------------------------ ingresso
## Figura di un mostro. ty = chiave di MOBS; d = la sua voce. null se il modello non è dei mostri (obelischi, fantocci).
static func crea(ty: String, d: Dictionary) -> Personaggio:
	var scala := float(d.get("scale", 1.0))
	var colore := Dati.colore(d.get("color", 0x777777))
	var modello := String(d.get("model", ""))
	var hp := float(d.get("hp", 0))
	var capo := modello in ["general", "custode"] or bool(d.get("dungeonBoss", false))
	var elite := hp >= 1000.0 and not capo
	# élite e capi un po' più grandi della taglia del server (la sagoma deve dirlo da lontano)
	var vista := scala * (1.08 if elite else (1.12 if capo else 1.0))
	var p: Personaggio = null
	if CREATURE.has(ty) and ResourceLoader.exists("res://modelli/%s.glb" % String(CREATURE[ty].file)):
		var cr: Dictionary = CREATURE[ty]
		p = Personaggio.creatura(String(cr.file), float(cr.get("alta", 0.0)), cr.get("aspetto", {}))
	if p != null:
		pass
	elif GIGANTI.has(ty):
		p = gigante(ty, GIGANTI[ty])
	elif CAVI.has(ty):
		p = cavo(ty, CAVI[ty], vista)
	elif Famiglie.ha(ty, modello):
		# le famiglie nuove delle zone alte: armi stregate, funghi, serpi (famiglie.gd)
		p = Famiglie.crea(ty, modello, vista)
	elif UMANI.has(ty):
		p = umanoide(ty, UMANI[ty], vista)          # chi ha una ricetta da umano la usa, qualunque sia il `model` dei dati
	elif BESTIE.has(ty) or SPECIE_DI.has(modello):
		var r: Dictionary = BESTIE.get(ty, {"specie": SPECIE_DI.get(modello, "lupo")})
		p = bestia(ty, r, colore, vista)
	elif LANTERNE.has(ty) or modello == "lantern":
		p = Lanterna.crea(ty, LANTERNE.get(ty, {"carta": colore, "fiamma": colore, "nastri": colore.darkened(0.5)}), vista)
	elif OMBRE.has(ty) or modello == "shade":
		p = Ombra.crea(ty, OMBRE.get(ty, {"veste": colore.darkened(0.7), "contorno": colore, "occhi": colore.lightened(0.4)}), vista)
	elif STATUE.has(ty) or modello in ["terracotta", "custode"]:
		p = statua(ty, STATUE.get(ty, {"completo": ["lama", 2], "arma": "sword", "materia": 0, "colore": colore}), vista)
	elif UMANI.has(ty) or modello.begins_with("bandit") or modello == "general":
		var u: Dictionary = UMANI.get(ty, {"completo": ["ombra", 0], "arma": "bow" if modello == "bandit_archer" else "sword", "testa": "hood", "stoffa": colore})
		p = umanoide(ty, u, vista)
	if p == null:
		return null
	if p is Bestia or p is Fluttuante:
		p.set("durata_lancio", _durata_lancio(d))
	if ty in Capi.CHI:
		Capi.vesti(p, ty)
	if capo:
		segno(p, Color(1.0, 0.35, 0.15) if modello == "general" else (Color(0.65, 0.35, 1.0) if modello == "custode" else colore), 1.5 * vista, true)
	elif elite:
		segno(p, Color(1.0, 0.78, 0.35), 1.0 * vista * (1.25 if modello in ["tiger", "bear"] else 1.0), false)
	return p


## Quanto un mostro prepara il suo lancio, in secondi (`cast`, o il primo dei `lanci` di un boss): il gesto dura altrettanto. 0 = non ne ha.
static func _durata_lancio(d: Dictionary) -> float:
	var c: Variant = d.get("cast")
	if not c is Dictionary:
		var m: Variant = d.get("mecc")
		var lanci: Array = (m as Dictionary).get("lanci", []) if m is Dictionary else []
		c = lanci[0] if not lanci.is_empty() else null
	return float((c as Dictionary).get("ms", 0.0)) / 1000.0 if c is Dictionary else 0.0


# ------------------------------------------------------------------ bestie
static func bestia(ty: String, r: Dictionary, colore: Color, scala: float) -> Personaggio:
	var k := "bestia:" + ty
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		var spettro := r.has("spettro")
		m.shader = load("res://shader/bestia_spettro.gdshader" if spettro else "res://shader/bestia.gdshader")
		m.set_shader_parameter("colore", r.get("colore", colore))
		for nome in ["ventre", "criniera", "scuro", "occhi", "zanne", "faccia", "metallo", "segni", "interno", "punte", "artigli", "cristallo"]:
			if r.has(nome):
				m.set_shader_parameter(nome, r[nome])
		for nome in ["occhi_luce", "strisce", "sella", "mezzaluna", "segni_luce", "ventre_luce", "pennello", "raso", "tigrato", "segni_pieni", "filtra", "giada", "luna", "umida", "fuoco", "ruggine", "coriacea", "tizzone"]:
			if r.has(nome):
				m.set_shader_parameter(nome, r[nome])
		if spettro:
			m.set_shader_parameter("luce", r.spettro)
		_mat[k] = m
	var p := Personaggio.quadrupede("mostri", String(r.specie), _mat[k], scala * float(r.get("taglia", 1.0)))
	if p != null:
		for n in p.scheletro.get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
				(n as MeshInstance3D).mesh = _da_ferma((n as MeshInstance3D).mesh)
	if p != null and (r.has("fuoco") or r.has("tizzone")):
		p.set_meta("fuoco", true)
	if p != null and r.has("tizzone"):
		var schiena := "spine" + Destrieri.suffisso(p.scheletro)
		var fa := Equip.particelle(_osso(p, schiena), 7, 0.022, 1.1, Color(1.0, 0.72, 0.3), Color(1.0, 0.2, 0.03), 1.0)
		fa.transform = Capi._riposo(p, schiena) * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, -0.05))
		fa.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fa.emission_box_extents = Vector3(0.13, 0.13, 0.42)
		fa.direction = Vector3.UP
		fa.spread = 30.0
		fa.initial_velocity_min = 0.15
		fa.initial_velocity_max = 0.5
		fa.gravity = Vector3(0, 0.55, 0)
	if p != null and r.has("spettro"):
		for n in p.scheletro.get_children():
			if n is GeometryInstance3D:
				(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## La stessa mesh con scritto accanto a ogni vertice dove sta, e da che parte guarda, a bestia ferma (CUSTOM0 e CUSTOM1): lì `bestia.gdshaderinc`
## calcola il disegno del mantello. Preso dalla posa del momento scorreva sul corpo: quando l'orso si alza la mezzaluna gli scendeva dal petto al fianco.
static func _da_ferma(m: ArrayMesh) -> ArrayMesh:
	if _mesh.has(m):
		return _mesh[m]
	var r := ArrayMesh.new()
	for s in range(m.get_surface_count()):
		var pezzi := m.surface_get_arrays(s)
		pezzi[Mesh.ARRAY_CUSTOM0] = (pezzi[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array().to_float32_array()
		pezzi[Mesh.ARRAY_CUSTOM1] = (pezzi[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array().to_float32_array()
		var lod := {}                      # i livelli di dettaglio fatti all'importazione restano quelli: a che distanza e con quali indici
		for l: Array in Mondo.dettagli(m, s):
			lod[l[0]] = l[1]
		var com := (m.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) \
				| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		r.add_surface_from_arrays(m.surface_get_primitive_type(s), pezzi, [], lod, com)
	r.shadow_mesh = m.shadow_mesh
	_mesh[m] = r
	return r


# ------------------------------------------------------------------ segno di élite e capi
static func segno(p: Personaggio, c: Color, raggio: float, capo: bool) -> void:
	SegnoTerra.metti(p, c, raggio, capo)


# ------------------------------------------------------------------ umanoidi
static func _tinte(u: Dictionary) -> Dictionary:
	var stoffa: Color = u.get("stoffa", Color(0.4, 0.3, 0.2))
	var t := {"stoffa": stoffa, "stoffa2": u.get("stoffa2", stoffa.darkened(0.35)), "fascia": u.get("fascia", stoffa.darkened(0.5)),
			"regno": u.get("regno", u.get("fascia", Color(0.45, 0.1, 0.08)))}
	if u.has("cuoio"):
		t["cuoio"] = u.cuoio
	return t


static func _arma_gioco(arma: String) -> String:
	return {"lancia": "staff", "falcione": "staff", "cerbottana": "staff", "martello": "staff", "scettro": "staff", "spadone": "staff", "pastorale": "staff"}.get(arma, arma)


## Le armi lunghe: di che famiglia sono i colpi (gesti.json: `asta_1`, `falce_1`, `maglio_1`…), dove comincia e dove finisce il ferro lungo l'asta, in metri dalla
## presa (la scia nasce lì; se l'arma è scolpita la cima si misura), e di quanto gira in mano per colpire. I gesti vogliono il filo a +x dell'arma (falci) o
## la faccia a ±z (magli): lo spadone ha i fili a ±x, il pastorale l'uncino a +z.
const LUNGHE := {
	"lancia": ["asta", 1.35, 1.83, 0.0], "falcione": ["falce", 1.15, 2.0, 0.0], "scettro": ["falce", 1.10, 1.80, 0.0], "pastorale": ["falce", 1.25, 2.02, PI * 0.5],
	"martello": ["maglio", 0.90, 1.42, 0.0], "spadone": ["maglio", 0.45, 1.93, PI * 0.5],
	"cerbottana": ["cerbottana", 1.30, 1.30, 0.0],          # non batte: la porta alla bocca, e il dardo esce dalla cima
}


static func _lunga(p: Personaggio, arma: String) -> void:
	var l: Array = LUNGHE.get(arma, [])
	if l.is_empty() or p.armi.is_empty():
		return
	var cima := float(l[2])
	for mi in (p.armi[0] as Node3D).get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh is ArrayMesh and p.cavo != "":
			cima = maxf(1.2, (mi as MeshInstance3D).get_aabb().end.y)
	p.arma_lunga(String(l[0]), Vector2(float(l[1]) + cima - float(l[2]), cima), float(l[3]))


static func umanoide(ty: String, u: Dictionary, scala: float) -> Personaggio:
	var cl: Array = u.completo
	var tinte := _tinte(u)
	# le armature di chi gioca, coi colori della banda: le stoffe si spengono, il ferro resta ferro se la ricetta non dice altro
	var classe := String(cl[0])
	var elmo := int(u.get("elmo", 0))
	var c := {"regno": tinte.regno, "gemma": u.get("luce", Color(1.0, 0.42, 0.14))}
	for k in ["stoffa", "stoffa2", "fascia"]:
		if u.has(k):
			c[k] = Color.from_hsv((u[k] as Color).h, (u[k] as Color).s * 0.85, (u[k] as Color).v * 0.62)
	for k in ["piastre", "lamelle", "bordo", "cuoio"]:
		if u.has(k):
			c[k] = u[k]
	var wear := Antiche.veste("base_uomo", classe, int(cl[1]), elmo, c)
	if wear.is_empty():
		wear = {"veste": tinte.stoffa, "pantaloni": tinte.stoffa2, "sandali": true}
	for capo in u.get("capi", []):
		wear[capo] = Antiche.PAGLIA if capo == "cappello_paglia" else true
	var arma := String(u.get("arma", "sword"))
	# armi speciali: forma rifatta su un bastone di grado 1 (quelli di grado più alto hanno parti animate)
	var grado := 1 if arma in ["lancia", "falcione", "cerbottana", "martello", "scettro", "spadone", "pastorale"] else clampi(int(cl[1]), 1, 4)
	var p := Personaggio.umano("base_uomo", wear, _arma_gioco(arma), grado, Color(0.62, 0.47, 0.36), tinte.fascia)
	# sotto un elmo niente capelli: ciuffi e crocchie bucavano la calotta
	var con_elmo := (u.get("capi", []) as Array).any(func(q: Variant) -> bool: return String(q).begins_with("elmo_"))
	p.metti_testa("bald" if con_elmo else Antiche.capelli(classe, elmo, String(u.get("testa", "short"))), Color(0.08, 0.07, 0.06), tinte.stoffa.darkened(0.25))
	p.coperto = 1.0 if Antiche.copre(classe, elmo) == 2 else 0.0
	_arma_speciale(p, arma, tinte)
	_lunga(p, arma)
	for a in u.get("acc", []):
		_accessorio(p, String(a), u, tinte)
	p.scale = Vector3.ONE * scala
	return p


static func statua(ty: String, s: Dictionary, scala: float) -> Personaggio:
	var u := s.duplicate()
	u["stoffa"] = s.colore
	var p := umanoide(ty, u, scala)
	var k := "statua:" + ty
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/statua.gdshader")
		m.set_shader_parameter("colore", s.colore)
		m.set_shader_parameter("materia", int(s.materia))
		if s.has("luce"):
			m.set_shader_parameter("crepe_col", s.luce)
			m.set_shader_parameter("crepe_luce", 2.2)
			m.set_shader_parameter("crepe", 1.4)
		m.set_shader_parameter("oro", float(s.get("oro", 0.0)))
		_mat[k] = m
	# tutto il corpo e le vesti di materia (i capi nascosti spariscono con sfoltisci)
	for n in p.scheletro.get_children():
		var mi := n as MeshInstance3D
		if mi != null and mi.visible:
			mi.material_override = _mat[k]
			for si in range(mi.get_surface_override_material_count()):
				mi.set_surface_override_material(si, null)
	if s.get("aureola", false):
		_aureola(p, s.get("luce", Color(0.65, 0.3, 1.0)))
	# occhi accesi nel volto della statua
	if s.has("luce"):
		_occhi(p, s.luce)
	return p


## Nodo agganciato alla testa e centro del cranio (le stesse misure di Personaggio.metti_testa).
static func _testa(p: Personaggio) -> Array:
	var ba := BoneAttachment3D.new()
	ba.bone_name = "head"
	p.scheletro.add_child(ba)
	var su := p.altezza - 0.28 - p.scheletro.get_bone_global_rest(p.scheletro.find_bone("head")).origin.y
	return [ba, Vector3(0, 0.125 + su, 0.012), 0.135]


static func _osso(p: Personaggio, osso: String) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = osso
	p.scheletro.add_child(ba)
	return ba


static func _stoffa(c: Color) -> ShaderMaterial:
	var k := "stoffa:" + c.to_html()
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/stoffa.gdshader")
		m.set_shader_parameter("colore", c)
		_mat[k] = m
	return _mat[k]


static func _nastro(c: Color, orlo: Color, ampiezza := 0.12, stemma := 0.0, luce := 0.0, frange := 0.0) -> ShaderMaterial:
	var k := "nastro:%s:%s:%s:%s:%s:%s" % [c.to_html(), orlo.to_html(), ampiezza, stemma, luce, frange]
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/nastro.gdshader")
		m.set_shader_parameter("colore", c)
		m.set_shader_parameter("orlo", orlo)
		m.set_shader_parameter("ampiezza", ampiezza)
		m.set_shader_parameter("stemma", stemma)
		m.set_shader_parameter("luce", luce)
		m.set_shader_parameter("frange", frange)
		_mat[k] = m
	return _mat[k]


## Striscia appesa per il bordo alto (UV.y = 0 in cima), suddivisa per ondeggiare (nastro.gdshader).
static func _striscia(larga: float, lunga: float) -> Mesh:
	var k := "striscia:%s:%s" % [larga, lunga]
	if not _mesh.has(k):
		var q := QuadMesh.new()
		q.size = Vector2(larga, lunga)
		q.subdivide_depth = 6
		q.center_offset = Vector3(0, -lunga * 0.5, 0)
		_mesh[k] = q
	return _mesh[k]


## Cilindro e anello come quelli di forme_armi.gd, ma con la mesh condivisa fra tutte le figure (branchi interi).
static func _cil(r_alto: float, r_basso: float, h: float, pos: Vector3, m: Material, gen: Node3D, rot := Vector3.ZERO, lati := 10) -> MeshInstance3D:
	var k := "cil:%s:%s:%s:%s" % [r_alto, r_basso, h, lati]
	if not _mesh.has(k):
		var c := CylinderMesh.new()
		c.top_radius = r_alto
		c.bottom_radius = r_basso
		c.height = h
		c.radial_segments = lati
		c.rings = 1
		_mesh[k] = c
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh[k]
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gen.add_child(mi)
	return mi


static func _anello(r: float, sp: float, m: Material, gen: Node3D, pos: Vector3, rot := Vector3.ZERO, lati := 20) -> MeshInstance3D:
	var k := "anello:%s:%s:%s" % [r, sp, lati]
	if not _mesh.has(k):
		var t := TorusMesh.new()
		t.inner_radius = r - sp
		t.outer_radius = r + sp
		t.rings = lati
		t.ring_segments = 6
		_mesh[k] = t
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh[k]
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gen.add_child(mi)
	return mi


static func _sfera(r: float, pos: Vector3, m: Material, gen: Node3D, scala := Vector3.ONE, mezza := false) -> MeshInstance3D:
	var k := "sfera:%s:%s" % [r, mezza]
	if not _mesh.has(k):
		var s := SphereMesh.new()
		s.radius = r
		s.height = r if mezza else r * 2.0
		s.is_hemisphere = mezza
		s.radial_segments = 16
		s.rings = 8
		_mesh[k] = s
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh[k]
	mi.material_override = m
	mi.position = pos
	mi.scale = scala
	gen.add_child(mi)
	return mi


static func _accessorio(p: Personaggio, a: String, u: Dictionary, tinte: Dictionary) -> void:
	var t := _testa(p)
	var ba: BoneAttachment3D = t[0]
	var centro: Vector3 = t[1]
	var r: float = t[2]
	var masc: Color = u.get("maschera", tinte.fascia)
	match a:
		"fazzoletto":
			# fazzoletto annodato sulla parte bassa del volto, con la punta che scende sul petto
			var m := _stoffa(masc)
			var c := Mostri._cil(r * 1.04, r * 0.98, 0.085, centro + Vector3(0, -0.075, 0.004), m, ba, Vector3.ZERO, 16)
			c.scale = Vector3(1.0, 1.0, 1.06)
			var punta := Mostri._cil(0.0, 0.07, 0.12, centro + Vector3(0, -0.16, r * 0.82), m, ba, Vector3(0.25, 0, 0), 4)
			punta.scale = Vector3(1.3, 1.0, 0.35)
			Mostri._cil(0.012, 0.012, 0.09, centro + Vector3(0, -0.06, -r * 1.02), m, ba, Vector3(0.9, 0, 0), 5)        # nodo dietro
		"velo":
			# velo del deserto: copre naso e bocca e ricade sulle spalle
			var m := _stoffa(masc)
			var v := Mostri._cil(r * 1.04, r * 1.1, 0.1, centro + Vector3(0, -0.085, 0.0), m, ba, Vector3.ZERO, 16)
			v.scale = Vector3(1.0, 1.0, 1.05)
			var cad := MeshInstance3D.new()
			cad.mesh = _striscia(0.26, 0.3)
			cad.material_override = _nastro(masc, masc.darkened(0.3), 0.04)
			cad.position = centro + Vector3(0, -0.02, -r * 1.05)
			ba.add_child(cad)
		"turbante":
			var m := _stoffa(tinte.stoffa.lightened(0.15))
			var giri: Array = []
			for i in range(3):
				var giro := TorusMesh.new()
				giro.inner_radius = r * (0.82 - i * 0.12)
				giro.outer_radius = r * (1.18 - i * 0.14)
				giro.rings = 16
				giro.ring_segments = 8
				var mi := MeshInstance3D.new()
				mi.mesh = giro
				mi.material_override = m
				mi.position = centro + Vector3(0, 0.065 + i * 0.04, -0.012)
				mi.rotation.x = -0.12 + i * 0.05
				ba.add_child(mi)
				giri.append(mi)
			giri.append(_sfera(r * 0.85, centro + Vector3(0, 0.07, -0.012), m, ba, Vector3(1.0, 0.95, 1.0), true))
			Forme.raduna("turbante:%s:%s:%s" % [r, centro, tinte.stoffa.to_html()], ba, giri)
			_sfera(0.022, centro + Vector3(0, 0.085, r * 1.08), Forme.luce(Color(0.9, 0.2, 0.15), 1.2), ba)    # gemma sulla fronte
		"fascia_fronte":
			var m := _stoffa(masc)
			Mostri._cil(r * 1.02, r * 1.02, 0.035, centro + Vector3(0, 0.08, -0.005), m, ba, Vector3(0.12, 0, 0), 16)
			for sx in [-1.0, 1.0]:
				var coda := MeshInstance3D.new()
				coda.mesh = _striscia(0.035, 0.28)
				coda.material_override = _nastro(masc, masc, 0.06)
				coda.position = centro + Vector3(sx * 0.03, 0.075, -r * 1.02)
				coda.rotation.z = sx * 0.2
				ba.add_child(coda)
		"pittura":
			# segni di guerra sul volto: due bande rosse sotto gli occhi
			var m := Forme.opaco(Color(0.6, 0.05, 0.04), 0.9)
			for sx in [-1.0, 1.0]:
				Forme.scatola(Vector3(0.05, 0.012, 0.01), centro + Vector3(sx * 0.045, -0.02, r * 0.93), m, ba, Vector3(0, sx * 0.4, sx * 0.3))
		"pelliccia":
			# mantello di pelliccia sulle spalle: un collare folto
			var ps := _osso(p, "chest")
			var m := _stoffa(Color(0.35, 0.28, 0.22))
			m.set_shader_parameter("cuoio", 0.0)
			var giro := TorusMesh.new()
			giro.inner_radius = 0.09
			giro.outer_radius = 0.25
			giro.rings = 18
			giro.ring_segments = 10
			var c := MeshInstance3D.new()
			c.mesh = giro
			c.material_override = m
			c.position = Vector3(0, 0.27, -0.02)
			c.scale = Vector3(1.05, 0.55, 0.85)
			ps.add_child(c)
			var ciuffi: Array = [c]
			for i in range(9):
				var ang := -PI * 0.6 + PI * 1.2 * float(i) / 8.0
				var ciuffo := _sfera(0.07, Vector3(sin(ang) * 0.2, 0.25, -cos(ang) * 0.16 - 0.03), m, ps, Vector3(1.0, 0.7, 1.6))
				ciuffo.rotation.y = ang
				ciuffi.append(ciuffo)
			Forme.raduna("pelliccia", ps, ciuffi)
		"foglie":
			# mantellina di foglie e frasche sulle spalle
			var ps := _osso(p, "chest")
			var verdi := [Color(0.2, 0.36, 0.14), Color(0.28, 0.42, 0.16), Color(0.16, 0.28, 0.12)]
			for i in range(12):
				var ang := -PI * 0.65 + PI * 1.3 * float(i) / 11.0
				var f := MeshInstance3D.new()
				f.mesh = _striscia(0.11, 0.3)
				f.material_override = _nastro(verdi[i % 3], verdi[(i + 1) % 3], 0.03)
				f.position = Vector3(sin(ang) * 0.22, 0.3, -cos(ang) * 0.15)
				f.rotation = Vector3(-0.35, ang + PI, 0)
				ps.add_child(f)
		"pennacchio":
			# pennacchio rosso in cima all'elmo
			var m := _stoffa(Color(0.7, 0.08, 0.06))
			var c := Mostri._cil(0.0, 0.07, 0.34, centro + Vector3(0, r + 0.2, -0.05), m, ba, Vector3(-0.5, 0, 0), 8)
			c.scale = Vector3(1.0, 1.0, 1.4)
		"stendardi":
			# due stendardi sulla schiena, rossi con il disco d'oro
			var ps := _osso(p, "chest")
			var legno := Forme.opaco(Color(0.2, 0.12, 0.08), 0.6)
			for sx in [-1.0, 1.0]:
				var base := Vector3(sx * 0.12, 0.05, -0.2)
				Mostri._cil(0.014, 0.016, 1.5, base + Vector3(0, 0.75, 0), legno, ps, Vector3(0, 0, -sx * 0.08), 6)
				Mostri._cil(0.0, 0.03, 0.09, base + Vector3(-sx * 0.12, 1.55, 0), Forme.acciaio(Color(0.85, 0.65, 0.3)), ps, Vector3(0, 0, -sx * 0.08), 6)
				var f := MeshInstance3D.new()
				f.mesh = _striscia(0.3, 0.75)
				f.material_override = _nastro(u.get("stendardo", Color(0.62, 0.08, 0.06)), u.get("stendardo_oro", Color(0.85, 0.65, 0.3)), 0.08, 1.0, 0.0, 1.0)
				f.position = base + Vector3(sx * 0.17, 1.48, -0.01)
				f.rotation = Vector3(0, 0, -sx * 0.08)
				ps.add_child(f)


## Armi che il gioco non ha: si tiene la presa del bastone (verticale, puntale a terra) e si cambia la forma.
static func _arma_speciale(p: Personaggio, arma: String, tinte: Dictionary) -> void:
	if not arma in ["lancia", "falcione", "cerbottana", "martello", "scettro", "spadone", "pastorale"]:
		return
	for a in p.armi:
		var n := a as Node3D
		for c in n.get_children():
			c.free()
		var legno := Forme.opaco(Color(0.28, 0.17, 0.1), 0.6)
		var ferro := Forme.acciaio(Color(0.62, 0.6, 0.58), 0.3)
		var oro := Forme.acciaio(Color(0.85, 0.62, 0.28), 0.3)
		match arma:
			"lancia":
				Mostri._cil(0.02, 0.022, 2.5, Vector3(0, 0.25, 0), legno, n, Vector3.ZERO, 8)
				var punta := Mostri._cil(0.0, 0.045, 0.34, Vector3(0, 1.66, 0), ferro, n, Vector3.ZERO, 4)
				punta.scale = Vector3(1.0, 1.0, 0.3)
				Mostri._cil(0.03, 0.026, 0.07, Vector3(0, 1.47, 0), oro, n, Vector3.ZERO, 8)
				var nappa := MeshInstance3D.new()
				nappa.mesh = _striscia(0.06, 0.18)
				nappa.material_override = _nastro(tinte.regno, tinte.regno, 0.05, 0.0, 0.0, 1.0)
				nappa.position = Vector3(0, 1.44, 0)
				n.add_child(nappa)
			"falcione":
				# lama larga e ricurva in cima a un'asta lunga, con il dorso uncinato
				Mostri._cil(0.024, 0.026, 2.4, Vector3(0, 0.2, 0), Forme.opaco(Color(0.35, 0.08, 0.06), 0.5), n, Vector3.ZERO, 8)
				var st := Forme.profilo(1.38, 0.62, 0.14, 0.09, 0.12, 0.02, 0.18)
				var lama := Forme.lama(st, ferro, n)
				lama.rotation.y = PI                       # il filo a +x, come i falcioni scolpiti: è da quella parte che i gesti tagliano
				lama.set_meta(Forme.ACCENDI, true)
				Mostri._cil(0.04, 0.034, 0.1, Vector3(0, 1.36, 0), oro, n, Vector3.ZERO, 8)
				Mostri._cil(0.0, 0.04, 0.12, Vector3(0, -0.98, 0), oro, n, Vector3.ZERO, 6)
			"martello":
				# il maglio di Yan: asta di ferro, testa squadrata con la fascia rovente, punta dietro
				var scuro := Forme.acciaio(Color(0.18, 0.17, 0.18), 0.5)
				Mostri._cil(0.028, 0.03, 2.1, Vector3(0, 0.25, 0), scuro, n, Vector3.ZERO, 8)
				var testa := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.24, 0.26, 0.42)
				testa.mesh = bm
				testa.material_override = scuro
				testa.position = Vector3(0, 1.2, 0.04)
				n.add_child(testa)
				var fascia := MeshInstance3D.new()
				var bf := BoxMesh.new()
				bf.size = Vector3(0.25, 0.08, 0.43)
				fascia.mesh = bf
				fascia.material_override = Forme.luce(Color(1.0, 0.45, 0.08), 3.0)
				fascia.position = Vector3(0, 1.2, 0.04)
				fascia.set_meta(Forme.ACCENDI, true)
				n.add_child(fascia)
				Mostri._cil(0.0, 0.07, 0.24, Vector3(0, 1.2, -0.28), scuro, n, Vector3(-PI * 0.5, 0, 0), 4)
				Mostri._cil(0.05, 0.04, 0.1, Vector3(0, 1.02, 0), oro, n, Vector3.ZERO, 8)
			"pastorale":
				# il bastone di Shen: ferro nero, un uncino a voluta e la lanterna più grande della Cripta appesa in cima
				var nero := Forme.acciaio(Color(0.15, 0.14, 0.18), 0.5)
				var br := Forme.acciaio(Color(0.52, 0.42, 0.24), 0.38)
				Mostri._cil(0.022, 0.026, 2.75, Vector3(0, 0.39, 0), nero, n, Vector3.ZERO, 8)
				var pt: Array = []
				var ra: Array = []
				for i in range(15):
					var giro := PI - 4.6 * i / 14.0
					var rr := 0.21 - 0.0075 * i
					pt.append(Vector3(0, 1.80 + sin(giro) * rr, 0.20 + cos(giro) * rr))
					ra.append(0.022 - 0.0011 * i)
				Forme.tubo(pt, ra, nero, n, 7)
				for y in [-0.9, -0.2, 0.75, 1.55]:
					Mostri._cil(0.034, 0.034, 0.045, Vector3(0, y, 0), br, n, Vector3.ZERO, 8)
				Mostri._cil(0.0, 0.035, 0.14, Vector3(0, -1.05, 0), br, n, Vector3(PI, 0, 0), 6)
				var cen := Vector3(0, 1.50, 0.375)
				Mostri._cil(0.005, 0.005, 0.12, cen + Vector3(0, 0.29, 0), nero, n, Vector3.ZERO, 4)
				Mostri._cil(0.07, 0.115, 0.035, cen + Vector3(0, 0.205, 0), br, n, Vector3.ZERO, 10)
				Mostri._cil(0.10, 0.06, 0.03, cen - Vector3(0, 0.200, 0), br, n, Vector3.ZERO, 10)
				Mostri._cil(0.006, 0.018, 0.16, cen - Vector3(0, 0.29, 0), Forme.opaco(Color(0.36, 0.12, 0.42), 0.9), n, Vector3.ZERO, 5)
				var cl := CylinderMesh.new()
				cl.top_radius = 0.5
				cl.bottom_radius = 0.5
				cl.height = 1.0
				cl.radial_segments = 14
				cl.rings = 9
				var ml := MultiMesh.new()
				ml.transform_format = MultiMesh.TRANSFORM_3D
				ml.use_colors = true
				ml.mesh = cl
				ml.instance_count = 1
				ml.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(0.33, 0.40, 0.33)), cen))
				ml.set_instance_color(0, Color(0.60, 0.26, 1.0))
				var lz := ShaderMaterial.new()
				lz.shader = load("res://shader/prova_lanterna.gdshader")
				lz.set_shader_parameter("forza", 1.8)
				var lm := MultiMeshInstance3D.new()
				lm.multimesh = ml
				lm.material_override = lz
				lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(lm)
			"spadone":
				# la spada di pietra del Giurato, quella piantata davanti alla statua: larga, sbreccata, con la scanalatura accesa
				var pietra := Forme.opaco(Color(0.36, 0.39, 0.45), 0.9)
				var scura := Forme.opaco(Color(0.17, 0.19, 0.23), 0.9)
				var runa := Forme.luce(Color(0.3, 0.98, 0.8), 2.4)
				Mostri._cil(0.026, 0.030, 1.30, Vector3(0, -0.28, 0), scura, n, Vector3.ZERO, 8)
				Mostri._cil(0.05, 0.05, 0.07, Vector3(0, -0.95, 0), pietra, n, Vector3.ZERO, 8)
				var gu := BoxMesh.new()
				gu.size = Vector3(0.62, 0.085, 0.11)
				var mg := MeshInstance3D.new()
				mg.mesh = gu
				mg.material_override = scura
				mg.position = Vector3(0, 0.38, 0)
				n.add_child(mg)
				Forme.lama(Forme.profilo(0.41, 1.52, 0.200, 0.165, 0.0, 0.036, 0.13, [[0.34, 0.06, -0.035], [0.71, 0.05, -0.028]], 0.0, 0.0, [[0.52, 0.07, -0.032]]), pietra, n)
				var sc := BoxMesh.new()
				sc.size = Vector3(0.022, 1.02, 0.078)
				var ms := MeshInstance3D.new()
				ms.mesh = sc
				ms.material_override = runa
				ms.position = Vector3(0, 0.98, 0)
				ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ms.set_meta(Forme.ACCENDI, true)
				n.add_child(ms)
			"scettro":
				# lo scettro del Re: asta d'oro, disco del sole coi raggi
				Mostri._cil(0.018, 0.022, 2.3, Vector3(0, 0.2, 0), oro, n, Vector3.ZERO, 8)
				var sole := Forme.luce(Color(1.0, 0.6, 0.2), 3.0)
				var disco := Mostri._cil(0.15, 0.15, 0.03, Vector3(0, 1.5, 0), sole, n, Vector3(PI * 0.5, 0, 0), 14)
				disco.set_meta(Forme.ACCENDI, true)
				for i in range(8):
					var ang := TAU * i / 8.0
					Mostri._cil(0.0, 0.02, 0.14, Vector3(sin(ang) * 0.23, 1.5 + cos(ang) * 0.23, 0), oro, n, Vector3(0, 0, -ang), 4)
				Mostri._cil(0.19, 0.19, 0.02, Vector3(0, 1.5, 0), oro, n, Vector3(PI * 0.5, 0, 0), 14)
			"cerbottana":
				Mostri._cil(0.016, 0.018, 1.7, Vector3(0, 0.45, 0), Forme.opaco(Color(0.55, 0.5, 0.3), 0.6), n, Vector3.ZERO, 8)
				for i in range(4):
					Mostri._cil(0.021, 0.021, 0.02, Vector3(0, -0.2 + i * 0.4, 0), legno, n, Vector3.ZERO, 8)


static func _occhi(p: Personaggio, c: Color) -> void:
	var t := _testa(p)
	var m := Forme.luce(c, 3.0)
	for sx in [-1.0, 1.0]:
		var o := _sfera(0.013, t[1] + Vector3(sx * 0.035, 0.0, float(t[2]) * 0.92), m, t[0], Vector3(1.4, 0.7, 0.6))
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _aureola(p: Personaggio, c: Color) -> void:
	var t := _testa(p)
	var anello := TorusMesh.new()
	anello.inner_radius = 0.3
	anello.outer_radius = 0.33
	anello.rings = 32
	anello.ring_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = anello
	mi.material_override = Forme.luce(c, 2.2)
	mi.position = t[1] + Vector3(0, 0.04, -0.22)
	mi.rotation.x = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t[0].add_child(mi)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		var s := Mostri._cil(0.0, 0.03, 0.09, Vector3(cos(ang) * 0.38, sin(ang) * 0.38, 0), Forme.luce(c, 2.2), mi, Vector3(0, 0, ang - PI * 0.5), 4)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ figure che fluttuano
## Base delle figure senza scheletro: si animano da codice in muovi() (fluttuare, inclinarsi, colpire, morire).
## I loro gesti hanno gli stessi tre tempi di quelli disegnati (note/gesti.md): si caricano, scattano in un decimo di secondo, si
## ricompongono. `_tempi` fa scorrere il gesto e ne riempie le misure (carica, affondo, oscilla…), `anima` ne fa la posa di ogni figura.
## I tempi si contano coi fotogrammi (dt), non con l'orologio: un fermo immagine o un filmato lento non li sfasa.
class Fluttuante:
	extends Personaggio
	const SCATTO := 0.1          # quanto dura il colpo vero e proprio
	const DOPO_LANCIO := 0.75    # … e il ricomporsi dopo un lancio
	var perno: Node3D            # parte che fluttua
	var quota := 1.5
	var t := 0.0
	var gesti := {"attacco": [1.0, 0.42], "attacco_2": [1.05, 0.44]}       # quanto dura, quando arriva a segno
	var durata_lancio := 0.0     # quanto prepara il suo lancio, in secondi (crea() lo legge nei dati); 0 = non si sa
	var gesto := ""              # l'ultimo fatto: attacco, attacco_2, lancio
	var in_gesto := false
	var g := 0.0                 # secondi dall'inizio del gesto
	var g_dura := 1.0
	var g_segno := 0.42
	var sale := 0.0              # 0 → 1 mentre si carica, poi resta 1
	var scatto := 0.0            # 0 → 1 nel colpo (accelera: arriva a segno alla massima velocità), poi resta 1
	var torna := 0.0             # 0 → 1 mentre si ricompone
	var carica := 0.0            # quanto è caricata: 1 un attimo prima dello scatto
	var affondo := 0.0           # quanto è nel colpo: 1 quando arriva a segno, poi torna piano a 0
	var segue := 0.0             # dopo il colpo il braccio non si ferma di botto: 0 → 1 in un decimo di secondo, poi torna a 0
	var oscilla := 0.0           # il contraccolpo dopo il colpo: un dondolio che si spegne
	var urto := 0.0              # colpita: una molla, va indietro e torna
	var urto_lato := 1.0
	var _urto_v := 0.0
	var _rotto := false          # lancio interrotto: si ricompone senza scattare
	var _segnato := false
	var _resto := false          # il gesto è partito mentre un altro si ricomponeva: si sfuma da com'era
	var _da := Transform3D.IDENTITY      # … com'era (vale anche per la morte: si cade da dove si è)
	var _ferma := 0.0            # secondi di sosta sul colpo dato
	var _fermata := false
	var fine := 0.0              # 0 → 1 durante la morte
	var vel := 0.0
	var scala := 1.0
	var fase := 0.0

	func _init() -> void:
		fase = randf() * TAU
		attacchi = ["attacco", "attacco_2"]
		_att_i = randi() % 2

	func muovi(v: float, dt: float) -> void:
		_da_lontano(dt)
		t += dt
		vel = lerpf(vel, v, minf(1.0, dt * 6.0))
		_tempi(dt * 0.05 if _ferma > 0.0 else dt)
		_ferma = maxf(0.0, _ferma - dt)
		var d := minf(dt, 0.05)
		_urto_v += (-urto * 300.0 - _urto_v * 19.0) * d
		urto = clampf(urto + _urto_v * d, -0.4, 1.4)
		if morto:
			fine = minf(1.0, fine + dt / 1.2)
		anima(dt)
		if _resto and not morto and perno != null:
			perno.transform = _da.interpolate_with(perno.transform, smoothstep(0.0, 0.12, g))
			_resto = in_gesto and g < 0.12

	func anima(_dt: float) -> void:
		pass

	func quieto() -> bool:
		return not in_gesto and (not morto or fine >= 1.0)

	## Chiamata una volta sola, nell'istante in cui il gesto arriva a segno (le spore, le braci).
	func a_segno() -> void:
		pass

	## Il punto che colpisce, nello spazio della figura (la striscia di bestiario.gd lo segna e lo misura).
	func punta() -> Vector3:
		return perno.position if perno != null else Vector3.ZERO

	func _tempi(dt: float) -> void:
		if not in_gesto:
			return
		g += dt
		var via := g_segno - SCATTO
		if _rotto:
			torna = minf(1.0, torna + dt / 0.35)
		else:
			sale = smoothstep(0.0, minf(via * 0.95, 0.7), g)
			scatto = pow(clampf((g - via) / SCATTO, 0.0, 1.0), 1.8)
			torna = smoothstep(g_segno + 0.05, g_dura, g)
			if g >= g_segno and not _segnato:
				_segnato = true
				a_segno()
		var dopo := g - g_segno if not _rotto else -1.0
		oscilla = exp(-5.0 * dopo) * sin(dopo * 13.0) * (1.0 - torna) if dopo > 0.0 else 0.0
		segue = smoothstep(0.0, 0.12, dopo) * (1.0 - torna)
		carica = sale * (1.0 - scatto) * (1.0 - torna)
		affondo = scatto * (1.0 - torna)
		if torna >= 1.0:
			_azzera()

	func _azzera() -> void:
		in_gesto = false
		sale = 0.0
		scatto = 0.0
		torna = 0.0
		carica = 0.0
		affondo = 0.0
		segue = 0.0
		oscilla = 0.0

	## Una misura della posa nei tre tempi: a riposo, caricata, a segno.
	func _tre(riposo: float, caricata: float, segno: float) -> float:
		return lerpf(lerpf(lerpf(riposo, caricata, sale), segno, scatto), riposo, torna)

	## A che punto è la preparazione di un lancio (0 … 1).
	func _attesa() -> float:
		return clampf(g / maxf(0.1, g_segno), 0.0, 1.0) if in_gesto else 0.0

	func _parte(n: String, dura: float, segno: float) -> float:
		_resto = in_gesto and perno != null
		if _resto:
			_da = perno.transform
		_azzera()
		gesto = n
		in_gesto = true
		g = 0.0
		g_dura = dura
		g_segno = segno
		_rotto = false
		_segnato = false
		_fermata = false
		_ferma = 0.0
		return segno

	func attacca() -> float:
		if morto:
			return 0.0
		if in_gesto and gesto == "lancio" and g < g_segno + 0.5:
			g = maxf(g, g_segno - SCATTO)                  # il server fa partire il colpo del lancio: il gesto è già questo, scatta adesso
			return manca_al_colpo()
		Bestia.non_in_coro(self)
		var n: String = attacchi[_att_i % attacchi.size()]
		_att_i += 1
		var m: Array = gesti[n]
		var fretta := clampf(float(m[0]) / (ritmo * 0.96), 1.0, Gesti.FRETTA) if ritmo > 0.0 else 1.0
		return _parte(n, float(m[0]) / fretta, float(m[1]) / fretta)

	func manca_al_colpo() -> float:
		return clampf(g_segno - g, 0.0, 0.8) if in_gesto else 0.0

	func da_vicino() -> bool:
		return true

	## Il colpo è arrivato addosso a qualcuno: il gesto resta lì un istante (vedi Personaggio.ferma_sul_colpo, Bestia).
	func ferma_sul_colpo(secondi: float) -> void:
		if in_gesto and not morto and gesto != "lancio" and not _fermata and absf(g - g_segno) < 0.12:
			_fermata = true
			_ferma = secondi

	func lancia() -> float:
		prepara_lancio(durata_lancio * 1000.0)
		return maxf(0.0, g_segno - g)

	func prepara_lancio(ms: float) -> void:
		if not morto:
			var segno := maxf(0.6, ms / 1000.0) if ms > 0.0 else 1.2
			_parte("lancio", segno + DOPO_LANCIO, segno)

	func smetti() -> void:
		if in_gesto and gesto == "lancio" and g < g_segno - SCATTO:
			_rotto = true

	func colpito() -> void:
		var peso := clampf(1.9 / maxf(1.0, altezza * scale.y), 0.45, 1.0)      # i grandi cedono poco: a 25 gradi sembravano di gomma
		_urto_v = minf(_urto_v + 33.0 * peso, 45.0 * peso)
		urto_lato = -urto_lato

	func muori() -> void:
		if perno != null:
			_da = perno.transform
		morto = true
		in_gesto = false
		fine = 0.0
		_segno_elite(false)

	func rialza() -> void:
		morto = false
		fine = 0.0
		_azzera()
		_segno_elite(true)


## Quanto è caduta una cosa che cade: accelera, tocca terra a `quando` e fa un rimbalzo alto `salto` (0 … 1 = in terra).
static func caduta(x: float, quando: float, salto := 0.1) -> float:
	if x < quando:
		return pow(x / quando, 2.0)
	var k := (x - quando) / maxf(0.01, quando * 0.7)
	return 1.0 - salto * 4.0 * k * (1.0 - k) if k < 1.0 else 1.0


class Lanterna:
	extends Fluttuante
	var fiamma: MeshInstance3D
	var mat_accesa: Material
	var mat_spenta: Material
	var carta_mi: MeshInstance3D
	var tremolio := 0.0

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Lanterna.new()
		p.scala = sc
		p.quota = 1.45 * sc
		p.altezza = 2.25 * sc
		p.tremolio = float(r.get("tremolio", 0.0))
		p.perno = Node3D.new()
		p.add_child(p.perno)
		var corpo := Node3D.new()
		corpo.scale = Vector3.ONE * sc
		p.perno.add_child(corpo)
		var k := "lanterna:" + ty
		if not Mostri._mat.has(k):
			var m := ShaderMaterial.new()
			m.shader = load("res://shader/lanterna_spirito.gdshader")
			m.set_shader_parameter("carta", r.carta)
			m.set_shader_parameter("fiamma", r.fiamma)
			m.set_shader_parameter("crepe", float(r.get("crepe", 0.0)))
			m.set_shader_parameter("canne", float(r.get("canne", 0.0)))
			m.set_shader_parameter("tremolio", p.tremolio)
			m.set_shader_parameter("accesa", 1.8 + float(r.get("luce", 0.0)))
			var spenta: ShaderMaterial = m.duplicate()
			spenta.set_shader_parameter("accesa", 0.0)
			Mostri._mat[k] = m
			Mostri._mat[k + ":spenta"] = spenta
			var f := ShaderMaterial.new()
			f.shader = load("res://shader/fiammella.gdshader")
			f.set_shader_parameter("colore", r.fiamma)
			Mostri._mat[k + ":fiamma"] = f
		p.mat_accesa = Mostri._mat[k]
		p.mat_spenta = Mostri._mat[k + ":spenta"]
		p.carta_mi = MeshInstance3D.new()
		p.carta_mi.mesh = _carta()
		p.carta_mi.material_override = p.mat_accesa
		corpo.add_child(p.carta_mi)
		# anelli di legno laccato in cima e in fondo, gancio e cordino
		var lacca := Forme.opaco(Color(0.12, 0.06, 0.05), 0.4)
		Mostri._cil(0.19, 0.2, 0.06, Vector3(0, 0.34, 0), lacca, corpo, Vector3.ZERO, 14)
		Mostri._cil(0.2, 0.19, 0.06, Vector3(0, -0.34, 0), lacca, corpo, Vector3.ZERO, 14)
		Mostri._anello(0.06, 0.012, lacca, corpo, Vector3(0, 0.43, 0), Vector3(PI * 0.5, 0, 0), 12)
		# fiammella dello spirito che arde sopra la lanterna
		p.fiamma = MeshInstance3D.new()
		if not Mostri._mesh.has("fiammella"):
			var q := QuadMesh.new()
			q.size = Vector2(0.34, 0.6)
			Mostri._mesh["fiammella"] = q
		p.fiamma.mesh = Mostri._mesh["fiammella"]
		p.fiamma.material_override = Mostri._mat[k + ":fiamma"]
		p.fiamma.position = Vector3(0, 0.66, 0)
		p.fiamma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corpo.add_child(p.fiamma)
		# nastri (o catene) appesi sotto
		var catene: bool = r.get("catene", false)
		var mn := Mostri._nastro(r.nastri, Color(0.9, 0.85, 0.75) if not catene else r.nastri, 0.1, 0.0, 0.0 if not catene else 0.3, 0.0 if catene else 1.0)
		for i in range(4):
			var ang := TAU * float(i) / 4.0 + 0.4
			var n := MeshInstance3D.new()
			n.mesh = Mostri._striscia(0.05 if not catene else 0.035, 0.55 + 0.12 * float(i % 2))
			n.material_override = mn
			n.position = Vector3(cos(ang) * 0.13, -0.36, sin(ang) * 0.13)
			n.rotation.y = -ang
			corpo.add_child(n)
		return p

	## Carta della lanterna: tornio a 16 lati, aperto in alto e in basso; UV.x = giro (0,25 davanti), UV.y = in alto.
	static func _carta() -> Mesh:
		if Mostri._mesh.has("carta"):
			return Mostri._mesh["carta"]
		var prof := [[0.17, -0.34], [0.27, -0.27], [0.33, -0.12], [0.345, 0.0], [0.33, 0.12], [0.27, 0.27], [0.17, 0.34]]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lati := 16
		for i in range(prof.size() - 1):
			for j in range(lati):
				var quad := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]
				for v in quad:
					var pr: Array = prof[v[0]]
					var a := TAU * float(v[1]) / float(lati)
					st.set_uv(Vector2(float(v[1]) / float(lati), (float(pr[1]) + 0.34) / 0.68))
					st.add_vertex(Vector3(cos(a) * float(pr[0]), float(pr[1]), sin(a) * float(pr[0])))
		st.generate_normals()
		var m := st.commit()
		Mostri._mesh["carta"] = m
		return m

	func punta() -> Vector3:
		return perno.transform * (Vector3(0, 0.66, 0) * scala)

	func anima(_dt: float) -> void:
		var su := sin(t * 1.9 + fase) * 0.12 * scala
		var corre := clampf(vel / 6.0, 0.0, 1.0)
		if morto:
			# lo spirito la lascia: la fiamma si strozza, la lanterna cade, rimbalza su un fianco e la carta si affloscia
			carta_mi.material_override = mat_spenta
			fiamma.visible = fine < 0.12
			fiamma.scale = Vector3.ONE * (1.0 - fine / 0.12)
			var giu := Mostri.caduta(fine, 0.5, 0.14)
			var piatta := smoothstep(0.45, 0.9, fine)
			var a_terra := Transform3D(Basis(Vector3.BACK, 1.35) * Basis.from_scale(Vector3(1.0 + 0.15 * piatta, 1.0 - 0.35 * piatta, 1.0 + 0.15 * piatta)), Vector3(_da.origin.x, 0.25 * scala, _da.origin.z))
			perno.transform = _da.interpolate_with(a_terra, giu)
			return
		carta_mi.material_override = mat_accesa
		fiamma.visible = true
		var alza := 0.0
		var avanza := 0.0
		var china := 0.0
		var giro := 0.0
		var stira := 1.0
		var fiato := 1.0                               # quanto arde la fiamma
		match gesto:
			"attacco":
				# la fiammata: si tira indietro e prende fiato (la fiamma si stringe), poi si butta avanti e la soffia
				alza = 0.18 * carica - 0.14 * affondo
				avanza = -0.38 * carica + 0.62 * affondo
				china = -0.6 * carica + 0.95 * affondo + 0.4 * oscilla
				stira = 1.0 + 0.12 * carica - 0.14 * affondo
				fiato = 1.0 - 0.5 * carica + 1.3 * affondo
			"attacco_2":
				# la giravolta: si torce da una parte, gira su sé stessa inclinata come una trottola e scaglia la fiamma
				var k := clampf((g - g_segno + 0.26) / 0.26, 0.0, 1.0) if in_gesto else 0.0
				giro = lerpf(-1.1 * sale, TAU, k * k) + 0.5 * oscilla
				alza = -0.12 * carica + 0.1 * affondo
				avanza = -0.2 * carica + 0.5 * affondo
				china = 0.42 * carica + 0.8 * affondo
				fiato = 1.0 - 0.35 * carica + 1.3 * affondo
			"lancio":
				# la fiamma cresce e la porta in alto, sempre più in fretta su sé stessa e tremando, finché le si rovescia davanti
				var p := _attesa()
				alza = (0.12 + 0.34 * p) * carica - 0.16 * affondo
				avanza = -0.3 * carica + 0.75 * affondo
				china = -0.4 * carica + 1.05 * affondo + 0.45 * oscilla
				giro = TAU * p * p * p * (1.0 - torna if _rotto else 1.0)
				stira = 1.0 + 0.1 * carica - 0.16 * affondo
				fiato = 1.0 + (0.2 + 1.2 * p + 0.15 * sin(t * 24.0)) * carica + 1.6 * affondo * (1.0 - segue) - 0.45 * segue
				if carica > 0.0:
					avanza += 0.035 * p * p * carica * sin(t * 52.0)
		perno.position = Vector3(0, quota + su + alza * scala, (avanza - 0.12 * urto) * scala)
		perno.rotation = Vector3(corre * 0.35 + china - urto * 0.4, giro, sin(t * 1.3 + fase) * 0.08 + urto * 0.3 * urto_lato)
		perno.scale = Vector3(1.0 / sqrt(stira), stira, 1.0 / sqrt(stira))
		if tremolio > 0.0:
			perno.position.x = (randf() - 0.5) * 0.04 * tremolio * scala
		fiamma.scale = Vector3.ONE * maxf(0.1, fiato + 0.1 * sin(t * 9.0))
		fiamma.position.y = 0.66 + 0.24 * (fiamma.scale.y - 1.0)


class Ombra:
	extends Fluttuante
	var braccia: Array = []      # perni delle maniche
	var cappuccio: Node3D

	static func crea(ty: String, r: Dictionary, sc: float) -> Personaggio:
		var p := Ombra.new()
		p.scala = sc
		p.quota = 0.15 * sc
		p.altezza = 2.05 * sc
		p.perno = Node3D.new()
		p.add_child(p.perno)
		var corpo := Node3D.new()
		corpo.scale = Vector3.ONE * sc
		p.perno.add_child(corpo)
		var k := "ombra:" + ty
		if not Mostri._mat.has(k):
			var m := ShaderMaterial.new()
			m.shader = load("res://shader/spettro.gdshader")
			m.set_shader_parameter("colore", r.veste)
			m.set_shader_parameter("contorno", r.contorno)
			m.set_shader_parameter("opacita", float(r.get("opacita", 0.85)))
			Mostri._mat[k] = m
		var mv: ShaderMaterial = Mostri._mat[k]
		var veste := MeshInstance3D.new()
		veste.mesh = _veste()
		veste.material_override = mv
		veste.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corpo.add_child(veste)
		# cappuccio a punta, buio dentro, due occhi accesi
		p.cappuccio = Node3D.new()
		p.cappuccio.position = Vector3(0, 1.66, 0.02)
		corpo.add_child(p.cappuccio)
		var cap := MeshInstance3D.new()
		cap.mesh = _cappuccio()
		cap.material_override = mv
		p.cappuccio.add_child(cap)
		Mostri._sfera(0.15, Vector3(0, -0.02, 0.07), Forme.opaco(Color(0.0, 0.0, 0.0), 1.0), p.cappuccio, Vector3(0.9, 1.0, 0.6))
		var mo := Forme.luce(r.occhi, 4.0)
		for sx in [-1.0, 1.0]:
			var o := Mostri._sfera(0.022, Vector3(sx * 0.055, 0.0, 0.17), mo, p.cappuccio, Vector3(1.5, 0.6, 0.5))
			o.rotation.z = -sx * 0.35
		# maniche lunghe con mani ad artiglio
		var artiglio := Forme.opaco(Color(0.05, 0.04, 0.06), 0.4)
		for sx in [-1.0, 1.0]:
			var spalla := Node3D.new()
			spalla.position = Vector3(sx * 0.27, 1.42, 0.0)
			corpo.add_child(spalla)
			var manica := MeshInstance3D.new()
			manica.mesh = _manica()
			manica.material_override = mv
			manica.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spalla.add_child(manica)
			# il polso sale dentro la manica (l'orlo si sfrangia e finisce un palmo prima: a braccia alzate la mano pareva staccata), poi tre
			# artigli con la punta in giù
			Mostri._cil(0.022, 0.046, 0.28, Vector3(0, -0.52, 0.035), artiglio, spalla, Vector3(-0.1, 0, 0), 6)
			for d in range(3):
				Mostri._cil(0.022, 0.0, 0.25, Vector3((d - 1) * 0.05, -0.75, 0.012), artiglio, spalla, Vector3(0.3, 0, (d - 1) * 0.18), 5)
			p.braccia.append(spalla)
		return p

	## Veste: tornio dalle spalle all'orlo, aperta in fondo. UV.y = 0 in alto, 1 all'orlo (lo shader la sfrangia).
	static func _veste() -> Mesh:
		if Mostri._mesh.has("veste_ombra"):
			return Mostri._mesh["veste_ombra"]
		var prof := [[0.08, 1.62], [0.24, 1.52], [0.3, 1.38], [0.31, 1.1], [0.36, 0.8], [0.44, 0.45], [0.52, 0.1], [0.56, -0.12]]
		var m := Ombra._tornio(prof, 18)
		Mostri._mesh["veste_ombra"] = m
		return m

	static func _cappuccio() -> Mesh:
		if Mostri._mesh.has("cappuccio_ombra"):
			return Mostri._mesh["cappuccio_ombra"]
		var st := SphereMesh.new()
		st.radius = 0.2
		st.height = 0.46
		st.radial_segments = 16
		st.rings = 10
		Mostri._mesh["cappuccio_ombra"] = st
		return st

	static func _manica() -> Mesh:
		if Mostri._mesh.has("manica_ombra"):
			return Mostri._mesh["manica_ombra"]
		var prof := [[0.07, 0.04], [0.09, -0.2], [0.12, -0.5], [0.15, -0.7]]
		var m := Ombra._tornio(prof, 10)
		Mostri._mesh["manica_ombra"] = m
		return m

	static func _tornio(prof: Array, lati: int) -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y0 := float(prof[0][1])
		var y1 := float(prof[prof.size() - 1][1])
		for i in range(prof.size() - 1):
			for j in range(lati):
				for v in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					var pr: Array = prof[v[0]]
					var a := TAU * float(v[1]) / float(lati)
					st.set_uv(Vector2(float(v[1]) / float(lati), (y0 - float(pr[1])) / (y0 - y1)))
					st.add_vertex(Vector3(cos(a) * float(pr[0]), float(pr[1]), sin(a) * float(pr[0])))
		st.generate_normals()
		return st.commit()

	func punta() -> Vector3:
		# gli artigli: quelli della destra, o in mezzo alle due mani se colpisce con entrambe
		var d: Node3D = braccia[0]
		var s: Node3D = braccia[1]
		var corpo := d.get_parent() as Node3D
		var artigli := Vector3(0, -0.8, 0.0)
		var q := d.transform * artigli
		if gesto != "attacco":
			q = (q + s.transform * artigli) * 0.5
		return perno.transform * corpo.transform * q

	func anima(_dt: float) -> void:
		var su := sin(t * 1.5 + fase) * 0.08 * scala
		var corre := clampf(vel / 6.0, 0.0, 1.0)
		if morto:
			# le braccia ricadono, la testa si china e il suolo la inghiotte
			perno.transform = _da.interpolate_with(Transform3D(Basis.from_scale(Vector3(1.2, 0.8, 1.2)), Vector3(_da.origin.x, -1.9 * scala, _da.origin.z)), fine * fine)
			cappuccio.rotation.x = lerpf(cappuccio.rotation.x, 0.7, minf(1.0, fine * 1.5))
			for i in range(braccia.size()):
				var b: Node3D = braccia[i]
				b.rotation.x = lerpf(b.rotation.x, -0.1, minf(1.0, fine * 1.5))
				b.rotation.z = lerpf(b.rotation.z, -0.12 if i == 0 else 0.12, minf(1.0, fine * 1.5))
			return
		var alza := 0.0
		var avanza := 0.0
		var china := 0.0
		var torce := 0.0
		var capo := 0.0
		# braccia: a riposo avanti, con gli artigli che si muovono piano. [destra, sinistra]: su e giù, in fuori
		var avanti := [0.0, 0.0]
		var fuori := [0.0, 0.0]
		for i in range(2):
			avanti[i] = -0.55 - corre * 0.4 + sin(t * 2.0 + fase + i) * 0.08
			fuori[i] = 0.15 + 0.1 * sin(t * 1.3 + i)
		match gesto:
			"attacco":
				# l'artigliata: la destra sale dietro la spalla torcendo il busto, poi strappa dall'alto fin oltre il fianco opposto
				alza = 0.16 * carica - 0.12 * affondo
				avanza = -0.28 * carica + 0.7 * affondo
				china = -0.2 * carica + 0.5 * affondo + 0.12 * oscilla
				torce = -0.5 * carica + 0.55 * affondo
				capo = 0.15 * carica - 0.25 * affondo
				avanti[0] = _tre(avanti[0], -3.0, -1.75) + 1.2 * segue
				fuori[0] = _tre(fuori[0], 0.4, -0.15) - 0.45 * segue
				avanti[1] = _tre(avanti[1], -1.05, 0.35)
				fuori[1] = _tre(fuori[1], 0.1, 0.5)
			"attacco_2":
				# la tenaglia: si alza spalancando le braccia, poi le richiude davanti a sé
				alza = 0.26 * carica - 0.1 * affondo
				avanza = -0.2 * carica + 0.75 * affondo
				china = -0.28 * carica + 0.42 * affondo + 0.1 * oscilla
				capo = -0.3 * carica + 0.1 * affondo
				for i in range(2):
					avanti[i] = _tre(avanti[i], -1.3, -1.45)
					fuori[i] = _tre(fuori[i], 1.55, -0.42)
			"lancio":
				# l'invocazione: le mani al cielo, il capo rovesciato, sale piano; poi abbatte le braccia
				var p := _attesa()
				alza = (0.15 + 0.35 * p) * carica - 0.16 * affondo
				avanza = 0.35 * affondo
				china = -0.16 * carica + 0.5 * affondo + 0.12 * oscilla
				capo = -0.55 * carica + 0.3 * affondo
				for i in range(2):
					avanti[i] = _tre(avanti[i], -2.75, -0.8) + 0.05 * carica * p * sin(t * 38.0 + i * 2.0)
					fuori[i] = _tre(fuori[i], 0.5 + 0.12 * sin(t * 2.2), 0.3)
		perno.scale = Vector3.ONE
		perno.position = Vector3(0, quota + su + alza * scala, (avanza - 0.12 * urto) * scala)
		perno.rotation = Vector3(corre * 0.3 + china - urto * 0.3, torce, urto * 0.2 * urto_lato)
		cappuccio.rotation.x = capo + sin(t * 0.7 + fase) * 0.05 - urto * 0.25
		for i in range(braccia.size()):
			var b: Node3D = braccia[i]
			b.rotation.x = avanti[i]
			b.rotation.z = (-1.0 if i == 0 else 1.0) * (float(fuori[i]) + 0.25 * urto)

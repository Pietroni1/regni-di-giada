extends Sale
## Le sale della Forgia del Drago Addormentato (Blocco 35): non è una galleria, è l'interno di un drago che dorme. Le forme le scolpisce tools/effetti/sale_forgia.py,
## i colori e la luce stanno in shader/forgia.gdshader (muri, ossa, ferro), forgia_pavimento.gdshader e forgia_lava.gdshader.
##
## Com'è montata una sala. La spina dorsale corre in alto lungo z (il drago è disteso dalla bocca al cuore); a ogni passo della griglia (4,7 metri circa) due costole salgono dai
## muri e la raggiungono; fra una costola e l'altra sta un modulo di muro di scaglie, stirato di poco per riempire il posto. Dove c'è una porta il modulo si taglia da sé (nello
## shader), giusto allo stipite, e sopra la porta continua: così le scaglie non hanno cuciture. Sul lato del lago le costole escono dalla lava. Nei corridoi, larghi sei metri, le due
## costole sono un arco solo e non ci sono torce: rischiara il respiro.
## I lumi non sono luci vere: `_lato` decide dove stanno, e ogni copia di un pezzo porta con sé quanto e da dove la rischiara il più vicino (`posa`, dati per copia del MultiMesh).

const FORGIA := preload("res://shader/forgia.gdshader")
const PAVIMENTO := preload("res://shader/forgia_pavimento.gdshader")
const LAVA := preload("res://shader/forgia_lava.gdshader")
const FIAMMA := preload("res://shader/forgia_fiamma.gdshader")
const ARIA := preload("res://shader/forgia_aria.gdshader")
const CAMPATA := 14.0 / 3.0           # quanto è largo un modulo di muro (come in sale_forgia.py)
const MEZZA := 12.2                   # la mezza sala per cui è fatta la costola grande
const COLMO := 10.5
const ALA_VERTEBRA := 1.25            # le costole finiscono qui, sulle ali della vertebra
const STIPITE := 1.25                 # a quanto dallo stipite sta il lume di una porta (lo sa anche lo shader)
const TRATTO_CANALE := 14.0 / 6.0
const NIENTE := Color(0, 0, 0, 0)
const OSSO := Color(0.475, 0.425, 0.335)       # avorio affumicato
const CARNE := Color(0.360, 0.190, 0.145)     # carne conciata dal fumo: più chiara era gomma rosa, più satura un secchio di vernice rossa
const GENGIVA := Color(0.385, 0.215, 0.165)
const TEPORE := Color(1.0, 0.80, 0.66)          # l'aria della bocca: il caldo che sale dalla gola
const GIORNO := Color(0.84, 0.86, 0.86)          # quello che entra dalla bocca: la neve di fuori

## I colori delle ali: la scaglia, la luce che filtra dal respiro, le torce, le colate, il chiarore che sale da sotto, il pavimento (e quale: `motivo` in forgia_pavimento).
const ALI := {
	"": {"scaglia": Color(0.245, 0.215, 0.180), "brace": Color(1.0, 0.36, 0.08), "torcia": Color(1.0, 0.60, 0.27), "colata": Color(1.0, 0.44, 0.12), "sotto": Color(1.0, 0.36, 0.08),
		"pav": Color(0.345, 0.305, 0.255), "motivo": 0, "freddo": Color(0.78, 0.70, 0.60), "fondo": 0.50},
	"ovest": {"scaglia": Color(0.250, 0.205, 0.145), "brace": Color(1.0, 0.52, 0.12), "torcia": Color(1.0, 0.68, 0.34), "colata": Color(1.0, 0.60, 0.20), "sotto": Color(1.0, 0.52, 0.16),
		"pav": Color(0.335, 0.285, 0.225), "motivo": 5, "freddo": Color(0.76, 0.68, 0.56), "fondo": 0.46},
	"est": {"scaglia": Color(0.190, 0.222, 0.205), "brace": Color(0.24, 0.62, 0.56), "torcia": Color(0.56, 0.78, 0.70), "colata": Color(0.40, 0.72, 0.64), "sotto": Color(0.28, 0.56, 0.50),
		"pav": Color(0.300, 0.290, 0.262), "motivo": 4, "freddo": Color(0.70, 0.72, 0.66), "fondo": 0.46},
	# l'altra faccia dei Mantici, quella che guarda il lago: le stesse scaglie, ma il caldo arriva dalla lava (vedi `_faccia`)
	"tiepida": {"scaglia": Color(0.228, 0.210, 0.182), "brace": Color(1.0, 0.40, 0.11), "torcia": Color(1.0, 0.62, 0.30), "colata": Color(1.0, 0.46, 0.13), "sotto": Color(1.0, 0.36, 0.08),
		"pav": Color(0.300, 0.290, 0.262), "motivo": 4, "freddo": Color(0.70, 0.72, 0.66), "fondo": 0.46},
	"ponte": {"scaglia": Color(0.200, 0.190, 0.165), "brace": Color(1.0, 0.30, 0.07), "torcia": Color(1.0, 0.52, 0.24), "colata": Color(1.0, 0.40, 0.10), "sotto": Color(1.0, 0.33, 0.07),
		"pav": Color(0.255, 0.215, 0.195), "motivo": 6, "freddo": Color(0.74, 0.62, 0.54), "fondo": 0.62},
	"tesoro": {"scaglia": Color(0.245, 0.195, 0.140), "brace": Color(1.0, 0.30, 0.07), "torcia": Color(1.0, 0.72, 0.30), "colata": Color(1.0, 0.40, 0.10), "sotto": Color(1.0, 0.33, 0.07),
		"pav": Color(0.255, 0.215, 0.195), "motivo": 6, "freddo": Color(0.74, 0.62, 0.54), "fondo": 0.62},
	"boss": {"scaglia": Color(0.185, 0.205, 0.150), "brace": Color(1.0, 0.24, 0.05), "torcia": Color(1.0, 0.66, 0.26), "colata": Color(1.0, 0.42, 0.10), "sotto": Color(1.0, 0.32, 0.06),
		"pav": Color(0.300, 0.275, 0.225), "motivo": 0, "freddo": Color(0.74, 0.70, 0.58), "fondo": 0.48},
}
const CONFINE := 30.0                            # metri della pianta: nei Mantici, a x minore si è dalla parte del lago
const LEGNO := Color(0.35, 0.225, 0.140)
const CUOIO := Color(0.325, 0.190, 0.115)
const ORO := Color(0.66, 0.47, 0.20)
const ACCESO := Color(0.45, 0.85, 1.0)          # la fiamma dei Bracieri del Ritorno
const PASSO_ORLO := 2.4                         # un modulo di parapetto (e di sponda)
## I mucchi contro i muri: per ala, fino a quale `caso` tocca a ognuno; oltre l'ultimo, niente. Quello che i fabbri usano di più in quell'ala viene più spesso.
const MUCCHI := {
	"": [[0.09, "scorie"], [0.18, "carbone"], [0.28, "rastrelliera"], [0.36, "banco"], [0.42, "lingotti"], [0.48, "carrello"], [0.54, "tempra"], [0.575, "fabbro"]],
	"ovest": [[0.20, "scorie"], [0.30, "carbone"], [0.38, "lingotti"], [0.47, "carrello"], [0.53, "tempra"], [0.565, "fabbro"]],
	"est": [[0.06, "carbone"], [0.19, "rastrelliera"], [0.33, "banco"], [0.40, "lingotti"], [0.45, "carrello"], [0.53, "tempra"], [0.57, "fabbro"]],
	"boss": [[0.26, "scorie"], [0.34, "carbone"], [0.375, "fabbro"]],
}
## Quanto sta staccato dal muro ogni mucchio (il punto che arriva è a sessanta centimetri), e se sta dritto contro il muro.
const STACCO := {"scorie": 0.22, "carbone": 0.28, "rastrelliera": -0.26, "banco": 0.12, "lingotti": 0.18, "carrello": 0.22, "tempra": 0.26, "fabbro": -0.02}
const DRITTI := ["rastrelliera", "banco", "fabbro"]
## Dove una scaglia è caduta e si vede la notte: stanza → [lato, campata]. È il punto freddo della sala (nelle Incudini e nei Mantici il freddo c'è già, è l'ala blu).
const SQUARCI := {"fonderia": [1, 1], "crogioli": [2, 2], "terrazza": [2, 1], "cuore": [1, 5]}
const LUNA := Color(0.66, 0.68, 0.66)

var _griglie: Dictionary = {}         # stanza → la griglia delle sue costole
var _lati: Dictionary = {}            # "stanza|lato" → moduli, porte e lumi (vedi _lato)
var _occupati: Array = []             # [Vector3, raggio]: dove i mucchi di arredi non ci stanno (colate, focolare)
var _raggi: Array = []                # i raggi di luna: [Transform3D, Color]
var _schizzi: Array = []              # dove il metallo cade nelle vasche: [Transform3D, Color]
var _fuochi: Array = []               # le fiamme dei lumi: [Transform3D, Color]
var _pozzo := Vector4.ZERO            # il buco sotto la grata del bivio: x, z, raggio
var _valvola := Vector4.ZERO          # quello sotto la valvola del Cuore
var _lingua := Vector4.ZERO           # la sala della bocca: centro x, da z, a z, mezza sala
var _scattano: Dictionary = {}        # trappola → quello che si muove quando il server avverte (vedi `scatta`)
var _da_illuminare: Array = []        # [materiale, ala]: le copie proprie di un pezzo, che vogliono anche loro i lumi della sala
var _altri_lumi: Array = []           # i lumi che non stanno su un muro: [ala, Vector3, forza, colore, fin dove] (pozzo, focolare, bocca, braceri del lago)


func _init() -> void:
	file = "res://modelli/sale_forgia.glb"
	materie = {
		"scaglie": {"primo": 0, "secondo": 1, "quarto": 4, "lumi": 1, "fiamma_forza": 2.8, "fondo": 1.25, "riverbero": 2.5},
		"gengive": {"primo": 9, "secondo": 5, "colore2": Color(0.60, 0.43, 0.19), "patina": 0.0, "quarto": 1, "lumi": 1, "colore": CARNE, "colore4": OSSO, "dritta": 1.0, "filtra": 0.0, "fuliggine": 0.05, "porosa": 0.2,
			"bagnato": 0.32, "chiaro": Vector4(0.0, 0.50, -0.85, 0.16), "luna": GIORNO, "sotto_forza": 0.25, "sala": 1.35, "fondo": 0.50, "freddo": TEPORE},
		"lingua": {"primo": 13, "colore": Color(0.300, 0.175, 0.130), "colore_ferro": Color(0.30, 0.28, 0.26), "bagnato": 0.12, "sala": 1.7, "fondo": 0.62, "freddo": TEPORE, "fuliggine": 0.0},
		"osso": {"primo": 1, "lumi": 2, "colore": OSSO, "cerchi": Vector4(0.62, 4.58, 8.2, -9.0), "bianca": 0.60, "sotto_forza": 1.4, "fuliggine": 0.35},
		"gabbia": {"primo": 1, "colore": OSSO, "cerchi": Vector4(0.62, 4.58, 8.2, -9.0), "bianca": 0.25, "lumi": 2, "sotto_forza": 3.4, "sotto_alto": 11.0, "fuliggine": 0.2},
		"osso_stretto": {"primo": 1, "colore": OSSO, "cerchi": Vector4(0.60, 3.42, -9.0, -9.0), "bianca": 0.60, "sotto_forza": 0.8, "fuliggine": 0.35, "grande": 5.0},
		"spina": {"primo": 1, "colore": OSSO, "porosa": 0.0, "bianca": 0.60, "sotto_forza": 1.4, "fuliggine": 0.2},
		"volta": {"primo": 8, "riverbero": 1.7, "calore": 0.5, "sotto_forza": 0.9, "fuliggine": 0.0, "filtra": 0.8, "grande": 6.0},
		"ventre": {"primo": 8, "colore": Color(0.300, 0.205, 0.165), "riverbero": 1.6, "calore": 0.5, "sotto_forza": 9.0, "sotto_alto": 18.0, "fuliggine": 0.0, "filtra": 0.9, "grande": 6.0},
		"palato": {"primo": 9, "colore": CARNE, "bagnato": 0.26, "sala": 1.15, "fondo": 0.40, "freddo": TEPORE, "sotto_forza": 0.25, "chiaro": Vector4(0.0, -0.30, -0.95, 0.12), "luna": GIORNO, "fuliggine": 0.0, "grande": 6.0},
		"porta": {"primo": 0, "secondo": 1, "fondo": 0.85, "riverbero": 1.7, "quarto": 1, "colore4": OSSO, "cerchi": Vector4(0.95, 4.05, 6.56, -9.0), "lumi": 3, "bianca": 0.50, "calore": 0.42, "fuliggine": 0.35, "grande": 5.0},
		"artiglio": {"primo": 11, "secondo": 2, "calore": 0.92, "colore": Color(0.290, 0.250, 0.205), "fiamma": Vector4(0.0, 3.05, 0.80, 2.4), "fiamma_forza": 1.1, "fondo": 0.24, "fuliggine": 0.0},
		"colata": {"primo": 9, "squame": 1.0, "colore": Color(0.340, 0.165, 0.120), "calore": 0.96, "cola": 1.7, "getto": 1.0, "fiamma": Vector4(0.0, 0.7, 0.70, 2.4), "lungo": 5.3, "fiamma_forza": 1.7, "fuliggine": 0.0},
		"canale": {"primo": 5, "sala": 1.2, "fondo": 0.55, "colore": Color(0.270, 0.235, 0.205), "calore": 0.80, "cola": 0.26, "lumi": 5, "fuliggine": 0.0},
		"canale_acqua": {"primo": 6, "secondo": 3, "sala": 1.2, "fondo": 0.55, "colore": Color(0.270, 0.290, 0.265), "calore": 0.0, "fuliggine": 0.0},
		"pozzo": {"primo": 6, "sala": 1.2, "fondo": 0.35, "colore": Color(0.215, 0.190, 0.170), "calore": 0.85, "fiamma": Vector4(0.0, -1.1, 0.0, 3.0), "fuliggine": 0.0},
		"bocca": {"primo": 9, "secondo": 5, "colore2": Color(0.60, 0.43, 0.19), "patina": 0.0, "terzo": 1, "quarto": 1, "dritta": 1.0, "colore": CARNE, "colore4": OSSO, "bagnato": 0.32, "fuliggine": 0.0, "grande": 5.0, "porosa": 0.2, "chiaro": Vector4(0.0, 0.50, -0.85, 0.34), "luna": GIORNO, "sotto_forza": 0.5, "sala": 1.25, "fondo": 0.40, "freddo": TEPORE},
		"vertebre": {"primo": 1, "colore": OSSO, "cerchi": Vector4(2.14, 4.0, 7.71, 9.57), "bianca": 0.45, "calore": 0.72, "fiamma": Vector4(0.0, 1.0, 0.0, 0.01), "sotto_forza": 0.9, "fuliggine": 0.5},
		"mattoni": {"primo": 2, "colore": Color(0.385, 0.195, 0.130), "calore": 0.74, "fiamma": Vector4(0.0, 1.6, -1.2, 9.0), "fiamma_colore": Color(1.0, 0.70, 0.40), "fiamma_forza": 3.4, "fuliggine": 0.45},
		"gola": {"primo": 9, "colore": Color(0.350, 0.130, 0.090), "calore": 0.92, "cola": 0.45, "nucleo": Vector4(0.0, 4.4, 4.6, 0.55), "fiamma": Vector4(0.0, 3.4, -5.4, 9.5), "fiamma_forza": 3.0, "fuliggine": 0.0},
		"volto": {"primo": 11, "muso": 1, "riverbero": 2.4, "bagnato": 0.10, "dietro": Vector4(0.0, 4.4, -0.6, 2.6), "filo_freddo": 0.30, "freddo": Color(0.80, 0.68, 0.54), "fondo": 0.62, "terzo": 3, "colore_ferro": GENGIVA, "quarto": 1, "porosa": 0.0, "dritta": 1.0, "colore": Color(0.335, 0.245, 0.190), "colore4": OSSO, "calore": 1.0, "fiamma": Vector4(0.0, 3.2, 5.2, 17.0), "fiamma_forza": 11.0, "sotto_forza": 2.4, "sotto_alto": 14.0, "chiaro": Vector4(-0.55, 0.75, -0.40, 0.42), "fuliggine": 0.0},
		"mascella": {"primo": 11, "muso": 2, "terzo": 3, "colore_ferro": GENGIVA, "quarto": 1, "porosa": 0.0, "dritta": 1.0, "colore": Color(0.335, 0.245, 0.190), "colore4": OSSO, "bagnato": 0.10, "dietro": Vector4(0.0, 3.0, -0.6, 2.4), "riverbero": 1.6, "calore": 0.5, "fiamma": Vector4(0.0, 1.6, 0.4, 9.5), "fiamma_forza": 2.6, "fuliggine": 0.25},
		"strappati": {"primo": 4, "quarto": 0, "colore": Color(0.34, 0.215, 0.145), "calore": 0.82, "cola": 1.1, "fiamma": Vector4(0.0, 1.6, 3.0, 8.5), "fuliggine": 0.0},
		"valvola": {"primo": 6, "quarto": 1, "colore4": OSSO, "colore_ferro": Color(0.285, 0.265, 0.240), "sala": 1.1, "fondo": 0.62, "calore": 0.98, "per_b": 1.0, "batte": 1.0, "rinviene": 1.0, "porosa": 0.15, "fiamma": Vector4(0.0, -0.45, 0.0, 3.2), "fiamma_forza": 1.4, "fuliggine": 0.0},
		# ---- da qui in giù, le cose dei fabbri: le rischiarano i lumi della sala (`lumi` 9)
		"polmone": {"primo": 0, "secondo": 1, "fondo": 1.05, "riverbero": 2.2, "terzo": 2, "colore_ferro": Color(0.42, 0.27, 0.16), "quarto": 5, "colore4": Color(0.330, 0.205, 0.160), "lumi": 1, "calore": 0.42, "gonfia": 2, "fiamma_forza": 1.5},
		"incudine": {"primo": 1, "secondo": 4, "quarto": 1, "colore": OSSO, "colore4": OSSO, "cerchi": Vector4(0.24, 0.84, -9.0, -9.0), "lumi": 9, "fondo": 0.30, "calore": 0.96, "per_b": 1.0, "fiamma": Vector4(0.10, 2.05, 0.0, 2.2), "fiamma_forza": 1.1, "fuliggine": 0.15},
		"crogiolo": {"primo": 12, "colore": Color(0.290, 0.255, 0.215), "lumi": 9, "fondo": 0.30, "calore": 1.0, "per_b": 1.0, "cola": 0.22, "fiamma": Vector4(0.0, 2.25, 0.0, 3.4), "fiamma_forza": 1.6, "fuliggine": 0.3},
		"mantice": {"primo": 4, "quarto": 2, "colore": CUOIO, "colore4": LEGNO, "lumi": 9, "fondo": 0.40, "gonfia": 1, "fuliggine": 0.1},
		"mantice_base": {"primo": 1, "quarto": 0, "colore": OSSO, "colore4": Color(0.335, 0.215, 0.120), "cerchi": Vector4(3.86, -9.0, -9.0, -9.0), "lumi": 9, "fondo": 0.40, "fuliggine": 0.1},
		"orlo": {"primo": 0, "quarto": 1, "colore4": OSSO, "cerchi": Vector4(0.93, -9.0, -9.0, -9.0), "lumi": 9, "fondo": 0.36, "filtra": 0.0, "sotto_forza": 1.6, "fuliggine": 0.1},
		"sponda": {"primo": 6, "colore": Color(0.190, 0.155, 0.140), "lumi": 9, "fondo": 0.36, "calore": 0.46, "sotto_forza": 1.4, "fuliggine": 0.0},
		"sbarra": {"primo": 0, "quarto": 1, "colore4": OSSO, "cerchi": Vector4(1.04, -9.0, -9.0, -9.0), "colore": Color(0.280, 0.235, 0.195), "lumi": 9, "fondo": 0.36, "calore": 0.62, "fuliggine": 0.0},
		"leva": {"primo": 1, "quarto": 1, "colore": OSSO, "colore4": OSSO, "colore_ferro": Color(0.320, 0.295, 0.265), "lumi": 9, "fondo": 0.60, "freddo": Color(0.78, 0.72, 0.62), "calore": 0.82, "fuliggine": 0.0, "porosa": 0.3},
		"maglio": {"primo": 6, "secondo": 4, "per_b": 1.0, "quarto": 1, "colore4": OSSO, "colore_ferro": Color(0.320, 0.295, 0.265), "lumi": 9, "fondo": 0.72, "freddo": Color(0.78, 0.72, 0.62), "calore": 0.80, "porosa": 0.0, "fuliggine": 0.0, "sotto_colore": Color(1.0, 0.56, 0.30), "sotto_forza": 0.45, "sotto_alto": 9.0, "riverbero": 1.6},
		"narice": {"primo": 0, "filtra": 0.0, "lumi": 9, "fondo": 0.40, "calore": 0.55, "fuliggine": 0.0},
		"scrigno": {"primo": 11, "quarto": 0, "colore": Color(0.300, 0.235, 0.185), "colore4": ORO, "patina": 0.0, "lumi": 9, "fondo": 0.50, "fuliggine": 0.0},
		"braciere": {"primo": 1, "secondo": 2, "quarto": 0, "colore": OSSO, "colore4": Color(0.48, 0.31, 0.16), "patina": 0.55, "lumi": 9, "fondo": 0.40, "calore": 0.10, "fuliggine": 0.0},
		"braci": {"primo": 6, "secondo": 2, "calore": 1.0, "brace": ACCESO, "fuliggine": 0.0},
		"scorie": {"primo": 5, "colore": Color(0.170, 0.150, 0.158), "lumi": 9, "fondo": 0.40, "calore": 0.80, "fuliggine": 0.0},
		"carbone": {"primo": 5, "quarto": 2, "colore": Color(0.120, 0.118, 0.135), "colore4": LEGNO, "lumi": 9, "fondo": 0.40, "calore": 0.34, "fuliggine": 0.0},
		"attrezzi": {"primo": 0, "quarto": 1, "colore4": OSSO, "lumi": 9, "fondo": 0.36, "calore": 0.80, "fuliggine": 0.0},
		"lingotti": {"primo": 1, "secondo": 4, "quarto": 1, "colore4": OSSO, "lumi": 9, "fondo": 0.36, "calore": 1.0, "per_b": 1.0, "fuliggine": 0.0},
		"banco": {"primo": 1, "quarto": 1, "colore4": OSSO, "cerchi": Vector4(0.42, -9.0, -9.0, -9.0), "lumi": 9, "fondo": 0.36, "calore": 0.88, "fiamma": Vector4(0.02, 1.15, -0.12, 1.3), "fiamma_forza": 0.8, "fuliggine": 0.0},
		"tempra": {"primo": 0, "quarto": 1, "colore4": OSSO, "lumi": 9, "fondo": 0.36, "secondo": 3, "filtra": 0.0, "fiamma": Vector4(0.0, 0.62, 0.0, 1.3), "fiamma_forza": 0.8, "fuliggine": 0.0},
		"carrello": {"primo": 5, "colore": Color(0.205, 0.170, 0.160), "lumi": 9, "fondo": 0.40, "calore": 1.0, "fuliggine": 0.0},
		"fabbro": {"primo": 5, "quarto": 6, "colore": Color(0.275, 0.245, 0.215), "colore4": Color(0.255, 0.200, 0.165), "lumi": 9, "fondo": 0.36, "calore": 0.55, "fuliggine": 0.0},
		"gabbia_braci": {"primo": 6, "secondo": 2, "lumi": 9, "fondo": 0.20, "calore": 0.92, "gonfia": 3, "fiamma": Vector4(0.0, 0.0, 0.0, 2.6), "fiamma_forza": 1.6, "fuliggine": 0.0, "grande": 1.2},
		"orma": {"primo": 6, "sala": 1.0, "fondo": 0.55, "colore": Color(0.245, 0.215, 0.185), "lumi": 4, "per_b": 1.0, "fuliggine": 0.0},
	}


## La materia di un'ala: «nome:ala», o «nome:ala:lume» quando il lume accanto è di un'altra (la porta blu in una sala arancio). I colori vengono da ALI.
func materia(nome: String) -> ShaderMaterial:
	if not _fatte.has(nome):
		var d := nome.split(":")
		var ala: Dictionary = ALI.get(d[1] if d.size() > 1 else "", ALI[""])
		var m := ShaderMaterial.new()
		m.shader = FORGIA
		m.set_shader_parameter("brace", ala.brace)
		m.set_shader_parameter("fiamma_colore", ALI[d[2]].torcia if d.size() > 2 else ala.torcia)
		m.set_shader_parameter("colata_colore", ala.colata)
		m.set_shader_parameter("sotto_colore", ala.sotto)
		if int(materie[d[0]].primo) in [0, 8]:
			m.set_shader_parameter("colore", ala.scaglia)
		if d[0] in ["scaglie", "polmone"] and d.size() > 1 and d[1] == "est":
			m.set_shader_parameter("brina", 1.0)
		if materie[d[0]].has("squame"):
			m.set_shader_parameter("colore4", ala.scaglia)
		for p in materie[d[0]]:
			m.set_shader_parameter(p, materie[d[0]][p])
		_fatte[nome] = m
	return _fatte[nome]


func _di(nome: String, ala: String, lume := "=") -> String:
	return nome + ":" + ala if lume == "=" or lume == ala else nome + ":" + ala + ":" + lume


## Un pezzo che si ripete, con i suoi quattro numeri (che cosa dicono sta scritto in forgia.gdshader).
func posa(c: Cripta, nome: String, di_che: String, dove: Transform3D, dati := NIENTE, stanza := "") -> void:
	var s := stanza if stanza != "" else c._chiave
	if not _fila.has(s):
		_fila[s] = {}
	var k := nome + "|" + di_che
	if not (_fila[s] as Dictionary).has(k):
		_fila[s][k] = []
	(_fila[s][k] as Array).append([dove, dati])


func metti(c: Cripta, nome: String, di_che: String, dove: Transform3D, stanza := "") -> void:
	posa(c, nome, di_che, dove, NIENTE, stanza)


func chiudi(c: Cripta) -> void:
	_gabbia(c)
	for s in _fila:
		for k in _fila[s]:
			var chi: PackedStringArray = String(k).split("|")
			var tutti: Array = _fila[s][k]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = forma(chi[0])
			mm.instance_count = tutti.size()
			for i in range(tutti.size()):
				mm.set_instance_transform(i, tutti[i][0])
				mm.set_instance_custom_data(i, tutti[i][1])
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%s" % [chi[0], s]
			mi.multimesh = mm
			mi.material_override = materia(chi[1])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = Cripta.VISTA
			if chi[0] == "costola_grande":
				mi.extra_cull_margin = 13.0        # lo shader la allunga fino al colmo
			c._radice(String(s)).add_child(mi, true)
	_fila.clear()
	var quadro := QuadMesh.new()
	# niente distanza massima: è un mucchio solo per tutta la Prova, e si misurerebbe dal suo mezzo (dai due capi le fiamme sparivano)
	var fuoco := ShaderMaterial.new()
	fuoco.shader = FIAMMA
	if Antico.acceso():
		# le fiamme dipinte della Cripta e dei villaggi: il punto è il loro piede, l'alfa dice quanto sono tinte (le calde sono fuoco com'è, quelle fredde prendono il loro colore). E niente aloni
		for q in _fuochi:
			var t: Transform3D = q[0]
			var alta := t.basis.y.length()
			var col: Color = q[1]
			q[0] = Transform3D(Basis.from_scale(Vector3.ONE * alta * 1.25), t.origin - Vector3(0, alta * 0.55, 0))
			q[1] = Color(0.020, 0.240, 0.120, 0.90) if col.g > col.r else Color(1, 1, 1, 0)          # il fuoco freddo brucia rame: è verde
		c._multi(quadro, Antico.fiamma(), _fuochi)
		c._aloni_su.clear()
	else:
		c._multi(quadro, fuoco, _fuochi)
	_fuochi.clear()
	# l'aria attorno ai fuochi la disegna la Forgia (quella di sempre, con la visuale contro un muro, riempiva lo schermo); a terra niente tondi di luce: li fanno i lumi della sala
	c._multi(quadro, _aria(0, 1.0), c._aloni_su)
	c._multi(quadro, _aria(1, 1.0), _raggi + c._fasci)
	c._multi(quadro, _aria(2, 1.0), _schizzi)
	c._aloni_su.clear()
	c._fasci.clear()
	c._aloni.clear()
	_raggi.clear()
	_schizzi.clear()
	_nebbia(c)
	# via le lanterne e i fili di prima: qui la luce sta nei bracieri, nelle fughe e nella lava
	c._lanterne.clear()
	c._fili.clear()
	_terra(c)
	_luci_vere(c)


func _aria(tipo: int, forza: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ARIA
	m.set_shader_parameter("tipo", tipo)
	m.set_shader_parameter("forza", forza)
	return m


## La nebbia bassa della prima sala: metà, e calda. (Fredda com'era, sulla carne diventava un velo viola.)
func _nebbia(c: Cripta) -> void:
	if _lingua.w <= 0.0:
		return
	for n in c.get_children():
		if n is FogVolume and absf((n as FogVolume).position.x - _lingua.x) < 0.5 and absf((n as FogVolume).position.z - (_lingua.y + _lingua.z) * 0.5) < 0.5:
			var m := (n as FogVolume).material as ShaderMaterial
			m.set_shader_parameter("densita", float(m.get_shader_parameter("densita")) * 0.42)
			m.set_shader_parameter("colore", Color(0.62, 0.40, 0.32))
			m.set_shader_parameter("luce", Color(0.030, 0.010, 0.005))


## Il pavimento, il lago e le sue rive: le forme sono quelle di sempre, cambia di che cosa sono fatte.
func _terra(c: Cripta) -> void:
	var o3 := Vector3(c.origine.x, 0, c.origine.y)
	for k in c._mat_ala:
		var ala: Dictionary = ALI.get(k, ALI[""])
		var pav: ShaderMaterial = c._mat_ala[k].pav
		pav.shader = PAVIMENTO
		_porta_lumi(c, pav, String(k))
		var fuoco := Vector4.ZERO
		if String(k) == "":
			fuoco = Vector4(_pozzo.x, _pozzo.y, 6.0, 0.9)
		elif String(k) == "boss":
			fuoco = Vector4(0.0, 173.0, 12.0, 1.1)
		pav.set_shader_parameter("gelo", 1.0 if String(k) == "est" else 0.0)
		var tiepida: Color = (ALI.tiepida.brace as Color).srgb_to_linear()
		pav.set_shader_parameter("altra_brace", Vector4(tiepida.r, tiepida.g, tiepida.b, CONFINE) if String(k) == "est" else Vector4.ZERO)
		var come := {"colore": ala.pav, "brace": ala.brace, "motivo": ala.motivo, "canali": 1.0, "origine": o3, "buco": _pozzo if String(k) == "" else (_valvola if String(k) == "boss" else Vector4.ZERO),
			"lingua": _lingua if String(k) == "" else Vector4.ZERO, "fuoco": fuoco, "carne": CARNE, "freddo": ala.freddo, "fondo": ala.fondo}
		for p in come:
			pav.set_shader_parameter(p, come[p])
	for nome in _fatte:
		var d := String(nome).split(":")
		var ricetta: Dictionary = materie[d[0]]
		var m: ShaderMaterial = _fatte[nome]
		m.set_shader_parameter("origine", o3)                 # le macchie di respiro sono quelle della pianta, dovunque stia la Prova nel mondo
		if not ricetta.has("freddo") and (ricetta.has("fondo") or ricetta.has("sala") or int(ricetta.get("lumi", 0)) == 9):
			m.set_shader_parameter("freddo", ALI.get(d[1] if d.size() > 1 else "", ALI[""]).freddo)
		if ricetta.has("sala") or ricetta.has("riverbero") or int(ricetta.get("lumi", 0)) == 9:
			_porta_lumi(c, m, _tema_di(d[1] if d.size() > 1 else ""))
	for q in _da_illuminare:
		_porta_lumi(c, q[0], String(q[1]))
		(q[0] as ShaderMaterial).set_shader_parameter("origine", o3)
	var lava: ShaderMaterial = c._mat.fluido
	lava.shader = LAVA
	lava.set_shader_parameter("origine", o3)
	lava.set_shader_parameter("forza", 1.0)
	var riva: ShaderMaterial = c._mat.roccia
	riva.shader = FORGIA
	riva.set_shader_parameter("origine", o3)
	for p in {"primo": 10, "colore": Color(0.190, 0.155, 0.140), "brace": Color(1.0, 0.36, 0.08), "sotto_forza": 1.5, "sotto_colore": Color(1.0, 0.36, 0.08), "fuliggine": 0.0, "filtra": 0.9}:
		riva.set_shader_parameter(p, {"primo": 10, "colore": Color(0.190, 0.155, 0.140), "brace": Color(1.0, 0.36, 0.08), "sotto_forza": 1.5, "sotto_colore": Color(1.0, 0.36, 0.08), "fuliggine": 0.0, "filtra": 0.9}[p])


## Dà a un materiale tutti i lumi della sua ala (`lumi_sala`, in forgia.gdshaderinc): torce, colate, la luna degli squarci, e quelli che non stanno su un muro.
func _porta_lumi(c: Cripta, m: ShaderMaterial, k: String) -> void:
	var dove := PackedVector4Array()
	var come := PackedVector4Array()
	var tutti: Array = []
	for s in c._stanze:
		if _tema(c, s) != k:
			continue
		for lato in [0, 1, 2, -1]:
			var L: Dictionary = _lati.get("%s|%d" % [s.id, lato], {})
			for q in L.get("lumi", []):
				match int(q.che):
					1:
						tutti.append([k, _sul_lato(L, q.u, 0.95) + Vector3(0, 2.9, 0), 2.4, ALI[q.ala].torcia, 9.0])
					2:
						tutti.append([k, _sul_lato(L, q.u, 1.05) + Vector3(0, 1.3, 0), 3.2, ALI[q.ala].colata, 10.0])
					-1:
						tutti.append([k, _sul_lato(L, q.u, 4.6) + Vector3(0, 2.4, 0), 3.0, LUNA, 7.5])
	var di_qui := (tutti + _altri_lumi).filter(func(q): return String(q[0]) == k)
	if di_qui.size() > 64:
		push_warning("Forgia: nell'ala «%s» ci sono %d lumi, lo shader ne tiene 64" % [k, di_qui.size()])
	for q in di_qui.slice(0, 64):
		var col: Color = (q[3] as Color).srgb_to_linear()
		dove.append(Vector4(q[1].x, q[1].y, q[1].z, q[2]))
		come.append(Vector4(col.r, col.g, col.b, q[4]))
	m.set_shader_parameter("quanti_lumi", dove.size())
	dove.resize(64)
	come.resize(64)
	m.set_shader_parameter("lumi_dove", dove)
	m.set_shader_parameter("lumi_come", come)


## Le luci vere restano quante erano, ma quasi bianche: il colore lo mettono i lumi dipinti e la passata finale (l'arancio su arancio diventava rosso piatto).
## Una per sala va a stare dove batte la luna, fredda; quella della prima sala sta davanti alla bocca, da cui entra il giorno.
func _luci_vere(c: Cripta) -> void:
	var fredde := {}                                                 # stanza → dove batte la luna
	for id in SQUARCI:
		for s in c._stanze:
			if String(s.id) == id:
				var L := _lato(c, s, int(SQUARCI[id][0]))
				var u: float = L.r0 + L.passo * (int(SQUARCI[id][1]) + 0.5)
				fredde[id] = _sul_lato(L, u, 5.0) + Vector3(0, 2.7, 0)
	var scelte := {}                                                 # stanza → [luce, distanza]
	for l in c._luci:
		var o := l as OmniLight3D
		var st := c._stanza_a(Vector2(o.position.x, o.position.z))
		var id := String(st.get("id", ""))
		var blu := _faccia(st, _tema(c, st), o.position.x) == "est" if not st.is_empty() else false
		o.light_color = o.light_color.lerp(Color(0.84, 0.94, 0.88) if blu else Color(1.0, 0.86, 0.70), 0.78)
		o.light_specular = 0.12                    # il loro riflesso era un tondo chiaro sul pavimento, senza niente sopra
		if String(st.get("tipo", "")) == "ingresso":
			o.position = Vector3(float(st.r[0] + st.r[2]) * 0.5, 4.0, float(st.r[1]) + 2.6)
			o.light_color = Color(1.0, 0.95, 0.88)            # il giorno, sporco
			o.light_energy *= 0.80
			o.omni_range = minf(o.omni_range, 10.5)
			o.light_volumetric_fog_energy = 0.25
		if fredde.has(id):
			var d := o.position.distance_to(fredde[id])
			if not scelte.has(id) or d < float(scelte[id][1]):
				scelte[id] = [o, d]
	for id in scelte:
		var o2: OmniLight3D = scelte[id][0]
		o2.position = fredde[id]
		o2.light_color = Color(0.76, 0.78, 0.76)
		o2.omni_range = 11.0


# ------------------------------------------------------------------ la griglia delle costole
## Dove stanno le costole di una stanza. `z`: si va lungo z (la spina corre così); `da`, `quante`, `passo`: le campate lungo quel verso; `mezza`: mezza larghezza;
## `mezzo`: il centro di traverso; `stretta`: un corridoio, con l'arco intero; `colmo`: quanto è alta la spina.
func _griglia(c: Cripta, s: Dictionary) -> Dictionary:
	var id := String(s.get("id", ""))
	if _griglie.has(id):
		return _griglie[id]
	var r: Array = s.r
	var lx := float(r[2]) - float(r[0])
	var lz := float(r[3]) - float(r[1])
	var lungo_z := true
	if String(s.tipo) in ["corridoio", "cancello"]:
		# si va dove ci sono le porte
		var apre_x := 0
		for q in c._stanze:
			if q == s:
				continue
			var ov := c._sovrapposizione(s.r, q.r)
			if not ov.is_empty() and (float(ov[2]) - float(ov[0])) < (float(ov[3]) - float(ov[1])):
				apre_x += 1
			elif not ov.is_empty():
				apre_x -= 1
		lungo_z = apre_x <= 0
	var lungo := lz if lungo_z else lx
	var largo := lx if lungo_z else lz
	var n := maxi(1, int(round(lungo / CAMPATA)))
	var g := {"z": lungo_z, "da": float(r[1]) if lungo_z else float(r[0]), "quante": n, "passo": lungo / n, "mezza": largo * 0.5, "mezzo": (float(r[0]) + float(r[2])) * 0.5 if lungo_z else (float(r[1]) + float(r[3])) * 0.5,
		"stretta": largo < 9.0, "colmo": COLMO + (3.6 if String(s.tipo) == "boss" else (1.0 if largo > 30.0 else 0.0)) - (1.6 if largo < 15.0 else 0.0)}
	_griglie[id] = g
	return g


## Di quale ala è la fila di lumi: «tiepida» è una faccia dell'ala est.
func _tema_di(ala: String) -> String:
	return "est" if ala == "tiepida" else ala


func _tema(c: Cripta, s: Dictionary) -> String:
	return c._chiave_tema(s)


func _e_boss(c: Cripta, s: Dictionary) -> bool:
	return String(s.tipo) == "boss" or c._verso_boss.has(String(s.id))


## La Galleria dei Mantici ha due facce: dalla parte dei polmoni (a est) il fiato è freddo, i lumi azzurri, c'è la brina; dalla parte del lago arriva il caldo della lava.
## Dà l'ala da cui prendere i colori nel punto `x` di una stanza. (Il pavimento, che è uno per ala, divide a `CONFINE`.)
func _faccia(st: Dictionary, ala: String, x: float) -> String:
	if ala != "est" or String(st.get("ala", "")) != "est":
		return ala
	return "est" if x > (float(st.r[0]) + float(st.r[2])) * 0.5 + 0.1 else "tiepida"


## Di chi è il colore di una porta: l'ala in cui si entra (o il boss), se la sala è una di quelle comuni; sennò quello della sala.
func _ala_porta(c: Cripta, sala: Dictionary, altra: Dictionary) -> String:
	if altra.is_empty():
		return _tema(c, sala)
	if _e_boss(c, sala) or _e_boss(c, altra):
		return "boss"
	if String(sala.tipo) in ["bivio", "sala", "ingresso"] and String(sala.get("ala", "")) == "" and ALI.has(String(altra.get("ala", ""))):
		return String(altra.get("ala", ""))
	return _tema(c, sala)


## Un punto a ridosso di un lato: `u` metri lungo il lato (coordinate della pianta), `dentro` metri verso la sala.
func _sul_lato(L: Dictionary, u: float, dentro := 0.0) -> Vector3:
	var n: Vector2 = L.n2
	return Vector3((u if L.oriz else float(L.riga)) + n.x * dentro, 0.0, (float(L.riga) if L.oriz else u) + n.y * dentro)


## Un lato di una stanza, contato in quarti di giro da che parte guarda (0 verso +z, 1 verso +x, 2 verso -z, -1 verso -x). Dice com'è diviso in moduli, dove c'è muro e di che
## tipo, dove sono le porte, e dove stanno i lumi: è qui che si decide chi porta che cosa. La prima volta mette anche torce, colate e squarci.
func _lato(c: Cripta, st: Dictionary, lato: int) -> Dictionary:
	var chiave := "%s|%d" % [st.id, lato]
	if _lati.has(chiave):
		return _lati[chiave]
	var r: Array = st.r
	var oriz := lato == 0 or lato == 2
	var n2: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][posmod(lato, 4)]
	var riga := float(r[[1, 0, 3, 2][posmod(lato, 4)]])
	var r0 := float(r[0 if oriz else 1])
	var r1 := float(r[2 if oriz else 3])
	var n := maxi(1, int(round((r1 - r0) / CAMPATA)))
	var tratti: Array = []
	for w in c.composta.walls:
		if (absf(float(w[1]) - float(w[3])) < 0.01) != oriz or absf((float(w[1]) if oriz else float(w[0])) - riga) > 0.05:
			continue
		var p := float(w[0]) if oriz else float(w[1])
		var q := float(w[2]) if oriz else float(w[3])
		var da := maxf(minf(p, q), r0)
		var fino := minf(maxf(p, q), r1)
		if fino - da > 0.05:
			tratti.append([da, fino, int(w[4]) if w.size() > 4 else 0])
	tratti.sort_custom(func(x, y): return x[0] < y[0])
	var L := {"lato": lato, "oriz": oriz, "n2": n2, "riga": riga, "r0": r0, "r1": r1, "n": n, "passo": (r1 - r0) / n, "giro": lato * PI * 0.5, "verso": 1.0 if lato in [0, -1] else -1.0,
		"tratti": tratti, "porte": [], "lumi": []}
	_lati[chiave] = L
	# le porte: i vuoti fra un tratto e l'altro
	var da_qui := r0
	for q in tratti + [[r1, r1, 0]]:
		if float(q[0]) - da_qui > 2.5:
			var mezzo := (da_qui + float(q[0])) * 0.5
			var di_la := _sul_lato(L, mezzo, -1.6)
			var altra := c._stanza_a(Vector2(di_la.x, di_la.z))
			(L.porte as Array).append({"da": da_qui, "a": float(q[0]), "larga": float(q[0]) - da_qui, "ala": _ala_porta(c, st, altra), "lumi": 0, "vera": not altra.is_empty()})
		da_qui = maxf(da_qui, float(q[1]))
	if _griglia(c, st).stretta or String(st.tipo) in ["ingresso", "ponte", "tesoro"]:
		return L
	# i due lumi di ogni porta, a un passo dagli stipiti, se lì c'è muro
	for p in L.porte:
		if float(p.larga) > 9.0 or not p.vera:
			continue
		for v in [-1.0, 1.0]:
			var stipite: float = p.da if v < 0.0 else p.a
			if _tratto(L, stipite + v * 0.1, stipite + v * 2.6) == 0:
				(L.lumi as Array).append({"u": stipite + v * STIPITE, "che": 1, "ala": _faccia(st, p.ala, _sul_lato(L, stipite).x), "porta": true})
				p.lumi = int(p.lumi) + 1
	# quelli delle campate intere, cominciando dai due capi: così il lato resta simmetrico
	var ala := _tema(c, st)
	for i in range(n):
		var k := i / 2 if i % 2 == 0 else n - 1 - i / 2
		var u: float = r0 + float(L.passo) * (k + 0.5)
		if _tratto(L, u - float(L.passo) * 0.5 + 0.06, u + float(L.passo) * 0.5 - 0.06) != 0:
			continue
		var che := _che_porta(st, ala, lato, k, n)
		var vicino := 99.0
		for q in L.lumi:
			vicino = minf(vicino, absf(float(q.u) - u) * (0.80 if q.porta else 1.0))
		if che == 3:                                                 # una torcia dove c'è posto
			che = 1 if vicino > float(L.passo) * 1.7 or (vicino > 3.1 and vicino < 6.9 and _solo_porte(L, u)) else 0
		elif che > 0 and vicino < 3.0 and String(st.tipo) != "passerella":
			che = 0
		if che != 0:
			(L.lumi as Array).append({"u": u, "che": che, "ala": _faccia(st, ala, _sul_lato(L, u).x), "porta": false})
	for q in L.lumi:
		_accendi(c, String(st.id), L, q)
	return L


## Vero se attorno a `u` gli unici lumi vicini sono quelli delle porte.
func _solo_porte(L: Dictionary, u: float) -> bool:
	for q in L.lumi:
		if not q.porta and absf(float(q.u) - u) < float(L.passo) * 1.7:
			return false
	return true


## Che muro c'è fra `a_` e `b_`: 0 pieno, 1 parapetto, -1 niente o un po' e un po'.
func _tratto(L: Dictionary, a_: float, b_: float) -> int:
	var x := minf(a_, b_)
	var y := maxf(a_, b_)
	for q in L.tratti:
		if x >= float(q[0]) - 0.01 and y <= float(q[1]) + 0.01:
			return int(q[2])
	return -1


## Che cosa porta una campata: 0 niente, 1 una torcia, 2 una colata, 3 una torcia se c'è posto, -1 lo squarcio.
func _che_porta(st: Dictionary, ala: String, lato: int, k: int, n: int) -> int:
	if SQUARCI.has(String(st.id)) and int(SQUARCI[String(st.id)][0]) == lato and int(SQUARCI[String(st.id)][1]) == k:
		return -1
	if String(st.tipo) == "passerella":          # un muro solo, di qua dal lago: un lume per campata, sennò si cammina al buio
		return [1, 1, 2, 1][k % 4] if ala == "ovest" else 1
	match ala:
		"ovest":
			return [2, 0, 1, 0][(k + (0 if lato == 0 else 2)) % 4]
		"boss":
			var j := mini(k, n - 1 - k)
			return (1 if j == 0 else 0) if lato == 2 else [1, 0, 2, 0][j % 4]
	return 3


## Mette il lume: la torcia ad artiglio con la sua fiamma, la colata con la vasca, o il raggio di luna che entra dallo squarcio.
func _accendi(c: Cripta, id: String, L: Dictionary, q: Dictionary) -> void:
	var u: float = q.u
	var ala: Dictionary = ALI[q.ala]
	match int(q.che):
		1:
			posa(c, "torcia", _di("artiglio", q.ala), a(_sul_lato(L, u, 0.10), L.giro), NIENTE, id)
			_fuoco(c, _sul_lato(L, u, 0.90) + Vector3(0, 2.66, 0), ala.torcia, 1.15, 0.46)
		2:
			posa(c, "colata", _di("colata", q.ala), a(_sul_lato(L, u, 0.12), L.giro), NIENTE, id)
			c._aloni_su.append([Transform3D(Basis().scaled(Vector3(3.4, 5.4, 3.4)), _sul_lato(L, u, 0.85) + Vector3(0, 2.3, 0)), Color(ala.colata.r, ala.colata.g, ala.colata.b, 0.16)])
			_schizzi.append([Transform3D(Basis.from_scale(Vector3(2.0, 1.5, 1.0)), _sul_lato(L, u, 0.72) + Vector3(0, 1.22, 0)), ala.colata])
			_occupati.append([_sul_lato(L, u, 0.6), 2.0])
		-1:
			# il raggio: dal buco fino a terra, cinque metri dentro la sala; un quadro solo, che gira attorno al suo asse (due incrociati facevano un filo chiaro in mezzo)
			var su := _sul_lato(L, u, 0.2) + Vector3(0, 6.3, 0)
			var giu := _sul_lato(L, u, 5.6) + Vector3(0, 0.0, 0)
			var asse := (su - giu).normalized()
			var fianco := Vector3(1, 0, 0) if L.oriz else Vector3(0, 0, 1)
			_raggi.append([Transform3D(Basis(fianco * 2.7, asse * su.distance_to(giu), fianco.cross(asse)), (su + giu) * 0.5), Color(0.50, 0.46, 0.38, 0.13)])


## Una fiamma (shader/forgia_fiamma): `p` sta in mezzo ai carboni, `alta` e `larga` in metri. Attorno, un alone nell'aria.
func _fuoco(c: Cripta, p: Vector3, col: Color, alta: float, larga: float) -> void:
	_fuochi.append([Transform3D(Basis.from_scale(Vector3(larga * 1.5, alta, larga * 1.5)), p + Vector3(0, alta * 0.5, 0)), col])
	c._aloni_su.append([Transform3D(Basis.from_scale(Vector3.ONE * alta * 2.6), p + Vector3(0, alta * 0.45, 0)), Color(col.r, col.g, col.b, 0.26)])


func _lume_vicino(L: Dictionary, u: float, entro: float) -> Dictionary:
	var m := {}
	var d := entro
	for q in L.lumi:
		if absf(float(q.u) - u) < d:
			d = absf(float(q.u) - u)
			m = q
	return m


# ------------------------------------------------------------------ i muri
## Quale forma sta in un modulo: a una porta e a un lume tocca quella semplice; ogni tanto, altrove, quella rattoppata con la lamiera.
func _quale(st: Dictionary, L: Dictionary, k: int) -> String:
	if String(st.tipo) == "ingresso":
		return ["denti", "denti_b", "denti_c"][posmod(k * (1 if int(L.lato) >= 1 else 2) + int(L.lato), 3)]
	var u: float = L.r0 + float(L.passo) * k
	for p in L.porte:
		if minf(p.a, u + float(L.passo)) - maxf(p.da, u) > 0.02:
			return "muro_a"
	var m: float = u + float(L.passo) * 0.5
	for q in L.lumi:
		if int(q.che) != 1 and absf(float(q.u) - m) < 0.5:
			return "muro_c" if int(q.che) == -1 else "muro_a"
	if _polmone_qui(st, L, k):
		return "polmone"
	return ["muro_b", "muro_a", "muro_d", "muro_a", "muro_a"][posmod(hash(String(st.id)) + k * 7 + int(L.lato) * 3, 5)]


## Nella Galleria dei Mantici, dove non c'è un lume, ogni due campate si vede un polmone.
func _polmone_qui(st: Dictionary, L: Dictionary, k: int) -> bool:
	if String(st.get("ala", "")) != "est" or String(st.tipo) != "sala":
		return false
	var u: float = L.r0 + float(L.passo) * k
	if _tratto(L, u + 0.06, u + float(L.passo) - 0.06) != 0:
		return false
	for q in L.lumi:
		if float(q.u) > u - 0.1 and float(q.u) < u + float(L.passo) + 0.1:
			return false
	return posmod(k + int(L.lato), 2) == 0 and _faccia(st, "est", _sul_lato(L, u + float(L.passo) * 0.5).x) == "est"


## I moduli di un tratto di muro stanno nella griglia della stanza, non in quella del tratto: così le costole di fronte si guardano, e una porta taglia il modulo che le sta sotto.
func muro(c: Cripta, t: Dictionary) -> bool:
	var st: Dictionary = t.stanza
	if st.is_empty():
		return false
	var L := _lato(c, st, _quarto(t.n))
	var ala := _tema(c, st)
	var mat := "gengive" if String(st.tipo) == "ingresso" else "scaglie"
	var centro: float = t.c.x if t.oriz else t.c.y
	var sala_ala := ala
	# nei corridoi corti le zanne delle due porte coprono quasi tutto il muro: le scaglie si tirano indietro di un palmo, sennò bucano l'osso
	var dentro := -0.15 if _griglia(c, st).stretta and float(L.r1) - float(L.r0) < 7.5 else 0.0
	var u0 := centro - float(t.lung) * 0.5
	var u1 := centro + float(t.lung) * 0.5
	# dove il muro non c'è: la bocca da cui si entra, e quella del drago in fondo al Cuore
	var buco := Vector2.ZERO
	var mezzo: float = (float(L.r0) + float(L.r1)) * 0.5
	if int(L.lato) == 0 and String(st.tipo) == "ingresso":
		buco = Vector2(mezzo - 3.7, mezzo + 3.7)
	elif int(L.lato) == 2 and String(st.tipo) == "boss":
		buco = Vector2(mezzo - 5.9, mezzo + 5.9)
	for k in range(int(L.n)):
		var a_: float = L.r0 + float(L.passo) * k
		var b_: float = a_ + float(L.passo)
		var pezzi := [[maxf(a_, u0), minf(b_, u1)]]
		if buco.y > buco.x and float(pezzi[0][1]) > buco.x and float(pezzi[0][0]) < buco.y:
			pezzi = [[pezzi[0][0], buco.x], [buco.y, pezzi[0][1]]]
		for q in pezzi:
			if float(q[1]) - float(q[0]) < 0.05:
				continue
			var m := (a_ + b_) * 0.5
			ala = _faccia(st, sala_ala, _sul_lato(L, m).x)
			var dati := NIENTE
			var lume := ala
			if float(q[0]) <= a_ + 0.05 and float(q[1]) >= b_ - 0.05:
				var v := _lume_vicino(L, m, 5.6)
				if not v.is_empty():
					var off: float = (float(v.u) - m) * float(L.verso)
					if int(v.che) == -1:
						dati = Color(-1.0, 0, 0, 0) if absf(off) < 0.5 else NIENTE
					else:
						dati = Color((0.70 if String(v.ala) == "est" else 1.0) if int(v.che) == 1 else 0.0, 1.0 if int(v.che) == 2 else 0.0, off, off)          # la fiamma fredda è già chiara
						lume = v.ala
			else:
				# tagliato: giusto allo stipite; il lume, se c'è, è quello della porta
				var s0 := -9.0 if float(q[0]) <= a_ + 0.05 else float(q[0]) - m
				var s1 := 9.0 if float(q[1]) >= b_ - 0.05 else float(q[1]) - m
				var acceso := 0.0
				for v in L.lumi:
					if v.porta and (absf(float(v.u) - (float(q[1]) - STIPITE)) < 0.1 and s1 < 8.0 or absf(float(v.u) - (float(q[0]) + STIPITE)) < 0.1 and s0 > -8.0):
						acceso = 1.0
						lume = v.ala
				var fuoco := 1.0 if buco.y > buco.x and String(st.tipo) == "boss" else 0.0
				dati = Color(acceso, fuoco, minf(s0 * float(L.verso), s1 * float(L.verso)), maxf(s0 * float(L.verso), s1 * float(L.verso)))
			var che_forma := _quale(st, L, k)
			posa(c, che_forma, _di("polmone" if che_forma == "polmone" else mat, ala, lume), a(_sul_lato(L, m, dentro), L.giro, Vector3(float(L.passo) / CAMPATA, 1, 1)), dati, String(st.id))
	return true


func _quarto(n: Vector2) -> int:
	return -1 if n.x < -0.5 else (1 if n.x > 0.5 else (0 if n.y > 0.0 else 2))


func pilastrino(_c: Cripta, _t: Dictionary, _al: float) -> bool:
	return true


# ------------------------------------------------------------------ le porte
## Due zanne che si incrociano; il muro della sala continua sopra. Dove non c'è muro (si esce sul lago) due costole in piedi, una per parte, ognuna col suo braciere.
func varco(c: Cripta, t: Dictionary, che: Dictionary) -> bool:
	var sala: Dictionary = che.sala
	var id := String(sala.id)
	var ala := _tema(c, sala)
	var L := _lato(c, sala, _quarto(t.n))
	var lume := _faccia(sala, _ala_porta(c, sala, che.entra), _sul_lato(L, t.c.x if t.oriz else t.c.y).x)
	var larg: float = che.larg
	var centro: float = t.c.x if t.oriz else t.c.y
	if che.su_parapetto or (che.sul_vuoto and larg > 7.0):
		for v in [-1.0, 1.0]:
			var q := _sul_lato(L, centro + v * (larg * 0.5 + 0.75), 0.25)
			var dentro := Vector2(-v, 0) if L.oriz else Vector2(0, -v)          # verso il passaggio
			var g := atan2(dentro.x, dentro.y)
			var fianco := signf(Vector2(cos(g), -sin(g)).dot(L.n2)) * 1.0
			posa(c, "costola_corta", _di("osso", ala, lume), a(q, g), Color(fianco, 1.0, 0, 0), id)
			posa(c, "torcia", _di("artiglio", lume), a(q + Vector3(L.n2.x, 0, L.n2.y) * 0.34, L.giro), NIENTE, id)
			_fuoco(c, q + Vector3(L.n2.x, 0, L.n2.y) * 1.14 + Vector3(0, 2.66, 0), ALI[lume].torcia, 1.20, 0.48)
			for k in ([ala] if _tema_di(ala) == _tema_di(lume) else [ala, lume]):
				_altri_lumi.append([_tema_di(k), q + Vector3(L.n2.x, 0, L.n2.y) * 1.14 + Vector3(0, 2.9, 0), 2.4, ALI[lume].torcia, 9.0])
		return true
	var accesi := 0
	for p in L.porte:
		if absf((float(p.da) + float(p.a)) * 0.5 - centro) < 0.5:
			accesi = int(p.lumi)
	var segno: Color = che.colore if (che.colore as Color).a > 0.0 else ALI[lume].torcia
	segno = segno.srgb_to_linear()
	var grande := larg > 7.0
	posa(c, "varco_boss" if grande else "varco", _di("porta", _tema(c, che.entra)), a(_sul_lato(L, centro), L.giro, Vector3(larg / (8.0 if grande else 6.0), 1, 1)),
		Color(segno.r, segno.g, segno.b, 1.0 if accesi > 0 or grande else 0.45), id)
	# il muro della sala sopra la porta: gli stessi moduli, che si vedono solo oltre l'arco delle zanne
	var mat := "gengive" if String(sala.tipo) == "ingresso" else "scaglie"
	for k in range(int(L.n)):
		var a_: float = L.r0 + float(L.passo) * k
		var b_: float = a_ + float(L.passo)
		var v0 := maxf(a_, centro - larg * 0.5)
		var v1 := minf(b_, centro + larg * 0.5)
		if v1 - v0 < 0.02:
			continue
		var m := (a_ + b_) * 0.5
		var s0 := (-9.0 if v0 <= a_ + 0.01 else v0 - m) * float(L.verso)
		var s1 := (9.0 if v1 >= b_ - 0.01 else v1 - m) * float(L.verso)
		posa(c, _quale(sala, L, k), _di(mat, _faccia(sala, ala, _sul_lato(L, m).x), lume), a(_sul_lato(L, m), L.giro, Vector3(float(L.passo) / CAMPATA, 1, 1)),
			Color((centro - m) * float(L.verso), -1.0 - larg * 0.5, minf(s0, s1), maxf(s0, s1)), id)
	if grande:
		# dalla parte del corridoio nessuna torcia rischiara la porta più grande di tutte: due lumi, ai lati
		for v in [-1.0, 1.0]:
			_altri_lumi.append([_tema_di(_tema(c, che.entra)), _sul_lato(L, centro + v * (larg * 0.5 - 0.6), -2.6) + Vector3(0, 2.6, 0), 2.8, ALI.boss.torcia, 9.0])
	if che.boss:
		c._luce(c._pm(t, 0, 2.5, 3.6), che.colore, 3.0, 13.0)
	return true


# ------------------------------------------------------------------ le costole, la spina, la pelle della volta
func volta(c: Cripta, s: Dictionary, _rng: RandomNumberGenerator) -> bool:
	if String(s.tipo) in ["ponte", "tesoro"]:
		return true
	var id := String(s.id)
	var ala := _tema(c, s)
	var g := _griglia(c, s)
	if String(s.tipo) == "ingresso":
		_pelle(c, s, g, ala, true)
		return true
	if g.stretta:
		# corridoi: archi interi, uno ogni tre metri
		var q := maxi(1, int(round(float(g.passo) * g.quante / 3.1)))
		var pp: float = float(g.passo) * g.quante / q
		for k in range(q):
			var u: float = g.da + pp * (k + 0.5)
			var dove := Vector3(g.mezzo, 0, u) if g.z else Vector3(u, 0, g.mezzo)
			posa(c, "costola_stretta", "osso_stretto:" + ala, a(dove, 0.0 if g.z else PI * 0.5, Vector3(float(g.mezza) / 3.0, 1, 1)), NIENTE, id)
		for k in range(maxi(1, q / 2)):
			var u: float = g.da + float(g.passo) * g.quante * (k + 0.5) / maxi(1, q / 2)
			_altri_lumi.append([ala, Vector3(g.mezzo, 2.7, u) if g.z else Vector3(u, 2.7, g.mezzo), 2.4, (ALI[ala].brace as Color).lerp(Color(1.0, 0.86, 0.72), 0.45), 8.0])
		if String(s.tipo) == "corridoio" and ala == "" and float(g.passo) * g.quante > 9.0:
			# di qui passavano i carrelli del minerale: il binario c'è ancora
			var lung: float = float(g.passo) * g.quante
			var n := int(lung / 2.4)
			for k in range(n):
				var u: float = g.da + lung * 0.5 + (k - (n - 1) * 0.5) * 2.4
				posa(c, "binario", "attrezzi:" + ala, a(Vector3(g.mezzo + 1.25, 0.004, u) if g.z else Vector3(u, 0.004, g.mezzo + 1.25), 0.0 if g.z else PI * 0.5), NIENTE, id)
		return true
	var colmo: float = g.colmo
	for lato in [1, -1]:
		var L := _lato(c, s, lato)
		for k in range(1, int(L.n)):
			var u: float = L.r0 + float(L.passo) * k
			var che := _tratto(L, u - 0.05, u + 0.05)
			var sopra := 1.0
			if che < 0:
				# sopra una porta la costola comincia dalle zanne; sopra i passaggi larghi, sul vuoto, non c'è
				var porta := {}
				for p in L.porte:
					if u > float(p.da) and u < float(p.a):
						porta = p
				if porta.is_empty() or float(porta.larga) > 9.0:
					continue
				sopra = -1.0
			var fuori := 0.35 if che == 1 else 0.0
			var v := _lume_vicino(L, u, 4.2)
			var dati := Color(0, 0, float(g.mezza) + fuori - ALA_VERTEBRA, colmo * sopra)
			var lume := ala
			if not v.is_empty():
				dati.r = (float(v.u) - u) * float(L.verso)
				dati.g = [-1.0, 0.0, 1.0, 2.0][int(v.che) + 1]
				lume = v.ala
			posa(c, "costola_grande", _di("osso", ala, lume), a(_sul_lato(L, u, -fuori), L.giro), dati, id)
	# la spina: due vertebre per campata, una dove arrivano le costole
	for k in range(int(g.quante) * 2 + 1):
		var u2: float = g.da + g.passo * 0.5 * k
		posa(c, "vertebra", "spina:" + ala, a(Vector3(g.mezzo, colmo + 0.52, u2), 0.0, Vector3(1, 1, float(g.passo) * 0.5 / 2.10)), NIENTE, id)
	# le pareti di testa: costole fluttuanti, e agli angoli (dove c'è il muso del drago, niente)
	for lato in [0, 2]:
		var L := _lato(c, s, lato)
		for k in range(1, int(L.n)):
			var x2: float = L.r0 + float(L.passo) * k
			if _tratto(L, x2 - 0.05, x2 + 0.05) != 0 or (lato == 2 and String(s.tipo) == "boss" and absf(x2 - float(g.mezzo)) < 12.5):
				continue
			var v := _lume_vicino(L, x2, 4.2)
			var dati := NIENTE
			if not v.is_empty():
				dati = Color((float(v.u) - x2) * float(L.verso), [-1.0, 0.0, 1.0, 2.0][int(v.che) + 1], 0, 0)
			posa(c, "costola_corta", _di("osso", ala, v.get("ala", ala)), a(_sul_lato(L, x2), L.giro), dati, id)
	var r: Array = s.r
	for ang in [[0, 1, 1, 1], [2, 1, -1, 1], [0, 3, 1, -1], [2, 3, -1, -1]]:
		var px := float(r[ang[0]])
		var pz := float(r[ang[1]])
		var di_testa := _tratto(_lato(c, s, 0 if ang[3] > 0 else 2), px + ang[2] * 0.3, px + ang[2] * 0.9)
		var di_lato := _tratto(_lato(c, s, 1 if ang[2] > 0 else -1), pz + ang[3] * 0.3, pz + ang[3] * 0.9)
		if di_testa >= 0 and di_lato >= 0 and di_testa + di_lato < 2:          # almeno uno è muro pieno; l'altro può essere il parapetto: lì il muro finiva tagliato
			var dove := a(Vector3(px + ang[2] * 0.12, 0, pz + ang[3] * 0.12), atan2(float(ang[2]), float(ang[3])))
			if di_testa == 1:          # il muro corre lungo z e finisce qui: la costola gli fa da stipite
				dove = a(Vector3(px + ang[2] * 0.20, 0, pz + ang[3] * 0.10), atan2(float(ang[2]), 0.0))
			elif di_lato == 1:
				dove = a(Vector3(px + ang[2] * 0.10, 0, pz + ang[3] * 0.20), atan2(0.0, float(ang[3])))
			posa(c, "costola_corta", "osso:" + ala, dove, NIENTE, id)
	_pelle(c, s, g, ala)
	_gabbie(c, s, g, ala)
	return true


## Due file di gabbie di braci, appese alle costole a un terzo della sala: rischiarano il pavimento dove non arrivano le torce. Il fondo sta a cinque metri e mezzo.
func _gabbie(c: Cripta, s: Dictionary, g: Dictionary, ala: String) -> void:
	if float(g.mezza) < 7.0:
		return
	var id := String(s.id)
	for k in range(1, int(g.quante)):
		if k % 2 == 0:
			continue
		for lato in ([-1.0, 1.0] if float(g.mezza) > 9.5 else [1.0 if k % 4 == 1 else -1.0]):
			var p := Vector3(g.mezzo + lato * float(g.mezza) * 0.42, 6.3, float(g.da) + float(g.passo) * k)
			if c._in_vuoto(Vector2(p.x, p.z)):
				continue
			var faccia := _faccia(s, ala, p.x)
			posa(c, "gabbia", _di("gabbia_braci", faccia), a(p, p.x + p.z), NIENTE, id)
			var col: Color = ALI[faccia].torcia
			_fuoco(c, p + Vector3(0, 0.02, 0), col, 0.80, 0.62)
			_altri_lumi.append([ala, p, 3.4, col, 11.0])


## Lo stomaco del drago: sopra il lago le costole più grandi di tutte, che escono dalla lava e si chiudono a quindici metri.
func _gabbia(c: Cripta) -> void:
	if (c.composta.vuoti as Array).is_empty():
		return
	var r: Array = c.composta.vuoti[0]
	var lungo := float(r[3]) - float(r[1])
	var mezza := (float(r[2]) - float(r[0])) * 0.5 - 0.9
	var mezzo := (float(r[0]) + float(r[2])) * 0.5
	var n := int(round(lungo / 6.0))
	var passo := lungo / n
	for k in range(n):
		var z := float(r[1]) + passo * (k + 0.5)
		for lato in [1.0, -1.0]:
			posa(c, "costola_grande", "gabbia:ponte", a(Vector3(mezzo - lato * mezza, 0, z), lato * PI * 0.5), Color(0, 0, mezza - ALA_VERTEBRA, 15.4), "vuoti")
	for k in range(n * 2 + 1):
		posa(c, "vertebra", "gabbia:ponte", a(Vector3(mezzo, 15.9, float(r[1]) + passo * 0.5 * k), 0.0, Vector3(1.15, 1.15, passo * 0.5 / 2.10)), NIENTE, "vuoti")
	# e fra l'una e l'altra la pelle del ventre, rossa di quello che ha sotto: senza, sopra il lago c'era il vuoto
	_pelle(c, {"id": "lago"}, {"z": true, "da": float(r[1]), "quante": n, "passo": passo, "mezza": mezza, "mezzo": mezzo, "colmo": 15.4, "ventre": true}, "ponte")


## La pelle fra le costole: una volta che si gonfia da una campata all'altra, disegnata a scaglie dal materiale. Dal muro (a nove metri) fino sopra la spina.
## `palato`: il cielo della bocca, a creste di traverso con la cucitura in mezzo. `g.ventre`: sopra il lago, dove le costole sono a mezza campata e i due capi vanno chiusi.
func _pelle(c: Cripta, s: Dictionary, g: Dictionary, ala: String, palato := false) -> void:
	var ventre: bool = g.get("ventre", false)
	var profilo: Array[Vector2] = [Vector2(8.7, 0.95), Vector2(9.7, 1.95), Vector2(10.6, 3.6), Vector2(11.3, 6.0), Vector2(11.75, 9.0), Vector2(11.9, MEZZA)]
	if palato:
		profilo = [Vector2(5.9, 0.55), Vector2(7.1, 1.5), Vector2(8.0, 3.4), Vector2(8.6, 6.0), Vector2(8.85, 9.0), Vector2(8.75, MEZZA)]
	elif ventre:
		profilo.push_front(Vector2(7.55, 0.42))
		profilo.push_front(Vector2(6.55, 0.02))          # comincia sotto la volta delle sale accanto: di sotto non si vede il vuoto
	var colmo: float = g.colmo
	var ky := (colmo - 5.0) / (COLMO - 5.0)
	var mezza: float = g.mezza
	var capi: Array[Vector2] = []
	var np := profilo.size()
	for i in range(np * 2 - 1):
		# da sinistra a destra: la prima metà dal muro al colmo, la seconda dal colmo al muro
		var p: Vector2 = profilo[mini(i, np * 2 - 2 - i)]
		var z := p.y if p.y < 1.0 else 1.0 + (p.y - 1.0) * (mezza - 1.0) / (MEZZA - 1.0)
		capi.append(Vector2(-mezza + z if i < np - 1 else mezza - z, 5.0 + (p.x - 5.0) * ky))
	var giro_: Array[Vector2] = capi
	if palato:
		# più fitta: tre punti dove ce n'era uno, su una curva dolce
		giro_ = []
		for i in range(capi.size() - 1):
			for j in range(3):
				giro_.append(capi[i].cubic_interpolate(capi[i + 1], capi[maxi(i - 1, 0)], capi[mini(i + 2, capi.size() - 1)], j / 3.0))
		giro_.append(capi[-1])
	var lungo: float = float(g.passo) * int(g.quante)
	var per := 3
	var nz := int(g.quante) * per
	if palato:
		nz = int(round(lungo / 0.112))
	var na := giro_.size()
	var vv := PackedVector3Array()
	var uu := PackedVector2Array()
	var cc := PackedColorArray()
	var ii := PackedInt32Array()
	for k in range(nz + 1):
		var f := float(k) / nz * int(g.quante)
		var u: float = g.da + g.passo * f
		var lung := 0.0
		for i in range(na):
			var p: Vector2 = giro_[i]
			if i > 0:
				lung += p.distance_to(giro_[i - 1])
			var su: float
			var luce: float
			var spinta := Vector2.ZERO
			if palato:
				# creste di traverso, a mezzaluna: in mezzo stanno più avanti che ai lati; nessuna è uguale a un'altra, e la cucitura le divide
				var fuori := absf(p.x) / mezza
				var metri := (u - float(g.da)) / 0.92 + 0.75 * fuori * fuori + 0.16 * sin(p.x * 1.3 + float(k) * 0.05) + (0.18 if p.x > 0.0 else -0.12) * smoothstep(0.0, 0.10, fuori)
				var quale := floorf(metri)
				var onda := pow(absf(sin(PI * metri)), 0.62)
				var alta := (0.24 + 0.10 * sin(quale * 2.4)) * lerpf(0.55, 1.0, smoothstep(0.02, 0.16, fuori))
				var lungo_giro := (giro_[mini(i + 1, na - 1)] - giro_[maxi(i - 1, 0)]).normalized()
				su = 0.0
				spinta = Vector2(lungo_giro.y, -lungo_giro.x) * (alta * onda - 0.17 * exp(-pow(p.x / 0.13, 2.0)))          # verso chi sta sotto: sono in rilievo
				luce = clampf(0.10 + 0.95 * onda, 0, 1) * lerpf(0.55, 1.0, smoothstep(0.0, 0.05, fuori))
			else:
				var a_ := f + (0.5 if ventre else 0.0)
				su = 0.55 * sin(PI * (a_ - floorf(a_))) * (0.4 if i == 0 or i == na - 1 else 1.0)
				luce = clampf(0.55 + su * 0.8, 0, 1)
			p += spinta + Vector2(0, su)
			vv.append(Vector3(g.mezzo + p.x, p.y, u) if g.z else Vector3(u, p.y, g.mezzo + p.x))
			uu.append(Vector2(u - g.da, lung))
			cc.append(Color(luce, 1, clampf(luce - 0.35, 0, 1) if palato else 0.0, 1))
	for k in range(nz):
		for i in range(na - 1):
			var q := k * na + i
			if g.z:
				ii.append_array([q, q + na, q + 1, q + 1, q + na, q + na + 1])
			else:
				ii.append_array([q, q + 1, q + na, q + 1, q + na + 1, q + na])
	if ventre:
		# i due capi: dal bordo di sotto fino alla volta, a file (la luce si conta per vertice)
		var basso: float = giro_[0].y
		for capo in [0, 1]:
			var da_v := vv.size()
			var u: float = float(g.da) + lungo * capo
			for j in range(6):
				for i in range(na):
					var p: Vector2 = giro_[i]
					var y := lerpf(basso, p.y + 0.55, j / 5.0)
					vv.append(Vector3(g.mezzo + p.x, y, u))
					uu.append(Vector2(p.x + 60.0, y))
					cc.append(Color(0.75, 1, 0, 1))
			for j in range(5):
				for i in range(na - 1):
					var q := da_v + j * na + i
					ii.append_array([q, q + 1, q + na, q + 1, q + na + 1, q + na] if capo == 1 else [q, q + na, q + 1, q + 1, q + na, q + na + 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(vv.size()):
		st.set_uv(uu[i])
		st.set_color(cc[i])
		st.add_vertex(vv[i])
	for i in ii:
		st.add_index(i)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "pelle_" + String(s.id)
	mi.mesh = st.commit()
	mi.material_override = materia(("palato:" if palato else ("ventre:" if ventre else "volta:")) + ala)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = Cripta.VISTA
	c.add_child(mi)


# ------------------------------------------------------------------ a terra
## La canaletta del metallo, sotto la sua griglia di ferro: il pavimento lì ha il buco (forgia_pavimento, `canali`).
func canale(c: Cripta, s: Dictionary, _root: Node3D) -> bool:
	var r: Array = s.r
	var lx := float(r[2]) - float(r[0])
	var lz := float(r[3]) - float(r[1])
	var lungo_z := lz >= lx
	var centro := Vector3((float(r[0]) + float(r[2])) * 0.5, 0, (float(r[1]) + float(r[3])) * 0.5)
	var asse := Vector3(0, 0, 1) if lungo_z else Vector3(1, 0, 0)
	var fianco := Vector3(1, 0, 0) if lungo_z else Vector3(0, 0, 1)
	var lung := (lz if lungo_z else lx) - 7.0
	var n := maxi(1, int(round(lung / TRATTO_CANALE)))
	var passo := lung / n
	var ala := _tema(c, s)
	var giro := 0.0 if lungo_z else PI * 0.5
	for lato in [-1.0, 1.0]:
		var p: Vector3 = centro + fianco * lato * ((lx if lungo_z else lz) * 0.5 - 2.6)
		# nei Mantici, dalla parte fredda, corre l'acqua di tempra
		var faccia := _faccia(s, ala, p.x)
		var di := ("canale_acqua:" if faccia == "est" else "canale:") + faccia
		for k in range(n):
			posa(c, String(["canale", "canale_c", "canale", "canale_b", "canale", "canale", "canale_c"][posmod(k * 3 + int(lato) * 2 + hash(String(s.id)), 7)]), di, a(p + asse * (-lung * 0.5 + (k + 0.5) * passo), giro, Vector3(1, 1, passo / TRATTO_CANALE)), Color(k * passo + (0.0 if lato < 0.0 else 40.0), 0, 0, 0), String(s.id))
		posa(c, "canale_capo", di, a(p + asse * lung * 0.5, giro), NIENTE, String(s.id))
		posa(c, "canale_capo", di, a(p - asse * lung * 0.5, giro + PI), NIENTE, String(s.id))
	return true


## Il bivio: al centro il pozzo dello sfiato, sotto una grata fatta a scaglie. È di lì che il drago respira.
func bivio(c: Cripta, s: Dictionary, root: Node3D) -> bool:
	var r: Array = s.r
	var p := Vector3((float(r[0]) + float(r[2])) * 0.5, 0, (float(r[1]) + float(r[3])) * 0.5)
	nodo("grata", "pozzo:", root, a(p))
	_pozzo = Vector4(p.x, p.z, 2.10, 0.0)
	_altri_lumi.append([_tema(c, s), p + Vector3(0, 0.75, 0), 2.6, ALI[""].colata, 8.5])
	var col: Color = ALI[""].colata
	c._aloni_su.append([Transform3D(Basis().scaled(Vector3(5.6, 4.4, 5.6)), p + Vector3(0, 0.7, 0)), Color(col.r, col.g, col.b, 0.22)])
	return true


## Si entra dalla bocca: fuori la montagna innevata, il giorno che entra freddo fra i denti.
func ingresso(c: Cripta, s: Dictionary, root: Node3D) -> bool:
	var r: Array = s.r
	var cx := (float(r[0]) + float(r[2])) * 0.5
	var z1 := float(r[1])
	_lingua = Vector4(cx, z1, float(r[3]), (float(r[2]) - float(r[0])) * 0.5)
	var id := String(s.id)
	var k := _tema(c, s)
	nodo("bocca", "bocca:", root, a(Vector3(cx, 0, z1)))
	nodo("lingua", "lingua:", root, a(Vector3(cx, 0, z1)))
	# negli angoli la mascella si chiude: un muscolo, dal pavimento al palato
	for q in [[r[0], r[1], 1, 1], [r[2], r[1], -1, 1], [r[0], r[3], 1, -1], [r[2], r[3], -1, -1]]:
		posa(c, "angolo_bocca", "gengive:", a(Vector3(float(q[0]) + q[2] * 0.10, 0, float(q[1]) + q[3] * 0.10), atan2(float(q[2]), float(q[3]))), NIENTE, id)
	# il giorno arriva solo fin dove arriva la neve; più in là è il caldo che sale dalla gola, e due gabbie di braci
	_altri_lumi.append([k, Vector3(cx, 3.0, z1 + 0.4), 3.0, GIORNO, 7.5])
	var gola := Color(1.0, 0.76, 0.50)                # quasi bianca: sul rosso la torcia di sempre faceva rosso puro
	_altri_lumi.append([k, Vector3(cx, 2.2, float(r[3]) - 0.6), 4.6, gola, 13.0])
	for lato in [-1.0, 1.0]:
		var p := Vector3(cx + lato * 4.3, 5.1, lerpf(z1, float(r[3]), 0.62))
		posa(c, "gabbia", "gabbia_braci:", a(p, lato), NIENTE, id)
		_fuoco(c, p + Vector3(0, 0.02, 0), gola, 0.80, 0.62)
		_altri_lumi.append([k, p, 4.2, gola, 11.0])
	var fuori := ShaderMaterial.new()
	fuori.shader = load("res://shader/prova_bocca.gdshader")
	c._box(root, Vector3(9.6, 9.0, 0.1), Vector3(cx, 3.9, z1 - 2.0), fuori)
	_raggi.append([Transform3D(Basis().scaled(Vector3(5.0, 6.2, 1)), Vector3(cx, 2.9, z1 + 1.4)), Color(0.62, 0.74, 0.95, 0.10)])
	return true


## Il Cuore: in fondo il muso del drago, che dorme con la bocca spalancata; i fabbri gli avevano murato in gola la fornace, e il muro è sfondato da dentro. Di lì se n'è andato chi
## adesso sta in mezzo alla sala: le orme portano alla valvola, sette lembi di ferro sopra il cuore che batte ancora.
func sala_boss(c: Cripta, s: Dictionary, root: Node3D) -> bool:
	var r: Array = s.r
	var cx := (float(r[0]) + float(r[2])) * 0.5
	var z2 := float(r[3])
	var boss: Dictionary = c.composta.boss
	var fondo := a(Vector3(cx, 0, z2), PI)
	for q in [["gola", "gola"], ["focolare", "mattoni"], ["volto", "volto"], ["mascella", "mascella"], ["strappati", "strappati"]]:
		nodo(q[0], q[1] + ":boss", root, fondo)
	var v := Vector3(float(boss.x), 0, float(boss.z))
	nodo("valvola", "valvola:boss", root, a(v))
	_valvola = Vector4(v.x, v.z, 2.80, 0.0)
	_altri_lumi.append([_tema(c, s), v + Vector3(0, 0.9, 0), 3.0, ALI.boss.colata, 9.0])
	# il calore che sale a ogni battito: un chiarore basso, e una colonna d'aria accesa che si perde in alto (il fascio di sempre, capovolto)
	c._aloni_su.append([Transform3D(Basis.from_scale(Vector3(6.2, 3.4, 6.2)), v + Vector3(0, 0.6, 0)), Color(1.0, 0.36, 0.08, 0.24)])
	c._fasci.append([Transform3D(Basis.from_scale(Vector3(3.6, -6.5, 1)), v + Vector3(0, 3.2, 0)), Color(1.0, 0.40, 0.10, 0.26)])
	for i in range(5):
		var f := i / 4.0
		posa(c, "orma", "orma:boss", a(Vector3(cx + (1.15 if i % 2 == 0 else -1.15), 0, lerpf(z2 - 5.6, float(boss.z) + 6.4, f)), PI + 0.10 * sin(i * 2.3), 0.95), Color(lerpf(0.45, 0.85, f), 0, 0, 0), String(s.id))
	_occupati.append([Vector3(cx, 0, z2), 13.0])
	_altri_lumi.append([_tema(c, s), Vector3(cx, 2.4, z2 - 2.4), 11.0, ALI.boss.colata, 26.0])
	c._aloni_su.append([Transform3D(Basis().scaled(Vector3(15.0, 12.0, 13.0)), Vector3(cx, 4.4, z2 - 0.4)), Color(1.0, 0.36, 0.08, 0.34)])
	for lato in [-1.0, 1.0]:                                          # gli occhi, socchiusi: un velo d'oro attorno a ognuno
		c._aloni_su.append([Transform3D(Basis().scaled(Vector3(6.4, 3.6, 6.4)), Vector3(cx + lato * 4.75, 10.45, z2 - 2.1)), Color(1.0, 0.56, 0.12, 0.30)])
		_altri_lumi.append([_tema(c, s), Vector3(cx + lato * 6.2, 9.0, z2 - 6.5), 3.6, Color(1.0, 0.66, 0.34), 13.0])          # la faccia si legge anche dalla porta
	c._luce(Vector3(float(boss.x), 5.0, float(boss.z)), c._T.boss, 6.5, 24.0)
	c._luce(Vector3(cx, 3.0, z2 - 5.0), Color(1.0, 0.4, 0.1), 7.0, 24.0)
	return true


func ostacolo(c: Cripta, forma_: String, p: Vector3, rg: float, root: Node3D, _col: Color) -> bool:
	var st := c._stanza_a(Vector2(p.x, p.z))
	var ala := _tema(c, st)
	var giro := fposmod(p.x * 1.7 + p.z * 2.3, TAU)
	match forma_:
		"colonna":
			nodo("colonna", "vertebre:" + ala, root, a(p, giro, Vector3(1.0, 1.08, 1.0)))
		"incudine":
			nodo("incudine", "incudine:" + ala, root, a(p, giro, 0.90))
			_altri_lumi.append([ala, p + Vector3(0, 2.0, 0), 1.7, ALI[""].colata, 6.0])
			c._aloni_su.append([Transform3D(Basis().scaled(Vector3(2.6, 2.0, 2.6)), p + Vector3(0, 1.75, 0)), Color(1.0, 0.45, 0.10, 0.20)])
		"crogiolo":
			nodo("crogiolo", "crogiolo:" + ala, root, a(p, giro, rg / 1.6))
			var col: Color = ALI[ala].colata
			_altri_lumi.append([ala, p + Vector3(0, 1.75 * rg / 1.6 + 0.8, 0), 4.2, col, 11.0])
			c._aloni_su.append([Transform3D(Basis().scaled(Vector3(5.0, 4.0, 5.0)), p + Vector3(0, 2.2 * rg / 1.6, 0)), Color(col.r, col.g, col.b, 0.22)])
		"mantice":
			# il muso di rame soffia verso l'incudine più vicina (o verso il centro della sala)
			var meta := Vector2(float(st.r[0]) + float(st.r[2]), float(st.r[1]) + float(st.r[3])) * 0.5
			var verso := meta - Vector2(p.x, p.z)
			var g := atan2(-verso.x, -verso.y)
			nodo("mantice_base", "mantice_base:" + ala, root, a(p, g))
			nodo("mantice", "mantice:" + ala, root, a(p, g)).extra_cull_margin = 2.0
		_:
			return false
	return true


## I magli delle Catene e gli sfiati delle Scorie: la bocca a terra è metallo vero, o pelle. Quando il server avverte (`scatta`) il maglio si alza, trema e viene giù; la narice avvampa.
func pericolo(c: Cripta, tr: Dictionary, root: Node3D, _col: Color) -> bool:
	var p := Vector3(float(tr.x), 0, float(tr.z))
	var ala := _tema(c, c._stanza_a(Vector2(p.x, p.z)))
	var giro := fposmod(p.x * 1.3 + p.z * 0.7, TAU)
	if String(tr.id).begins_with("maglio"):
		nodo("battuta", "attrezzi:" + ala, root, a(p, giro, float(tr.r) / 2.8))
		var su := Node3D.new()                            # si muove: sta per conto suo, non fra i pezzi fermi della stanza
		su.position = p + Vector3(0, 6.4, 0)
		c.add_child(su)
		nodo("maglio", "maglio:" + ala, su, a(Vector3.ZERO, 0.12 * sin(p.z)))
		_scattano[String(tr.id)] = {"maglio": su}
	else:
		var n := nodo("narice", "narice:" + ala, root, a(p, giro, float(tr.r) / 3.0))
		var m := (n.material_override as ShaderMaterial).duplicate() as ShaderMaterial          # avvampa da sola
		n.material_override = m
		_da_illuminare.append([m, ala])
		_scattano[String(tr.id)] = {"narice": m}
		_altri_lumi.append([ala, p + Vector3(0, 0.5, 0), 1.3, ALI[ala].colata, 5.0])
	return true


func scatta(c: Cripta, id: String, fra: float) -> void:
	var q: Dictionary = _scattano.get(id, {})
	if q.is_empty() or not c.is_inside_tree():
		return
	if q.has("tw") and is_instance_valid(q.tw):
		(q.tw as Tween).kill()
	var tw := c.create_tween()
	q["tw"] = tw
	if q.has("maglio"):
		var n: Node3D = q.maglio
		tw.tween_property(n, "position:y", 7.15, maxf(fra - 0.24, 0.1)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "position:y", 1.17, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.45)
		tw.tween_property(n, "position:y", 6.4, 1.9).set_trans(Tween.TRANS_SINE)
	else:
		var m: ShaderMaterial = q.narice
		tw.tween_method(func(v: float): m.set_shader_parameter("calore", v), 0.55, 1.0, fra)
		tw.tween_interval(0.5)
		tw.tween_method(func(v: float): m.set_shader_parameter("calore", v), 1.0, 0.55, 1.6)


# ------------------------------------------------------------------ sull'orlo del lago
## Un mucchio di pezzi uguali dentro un nodo che si muove (il ponte): `posa` li metterebbe con quelli fermi della stanza.
func _mucchio(nome: String, di_che: String, voci: Array, genitore: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = forma(nome)
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, voci[i])
		mm.set_instance_custom_data(i, NIENTE)
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.material_override = materia(di_che)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = Cripta.VISTA
	genitore.add_child(mi, true)


## Il parapetto: zanne ferrate, catene lente, e l'orlo di scaglie che si ripiega verso la lava. Sotto resta la riva di sempre.
func parapetto(c: Cripta, t: Dictionary) -> bool:
	var L: float = t.lung
	var ala := _tema(c, t.stanza) if not (t.stanza as Dictionary).is_empty() else ""
	var n := maxi(1, int(round(L / PASSO_ORLO)))
	var passo := L / n
	var giro := c._yaw_muro(t)
	var id := String((t.stanza as Dictionary).get("id", "resto"))
	# nel telaio `lungo` può andare al contrario della x del pezzo: conta da che parte guarda
	var avanti := Vector3(cos(giro), 0, -sin(giro))
	var mezzo := Vector3(t.c.x, 0, t.c.y)
	for k in range(n):
		posa(c, "parapetto", "orlo:" + ala, a(mezzo + avanti * (-L * 0.5 + passo * (k + 0.5)), giro, Vector3(passo / PASSO_ORLO, 1, 1)), NIENTE, id)
	posa(c, "palo", "orlo:" + ala, a(mezzo + avanti * (L * 0.5), giro), NIENTE, id)
	var fuori := Vector3(t.n.x, 0, t.n.y) * -1.6
	var q := maxi(1, int(round(L / 8.0)))
	for k in range(q):
		_altri_lumi.append([ala, mezzo + avanti * (-L * 0.5 + L / q * (k + 0.5)) + fuori + Vector3(0, 1.1, 0), 2.0, ALI[""].sotto, 10.0])
	var root: Node3D = t.root
	# sotto il pavimento di quattro dita: a filo, i due piani si tagliavano a righe
	c._box(root, c._dm(t, L + 0.2, absf(float(c._T.fondo)) + 0.5, 1.0), c._pm(t, 0, 0.5, float(c._T.fondo) * 0.5 - 0.29), c._mat.roccia)
	if ala in ["ponte", "tesoro"]:
		for k in range(n):
			posa(c, "sponda", "sponda:" + ala, a(mezzo + avanti * (-L * 0.5 + passo * (k + 0.5)) - Vector3(0, 0.02, 0), giro, Vector3(passo / PASSO_ORLO, 1, 1)), NIENTE, id)
		for k in range(n + 1):
			posa(c, "sponda", "sponda:" + ala, a(mezzo + avanti * (-L * 0.5 + passo * k) + Vector3(0, -0.66, 0) + fuori.normalized() * 0.16, giro, Vector3(passo / PASSO_ORLO, 1.25, 1.35)), NIENTE, id)
	return true


## Il ponte che emerge: ossidiana scheggiata, con le colature gelate sotto e il suo parapetto. Il piano ce lo mette Cripta, coi colori del ponte.
func ponte(c: Cripta, n: Node3D, d: Vector3, lungo_z: bool, _col: Color) -> bool:
	for s in c._stanze:
		if String(s.tipo) == "ponte":
			c._usa_tema(s)                                # il piano prende il materiale di qui
			break
	var lung := d.z if lungo_z else d.x
	var mezza := (d.x if lungo_z else d.z) * 0.5
	var q := maxi(1, int(round(lung / PASSO_ORLO)))
	var passo := lung / q
	var orli: Array = []
	var pali: Array = []
	for lato in [-1.0, 1.0]:
		var giro: float = (-lato * PI * 0.5) if lungo_z else (PI if lato > 0.0 else 0.0)          # il davanti guarda il mezzo del ponte
		var avanti := Vector3(cos(giro), 0, -sin(giro))
		var qui := Vector3(lato * mezza, 0, 0) if lungo_z else Vector3(0, 0, lato * mezza)
		for k in range(q):
			orli.append(a(qui + avanti * (-lung * 0.5 + passo * (k + 0.5)), giro, Vector3(passo / PASSO_ORLO, 1, 1)))
		pali.append(a(qui + avanti * (lung * 0.5), giro))
	_mucchio("sponda", "sponda:ponte", orli, n)
	_mucchio("parapetto", "orlo:ponte", orli, n)
	_mucchio("palo", "orlo:ponte", pali, n)
	return true


## Quello che sbarra l'imbocco finché il ponte è sotto: due zanne, le catene, e in mezzo la scaglia con l'occhio chiuso.
func sbarra(_c: Cripta, n: Node3D, larga: float, lungo_z: bool, _col: Color) -> bool:
	_mucchio("sbarra", "sbarra:ponte", [a(Vector3.ZERO, 0.0 if lungo_z else PI * 0.5, Vector3(larga / 6.0, 1, 1))], n)
	return true


func leva(c: Cripta, l: Dictionary, p: Vector3, root: Node3D, col: Color) -> bool:
	nodo("leva_base", "leva:ponte", root, a(p))
	var asta := Node3D.new()
	asta.position = p + Vector3(0, 1.0, 0)
	asta.rotation.x = -0.7
	c.add_child(asta)
	nodo("leva_asta", "leva:ponte", asta, Transform3D.IDENTITY)
	var k := "__leva:" + String(l.porta)
	if not c._mobili.has(k):
		c._mobili[k] = []
	(c._mobili[k] as Array).append(asta)
	_altri_lumi.append([_tema(c, c._stanza_a(Vector2(p.x, p.z))), p + Vector3(0.9, 2.2, 1.7), 2.6, ALI[""].torcia, 7.0])
	c._aloni_su.append([Transform3D(Basis().scaled(Vector3(2.4, 2.4, 2.4)), p + Vector3(0, 2.2, -0.5)), Color(col.r, col.g, col.b, 0.24)])
	return true


# ------------------------------------------------------------------ il tesoro, i bracieri del ritorno
## Lo scrigno: una zampa del drago, impietrita, che non ha mai mollato l'arca. Un raggio di luna gli scende addosso da un buco lontano nella volta.
func tesoro(c: Cripta, p: Vector3, root: Node3D) -> bool:
	const M := 0.86
	var ala := _tema(c, c._stanza_a(Vector2(p.x, p.z)))
	c._fasci.append([Transform3D(Basis().scaled(Vector3(3.2, 15.0, 1)), p + Vector3(0, 7.4, 0)), Color(LUNA.r, LUNA.g, LUNA.b, 0.42)])
	_altri_lumi.append([ala, p + Vector3(0.6, 4.6, 0.9), 5.0, LUNA, 9.0])
	nodo("scrigno", "scrigno:" + ala, root, a(p, 0.0, M))
	nodo("oro", "scrigno:" + ala, root, a(p, 0.0, M))
	for q in [[1.75, 0.55, 0.4], [-1.55, 1.25, 2.1], [0.55, 1.75, 4.0], [-2.1, -0.35, 5.2]]:
		posa(c, "monete", "scrigno:" + ala, a(p + Vector3(q[0], 0, q[1]), q[2]), NIENTE, String(c._stanza_a(Vector2(p.x, p.z)).get("id", "resto")))
	var coperchio := Node3D.new()
	coperchio.position = p + Vector3(0, 1.2, -0.6) * M
	c.add_child(coperchio)
	nodo("coperchio", "scrigno:" + ala, coperchio, a(Vector3.ZERO, 0.0, M))
	c._mobili["__scrigno"] = [{"nodo": coperchio, "chiuso": Vector3.ZERO, "aperto": Vector3(-1.25, 0, 0)}]
	# quando si apre, l'oro fa luce
	var luce := Node3D.new()
	c.add_child(luce)
	var oro := Color(1.0, 0.82, 0.42)
	var quadro := QuadMesh.new()
	c._multi(quadro, c._luce_mat(1, true, 1.0), [[Transform3D(Basis().scaled(Vector3(4.2, 3.4, 4.2)), p + Vector3(0, 1.5, 0.1)), Color(1.0, 0.66, 0.22, 0.42)]], luce)
	var l := OmniLight3D.new()
	l.light_color = oro
	l.light_energy = 5.0
	l.omni_range = 9.0
	l.position = p + Vector3(0, 2.0, 0.5)
	luce.add_child(l)
	luce.visible = false
	c._accesi["tes"] = [luce]
	return true


## Il Braciere del Ritorno: spento finché il gruppo non ci arriva, poi arde di una fiamma azzurra.
func ritorno(c: Cripta, rt: Dictionary, p: Vector3, root: Node3D) -> bool:
	var ala := _tema(c, c._stanza_a(Vector2(p.x, p.z)))
	nodo("braciere", "braciere:" + ala, root, a(p, 0.6))
	var acceso := Node3D.new()
	c.add_child(acceso)
	nodo("braci", "braci:", acceso, a(p, 0.6))
	var quadro := QuadMesh.new()
	c._multi(quadro, c._luce_mat(0, true, 1.3), [[Transform3D(Basis().scaled(Vector3(1.3, 2.1, 1.3)), p + Vector3(0, 2.55, 0)), ACCESO]], acceso)
	c._multi(quadro, c._luce_mat(1, true, 1.0), [[Transform3D(Basis().scaled(Vector3(4.6, 4.6, 4.6)), p + Vector3(0, 2.1, 0)), Color(ACCESO.r, ACCESO.g, ACCESO.b, 0.30)]], acceso)
	var l := OmniLight3D.new()
	l.light_color = ACCESO
	l.light_energy = 5.0
	l.omni_range = 11.0
	l.position = p + Vector3(0, 2.4, 0)
	acceso.add_child(l)
	acceso.visible = false
	c._accesi["rit:" + String(rt.id)] = [acceso]
	return true


# ------------------------------------------------------------------ i mucchi contro i muri
func arredo(c: Cripta, _root: Node3D, p: Vector3, yaw: float, caso: float, ala: String, _tipo: String, _rng: RandomNumberGenerator) -> bool:
	for q in _occupati:
		if Vector2(p.x - q[0].x, p.z - q[0].z).length() < float(q[1]):
			return true                              # lì c'è già una colata, o il muso del drago
	var st := c._stanza_a(Vector2(p.x, p.z))
	var tema := _tema(c, st)
	if String(st.get("tipo", "")) == "ingresso":
		return true                                  # fra i denti non ci lavora nessuno
	var nome := ""
	for q in MUCCHI.get(tema, MUCCHI[""]):
		if caso < float(q[0]):
			nome = q[1]
			break
	if nome == "":
		return true
	var dritto := roundf(yaw / (PI * 0.5)) * PI * 0.5
	var fuori := Vector3(sin(dritto), 0, cos(dritto))
	var g := dritto if nome in DRITTI else yaw
	if nome == "carrello" or nome == "tempra":
		g = dritto + (yaw - dritto) * 0.35
	posa(c, nome, {"scorie": "scorie", "carbone": "carbone", "rastrelliera": "attrezzi", "banco": "banco", "lingotti": "lingotti", "carrello": "carrello", "tempra": "tempra", "fabbro": "fabbro"}[nome] + ":" + tema,
		a(p + fuori * float(STACCO[nome]), g), NIENTE, String(st.get("id", "resto")))
	_occupati.append([p, 1.5])                       # due mucchi non si montano addosso
	return true

class_name OggettoTerra
extends Node3D
## Un oggetto caduto a terra: la cosa vera posata sull'erba (forme scolpite da `tools/effetti/bottino.py`; le armi sono quelle che si hanno in mano, piantate nel suolo), e sopra, legata con un filo,
## una lanterna di carta che ne dice la rarità: niente per i comuni (solo un luccichio che li attraversa), un bariletto, la lanterna tonda delle feste, una zucca doppia, un loto. La forma cambia
## insieme al colore: si legge anche da chi i colori li distingue male, e da lontano prima del nome.
##   OggettoTerra.crea(info)   il nodo da aggiungere; info = {it, n, up, r} come nel messaggio `v` del server
##   salta(da, fra)            balza fuori da chi è caduto (un punto del mondo) dopo `fra` secondi, rimbalza al suo posto, poi la lanterna si apre
##   preso(chi, padre)         l'ha raccolto `chi`: la cosa gli vola addosso e la lanterna, rimasta libera, se ne va in cielo. Con `chi` null è scaduto: si spegne e basta
##   riservato(secondi)        è di un altro: la lanterna resta piegata e quasi spenta finché non è di tutti
## Posato non costa niente: dondolio e luccichio li fanno gli shader, `_process` gira solo mentre qualcosa si muove. Un disegno la cosa, uno la lanterna; la luce vera solo dal Raro in su.

const Forme := preload("res://script/forme_armi.gd")
const SH := preload("res://shader/bottino.gdshader")
const SH_LANTERNA := preload("res://shader/lanterna_bottino.gdshader")
const SH_LUCCICHIO := preload("res://shader/luccichio.gdshader")

## Per rarità: altezza della lanterna da terra (m), quanto è grande, luce vera (energia, raggio). I colori sono più pieni di quelli dei nomi: accesi, quelli diventavano tutti bianchi.
const LANTERNE := [[0.0, 0.0, 0.0, 0.0], [0.86, 1.0, 0.0, 0.0], [1.12, 1.0, 0.55, 3.0], [1.42, 1.0, 1.3, 4.0], [1.78, 1.25, 2.6, 5.5]]
const LUCI := ["d8cdb8", "2fbf4a", "2f7dff", "a040ff", "ff8412"]
const VOLO := 0.52                       # secondi da chi è caduto a terra
const APRE := 0.55                       # e per aprire la lanterna

## Le materie di ogni forma: [colore, metallo, ruvido, luce propria, trama] per la prima, la seconda, la terza (che cosa sono lo dice bottino.py; le trame sono in bottino.gdshader).
const RICETTE := {
	"zucca": [["c8742e", 0.0, 0.24, 0.0, 7], ["e0b050", 0.0, 0.7, 0.0, 1], ["6a4426", 0.0, 0.85, 0.0, 3]],
	"rotolo": [["e8d6a8", 0.0, 0.85, 0.0, 8], ["b8322a", 0.0, 0.55, 0.0, 1], ["6a4426", 0.0, 0.6, 0.0, 3]],
	"tomo": [["2a6a4a", 0.0, 0.7, 0.0, 1], ["eadfc2", 0.0, 0.9, 0.0, 8], ["d8b04a", 0.6, 0.6, 0.0, 0]],
	"sigillo": [["c9a648", 0.7, 0.36, 0.0, 2], ["b8281e", 0.0, 0.5, 0.0, 0], ["b8281e", 0.0, 0.5, 0.0, 0]],
	"chiave": [["d8a640", 0.8, 0.32, 0.0, 0], ["d8302a", 0.0, 0.1, 0.35, 4], ["eadfc2", 0.0, 0.9, 0.0, 8]],
	"cote": [["6f8a98", 0.0, 0.42, 0.0, 2], ["a8d8ee", 0.0, 0.04, 0.10, 0], ["6a4426", 0.0, 0.7, 0.0, 3]],
	"scalpello": [["b4c0ca", 0.8, 0.28, 0.0, 0], ["d8b04a", 0.8, 0.35, 0.0, 0], ["7a4c28", 0.0, 0.6, 0.0, 3]],
	"gemma_rubino": [["e0202e", 0.0, 0.08, 0.10, 4], ["e0202e", 0.0, 0.08, 0.10, 4], ["e0202e", 0.0, 0.08, 0.10, 4]],
	"gemma_zaffiro": [["2458ee", 0.0, 0.08, 0.10, 4], ["2458ee", 0.0, 0.08, 0.10, 4], ["2458ee", 0.0, 0.08, 0.10, 4]],
	"gemma_giada": [["34b482", 0.0, 0.22, 0.10, 5], ["c0282c", 0.0, 0.7, 0.0, 1], ["c0282c", 0.0, 0.7, 0.0, 1]],
	"gemma_ambra": [["ee9a1c", 0.0, 0.10, 0.10, 9], ["3a1a06", 0.0, 0.3, 0.0, 0], ["ee9a1c", 0.0, 0.10, 0.10, 9]],
	"gemma_onice": [["3a3a48", 0.0, 0.07, 0.0, 4], ["dfe5f0", 0.9, 0.22, 0.0, 0], ["3a3a48", 0.0, 0.07, 0.0, 4]],
	"gemma_perla": [["f6f0f4", 0.0, 0.14, 0.16, 5], ["ead9e6", 0.0, 0.2, 0.04, 5], ["8f7868", 0.0, 0.75, 0.0, 3]],
	"gemma_grezza": [["e0202e", 0.0, 0.1, 0.08, 4], ["e0202e", 0.0, 0.1, 0.08, 4], ["6a6460", 0.0, 0.85, 0.0, 2]],
	"castone": [["e8b848", 0.85, 0.28, 0.0, 0], ["e8b848", 0.85, 0.28, 0.0, 0], ["e8b848", 0.85, 0.28, 0.0, 0]],
	"zanna": [["efe4c8", 0.0, 0.32, 0.0, 3], ["7a3a22", 0.0, 0.8, 0.0, 1], ["48c898", 0.0, 0.15, 0.2, 0]],
	"pelle": [["6e4a2c", 0.0, 0.95, 0.0, 6], ["d8c090", 0.0, 0.8, 0.0, 1], ["c89a68", 0.0, 0.8, 0.0, 0]],
	"benda": [["cdbf9f", 0.0, 0.95, 0.0, 1], ["7c2020", 0.0, 0.85, 0.0, 1], ["cdbf9f", 0.0, 0.95, 0.0, 1]],
	"coccio": [["b06a42", 0.0, 0.85, 0.0, 2], ["d89a72", 0.0, 0.95, 0.0, 2], ["b06a42", 0.0, 0.85, 0.0, 2]],
	"scheggia": [["b8cce0", 0.85, 0.20, 0.0, 0], ["7ad0ff", 0.0, 0.3, 1.0, 0], ["5a4a3c", 0.0, 0.95, 0.0, 2]],
	"fungo": [["8e3426", 0.0, 0.35, 0.0, 0], ["d8c8a4", 0.0, 0.8, 0.0, 3], ["ffb458", 0.0, 0.5, 0.55, 0]],
	"vello": [["eef4ff", 0.0, 0.9, 0.05, 6], ["5a8ac8", 0.0, 0.7, 0.0, 1], ["eef4ff", 0.0, 0.9, 0.05, 6]],
	"squama": [["b4e8fb", 0.55, 0.10, 0.06, 5], ["b4e8fb", 0.55, 0.10, 0.06, 5], ["66727c", 0.0, 0.85, 0.0, 2]],
	"sacchetto": [["5c4c86", 0.0, 0.85, 0.0, 1], ["d8b860", 0.0, 0.6, 0.0, 1], ["8d84a0", 0.0, 0.95, 0.05, 2]],
	"pelle_serpe": [["c89a5a", 0.0, 0.42, 0.0, 3], ["f2e2b8", 0.0, 0.5, 0.0, 3], ["c89a5a", 0.0, 0.42, 0.0, 3]],
	"minerale": [["59524c", 0.0, 0.85, 0.0, 2], ["9aa2aa", 0.85, 0.30, 0.0, 0], ["59636e", 0.0, 0.85, 0.0, 2]],
	"frammento": [["544c60", 0.0, 0.8, 0.0, 2], ["b050ff", 0.0, 0.4, 1.5, 0], ["544c60", 0.0, 0.8, 0.0, 2]],
	"essenza": [["3a9cf0", 0.0, 0.1, 0.55, 9], ["6a625c", 0.75, 0.6, 0.0, 0], ["3a9cf0", 0.0, 0.1, 0.55, 9]],
	"cuore_colosso": [["2c2422", 0.0, 0.7, 0.0, 2], ["ff6a1c", 0.0, 0.5, 2.0, 0], ["2c2422", 0.0, 0.7, 0.0, 2]],
	"canna": [["7c8a3e", 0.0, 0.4, 0.0, 3], ["50ffa0", 0.0, 0.5, 1.2, 0], ["a88446", 0.0, 0.7, 0.0, 1]],
	"specchio": [["dc9c3c", 0.85, 0.30, 0.0, 0], ["b4502a", 0.9, 0.05, 0.10, 0], ["b8683c", 0.0, 0.9, 0.0, 0]],
	"mezzo_sigillo": [["cfc6dc", 0.0, 0.6, 0.0, 2], ["9a1c1c", 0.0, 0.45, 0.0, 0], ["a89cc0", 0.0, 0.9, 0.0, 2]],
	"dito_pietra": [["a9b4ba", 0.0, 0.8, 0.0, 2], ["8ae8ff", 0.0, 0.5, 1.0, 0], ["5f8f4a", 0.0, 0.95, 0.0, 6]],
	"elmo_1": [["dcb964", 0.0, 0.85, 0.0, 6], ["9a3024", 0.0, 0.8, 0.0, 1], ["dcb964", 0.0, 0.85, 0.0, 6]],
	"elmo_2": [["b8793a", 0.8, 0.34, 0.0, 0], ["b8202a", 0.0, 0.7, 0.0, 6], ["b8793a", 0.8, 0.34, 0.0, 0]],
	"elmo_3": [["6a7080", 0.8, 0.34, 0.0, 0], ["48c898", 0.0, 0.2, 0.35, 0], ["e8dcc0", 0.0, 0.4, 0.0, 3]],
	"elmo_4": [["8a1c2c", 0.35, 0.30, 0.0, 0], ["e6c060", 0.8, 0.26, 0.10, 0], ["ead9b0", 0.0, 0.4, 0.0, 3]],
	"veste_1": [["c0a878", 0.0, 0.9, 0.0, 1], ["8a6a3a", 0.0, 0.8, 0.0, 1], ["e8dcc0", 0.0, 0.9, 0.0, 1]],
	"veste_2": [["7c8490", 0.75, 0.38, 0.0, 0], ["c0282c", 0.0, 0.7, 0.0, 1], ["4a2e20", 0.0, 0.7, 0.0, 3]],
	"veste_3": [["3fbf92", 0.0, 0.18, 0.05, 5], ["e0b850", 0.8, 0.30, 0.0, 0], ["1f4a44", 0.0, 0.8, 0.0, 1]],
	"veste_4": [["3a4a9a", 0.45, 0.30, 0.0, 0], ["e6c060", 0.8, 0.28, 0.0, 0], ["e8ecff", 0.0, 0.5, 0.06, 1]],
	"stivali_1": [["c8a868", 0.0, 0.9, 0.0, 6], ["9a6a38", 0.0, 0.8, 0.0, 1], ["9a6a38", 0.0, 0.8, 0.0, 1]],
	"stivali_2": [["7a4a2a", 0.0, 0.6, 0.0, 3], ["d8b888", 0.0, 0.7, 0.0, 1], ["2c1c14", 0.0, 0.85, 0.0, 0]],
	"stivali_3": [["2f8fae", 0.0, 0.5, 0.0, 3], ["f2f6ff", 0.0, 0.5, 0.08, 6], ["c8a24a", 0.8, 0.32, 0.0, 0]],
	"stivali_4": [["e8e4f4", 0.0, 0.6, 0.0, 1], ["e6c060", 0.8, 0.28, 0.0, 0], ["3a4a9a", 0.0, 0.4, 0.10, 0]],
	"monete": [["e4ac3a", 0.85, 0.28, 0.0, 0], ["c0282c", 0.0, 0.7, 0.0, 1], ["d8dfe8", 0.9, 0.26, 0.0, 0]],
	"corona": [["4a4656", 0.75, 0.34, 0.0, 0], ["c8b088", 0.7, 0.36, 0.0, 0], ["b8a0ff", 0.0, 0.2, 1.0, 0]],
	"diadema": [["d8e4f0", 0.9, 0.20, 0.0, 0], ["dff2ff", 0.0, 0.2, 0.65, 5], ["d8e4f0", 0.9, 0.20, 0.0, 0]],
	"maschera": [["e4a440", 0.85, 0.26, 0.0, 0], ["c8381c", 0.6, 0.30, 0.0, 0], ["c89058", 0.0, 0.95, 0.0, 2]],
	# i pegni dei quattro raid
	"maschera_rotta": [["e4dac6", 0.0, 0.4, 0.0, 7], ["a4281c", 0.0, 0.5, 0.0, 0], ["6a4426", 0.0, 0.8, 0.0, 3]],
	"tavoletta": [["4a3324", 0.0, 0.6, 0.0, 3], ["78d890", 0.0, 0.5, 0.60, 0], ["a42a20", 0.0, 0.8, 0.0, 1]],
	"impronta": [["e6d6aa", 0.0, 0.9, 0.0, 8], ["c4180e", 0.0, 0.6, 0.06, 0], ["e6d6aa", 0.0, 0.9, 0.0, 8]],
	"sonaglio": [["c08c3c", 0.85, 0.4, 0.0, 0], ["ffa840", 0.0, 0.5, 1.1, 0], ["a42a20", 0.0, 0.8, 0.0, 1]],
	# quello che si raccoglie coi mestieri (tools/effetti/mestieri.py): le stesse forme, tre volte più grandi, stanno nel mondo (raccolta.gd)
	"cespo_brace": [["6a5630", 0.0, 0.8, 0.0, 3], ["ff6a24", 0.0, 0.5, 0.75, 0], ["4a3a2a", 0.0, 0.95, 0.0, 2]],
	"orchidea_nebbia": [["4c7058", 0.0, 0.55, 0.0, 3], ["b48af4", 0.0, 0.35, 0.22, 5], ["fff0b0", 0.0, 0.4, 0.45, 0]],
	"radice_luna": [["ece4cf", 0.0, 0.55, 0.05, 3], ["bcd4ff", 0.0, 0.3, 0.32, 5], ["3c342c", 0.0, 0.95, 0.0, 2]],
	"vena_ferro": [["5e574f", 0.0, 0.9, 0.0, 2], ["e0905a", 0.75, 0.30, 0.16, 0], ["5e574f", 0.0, 0.9, 0.0, 2]],
	"vena_argento": [["565e66", 0.0, 0.88, 0.0, 2], ["e4edf6", 0.8, 0.16, 0.18, 0], ["565e66", 0.0, 0.88, 0.0, 2]],
	"sasso_stella": [["32333f", 0.55, 0.42, 0.0, 2], ["6ab4ff", 0.0, 0.4, 1.8, 0], ["4a3c30", 0.0, 0.95, 0.0, 2]],
	"quarzo_fonte": [["c4e4f0", 0.0, 0.06, 0.12, 4], ["f4fcff", 0.0, 0.1, 0.35, 0], ["6a6a66", 0.0, 0.9, 0.0, 2]],
	"ametista_velata": [["57505a", 0.0, 0.9, 0.0, 2], ["8a4ce0", 0.0, 0.10, 0.30, 4], ["4a4038", 0.0, 0.95, 0.0, 2]],
	"cristallo_vuoto": [["17141f", 0.1, 0.05, 0.0, 0], ["8a7cc0", 0.0, 0.3, 0.42, 7], ["34303c", 0.0, 0.9, 0.0, 2]],
	"calderone": [["2a2a30", 0.7, 0.45, 0.0, 0], ["ff6a1c", 0.0, 0.6, 2.0, 0], ["b8862e", 0.0, 0.25, 0.12, 0]],
}

## I colori dei completi che si trovano salendo, per la fine del loro id: prima, seconda, terza materia. Dopo il colore, in quest'ordine: «*n» = quanta luce propria, «|n» = quanto è di metallo, «~n» = un'altra trama.
const SERIE := {
	"35": ["eef2f8", "3a9ae0", "c8323a"], "40": ["c08a44", "f2dc98", "5a3420"], "45": ["b82a1c", "ffb040", "2a1614"], "50": ["3e4656", "c0c8d8", "8a2030"],
	"55": ["cfc6ba", "8a7ac8", "3a3444"], "60": ["9cc0dc", "58dcff*0.35", "eaf6ff"], "colosso": ["38241f", "ff7a24*1.3|0", "1c1412"], "canne": ["4f9a52", "e0cc80", "c8ffe0"],
	"miraggio": ["c83a1e", "ffcf60", "ffe8c0"], "giuramento": ["5a6a66", "b8c8c0", "50f0d0*0.5"], "specchio": ["b8cce0", "e8f8ff", "70e0ff*0.3"], "cenere": ["5a545e", "b8a8e0", "2a2630"],
	"acque": ["3a7ab0", "c8f0ff", "1c3a5a"],
}

## Che forma ha ogni oggetto, quanto è grande rispetto a com'è scolpita, e i colori che cambiano. Quelli che non ci sono li trova `_che_cosa` dal tipo e dal nome; se non sa, un sacchetto.
const COSE := {
	"tael": ["monete", 1.0],
	"ginseng_p": ["zucca", 0.78, "b8322a"], "ginseng_m": ["zucca", 0.94, "b8322a"], "ginseng_g": ["zucca", 1.10, "b8322a"],
	"loto_p": ["zucca", 0.78, "2a62c8", "e8e4f0"], "loto_m": ["zucca", 0.94, "2a62c8", "e8e4f0"], "loto_g": ["zucca", 1.10, "2a62c8", "e8e4f0"],
	"pergamena_ritorno": ["rotolo", 1.0], "pergamena_mutamento": ["rotolo", 1.0, "e6dcc4", "8a3ac0", "3a2a3a"], "tomo_tecnica": ["tomo", 1.05],
	"sigillo_fabbro": ["sigillo", 1.0], "sigillo_ascensione": ["sigillo", 1.08, "5a3a86*0.06|0~2", "e0b850"], "sigillo_prova": ["chiave", 1.0], "pietra_affinamento": ["cote", 1.1], "scalpello": ["scalpello", 1.1],
	"zanna_lupo": ["zanna", 1.05], "pelle_cinghiale": ["pelle", 1.0], "benda_bandito": ["benda", 1.0, "9c3430", "4a1212"], "coccio_terracotta": ["coccio", 1.0], "scheggia_lama": ["scheggia", 1.15],
	"cappella_fungo": ["fungo", 1.05], "vello_nevi": ["vello", 0.95], "squama_specchio": ["squama", 0.95], "polvere_trono": ["sacchetto", 1.0], "pelle_serpe": ["pelle_serpe", 1.1], "minerale_ferro": ["minerale", 1.1],
	"frammento_obelisco": ["frammento", 1.1], "essenza_celeste": ["essenza", 1.0], "trofeo_colosso": ["cuore_colosso", 1.1], "trofeo_canne": ["canna", 1.1], "trofeo_miraggio": ["specchio", 1.15],
	"sacchetto_chiuso": ["sacchetto", 1.35, "7a2f6a", "e0b850"],
	"trofeo_omote": ["maschera_rotta", 1.0], "trofeo_nanashi": ["tavoletta", 0.95], "trofeo_tegata": ["impronta", 1.05], "trofeo_kotoba": ["sonaglio", 1.1],
	"trofeo_trono": ["mezzo_sigillo", 1.1], "trofeo_lago": ["dito_pietra", 1.15],
	"cappello_paglia": ["elmo_1", 1.0], "elmo_5": ["benda", 1.05, "2c5a9a", "e8d8a8"], "elmo_bronzo": ["elmo_2", 1.1], "elmo_15": ["elmo_2", 1.1, "5c524a", "20222c"], "elmo_cornuto": ["elmo_3", 1.08],
	"elmo_25": ["elmo_3", 1.08, "3fae86", "e8c060", "1c2a2a"], "elmo_drago": ["elmo_4", 1.1], "corona_canne": ["corona", 1.1, "78803e|0~3", "d8c070", "50ffa0*1.2"], "corona_sedeva": ["corona", 1.15],
	"diadema_dormiente": ["diadema", 1.25], "maschera_miraggio": ["maschera", 1.0],
	"tunica_canapa": ["veste_1", 1.0], "corazza_5": ["veste_1", 1.0, "4f658c", "c8a050", "d8d0c0"], "corazza_lamelle": ["veste_2", 0.95], "corazza_15": ["veste_2", 0.95, "7a4a2a|0", "d8b860|0.8", "3a2418"],
	"armatura_giada": ["veste_3", 0.95], "corazza_25": ["veste_3", 0.95, "2f8f78", "d8dce8", "20303a"], "armatura_nubi": ["veste_4", 0.95],
	"erba_brace": ["cespo_brace", 1.1], "orchidea_nebbia": ["orchidea_nebbia", 1.05], "radice_luna": ["radice_luna", 1.0], "argento_rugiada": ["vena_argento", 0.95], "ferro_stella": ["sasso_stella", 0.95],
	"quarzo_fonte": ["quarzo_fonte", 1.0], "ametista_velata": ["ametista_velata", 1.05], "cristallo_vuoto": ["cristallo_vuoto", 1.0],
	"cuoio_grezzo": ["pelle", 1.0, "9a6a3c", "d8c090", "c89a68"], "cuoio_spesso": ["pelle", 1.08, "5a3620", "b08c5c", "7a5232"], "cuoio_scaglie": ["pelle_serpe", 1.1, "7d7048", "cfc290"],
	"decotto_carpa": ["zucca", 1.0, "d8682a", "f0e0b0", "3a2418"], "decotto_tartaruga": ["zucca", 1.0, "3f8a62", "e8d8a0", "3a2418"], "decotto_tigre": ["zucca", 1.0, "e0a81e", "2a2020", "3a2418"], "decotto_gru": ["zucca", 1.0, "eef2f6", "c8322c", "3a2418"],
	"calderone": ["calderone", 1.0], "cote_viaggio": ["cote", 0.95, "8a94a0", "d8e8f4", "4a3020"], "lamina_tempra": ["scheggia", 1.15, "e0eaf4", "ffb040*0.8", "6a4a3a"],
	"fodera_imbottita": ["benda", 1.15, "c8b48a", "8a6a3a"], "fodera_scaglie": ["pelle_serpe", 1.15, "5f7050", "d8c070"], "talismano_carta": ["rotolo", 0.95, "f0dfa8", "e0451f", "2a1a14"], "talismano_respiro": ["rotolo", 0.95, "f8f4ea", "3fa8dc", "d8c890"],
	"sella_corriere": ["pelle", 1.25, "7a3a1e", "e0b850|0.8", "c8322c"],
	"sandali": ["stivali_1", 1.1], "calzari_5": ["stivali_2", 1.0, "9a9488", "c8322c", "5a4a3a"], "stivali_cuoio": ["stivali_2", 1.0], "calzari_15": ["stivali_2", 1.0, "5a5f52", "c8a858", "221a16"],
	"stivali_vento": ["stivali_3", 1.0], "calzari_25": ["stivali_3", 1.0, "2f8f78", "f2e6b8", "3fae86"], "stivali_nube": ["stivali_4", 1.0], "passi_canne": ["stivali_3", 1.0, "4f9a52", "eaf6d8", "c8b060"],
	"sandali_miraggio": ["stivali_1", 1.15, "e0a440", "c8321c"],
}

var id := ""
var rar := 0
var up := 0
var quantita := 1
var colore := Color.WHITE
var _piv: Node3D                         # la cosa: qui dentro vola, rimbalza, gira
var _lanterna: MeshInstance3D = null
var _luce: OmniLight3D = null
var _alto := 0.3                         # quanto è alta la cosa posata
var _nodo := Vector3(0, 0.3, 0)          # dove le si annoda il filo
var _filo := 0.0
var _fase := 0.0
var _posa := Basis.IDENTITY              # come sta, posata sul pendio
var _in_piedi := false                   # le armi si piantano dritte, il resto segue il pendio
var _da := Vector3.INF
var _attesa := -1.0
var _volo := 1.0
var _rimbalzo := 1.0
var _aperta := 1.0
var _chiusa_per := 0.0                   # è di un altro: quanti secondi ancora
var _nuda := false                       # solo la cosa, senza lanterna (`in_mostra`)
var toccata := Callable()                # chiamata quando arriva a terra (polvere e suono li fa chi conosce gli effetti)

static var _forme := {}
static var _nodi := {}                   # forma → [quanto è alta, dove le si annoda il filo] (dati/bottino.json, lo scrive bottino.py)
static var _materie := {}
static var _mat_lanterna: ShaderMaterial = null
static var _mat_luccichio := {}
static var _in_cielo := 0


static func crea(info: Dictionary) -> OggettoTerra:
	var o := OggettoTerra.new()
	o.id = String(info.get("it", ""))
	o.up = int(info.get("up", 0))
	o.quantita = int(info.get("n", 1)) if info.get("n") != null else 1
	o.rar = clampi(IconeOggetti.rarita(o.id, info), 0, 4)
	o.colore = IconeOggetti.colore_rarita(o.rar)
	o._fase = randf()
	o._costruisci()
	return o


## La cosa e basta, ferma, per metterla in mostra su un banco (banco_mercato.gd): niente lanterna, niente luce. Nei metadati «alto» (quanto è alta) e «in_piedi» (le armi: 10 cm vanno conficcati).
static func in_mostra(info: Dictionary) -> Node3D:
	var o := OggettoTerra.new()
	o.id = String(info.get("id", info.get("it", "")))
	o.up = int(info.get("up", 0))
	o.rar = clampi(IconeOggetti.rarita(o.id, info), 0, 4)
	o._fase = randf()
	o._nuda = true
	o._costruisci()
	var p := o._piv
	p.set_meta("alto", o._alto)
	p.set_meta("in_piedi", o._in_piedi)
	o.remove_child(p)
	o.free()
	return p


## Nome da mostrare nell'etichetta: «Spada di Giada +3», «Zanna di Lupo ×2», «120 tael».
static func nome_di(info: Dictionary) -> String:
	var i := String(info.get("it", ""))
	var n := int(info.get("n", 1)) if info.get("n") != null else 1
	if i == "tael":
		return "%d tael" % n
	var t := String(Anime.di(info).get("nome", Dati.ITEMS.get(i, {}).get("name", "Oggetto")))          # un'arma leggendaria si presenta col nome suo
	if int(info.get("up", 0)) > 0:
		t += " +%d" % int(info.up)
	if n > 1:
		t += " ×%d" % n
	return t


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/bottino.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
		var raccolto := (load("res://modelli/mestieri.glb") as PackedScene).instantiate()
		for q in raccolto.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		raccolto.free()
		_nodi = JSON.parse_string(FileAccess.get_file_as_string("res://dati/bottino.json"))
	return _forme.get(nome)


## Forma, misura e colori di un oggetto.
static func _che_cosa(id_: String, it: Dictionary) -> Array:
	if COSE.has(id_):
		return COSE[id_]
	var tipo := String(it.get("type", ""))
	if it.has("tinta"):
		return ["sacchetto", 0.95, String(it.color).trim_prefix("#"), "d8c8a0", String(it.color).trim_prefix("#")]
	if it.has("gualdrappa"):
		return ["benda", 1.2, String(it.color).trim_prefix("#"), "e0b850|0.8"]
	if tipo == "gem":
		return ["gemma_grezza" if int(it.get("grade", 1)) <= 0 else "gemma_" + String(it.get("gem", "rubino")), 1.0]
	var modi := {"body": "veste_", "head": "elmo_", "feet": "stivali_"}
	if modi.has(tipo):
		var f := String(modi[tipo]) + str(clampi(int(it.get("tier", 1)), 1, 4))
		return [f, 1.0 if tipo == "feet" else (0.95 if tipo == "body" else 1.1)] + SERIE.get(id_.get_slice("_", id_.get_slice_count("_") - 1), [])
	return ["sacchetto", 1.0, "#" + IconeOggetti.colore_oggetto(it, Color(0.55, 0.45, 0.35)).to_html(false)]


## La materia di un oggetto, una per tutte le copie. `colori`: quelli che cambiano rispetto alla ricetta della forma.
static func _materia(chiave: String, f: String, colori: Array) -> ShaderMaterial:
	if _materie.has(chiave):
		return _materie[chiave]
	var m := ShaderMaterial.new()
	m.shader = SH
	var ricetta: Array = RICETTE.get(f, RICETTE.sacchetto)
	for i in 3:
		var com := Vector4(ricetta[i][1], ricetta[i][2], ricetta[i][3], ricetta[i][4])
		var c := String(ricetta[i][0])
		if i < colori.size():
			c = String(colori[i])
			if c.contains("~"):
				com.w = float(c.get_slice("~", 1))
				c = c.get_slice("~", 0)
			if c.contains("|"):
				com.x = float(c.get_slice("|", 1))
				c = c.get_slice("|", 0)
			if c.contains("*"):
				com.z = float(c.get_slice("*", 1))
				c = c.get_slice("*", 0)
		m.set_shader_parameter(["prima", "seconda", "terza"][i], Color(c))
		m.set_shader_parameter(["prima_com", "seconda_com", "terza_com"][i], com)
	_materie[chiave] = m
	return m


func _costruisci() -> void:
	var it: Dictionary = Dati.ITEMS.get(id, {})
	_piv = Node3D.new()
	add_child(_piv)
	if String(it.get("type", "")) == "weapon":
		var wt := String(it.get("wt", "sword"))
		var g := Unici.grado(it)
		_arma(wt, g)
	elif it.get("unico", false):
		_copricapo()
	else:
		_cosa(it)
	if not _nuda:
		_appendi()
	_mostra()
	set_process(false)


func _pezzo(m: Mesh, mat: Material, gen: Node3D, t := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.transform = t
	mi.visibility_range_end = 55.0
	mi.set_instance_shader_parameter("raro", Color(LUCI[rar]))
	mi.set_instance_shader_parameter("fase", _fase)
	mi.set_instance_shader_parameter("spinta", [0.75, 0.9, 1.0, 1.15, 1.3][rar])
	gen.add_child(mi)
	return mi


func _cosa(it: Dictionary) -> void:
	var che := _che_cosa(id, it)
	var f := String(che[0])
	var k := float(che[1])
	var grado := int(it.get("grade", 1)) if String(it.get("type", "")) == "gem" else 1
	if grado >= 2:
		# una gemma perfetta sta nel suo fiore d'oro; la perla, che ha già la conchiglia, ci sta nuda
		_pezzo(forma("castone"), _materia("castone", "castone", []), _piv, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO))
		if f == "gemma_perla":
			var s := SphereMesh.new()
			s.radius = 0.088
			s.height = 0.176
			_pezzo(s, _materia("perla_nuda", f, ["f6f0f4", "f6f0f4", "f6f0f4"]), _piv, Transform3D(Basis.IDENTITY, Vector3(0, 0.125, 0)))
		else:
			_pezzo(forma(f), _materia(f, f, []), _piv, Transform3D(Basis.from_scale(Vector3.ONE * 0.92), Vector3(0, 0.045, 0)))
		_alto = 0.27
		_nodo = Vector3(0, 0.22, 0)
		return
	var colori: Array = che.slice(2)
	if f == "gemma_grezza":
		var c := Color(String(RICETTE["gemma_" + String(it.get("gem", "rubino"))][0][0]))
		if c.get_luminance() < 0.05:
			c = c.lightened(0.22)
		colori = [c.to_html(false), c.to_html(false)]
	var tipo := String(it.get("type", ""))
	if tipo in ["body", "head", "feet"] and f.get_slice("_", 0) in ["veste", "elmo", "stivali"] and int(f.get_slice("_", 1)) >= 2 and _armatura(tipo, int(f.get_slice("_", 1)), colori):
		return
	var m := forma(f)
	if m == null:
		return
	_pezzo(m, _materia(f if f.begins_with("gemma_") and f != "gemma_grezza" else id, f, colori), _piv, Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO))
	var alta := m.get_aabb().end.y
	var n: Array = _nodi.get(f, [alta, alta * 0.9])
	_alto = float(n[0]) * k
	_nodo = Vector3(0, float(n[1]) * k, 0)


## Corazze, elmi e stivali dal secondo grado in su: l'armatura vera, senza nessuno dentro (Antiche.posa).
func _armatura(tipo: String, g: int, colori: Array) -> bool:
	var tinta: Array[Color] = []
	for i in 3:
		tinta.append(Color(String(colori[i] if i < colori.size() else RICETTE[{"body": "veste_", "head": "elmo_", "feet": "stivali_"}[tipo] + str(g)][i][0]).get_slice("~", 0).get_slice("|", 0).get_slice("*", 0)))
	var pezzi := Antiche.posa(tipo, g, tinta)
	if pezzi.size() < 2:
		return false
	var incl := Node3D.new()
	_piv.add_child(incl)
	for i in pezzi.size() - 1:
		var mi := MeshInstance3D.new()
		mi.mesh = pezzi[i][0]
		mi.material_override = pezzi[i][1]
		mi.position = pezzi[-1][0]
		incl.add_child(mi)
	var grande: Vector3 = pezzi[-1][1]
	var k: float = {"body": 0.62, "head": 0.95, "feet": 0.72}[tipo]
	incl.scale = Vector3.ONE * k
	_alto = grande.y * k
	_nodo = Vector3(0, _alto * 0.85, 0)
	_lustra(incl)
	return true


## Un copricapo unico, posato com'è: la campana sulla bocca, il cappello sulla falda, la maschera che guarda in su.
func _copricapo() -> void:
	var incl := Node3D.new()
	_piv.add_child(incl)
	var alto: float = Unici.posato(id, incl)
	_alto = alto
	_nodo = Vector3(0, alto * 0.9, 0)


# ------------------------------------------------------------------ le armi: quelle che si hanno in mano, piantate per terra
func _arma(wt: String, g: int) -> void:
	var incl := Node3D.new()
	_piv.add_child(incl)
	_in_piedi = true
	var cima := Vector3.INF                  # dove si annoda il filo, se non è in fondo al manico
	var alta := 0.95
	var giu := 0.10
	match wt:
		"daggers":
			for s in [-1.0, 1.0]:
				var p := Node3D.new()
				incl.add_child(p)
				p.position = Vector3(s * 0.10, 0, 0)
				p.rotation = Vector3(PI, 0, s * 0.3)
				Forme.pugnale(p, g, s)
			alta = 0.52
			giu = 0.07
		"bow":
			var p := Node3D.new()
			incl.add_child(p)
			var punte: Array = Forme.arco(p, g)
			var a: Vector3 = punte[0]
			var b: Vector3 = punte[1]
			var corda := Forme.cil(0.006, 0.006, a.distance_to(b), (a + b) * 0.5, Forme.opaco(Color(0.95, 0.93, 0.85)), p)
			corda.basis = Basis(Quaternion(Vector3.UP, (a - b).normalized()))
			p.rotation = Vector3(0.0, -PI / 2.0, 0.22)
			cima = p.basis * (a if a.y > b.y else b)
			alta = 1.05
			giu = 0.06
		"scythe":
			var p := Node3D.new()
			incl.add_child(p)
			Forme.falce(p, g, 1.14)
			p.rotation = Vector3(0.0, 0.0, 0.14)
			alta = 1.25
		"staff":
			var p := Node3D.new()
			incl.add_child(p)
			Forme.bastone(p, g, 1.14)
			p.rotation.z = 0.16
			alta = 1.22
		_:
			var p := Node3D.new()
			incl.add_child(p)
			Forme.spada(p, g)
			p.rotation = Vector3(PI, 0, 0.16)
	var rq := _riquadro(incl, Transform3D.IDENTITY)
	if rq[0]:
		var bb: AABB = rq[1]
		var k := (alta + giu) / maxf(bb.size.y, 0.01) if alta > 0.0 else 0.5 / maxf(maxf(bb.size.x, bb.size.z), 0.01)
		var c := bb.get_center()
		incl.scale = Vector3.ONE * k
		incl.position = Vector3(-c.x, -bb.position.y, -c.z) * k - Vector3(0, giu, 0)
		_alto = bb.size.y * k - giu
		_nodo = Vector3(0, _alto * 0.55, 0)
		if cima != Vector3.INF:
			_nodo = incl.transform * cima
		elif incl.get_child_count() == 1:
			# legato in cima all'elsa (o al manico), che pende da una parte
			var asse: Vector3 = (incl.get_child(0) as Node3D).basis.y
			_nodo = Vector3(asse.x / asse.y, 0, asse.z / asse.y) * bb.size.y * k * 0.45 + Vector3(0, _alto * 0.94, 0)
	_lustra(incl)


## Il luccichio passa anche sull'acciaio: un velo sopra la materia di armi e armature.
func _lustra(incl: Node3D) -> void:
	if not _mat_luccichio.has(rar):
		var m := ShaderMaterial.new()
		m.shader = SH_LUCCICHIO
		m.set_shader_parameter("raro", Color(LUCI[rar]))
		m.set_shader_parameter("spinta", [0.8, 0.9, 1.0, 1.15, 1.3][rar])
		_mat_luccichio[rar] = m
	for mi: MeshInstance3D in incl.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 70.0
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			mi.material_overlay = _mat_luccichio[rar]


## Riquadro di tutto quello che sta sotto `n`, nel suo spazio.
static func _riquadro(n: Node3D, t: Transform3D) -> Array:
	var ok := false
	var r := AABB()
	for c in n.get_children():
		if not (c is Node3D):
			continue
		var tc: Transform3D = t * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var a: AABB = tc * (c as MeshInstance3D).mesh.get_aabb()
			r = a if not ok else r.merge(a)
			ok = true
		var sub := _riquadro(c, tc)
		if sub[0]:
			r = sub[1] if not ok else r.merge(sub[1])
			ok = true
	return [ok, r]


# ------------------------------------------------------------------ la lanterna
func _appendi() -> void:
	if rar <= 0:
		return
	var l: Array = LANTERNE[rar]
	if _mat_lanterna == null:
		_mat_lanterna = ShaderMaterial.new()
		_mat_lanterna.shader = SH_LANTERNA
	_filo = maxf(0.34, float(l[0]) - _nodo.y) / float(l[1])
	_lanterna = MeshInstance3D.new()
	_lanterna.mesh = forma("lanterna_%d" % rar)
	_lanterna.material_override = _mat_lanterna
	_lanterna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lanterna.scale = Vector3.ONE * float(l[1])
	_lanterna.position = _nodo
	_lanterna.visibility_range_end = 110.0
	_lanterna.custom_aabb = AABB(Vector3(-0.5, -0.3, -0.5), Vector3(1.0, 2.6, 1.0))         # il filo e il corpo li alza lo shader
	_lanterna.set_instance_shader_parameter("colore", Color(LUCI[rar]))
	add_child(_lanterna)
	if float(l[2]) > 0.0:
		_luce = Edifici.luce_notte(_nodo + Vector3(0, _filo * float(l[1]) + 0.12, 0), Color(LUCI[rar]), float(l[2]), float(l[3]), self)
		_luce.shadow_enabled = false


## Che rumore fa quando tocca terra: il nome della famiglia, la versione la sceglie `Suoni`.
func suono() -> String:
	var tipo := String(Dati.ITEMS.get(id, {}).get("type", ""))
	if tipo == "weapon":
		return "pugnale_pianta" if _in_piedi else "su_metallo"
	var f := String(_che_cosa(id, Dati.ITEMS.get(id, {}))[0])
	if f in ["veste_1", "stivali_1", "stivali_2", "stivali_3", "stivali_4", "pelle", "benda", "vello", "sacchetto", "pelle_serpe", "fungo", "rotolo", "tomo", "elmo_1"]:
		return "su_molle"
	if f in ["zucca", "canna", "scalpello", "zanna"]:
		return "su_legno"
	if f.begins_with("elmo_") or f.begins_with("veste_") or f in ["chiave", "corona", "diadema", "maschera", "specchio", "scheggia", "castone", "monete"]:
		return "su_metallo"
	return "su_pietra"


## Dove si scrive il nome: appena sotto la lanterna, come un biglietto appeso; senza lanterna, sopra la cosa.
func cartello() -> float:
	if _lanterna == null:
		return maxf(0.62, _alto + 0.22)
	return _lanterna.position.y + _filo * _lanterna.scale.x * _tesa()


func appesa() -> bool:
	return _lanterna != null


func _tesa() -> float:
	return clampf(_aperta * 1.35, 0.12, 1.0)


func _mostra() -> void:
	if _lanterna == null:
		return
	var t := _aperta - 1.0
	var apre := clampf(1.0 + 2.2 * t * t * t + 1.2 * t * t, 0.0, 1.12) if _aperta < 1.0 else 1.0      # si apre di scatto e si assesta
	var viva := 0.22 if _chiusa_per > 0.0 else clampf(_aperta * 1.6 - 0.6, 0.0, 1.0)
	_lanterna.set_instance_shader_parameter("stato", Vector4(_filo * _tesa(), apre, _fase, viva))
	_lanterna.visible = _volo >= 1.0 and _attesa <= 0.0
	if _luce != null:
		_luce.visible = _lanterna.visible and viva > 0.3


# ------------------------------------------------------------------ cadere, posarsi
func _ready() -> void:
	adagia.call_deferred()


## Posata: il davanti verso chi guarda (più o meno), e il piede sul pendio.
func adagia() -> void:
	if not is_inside_tree():
		return
	var p := global_position
	var verso := _fase * TAU
	var cam := get_viewport().get_camera_3d()
	if cam != null and Vector2(cam.global_position.x - p.x, cam.global_position.z - p.z).length() > 0.5:
		verso = atan2(cam.global_position.x - p.x, cam.global_position.z - p.z) + (_fase - 0.5) * 1.3
	var su := Vector3.UP
	if not _in_piedi:
		su = Vector3(Dati.altezza(p.x - 0.3, p.z) - Dati.altezza(p.x + 0.3, p.z), 0.6, Dati.altezza(p.x, p.z - 0.3) - Dati.altezza(p.x, p.z + 0.3)).normalized()
	_posa = global_basis.orthonormalized().inverse() * Basis(Quaternion(Vector3.UP, su)) * Basis(Vector3.UP, verso)
	if _volo >= 1.0 and _attesa <= 0.0:
		_piv.basis = _posa
	if _lanterna != null:
		var s := _posa * _nodo - _lanterna.position
		_lanterna.position += s
		if _luce != null:
			_luce.position += s


func salta(da: Vector3, fra: float) -> void:
	adagia()
	_da = to_local(da)
	_attesa = maxf(fra, 0.001)
	_volo = 0.0
	_rimbalzo = 0.0
	_aperta = 0.0
	_piv.visible = false
	_mostra()
	set_process(true)


## È di un altro per `secondi`: la lanterna resta piegata, bassa e quasi spenta.
func riservato(secondi: float) -> void:
	_chiusa_per = secondi
	_aperta = 0.0
	_mostra()
	set_process(true)


func _process(dt: float) -> void:
	if _attesa > 0.0:
		_attesa -= dt
		_piv.visible = _attesa <= 0.0
		return
	if _volo < 1.0:
		_volo = minf(1.0, _volo + dt / VOLO)
		var t := _volo
		_piv.position = _da.lerp(Vector3.ZERO, t) + Vector3(0, (1.15 + 0.3 * _fase) * 4.0 * t * (1.0 - t), 0)
		_piv.basis = _posa * Basis(Vector3(0.9, 0.15, 0.4 * (_fase - 0.5)).normalized(), (1.0 - t) * TAU * 1.25)
		if _volo >= 1.0:
			_piv.position = Vector3.ZERO
			if toccata.is_valid():
				toccata.call()
		return
	if _rimbalzo < 1.0:
		_rimbalzo = minf(1.0, _rimbalzo + dt / (0.16 if _in_piedi else 0.30))
		var q := _rimbalzo
		if _in_piedi:
			_piv.basis = _posa * Basis(Vector3.BACK, sin(q * PI * 3.0) * 0.10 * (1.0 - q))          # si è piantata: trema
		else:
			_piv.position.y = 0.13 * sin(PI * q)
			_piv.basis = _posa * Basis(Vector3.RIGHT, sin(PI * q) * 0.22 * (1.0 - q))
		if _rimbalzo >= 1.0:
			_piv.position = Vector3.ZERO
			_piv.basis = _posa
			_mostra()
		return
	if _chiusa_per > 0.0:
		_chiusa_per -= dt
		if _chiusa_per > 0.0:
			return
	if _aperta < 1.0 and rar > 0:
		_aperta = minf(1.0, _aperta + dt / APRE)
		_mostra()
		return
	set_process(false)


# ------------------------------------------------------------------ raccolto
## `padre`: chi tiene i pezzi mentre se ne vanno (l'entità sta per sparire). Senza nessuno che lo prende è scaduto, e si rimpicciolisce.
func preso(chi: Node3D, padre: Node3D) -> void:
	if not is_inside_tree() or padre == null:
		return
	var qui := _piv.global_transform
	remove_child(_piv)
	padre.add_child(_piv)
	_piv.global_transform = qui
	var cosa := _piv
	var t := cosa.create_tween()
	if chi != null:
		var alto := Vector3(0, 1.1, 0)
		if chi is Entita:
			alto = (chi as Entita).petto() - chi.global_position
		var chi_id := chi.get_instance_id()
		var ultimo := [chi.global_position + alto]
		t.tween_method(func(q: float) -> void:
			var c := instance_from_id(chi_id) as Node3D
			if c != null and c.is_inside_tree():
				ultimo[0] = c.global_position + alto
			var k := q * q * (3.0 - 2.0 * q)
			cosa.global_position = qui.origin.lerp(ultimo[0], k) + Vector3(0, 0.55 * sin(PI * q), 0)
			cosa.basis = qui.basis * Basis(Vector3.UP, q * 5.0) * Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.22, k)), 0.0, 1.0, 0.34)
	else:
		t.tween_property(cosa, "scale", qui.basis.get_scale() * 0.02, 0.3)
	t.tween_callback(cosa.queue_free)
	if _lanterna == null or not _lanterna.visible:
		return
	var dov_e := _lanterna.global_transform
	remove_child(_lanterna)
	padre.add_child(_lanterna)
	_lanterna.global_transform = dov_e
	var l := _lanterna
	var fase := _fase
	var luce := _luce
	if luce != null:
		var dove_luce := luce.global_position
		remove_child(luce)
		l.add_child(luce)
		luce.global_position = dove_luce
	_lanterna = null
	_luce = null
	if chi == null or _in_cielo >= 14:
		var s := l.create_tween()
		s.tween_property(l, "scale", Vector3.ONE * 0.02, 0.35)
		s.tween_callback(l.queue_free)
		return
	# il filo si è sciolto: la lanterna se ne va su, piano e poi più svelta, portata dal vento; in alto è un lumino, e si spegne
	_in_cielo += 1
	l.tree_exited.connect(func() -> void: _in_cielo -= 1)
	var filo := _filo * _tesa()
	var resta := minf(filo, 0.24)
	var base := dov_e.origin + Vector3(0, (filo - resta) * dov_e.basis.get_scale().y, 0)
	var dura := 5.0 if rar < 3 else 7.5
	var quota := 15.0 if rar < 3 else 27.0
	var via := Vector2.from_angle(0.9 + (fase - 0.5) * 0.8) * quota * 0.30
	var grande := dov_e.basis.get_scale().x
	l.custom_aabb = AABB(Vector3(-0.5, -0.4, -0.5), Vector3(1.0, 1.4, 1.0))
	l.visibility_range_end = 0.0
	var v := l.create_tween()
	v.tween_method(func(q: float) -> void:
		var su := q * 0.28 + q * q * 0.72
		l.global_position = base + Vector3(via.x * q * q + 0.35 * sin(q * 9.0 + fase * 6.0) * q, quota * su, via.y * q * q)
		l.scale = Vector3.ONE * grande * lerpf(1.0, 0.72, q)
		l.set_instance_shader_parameter("stato", Vector4(resta, 1.0, fase, clampf((1.0 - q) * 5.0, 0.0, 1.0))), 0.0, 1.0, dura)
	v.tween_callback(l.queue_free)
	if luce != null:
		luce.remove_from_group("luci_notte")
		var spegne := luce.create_tween()
		spegne.tween_property(luce, "light_energy", 0.0, 1.6)

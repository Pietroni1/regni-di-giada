class_name Lanterne
extends RefCounted
## Le lanterne spiritate e il mantice della Forgia: fuochi che qualcuno ha lasciato accesi troppo a lungo, e quello in cui li aveva messi. Scolpiti in tools/effetti/creature_lanterne.py, dipinti con
## creatura_antica (shader/creatura_antica_lume, _pende, _fuoco). Ogni specie è un'altra cosa (un'altra sagoma, un altro racconto) e ha un fuoco del suo colore, piccolo, dentro: di giorno si vede la carta, il
## bronzo, la pietra; di notte si vede il fuoco.
##   spirito_lanterna    la lanterna di carta che qualcuno portava in mano: il bastone spezzato c'è ancora, con la fascia di chi lo stringeva
##   lanterna_cripta     la lanterna di bronzo di un tempio sepolto: due sbarre le hanno forzate da dentro, nel fuoco c'è l'ombra di un teschio
##   lanterna_instabile  un'olla di coccio già scoppiata: la tengono insieme le catene, i punti di ferro e le preghiere. Per dieci secondi
##   eco_spirito         quello che resta di chi è caduto: mezza maschera e un lembo di sudario, che un fuoco fatuo tiene su
##   spirito_fornace     il crogiolo che nessuno ha più tolto dal fuoco: il metallo è traboccato e gli si è rappreso addosso
##   spirito_canna       la nassa di un pescatore di palude: ha preso un fuoco fatuo invece delle anguille
##   lume_senza_nome     il lume di pietra di una tomba, strappato da terra con le radici: il nome l'hanno scalpellato via
##   campana_errante     la campana dei voti di un paese finito sott'acqua, con la trave a cui era appesa e le tavolette che nessuno ha più sciolto
##   esa_anima           (figure_esattori.gd) un'anima che Nanashi si è ripresa: un sudario vuoto, strappato sul petto, col telo dei morti sul viso e al collo la tavoletta raschiata
##   mantice_forgia      (Mantice, in fondo) il mantice del fonditore: il fuoco gli è entrato dentro, e adesso respira da solo
## Gli spiriti si muovono tutti allo stesso modo (fluttuano, la fiammata, la giravolta, il lancio, la caduta: `Spirito.anima`); ognuno a seconda di quanto è pesante e di che cosa gli pende addosso.

const FILE := "creature_lanterne"
const FERRO := [Color("5a5048"), 0.8, 0.2, 0.0, 0]
const BRACE := [Color("ff5a12"), 0.0, 0.0, 0.0, 9]
const VISTA_FUOCO := 150.0          # di notte è il fuoco che si vede da lontano, prima della figura
## Per specie: le materie (nome → tipo di shader, ricetta di CreatureAntiche.materia), i pezzi (forma, materia, fa ombra?), il fuoco (orlo, cuore, [[base, alto, da dove parte], …], quanto sta dietro), il lume
## (dove, di che colore, fin dove arriva) e i suoi modi:
##   molle    quanto si stira, si schiaccia e si affloscia (1 la carta, 0 il bronzo e la pietra)      giace    a che altezza resta il suo mezzo quando è caduta su un fianco
##   gancio   quanto sopra il mezzo sta il punto attorno a cui oscilla (la campana: la corona)         spinge   di quanto il fuoco esce in avanti quando colpisce
##   scoppia  dopo quanti secondi (shared/data.js, `explode.after`)                                    vuota    quando cade non si rovescia: il telo si svuota e scende dov'è
##   china    quanto si rovescia in avanti quando colpisce (1: la bocca è in cima e sputa il fuoco; poco chi ha un volto o un tetto; -1 la campana, che arriva addosso con la bocca)
##   punta    che cosa gli arriva addosso                                                             soffia   quanto divampa la fiamma nel colpo e nel lancio (poco, se sopra ha un tetto: lo bucherebbe)
const RICETTE := {
	"spirito_lanterna": {
		"materie": {
			"carta": ["lume", {"prima": [Color("8a6a3c"), 0.0, 0.0, 0.0, 8], "seconda": [Color("5a4028"), 0.0, 0.0, 0.0, 8], "macchia": Color("0e0805"), "macchie": 0.95, "strappi": 0.55, "buchi": 0.10, "traspare": 1.7}],
			"legno": ["lume", {"prima": [Color("2e1d12"), 0.0, 0.0, 0.0, 3], "seconda": [Color("8a6a38"), 0.0, 0.0, 0.0, 3], "terza": [Color("4a423a"), 0.8, 0.2, 0.0, 0], "macchia": Color("0c0705"), "macchie": 0.5}],
			"stracci": ["pende", {"prima": [Color("7a5c48"), 0.0, 0.0, 0.0, 1], "seconda": [Color("8a6c40"), 0.0, 0.0, 0.0, 8], "macchia": Color("100a07"), "macchie": 0.5, "strappi": 0.7, "lungo": 0.5}],
			"appesi": ["pende", {"prima": [Color("7a5a2c"), 0.8, 0.2, 0.0, 0], "seconda": [Color("8a6c42"), 0.0, 0.0, 0.0, 3], "terza": [Color("241812"), 0.0, 0.0, 0.0, 1], "macchia": Color("120b07"), "macchie": 0.5}],
		},
		"pezzi": [["spirito_carta", "carta", true], ["spirito_gabbia", "legno", false], ["spirito_stracci", "stracci", false], ["spirito_appesi", "appesi", false]],
		"fuoco": [Color("c23a06"), Color("ffb850"), [[Vector3(-0.018, -0.275, 0.006), 0.56, 0.0], [Vector3(0.035, -0.280, -0.030), 0.30, 0.45]]], "lume": [Vector3(-0.01, -0.14, 0.0), Color("ff7a24"), 0.62],
		"molle": 1.0, "giace": 0.27, "spinge": 0.75,
	},
	"lanterna_cripta": {
		"materie": {
			"bronzo": ["lume", {"prima": [Color("7a5a30"), 0.8, 0.2, 0.0, 0], "seconda": FERRO, "macchia": Color("0c0a0a"), "macchie": 0.5, "rischiara": 14.0}],
			"teschio": ["lume", {"terza": [Color("54464a"), 0.0, 0.0, 0.0, 5], "contorno": 0.5}],
			"catene": ["pende", {"seconda": FERRO}],
		},
		"pezzi": [["cripta_bronzo", "bronzo", true], ["cripta_teschio", "teschio", false], ["cripta_catene", "catene", false]],
		"fuoco": [Color("341a70"), Color("8468b8"), [[Vector3(0.0, -0.315, 0.0), 0.70, 0.0], [Vector3(-0.10, -0.315, 0.02), 0.50, 0.37], [Vector3(0.11, -0.315, -0.02), 0.56, 0.71]], 0.13], "lume": [Vector3(0.0, -0.14, 0.0), Color("7c52cc"), 0.62],
		"giace": 0.34, "spinge": 1.4, "china": 0.25, "soffia": 0.15, "punta": Vector3(0.0, 0.0, 0.50),
	},
	"lanterna_instabile": {
		"materie": {
			"cocci": ["lume", {"prima": [Color("6a4630"), 0.0, 0.0, 0.0, 2], "seconda": FERRO, "terza": BRACE, "macchia": Color("120a07"), "macchie": 0.5, "rischiara": 4.0, "vene": 1.5, "cocci": 1.0}],
			"catene": ["corpo", {"prima": FERRO}],
			"carte": ["orli", {"prima": [Color("b09a6c"), 0.0, 0.0, 0.0, 8], "seconda": [Color("4a0e0a"), 0.0, 0.0, 0.0, 8], "macchia": Color("0e0805"), "macchie": 0.5, "strappi": 0.45}],
		},
		"pezzi": [["olla_cocci", "cocci", true], ["olla_catene", "catene", false], ["olla_carte", "carte", false]],
		"fuoco": [Color("d02c04"), Color("ffb040"), [[Vector3(0.0, 0.16, 0.0), 0.62, 0.0], [Vector3(-0.14, -0.02, 0.34), 0.30, 0.41], [Vector3(0.30, -0.06, 0.16), 0.24, 0.77]]], "lume": [Vector3(0.0, -0.06, 0.0), Color("ff5a12"), 0.6],
		"giace": 0.40, "spinge": 0.35, "scoppia": 10.0,
	},
	"eco_spirito": {
		"materie": {
			"maschera": ["lume", {"prima": [Color("a8966e"), 0.0, 0.0, 0.0, 7], "seconda": [Color("4a3422"), 0.0, 0.0, 0.0, 3], "macchia": Color("2c1c12"), "macchie": 0.8, "rischiara": 9.0}],
			"sudario": ["lume", {"prima": [Color("7a6e5e"), 0.0, 0.0, 0.0, 1], "macchia": Color("1a130e"), "macchie": 0.5, "strappi": 0.75, "buchi": 0.20, "traspare": 0.8}],
			"appesi": ["pende", {"prima": [Color("5a2c1a"), 0.0, 0.0, 0.0, 3], "seconda": [Color("2a211c"), 0.0, 0.0, 0.0, 1], "terza": [Color("3a1410"), 0.0, 0.0, 0.0, 1]}],
		},
		"pezzi": [["eco_maschera", "maschera", true], ["eco_sudario", "sudario", false], ["eco_appesi", "appesi", false]],
		"fuoco": [Color("1c4a62"), Color("84bcc4"), [[Vector3(0.0, -0.20, -0.06), 1.12, 0.0], [Vector3(-0.09, -0.16, -0.08), 0.70, 0.45]]], "lume": [Vector3(0.0, -0.02, -0.06), Color("5a98aa"), 0.60],
		"molle": 0.5, "giace": 0.20, "spinge": 0.9, "china": 0.30, "soffia": 0.75, "punta": Vector3(0.0, 0.05, 0.30),
	},
	"spirito_fornace": {
		"materie": {
			"ferro": ["lume", {"prima": [Color("605850"), 0.8, 0.2, 0.0, 0], "seconda": [Color("6c5542"), 0.0, 0.1, 0.0, 2], "terza": BRACE, "macchia": Color("140a06"), "macchie": 0.6, "rischiara": 9.0, "vene": 1.25}],
			"tenaglie": ["pende", {"prima": FERRO}],
		},
		"pezzi": [["fornace_corpo", "ferro", true], ["fornace_appesi", "tenaglie", false]],
		"fuoco": [Color("b82404"), Color("ffa63c"), [[Vector3(0.0, 0.09, 0.0), 0.62, 0.0], [Vector3(0.0, -0.34, 0.06), 0.44, 0.33], [Vector3(0.52, 0.20, 0.25), 0.24, 0.70]]], "lume": [Vector3(0.0, -0.16, 0.0), Color("ff6418"), 0.55],
		"giace": 0.40, "spinge": 0.8,
	},
	"spirito_canna": {
		"materie": {
			"canne": ["lume", {"prima": [Color("80703e"), 0.0, 0.0, 0.0, 3], "seconda": [Color("7a6240"), 0.0, 0.0, 0.0, 1], "terza": [Color("140f0a"), 0.0, 0.0, 0.0, 0], "macchia": Color("1e2210"), "macchie": 0.6, "rischiara": 5.0}],
			"appesi": ["pende", {"prima": [Color("a89670"), 0.0, 0.0, 0.0, 5], "seconda": [Color("8a7442"), 0.0, 0.0, 0.0, 3], "terza": [Color("2a2018"), 0.0, 0.0, 0.0, 1], "macchia": Color("1e1810"), "macchie": 0.5, "aria": 0.11}],
		},
		"pezzi": [["canna_nassa", "canne", true], ["canna_appesi", "appesi", false]],
		"fuoco": [Color("224a08"), Color("9cb02c"), [[Vector3(0.0, -0.50, 0.0), 0.74, 0.0], [Vector3(0.05, -0.16, -0.03), 0.44, 0.45]]], "lume": [Vector3(0.0, -0.12, 0.0), Color("84c02c"), 0.62],
		"molle": 0.15, "giace": 0.33, "spinge": 1.35, "soffia": 0.45, "punta": Vector3(0.0, 0.80, 0.0),
	},
	"lume_senza_nome": {
		"materie": {
			"pietra": ["lume", {"prima": [Color("706c60"), 0.0, 0.0, 0.0, 2], "seconda": [Color("3e2c1c"), 0.0, 0.0, 0.0, 2], "terza": [Color("414e1e"), 0.0, 0.0, 0.0, 6], "macchia": Color("1a1c14"), "macchie": 0.6, "rischiara": 9.0}],
			"radici": ["pende", {"prima": [Color("4e3a26"), 0.0, 0.0, 0.0, 3], "macchia": Color("140e08"), "macchie": 0.5, "aria": 0.04}],
			"fascia": ["pende", {"prima": [Color("a89c84"), 0.0, 0.0, 0.0, 1], "macchia": Color("2a2016"), "macchie": 0.5, "strappi": 0.6, "lungo": 0.4}],
		},
		"pezzi": [["lume_pietra", "pietra", true], ["lume_radici", "radici", false], ["lume_fascia", "fascia", false]],
		"fuoco": [Color("0e4a26"), Color("6cb868"), [[Vector3(0.0, 0.066, 0.0), 0.30, 0.0], [Vector3(0.045, 0.066, 0.03), 0.18, 0.45]]], "lume": [Vector3(0.0, 0.17, 0.0), Color("46c86c"), 0.40],
		"giace": 0.42, "spinge": 1.3, "china": 0.18, "soffia": 0.10, "punta": Vector3(0.0, 0.15, 0.50),
	},
	"campana_errante": {
		"materie": {
			"bronzo": ["lume", {"prima": [Color("5c6848"), 0.8, 0.2, 0.0, 0], "seconda": [Color("5a4a38"), 0.0, 0.0, 0.0, 3], "terza": [Color("6e5c40"), 0.0, 0.0, 0.0, 1], "macchia": Color("0e1612"), "macchie": 0.6, "rischiara": 18.0}],
			"voti": ["pende", {"prima": [Color("8a6c42"), 0.0, 0.0, 0.0, 3], "seconda": [Color("4e3a28"), 0.0, 0.0, 0.0, 3], "terza": [Color("1a110b"), 0.0, 0.0, 0.0, 1], "macchia": Color("120c08"), "macchie": 0.5}],
		},
		"pezzi": [["campana_bronzo", "bronzo", true], ["campana_voti", "voti", false]],
		"fuoco": [Color("8a4404"), Color("ffc860"), [[Vector3(0.0, -0.72, 0.0), 0.86, 0.0], [Vector3(0.09, -0.70, 0.04), 0.46, 0.45]]], "lume": [Vector3(0.0, -0.38, 0.0), Color("ffa030"), 0.66],
		"gancio": 0.50, "giace": 0.38, "spinge": 1.8, "china": -1.0, "soffia": 0.10, "punta": Vector3(0.0, -0.70, 0.42),
	},
	"esa_anima": {
		"materie": {
			"sudario": ["lume", {"prima": [Color("786e5c"), 0.0, 0.0, 0.0, 1], "seconda": [Color("dccfae"), 0.0, 0.0, 0.0, 1], "terza": [Color("4e3c28"), 0.0, 0.0, 0.0, 1], "macchia": Color("1a1712"), "macchie": 0.6, "strappi": 0.6, "traspare": 0.85, "rischiara": 3.5}],
			"appesi": ["pende", {"prima": [Color("8c8068"), 0.0, 0.0, 0.0, 1], "seconda": [Color("967e54"), 0.0, 0.0, 0.0, 3], "terza": [Color("42321f"), 0.0, 0.0, 0.0, 1], "macchia": Color("1a1712"), "macchie": 0.5, "strappi": 0.6, "lungo": 0.8}],
		},
		"pezzi": [["anima_sudario", "sudario", true], ["anima_appesi", "appesi", false]],
		"fuoco": [Color("0e4a2a"), Color("68b478"), [[Vector3(0.0, -0.42, 0.0), 0.72, 0.0], [Vector3(0.0, 0.20, 0.10), 0.32, 0.45]]], "lume": [Vector3(0.0, 0.12, 0.05), Color("50b46c"), 0.72],
		"molle": 1.0, "giace": 0.10, "spinge": 0.15, "vuota": true, "china": 0.28, "soffia": 0.25, "punta": Vector3(-0.20, 0.0, 0.50),
	},
}


static func ha(ty: String, modello: String) -> bool:
	return RICETTE.has(ty) or modello == "lantern"


static func crea(ty: String, sc: float) -> Personaggio:
	return Spirito.nuovo(ty if RICETTE.has(ty) else "spirito_lanterna", sc)


## La materia di un pezzo, una per specie: `corpo` cose piene, `orli` stoffa ferma, `pende` quello che dondola, `lume` quello che la fiamma rischiara da dentro (dove sta, di che colore, fin dove arriva).
static func _materia(nome: String, tipo: String, r: Dictionary, lume: Array) -> ShaderMaterial:
	var nuova := not CreatureAntiche._materie.has("lanterne:" + nome)
	var m := CreatureAntiche.materia("lanterne:" + nome, r)
	if nuova and tipo != "corpo":
		m.shader = load("res://shader/creatura_antica_%s.gdshader" % tipo)
		if tipo == "lume":
			m.set_shader_parameter("lume", lume[0])
			m.set_shader_parameter("fuoco", lume[1])
			m.set_shader_parameter("arriva", lume[2])
	return m


## Ognuna il suo respiro; e niente velo di Tenebra (il contorno rosso dei nemici, per chi gioca «sempre notte»): la carta e i teli hanno gli strappi nello shader, e lui coprirebbe anche quelli.
static func _finita(p: Mostri.Fluttuante) -> void:
	CreatureAntiche.imposta(p, "fase", fmod(p.fase / TAU, 1.0))
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("ten", true)


## Le lingue di fuoco di una figura, tutte in un disegno: [[base, quanto è alta, da dove parte], …]; `dietro`: quanto stanno dietro a quello che ci si staglia (creatura_antica_fuoco.gdshader).
static func _fuoco(nome: String, orlo: Color, cuore: Color, lingue: Array, dietro: float) -> MeshInstance3D:
	var k := "lanterne:fuoco:" + nome
	if not Mostri._mesh.has(k):
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var ind := PackedInt32Array()
		for q: Array in lingue:
			var i := v.size()
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				v.append(q[0])
				uv.append(c)
				uv2.append(Vector2(q[1], q[2]))
			ind.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = ind
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		Mostri._mesh[k] = m
		var f := ShaderMaterial.new()
		f.shader = load("res://shader/creatura_antica_fuoco.gdshader")
		f.set_shader_parameter("pose", load("res://texture/antico/fuoco.png"))
		f.set_shader_parameter("orlo", orlo)
		f.set_shader_parameter("cuore", cuore)
		f.set_shader_parameter("dietro", dietro)
		Mostri._mat[k] = f
	var mi := MeshInstance3D.new()
	mi.name = "fuoco"
	mi.mesh = Mostri._mesh[k]
	mi.material_override = Mostri._mat[k]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = (mi.mesh as ArrayMesh).get_aabb().grow(1.6)          # i fogli li apre lo shader: la scatola va detta
	mi.visibility_range_end = VISTA_FUOCO                                 # … e anche fin dove si vede: misurata sui vertici è grande zero, e `Personaggio.alleggerisci` la toglieva a trenta metri
	return mi


class Spirito:
	extends Mostri.Fluttuante
	var corpo: Node3D
	var fuoco: MeshInstance3D
	var pelli: Array[MeshInstance3D] = []        # i pezzi con la luce dentro: si accendono e si spengono col fuoco
	var appesi: Array[MeshInstance3D] = []       # quelli che dondolano
	var molle := 0.0
	var giace := 0.27
	var gancio := 0.0
	var spinge := 0.6
	var vuota := false
	var china_sua := 1.0
	var soffia := 1.0
	var tocca := Vector3(0, 0.66, 0)
	var scoppia := 0.0                           # l'olla: fra quanti secondi; più passa il tempo, più batte in fretta e si apre
	var _vive := 0.0
	var _battito := 0.0
	var _tira := Vector3.DOWN                    # il basso come lo sentono le cose appese: una molla, in ritardo su quello vero
	var _tira_v := Vector3.ZERO
	var _apre := 0.0
	var _giro := 0.0                             # quanto è girata su sé stessa adesso, e un fotogramma fa
	var _giro_prima := 0.0
	var _arde := -1.0
	var _rosso := -1.0
	var _sveglia := 0.0                          # secondi da quando ha smesso di muoversi: da sola arde bassa

	static func nuovo(ty: String, sc: float) -> Spirito:
		var r: Dictionary = RICETTE[ty]
		var p := Spirito.new()
		p.scala = sc
		p.quota = 1.45 * sc
		p.altezza = 2.25 * sc
		p.molle = float(r.get("molle", 0.0))
		p.giace = float(r.get("giace", 0.27))
		p.gancio = float(r.get("gancio", 0.0))
		p.spinge = float(r.get("spinge", 0.6))
		p.scoppia = float(r.get("scoppia", 0.0))
		p.vuota = r.has("vuota")
		p.china_sua = float(r.get("china", 1.0))
		p.soffia = float(r.get("soffia", 1.0))
		p.tocca = r.get("punta", p.tocca)
		p.perno = Node3D.new()
		p.perno.position.y = p.quota
		p.add_child(p.perno)
		p.corpo = Node3D.new()
		p.corpo.scale = Vector3.ONE * sc
		p.perno.add_child(p.corpo)
		for q: Array in r.pezzi:
			var m: Array = r.materie[q[1]]
			var mi := CreatureAntiche.metti(FILE, q[0], Lanterne._materia(ty + ":" + String(q[1]), m[0], m[1], r.lume), p.corpo, Vector3.ZERO, Vector3.ZERO, q[2])
			if m[0] == "pende":
				p.appesi.append(mi)
			else:
				p.pelli.append(mi)
		var f: Array = r.fuoco
		p.fuoco = Lanterne._fuoco(ty, f[0], f[1], f[2], float(f[3]) if f.size() > 3 else 0.0)
		p.corpo.add_child(p.fuoco)
		Lanterne._finita(p)
		p._brucia(1.0)
		return p

	func punta() -> Vector3:
		return perno.transform * (tocca * scala)

	func anima(dt: float) -> void:
		var su := sin(t * 1.9 + fase) * 0.12 * scala
		var corre := clampf(vel / 6.0, 0.0, 1.0)
		_sveglia = 0.0 if vel > 0.25 or in_gesto or absf(urto) > 0.05 else _sveglia + dt
		if morto and scoppia > 0.0:
			_salta(dt)
			return
		if morto:
			# il fuoco si strozza, e quello che resta cade: la carta si affloscia, il bronzo e la pietra rimbalzano appena
			_brucia(1.0 - fine / 0.12, clampf(1.0 - fine / 0.5, 0.0, 1.0))
			var giu := Mostri.caduta(fine, 0.5, lerpf(0.05, 0.14, molle))
			var piatta := smoothstep(0.45, 0.9, fine) * molle
			var a_terra := Transform3D(Basis.from_scale(Vector3(1.0 + 0.3 * piatta, 0.16, 1.0 + 0.3 * piatta)), Vector3(_da.origin.x, 0.20 * scala, _da.origin.z)) if vuota else Transform3D(Basis(Vector3.BACK, 1.35) * Basis.from_scale(Vector3(1.0 + 0.15 * piatta, 1.0 - 0.35 * piatta, 1.0 + 0.15 * piatta)), Vector3(_da.origin.x, giace * scala, _da.origin.z))
			perno.transform = _da.interpolate_with(a_terra, giu)
			_dondola(dt)
			return
		var alza := 0.0
		var avanza := 0.0
		var china := 0.0
		var giro := 0.0
		var stira := 1.0
		var fiato := 1.0 - 0.28 * smoothstep(2.0, 6.0, _sveglia)           # quanto arde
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
		if scoppia > 0.0:
			# dieci secondi: prima un battito ogni tanto, alla fine non si conta più, e a ogni colpo i cocci si staccano un po' di più
			_vive += dt
			var k := clampf(_vive / scoppia, 0.0, 1.0)
			_battito = fmod(_battito + dt * lerpf(0.9, 7.0, k * k), 1.0)
			var colpo := exp(-5.0 * _battito)
			pelli[0].set_instance_shader_parameter("apre", 0.05 * k * k + (0.008 + 0.045 * k) * colpo)
			fiato = 0.55 + 0.35 * k + (0.25 + 0.5 * k) * colpo
			avanza += 0.030 * k * k * sin(t * 67.0)
			alza += 0.022 * k * k * sin(t * 83.0) + 0.05 * k * colpo
			china += 0.05 * k * sin(t * 59.0)
		stira = 1.0 + (stira - 1.0) * molle
		china *= china_sua
		var gira := Basis.from_euler(Vector3(corre * 0.35 + china - urto * 0.4, giro, sin(t * 1.3 + fase) * 0.08 + urto * 0.3 * urto_lato))
		perno.basis = gira * Basis.from_scale(Vector3(1.0 / sqrt(stira), stira, 1.0 / sqrt(stira)))
		perno.position = Vector3(0, quota + su + alza * scala, (avanza - 0.12 * urto) * scala)
		if gancio > 0.0:                                                       # appesa per la corona: oscilla attorno a quella, non attorno al suo mezzo
			perno.position += Vector3(0, gancio * scala, 0) - gira * Vector3(0, gancio * scala, 0)
		_giro = giro
		var fiamma := 1.0 + (fiato - 1.0) * soffia if fiato > 1.0 else fiato
		_brucia(fiamma + 0.06 * sin(t * 9.0), fiato if molle < 0.5 else fiamma)          # il bronzo e la pietra si arrossano anche se la fiamma resta dentro; la tela diventerebbe tutta di quel colore
		_dondola(dt)

	## L'olla va in pezzi dove si trova: ogni coccio vola dalla sua parte e ricade (creatura_antica_lume.gdshader, `cocci`), le catene restano un attimo a tenere il vuoto. Il server la toglie dopo mezzo secondo.
	func _salta(dt: float) -> void:
		var s := fine * 1.2
		pelli[0].set_instance_shader_parameter("apre", 1.9 * (1.0 - exp(-5.0 * s)))
		pelli[1].visible = s < 0.10
		pelli[2].visible = s < 0.05
		_brucia(maxf(0.0, 1.7 - 9.0 * s), clampf(1.9 - 3.4 * s, 0.0, 1.9))
		perno.position.y = _da.origin.y + 1.2 * minf(s, 0.4) * scala
		_dondola(dt)

	## Quanto arde: la fiamma e la luce che passa dalla carta e dalle fessure. Spento del tutto è -0,111 (creatura_antica tiene un decimo di brace a chi dorme).
	func _brucia(fiamma: float, brace := -1.0) -> void:
		var b := fiamma if brace < 0.0 else brace
		if absf(fiamma - _arde) > 0.015 or absf(b - _rosso) > 0.015:
			_arde = fiamma
			_rosso = b
			fuoco.visible = fiamma > 0.02
			fuoco.set_instance_shader_parameter("alto", maxf(0.05, fiamma))
			for mi in pelli:
				mi.set_instance_shader_parameter("desta", clampf(b, 0.0, 1.9) * 1.111 - 0.111)
		if fuoco.visible and is_inside_tree():
			fuoco.set_instance_shader_parameter("piega", global_basis.z.normalized() * (spinge * affondo - 0.03 * vel) * scala)

	## Quello che le pende addosso la segue in ritardo: cerca il basso, resta indietro quando corre, si apre quando gira.
	func _dondola(dt: float) -> void:
		if appesi.is_empty() or _lontano or dt <= 0.0:
			return
		var d := minf(dt, 0.04)
		var giu := (perno.basis.inverse() * Vector3.DOWN).normalized()
		if morto:
			giu = giu.lerp(Vector3.DOWN, 0.85 * smoothstep(0.3, 0.5, fine))          # a terra restano distese, non passano sotto
		else:
			giu.z -= 0.09 * vel
		_tira_v += ((giu - _tira) * 60.0 - _tira_v * 5.0) * d
		_tira += _tira_v * d
		_apre = lerpf(_apre, clampf(absf(_giro - _giro_prima) / d * 0.06, 0.0, 0.9), 1.0 - exp(-d * 9.0))
		_giro_prima = _giro
		for mi in appesi:
			mi.set_instance_shader_parameter("tira", _tira)
			mi.set_instance_shader_parameter("apre", _apre)


## Il «Mantice Ardente» che Yan chiama a metà scontro (`mantice_forgia`): sta dove nasce, respira, e quando soffia sputa brace dalla bocca di ferro (verso -x). Un respiro dura 2,9 secondi: si riempie piano,
## soffia in fretta, sta un attimo vuoto. Il cuoio ha l'origine sul perno e si schiaccia in y; la tavola di sopra gira sullo stesso perno di quanto basta a restargli appoggiata.
class Mantice:
	extends Mostri.Fluttuante
	const RESPIRO := 2.9
	const PERNO := Vector3(-1.30, 0.47, 0.0)     # come in creature_lanterne.py (_PERNO, ALZA)
	const ALZA := 0.40
	const LEGNO := [Color("46331f"), 0.0, 0.0, 0.0, 3]
	const NERO := [Color("625e58"), 0.8, 0.2, 0.0, 0]
	const MATERIE := {
		"telaio": ["lume", {"prima": LEGNO, "seconda": NERO, "terza": BRACE, "macchia": Color("0c0705"), "macchie": 0.8, "fitto": 30.0, "rischiara": 6.0, "vene": 1.5}],
		"cuoio": ["lume", {"prima": [Color("70402a"), 0.0, 0.1, 0.0, 0], "seconda": [Color("8a6c48"), 0.0, 0.0, 0.0, 1], "macchia": Color("140a06"), "macchie": 0.7, "fitto": 30.0, "rischiara": 8.0, "strappi": 0.5, "traspare": 0.35}],
		"asse": ["corpo", {"prima": LEGNO, "seconda": NERO, "terza": [Color("80683e"), 0.0, 0.0, 0.0, 1], "macchia": Color("0c0705"), "macchie": 0.8, "fitto": 30.0}],
		"catena": ["pende", {"prima": LEGNO, "seconda": FERRO, "fitto": 30.0}],
	}
	var cuoio: Node3D
	var asse: Node3D
	var fuoco: MeshInstance3D
	var faville: GPUParticles3D
	var pelli: Array[MeshInstance3D] = []
	var catena: MeshInstance3D
	var _tira := Vector3.DOWN
	var _tira_v := Vector3.ZERO
	var _soffiava := false

	static func nuovo(sc: float) -> Mantice:
		var k := 1.6 * sc
		var p := Mantice.new()
		p.scala = k
		p.quota = 0.0
		p.altezza = 3.2 * sc + 0.4
		p.perno = Node3D.new()
		p.add_child(p.perno)
		var tutto := Node3D.new()
		tutto.scale = Vector3.ONE * k
		p.perno.add_child(tutto)
		p.cuoio = Node3D.new()
		p.cuoio.position = PERNO
		tutto.add_child(p.cuoio)
		p.asse = Node3D.new()
		p.asse.position = PERNO
		tutto.add_child(p.asse)
		var lume := [Vector3(-0.05, 0.60, 0.0), Color("ff5a14"), 1.25]
		for q: Array in [["telaio", tutto, lume, true], ["cuoio", p.cuoio, [lume[0] - PERNO, lume[1], lume[2]], true], ["asse", p.asse, lume, true], ["catena", p.asse, lume, false]]:
			var m: Array = MATERIE[q[0]]
			var mi := CreatureAntiche.metti(FILE, "mantice_" + String(q[0]), Lanterne._materia("mantice:" + String(q[0]), m[0], m[1], q[2]), q[1], Vector3.ZERO, Vector3.ZERO, q[3])
			if q[0] == "catena":
				p.catena = mi
			else:
				p.pelli.append(mi)
		p.fuoco = Lanterne._fuoco("mantice", Color("b82404"), Color("ffa63c"), [[Vector3(-2.53, 0.44, 0.0), 0.62, 0.0], [Vector3(-2.50, 0.46, 0.08), 0.42, 0.37], [Vector3(-2.50, 0.47, -0.08), 0.46, 0.70]], 0.0)
		tutto.add_child(p.fuoco)
		p.faville = Famiglie._sbuffo(Color(1.0, 0.42, 0.10), 20, 0.07, -2.6)
		p.faville.position = Vector3(-2.60, 0.62, 0.0)
		(p.faville.process_material as ParticleProcessMaterial).direction = Vector3(-1.0, 0.22, 0.0)
		(p.faville.process_material as ParticleProcessMaterial).spread = 20.0
		(p.faville.process_material as ParticleProcessMaterial).initial_velocity_min = 1.8
		(p.faville.process_material as ParticleProcessMaterial).initial_velocity_max = 5.0
		(p.faville.process_material as ParticleProcessMaterial).color = Color(1.0, 0.42, 0.10)
		(p.faville.draw_pass_1 as QuadMesh).material = Equip.mat_particella()
		(p.faville.draw_pass_1 as QuadMesh).size = Vector2(0.07, 0.07)
		tutto.add_child(p.faville)
		Lanterne._finita(p)
		p._respira(0.8, 0.0, 1.0)
		return p

	func punta() -> Vector3:
		return perno.transform * (Vector3(-2.56, 0.6, 0) * scala)

	## gonfio: 0 schiacciato … 1 pieno; soffia: quanto sta soffiando; brace: quanto è viva la brace.
	func _respira(gonfio: float, soffia: float, brace: float) -> void:
		var s := lerpf(0.50, 1.0, gonfio)
		cuoio.scale.y = s
		asse.rotation.z = atan(ALZA * s)
		asse.position.y = PERNO.y + 0.035 * s
		for mi in pelli:
			mi.set_instance_shader_parameter("desta", brace * (0.75 + 0.75 * soffia) * 1.111 - 0.111)
		var alto := brace * (0.42 + 0.95 * soffia)
		fuoco.visible = alto > 0.03
		fuoco.set_instance_shader_parameter("alto", alto)
		if is_inside_tree():
			fuoco.set_instance_shader_parameter("piega", -global_basis.x.normalized() * (0.10 + 0.95 * soffia) * scala)

	func anima(dt: float) -> void:
		var prima := asse.rotation.z
		if morto:
			# l'ultimo fiato: il peso lo schiaccia, la brace soffoca, il telaio si siede da una parte
			var giu := Mostri.caduta(fine, 0.40, 0.16)
			var s0 := 1.0 - giu * 1.25
			_respira(maxf(-0.62, s0), 1.0 - smoothstep(0.05, 0.45, fine), 1.0 - smoothstep(0.25, 0.8, fine))
			perno.transform = _da.interpolate_with(Transform3D(Basis(Vector3.BACK, -0.055) * Basis(Vector3.RIGHT, 0.06), Vector3(0.0, -0.05 * scala, 0.0)), Mostri.caduta(fine, 0.55, 0.1))
		else:
			var f := fposmod(t / RESPIRO + fase / TAU, 1.0)
			var gonfio := smoothstep(0.0, 0.62, f) * (1.0 - smoothstep(0.66, 0.82, f))
			var soffia := smoothstep(0.65, 0.71, f) * (1.0 - smoothstep(0.80, 0.94, f))
			_respira(gonfio, soffia, 1.0)
			# soffiando rincula contro il telaio; colpito scricchiola e si riprende
			perno.position = Vector3(0.045 * soffia, 0.0, 0.0) * scala
			perno.rotation = Vector3(0.045 * urto * urto_lato, 0.0, 0.012 * sin(t * 31.0) * soffia - 0.05 * urto)
			if soffia > 0.3 and not _soffiava and not _lontano and is_inside_tree():
				faville.restart()
			_soffiava = soffia > 0.3
		if _lontano or dt <= 0.0:
			return
		var d := minf(dt, 0.04)
		var basso := (asse.basis.inverse() * Vector3.DOWN).normalized()
		_tira_v += ((basso - _tira) * 60.0 - _tira_v * 4.0) * d + (asse.basis.inverse() * Vector3.RIGHT) * (asse.rotation.z - prima) * 3.0
		_tira += _tira_v * d
		catena.set_instance_shader_parameter("tira", _tira)

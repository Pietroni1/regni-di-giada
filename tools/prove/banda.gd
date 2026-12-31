extends Node
# Il filo stretto letto dal client vero (rete.gd, `_srotola`), senza disegnare: ci si registra, si entra, si va in mezzo ai mostri e si ascolta. Lo lancia tools/prove/banda.sh.
var bene := 0
var male := 0
var tipi: Dictionary = {}
var ultimo: Dictionary = {}
var visti: Dictionary = {}
var fuori := 0
var mosse := 0


func ok(cosa: String, vero: bool, dettaglio = "") -> void:
	if vero:
		bene += 1
	else:
		male += 1
	print("  ok   " if vero else "  NO   ", cosa, "   ", dettaglio)


func _arriva(m: Dictionary) -> void:
	tipi[m.t] = int(tipi.get(m.t, 0)) + 1
	ultimo[m.t] = m
	if m.t == "v":
		for e in m.a:
			visti[int(e.id)] = true
		for u in m.u:
			mosse += 1
			if not visti.has(int(u[0])):
				fuori += 1


func aspetta(t: String, secondi := 8.0) -> Dictionary:
	ultimo.erase(t)
	var fino := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not ultimo.has(t) and Time.get_ticks_msec() < fino:
		await get_tree().process_frame
	return ultimo.get(t, {})


func _ready() -> void:
	var porta := "4196"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--porta="):
			porta = a.trim_prefix("--porta=")
	Rete.messaggio.connect(_arriva)
	Rete.connetti("localhost:" + porta)
	await Rete.aperta
	Rete.manda({"t": "register", "user": "stretto", "pass": "prova1"})
	await aspetta("chars")
	ok("dopo l'accesso il client legge i pacchi", Rete._filo != null)
	Rete.manda({"t": "create", "name": "Stretto", "cls": "lama", "kd": "fenice", "sex": "f"})
	var c := await aspetta("chars")
	Rete.manda({"t": "play", "id": c.list[0].id})
	await aspetta("enter")
	ok("si entra nel mondo", tipi.has("enter"))
	Rete.manda({"t": "chat", "m": "/tp -200 -168"})
	Rete.manda({"t": "chat", "m": "/spawn lupo 12 14"})
	await get_tree().create_timer(4.0).timeout
	ok("arrivano le notizie dieci volte al secondo", int(tipi.get("v", 0)) > 30, "%d giri, %d movimenti, %d visti" % [int(tipi.get("v", 0)), mosse, visti.size()])
	ok("in ordine: nessuno si muove prima di essere comparso", fuori == 0 and visti.size() > 10)
	ok("e quello che resta a metà si completa", Rete._avanzo.is_empty(), "%d byte in sospeso" % Rete._avanzo.size())
	ok("le frasi coi tasti si leggono", tipi.has("sys"), String((ultimo.get("sys", {}) as Dictionary).get("m", "")).left(80))
	print("ESITO: %d bene, %d no" % [bene, male])
	get_tree().quit()

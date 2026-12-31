class_name AlPasso
extends Node
## L'orologio a passo (`--passo=porta`, solo per le prove): prima di ogni fotogramma chiede al server di prova di mandare avanti il mondo di quanto dura quel
## fotogramma, e aspetta che l'abbia fatto. Così filmati e foto in combattimento sono giusti anche se ogni immagine costa secondi: chi disegna e chi
## combatte non si perdono mai. Il server dev'essere partito con PASSO=1 (tools/banco/server.sh, tools/sim/orologio.mjs).

static var ora := -1.0                                # il tempo del gioco in millisecondi: ricariche e barre contano su questo (Gioco.ora); -1 = va l'orologio vero
var _filo := PacketPeerUDP.new()
var _muto := 0


func _init(porta: int) -> void:
	name = "AlPasso"
	process_priority = -1000                       # prima di Rete, che poi legge quello che il server ha appena mandato
	process_mode = Node.PROCESS_MODE_ALWAYS
	_filo.connect_to_host("127.0.0.1", porta)
	ora = float(Time.get_ticks_msec())


func _process(dt: float) -> void:
	var ms := dt * 1000.0 / maxf(Engine.time_scale, 0.001)          # (il fermo sul colpo rallenta il client, non il server)
	ora += ms
	_filo.put_packet(("avanti %.3f" % ms).to_utf8_buffer())
	var fino := Time.get_ticks_msec() + 3000
	while _filo.get_available_packet_count() == 0 and Time.get_ticks_msec() < fino:
		OS.delay_usec(150)
	if _filo.get_available_packet_count() == 0:
		_muto += 1
		if _muto > 3:
			push_error("orologio a passo: il server non risponde (va avviato con PASSO=1)")
			queue_free()
		return
	_muto = 0
	while _filo.get_available_packet_count() > 0:
		_filo.get_packet()


func _exit_tree() -> void:
	_filo.put_packet("basta".to_utf8_buffer())

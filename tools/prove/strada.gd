extends Node
# La freccia delle missioni letta dal client (`Dati.strada`): deve dire quello che dice il server, coppia per coppia. La lancia tools/prove/strada.sh, che scrive il file.
func _ready() -> void:
	var dove := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--coppie="):
			dove = a.trim_prefix("--coppie=")
	var tutte: Array = JSON.parse_string(FileAccess.get_file_as_string(dove))
	var male := 0
	for q in tutte:
		var r: Array = Dati.strada(Vector2(q[0], q[1]), Vector2(q[2], q[3]))
		if absf(float(r[0]) - float(q[4])) > 0.02 or (r[1] as Vector2).distance_to(Vector2(q[5], q[6])) > 0.02:
			male += 1
			if male < 4:
				print("  diverso: ", q, " ", r)
	print("  %s il client dice la stessa strada del server  — %d coppie, diverse %d" % ["ok " if male == 0 else "NO ", tutte.size(), male])
	print("ESITO: %d bene, %d no" % [1 if male == 0 else 0, 0 if male == 0 else 1])
	get_tree().quit()

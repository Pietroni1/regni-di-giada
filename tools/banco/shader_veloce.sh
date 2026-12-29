#!/bin/bash
# Legge gli shader senza scheda video e senza finestre (~5 s): il disegnatore finto di Godot 4.4 li analizza e scrive gli errori di scrittura. Non dice se la scheda vera li accetta né come vengono:
# per quello c'è shader.sh (o una scena). Alla fine ne prova uno rotto apposta: se quello non dà errore, il controllo non sta funzionando.
#   shader_veloce.sh                       quelli cambiati o nuovi rispetto all'ultimo commit
#   shader_veloce.sh corteo segno_elmo     quelli detti (nomi dentro godot/shader)
source "$(dirname "$0")/comune.sh"
elenco=()
if [ $# -gt 0 ]; then for f in "$@"; do elenco+=("res://shader/$(basename "$f" .gdshader).gdshader"); done
else mapfile -t elenco < <(git -C "$RADICE" status --porcelain -- godot/shader | awk '{print $NF}' | grep '\.gdshader$' | sed 's#^godot/#res://#'); fi
[ ${#elenco[@]} -eq 0 ] && { echo "nessuno shader cambiato"; exit; }
esito=$(cd "$RADICE/godot" && timeout 60 "$GODOT" --headless --path . --script ../tools/banco/shader_veloce.gd -- "${elenco[@]}" 2>&1)
echo "$esito" | grep -E "^== |SHADER ERROR|^E +[0-9]+->" | grep -B 3 "SHADER ERROR" | grep -v "^--"
rotti=$(echo "$esito" | grep -c "SHADER ERROR")
[ "$rotti" -ge 1 ] || { echo "il controllo non funziona: nemmeno lo shader rotto apposta dà errore"; exit 2; }
echo "${#elenco[@]} letti, $((rotti - 1)) errori"; [ "$rotti" -eq 1 ]

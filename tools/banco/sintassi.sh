#!/bin/bash
# Controlla che gli script Godot si leggano, senza aprire il gioco (~3 s in tutto). Da lanciare SUBITO dopo aver toccato uno
# script: un errore in un file comune (mostri.gd, personaggio.gd…) rompe anche le prove di chi sta lavorando accanto.
#   sintassi.sh                      quelli cambiati o nuovi rispetto all'ultimo commit
#   sintassi.sh mostri.gd capi.gd    quelli detti (nomi dentro godot/script, o percorsi)
source "$(dirname "$0")/comune.sh"
elenco=()
if [ $# -gt 0 ]; then for f in "$@"; do case $f in */*) elenco+=("$(realpath "$f")") ;; *) elenco+=("res://script/$f") ;; esac; done
else mapfile -t elenco < <(git -C "$RADICE" status --porcelain -- godot/script | awk '{print $NF}' | grep '\.gd$' | sed 's#^godot/#res://#'); fi
[ ${#elenco[@]} -eq 0 ] && { echo "nessuno script cambiato"; exit; }
esito=$(cd "$RADICE/godot" && timeout 100 "$GODOT" --headless --path . "$RADICE/tools/banco/sintassi.tscn" -- "${elenco[@]}" 2>&1)
# prima gli errori veri; quelli che spesso sono solo la conseguenza di un altro file rotto si mostrano se non c'è altro
errori=$(echo "$esito" | grep -A 1 "Parse Error\|Compile Error" | grep -v "^--" | paste - - | sed 's/ *at: GDScript::reload//; s/SCRIPT ERROR: //' | sort -u)
veri=$(echo "$errori" | grep -v "depended scripts\|Could not resolve class\|Cannot infer the type")
echo "${veri:-$errori}" | grep -v "^$" | head -12
echo "$esito" | grep "^ROTTO"
n=$(echo "$esito" | grep -c "^LETTO"); echo "$n di ${#elenco[@]} si leggono"
# un errore in un file non in elenco (una classe figlia che aveva già quel nome) vale come gli altri
altri=$(echo "$veri" | grep -c "Parse Error\|Compile Error"); [ "$n" -eq "${#elenco[@]}" ] && [ "$altri" -gt 0 ] && echo "ATTENZIONE: si rompe un altro script (vedi sopra)"
[ "$n" -eq "${#elenco[@]}" ] && [ "$altri" -eq 0 ]

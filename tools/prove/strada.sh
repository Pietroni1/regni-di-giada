#!/bin/bash
# La freccia delle missioni, dalle due parti: strada.mjs (senza server) e lo stesso conto rifatto dal client. Dieci secondi.
#   tools/prove/strada.sh       (vuole Godot: tools/banco/prepara.sh)
source "$(dirname "$0")/../banco/comune.sh"
f="$(mktemp)"; reg="$BANCO/registri/prova_strada.log"
node "$RADICE/tools/prove/strada.mjs" "--coppie=$f"; uno=$?
posto 1; progetto -s
( for g in "${presi[@]}"; do exec {g}>&-; done; exec 8>&-
  exec timeout "${T:-60}" "$GODOT" --headless --path "$RADICE/godot" -s "$RADICE/tools/banco/lancia.gd" -- "--corpo=$RADICE/tools/prove/strada.gd" "--coppie=$f" ) > "$reg" 2>&1
rm -f "$f"
grep "^  ok \|^  NO \|^  diverso\|^ESITO" "$reg"; errori "$reg"
[ $uno -eq 0 ] && grep -q "^ESITO: [0-9]* bene, 0 no" "$reg"

#!/bin/bash
# Le schermate d'ingresso (accesso, scelta, creazione) provate senza disegnare niente e senza server: un centinaio di verifiche su
# segnali, tastiera, errori e suoni, in mezzo minuto. Impostazioni a parte: la prova le cambia e le salva.
#   tools/prove/accesso.sh          (vuole Godot: tools/banco/prepara.sh)
source "$(dirname "$0")/../banco/comune.sh"
casa="$(mktemp -d)"; reg="$BANCO/registri/prova_accesso.log"
posto 2; progetto -s
( for f in "${presi[@]}"; do exec {f}>&-; done; exec 8>&-
  XDG_DATA_HOME="$casa" exec timeout "${T:-180}" "$GODOT" --headless --path "$RADICE/godot" --fixed-fps 30 -s "$RADICE/tools/banco/lancia.gd" -- "--corpo=$RADICE/tools/prove/accesso.gd" ) > "$reg" 2>&1
rm -rf "$casa"
grep "^  NO \|^ESITO" "$reg"; errori "$reg"
grep -q "^ESITO: [0-9]* bene, 0 no" "$reg"

#!/bin/bash
# Importa nel progetto Godot i file nuovi o cambiati (.glb, immagini, font, classi `class_name`): due giri, perché al primo
# le classi nuove non sono ancora in elenco. Aspetta che le foto in corso finiscano. Stampa solo gli errori e «importato».
source "$(dirname "$0")/comune.sh"
progetto -x
reg="$BANCO/registri/importa.log"
for _ in 1 2; do "$GODOT" --headless --path "$RADICE/godot" --import > "$reg" 2>&1 8>&-; done
errori "$reg" 20
echo importato

#!/bin/bash
# Il filo stretto, dalle due parti: prima il server da solo (banda.mjs), poi il client vero senza schermo che si collega, entra e legge i pacchi (banda.gd). Mezzo minuto.
#   tools/prove/banda.sh [porta]        (vuole Godot: tools/banco/prepara.sh)
source "$(dirname "$0")/../banco/comune.sh"
porta=${1:-4196}; casa="$(mktemp -d)"; reg="$BANCO/registri/prova_banda.log"
node "$RADICE/tools/prove/banda.mjs" "$porta"; uno=$?
SRV_ENV="GM_ACCOUNTS=stretto" "$RADICE/tools/banco/server.sh" "$porta" > /dev/null
posto 2; progetto -s
( for f in "${presi[@]}"; do exec {f}>&-; done; exec 8>&-
  XDG_DATA_HOME="$casa" exec timeout "${T:-90}" "$GODOT" --headless --path "$RADICE/godot" -s "$RADICE/tools/banco/lancia.gd" -- "--corpo=$RADICE/tools/prove/banda.gd" "--porta=$porta" ) > "$reg" 2>&1
"$RADICE/tools/banco/server.sh" "$porta" spegni > /dev/null
rm -rf "$casa"
grep "^  ok \|^  NO \|^ESITO" "$reg"; errori "$reg"
[ $uno -eq 0 ] && grep -q "^ESITO: [0-9]* bene, 0 no" "$reg"

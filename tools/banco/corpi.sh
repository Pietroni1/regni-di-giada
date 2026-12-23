#!/bin/bash
# Ricostruisce i due corpi dei personaggi (tools/blender/importa_eroi.py) in due processi insieme, ~50 s, in una cartella di
# prova; se riescono tutti e due li mette in client/assets/modelli, aggiorna indice.json, i dati di Godot e l'importazione.
# L'ultima riga è «pronti» oppure «NON riuscito».
source "$(dirname "$0")/comune.sh"
cd "$RADICE" || exit 1
posto corpi 1
N="$BANCO/corpi"; rm -rf "${N:?}"; mkdir -p "$N/base_uomo" "$N/base_donna"
for c in base_uomo base_donna; do ( SOLO_CORPO=$c python3 tools/blender/importa_eroi.py -- modelli/eroi "$N/$c" > "$N/$c.log" 2>&1 ) & done; wait
for c in base_uomo base_donna; do
  if grep -q Traceback "$N/$c.log" || [ ! -s "$N/$c/$c.glb" ]; then grep -A 14 Traceback "$N/$c.log" | tail -6 | cut -c1-220; echo "$c: NON riuscito"; exit 1; fi
  echo "$c: $(stat -c %s "$N/$c/$c.glb" | awk '{printf "%.1f MB", $1/1000000}')"
done
cp "$N/base_uomo/base_uomo.glb" "$N/base_donna/base_donna.glb" client/assets/modelli/
python3 tools/banco/indice.py
npm run godot:dati 2>&1 | tail -1 | cut -c1-80
"$GODOT" --headless --path godot --import > "$BANCO/registri/importa.log" 2>&1 9>&-
errori "$BANCO/registri/importa.log"
echo pronti

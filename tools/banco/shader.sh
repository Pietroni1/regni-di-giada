#!/bin/bash
# Compila gli shader su una figura vera (Vulkan software, ~5 s in tutto, poca memoria: non fa la fila). Da lanciare SUBITO dopo
# aver toccato uno shader: senza scheda video `--headless` non li compila, e l'errore si scopriva a metà di una ripresa.
#   shader.sh                              quelli cambiati o nuovi rispetto all'ultimo commit (se cambia un .gdshaderinc, tutti)
#   shader.sh terreno.gdshader stoffa      quelli detti (nomi dentro godot/shader)
source "$(dirname "$0")/comune.sh"
elenco=()
if [ $# -gt 0 ]; then for f in "$@"; do f=$(basename "$f" .gdshader); elenco+=("res://shader/$f.gdshader"); done
else
  cambiati=$(git -C "$RADICE" status --porcelain -- godot/shader | awk '{print $NF}')
  if grep -q '\.gdshaderinc$' <<< "$cambiati"; then mapfile -t elenco < <(cd "$RADICE/godot" && ls shader/*.gdshader | sed 's#^#res://#')
  else mapfile -t elenco < <(grep '\.gdshader$' <<< "$cambiati" | sed 's#^godot/#res://#'); fi
fi
[ ${#elenco[@]} -eq 0 ] && { echo "nessuno shader cambiato"; exit; }
esito=$(timeout 150 xvfb-run -a -s "-screen 0 320x180x24" "$GODOT" --rendering-driver vulkan --path "$RADICE/godot" --resolution 320x180 "$RADICE/tools/banco/shader.tscn" -- "${elenco[@]}" 2>&1)
echo "$esito" | grep "SHADER ERROR" -A 2 | grep -v "^--" | paste - - - | sed 's/  */ /g' | sort -u | head -12
rotti=$(echo "$esito" | grep -c "^SHADER ERROR"); n=$(echo "$esito" | grep -c "^PROVATO")
echo "$n di ${#elenco[@]} provati, $rotti errori"
[ "$n" -eq "${#elenco[@]}" ] && [ "$rotti" -eq 0 ]

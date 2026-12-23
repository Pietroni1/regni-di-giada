#!/bin/bash
# Un albero di lavoro tutto per un agente: una copia del progetto (git worktree) in cui può cambiare qualunque file senza disturbare gli
# altri né aspettare le loro importazioni. Parte dall'ultimo commit, con la roba che git non tiene (cache di Godot, node_modules).
#   albero.sh nome              lo crea (o lo ritrova) in $ALBERI/nome e ne scrive il percorso
#   albero.sh nome differenze   che cosa è cambiato rispetto al commit da cui è partito (anche i file nuovi), come `git diff`
#   albero.sh nome prendi       porta quelle differenze nell'albero principale, unendole a quello che intanto è cambiato (git apply --3way)
#   albero.sh nome via          lo toglie (solo dopo averne preso le differenze)
# ALBERI = dove stanno (predefinita $BANCO/alberi). Li crea e li prende la sessione principale: gli agenti ci lavorano e basta.
CASA_MADRE="$(cd "$(dirname "$0")/../.." && pwd)"; ALBERI="${ALBERI:-${BANCO:-/tmp/regni-banco}/alberi}"
nome=$1; qui="$ALBERI/$nome"
[ -n "$nome" ] || { sed -n 2,9p "$0"; exit 1; }
differenze() { git -C "$qui" add -A -N . && git -C "$qui" diff --binary HEAD; }
case $2 in
  "") if [ ! -d "$qui" ]; then
        mkdir -p "$ALBERI"
        git -C "$CASA_MADRE" worktree add --detach -q "$qui" HEAD || exit 1
        cp -r "$CASA_MADRE/godot/.godot" "$qui/godot/.godot"          # 140 MB: senza, Godot reimporta tutto da capo
        ln -s "$CASA_MADRE/node_modules" "$qui/node_modules"
        echo node_modules >> "$(git -C "$qui" rev-parse --git-dir)/info/exclude" 2>/dev/null
      fi
      echo "$qui" ;;
  differenze) differenze ;;
  prendi) differenze > "$ALBERI/$nome.patch" && git -C "$CASA_MADRE" apply --3way --whitespace=nowarn "$ALBERI/$nome.patch" && echo "prese: $(grep -c '^diff ' "$ALBERI/$nome.patch") file" ;;
  via) git -C "$CASA_MADRE" worktree remove --force "$qui" && echo tolto ;;
  *) sed -n 2,9p "$0"; exit 1 ;;
esac

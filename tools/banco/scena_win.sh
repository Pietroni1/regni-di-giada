#!/bin/bash
# Una scena di prova su Windows **senza finestre e senza scheda video**: Godot disegna in Forward+ col solo processore (WARP, il disegnatore di Windows) su un desktop che non si vede. Si può usare
# anche mentre l'autore gioca: due giochi insieme sulla scheda video hanno già mandato il computer in schermata blu.
#   GODOT=…/Godot_v4.4.1-stable_win64.exe tools/banco/scena_win.sh vetrina nome [secondi] --classe=lama --gradi=4 …      (foto in $BANCO/foto/nome.png; RIS=640x400, FPS=30)
# Quattro figure a 1100×420: mezzo minuto. Al più tre insieme. Non serve a misurare i tempi, e la nebbia volumetrica e la passata finale ci sono come con la scheda.
source "$(dirname "$0")/comune.sh"
scena=$1; nome=$2; shift 2; tetto=100; case $1 in [0-9]*) tetto=$1; shift ;; esac
foto="${BANCO:-/tmp/regni-banco}/foto/$nome.png"; log="${BANCO:-/tmp/regni-banco}/registri/$nome.log"; mkdir -p "$(dirname "$foto")" "$(dirname "$log")"; rm -f "$foto" "$log"
lancia="$(dirname "$log")/nascosto.exe"
[ -f "$lancia" ] || MSYS_NO_PATHCONV=1 /c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe /nologo "/out:$(cygpath -w "$lancia")" "$(cygpath -w "$RADICE/tools/banco/nascosto.cs")" || exit 1
# il processore è l'ultimo adattatore dell'elenco di Windows: con una scheda sola è il numero 1. Senza ripieghi: se WARP non parte non deve finire sulla scheda.
SCHEDA=${SCHEDA:-1}
printf '[rendering]\nrendering_device/fallback_to_vulkan=false\nrendering_device/fallback_to_opengl3=false\n' > "$RADICE/godot/override.cfg"; trap 'rm -f "$RADICE/godot/override.cfg"' EXIT
export VK_DRIVER_FILES='C:\niente.json' VK_ICD_FILENAMES='C:\niente.json'; [ -n "$CASA" ] && export APPDATA="$(cygpath -w "$CASA")"
"$lancia" "$tetto" "$(cygpath -w "$RADICE")" "$(cygpath -w "$GODOT")" --path godot "res://scene/$scena.tscn" --rendering-driver d3d12 --gpu-index "$SCHEDA" --audio-driver Dummy --resolution "${RIS:-640x400}" \
  --fixed-fps "${FPS:-30}" --log-file "$(cygpath -m "$log")" -- "--foto=$(cygpath -m "$foto")" "$@" & lui=$!
while kill -0 $lui 2>/dev/null; do
  if grep -q "Using Device" "$log" 2>/dev/null; then grep "Using Device" "$log" | grep -q "Basic Render Driver" || { echo "sta usando la scheda vera ($(grep "Using Device" "$log")): chiuso"; kill $lui; exit 3; }; break; fi
  sleep 0.2
done
wait $lui; echo "uscita $?"; grep -E "SCRIPT|ERROR|rror:|foto:" "$log" | grep -v pipeline_cache | sort | uniq -c | sort -rn | head -12

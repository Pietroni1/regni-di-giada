#!/bin/bash
# Un filmato, con l'audio del gioco, da una scena di prova: Godot scrive ogni fotogramma e il suono (--write-movie), ffmpeg
# li monta. Il tempo di gioco è esatto anche se un fotogramma costa secondi.
#   gira.sh soglia nome --schermata=porta "--copione=attendi 3;scelta 1;attendi 4"      → $BANCO/foto/nome.mp4
#   gira.sh unisci nome parte1 parte2 …       attacca filmati già girati (un pezzo lungo si gira in più parti insieme)
#   RIS=960x540   FPS=24   T=2400 (secondi veri al massimo)
source "$(dirname "$0")/comune.sh"
if [ "$1" = unisci ]; then
  nome=$2; shift 2; elenco="$BANCO/registri/$nome.parti"; : > "$elenco"
  for p in "$@"; do echo "file '$BANCO/foto/$p.mp4'" >> "$elenco"; done
  ffmpeg -y -loglevel error -f concat -safe 0 -i "$elenco" -c copy "$BANCO/foto/$nome.mp4" && echo "$BANCO/foto/$nome.mp4"
  exit
fi
scena=$1; nome=$2; shift 2
dove="$BANCO/foto/_$nome"; reg="$BANCO/registri/$nome.log"; fps="${FPS:-24}"
rm -rf "$dove"; mkdir -p "$dove"
posto "$(peso_scena "$scena")"
godot_foto "${T:-2400}" "${RIS:-960x540}" --fixed-fps "$fps" --write-movie "$dove/f.png" "res://scene/$scena.tscn" -- "$@" > "$reg" 2>&1
errori "$reg"
n=$(ls "$dove" | grep -c '\.png$')
[ "$n" -gt 0 ] || { echo "$nome: nessun fotogramma (vedi $reg)"; exit 1; }
suono=(); [ -s "$dove/f.wav" ] && suono=(-i "$dove/f.wav" -c:a aac -b:a 160k)
ffmpeg -y -loglevel error -framerate "$fps" -i "$dove/f%08d.png" "${suono[@]}" -c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p -movflags +faststart -shortest "$BANCO/foto/$nome.mp4" \
  && rm -rf "$dove" && echo "$nome: $n fotogrammi, $BANCO/foto/$nome.mp4"

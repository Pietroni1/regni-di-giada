#!/bin/bash
# Il client intero su un server di prova, guidato dal copione (`_prova_automatica` in godot/script/principale.gd).
#   gioco.sh porta Personaggio cartella "/level 30;tecnica lama_tuono;attendi 0.1;foto nome"
#   ARGS="--cielo_subito=1"   RIS=1280x720   T=420   FPS=30   UTENTE=admin   PASS=prova1
# Foto e riprese in `$BANCO/foto/<cartella>/` (`cartella` è un nome, non un percorso). Su un server un account ha un client alla volta:
# due client insieme vogliono due account o due porte. Ogni client occupa ~4,5 GB: fa la fila con tutti gli altri (vedi
# comune.sh).
# FILM=1: `ripresa nome N` fa un filmato col suono del gioco, `<cartella>/nome.mp4` (Godot scrive tutto, dall'avvio alla fine, e qui si taglia).
# PASSO=1 (anche al server): i due orologi vanno insieme, un fotogramma alla volta, per quanto sia lento il disegno e carico il computer.
# CIECO=1 (con PASSO=1, anche al server): senza disegnare. Niente foto, ma tutto il copione in mezzo minuto invece di dieci: per provare una scena prima di filmarla, le
# regole, i messaggi, gli errori di script. Quello che si vuole sapere si scrive nel registro con un `print` (in una copia: albero.sh).
source "$(dirname "$0")/comune.sh"
porta=$1; chi=$2; cartella=$(basename "$3"); comandi=$4
mkdir -p "$BANCO/foto/$cartella"; reg="$BANCO/registri/${cartella}_$chi.log"
if [ -n "$CIECO" ]; then
  posto 2; progetto -s
  ( for f in "${presi[@]}"; do exec {f}>&-; done; exec 8>&-
    exec timeout "${T:-420}" "$GODOT" --headless --path "$RADICE/godot" --fixed-fps "${FPS:-20}" -- "--server=localhost:$porta" ${PASSO:+--passo=$porta} "--auto=${UTENTE:-admin}:${PASS:-prova1}:$chi" "--foto=$BANCO/foto/$cartella" ${ARGS} "--comandi=$comandi" ) > "$reg" 2>&1
  echo "$chi, alla cieca: uscita $?, errori di script $(grep -c 'SCRIPT ERROR' "$reg"), registro in $reg"; errori "$reg"; exit
fi
film=(); girato="$BANCO/foto/$cartella/_girato.avi"
[ -n "$FILM" ] && film=(--write-movie "$girato")
posto "$PESO_CLIENT"
godot_foto "${T:-420}" "${RIS:-1280x720}" --fixed-fps "${FPS:-30}" "${film[@]}" -- "--server=localhost:$porta" ${PASSO:+--passo=$porta} "--auto=${UTENTE:-admin}:${PASS:-prova1}:$chi" "--foto=$BANCO/foto/$cartella" ${ARGS} "--comandi=$comandi" > "$reg" 2>&1
echo "$chi: uscita $?, errori di script $(grep -c 'SCRIPT ERROR' "$reg"), foto in $BANCO/foto/$cartella"
errori "$reg"
if [ -n "$FILM" ]; then
  grep "^RIPRESA " "$reg" | while read -r _ nome da quanti; do
    ffmpeg -nostdin -y -loglevel error -i "$girato" -ss "$(bc -l <<< "$da/${FPS:-30}")" -t "$(bc -l <<< "$quanti/${FPS:-30}")" -c:v libx264 -crf 18 -preset slow \
      -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "$BANCO/foto/$cartella/$nome.mp4" && echo "$BANCO/foto/$cartella/$nome.mp4"
  done
  rm -f "$girato"
fi

#!/bin/bash
# Un filmato del gioco vero in un comando solo: server e client a passo unito, col suono, e alla fine il server si spegne.
#   filma.sh PORTA Personaggio cartella "copione"      → $BANCO/foto/cartella/NOME.mp4, uno per ogni `ripresa NOME N` del copione
#   RIS=1280x720  FPS=24  T=1500 (secondi veri al massimo).  Prima un giro piccolo per le inquadrature: RIS=480x270 FPS=12
# La porta resta sua finché non ha finito: un'altra ripresa sulla stessa porta aspetta, invece di riavviarle il server sotto.
source "$(dirname "$0")/comune.sh"
exec 7> "$BANCO/porta_$1.fila"; flock 7
qui="$RADICE/tools/banco"
DB_ARG=--veri PASSO=1 "$qui/server.sh" "$1" 7>&- > /dev/null 2>&1
PASSO=1 FILM=1 T="${T:-1500}" RIS="${RIS:-1280x720}" FPS="${FPS:-24}" ARGS="--cieco=1 --cielo_subito=1" "$qui/gioco.sh" "$1" "$2" "$3" "$4" 7>&-
"$qui/server.sh" "$1" spegni

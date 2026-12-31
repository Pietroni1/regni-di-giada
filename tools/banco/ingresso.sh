#!/bin/bash
# Il gioco vero dalla prima schermata, senza entrare da solo: accesso, scelta, creazione, caricamento, mondo, e ritorno.
#   ingresso.sh porta cartella "aspetta porta;scrivi 0 admin;scrivi 1 prova1;premi entra;aspetta scelta;foto elenco;premi gioca;mondo"
# I passi: `copione_soglia.gd`, più quelli di `_ingresso` in principale.gd (`mondo` = aspetta di essere dentro; dopo valgono
# anche i comandi del gioco, preceduti da `gioco`). RIS, T, FPS, ARGS, CASA come in gioco.sh. SERVER=indirizzo se non è localhost.
# CIECO=1: senza disegnare niente. Nessuna foto, ma il giro intero (andata, ritorno, cadute) dura un minuto o due invece di dieci.
# MISURA=1 (con CIECO=1): nel registro, una volta al secondo, quanto tempo prende ogni funzione degli script (il profilatore di Godot).
# SCHEDA=1 (con CIECO=1): suona in una scheda audio finta (PulseAudio), col tempo esatto: per registrare quello che si sente (`gioco nastro
# nome` … `gioco nastro`). Senza, Godot usa un'uscita muta che va a scatti di 93 ms. La prima volta: apt-get install pulseaudio pulseaudio-utils
source "$(dirname "$0")/comune.sh"
porta=$1; cartella=$2; passi=$3
mkdir -p "$BANCO/foto/$cartella"; reg="$BANCO/registri/${cartella}_ingresso.log"
if [ -n "$CIECO" ]; then
  posto 2; progetto -s
  suono=()
  if [ -n "$SCHEDA" ]; then
    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/regni-posti/suono}" PULSE_LATENCY_MSEC=20
    mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
    pactl info > /dev/null 2>&1 || { pulseaudio --start --exit-idle-time=60 --load="module-null-sink sink_name=finta" --load=module-native-protocol-unix -n 2> /dev/null; sleep 1; }
    pactl info > /dev/null 2>&1 && suono=(--audio-driver PulseAudio) || echo "scheda finta: non parte, si usa l'uscita muta" >&2
  fi
  ( for f in "${presi[@]}"; do exec {f}>&-; done; exec 8>&-
    exec timeout "${T:-420}" "$GODOT" --headless ${MISURA:+--debug --profiling} "${suono[@]}" --path "$RADICE/godot" --max-fps "${FPS:-30}" -- "--server=${SERVER:-localhost:$porta}" ${PASSO:+--passo=$porta} "--foto=$BANCO/foto/$cartella" ${ARGS} "--ingresso=$passi" ) > "$reg" 2>&1
else
  posto "$PESO_CLIENT"
  godot_foto "${T:-420}" "${RIS:-1280x720}" --fixed-fps "${FPS:-30}" -- "--server=${SERVER:-localhost:$porta}" ${PASSO:+--passo=$porta} "--foto=$BANCO/foto/$cartella" ${ARGS} "--ingresso=$passi" > "$reg" 2>&1
fi
echo "ingresso: uscita $?, errori di script $(grep -c 'SCRIPT ERROR' "$reg"), foto in $BANCO/foto/$cartella"
grep "^copione:" "$reg" | head; errori "$reg"

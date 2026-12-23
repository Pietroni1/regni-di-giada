#!/bin/bash
# Il client intero su un server di prova, guidato dal copione (`_prova_automatica` in godot/script/principale.gd).
#   gioco.sh porta Personaggio cartella "/level 30;tecnica lama_tuono;attendi 0.1;foto nome"
#   ARGS="--cielo_subito=1"   RIS=1280x720   T=420   FPS=30   UTENTE=admin   PASS=prova1
# Foto e riprese in `$BANCO/foto/<cartella>/` (`cartella` è un nome, non un percorso). Su un server un account ha un client alla volta:
# due client insieme vogliono due account o due porte. Ogni client occupa ~4,5 GB: fa la fila con tutti gli altri (vedi
# comune.sh).
source "$(dirname "$0")/comune.sh"
porta=$1; chi=$2; cartella=$(basename "$3"); comandi=$4
mkdir -p "$BANCO/foto/$cartella"; reg="$BANCO/registri/${cartella}_$chi.log"
posto "$PESO_CLIENT"
godot_foto "${T:-420}" "${RIS:-1280x720}" --fixed-fps "${FPS:-30}" -- "--server=localhost:$porta" "--auto=${UTENTE:-admin}:${PASS:-prova1}:$chi" "--foto=$BANCO/foto/$cartella" ${ARGS} "--comandi=$comandi" > "$reg" 2>&1
echo "$chi: uscita $?, errori di script $(grep -c 'SCRIPT ERROR' "$reg"), foto in $BANCO/foto/$cartella"
errori "$reg"

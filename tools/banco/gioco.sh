#!/bin/bash
# Il client intero su un server di prova, guidato dal copione (`_prova_automatica` in godot/script/principale.gd).
#   gioco.sh porta Personaggio cartella "/level 30;tecnica lama_tuono;attendi 0.1;foto nome"
#   ARGS="--cielo_subito=1"   RIS=1280x720   T=420   UTENTE=admin   PASS=prova1
# Foto e riprese in `$BANCO/foto/<cartella>/`. Ogni client occupa ~4,5 GB: ne girano al più due insieme (gli altri
# aspettano il turno).
source "$(dirname "$0")/comune.sh"
porta=$1; chi=$2; cartella=$3; comandi=$4
mkdir -p "$BANCO/foto/$cartella"; reg="$BANCO/registri/${cartella}_$chi.log"
posto client 2
godot_foto "${T:-420}" "${RIS:-1280x720}" --fixed-fps 30 -- "--server=localhost:$porta" "--auto=${UTENTE:-admin}:${PASS:-prova1}:$chi" "--foto=$BANCO/foto/$cartella" ${ARGS} "--comandi=$comandi" > "$reg" 2>&1
echo "$chi: uscita $?, errori di script $(grep -c 'SCRIPT ERROR' "$reg"), foto in $BANCO/foto/$cartella"
errori "$reg"

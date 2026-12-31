#!/bin/bash
# Che cosa fa il client quando il server cade (o torna, o un altro entra con lo stesso account) nel mezzo del giro.
#   cadute.sh porta nome "copione"        (CIECO=1: senza disegnare, un minuto o due)
# È `ingresso.sh` con un server che si accende e si spegne DAVVERO quando il copione dice «segna accendi», «segna spegni» o
# «segna ruba» (un altro si collega con lo stesso account per tre secondi). Si parte a server spento. Esempio:
#   CIECO=1 cadute.sh 4120 cade "aspetta porta;segna accendi;attendi 1;scrivi 0 admin;scrivi 1 prova1;premi entra;aspetta scelta;premi gioca;finche andata 0.4;segna spegni;aspetta porta;avviso"
QUI="$(cd "$(dirname "$0")" && pwd)"; BANCO="${BANCO:-/tmp/regni-banco}"; export BANCO
P=$1; N=$2; C=$3
mkdir -p "$BANCO/registri"
reg="$BANCO/registri/${N}_ingresso.log"; esito="$BANCO/registri/${N}_esito.txt"; : > "$reg"
"$QUI/server.sh" "$P" spegni
"$QUI/ingresso.sh" "$P" "$N" "$C" > "$esito" 2>&1 &
client=$!
tail --pid=$client -n +1 -F "$reg" 2>/dev/null | while read -r riga; do
  case "$riga" in
    "segna: accendi"*) "$QUI/server.sh" "$P" > /dev/null; echo "$(date +%T) server acceso" ;;
    "segna: spegni"*) "$QUI/server.sh" "$P" spegni; echo "$(date +%T) server spento" ;;
    "segna: ruba"*) echo "$(date +%T) $(node "$QUI/ruba.mjs" "$P")" ;;
    CONTA*|AVVISO*|TEMPI*|copione*|"segna:"*|foto*) echo "$(date +%T) $riga" ;;
  esac
done
wait $client
"$QUI/server.sh" "$P" spegni
cat "$esito"

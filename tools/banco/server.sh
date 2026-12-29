#!/bin/bash
# Server di prova su una porta a scelta, con una copia fresca del database (più prove insieme non si disturbano).
#   server.sh porta [database.json]      ·      server.sh porta spegni
# Senza database usa quello di prova: account `admin` (GM), password `prova1`, personaggi Kaede (Lama), Ombrina (Ombra),
# Monachino (Monaco), Mistichina (Mistico) di livello 48.
#   DB_ARG=--veri      personaggi come dopo settimane di gioco: Via, tecniche, quattro pezzi potenziati, destriero, borsa mezza piena
#   PASSO=1            orologio a passo: il server avanza solo quando il client ha disegnato un fotogramma (filmati e foto in combattimento). PASSO=1 anche a gioco.sh
#   SRV_ENV="SIM_VELOCITA=0.2" SRV_NODE="--import ./tools/sim/orologio.mjs"   orologio rallentato, o accelerato
RADICE="$(cd "$(dirname "$0")/../.." && pwd)"; BANCO="${BANCO:-/tmp/regni-banco}"; mkdir -p "$BANCO/registri"
P=$1
lsof -ti "tcp:$P" -sTCP:LISTEN | xargs -r kill 2>/dev/null
[ "$2" = spegni ] && exit 0
db="$BANCO/db_$P.json"
if [ -n "$2" ]; then cp "$2" "$db"; else node "$RADICE/tools/banco/db_prova.mjs" "$db" ${DB_ARG}; fi
cd "$RADICE" || exit 1
[ -n "$PASSO" ] && { SRV_ENV="$SRV_ENV SIM_PASSO=1 PING_MS=900000"; SRV_NODE="--import ./tools/sim/orologio.mjs"; }
( env PORT="$P" DB_FILE="$db" GM_ACCOUNTS=admin ${SRV_ENV} nohup node ${SRV_NODE} server/index.js > "$BANCO/registri/server_$P.log" 2>&1 & ) > /dev/null 2>&1
for _ in $(seq 60); do (echo > "/dev/tcp/127.0.0.1/$P") 2>/dev/null && { echo "server pronto sulla porta $P"; exit 0; }; sleep 0.2; done
echo "il server non parte:"; tail -5 "$BANCO/registri/server_$P.log"; exit 1

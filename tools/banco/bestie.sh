#!/bin/bash
# Le bestie e le figure mosse da codice fanno tutti i loro gesti senza immagini né server (mezzo minuto) e si controlla che tornino: due attacchi che si
# alternano, nessuno scatto, la sosta sul colpo, le zampe che corrono sotto l'attacco, la corsa che riprende, il lancio che arriva quando dice il
# server, la morte a metà di un gesto, che chi è ucciso resti a terra (e le volpi spengano i loro fuochi), e che le bestie scolpite da lontano calino di triangoli.
# Passo e corsa delle bestie di mostri.glb si guardano sulla pelle, a 120 istanti per falcata, alla velocità giusta: la zampa che poggia affonda al più di 2 cm
# e pattina al più di 6, ognuna sta a terra almeno un ottavo del tempo, e ogni mostro a spasso e in caccia va al ritmo che la sua velocità chiede.
# Da lanciare dopo aver toccato bestia.gd, personaggio.gd, mostri.gd, famiglie.gd, tools/gesti/bestie.py o andature.py, tools/effetti/belve.py, o la velocità
# di una bestia in shared/data.js.
# Di chi è mosso da codice dice anche quanto pesa: «grep pesa $BANCO/registri/bestie.txt».
#   bestie.sh                     una o due per famiglia
#   bestie.sh ogni                tutti i mostri del gioco che non hanno lo scheletro di una persona (da 1 a 4 min)
#   bestie.sh lupo,serpe_dune     quelle dette
# Mostra quello che non torna; il resto in $BANCO/registri/bestie.txt.
source "$(dirname "$0")/comune.sh"
progetto -s
grep -q "static func passa" "$RADICE/godot/script/gesti.gd" && passo="--fixed-fps 60"          # con l'orologio di gioco il tempo è quello dei fotogrammi
(cd "$RADICE/godot" && timeout 900 "$GODOT" --headless --path . $passo "$RADICE/tools/banco/bestie.tscn" -- ${1:+--lista=$1} > "$BANCO/registri/bestie.txt" 2>&1)
esito=$?
grep "^  NO  \|SCRIPT ERROR\|^falliti" "$BANCO/registri/bestie.txt"
echo "$(grep -c '^  ok  ' "$BANCO/registri/bestie.txt") controlli passati"
exit $esito

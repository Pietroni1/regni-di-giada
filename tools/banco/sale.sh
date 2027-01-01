#!/bin/bash
# Le sale di una Prova nel gioco vero, una foto per sala, più una alle spalle di chi gioca.
#   sale.sh 4100 giardino [cartella] ["nome:x:su:z:tx:tsu:tz …"]        (cripta, forgia, giardino)
# Le viste sono nomi della tabella qui sotto (`VISTE="fonte serra"`) oppure punti scritti a mano: occhio e punto guardato, in metri dalla partenza della Prova.
# Prima di ogni foto ci si porta chi gioca (invisibile ai mostri): così i mostri della sala compaiono. PIANTA=0-3 la variante della settimana. Tre minuti e mezzo.
# L'anteprima senza server (`scena.sh anteprima_prova`) non ha la passata finale: i colori di una Prova si giudicano soltanto qui.
source "$(dirname "$0")/comune.sh"
porta=$1; prova=$2; dove=${3:-sale_$2}
case $prova in
giardino) tutte="viale:0:2.6:8:0:1.5:22 fonte:0:4.4:22:0:1.4:38 radura:-31:4:33:-46:1.5:36 cerchio:-48:4.4:64:-48:1.6:80 roseto:0:4:60:0:1.5:78 lapidi:31:4:34:48:1.5:38 passerella:44:3.6:50:44:0.8:66 cappella:45:4:74:45:1.6:92 terrazza:-18:4.5:99:6:1.5:99 serra:-21.5:3.6:112:-34:1.4:116 eclissi:0:4.6:128:0:1.6:152 soglia:0:3.2:-9:0:1.6:12";;
cripta) tutte="rotonda:0:4.4:22:0:1.4:38 ovest:-18:3.6:40:-34:1.4:48 guardiani:0:4:59:0:1.5:78 lanterne:35:4:32:52:1.5:34 ponte:48:3.6:46:48:0.8:64 urne:49:4:70:49:1.5:86 sigilli:-19:4.5:96:6:1.5:96 offerte:-16:3.6:68:-26:1.2:58 custode:0:4.6:119:0:1.6:144 soglia:0:3.2:-7:0:1.6:12";;
forgia) tutte="incudini:0:4.4:22:0:1.4:38 fonderia:-23:4.2:30:-40:1.4:46 scorie:-28:3.6:58:-28:0.8:74 crogioli:-35:4.2:80:-35:1.4:100 mantici:33:4.2:25:33:1.4:46 magli:36:4.2:84:36:1.4:102 isola:0:4:60:0:1.2:78 terrazza:-13:4.5:108:6:1.5:116 cuore:0:4.6:136:0:1.6:160 bocca:0:3.2:-7:0:1.6:12";;
*) sed -n 2,7p "$0"; exit 1;;
esac
viste=${4:-$tutte}
[ -n "$VISTE" ] && viste=$(for v in $VISTE; do tr ' ' '\n' <<< "$tutte" | grep "^$v:"; done)
copione="/level 64;attendi 9;/immortale;${PIANTA:+/pianta $PIANTA;}/prova $prova 5;finche_prova;attendi 3;chiudi;/invisibile;attendi 1;"
for v in $viste; do
  IFS=: read -r n x su z a b c <<< "$v"
  copione+="prova_tp $a $(awk "BEGIN { printf \"%.1f\", $z + ($c - $z) * 0.45 }");attendi 1.2;prova_occhio $x $su $z $a $b $c;attendi 0.3;vedi;attendi 0.12;foto $n;buio;"
done
IFS=: read -r n x su z a b c <<< "$(cut -d' ' -f1 <<< $viste)"
copione+="prova_occhio;prova_tp $x $z;attendi 1.5;dietro 0 0.34 10;vedi;attendi 0.12;foto spalle;buio;attendi 0.2"
GM_ACCOUNTS=admin DB_ARG=--veri PASSO=1 "$RADICE/tools/banco/server.sh" "$porta" || exit 1
PASSO=1 RIS=${RIS:-1280x720} T=${T:-2400} ARGS="--cieco=1 --cielo_subito=1 $ARGS" "$RADICE/tools/banco/gioco.sh" "$porta" "${CHI:-Kaede}" "$dove" "$copione"
"$RADICE/tools/banco/server.sh" "$porta" spegni

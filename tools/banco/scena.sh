#!/bin/bash
# Una foto da una scena di prova, senza server. Più foto insieme: lanciare più volte con `&` e poi `wait`.
#   scena.sh vetrina|bestiario|scuderia|prova_fx|prova_gesti|anteprima_prova|prova_piante|prova_statue|prova_mappa|soglia nome [argomenti della scena…]
#   RIS=1400x700  misura   ·   T=200  secondi al massimo   ·   FPS=30
# Esce `$BANCO/foto/<nome>.png` (o i file nella cartella `$BANCO/foto/<nome>/` per prova_fx e anteprima_prova).
#   scena.sh vetrina lama --nuovo=1 --classe=lama --sesso=m --yaw=0.5
#   scena.sh prova_fx tuono --classe=lama --lista=lama_tuono@fulmine --t=0.15,0.4
source "$(dirname "$0")/comune.sh"
scena=$1; nome=$2; shift 2
foto="$BANCO/foto/$nome.png"; cartella="$BANCO/foto/$nome"; reg="$BANCO/registri/${nome//\//_}.log"
mkdir -p "$(dirname "$foto")"; rm -f "$foto"        # il nome può avere una cartella: aloni/lama
posto "$(peso_scena "$scena")"
case $scena in
  prova_fx|anteprima_prova|prova_hud|prova_piante|prova_statue|prova_mappa|prova_gesti|foto_tecniche) mkdir -p "$cartella"; uscita="--cartella=$cartella"; prova="$cartella" ;;
  soglia) mkdir -p "$cartella"; set -- "$@" "--cartella=$cartella"; uscita="--foto=$foto"; prova="$foto" ;;       # le foto del copione vanno nella loro cartella, non dentro godot/
  *) uscita="--foto=$foto"; prova="$foto" ;;
esac
godot_foto "${T:-200}" "${RIS:-1400x700}" --fixed-fps "${FPS:-30}" "res://scene/$scena.tscn" -- "$@" "$uscita" > "$reg" 2>&1
errori "$reg"
if [ -s "$foto" ] || [ -n "$(ls -A "$cartella" 2>/dev/null)" ]; then echo "$nome: $prova"; else echo "$nome: nessuna foto (vedi $reg)"; exit 1; fi

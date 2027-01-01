#!/bin/bash
# Il mondo aperto visto dal banco, senza server: luoghi, cose sparse, cieli, tempo. Un foglio solo con tutte le viste a tutte le ore.
#   mondo.sh nome 13,22 "campo:gioca:-100:44:126:.16,albero:-103:1.7:43:-100:2:47"       viste scritte a mano (come si scrivono: in testa a godot/script/prova_mappa.gd)
#   mondo.sh nome 13 tombe,statua,carro [quanti 1] [metri 3.5] [pendenza .16]             davanti ai primi `quanti` oggetti sparsi di quei tipi, nei tre regni
# MAPPA=lago (selva, distesa, vestigia, arena), TEMPO=bufera, RIS=960x540, ATTESA=6, COL=3 colonne del foglio, ALTRO="--cose=quarzo_fonte:-204:-168" il resto.
# Escono $BANCO/foto/<nome>/<vista>_<ora>.png e foglio.png, e in fondo quanti errori. Sei viste: un minuto e mezzo; tre giri insieme (nomi diversi) stanno nella macchina.
source "$(dirname "$0")/comune.sh"
nome=$1; ore=$2; viste=$3
[ -n "$viste" ] || { sed -n 2,7p "$0"; exit 1; }
case $viste in *:*) ;; *) viste=$(node "$RADICE/tools/banco/dove.mjs" "$viste" "${4:-1}" "${5:-3.5}" "${6:-.16}") ;; esac
RIS=${RIS:-960x540} T=${T:-600} "$RADICE/tools/banco/scena.sh" prova_mappa "$nome" --mappa="${MAPPA:-regni}" "--ore=$ore" "--viste=$viste" --attesa="${ATTESA:-6}" ${TEMPO:+--tempo=$TEMPO} ${ALTRO:-} > /dev/null 2>&1
python3 - "$BANCO/foto/$nome" "$ore" "$viste" "${COL:-3}" <<'P'
import os, sys
from PIL import Image, ImageDraw
d, ore, viste, c = sys.argv[1], sys.argv[2].split(','), [v.split(':')[0] for v in sys.argv[3].split(',')], int(sys.argv[4])
q = [(v, o) for v in viste for o in ore]; W = 1920 // c; H = W * 9 // 16; f = Image.new('RGB', (1920, H * ((len(q) + c - 1) // c))); p = ImageDraw.Draw(f)
for i, (v, o) in enumerate(q):
    n = '%s/%s_%s.png' % (d, v, o)
    if os.path.exists(n):
        f.paste(Image.open(n).convert('RGB').resize((W, H), Image.LANCZOS), (i % c * W, i // c * H)); p.text((i % c * W + 6, i // c * H + 4), '%s %s' % (v, o), fill=(255, 230, 120))
f.save(d + '/foglio.png')
P
echo "$nome: errori $(grep -c 'SCRIPT ERROR\|SHADER ERROR' "$BANCO/registri/$nome.log"), foglio in $BANCO/foto/$nome/foglio.png"

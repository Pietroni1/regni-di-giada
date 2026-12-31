#!/bin/bash
# Un villaggio visto dal banco, senza server: da dove si vuole, alle ore che si vuole.
#   villaggio.sh tigre nome 13,22 "porta;strada;mastio;nome,x,z,su,tx,tz,tsu;…"
# Le viste sono nomi della tabella qui sotto, oppure punti scritti a mano: occhio (x, z e metri sopra il prato) e punto guardato, nelle coordinate del villaggio
# (il pozzo a 0,-7; z verso la porta grande, che sta a 0,40; x a destra di chi guarda dalla pagoda verso la porta).
# CHI=lama:0:8:0,ombra:1:8:180:7: chi gioca, fermo, nelle coordinate del villaggio (classe:x:z:gradi, e la carnagione).
# GENTE=1: con gli abitanti al loro posto e il mercato aperto (GENTE=kin+vedova+bottone: quei forestieri).
# Esce $BANCO/foto/<nome>/<vista>_<ora>.png, coi disegni e i triangoli nel registro (righe STAT). RIS=1120x630 la misura. Dodici viste a un'ora sola: un minuto e mezzo;
# due giri insieme (viste diverse, nomi diversi) stanno nella macchina.
source "$(dirname "$0")/comune.sh"
regno=$1; nome=$2; ore=$3; viste=${4:-porta;strada;piazza}
[ -n "$ore" ] || { sed -n 2,10p "$0"; exit 1; }
cd "$RADICE" || exit 1
elenco=$(node -e "
const FISSE = {
  porta: '0,60,2.4,0,30,5.5', segno: '3,54,3.2,0,42,6.8', torre: '-16,48,2.2,-9.7,38.5,5', lato: '-30,0,2.2,-40,0,4.5', latofuori: '-54,3,2.2,-40,0,4.5', mura: '-19,30,2.2,-25,31.5,2.6', alto: '34,44,26,0,-2,0',
  strada: '1.5,36,2,0,0,4.5', piazza: '5,8,2.2,-3,-25,5.5', pozzo: '3.2,-1.5,2,0,-7,2.8', armi: '-8,8,1.8,-9,2,1.6', pozioni: '8,8,1.8,9,2,1.6', campana: '20,20,2,24,26,3', desideri: '-19,20,2,-24,26,3',
  mastio: '6,-9,2.2,0,-25,6.5', sala: '-11,-13,2,-16,-24,3', fucina: '13,-15,2,16,-24,2.2', altarino: '-5.5,-20.5,1.7,-8.3,-24.5,1.2',
  casa0: '-11,-4,2.2,-20,-11,2.6', casa1: '12,-5,2.2,20,-11,3.4', casa2: '-10,8,2.2,-19,14,2.4', casa3: '10,8,2.2,19,14,2.4',
};
import('./shared/world.js').then((W) => {
  const f = W.villageFrame(process.argv[1]);
  console.log(process.argv[2].split(';').filter(Boolean).map((q) => {
    const v = q.includes(',') ? q.split(',') : [q, ...(FISSE[q] || '').split(',')];
    if (v.length !== 7) { console.error('vista sconosciuta: ' + q); process.exit(1); }
    const [n, x, z, su, tx, tz, tsu] = v, a = W.toWorld(f, +x, +z), b = W.toWorld(f, +tx, +tz);
    return [n, a.x.toFixed(2), su, a.z.toFixed(2), b.x.toFixed(2), tsu, b.z.toFixed(2)].join(':');
  }).join(','));
});" "$regno" "$viste") || exit 1
chi=$([ -n "$CHI" ] && node -e "
import('./shared/world.js').then((W) => {
  const f = W.villageFrame(process.argv[1]);
  console.log(process.argv[2].split(',').map((q) => { const [c, x, z, g, p] = q.split(':'), a = W.toWorld(f, +x, +z); return [c, a.x.toFixed(2), a.z.toFixed(2), (+(g || 0) + f.a * 180 / Math.PI).toFixed(1)].concat(p ?? []).join(':'); }).join(','));
});" "$regno" "$CHI")
RIS=${RIS:-1120x630} T=${T:-300} "$RADICE/tools/banco/scena.sh" prova_mappa "$nome" --mappa=regni "--ore=$ore" "--viste=$elenco" "--villaggi=$regno" --stat=1 ${chi:+"--chi=$chi"} ${GENTE:+"--gente=$regno$([ "$GENTE" = 1 ] || echo ":$GENTE")"}

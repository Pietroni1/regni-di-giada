#!/usr/bin/env node
// Quanto ci si mette a salire, e che cosa succede di nuovo a ogni livello. Un secondo, senza server: conti sui dati veri del gioco.
//   node tools/sim/crescita.mjs [--mano 0.45] [--riga]
// L'esperienza al minuto (RESA) viene da `tools/sim/farming.mjs`, media di Fulmine, Arco e Messe, tre minuti per zona: dopo aver toccato vita o esperienza dei mostri si rimisura
// e si riscrive qui. `--mano`: quanto rende una persona rispetto al bot, che non si ferma mai e non apre la borsa. Le missioni della catena si contano (con un minuto e mezzo di strada
// l'una), gli incarichi del giorno no.
// Conta come novità quello che cambia il modo di giocare o il posto in cui si è: una tecnica, una scelta, un sistema, una terra, un gigante, un incontro, un Esattore. I pezzi più forti ogni cinque livelli stanno a parte.
import { SKILLS, ITEMS, MAX_LEVEL, GRADINI, expToNext } from '../../shared/data.js';
import { CATENA, SBLOCCHI } from '../../shared/missioni.js';

const A = process.argv.slice(2), arg = (n, d) => { const i = A.indexOf('--' + n); return i < 0 ? d : A[i + 1]; };
const MANO = +arg('mano', 0.45), STRADA = 1.5;
export const RESA = [[1, 1500], [5, 3160], [12, 9760], [16, 8470], [19, 20200], [25, 18400], [33, 27850], [43, 54300], [51, 65100], [59, 92000], [65, 100000]];          // 31 dicembre
const resa = (l) => { for (let i = 1; i < RESA.length; i++) if (l <= RESA[i][0]) { const [a, x] = RESA[i - 1], [b, y] = RESA[i]; return x + (y - x) * (l - a) / (b - a); } return RESA.at(-1)[1]; };

const minuti = (l) => {
  const mis = CATENA.filter((m) => m.liv === l), dato = Math.min(0.95, mis.reduce((s, m) => s + ((m.premio || {}).exp || 0), 0));
  return expToNext(l) * (1 - dato) / (resa(l) * MANO) + mis.length * STRADA;
};
const novita = (l) => {
  const v = [];
  const t = Object.values(SKILLS).filter((s) => s.lvl === l && !s.mount && s.cls);
  if (t.length) v.push('tecniche');
  if (GRADINI.includes(l)) v.push('Segreto');
  if (SBLOCCHI[l]) v.push('«' + String(SBLOCCHI[l]).slice(0, 46) + '»');
  const fa = new Set(CATENA.filter((m) => m.liv === l).flatMap((m) => m.ob.map((o) => o.tipo)));
  if (fa.has('incontro')) v.push('incontro');
  if (fa.has('esattore')) v.push('Esattori');
  return v;
};
let tot = 0, ultimo = 1, da = 0;
const vuoti = [], fasce = [];
for (let l = 1; l < MAX_LEVEL; l++) {
  const m = minuti(l), n = novita(l), mis = CATENA.filter((q) => q.liv === l);
  if (n.length) { if (l - ultimo > 1) vuoti.push([ultimo, l, tot - da]); ultimo = l; da = tot; }
  tot += m;
  const f = Math.floor((l - 1) / 5); (fasce[f] ||= { da: l, a: l, m: 0, n: 0, mis: 0, uccidi: 0 }); Object.assign(fasce[f], { a: l, m: fasce[f].m + m, n: fasce[f].n + n.length, mis: fasce[f].mis + mis.length, uccidi: fasce[f].uccidi + mis.filter((q) => q.ob.every((o) => (o.t || o.tipo) === 'uccidi')).length, ore: tot / 60 });
  if (A.includes('--riga')) console.log(`${String(l).padStart(3)}  ${m.toFixed(0).padStart(4)} min  ${(tot / 60).toFixed(1).padStart(5)} h  ${mis.map((q) => q.id).join(' ').padEnd(12)} ${n.join(' · ')}`);
}
if (MAX_LEVEL > ultimo) vuoti.push([ultimo, MAX_LEVEL, tot - da]);
console.log('livelli   minuti a livello   ore fin qui   novità   missioni (di sole uccisioni)');
for (const f of fasce) console.log(`${String(f.da).padStart(2)}-${String(f.a).padEnd(5)} ${(f.m / (f.a - f.da + 1)).toFixed(0).padStart(10)} ${f.ore.toFixed(1).padStart(18)} ${String(f.n).padStart(10)} ${String(f.mis).padStart(9)} (${f.uccidi})`);
console.log(`in tutto ${(tot / 60).toFixed(0)} ore fino al ${MAX_LEVEL}`);
console.log('i vuoti più lunghi: ' + vuoti.sort((a, b) => b[2] - a[2]).slice(0, 5).map(([a, b, m]) => `dal ${a} al ${b} (${(m / 60).toFixed(1)} ore)`).join(', '));

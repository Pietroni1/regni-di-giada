#!/usr/bin/env node
// Più giri di veloce.mjs in una tabella sola: il primo è il paragone, gli altri dicono di quanto se ne scostano. Un processo per Via (insieme si influenzano: il caso ha un seme solo), in
// una decina di secondi.
//   node tools/sim/confronta.mjs mani                        chi gioca bene, così così e male (shared/mano.js): a mano buona si deve restare entro il 10% di prima, a mano scarsa nettamente sotto
//   node tools/sim/confronta.mjs armi [--vie messe]          ogni arma leggendaria contro la stessa arma che tace (shared/anime.js): da 0 a +15%
//   node tools/sim/confronta.mjs segreti [--vie messe]       ogni Segreto da solo contro nessuno (shared/segreti.js): danni, e per i branchi anche quanto si subisce e quanta vita resta
//   node tools/sim/confronta.mjs "prima=--radice ../vecchia" "adesso=" "a mano scarsa=--mano scarsa"      quello che si vuole: nome=argomenti di veloce.mjs
//   e per tutti: [--vie a,b] [--ripeti 10] [--livello 45] [--forza 3: nemici che picchiano tre volte tanto, per quelli che servono a restare in piedi] [--solo difesa: solo i Segreti di quel genere] [--gradino 50: solo quelli di quel livello]
// † quante volte si cade. Quello che serve quando si è colpiti (ciliegio, osso, gelo) sui fantocci quasi non si misura: si guarda giocando.
import { execFile } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { VIE, CLASSES, ANIME, animePer, SEGRETI, GRADINI, segretiPer } from '../../shared/data.js';

const VELOCE = path.join(path.dirname(fileURLToPath(import.meta.url)), 'veloce.mjs'), a = process.argv.slice(2);
const opz = (k, d) => { const i = a.indexOf('--' + k); return i < 0 ? d : a.splice(i, 2)[1]; };
const vie = opz('vie', Object.keys(VIE).join(',')).split(','), ripeti = opz('ripeti', '10'), livello = opz('livello', '45'), forza = opz('forza', '1'), solo = opz('solo', ''), gradino = opz('gradino', '');
const cls = (via) => Object.keys(CLASSES).find((c) => CLASSES[c].vie.includes(via));
const MANI = [['buona', '--mano buona'], ['media', '--mano media'], ['scarsa', '--mano scarsa']];
const giriDi = (via) => (!a.length || a[0] === 'mani' ? MANI
  : a[0] === 'armi' ? [['muta', '--anima muta'], ...animePer(via === 'arco' ? 'bow' : CLASSES[cls(via)].weapons[0], via).map((id) => [ANIME[id].nome, `--anima ${id}`])]
    : a[0] === 'segreti' ? [['nessuno', ''], ...GRADINI.filter((g) => !gradino || gradino.split(',').includes(String(g))).flatMap((g) => segretiPer(cls(via), via)[g]).filter((id) => !solo || solo.split(',').includes(SEGRETI[id].per)).map((id) => [id, `--segreti ${id}`])]
    : a.map((q) => [q.slice(0, q.indexOf('=')), q.slice(q.indexOf('=') + 1)]));

const lavori = vie.flatMap((via) => giriDi(via).map(([nome, arg]) => ({ via, nome, arg }))), fila = [...lavori];
await Promise.all(Array.from({ length: 4 }, async () => {
  while (fila.length) {
    const l = fila.shift();
    const esce = await new Promise((ok) => execFile(process.execPath, [VELOCE, '--vie', l.via, '--ripeti', ripeti, '--livello', livello, '--forza', forza, ...l.arg.split(' ').filter(Boolean)], { maxBuffer: 1e8 }, (e, o, err) => { if (e) console.error(l.via, l.nome, String(err).slice(-400)); ok(String(o)); }));
    let modo = null; l.r = {};
    for (const riga of esce.split('\n')) {
      modo = riga.startsWith('Un boss') ? 'boss' : riga.startsWith('Branchi') ? 'branco' : modo;
      const m = riga.match(/^(\w+)\s+([\d.]+)\/s\s+subiti\s+([\d.,]+)\/s\s+vita media\s+(\d+)%.*a terra ([\d.]+)/);
      if (m && modo) l.r[modo] = { danni: +m[2].replace('.', ''), cade: +m[5], subiti: +m[3].replace('.', '').replace(',', '.'), vita: +m[4] };
    }
  }
}));
if (a[0] === 'segreti') {
  const pct = (v, b) => { const q = Math.round((v / b - 1) * 1000) / 10; return `${q >= 0 ? '+' : ''}${q.toFixed(1)}%`.padStart(8); };
  console.log(`Ogni Segreto da solo, livello ${livello}, ${ripeti} prove a testa${forza === '1' ? '' : `, nemici ×${forza}`}\n${''.padEnd(38)}boss  branchi   subiti   vita media   cade`);
  for (const via of vie) {
    const l = lavori.filter((q) => q.via === via), b = l[0].r;
    console.log(`${via} — da solo ${b.boss.danni} e ${b.branco.danni} al secondo, subisce ${b.branco.subiti}, vita media ${b.branco.vita}%, cade ${b.branco.cade}`);
    for (const q of l.slice(1)) console.log(`  ${String(SEGRETI[q.nome].liv).padEnd(3)}${SEGRETI[q.nome].nome.padEnd(22)}${SEGRETI[q.nome].per.padEnd(9)}${pct(q.r.boss.danni, b.boss.danni)} ${pct(q.r.branco.danni, b.branco.danni)} ${pct(q.r.branco.subiti, b.branco.subiti)}   ${String(q.r.branco.vita).padStart(6)}%   ${q.r.branco.cade.toFixed(1).padStart(6)}`);
  }
  process.exit(0);
}
for (const modo of ['boss', 'branco']) {
  console.log(`\n${modo === 'boss' ? 'Un boss' : 'Branchi di cinque'} — livello ${livello}, danni al secondo`);
  for (const via of vie) {
    const l = lavori.filter((q) => q.via === via && q.r[modo]), base = l[0] && l[0].r[modo].danni;
    console.log('  ' + via.padEnd(10) + l.map((q, i) => `${q.nome} ${q.r[modo].danni}${i ? ` (${q.r[modo].danni >= base ? '+' : ''}${Math.round((q.r[modo].danni / base - 1) * 100)}%)` : ''}${q.r[modo].cade >= 1 ? ` †${Math.round(q.r[modo].cade)}` : ''}`).join(' · '));
  }
}

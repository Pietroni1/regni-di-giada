#!/usr/bin/env node
// Quanto rende ogni anima (shared/anime.js) a ogni Via: la stessa arma leggendaria con e senza, coi bot di simula.mjs. Serve a tarare: contano le percentuali.
//   node tools/sim/anime.mjs [--vie fulmine,arco] [--anime chiodo,luna] [--bersagli 1,5] [--secondi 40] [--livello 48] [--mano buona] [--ripeti 1] [--paralleli 4]
// Quelle che scattano coi colpi presi (monte, fornace, specchio, ciliegio) sui fantocci non fanno niente: si guardano col farming (`farming.mjs --anima monte`).
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ANIME, VIE, animePer } from '../../shared/data.js';

const QUI = path.dirname(fileURLToPath(import.meta.url)), arg = process.argv.slice(2);
const opz = (k, d) => { const i = arg.indexOf('--' + k); return i < 0 ? d : arg[i + 1]; };
const ARMA = { fulmine: 'sword', montagna: 'sword', pugnali: 'daggers', arco: 'bow', ferro: 'fists', loto: 'fists', tempesta: 'staff', benedizione: 'staff' };
const vie = opz('vie', Object.keys(VIE).join(',')).split(','), solo = opz('anime', '').split(',').filter(Boolean), quanti = opz('bersagli', '1,5').split(',').map(Number);
const [secondi, livello, mano, ripeti, paralleli] = [opz('secondi', '40'), opz('livello', '48'), opz('mano', 'buona'), opz('ripeti', '1'), +opz('paralleli', '4')];
const lavori = [];
for (const via of vie) for (const b of quanti) for (const an of ['muta', ...animePer(ARMA[via], via).filter((id) => !solo.length || solo.includes(id))]) lavori.push({ via, b, an });
const esiti = {};
const fila = [...lavori];
await Promise.all(Array.from({ length: Math.min(paralleli, fila.length) }, async () => {
  while (fila.length) {
    const { via, b, an } = fila.shift(), f = path.join(os.tmpdir(), `anime-${process.pid}-${via}-${b}-${an}.json`);
    await new Promise((ok) => execFile(process.execPath, [path.join(QUI, 'simula.mjs'), '--vie', via, '--bersagli', String(b), '--secondi', secondi, '--livello', livello, '--velocita', '4', '--paralleli', '1', '--ripeti', ripeti, '--mano', mano, '--anima', an, '--json', f],
      { maxBuffer: 1e8 }, (e, _o, err) => { if (e) console.error(via, an, String(err).slice(-300)); ok(); }));
    try { const r = JSON.parse(fs.readFileSync(f, 'utf8')).risultati[0]; esiti[`${via} ${b} ${an}`] = r; fs.rmSync(f); } catch { /* andata male: resta un buco nella tabella */ }
  }
}));
const n = (v) => (v === undefined ? '?' : String(Math.round(v)));
console.log(`livello ${livello}, ${secondi} s, mano ${mano}`);
console.log(['Via'.padEnd(12), 'anima'.padEnd(20), ...quanti.map((b) => `${b === 1 ? 'un bersaglio' : b + ' bersagli'}`.padStart(18))].join(' '));
for (const via of vie) for (const an of ['muta', ...animePer(ARMA[via], via).filter((id) => !solo.length || solo.includes(id))]) {
  const celle = quanti.map((b) => {
    const r = esiti[`${via} ${b} ${an}`], m = esiti[`${via} ${b} muta`];
    if (!r) return '?'.padStart(18);
    return (an === 'muta' ? n(r.dps) : `${n(r.dps)} ${m ? ((r.dps / m.dps - 1) * 100 >= 0 ? '+' : '') + Math.round((r.dps / m.dps - 1) * 100) + '%' : ''}`).padStart(18);
  });
  console.log([via.padEnd(12), (an === 'muta' ? '(senza)' : ANIME[an].nome).padEnd(20), ...celle].join(' '));
}

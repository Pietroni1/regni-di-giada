// Prova della freccia delle missioni (shared/world.js, `strada`; note/crescita.md, «La prima ora»): passa dalle porte, gira attorno alle mura, e il primo giorno porta dai lupi giusti.
//  · 1500 strade attorno ai tre villaggi seguite passo passo: si arriva sempre, le mura si passano solo dalle porte, e la strada è lunga quanto detto;
//  · la prima caccia («Lupi alle porte», livello 1) porta in ogni regno da un branco che un appena nato regge, e per una porta;
//  · con --coppie=FILE scrive tremila strade: le rilegge il client vero (strada.gd) e deve dire lo stesso.
// Senza server, due secondi.   Uso: node tools/prove/strada.mjs      ·      tools/prove/strada.sh   (anche il client)
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import * as W from '../../shared/world.js';
import { MOBS } from '../../shared/data.js';
import { MISSIONI } from '../../shared/missioni.js';
import { World } from '../../server/world.js';
import { DB } from '../../server/db.js';

let fatte = 0, fallite = 0;
const verifica = (nome, ok, extra = '') => { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); };
const rng = W.mulberry32(7), coppie = [], aCaso = (v) => { const a = rng() * 6.283, r = rng() * 130; return { x: v.x + Math.cos(a) * r, z: v.z + Math.sin(a) * r }; };
for (let i = 0; i < 3000; i++) { const v = W.KINGDOMS[W.KINGDOM_IDS[i % 3]].village; coppie.push([aCaso(v), aCaso(v)]); }
const scrivi = (process.argv.find((a) => a.startsWith('--coppie=')) || '').slice(9);
if (scrivi) fs.writeFileSync(scrivi, JSON.stringify(coppie.map(([da, a]) => { const s = W.strada(da, a); return [da.x, da.z, a.x, a.z, s.metri, s.x, s.z]; })));

// Segue la freccia a passi di mezzo metro: { arriva, muro: quante volte ha passato le mura lontano da una porta, metri }
const segui = (da, a) => {
  let p = da, metri = 0, muro = 0;
  for (let i = 0; i < 1200; i++) {
    const manca = Math.hypot(a.x - p.x, a.z - p.z); if (manca < 1) return { arriva: true, muro, metri: metri + manca };
    const s = W.strada(p, a), dx = s.x - p.x, dz = s.z - p.z, d = Math.hypot(dx, dz), l = Math.min(0.5, d), n = { x: p.x + dx / d * l, z: p.z + dz / d * l };
    for (const kid of W.KINGDOM_IDS) {
      const f = W.villageFrame(kid), prima = Math.hypot(p.x - f.x, p.z - f.z) < W.WALL_RADIUS, dopo = Math.hypot(n.x - f.x, n.z - f.z) < W.WALL_RADIUS;
      if (prima === dopo) continue;
      const lx = (n.x - f.x) * f.cos - (n.z - f.z) * f.sin, lz = (n.x - f.x) * f.sin + (n.z - f.z) * f.cos, an = Math.atan2(lx, lz);
      if (!W.VILLAGE_LAYOUT.gates.some((g) => Math.abs(Math.atan2(Math.sin(an - g), Math.cos(an - g))) < W.VILLAGE_LAYOUT.gateHalf)) muro++;
    }
    p = n; metri += l;
  }
  return { arriva: false, muro, metri };
};
let perse = 0, muri = 0, scarto = 0;
for (const [da, a] of coppie.slice(0, 1500)) { const r = segui(da, a); if (!r.arriva) perse++; muri += r.muro; scarto = Math.max(scarto, Math.abs(r.metri - W.strada(da, a).metri)); }
verifica('seguendo la freccia si arriva sempre', perse === 0, `1500 strade, ${perse} perse`);
verifica('le mura si passano solo dalle porte', muri === 0, `${muri} volte dal muro`);
verifica('ed è lunga quanto dice', scarto < 10, `al più ${scarto.toFixed(1)} m di differenza`);

const mondo = new World(new DB(path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-strada-')), 'f.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
const c02 = MISSIONI.c02;
for (const kid of W.KINGDOM_IDS) {
  const f = W.villageFrame(kid), dal = W.toWorld(f, 0, -17), d = mondo.doveMissione({ ...dal, lvl: 1, kingdom: kid, ch: { mis: {} } }, c02, { p: [0] });
  const nido = mondo.spawners.find((s) => Math.hypot(s.x - d.x, s.z - d.z) < 0.2), forti = mondo.spawners.filter((s) => !s.quieto && (s.slots || [s.type]).some((t) => MOBS[t].lvl > 4 && MOBS[t].aggro));
  // lungo la strada, chi attacca da sé deve restare fuori dalla portata
  let p = dal, vicino = 1e9; for (let i = 0; i < 900 && Math.hypot(d.x - p.x, d.z - p.z) > 9; i++) { const s = W.strada(p, d), l = Math.hypot(s.x - p.x, s.z - p.z), q = Math.min(0.5, l); p = { x: p.x + (s.x - p.x) / l * q, z: p.z + (s.z - p.z) / l * q };
    for (const n of forti) vicino = Math.min(vicino, Math.hypot(n.x - p.x, n.z - p.z) - n.radius - MOBS[n.type].aggro); }
  verifica(`${kid}: la prima caccia porta dai lupi del suo livello`, nido && MOBS[nido.type].lvl <= 3 && !MOBS[nido.type].aggro, `${d.n}, livello ${nido && MOBS[nido.type].lvl}, a ${Math.round(W.strada(dal, d).metri)} m`);
  verifica(`${kid}: e per strada nessuno di più forte si sveglia`, vicino > 0, `il più vicino resta a ${vicino.toFixed(0)} m dalla sua portata`);
}
// la strada maestra, dalla porta grande in là: finché si vede il villaggio non attacca nessuno
for (const kid of W.KINGDOM_IDS) {
  const v = W.KINGDOMS[kid].village, svegli = mondo.spawners.filter((s) => !s.quieto && MOBS[s.type].aggro && Math.hypot(s.x - v.x, s.z - v.z) < 125 && W.roadDistance(s.x, s.z) < MOBS[s.type].aggro + s.radius);
  verifica(`${kid}: sulla strada, fino a 125 m, nessuno attacca per primo`, svegli.length === 0, svegli.map((s) => s.type).join(', '));
  // e i branchi più deboli stanno vicino alle porte
  const f = W.villageFrame(kid), porta = (s) => Math.min(...W.VILLAGE_LAYOUT.gates.map((g) => { const p = W.toWorld(f, Math.sin(g) * W.WALL_RADIUS, Math.cos(g) * W.WALL_RADIUS); return Math.hypot(s.x - p.x, s.z - p.z); }));
  const l = mondo.spawners.filter((s) => s.branco && ['lupo', 'cinghiale', 'lupo_branco'].includes(s.type) && Math.hypot(s.x - v.x, s.z - v.z) < 120).sort((a, b) => porta(a) - porta(b)).map((s) => Math.max(...s.slots.map((t) => MOBS[t].lvl)));
  verifica(`${kid}: attorno alle porte i branchi vanno dal più debole al più forte`, l.every((x, i) => !i || x >= l[i - 1]), l.join(' '));
}
console.log(`\n${fatte - fallite} su ${fatte}${fallite ? `, ${fallite} NON RIUSCITE` : ': tutto a posto'}`);
process.exit(fallite ? 1 : 0);

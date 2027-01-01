// Prova del bottino che vola da sé a chi l'ha guadagnato (World.onPickup con `daSe`; dal lato di chi gioca gioco.gd, _segue_bottino): arriva da più lontano, ma solo il proprio o del gruppo; mai
// quello che uno posa apposta; con la borsa piena non si ripete a ogni oggetto. A mano resta tutto come prima. In fondo: nessun oggetto senza icona né forma. Il mondo gira nello stesso processo: nessuna porta, un istante.
// Uso: node tools/prove/bottino.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`); }
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-bottino-')), 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
const X = -228, Z = -228, posta = [];
let conta = 9100;
function chi(nome) {
  const ch = newCharacter(nome, 'lama', 'fenice');
  Object.assign(ch, { id: conta++, lvl: 20, x: X, z: Z });
  const p = mondo.addPlayer({ send(m) { posta.push({ ...m, a: ch.id }); } }, ch);
  return Object.assign(p, { x: X, z: Z, riparoFino: 0 });
}
const cade = (id, dz, di, n = 1) => { const d = mondo.dropInstance({ id, n, up: 0 }, X, Z, di ? di.id : 0); Object.assign(d, { x: X, z: Z + dz }); return d; };
const resta = (d) => mondo.ents.has(d.id);
const quanti = (p, id) => p.ch.inv.reduce((a, s) => a + (s && s.id === id ? s.n : 0), 0);

const p = chi('Kaede'), q = chi('Falco'), roba = 'vello_nevi';
let d = cade(roba, 7, p);
mondo.onPickup(p, d.id);
verifica('a mano ci si deve arrivare', resta(d));
mondo.onPickup(p, d.id, true);
verifica('da sé arriva da sette metri', !resta(d) && quanti(p, roba) === 1 && posta.some((m) => m.t === 'gain' && m.a === p.ch.id));
d = cade(roba, 12, p); mondo.onPickup(p, d.id, true);
verifica('ma non da dodici', resta(d)); mondo.remove(d);
d = cade(roba, 2, q); mondo.onPickup(p, d.id, true);
verifica('quello di un altro resta suo', resta(d));
adesso += 30000; mondo.onPickup(p, d.id, true);
verifica('anche quando ormai è di tutti: per prenderlo bisogna volerlo', resta(d));
mondo.onPickup(p, d.id);
verifica('e a mano allora si può', !resta(d));
p.ch.inv[0] = { id: roba, n: 1, up: 0 }; mondo.onDropItem(p, 0);
const posato = [...mondo.ents.values()].find((e) => e.kind === 'drop');
mondo.onPickup(p, posato.id, true);
verifica('quello che uno posa apposta resta per terra', resta(posato)); mondo.remove(posato);
p.party = q.party = 77; d = cade(roba, 5, q); mondo.onPickup(p, d.id, true);
verifica('nel gruppo arriva a chi gli passa vicino', !resta(d)); p.party = q.party = null;
for (let i = 0; i < p.ch.inv.length; i++) p.ch.inv[i] = { id: 'spada_5', n: 1, up: 0, r: 0, b: [], s: [], fs: 0 };
posta.length = 0; const tanti = [1, 2, 3].map((k) => cade(roba, k, p));
for (const e of tanti) mondo.onPickup(p, e.id, true);
verifica('con la borsa piena lo si dice una volta sola', tanti.every(resta) && posta.filter((m) => m.t === 'err').length === 1);
adesso += 31000; mondo.onPickup(p, tanti[0].id, true);
verifica('e di nuovo dopo mezzo minuto', posta.filter((m) => m.t === 'err').length === 2);
mondo.onPickup(p, tanti[0].id);
verifica('a mano lo si dice sempre', posta.filter((m) => m.t === 'err').length === 3);
p.dead = true; p.ch.inv[0] = null; mondo.onPickup(p, tanti[1].id, true);
verifica('a terra non si raccoglie niente', resta(tanti[1]));

// --- ogni oggetto ha la sua icona e la sua forma (un oggetto nuovo senza, in borsa è un disegno di ripiego e a terra un sacchetto qualunque)
{
  const { ITEMS } = await prendi('shared/data.js');
  const leggi = (f) => fs.readFileSync(path.join(RADICE, f), 'utf8');
  const foglio = JSON.parse(leggi('godot/dati/icone_oggetti.json')), senza = Object.keys(ITEMS).filter((id) => !(id in foglio.celle));
  verifica('ogni oggetto ha il suo ritratto nel foglio delle icone (note/effetti.md, «Le icone della borsa»)', !senza.length, senza.join(' '));
  verifica('e il foglio ha le sei caselle', [0, 1, 2, 3, 4, 5].every((k) => `casella_${k}` in foglio.celle));
  const gd = leggi('godot/script/oggetto_terra.gd'), cose = new Map([...gd.slice(gd.indexOf('const COSE := {')).split('\n}\n')[0].matchAll(/"([a-z_0-9]+)": \["([a-z_0-9]+)"/g)].map((m) => [m[1], m[2]]));
  const daSe = new Set(['weapon', 'gem', 'body', 'head', 'feet']), nude = Object.entries(ITEMS).filter(([id, it]) => !cose.has(id) && !it.tinta && !it.gualdrappa && !daSe.has(it.type)).map(([id]) => id);
  verifica('e a terra una forma sua (`COSE` in oggetto_terra.gd)', cose.size > 40 && !nude.length, nude.join(' '));
  const nodi = (f) => { const b = fs.readFileSync(path.join(RADICE, f)); return JSON.parse(b.subarray(20, 20 + b.readUInt32LE(12)).toString('utf8')).nodes.map((n) => n.name); };
  const forme = new Set([...nodi('godot/modelli/bottino.glb'), ...nodi('godot/modelli/mestieri.glb')]), mancano = [...new Set(cose.values())].filter((f) => !forme.has(f));
  verifica('che nei modelli c\'è davvero (bottino.glb, mestieri.glb)', forme.size > 40 && !mancano.length, mancano.join(' '));
}

console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

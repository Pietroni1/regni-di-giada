// Database di prova: account «admin» (password prova1) con un personaggio per classe.
// Uso: node tools/banco/db_prova.mjs uscita.json [--livello 48] [--gradi]   (--gradi: ognuno con l'equipaggiamento di un grado diverso)
// --nuovi: in più l'account «novizio» (password prova1) con uno appena nato per classe, Nuovolama Nuovombra Nuovomiete Nuovonecro: per provare i primi passi
//          (con SRV_ENV="GM_ACCOUNTS=admin,novizio" può usare anche lui i comandi)
import fs from 'node:fs';
import path from 'node:path';
import { DB } from '../../server/db.js';
import { newCharacter } from '../../server/world.js';
import { ITEMS, SKILLS, dellaVia, radiceDi, expToNext } from '../../shared/data.js';

const [uscita, ...resto] = process.argv.slice(2);
if (!uscita) { console.error('uso: node tools/banco/db_prova.mjs uscita.json [--livello 48] [--gradi | --veri]'); process.exit(1); }
const opz = (n, pred) => { const i = resto.indexOf('--' + n); return i < 0 ? pred : (resto[i + 1] && !resto[i + 1].startsWith('--') ? resto[i + 1] : true); };
const livello = parseInt(opz('livello', 48), 10);
// anche la copia di riserva: col file che manca il server riparte da quella, e il database «fresco» era quello di prima
for (const f of [uscita, uscita + '.riserva']) fs.rmSync(f, { force: true });
fs.mkdirSync(path.dirname(path.resolve(uscita)), { recursive: true });
const db = new DB(uscita);
db.createAccount('admin', 'prova1');
const pezzo = (id, up, r) => ({ id, n: 1, up, r, b: [], s: [], fs: 0 });
const trova = (quale) => Object.keys(ITEMS).find((id) => quale(ITEMS[id]) && !ITEMS[id].boss);
const CHI = [['Kaede', 'lama', 'fenice', 'm', 4, 9, 3], ['Ombrina', 'ombra', 'tigre', 'f', 3, 7, 2], ['Falco', 'mietitore', 'drago', 'm', 2, 5, 1], ['Ossana', 'negromante', 'fenice', 'f', 4, 12, 4]];
for (const [nome, cls, regno, sesso, grado, up, r] of CHI) {
  const c = newCharacter(nome, cls, regno, sesso);
  c.lvl = livello;
  if (opz('gradi', false)) {
    const wt = ITEMS[c.equip.weapon.id].wt;
    const arma = trova((v) => v.type === 'weapon' && v.wt === wt && v.tier === grado);
    const corazza = trova((v) => v.type === 'body' && v.tier === grado);
    if (arma) c.equip.weapon = pezzo(arma, up, r);
    if (corazza) c.equip.body = pezzo(corazza, up, r);
  }
  if (opz('veri', false)) vissuto(c, wt0(c), up, r);
  db.createChar('admin', c);
}
if (opz('nuovi', false)) {
  db.createAccount('novizio', 'prova1');
  for (const [nome, cls, sesso] of [['Nuovolama', 'lama', 'm'], ['Nuovombra', 'ombra', 'f'], ['Nuovomiete', 'mietitore', 'm'], ['Nuovonecro', 'negromante', 'f']]) db.createChar('novizio', newCharacter(nome, cls, 'fenice', sesso));
}

function wt0(c) { return ITEMS[c.equip.weapon.id].wt; }

// --veri: come dopo settimane di gioco (Via, tecniche, i quattro pezzi, il destriero, la borsa mezza piena, punti da dare):
// per le foto e i filmati nel gioco vero
function vissuto(c, wt, up, r) {
  const VIA = { lama: 'fulmine', ombra: 'pugnali', mietitore: 'messe', negromante: 'ossario' };
  c.via = VIA[c.cls];
  for (const id of Object.keys(SKILLS)) {
    const k = SKILLS[id];
    if (k.cls === c.cls && !k.mount && (k.lvl || 1) <= c.lvl && dellaVia(k, c.via)) c.skills[radiceDi(id)] = 12;
  }
  const migliore = (quale) => Object.keys(ITEMS).filter((id) => quale(ITEMS[id]) && !ITEMS[id].boss && ITEMS[id].lvl <= c.lvl).sort((a, b) => ITEMS[b].lvl - ITEMS[a].lvl)[0];
  const bonus = [['hp', 260], ['crit', 4]];
  c.equip.weapon = { ...pezzo(migliore((v) => v.type === 'weapon' && v.wt === wt), up, r), b: bonus, s: ['gemma_rubino_2', null] };
  for (const slot of ['head', 'body', 'feet']) c.equip[slot] = { ...pezzo(migliore((v) => v.type === slot), up, r), b: bonus.slice(0, 1) };
  for (const k of Object.keys(c.stats)) c.stats[k] += Math.round(c.lvl * 0.7);
  c.statPts = 3; c.skillPts = 2; c.tael = 128450; c.exp = Math.round(expToNext(c.lvl) * 0.46);
  c.horse = { lvl: 14, exp: 0 };
  if (c.lvl >= 60) c.incursioni = { nanashi: { n: 2, tempo: 498, giorno: 1 }, kotoba: { n: 1, tempo: 561, giorno: 1 } };      // due Esattori già battuti: si può firmare col sangue (Omote no, lo batte incursioni.mjs)
  const ROBA = [['ginseng_g', 42], ['loto_g', 18], ['minerale_ferro', 23], ['vello_nevi', 9], ['pietra_affinamento', 4], ['pergamena_mutamento', 5], ['sigillo_fabbro', 2], ['tomo_tecnica', 3], ['essenza_celeste', 6], ['zanna_lupo', 12], ['polvere_trono', 5], ['scheggia_lama', 6], ['gemma_rubino_2', 3], ['gemma_zaffiro_1', 4], ['gemma_giada_2', 2], ['gemma_onice_1', 2]];
  let i = 0;
  c.inv.fill(null);
  for (const slot of ['body', 'weapon']) c.inv[i++] = pezzo(migliore((v) => v.type === slot && (slot !== 'weapon' || v.wt === wt) && v.lvl < 42), 7, 2);
  for (const [id, n] of ROBA) if (ITEMS[id] || console.error('oggetto sconosciuto: ' + id)) c.inv[i++] = { id, n, up: 0 };
  c.inv[i++] = { id: 'pergamena_ritorno', n: 5, up: 0 };
  // la barra: le pozioni che si hanno davvero; il resto lo riordina il server quando si entra
  c.qb = c.qb.map((q) => (q && q.id === 'ginseng_p' ? { k: 'i', id: 'ginseng_g' } : q && q.id === 'loto_p' ? { k: 'i', id: 'loto_g' } : q));
}

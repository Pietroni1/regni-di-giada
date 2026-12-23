// Database di prova: account «admin» (password prova1) con un personaggio per classe.
// Uso: node tools/banco/db_prova.mjs uscita.json [--livello 48] [--gradi]   (--gradi: ognuno con l'equipaggiamento di un grado diverso)
import fs from 'node:fs';
import path from 'node:path';
import { DB } from '../../server/db.js';
import { newCharacter } from '../../server/world.js';
import { ITEMS } from '../../shared/data.js';

const [uscita, ...resto] = process.argv.slice(2);
if (!uscita) { console.error('uso: node tools/banco/db_prova.mjs uscita.json [--livello 48] [--gradi]'); process.exit(1); }
const opz = (n, pred) => { const i = resto.indexOf('--' + n); return i < 0 ? pred : (resto[i + 1] && !resto[i + 1].startsWith('--') ? resto[i + 1] : true); };
const livello = parseInt(opz('livello', 48), 10);
// anche la copia di riserva: col file che manca il server riparte da quella, e il database «fresco» era quello di prima
for (const f of [uscita, uscita + '.riserva']) fs.rmSync(f, { force: true });
fs.mkdirSync(path.dirname(path.resolve(uscita)), { recursive: true });
const db = new DB(uscita);
db.createAccount('admin', 'prova1');
const pezzo = (id, up, r) => ({ id, n: 1, up, r, b: [], s: [], fs: 0 });
const trova = (quale) => Object.keys(ITEMS).find((id) => quale(ITEMS[id]) && !ITEMS[id].boss);
const CHI = [['Kaede', 'lama', 'fenice', 'm', 4, 9, 3], ['Ombrina', 'ombra', 'tigre', 'f', 3, 7, 2], ['Monachino', 'monaco', 'drago', 'm', 2, 5, 1], ['Mistichina', 'mistico', 'fenice', 'f', 4, 12, 4]];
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
  db.createChar('admin', c);
}

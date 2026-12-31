// L'impronta delle regole: dieci cifre che cambiano quando cambia un file di shared/. Il server la calcola all'avvio, `npm run godot:dati` la scrive in gioco.json, e il
// gioco se la porta dietro: se quella di chi entra è diversa dalla nostra, la sua copia è di un'altra versione (o il server è stato aggiornato senza rifare i dati) e
// glielo si dice, senza chiudergli la porta. A capo di Windows e di Linux contano uguale: la stessa cartella dà la stessa impronta su tutti e due.
import fs from 'fs';
import path from 'path';
import crypto from 'crypto';
import { fileURLToPath } from 'url';

const SHARED = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', 'shared');

export function improntaRegole(cartella = SHARED) {
  const h = crypto.createHash('sha1');
  for (const f of fs.readdirSync(cartella).filter(f => f.endsWith('.js')).sort()) h.update(f + '\n' + fs.readFileSync(path.join(cartella, f), 'utf8').replace(/\r\n/g, '\n'));
  return h.digest('hex').slice(0, 10);
}

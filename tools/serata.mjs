// Il riassunto di una serata di prova, dal file che il server tiene accanto ai salvataggi (data/segnalazioni.log): che cosa hanno scritto con /segnala, in quali errori è incappato il gioco di
// ognuno, e come girava su ogni computer.
//   npm run serata                      tutto quello che c'è
//   npm run serata -- 2026-12-31        da quel giorno in poi
//   npm run serata -- altrove/segnalazioni.log
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const dati = process.env.DATA_DIR || path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'data');
let file = path.join(dati, 'segnalazioni.log'), da = '';
for (const a of process.argv.slice(2)) if (/^\d{4}-\d\d/.test(a)) da = a; else file = a;

export function riassumi(righe) {
  const fuori = [], detti = righe.filter((v) => !v.tipo || v.tipo === 'detto'), quando = (v) => `${v.quando.slice(8, 10)}/${v.quando.slice(5, 7)} ${v.quando.slice(11, 16)}`;
  const chi = (v) => `${v.nome} (${v.classe}${v.via ? ', ' + v.via : ''}, livello ${v.liv})`;
  fuori.push(`CHE COSA HANNO SCRITTO: ${detti.length}`);
  for (const v of detti) fuori.push(`  ${quando(v)}  ${v.testo}`, `               ${chi(v)}, ${v.dove} (/tp ${v.x} ${v.z})${v.missione ? ', missione ' + v.missione : ''}${v.caduto ? ', a terra' : ''}`);

  const errori = new Map();
  for (const v of righe) for (const e of v.errori || []) {
    const m = /^(\d+)× /.exec(e), che = m ? e.slice(m[0].length) : e;
    const x = errori.get(che) || errori.set(che, { n: 0, chi: new Set(), prima: v }).get(che);
    x.n += m ? +m[1] : 1; x.chi.add(v.nome);
  }
  fuori.push('', `ERRORI DEL GIOCO: ${errori.size} diversi`);
  for (const [che, x] of [...errori].sort((a, b) => b[1].chi.size - a[1].chi.size || b[1].n - a[1].n)) {
    fuori.push(`  ${x.n}×  ${che}`, `       a ${[...x.chi].join(', ')}; la prima volta ${quando(x.prima)}, ${x.prima.dove} (/tp ${x.prima.x} ${x.prima.z})`);
  }

  const computer = new Map();
  for (const v of righe) if (v.client && v.client.scheda && v.client.mezzo > 0) {
    const k = `${v.account || v.nome}|${v.client.scheda}`, x = computer.get(k) || computer.set(k, { v, giri: [] }).get(k);
    x.v = v; x.giri.push(v);
  }
  fuori.push('', `I COMPUTER: ${computer.size}`);
  for (const { v, giri } of computer.values()) {
    const c = v.client, mezzi = giri.map((g) => g.client.mezzo).sort((a, b) => a - b), lento = giri.reduce((a, b) => (b.client.mezzo > a.client.mezzo ? b : a));
    fuori.push(`  ${v.account || v.nome}: ${c.scheda}, ${c.cpu || '?'}, ${c.ram ? Math.round(c.ram) + ' GB' : '?'}, ${c.sistema || '?'}, ${c.schermo}, grafica ${['bassa', 'media', 'alta'][c.qualita] || '?'}`,
      `       ${Math.round(1000 / mezzi[mezzi.length >> 1])} fotogrammi al secondo di solito, ${Math.round(1000 / lento.client.mezzo)} nel posto peggiore (${lento.dove}); un fotogramma su cento dura ${c.peggio} ms; `
      + `${c.velo ? `caricamento ${Math.round(c.velo)} s; ` : ''}linea ${c.linea} ms`);
  }
  return fuori;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  if (!fs.existsSync(file)) { console.log(`Niente da leggere: ${file} non c'è ancora.`); process.exit(0); }
  const righe = fs.readFileSync(file, 'utf8').split('\n').flatMap((r) => { try { return r.trim() ? [JSON.parse(r)] : []; } catch { return []; } }).filter((v) => v.quando && v.quando >= da);
  console.log(riassumi(righe).join('\n'));
}

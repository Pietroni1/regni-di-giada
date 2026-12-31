// Prova della storia dei tre Esattori (note/storia.md): la catena si salva per id e chi giocava da prima resta al suo posto; ogni apparizione arriva a chi è a quel punto, e solo a lui;
// il Vecchio Han dà il rimedio; la catena si gioca fino all'ultima consegna, campana compresa (lo scontro finale e la risposta li prova finale.mjs). Avvia da sé un server con un database temporaneo.
// Uso: node tools/prove/storia.mjs [porta]   (predefinita 4182)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '4182', 10);
const WebSocket = createRequire(path.join(RADICE, 'package.json'))('ws');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { newCharacter } = await prendi('server/world.js');
const { CATENA, MOBS } = await prendi('shared/data.js');
const { CATENA_DI_PRIMA } = await prendi('shared/missioni.js');
const attesa = (ms) => new Promise((ok) => setTimeout(ok, ms));

const DBF = path.join(os.tmpdir(), `regni-prova-storia-${PORTA}.json`);
const pulisci = () => { for (const f of [DBF, DBF + '.riserva']) fs.rmSync(f, { force: true }); };
pulisci();
const db = new DB(DBF);
const nuovo = (utente, nome, ritocca) => { db.createAccount(utente, 'prova'); const ch = newCharacter(nome, 'lama', 'fenice', 'm'); if (ritocca) ritocca(ch); db.createChar(utente, ch); };
nuovo('admin', 'Regista');
nuovo('ospite', 'Vicino');
// chi giocava da prima: nel salvataggio c'è solo il numero, contato sulla catena vecchia
const VECCHI = [[24, 'c25'], [34, 'c35'], [46, 'n04']];
VECCHI.forEach(([cat], i) => nuovo('vecchio' + i, 'Antico' + 'abc'[i], (ch) => { ch.lvl = 64; ch.mis = { cat, att: {}, gg: null }; }));
// chi l'aveva finita quando finiva a «Quelli alla porta»: la storia riprende da lì. Chi l'ha finita davvero no
nuovo('finito', 'Anticod', (ch) => { ch.lvl = 64; ch.mis = { cat: 0, id: 'fine', att: {}, gg: null }; });
nuovo('risposto', 'Anticoe', (ch) => { ch.lvl = 64; ch.mis = { cat: 0, id: 'fine', att: {}, gg: null, risposta: 'si' }; });
db.save ? db.save() : db.flush && db.flush();

const srv = spawn(process.execPath, ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: DBF }, stdio: ['ignore', 'pipe', 'pipe'] });
let detto = ''; srv.stdout.on('data', (d) => { detto += d; }); srv.stderr.on('data', (d) => { detto += d; });
const esiti = []; const verifica = (c, t) => { esiti.push(!!c); console.log((c ? 'OK  ' : 'NO  ') + t); };

class Bot {
  constructor(u) { this.u = u; this.log = []; this.ents = new Map(); this.x = 0; this.z = 0; }
  async entra() {
    for (let i = 0; i < 60; i++) {
      try { await new Promise((ok, no) => { this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`); this.ws.once('open', ok); this.ws.once('error', no); }); break; } catch { await attesa(300); }
    }
    this.ws.on('message', (d) => {
      let l; try { l = JSON.parse(d); } catch { return; }
      for (const m of Array.isArray(l) ? l : [l]) {
        this.log.push(m);
        if (m.t === 'v') { for (const i of m.a) this.ents.set(i.id, i); for (const id of m.r) this.ents.delete(id); }
        if (m.t === 'pos') { this.x = m.x; this.z = m.z; }
        if (m.t === 'mis') this.mis = m;
      }
    });
    this.ws.send(JSON.stringify({ t: 'login', user: this.u, pass: 'prova' }));
    const ch = await this.quando((m) => m.t === 'chars'); this.ws.send(JSON.stringify({ t: 'play', id: ch.list[0].id }));
    const e = await this.quando((m) => m.t === 'enter'); this.x = e.x; this.z = e.z; await this.quando((m) => m.t === 'mis'); return this;
  }
  async quando(f, ms = 9000, da = 0) { for (let t = 0; t < ms; t += 40) { const m = this.log.slice(da).find(f); if (m) return m; await attesa(40); } return null; }
  async cmd(c, ms = 160) { this.ws.send(JSON.stringify({ t: 'chat', m: c })); await attesa(ms); }
  apparse(da) { return this.log.slice(da).filter((m) => m.t === 'appare'); }
  png(ruolo) { let b = null, bd = 1e9; for (const e of this.ents.values()) if (e.k === 'n' && e.role === ruolo) { const d = Math.hypot(e.x - this.x, e.z - this.z); if (d < bd) { bd = d; b = e; } } return b; }
  async parla(ruolo) {
    for (let k = 0; k < 25 && !this.png(ruolo); k++) await attesa(120);
    const n = this.png(ruolo); if (!n) throw new Error('nessun PNG ' + ruolo);
    await this.cmd(`/tp ${n.x} ${n.z + 2}`, 420); const da = this.log.length; this.ws.send(JSON.stringify({ t: 'npc', id: n.id })); await attesa(450); this.npc = n; return this.log.slice(da);
  }
  async consegna(id) { this.ws.send(JSON.stringify({ t: 'mis', a: 'consegna', id, npc: this.npc.id })); await attesa(350); }
  async accetta(id) { this.ws.send(JSON.stringify({ t: 'mis', a: 'accetta', id, npc: this.npc.id })); await attesa(300); }
}

try {
  const A = await new Bot('admin').entra(), B = await new Bot('ospite').entra();
  // --- i dati
  verifica(CATENA.length === 57 && new Set(CATENA.map((m) => m.id)).size === 57, `la catena ha ${CATENA.length} missioni, tutte diverse`);
  verifica(CATENA_DI_PRIMA.every((id) => CATENA.some((m) => m.id === id)), 'le 46 di prima ci sono ancora');
  verifica(!CATENA.some((m) => m.ob.some((o) => o.tipo === 'uccidi' && o.mob.some((k) => /omote|nanashi|kotoba/i.test(MOBS[k].name)))), 'nessuna missione chiede di abbattere uno dei tre');
  // --- ogni apparizione, al suo momento
  await A.cmd('/level 70'); await A.cmd('/immortale');
  for (const m of CATENA.filter((q) => q.appare && q.appare.quando === 'pronta')) {
    const da = A.log.length, db_ = B.log.length;
    await A.cmd('/missione ' + m.id); const prima = A.apparse(da).length; await A.cmd('/missione fatta', 260);
    const v = A.apparse(da);
    verifica(prima === 0 && v.length === 1 && v[0].chi === m.appare.chi && v[0].b.length === m.appare.b.length && !B.apparse(db_).length, `${m.id} «${m.titolo}»: compare ${m.appare.chi} (${m.appare.b.length} battute), solo a chi ha la missione`);
  }
  const nomi = Object.fromEntries(CATENA.filter((q) => q.appare).map((q) => [q.id, null]));
  for (const id of ['c08', 'c28', 'c38']) { const da = A.log.length; await A.cmd('/missione ' + id); await A.cmd('/missione fatta', 260); nomi[id] = A.apparse(da)[0].noti.join(); }
  verifica(nomi.c08 === '' && nomi.c28 === 'omote' && nomi.c38 === 'omote,nanashi', `i nomi si scoprono uno per atto (al 8: «${nomi.c08}», al 33: ${nomi.c28}, al 48: ${nomi.c38})`);
  // --- il Vecchio Han
  await A.cmd('/missione n03'); await A.cmd('/tp bivacco', 900);
  const han = await A.parla('veterano');
  verifica(han.some((m) => m.t === 'dialog' && /lisce/.test(m.m)) && A.mis.a.find((x) => x.id === 'n03')?.ok, 'il Vecchio Han finisce il racconto: n03 completa');
  const ancora = await A.parla('veterano');
  verifica(ancora.some((m) => m.t === 'dialog' && !/lisce/.test(m.m)), 'e la volta dopo torna alle sue solite frasi');
  // --- il finale
  await A.cmd('/tp fenice', 900); await A.cmd('/missione n04');
  await A.parla('scrivano'); await A.consegna('n04');
  verifica(A.mis.pross?.id === 'n05' || A.mis.pross?.ti === 'Quelli alla porta' || A.mis.cat === CATENA.length - 1, 'consegnata «Tre copie», tocca a «Quelli alla porta»');
  await A.parla('scrivano'); await A.accetta('n05'); await A.parla('guida');
  const da = A.log.length; await A.consegna('n05');
  const f = A.apparse(da);
  verifica(f.length === 1 && f[0].chi === 'tutti' && f[0].b.at(-1)[0] === 'Con comodo.', 'all\'ultima consegna compaiono tutti e tre');
  verifica(CATENA[A.mis.cat]?.id === 'n06' && A.mis.fuori === 'tre', 'poi comincia il finale, e i tre aspettano fuori dalla porta');
  await A.cmd('/risposta no'); await A.cmd('/missione n11'); await A.cmd('/campana', 400); await A.parla('maestro'); await A.consegna('n11');
  verifica(A.mis.cat === CATENA.length && A.mis.tot === CATENA.length && A.mis.fuori === 'no', `suonata la campana la catena è finita (${A.mis.cat}/${A.mis.tot})`);
  // --- /appare, solo per i Game Master
  const x = A.log.length, y = B.log.length; for (const c of ['omote', 'nanashi', 'kotoba', 'tutti']) { await A.cmd('/appare ' + c); await B.cmd('/appare ' + c); }
  verifica(A.apparse(x).map((m) => m.chi).join() === 'omote,nanashi,kotoba,tutti' && !B.apparse(y).length, '/appare funziona, e solo per i Game Master');
  // --- chi giocava da prima
  for (let i = 0; i < VECCHI.length; i++) {
    const v = await new Bot('vecchio' + i).entra(); const id = (CATENA[v.mis.cat] || {}).id;
    verifica(id === VECCHI[i][1], `salvataggio di prima al numero ${VECCHI[i][0]}: riparte da ${id} «${(CATENA[v.mis.cat] || {}).titolo}»`); v.ws.close();
  }
  const vf = await new Bot('finito').entra(), vr = await new Bot('risposto').entra();
  verifica(CATENA[vf.mis.cat]?.id === 'n06', 'chi l\'aveva finita prima che ci fosse il finale lo trova ad aspettarlo'); verifica(vr.mis.cat === CATENA.length && vr.mis.fuori === 'si', 'chi ha già risposto resta alla fine');
  vf.ws.close(); vr.ws.close();
  const da2 = A.log.length; A.ws.close(); await attesa(500); const A2 = await new Bot('admin').entra();
  verifica(A2.mis.cat === CATENA.length && da2 > 0, 'chi rientra a storia finita la ritrova finita');
  A2.ws.close(); B.ws.close();
} catch (e) { verifica(false, 'prova interrotta: ' + e.message + '\n' + detto.slice(-600)); }
srv.kill(); await attesa(400); pulisci();
console.log(`\n${esiti.filter(Boolean).length}/${esiti.length} verifiche riuscite`);
process.exit(esiti.every(Boolean) ? 0 : 1);

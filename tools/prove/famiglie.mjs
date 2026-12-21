// Prova delle famiglie nuove delle zone alte (Armi dei Caduti sull'Altopiano, Micelio nella Selva, Serpi delle Dune
// nella Distesa): dati, figure del client, nascita nel mondo, lanci, uccisione, trofei, incarichi.
// Avvia da sé un server con un database temporaneo.
// Uso: node tools/prove/famiglie.mjs [porta]   (predefinita 3982)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '3982', 10);
const require = createRequire(path.join(RADICE, 'package.json'));
const WebSocket = require('ws');
const { DB } = await import(path.join(RADICE, 'server/db.js'));
const { newCharacter, World } = await import(path.join(RADICE, 'server/world.js'));
const { MOBS, ITEMS } = await import(path.join(RADICE, 'shared/data.js'));
const { MAPPE } = await import(path.join(RADICE, 'shared/mappe.js'));
const { MISSIONI } = await import(path.join(RADICE, 'shared/missioni.js'));

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));

const FAMIGLIE = {
  armi: { tipi: ['lama_errante', 'lancia_errante', 'stendardo_caduti'], elite: 'stendardo_caduti', lancia: 'lancia_errante', trofeo: 'scheggia_lama', liv: [20, 27] },
  funghi: { tipi: ['fungo_saltatore', 'fungo_sporifero', 'patriarca_micelio'], elite: 'patriarca_micelio', lancia: 'fungo_sporifero', trofeo: 'cappella_fungo', liv: [30, 40], mappa: 'selva' },
  serpi: { tipi: ['serpe_dune', 'serpe_sputabraci', 'cobra_eclissi'], elite: 'cobra_eclissi', lancia: 'serpe_sputabraci', trofeo: 'pelle_serpe', liv: [40, 50], mappa: 'distesa' },
};
const TUTTI = Object.values(FAMIGLIE).flatMap((f) => f.tipi);

// ------------------------------------------------------------------ senza server
console.log('Dati');
verifica('le nove creature esistono', TUTTI.every((t) => MOBS[t]), TUTTI.filter((t) => !MOBS[t]).join(','));
for (const [nome, f] of Object.entries(FAMIGLIE)) {
  verifica(`${nome}: livelli della zona`, f.tipi.every((t) => MOBS[t].lvl >= f.liv[0] && MOBS[t].lvl <= f.liv[1]), f.tipi.map((t) => MOBS[t].lvl).join('/'));
  verifica(`${nome}: una sola élite, con un lancio ad area`, f.tipi.filter((t) => MOBS[t].hp >= 1000).join() === f.elite && MOBS[f.elite].cast && MOBS[f.elite].cast.raggio > 0);
  verifica(`${nome}: chi tira da lontano ha un lancio da interrompere`, MOBS[f.lancia].ranged && MOBS[f.lancia].cast && !MOBS[f.lancia].cast.raggio);
  verifica(`${nome}: il trofeo esiste e lo lasciano tutti`, !!ITEMS[f.trofeo] && f.tipi.every((t) => MOBS[t].drops.some((d) => d[0] === f.trofeo)));
  verifica(`${nome}: ogni bottino è un oggetto vero`, f.tipi.every((t) => MOBS[t].drops.every((d) => ITEMS[d[0]])));
  if (f.mappa) verifica(`${nome}: hanno i loro branchi nella mappa`, f.tipi.every((t) => MAPPE[f.mappa].branchi.some((b) => b[0] === t)));
}
const inc = ['g_lame', 'g_funghi', 'g_serpi'].map((id) => MISSIONI[id]);
verifica('i tre incarichi esistono e parlano di creature vere', inc.every((m) => m && m.ob.every((o) => (o.mob || []).every((t) => MOBS[t]) && (!o.item || ITEMS[o.item]))));
const gd = fs.readFileSync(path.join(RADICE, 'godot/script/famiglie.gd'), 'utf8');
verifica('il client ha una figura per ognuna', TUTTI.every((t) => gd.includes(`"${t}":`)), TUTTI.filter((t) => !gd.includes(`"${t}":`)).join(','));
const modelli = [...new Set(TUTTI.map((t) => MOBS[t].model))];
verifica('e un ripiego per i tre modelli', modelli.every((m) => gd.includes(`"${m}":`)), modelli.join(','));
const dati = path.join(RADICE, 'godot/dati/gioco.json');
if (fs.existsSync(dati)) {
  const g = JSON.parse(fs.readFileSync(dati, 'utf8'));
  verifica('gioco.json le porta (npm run godot:dati)', TUTTI.every((t) => g.MOBS[t]) && Object.values(FAMIGLIE).every((f) => g.ITEMS[f.trofeo]));
}

// ------------------------------------------------------------------ nascita nel mondo (senza rete)
console.log('\nNascita');
const FILE = path.join(os.tmpdir(), `regni-prova-famiglie-${PORTA}.json`);
try { fs.unlinkSync(FILE); } catch {}
{
  const w = new World(new DB(FILE + '.conta'), { rates: { exp: 1, drop: 1, tael: 1 }, pvp: false });
  const n = {};
  for (const e of w.ents.values()) if (e.kind === 'mob') n[e.type] = (n[e.type] || 0) + 1;
  verifica('nascono tutte', TUTTI.every((t) => n[t] > 0), TUTTI.map((t) => `${t} ${n[t] || 0}`).join(', '));
  verifica('i branchi di prima ci sono ancora', n.soldato_terracotta >= 50 && n.lanciere_bronzo >= 20 && n.lupo_canne >= 40 && n.sciacallo_dune >= 40);
  const armi = [...w.ents.values()].filter((e) => e.kind === 'mob' && FAMIGLIE.armi.tipi.includes(e.type));
  verifica("le Armi dei Caduti stanno sull'Altopiano", armi.every((e) => Math.hypot(e.x, e.z - 10) < 100), String(armi.length));
  // il Vegliardo delle Nevi (élite sulla neve attorno al Borgo dell'Aurora; figura: lo yeti importato)
  const { LUOGHI } = await import(path.join(RADICE, 'shared/luoghi.js'));
  const borgo = LUOGHI.find((l) => l.id === 'borgo');
  const vegliardi = [...w.ents.values()].filter((e) => e.kind === 'mob' && e.type === 'vegliardo_nevi');
  const v = MOBS.vegliardo_nevi;
  verifica('il Vegliardo delle Nevi è una élite con un lancio ad area', !!v && v.hp >= 1000 && v.cast && v.cast.raggio > 0 && !!ITEMS.vello_nevi);
  verifica('due Vegliardi sulla neve attorno al Borgo, fuori dalla sua quiete', vegliardi.length === 2
    && vegliardi.every((e) => { const d = Math.hypot(e.x - borgo.x, e.z - borgo.z); return d > borgo.quiete && d < borgo.neve.r1 + 6; }),
    vegliardi.map((e) => `${e.x.toFixed(0)},${e.z.toFixed(0)}`).join(' '));
  verifica("c'è l'incarico dei Vegliardi", !!MISSIONI.g_nevi);
  try { fs.unlinkSync(FILE + '.conta'); } catch {}
}

// ------------------------------------------------------------------ con il server
function database() {
  const db = new DB(FILE);
  db.createAccount('admin', 'prova');
  db.createChar('admin', newCharacter('Custode', 'lama', 'fenice', 'm'));
  db.save();
}
async function avvia() {
  const srv = spawn(process.execPath, [path.join(RADICE, 'server/index.js')], {
    cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: FILE, GM_ACCOUNTS: 'admin' }, stdio: ['ignore', 'pipe', 'pipe'],
  });
  let err = '';
  srv.stderr.on('data', (d) => { err += d; process.stderr.write(d); });
  await new Promise((ok, no) => {
    srv.stdout.on('data', (d) => { if (String(d).includes('server avviato')) ok(); });
    srv.on('exit', (c) => no(new Error('server chiuso ' + c + err)));
  });
  return srv;
}
class Bot {
  constructor(user) { this.user = user; this.log = []; this.attese = []; this.ents = new Map(); this.me = {}; }
  async entra() {
    this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`);
    await new Promise((ok) => this.ws.on('open', ok));
    this.ws.on('message', (raw) => this.ricevi(JSON.parse(raw)));
    this.manda({ t: 'login', user: this.user, pass: 'prova' });
    const ch = await this.aspetta((m) => m.t === 'chars');
    this.manda({ t: 'play', id: ch.list[0].id });
    await this.aspetta((m) => m.t === 'enter');
    await attesa(300);
  }
  ricevi(m) {
    this.log.push(m);
    if (m.t === 'v') {
      for (const i of m.a || []) this.ents.set(i.id, i);
      for (const id of m.r || []) this.ents.delete(id);
    }
    if (m.t === 'me' || m.t === 'r') Object.assign(this.me, m);
    for (const w of [...this.attese]) if (w.f(m)) { this.attese.splice(this.attese.indexOf(w), 1); w.ok(m); }
  }
  aspetta(f, ms = 15000) {
    return new Promise((ok, no) => {
      const w = { f, ok };
      this.attese.push(w);
      setTimeout(() => { const i = this.attese.indexOf(w); if (i >= 0) { this.attese.splice(i, 1); no(new Error(`${this.user}: attesa scaduta`)); } }, ms);
    });
  }
  manda(m) { this.ws.send(JSON.stringify(m)); }
  async cmd(c, ms = 300) { this.manda({ t: 'chat', m: c }); await attesa(ms); }
  esci() { try { this.ws.close(); } catch {} }
}

let srv = null;
try {
  console.log('\nIn gioco');
  database();
  srv = await avvia();
  const gm = new Bot('admin');
  await gm.entra();
  await gm.cmd('/level 50');
  await gm.cmd('/tp -228 -228', 600);          // la radura libera
  for (const [nome, f] of Object.entries(FAMIGLIE)) {
    // chi tira da lontano comincia un lancio col suo nome
    const lancio = gm.aspetta((m) => m.t === 'fx' && m.k === 'mcast' && m.n === MOBS[f.lancia].cast.name, 20000).catch(() => null);
    await gm.cmd(`/spawn ${f.lancia} 1 4`, 500);
    const visto = await lancio;
    verifica(`${nome}: ${MOBS[f.lancia].name} lancia «${MOBS[f.lancia].cast.name}»`, !!visto);
    await gm.cmd('/uccidi', 500);
    await gm.cmd('/heal');
    await gm.cmd('/invisibile');                 // per il resto i mostri non devono abbattere il personaggio di prova
    // l'élite: ha la Postura, muore, dà esperienza
    await gm.cmd(`/spawn ${f.elite} 1 3`, 600);
    const el = [...gm.ents.values()].find((e) => e.k === 'm' && e.ty === f.elite);
    verifica(`${nome}: ${MOBS[f.elite].name} nasce con la Postura`, !!el && el.po === 100, el ? `po ${el.po}` : 'niente');
    const exp0 = gm.me.exp;
    await gm.cmd('/uccidi', 700);
    verifica(`${nome}: abbattuta dà esperienza`, gm.me.exp > exp0 || gm.me.lvl > 50, `${exp0} → ${gm.me.exp}`);
    // i trofei cadono (venti creature del branco: almeno uno)
    const prima = [...gm.ents.values()].filter((e) => e.k === 'd' && e.it === f.trofeo).length;
    await gm.cmd(`/spawn ${f.tipi[0]} 20 5`, 700);
    for (let i = 0; i < 20; i++) await gm.cmd('/uccidi', 120);
    await attesa(500);
    const dopo = [...gm.ents.values()].filter((e) => e.k === 'd' && e.it === f.trofeo).length;
    verifica(`${nome}: il trofeo cade (${ITEMS[f.trofeo].name})`, dopo > prima, `${prima} → ${dopo}`);
    await gm.cmd('/invisibile');                 // di nuovo visibile per il lancio della famiglia dopo
    await gm.cmd('/heal');
  }
  gm.esci();
} catch (e) {
  fallite++;
  console.error('ERRORE', e);
} finally {
  if (srv) srv.kill();
  try { fs.unlinkSync(FILE); } catch {}
}
console.log(`\n${fatte - fallite} di ${fatte} verifiche superate${fallite ? ` — ${fallite} FALLITE` : ''}.`);
process.exit(fallite ? 1 : 0);

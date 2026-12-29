// Prova del cielo (shared/cielo.js, server/cielo.js): l'ora del giorno e il tempo per zona.
// Avvia da sé due server con un database temporaneo: uno normale (messaggio all'ingresso, comandi /ora e /meteo, chi
// non è GM può solo leggere) e uno con l'orologio accelerato (l'ora avanza e il tempo cambia da sé, zona per zona).
// In testa le verifiche senza server: le ore, i testi e la tabella del client (godot/script/cielo.gd).
// Uso: node tools/prove/cielo.mjs [porta]   (predefinita 3984; usa anche la porta dopo)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '3984', 10);
const require = createRequire(path.join(RADICE, 'package.json'));
const WebSocket = require('ws');
const { DB } = await import(pathToFileURL(path.join(RADICE, 'server/db.js')).href);
const { newCharacter } = await import(pathToFileURL(path.join(RADICE, 'server/world.js')).href);
const { CIELO, fattoreNotte, oraTesto } = await import(pathToFileURL(path.join(RADICE, 'shared/data.js')).href);

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));

// ------------------------------------------------------------------ senza server
console.log('Dati e ore');
verifica('notte piena a mezzanotte, giorno pieno a mezzogiorno', fattoreNotte(0) === 1 && fattoreNotte(12) === 0);
verifica('alba e tramonto sono rampe', fattoreNotte(6) > 0.3 && fattoreNotte(6) < 0.7 && fattoreNotte(19) > 0.3 && fattoreNotte(19) < 0.7);
verifica('le ore fuori da 0-24 si riportano', fattoreNotte(36) === 0 && fattoreNotte(-1) === 1);
verifica('testo delle ore', oraTesto(14.09) === '14:05' && oraTesto(0) === '00:00' && oraTesto(23.999) === '23:59');
const tempi = Object.keys(CIELO.meteo);
verifica('ogni zona usa solo tempi che esistono e ha il sereno', Object.values(CIELO.zone).every((z) => Object.keys(z.meteo).every((t) => tempi.includes(t)) && z.meteo.sereno > 0));
const gd = fs.readFileSync(path.join(RADICE, 'godot/script/cielo.gd'), 'utf8');
const nelClient = [...gd.slice(gd.indexOf('const METEO'), gd.indexOf('const CHIAVI')).matchAll(/^\t"([a-z]+)":/gm)].map((m) => m[1]);
verifica('il client sa disegnare tutti i tempi', tempi.every((t) => nelClient.includes(t)), tempi.filter((t) => !nelClient.includes(t)).join(','));
const dati = path.join(RADICE, 'godot/dati/gioco.json');
if (fs.existsSync(dati)) {
  const g = JSON.parse(fs.readFileSync(dati, 'utf8'));
  verifica('gioco.json porta la tabella del cielo (npm run godot:dati)', !!g.CIELO && g.CIELO.giornoMin === CIELO.giornoMin && Object.keys(g.CIELO.zone).length === Object.keys(CIELO.zone).length);
}

// ------------------------------------------------------------------ con il server
function database(file) {
  for (const f of [file, file + '.riserva']) fs.rmSync(f, { force: true });
  const db = new DB(file);
  db.createAccount('admin', 'prova');
  db.createAccount('ospite', 'prova');
  db.createChar('admin', newCharacter('Custode', 'lama', 'fenice', 'm'));
  db.createChar('ospite', newCharacter('Viandante', 'negromante', 'tigre', 'f'));
  db.save();
}

async function avvia(porta, file, velocita = 1) {
  const argomenti = velocita !== 1 ? ['--import', './tools/sim/orologio.mjs'] : [];
  const srv = spawn(process.execPath, [...argomenti, path.join(RADICE, 'server/index.js')], {
    cwd: RADICE, env: { ...process.env, PORT: String(porta), DB_FILE: file, SIM_VELOCITA: String(velocita) }, stdio: ['ignore', 'pipe', 'pipe'],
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
  constructor(user, porta) { this.user = user; this.porta = porta; this.log = []; this.attese = []; this.cieli = []; }
  async entra() {
    this.ws = new WebSocket(`ws://127.0.0.1:${this.porta}/ws`);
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
    if (m.t === 'cielo') this.cieli.push({ ...m, quando: Date.now() });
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
  // manda un comando di chat e restituisce le righe di sistema arrivate in risposta
  async cmd(c) {
    const da = this.log.length;
    this.manda({ t: 'chat', m: c });
    await attesa(300);
    return this.log.slice(da).filter((m) => m.t === 'sys').map((m) => m.m).join(' | ');
  }
  get cielo() { return this.cieli[this.cieli.length - 1]; }
  esci() { try { this.ws.close(); } catch {} }
}

const F1 = path.join(os.tmpdir(), `regni-prova-cielo-${PORTA}.json`);
const F2 = path.join(os.tmpdir(), `regni-prova-cielo-${PORTA + 1}.json`);
let s1 = null, s2 = null;
try {
  console.log('\nServer: ingresso e comandi');
  database(F1);
  s1 = await avvia(PORTA, F1);
  const gm = new Bot('admin', PORTA), osp = new Bot('ospite', PORTA);
  await gm.entra();
  await osp.entra();
  const c0 = osp.cielo;
  verifica('all\'ingresso arriva il cielo', !!c0 && typeof c0.h === 'number' && c0.g === CIELO.giornoMin * 60, c0 ? `h ${c0.h}, g ${c0.g}` : 'niente');
  verifica('il server parte all\'ora stabilita', !!c0 && Math.abs(c0.h - CIELO.oraInizio) < 0.2);
  verifica('si comincia col sereno in tutte le zone', !!c0 && Object.keys(CIELO.zone).every((z) => c0.m[z] === 'sereno'));

  let r = await osp.cmd('/ora');
  verifica('chiunque può chiedere l\'ora', /Sono le 0?9:\d\d/.test(r), r);
  const n0 = osp.cieli.length;
  r = await osp.cmd('/ora 22');
  verifica('chi non è GM non la cambia', osp.cieli.length === n0 && /Sono le/.test(r), r);
  r = await osp.cmd('/meteo neve');
  verifica('chi non è GM non cambia il tempo', osp.cieli.length === n0 && /Tempo:/.test(r), r);

  await gm.cmd('/ora 22');
  verifica('il GM mette l\'ora e la sanno tutti', Math.abs(osp.cielo.h - 22) < 0.05 && Math.abs(gm.cielo.h - 22) < 0.05 && osp.cielo.g > 0, `h ${osp.cielo.h}`);
  await gm.cmd('/ora ferma');
  verifica('/ora ferma', osp.cielo.g === 0 && Math.abs(osp.cielo.h - 22) < 0.05);
  await gm.cmd('/ora 6,5');
  verifica('con l\'ora ferma /ora N resta ferma', osp.cielo.g === 0 && Math.abs(osp.cielo.h - 6.5) < 0.01, `h ${osp.cielo.h}`);
  await gm.cmd('/ora vai');
  verifica('/ora vai', osp.cielo.g > 0 && Math.abs(osp.cielo.h - 6.5) < 0.05);
  r = await gm.cmd('/ora 30');
  verifica('un\'ora che non esiste viene respinta', /Uso:/.test(r) && Math.abs(osp.cielo.h - 6.5) < 0.05, r);

  await gm.cmd('/meteo pioggia selva');
  verifica('/meteo tempo zona tocca solo quella zona', osp.cielo.m.selva === 'pioggia' && osp.cielo.m.piana === 'sereno');
  await gm.cmd('/meteo neve');
  verifica('/meteo tempo vale dappertutto', Object.keys(CIELO.zone).every((z) => osp.cielo.m[z] === 'neve'));
  r = await gm.cmd('/meteo grandine');
  verifica('un tempo che non esiste viene respinto', /Tempi:/.test(r) && osp.cielo.m.piana === 'neve', r);
  r = await gm.cmd('/meteo pioggia luna');
  verifica('una zona che non esiste viene respinta', /Zone:/.test(r) && osp.cielo.m.piana === 'neve', r);
  await gm.cmd('/meteo auto');
  verifica('/meteo auto rimette il tempo di prima', Object.keys(CIELO.zone).every((z) => osp.cielo.m[z] === 'sereno'));

  // chi entra dopo trova l'ora e il tempo di adesso
  await gm.cmd('/ora 3 ferma');
  await gm.cmd('/meteo temporale piana');
  osp.esci();
  await attesa(400);
  const dopo = new Bot('ospite', PORTA);
  await dopo.entra();
  verifica('chi entra dopo trova ora e tempo di adesso', !!dopo.cielo && Math.abs(dopo.cielo.h - 3) < 0.01 && dopo.cielo.g === 0 && dopo.cielo.m.piana === 'temporale');
  gm.esci(); dopo.esci();
  s1.kill(); s1 = null;

  console.log('\nServer con l\'orologio accelerato (×120): il tempo passa da sé');
  database(F2);
  s2 = await avvia(PORTA + 1, F2, 120);
  const b = new Bot('admin', PORTA + 1);
  await b.entra();
  const primo = b.cielo;
  await attesa(9000);      // 9 s veri = 18 minuti di gioco… del server: 9 ore del cielo
  const visti = b.cieli;
  const ultimo = b.cielo;
  const atteso = (primo.h + (ultimo.quando - primo.quando) / 1000 * 120 / (CIELO.giornoMin * 60) * 24) % 24;
  const scarto = Math.min(Math.abs(ultimo.h - atteso), 24 - Math.abs(ultimo.h - atteso));
  verifica('l\'ora avanza: un giorno in ' + CIELO.giornoMin + ' minuti', scarto < 0.4, `da ${oraTesto(primo.h)} a ${oraTesto(ultimo.h)}, attese ${oraTesto(atteso)}`);
  verifica('il cielo viene ripetuto a tutti ogni tanto', visti.length >= 10, `${visti.length} messaggi`);
  const cambi = new Set();
  let tuttiLeciti = true;
  for (const c of visti) for (const z of Object.keys(CIELO.zone)) {
    if (c.m[z] !== 'sereno') cambi.add(z);
    if (!(c.m[z] in CIELO.zone[z].meteo)) tuttiLeciti = false;
  }
  verifica('il tempo cambia da sé', cambi.size >= 3, `zone cambiate: ${[...cambi].join(', ')}`);
  verifica('ogni zona ha solo i suoi tempi', tuttiLeciti);
  verifica('le zone non cambiano tutte insieme', visti.some((c) => new Set(Object.values(c.m)).size > 1));
  b.esci();
} catch (e) {
  fallite++;
  console.error('ERRORE', e);
} finally {
  if (s1) s1.kill();
  if (s2) s2.kill();
  for (const f of [F1, F2]) for (const g of [f, f + '.riserva']) fs.rmSync(g, { force: true });
}
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

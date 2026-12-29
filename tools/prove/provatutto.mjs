// Prova di «Prova tutto»: ogni comando dei pulsanti del pannello (godot/script/pannello_prova.gd) scritto davvero al server, che
// deve capirlo e farlo; poi la partita in solitaria con due copie del gioco (la seconda è un altro giocatore) e i personaggi pronti.
// Avvia da sé un server in solitaria con un database temporaneo.   Uso: node tools/prove/provatutto.mjs [porta]
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '3994', 10);
const WebSocket = createRequire(path.join(RADICE, 'package.json'))('ws');
let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  if (!ok || extra) console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));

// un server come quello del pacchetto: stessi file, la sua config
const CASA = fs.mkdtempSync(path.join(os.tmpdir(), 'regni-provatutto-'));
for (const d of ['server', 'shared']) fs.cpSync(path.join(RADICE, d), path.join(CASA, d), { recursive: true });
fs.symlinkSync(path.join(RADICE, 'node_modules'), path.join(CASA, 'node_modules'), 'junction');
fs.writeFileSync(path.join(CASA, 'package.json'), '{"type":"module"}');
fs.writeFileSync(path.join(CASA, 'server/config.json'), JSON.stringify({ port: PORTA, gmAccounts: ['giocatore', 'giocatore2'], maxCharsPerAccount: 12, personaggiPronti: true }));
const srv = spawn(process.execPath, [path.join(CASA, 'server/index.js')], { env: { ...process.env, SOLO: '1', PORT: String(PORTA), DB_FILE: path.join(CASA, 'salvataggi/solitaria.json') }, stdio: 'inherit' });
let uscito = null;
srv.on('exit', (c) => { uscito = c; });
const fine = async () => { srv.kill(); for (let i = 0; i < 60 && uscito === null; i++) await attesa(50); fs.rmSync(CASA, { recursive: true, force: true }); };

class Cliente {
  constructor() { this.msg = []; this.pos = null; this.io = {}; this.inv = null; }
  apri() {
    return new Promise((ok, no) => {
      this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`);
      this.ws.on('open', ok); this.ws.on('error', no);
      this.ws.on('message', (d) => {
        const m = JSON.parse(d);
        this.msg.push(m);
        if (m.t === 'pos' || m.t === 'enter') this.pos = m;
        if (m.t === 'me') Object.assign(this.io, m);
        if (m.t === 'inv') this.inv = m;
      });
    });
  }
  manda(o) { this.ws.send(JSON.stringify(o)); }
  async aspetta(quale, ms = 4000) { const fino = Date.now() + ms; for (;;) { const m = this.msg.find(quale); if (m || Date.now() > fino) return m; await attesa(20); } }
  async entra() {
    this.manda({ t: 'login', user: 'giocatore', pass: 'solitaria' });
    let m = await this.aspetta((x) => x.t === 'auth_ok' || x.t === 'auth_err');
    if (m.t === 'auth_err') { this.msg = []; this.manda({ t: 'register', user: 'giocatore', pass: 'solitaria' }); m = await this.aspetta((x) => x.t === 'auth_ok' || x.t === 'auth_err'); }
    this.utente = m.user; this.gm = m.gm;
    this.lista = (await this.aspetta((x) => x.t === 'chars')).list;
  }
  async gioca(nome) { this.manda({ t: 'play', id: this.lista.find((c) => c.name === nome).id }); await this.aspetta((x) => x.t === 'enter'); await attesa(250); }
  /** Scrive un comando e restituisce quello che il server ha risposto. */
  async di(c, ms = 90) { this.msg = []; this.manda({ t: 'chat', m: c }); await attesa(ms); return this.msg.filter((m) => m.t === 'sys' || m.t === 'err').map((m) => m.m).join(' | '); }
}

for (let i = 0; ; i++) { const c = new Cliente(); try { await c.apri(); c.ws.close(); break; } catch (e) { if (i > 80) { console.error('il server non parte:', e.message, uscito, fs.existsSync(path.join(CASA, 'salvataggi/server.log')) ? fs.readFileSync(path.join(CASA, 'salvataggi/server.log'), 'utf8') : ''); process.exit(1); } await attesa(100); } }
const a = new Cliente(); await a.apri(); await a.entra();
verifica('il primo è «giocatore», Game Master', a.utente === 'giocatore' && a.gm === 1);
verifica('trova quattro personaggi pronti, uno per classe', a.lista.length === 4 && new Set(a.lista.map((c) => c.cls)).size === 4 && a.lista.every((c) => c.lvl === 60), a.lista.map((c) => `${c.name} ${c.cls} ${c.lvl}`).join(', '));
await a.gioca('Kaede');
const b = new Cliente(); await b.apri(); await b.entra();
verifica('la seconda copia entra come un altro giocatore', b.utente === 'giocatore2' && b.gm === 1 && a.ws.readyState === 1);
verifica('coi suoi personaggi pronti', b.lista.length === 4 && !b.lista.some((c) => a.lista.some((d) => d.name === c.name)), b.lista.map((c) => c.name).join(', '));
await b.gioca('Akane');
await b.di('/tp Kaede'); await attesa(400);
verifica('i due si vedono', a.msg.some((m) => JSON.stringify(m).includes('Akane')) || b.msg.some((m) => JSON.stringify(m).includes('Kaede')));
a.msg = []; b.msg = [];
a.manda({ t: 'chat', m: '/invita Akane' }); const inv = await b.aspetta((m) => /party|invito|pinv/i.test(m.t) || JSON.stringify(m).includes('gruppo'), 1500);
verifica('l\'invito nel gruppo arriva', !!inv, inv ? inv.t : '');
b.ws.close();

// ogni pulsante del pannello
const testo = fs.readFileSync(path.join(RADICE, 'godot/script/pannello_prova.gd'), 'utf8').split('const PAGINE')[1].split('const PORTANO')[0];
// … più quelli della pagina delle armi leggendarie, che il pannello compone da sé (`_anime`): i suoi pulsanti, e un'arma per ognuna della classe
const { ANIME } = await import('../../shared/anime.js');
const anime = fs.readFileSync(path.join(RADICE, 'godot/script/pannello_prova.gd'), 'utf8').split('func _anime()')[1].split('\nfunc ')[0];
const pulsanti = [...(testo + anime).matchAll(/\["([^"]+)", "(\/[^"]+)"\]/g)].map((m) => [m[1], m[2]])
  .concat(Object.values(ANIME).filter((q) => q.cls === 'lama').map((q) => [q.nome, `/anima ${q.id}`]));
verifica('il pannello ha i suoi pulsanti', pulsanti.length > 90, `${pulsanti.length}`);
const ROTTO = /sconosciut|inesistente|Uso:|non trovat|Nessun mostro|Nessuno con|Nessun boss|disponibili:|Boss: |Prove: |Serve il livello|Destinazione|Zone:|Tempi:/i;
await a.di('/immortale'); await a.di('/invisibile');
for (const [nome, comandi] of pulsanti) {
  if (/^\/(vita 0|immortale|invisibile)/.test(comandi)) continue;                      // la morte alla fine; i due interruttori sono già accesi
  if (comandi.startsWith('/boss vita') || comandi === '/boss furia') await a.di('/vicino generale');
  if (comandi === '/prova boss') await a.di('/prova cripta 2', 200);
  if (comandi === '/titolo spezzacolossi') await a.di('/impresa spezzacolossi');
  let r = '', aperta = false;
  for (const c of comandi.split(';')) if (!/^\/(invisibile|immortale)$/.test(c)) r += (await a.di(c, /^\/prova/.test(c) ? 220 : 60)) + ' ';
  if (/^\/(vicino|sfida|presso|prova boss)/.test(comandi) && !a.msg.some((m) => m.t === 'guarda')) r += 'Uso: non dice alla visuale dove girarsi';
  if (/^\/prova [cfg]/.test(comandi)) { aperta = a.msg.some((m) => m.t === 'dg_start' && comandi.includes(m.dg)); if (!aperta) r += 'Uso: la Prova non si è aperta'; }
  verifica(`${nome}: ${comandi}`, !ROTTO.test(r) && uscito === null, ROTTO.test(r) ? r.trim().slice(0, 160) : '');
}
await a.di('/prova esci', 200);
await a.di('/immortale');
a.msg = []; a.manda({ t: 'chat', m: '/vita 0' });
verifica('si cade, e arriva la schermata di chi cade', !!(await a.aspetta((m) => m.t === 'dead', 2000)));
await attesa(200);
a.manda({ t: 'respawn', mode: 'qui' }); await attesa(300);

// un personaggio nuovo, fatto crescere col pulsante
a.manda({ t: 'scelta' }); await attesa(300);
a.msg = []; a.manda({ t: 'create', name: 'Provetta', cls: 'ombra', kd: 'tigre', sex: 'f' }); await a.aspetta((m) => m.t === 'creato');
a.lista = (await a.aspetta((m) => m.t === 'chars')).list;
await a.gioca('Provetta');
for (const liv of [20, 40, 60]) {
  const r = await a.di(`/pronto ${liv}`, 250);
  const me = a.msg.filter((m) => m.t === 'me').pop() || a.io, eq = a.inv.eq;
  verifica(`«Pronti a tutto» al livello ${liv}`, /Pronti/.test(r) && ['weapon', 'head', 'body', 'feet'].every((s) => eq[s] && eq[s].r === 4), `${eq.weapon.id}+${eq.weapon.up}, ${eq.body.id}, livello ${me.lvl ?? '?'}`);
}
a.ws.close();
await attesa(200);
console.log(`${fatte - fallite} di ${fatte} verifiche superate.`);
await fine();
process.exit(fallite ? 1 : 0);

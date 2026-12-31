// Prova del filo stretto (server/filo.js; note/server.md, «Il filo stretto»): quanto passa verso chi gioca, e che ci arrivi tutto.
//  · chi non lo chiede (`{t:'eco'}` senza `z`: i client di prima, i bot) riceve testo, come sempre; chi lo chiede riceve testo fino all'accesso, poi solo pacchi;
//  · srotolati, i pacchi sono le stesse notizie di chi gli sta accanto e legge il testo: ogni riga è un messaggio, in ordine, nessuno perso;
//  · quanto si risparmia: due giocatori fermi nello stesso prato in mezzo ai mostri, misurati insieme;
//  · chi viene mandato fuori legge il perché prima della chiusura; chi stacca la spina a metà non disturba nessuno; `FILO=largo` spegne tutto.
// Accende da sé due server con archivio temporaneo. Venti secondi.
// Uso: node tools/prove/banda.mjs [porta]   (predefinita 4196; usa anche quella dopo)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '4196', 10);
const WebSocket = createRequire(path.join(RADICE, 'package.json'))('ws');
const attesa = (ms) => new Promise((ok) => setTimeout(ok, ms));
let fatte = 0, fallite = 0;
const verifica = (nome, ok, extra = '') => { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); };
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-banda-'));

const accendi = async (porta, env = {}) => {
  const dove = path.join(cartella, String(porta)), cfg = path.join(dove, 'config.json');
  fs.mkdirSync(dove, { recursive: true });
  fs.writeFileSync(cfg, JSON.stringify({ port: porta, gmAccounts: ['capo', 'largo', 'stretto'], saveIntervalSec: 30 }));
  const srv = spawn(process.execPath, ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(porta), DB_FILE: path.join(dove, 'db.json'), CONFIG_FILE: cfg, ...env }, stdio: ['ignore', 'pipe', 'pipe'] });
  srv.detto = ''; srv.stdout.on('data', (d) => { srv.detto += d; }); srv.stderr.on('data', (d) => { srv.detto += d; });
  srv.on('exit', (c) => { srv.codice = c; });
  for (let i = 0; i < 100 && !/server avviato/.test(srv.detto) && srv.codice === undefined; i++) await attesa(100);
  return srv;
};

// Un client: tiene i messaggi in ordine, quanti byte sono arrivati e come (testo o pacchi)
class Filo {
  constructor(porta, z) {
    this.posta = []; this.byte = 0; this.testi = 0; this.pacchi = 0; this.testiDopo = 0; this.rotte = 0; this.resto = ''; this.z = z;
    this.ws = new WebSocket(`ws://127.0.0.1:${porta}/ws`);
    this.macchina = zlib.createInflate(); this.macchina.setEncoding('utf8');
    this.macchina.on('data', (s) => { const r = (this.resto + s).split('\n'); this.resto = r.pop(); for (const x of r) this.arriva(x); });
    this.macchina.on('error', () => { this.rotte++; });
    this.ws.on('message', (d, pacco) => {
      this.byte += d.length + (d.length > 125 ? 4 : 2);
      if (pacco) { this.pacchi++; this.macchina.write(d); } else { this.testi++; if (this.pacchi) this.testiDopo++; this.arriva(String(d)); }
    });
    this.ws.on('error', () => {});
    this.chiuso = new Promise((ok) => this.ws.on('close', (codice, m) => { this.codice = codice; this.perche = String(m); ok(codice); }));
    this.aperto = new Promise((ok) => this.ws.on('open', ok));
  }
  arriva(testo) { try { this.posta.push(JSON.parse(testo)); } catch { this.rotte++; } }
  dici(m) { this.ws.send(JSON.stringify(m)); }
  async aspetta(f, ms = 5000) { for (let t = 0; t < ms; t += 20) { const m = this.posta.find(f); if (m) return m; await attesa(20); } return null; }
  async entra(utente, nome) {
    await this.aperto;
    this.dici(this.z ? { t: 'eco', z: 1 } : { t: 'eco' });
    await this.aspetta((m) => m.t === 'eco');
    this.primaDellAccesso = this.pacchi;
    this.dici({ t: nome ? 'register' : 'login', user: utente, pass: 'prova1' });
    let c = await this.aspetta((m) => m.t === 'chars');
    if (nome) { this.dici({ t: 'create', name: nome, cls: 'lama', kd: 'fenice', sex: 'm' }); c = await this.aspetta((m) => m.t === 'chars' && m.list.length > 0); }
    this.dici({ t: 'play', id: c.list[0].id });
    if (!await this.aspetta((m) => m.t === 'enter')) throw new Error(`${utente} non entra`);
  }
}

try {
  const srv = await accendi(PORTA);
  verifica('il server parte', srv.codice === undefined, srv.codice === undefined ? '' : srv.detto.slice(-300));
  const largo = new Filo(PORTA, false), stretto = new Filo(PORTA, true);
  await Promise.all([largo.entra('largo', 'Largo'), stretto.entra('stretto', 'Stretto')]);
  verifica('chi non lo chiede riceve solo testo', largo.pacchi === 0 && largo.testi > 3, `${largo.testi} messaggi`);
  verifica('chi lo chiede riceve testo fino all\'accesso, poi solo pacchi', stretto.primaDellAccesso === 0 && stretto.pacchi > 0 && stretto.testiDopo === 0, `${stretto.testi} testi, ${stretto.pacchi} pacchi`);
  // nello stesso prato, in mezzo ai lupi: si misura insieme quello che arriva a tutti e due
  for (const f of [largo, stretto]) { f.dici({ t: 'chat', m: '/immortale' }); f.dici({ t: 'chat', m: '/tp -200 -168' }); }
  largo.dici({ t: 'chat', m: '/spawn lupo 12 14' });
  await attesa(2500);
  const da = [largo, stretto].map((f) => ({ byte: f.byte, n: f.posta.length }));
  await attesa(6000);
  const [L, Q] = [largo, stretto].map((f, i) => ({ kb: (f.byte - da[i].byte) / 6 / 1024, posta: f.posta.slice(da[i].n) }));
  const quanti = (p, t) => p.filter((m) => m.t === t).length, mosse = (p) => p.filter((m) => m.t === 'v').reduce((a, m) => a + m.u.length, 0);
  verifica('ogni riga è un messaggio intero', stretto.rotte === 0 && stretto.resto === '' && Q.posta.every((m) => typeof m.t === 'string'), `${stretto.posta.length} messaggi, ${stretto.rotte} rotti`);
  verifica('sono le stesse notizie di chi legge il testo', Math.abs(quanti(L.posta, 'v') - quanti(Q.posta, 'v')) <= 4 && Math.abs(mosse(L.posta) / mosse(Q.posta) - 1) < 0.1, `${quanti(L.posta, 'v')} e ${quanti(Q.posta, 'v')} giri, ${mosse(L.posta)} e ${mosse(Q.posta)} movimenti`);
  verifica('e passa almeno otto volte di meno', L.kb / Q.kb >= 8, `${L.kb.toFixed(1)} kB/s di testo, ${Q.kb.toFixed(2)} kB/s nel filo stretto: ${(L.kb / Q.kb).toFixed(1)} volte`);
  // in ordine: chi entra riceve la mappa di chi ha attorno prima dei loro movimenti
  const visti = new Set(); let fuori = 0;
  for (const m of stretto.posta) if (m.t === 'v') { for (const e of m.a) visti.add(e.id); for (const u of m.u) if (!visti.has(u[0])) fuori++; }
  verifica('e in ordine: nessuno si muove prima di essere comparso', fuori === 0 && visti.size > 10, `${visti.size} visti`);

  // lo stesso account da un'altra parte: il primo legge il perché, poi si chiude
  const doppio = new Filo(PORTA, true);
  await doppio.entra('stretto');
  await Promise.race([stretto.chiuso, attesa(4000)]);
  const ultimo = stretto.posta[stretto.posta.length - 1];
  verifica('chi viene mandato fuori legge il perché prima della chiusura', stretto.codice === 4000 && !!ultimo && ultimo.t === 'kicked' && stretto.perche === ultimo.m, `${stretto.codice} «${stretto.perche}»`);

  // chi stacca la spina a metà di un pacco, venti volte di fila
  for (let i = 0; i < 20; i++) { const q = new Filo(PORTA, true); await q.entra('stretto'); q.dici({ t: 'chat', m: '/aiuto' }); q.ws.terminate(); }
  const eco = largo.posta.length; largo.dici({ t: 'eco' });
  await attesa(500);
  verifica('venti spine staccate a metà non disturbano nessuno', srv.codice === undefined && largo.posta.slice(eco).some((m) => m.t === 'eco') && !/Errore|Error/.test(srv.detto), srv.detto.split('\n').filter((r) => /rror/.test(r)).slice(0, 2).join(' | '));
  largo.ws.close(); doppio.ws.close(); srv.kill('SIGTERM');

  const due = await accendi(PORTA + 1, { FILO: 'largo' }), testardo = new Filo(PORTA + 1, true);
  await testardo.entra('stretto', 'Testardo'); await attesa(400);
  verifica('FILO=largo: testo per tutti', testardo.pacchi === 0 && testardo.testi > 3, `${testardo.testi} messaggi`);
  testardo.ws.close(); due.kill('SIGTERM');
} catch (e) { verifica('la prova arriva in fondo', false, e.stack); }
await attesa(500);
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite} su ${fatte}${fallite ? `, ${fallite} NON RIUSCITE` : ': tutto a posto'}`);
process.exit(fallite ? 1 : 0);

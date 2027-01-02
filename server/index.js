// Avvio del server: HTTP per i file del client + WebSocket per il gioco.
import http from 'http';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { fileURLToPath } from 'url';
import { WebSocketServer } from 'ws';
import { filoStretto } from './filo.js';
import { DB } from './db.js';
import { World, newCharacter, makeEquip } from './world.js';
import { mettiPersonaggiPronti } from './provatutto.js';
import { convertiArchivio } from './conversione.js';
import { improntaRegole } from './impronta.js';
import { CLASSES } from '../shared/data.js';
import { KINGDOMS, DUNGEON_X, zoneAt } from '../shared/world.js';
import { MAPPE, mappaAt } from '../shared/mappe.js';
import { pulisciAspetto } from '../shared/aspetto.js';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const CONFIG_FILE = process.env.CONFIG_FILE || path.join(ROOT, 'server', 'config.json');   // CONFIG_FILE: le prove ne usano uno loro, per non toccare quello vero

const DEFAULT_CONFIG = {
  port: 3000,
  rates: { exp: 1, drop: 1, tael: 1 },
  gmAccounts: ['admin'],
  pvp: true,
  pvpMinLevel: 10,
  maxCharsPerAccount: 4,
  saveIntervalSec: 30,
  registrazioni: true,       // false: chi non ha già un account non può farsene uno (in gioco, da GM: /registrazioni apri | chiudi)
  gmDaFuori: false,          // true: un nome di gmAccounts si può registrare anche da un altro computer (per chi ospita su una macchina lontana). Sennò solo da questo
};
const cfg = { ...DEFAULT_CONFIG, ...(fs.existsSync(CONFIG_FILE) ? JSON.parse(fs.readFileSync(CONFIG_FILE, 'utf8')) : {}) };
cfg.rates = { ...DEFAULT_CONFIG.rates, ...cfg.rates };
const PORT = process.env.PORT ? parseInt(process.env.PORT, 10) : cfg.port;
// Partita in solitaria (SOLO=1, lo mette il gioco quando avvia da sé il server che ha accanto: vedi godot/script/solo.gd):
// si ascolta solo su questo computer (niente avviso del firewall), ci si spegne da soli quando il gioco si chiude e,
// siccome non c'è una finestra, quello che il server scrive finisce in un file accanto ai salvataggi.
const SOLO = process.env.SOLO === '1';
// account GM in più solo per i server di prova (tools/prove): non finiscono in config.json
const GM_PROVE = String(process.env.GM_ACCOUNTS || '').toLowerCase().split(',').map(s => s.trim()).filter(Boolean);
// la copia per provare tutto: ogni account trova quattro personaggi già cresciuti e ha posto per dodici (server/provatutto.js)
const PRONTI = cfg.personaggiPronti === true || process.env.PERSONAGGI_PRONTI === '1';
const MAX_PERSONAGGI = PRONTI ? Math.max(12, cfg.maxCharsPerAccount) : cfg.maxCharsPerAccount;
const saveConfig = () => fs.writeFileSync(CONFIG_FILE, JSON.stringify(cfg, null, 2) + '\n');
if (!fs.existsSync(CONFIG_FILE)) saveConfig();

const DB_FILE = process.env.DB_FILE || path.join(ROOT, 'data', 'db.json');
// Il diario: quello che il server scrive resta in un file accanto ai salvataggi (data/server.log), con l'ora davanti. In solitaria non c'è una finestra, e il file è
// l'unico posto; quando si ospitano gli amici la finestra c'è, ma la mattina dopo è chiusa: «ieri a un certo punto è caduto tutto» si legge lì.
const DIARIO = path.join(path.dirname(DB_FILE), 'server.log');
try {
  fs.mkdirSync(path.dirname(DIARIO), { recursive: true });
  if (SOLO) fs.writeFileSync(DIARIO, '');
  else if (fs.existsSync(DIARIO) && fs.statSync(DIARIO).size > 4e6) fs.renameSync(DIARIO, DIARIO + '.prima');     // non cresce per sempre: resta il pezzo di prima
} catch { /* senza diario si gioca lo stesso */ }
const sulDiario = (...a) => {
  try {
    const riga = a.map(x => (x instanceof Error ? x.stack : typeof x === 'string' ? x : JSON.stringify(x))).join(' ');
    fs.appendFileSync(DIARIO, `${new Date().toISOString().slice(0, 19).replace('T', ' ')}  ${riga}\n`);
  } catch { /* disco pieno o cartella sparita */ }
};
if (SOLO) { console.log = sulDiario; console.error = sulDiario; } else {
  const dire = console.log, gridare = console.error;
  console.log = (...a) => { dire(...a); sulDiario(...a); };
  console.error = (...a) => { gridare(...a); sulDiario(...a); };
}
// Un errore sfuggito a tutti (il timer di un modulo, una promessa): prima, fuori dalla solitaria, il processo moriva senza scrivere né salvare, e cadevano tutti.
// Ora si scrive e si resta in piedi; se ne arrivano dieci in dieci secondi qualcosa è rotto davvero: si salva e si esce, che chi tiene il server lo riaccenda.
// Prima che il server sia in ascolto (`avviato`) ogni errore resta quello che era: non si parte, non si salva niente (l'archivio che non si legge non va riscritto) e si esce con codice 1.
let sfuggiti = [], avviato = false;
const sfuggito = (che, e) => {
  console.error(che, e);
  if (!avviato) process.exit(1);
  const t = Date.now();
  sfuggiti = sfuggiti.filter(x => t - x < 10000); sfuggiti.push(t);
  if (SOLO || sfuggiti.length >= 10) {
    try { world.saveAll(); db.salvaInsistendo(); } catch (e2) { console.error('Non è stato possibile salvare:', e2); }
    process.exit(1);
  }
};
process.on('uncaughtException', (e) => sfuggito('Errore non gestito:', e));
process.on('unhandledRejection', (e) => sfuggito('Promessa non gestita:', e));

// L'impronta delle regole (server/impronta.js): chi entra con una copia del gioco di un'altra versione se lo sente dire.
const IMPRONTA = improntaRegole();
const db = new DB(DB_FILE);
const convertiti = convertiArchivio(db);       // Monaci e Mistici di prima diventano Mietitori e Negromanti (server/conversione.js)
if (convertiti) console.log(`Personaggi passati alle classi nuove: ${convertiti} (la copia di prima è accanto, .prima-del-mietitore).`);
const world = new World(db, cfg, saveConfig);
world.start();

// ---------------------------------------------------------------- file statici
const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8',
  '.json': 'application/json', '.glb': 'model/gltf-binary', '.png': 'image/png', '.svg': 'image/svg+xml', '.ico': 'image/x-icon',
};
const MOUNTS = [
  ['/shared/', path.join(ROOT, 'shared')],
  ['/lib/three/', path.join(ROOT, 'node_modules', 'three', 'build')],
  ['/lib/three-addons/', path.join(ROOT, 'node_modules', 'three', 'examples', 'jsm')],
  ['/', path.join(ROOT, 'client')],
];

// Versione per il browser del client Godot (cartella `web/`, esportata con la preimpostazione «Web»): si gioca da
// http://indirizzo:porta/gioca senza installare nulla. I file grossi si mandano a pezzi e, se accanto c'è la copia
// compressa (`npm run web:comprimi`), si manda quella; il browser li tiene in memoria e li riscarica solo se cambiano.
const WEB = path.join(ROOT, 'web');
const MIME_WEB = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
function servWeb(req, res, url) {
  if (url === '/gioca') { res.writeHead(302, { Location: '/gioca/' }); res.end(); return; }
  const nome = url.slice('/gioca/'.length) || 'index.html';
  const file = path.resolve(WEB, nome);
  if (!file.startsWith(WEB + path.sep)) { res.writeHead(404); res.end('Non trovato'); return; }
  fs.stat(file, (err, st) => {
    if (err || !st.isFile()) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end(nome === 'index.html' ? 'La versione per il browser non è installata su questo server (manca la cartella web/).' : 'Non trovato');
      return;
    }
    const etag = `"${st.size}-${Math.round(st.mtimeMs)}"`;
    const testa = { 'Content-Type': MIME_WEB[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache', ETag: etag };
    if (req.headers['if-none-match'] === etag) { res.writeHead(304, testa); res.end(); return; }
    const gz = file + '.gz';
    const compresso = /\bgzip\b/.test(String(req.headers['accept-encoding'] || '')) && fs.existsSync(gz) && fs.statSync(gz).mtimeMs >= st.mtimeMs;
    if (compresso) testa['Content-Encoding'] = 'gzip';
    testa['Content-Length'] = compresso ? fs.statSync(gz).size : st.size;
    res.writeHead(200, testa);
    if (req.method === 'HEAD') { res.end(); return; }
    fs.createReadStream(compresso ? gz : file).on('error', () => res.destroy()).pipe(res);
  });
}

// Un indirizzo malfatto («/%», «/%00»: li mandano i robot che scandagliano Internet) faceva cadere il server a tutti: `decodeURIComponent` e `fs` lanciano subito.
const server = http.createServer((req, res) => {
  try { servi(req, res); } catch (e) {
    try { res.writeHead(400, { 'Content-Type': 'text/plain; charset=utf-8' }); res.end('Richiesta non valida'); } catch { /* la risposta era già partita */ }
  }
});
function servi(req, res) {
  let url = decodeURIComponent((req.url || '/').split('?')[0]);
  if (url.includes('\0')) { res.writeHead(400); res.end('Richiesta non valida'); return; }
  if (url === '/gioca' || url.startsWith('/gioca/')) return servWeb(req, res, url);
  if (url === '/') url = '/index.html';
  for (const [prefix, dir] of MOUNTS) {
    if (!url.startsWith(prefix)) continue;
    const file = path.resolve(dir, '.' + url.slice(prefix.length - 1));
    if (!file.startsWith(dir + path.sep)) break;
    fs.readFile(file, (err, data) => {
      if (err) { res.writeHead(404); res.end('Non trovato'); return; }
      res.writeHead(200, { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache' });
      res.end(data);
    });
    return;
  }
  res.writeHead(404); res.end('Non trovato');
}

// ---------------------------------------------------------------- sessioni
const online = new Map(); // account -> sessione
const NAME_RE = /^[A-Za-zÀ-ÖØ-öø-ÿ][A-Za-zÀ-ÖØ-öø-ÿ0-9_]{2,15}$/;
const USER_RE = /^[A-Za-z0-9_]{3,20}$/;

// Tentativi d'accesso. Controllare una password costa apposta un decimo di secondo, e in quel decimo il mondo sta fermo per tutti: chi sbaglia cinque volte di fila
// viene salutato, e da uno stesso indirizzo non passano più di dodici sbagli al minuto né più di otto account nuovi all'ora. Da questo stesso computer (la solitaria,
// le prove) non si conta, a meno di LIMITI_ANCHE_QUI=1.
const SBAGLI_AL_MINUTO = 12, ACCOUNT_ALL_ORA = 8, SBAGLI_DI_FILA = 5;
const sbagli = new Map(), nuovi = new Map();   // indirizzo -> istanti
const daQui = (ip) => ip === '127.0.0.1' || ip === '::1' || ip === '::ffff:127.0.0.1';          // questo stesso computer, davvero (non si spegne con LIMITI_ANCHE_QUI)
const diCasa = (ip) => process.env.LIMITI_ANCHE_QUI !== '1' && daQui(ip);
// I nomi che fanno di un account un Game Master (config.json, più quelli delle prove). Chi ne registra uno per primo ha /tael e /item: tutta l'economia in mano sua.
// Perciò un nome così si registra solo da questo stesso computer, a meno di `gmDaFuori: true` in config.json.
const nomiGM = () => [...cfg.gmAccounts, ...String(process.env.GM_EXTRA || '').split(',')].map(x => String(x).trim().toLowerCase()).filter(Boolean).concat(GM_PROVE);
const CODA_MASSIMA = 2e6, ATTESA_ACCESSO_MS = Number(process.env.ATTESA_ACCESSO_MS) || 120000;
const STRINGE = !process.env.SIM_PASSO && process.env.FILO !== 'largo';          // con l'orologio a passo (foto e filmati) i messaggi devono essere già partiti quando il giro finisce; FILO=largo: testo per tutti
const VELENO = /"(?:toString|valueOf|__proto__)"\s*:/;
// Un errore in un messaggio si scrive per intero la prima volta; poi una riga sola, e non più di una ogni due secondi per tipo: un client rotto ne manda cinquanta al secondo.
const visti = new Map();
function erroreVisto(tipo, chi, e) {
  const firma = `${tipo}|${e && e.message}`, t = Date.now(), v = visti.get(firma) || { n: 0, detto: 0 };
  v.n++;
  if (v.n === 1) console.error(`Errore nel messaggio «${tipo}» di ${chi}:`, e);
  else if (t - v.detto > 2000) console.error(`Errore nel messaggio «${tipo}» di ${chi} (${v.n} volte): ${e && e.message}`);
  if (v.n === 1 || t - v.detto > 2000) v.detto = t;
  if (visti.size > 300) visti.clear();
  visti.set(firma, v);
}
const quanti = (mappa, ip, entro) => { const t = Date.now(), v = (mappa.get(ip) || []).filter(x => t - x < entro); if (v.length) mappa.set(ip, v); else mappa.delete(ip); return v.length; };
const segna = (mappa, ip) => { const v = mappa.get(ip) || []; v.push(Date.now()); mappa.set(ip, v); };

// Dove ricomparirà il personaggio (le stesse regole di addPlayer): da una Prova, dall'Arena o da caduti si riparte dal villaggio.
function doveRiparte(c) {
  const villaggio = (KINGDOMS[c.kingdom] || {}).villageName || '';
  if (!Number.isFinite(c.x) || !Number.isFinite(c.z) || c.hp === 0) return villaggio;
  if (c.x > DUNGEON_X) {
    const m = MAPPE[mappaAt(c.x, c.z)];
    if (!m || m.tipo !== 'caccia' || c.lvl < m.minLvl) return villaggio;
  }
  return zoneAt(c.x, c.z).name;
}

// Un personaggio nella schermata di scelta: abbastanza per disegnarlo com'è nel mondo (equipaggiamento e aspetto scelto) e
// per dire dov'è. `ult` = quando ci si è giocato l'ultima volta (`visto` per chi non è più entrato da quando lo si segna).
function charSummary(c) {
  const e = c.equip || {}, w = e.weapon, b = e.body;
  const zona = doveRiparte(c);
  return {
    id: c.id, name: c.name, cls: c.cls, kd: c.kingdom, lvl: c.lvl, sx: c.sex === 'f' ? 'f' : 'm', asp: c.asp || null,
    w: w ? w.id : null, wu: w ? w.up : 0, wr: w ? w.r || 0 : 0, b: b ? b.id : null, bu: b ? b.up : 0, br: b ? b.r || 0 : 0,
    h: e.head ? e.head.id : null, hu: e.head ? e.head.up || 0 : 0, hr: e.head ? e.head.r || 0 : 0, f: e.feet ? e.feet.id : null, tn: world.tintaDi(c), gr: world.aspettoScelto(c), via: c.via || null, ti: c.titolo || null, zona, ult: c.ult || c.visto || 0,
  };
}

const wss = new WebSocketServer({ server, path: '/ws', maxPayload: 8 * 1024 });

wss.on('connection', (ws, req) => {
  const ip = (req && req.socket && req.socket.remoteAddress) || '';
  const sess = {
    ws, user: null, gm: false, player: null, tokens: 60, last: Date.now(), sbagli: 0,
    // chi manda ma non legge (o ha il filo intasato) non accumula all'infinito: oltre due milioni di byte in coda lo si saluta
    send(obj) {
      if (ws.readyState !== 1) return;
      if (ws.bufferedAmount > CODA_MASSIMA) return ws.terminate();
      if (sess.stretto && sess.user && !sess.filo) sess.filo = filoStretto(ws);          // si comincia dopo l'accesso: chi apre il filo e basta non costa memoria
      const testo = JSON.stringify(obj);
      if (sess.filo) sess.filo.manda(testo); else ws.send(testo);
    },
    // chiude dicendo perché: prima esce quello che è ancora in macchina
    chiudi(codice, m) { if (sess.filo) sess.filo.poi(() => ws.close(codice, m)); else ws.close(codice, m); },
  };
  // `ws` emette `error` quando rifiuta un pezzo (più grande di maxPayload, non mascherato, non UTF-8…) e poi chiude da sé: senza nessuno in ascolto Node chiudeva
  // tutto il server. Bastava un messaggio da 9 kB, anche da chi non era entrato (31 dicembre).
  ws.on('error', () => {});
  // chi apre il filo e non entra occupa un posto per niente: dopo due minuti lo si chiude (la schermata d'ingresso si collega solo quando si preme «Entra»)
  const scade = setTimeout(() => { if (!sess.user) ws.close(4002, 'Nessun accesso: collegamento chiuso.'); }, ATTESA_ACCESSO_MS);
  ws.on('close', () => { clearTimeout(scade); if (sess.filo) sess.filo.chiudi(); });

  const reply = (obj) => sess.send(obj);
  const sendChars = () => reply({ t: 'chars', list: db.charsOf(sess.user).map(charSummary), max: MAX_PERSONAGGI });

  // Un messaggio malfatto (di un client modificato, o di un errore nostro) non deve far cadere il server per tutti.
  ws.on('pong', () => { ws.muti = 0; });
  ws.on('message', (raw) => {
    ws.muti = 0;
    try { suMessaggio(raw); } catch (e) { erroreVisto('prima di entrare', sess.user || 'chi non è entrato', e); reply({ t: 'auth_err', m: 'Richiesta non valida' }); }
  });

  const suMessaggio = (raw) => {
    const t = Date.now();
    sess.tokens = Math.min(80, sess.tokens + Math.max(0, t - sess.last) * 0.05);          // (mai meno di zero: se l'orologio del computer torna indietro il server restava sordo per minuti)
    sess.last = t;
    if (sess.tokens < 1 || sess.sbagli >= SBAGLI_DI_FILA) return;
    sess.tokens--;
    let msg;
    try { msg = JSON.parse(raw); } catch { return; }
    if (!msg || typeof msg.t !== 'string') return;
    // un campo che finge di essere un valore (un oggetto con un suo `toString` o `valueOf`) fa lanciare chiunque lo converta: nessun client vero ne manda
    if (VELENO.test(String(raw))) { if (!sess.player) reply({ t: 'auth_err', m: 'Richiesta non valida' }); return; }
    if (msg.t === 'eco') { if (msg.z === 1 && STRINGE) sess.stretto = true; return reply({ t: 'eco', n: Number.isFinite(msg.n) ? msg.n : undefined }); }   // «ci sei?»: se nessuno risponde il client sa che il server non c'è più. `z`: sa leggere il filo stretto

    if (sess.player && msg.t === 'scelta') {
      // «Cambia personaggio»: si esce dal mondo ma non dall'account
      world.removePlayer(sess.player); sess.player = null; db.save();
      return sendChars();
    }
    if (sess.player) { try { world.handle(sess.player, msg); } catch (e) { erroreVisto(msg.t, sess.user, e); } return; }

    if (!sess.user) {
      const user = String(msg.user || '').trim(), pass = String(msg.pass || '');
      if (msg.t !== 'register' && msg.t !== 'login') return;
      if (!diCasa(ip) && quanti(sbagli, ip, 60000) >= SBAGLI_AL_MINUTO) return reply({ t: 'auth_err', m: 'Troppi tentativi da questo indirizzo: riprova fra un minuto.' });
      if (msg.t === 'register') {
        if (!USER_RE.test(user)) return reply({ t: 'auth_err', m: 'Nome account: 3-20 caratteri, solo lettere, numeri e _' });
        if (pass.length < 4 || pass.length > 64) return reply({ t: 'auth_err', m: 'La password deve avere almeno 4 caratteri' });
        // l'account di chi tiene il server si può sempre fare: è il primo, e senza di lui nessuno riapre le registrazioni
        if (nomiGM().includes(user.toLowerCase()) && !daQui(ip) && cfg.gmDaFuori !== true && !db.account(user)) return reply({ t: 'auth_err', m: 'Questo nome è riservato a chi tiene il server' });
        if (cfg.registrazioni === false && !SOLO && !cfg.gmAccounts.map(x => String(x).toLowerCase()).includes(user.toLowerCase())) return reply({ t: 'auth_err', m: 'Le registrazioni sono chiuse: chiedi a chi tiene il server di riaprirle.' });
        if (!diCasa(ip) && quanti(nuovi, ip, 3600000) >= ACCOUNT_ALL_ORA) return reply({ t: 'auth_err', m: 'Troppi account nuovi da questo indirizzo: riprova più tardi.' });
        if (!db.createAccount(user, pass)) return reply({ t: 'auth_err', m: 'Questo account esiste già' });
        segna(nuovi, ip);
      }
      if (!db.verify(user, pass)) {
        segna(sbagli, ip);
        if (++sess.sbagli >= SBAGLI_DI_FILA) { const m = 'Troppi tentativi sbagliati: riprova fra un momento.'; reply({ t: 'auth_err', m }); return ws.close(4001, m); }
        return reply({ t: 'auth_err', m: 'Account o password errati' });
      }
      sess.sbagli = 0;
      let acc = db.account(user), key = acc.user.toLowerCase();
      let chi = 0;
      if (SOLO) {
        // due copie del gioco aperte sullo stesso computer: la seconda è un altro giocatore (giocatore2, giocatore3…), così gruppo,
        // scambi e duelli si provano anche da soli. Chi si chiude libera subito il posto: i due stanno sullo stesso computer
        while (online.has(key) && chi < 4) {
          chi++;
          const altro = `${user}${chi + 1}`;
          if (!db.account(altro)) db.createAccount(altro, pass);
          acc = db.account(altro); key = altro.toLowerCase();
        }
        // la copia da provare (npm run pacchetto -- --gm): accanto ai personaggi di chi gioca, quattro già cresciuti
        if (PRONTI) mettiPersonaggiPronti(db, acc.user, chi, newCharacter, makeEquip);
      }
      const prev = online.get(key);
      if (prev && prev !== sess) {
        // chi c'era prima esce subito dal mondo: se gli è caduta la rete il suo collegamento resta muto per un pezzo, e chi
        // rientra troverebbe un'altra copia di sé. Il motivo viaggia nella chiusura: un messaggio mandato un istante prima il
        // client Godot lo perde (chiudendosi svuota la coda)
        if (prev.player) { world.removePlayer(prev.player); prev.player = null; db.save(); }
        prev.user = null;
        const m = 'Il tuo account è stato aperto da un altro dispositivo.';
        prev.send({ t: 'kicked', m }); prev.chiudi(4000, m);
      }
      online.set(key, sess);
      sess.user = acc.user;
      // GM_EXTRA / GM_ACCOUNTS (variabili d'ambiente, solo per le prove con più bot): altri account GM oltre a quelli di config.json
      sess.gm = nomiGM().includes(key);
      reply({ t: 'auth_ok', user: acc.user, gm: sess.gm ? 1 : 0, imp: IMPRONTA });
      return sendChars();
    }

    switch (msg.t) {
      case 'chars': return sendChars();
      case 'create': {
        const name = String(msg.name || '').trim();
        if (!NAME_RE.test(name) || name in Object.prototype) return reply({ t: 'auth_err', m: 'Nome: 3-16 caratteri, deve iniziare con una lettera' });          // («constructor», «toString»: nomi che ogni tabella ha già)
        const cls = String(msg.cls), kd = String(msg.kd);
        if (!Object.hasOwn(CLASSES, cls) || !Object.hasOwn(KINGDOMS, kd)) return reply({ t: 'auth_err', m: 'Classe o regno non validi' });
        if (db.charsOf(sess.user).length >= MAX_PERSONAGGI) return reply({ t: 'auth_err', m: 'Hai raggiunto il numero massimo di personaggi' });
        if (db.nameTaken(name)) return reply({ t: 'auth_err', m: 'Questo nome è già in uso' });
        const nuovo = db.createChar(sess.user, newCharacter(name, cls, kd, msg.sex === 'f' ? 'f' : 'm', msg.asp));
        reply({ t: 'creato', id: nuovo.id });   // il client lo sceglie da sé quando arriva l'elenco
        return sendChars();
      }
      case 'aspetto': {
        // cambiare volto, capelli e segni di un personaggio già creato (dalla schermata di scelta; anche uomo ↔ donna)
        const ch = db.charsOf(sess.user).find(c => c.id === (msg.id | 0));
        if (!ch) return reply({ t: 'auth_err', m: 'Questo personaggio non esiste più' });
        const sesso = msg.sex === 'f' ? 'f' : 'm', asp = pulisciAspetto(msg.asp, sesso);
        if (!asp) return reply({ t: 'auth_err', m: 'Aspetto non valido' });
        ch.sex = sesso; ch.asp = asp;
        db.save();
        return sendChars();
      }
      case 'delete': {
        const ch = db.charsOf(sess.user).find(c => c.id === (msg.id | 0));
        if (!ch) return sendChars();
        // merce al banco, incassi da ritirare, il forziere di una casata di cui è l'ultimo: sparirebbero con lui senza che la conferma lo dica. Prima si mettono in salvo
        const perche = world.nonSiElimina(ch);
        if (perche) return reply({ t: 'auth_err', m: perche });
        // prima si dimentica (mercato, casata, classifiche), poi si toglie dall'archivio, che si scrive una volta sola e già a posto: nell'ordine inverso, se il server
        // cadeva nel mezzo, al riavvio la merce di chi non esisteva più era ancora al banco
        world.dimentica(ch);
        db.deleteChar(sess.user, ch.id);
        return sendChars();
      }
      case 'play': {
        const ch = db.charsOf(sess.user).find(c => c.id === (msg.id | 0));
        if (!ch) return;
        ch.ult = Date.now();
        try { sess.player = world.addPlayer(sess, ch); } catch (e) {
          // se entrare lancia a metà, nel mondo restava un fantasma col suo nome: lo si toglie, e si torna alla scelta
          erroreVisto('play', sess.user, e);
          for (const q of [...world.players]) if (q.ch === ch) { try { world.removePlayer(q); } catch { world.players.delete(q); world.ents.delete(q.id); } }
          sess.player = null;
          reply({ t: 'auth_err', m: 'Non si riesce a entrare con questo personaggio: riprova, e se continua scrivilo a chi tiene il server.' });
          return sendChars();
        }
        return;
      }
    }
  };

  ws.on('close', () => {
    if (sess.player) { world.removePlayer(sess.player); sess.player = null; db.save(); }
    if (sess.user && online.get(sess.user.toLowerCase()) === sess) online.delete(sess.user.toLowerCase());
  });
});

setInterval(() => { world.saveAll(); db.save(); }, cfg.saveIntervalSec * 1000);

// Chi non risponde più (rete caduta, computer spento) esce dal mondo dopo un minuto: sennò il suo personaggio resterebbe lì
// fermo, coi mostri addosso, finché il sistema non si accorge del filo tagliato (anche un quarto d'ora).
setInterval(() => {
  for (const ip of [...sbagli.keys()]) quanti(sbagli, ip, 60000);
  for (const ip of [...nuovi.keys()]) quanti(nuovi, ip, 3600000);
  for (const ws of wss.clients) {
    if (ws.muti >= 4) { ws.terminate(); continue; }
    ws.muti = (ws.muti || 0) + 1;
    ws.ping();
  }
}, Number(process.env.PING_MS) || 15000);

let chiudendo = false;
function shutdown() {
  if (chiudendo) return;
  chiudendo = true;
  console.log('\nSalvataggio in corso...');
  world.saveAll();
  const fatto = db.salvaInsistendo();
  if (!fatto) console.error('Non è stato possibile salvare: resta il salvataggio di prima.');
  process.exit(fatto ? 0 : 1);
}
// SIGHUP è la X della finestra (su Windows Node la riceve così), SIGBREAK è Ctrl+Pausa
for (const s of ['SIGINT', 'SIGTERM', 'SIGHUP', 'SIGBREAK']) process.on(s, shutdown);

if (SOLO) {
  // nessuno collegato: all'avvio si aspetta il gioco per due minuti, poi bastano 10 secondi senza nessuno (il gioco è
  // stato chiuso). Chi si ricollega nel frattempo trova il server ancora in piedi e l'attesa riparte.
  let vuotoDa = Date.now(), visto = false;
  setInterval(() => {
    if (wss.clients.size > 0) { vuotoDa = Date.now(); visto = true; return; }
    if (Date.now() - vuotoDa > (visto ? 10000 : 120000)) shutdown();
  }, 1000);
}

const nonParte = (e) => {
  // porta già occupata (un altro server, o un altro programma): si esce con un codice riconoscibile
  console.error(e.code === 'EADDRINUSE' ? `La porta ${PORT} è già occupata: forse il server è già acceso in un'altra finestra.` : e);
  process.exit(e.code === 'EADDRINUSE' ? 3 : 1);
};
server.on('error', nonParte);
wss.on('error', nonParte);   // ascolta lo stesso errore per primo e lo rilancia: senza nessuno in ascolto si cadeva qui
server.listen(PORT, SOLO ? '127.0.0.1' : undefined, () => {
  avviato = true;
  console.log('=====================================================');
  console.log('  Regni di Giada — server avviato');
  console.log('=====================================================');
  console.log(`  Su questo computer:   http://localhost:${PORT}`);
  if (SOLO) console.log('  Partita in solitaria: si ascolta solo su questo computer, ci si spegne quando il gioco si chiude.');
  for (const list of SOLO ? [] : Object.values(os.networkInterfaces())) {
    for (const a of list || []) if (a.family === 'IPv4' && !a.internal) console.log(`  In rete locale:       http://${a.address}:${PORT}`);
  }
  console.log(`  Account GM: ${cfg.gmAccounts.join(', ')}  (modificabili in server/config.json)`);
  // un account GM che non esiste ancora è di chi lo registra per primo: si dice in chiaro, perché chi tiene il server lo faccia prima di dare l'indirizzo agli amici
  const senza = cfg.gmAccounts.map(String).filter(n => !db.account(n));
  if (senza.length && !SOLO) {
    console.log(`  ATTENZIONE: l'account GM «${senza.join('», «')}» NON ESISTE ANCORA. Registralo adesso, da questo computer (indirizzo localhost:${PORT}),`);
    console.log(`  prima di dare l'indirizzo a qualcuno: chi lo registra ha i comandi dei Game Master. ${cfg.gmDaFuori === true ? 'Con gmDaFuori lo può registrare CHIUNQUE, da qualunque computer.' : 'Da un altro computer quel nome non si può registrare.'}`);
  }
  console.log(`  Registrazioni: ${cfg.registrazioni === false ? 'chiuse' : 'aperte'}  ·  regole ${IMPRONTA}  ·  diario e segnalazioni in ${path.dirname(DIARIO)}`);
  console.log(`  Moltiplicatori: exp x${cfg.rates.exp}, drop x${cfg.rates.drop}, tael x${cfg.rates.tael}`);
  console.log(`  Entità nel mondo: ${world.ents.size}`);
});

// Prova di accesso, scelta e creazione del personaggio (server/index.js, shared/aspetto.js): registrazione, creazione con
// l'aspetto scelto, elenco con equipaggiamento e zona, cambio d'aspetto, eliminazione, aspetto visto dagli altri giocatori,
// «Cambia personaggio» (`scelta`: si esce dal mondo e si rientra con un altro), account aperto altrove, dati malfatti,
// personaggi creati prima, conservazione nel database.
// Avvia da sé un server con un database temporaneo.
// Uso: node tools/prove/aspetto.mjs [porta]   (predefinita 3984)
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
const A = await import(pathToFileURL(path.join(RADICE, 'shared/aspetto.js')).href);
const { CLASSES } = await import(pathToFileURL(path.join(RADICE, 'shared/data.js')).href);
const { KINGDOMS } = await import(pathToFileURL(path.join(RADICE, 'shared/world.js')).href);

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));
const uguali = (a, b) => JSON.stringify(a) === JSON.stringify(b);

// ------------------------------------------------------------------ tabelle, senza server
console.log('Tabelle');
verifica('ogni corpo ha almeno sei capigliature', ['m', 'f'].every((s) => A.capelliPer(s).length >= 6), `${A.capelliPer('m').length} uomo, ${A.capelliPer('f').length} donna`);
verifica('i volti pronti hanno un valore per ogni lineamento', ['m', 'f'].every((s) => A.VOLTI[s].every((v) => v.vis.length === A.LINEAMENTI.length && v.vis.every((n) => Math.abs(n) <= 10))));
verifica('il primo volto è quello del modello (tutti zero)', ['m', 'f'].every((s) => A.VOLTI[s][0].vis.every((n) => n === 0)));
verifica('ogni classe ha un aspetto di partenza valido', Object.keys(CLASSES).every((c) => ['m', 'f'].every((s) => {
  const a = A.aspettoDi(c, s);
  return a && a.cap === A.ASPETTO_CLASSE[c][s].cap && uguali(a, A.pulisciAspetto(a, s));
})));
verifica('le classi non si somigliano (capigliature di partenza)', ['m', 'f'].every((s) => new Set(Object.keys(CLASSES).map((c) => A.aspettoDi(c, s).cap)).size >= 3));
const storto = A.pulisciAspetto({ cap: 'crocchia', tin: 99, pel: -3, occ: 'x', bar: 2.4, seg: null, vis: [99, 'x', -40, 3.4], altro: '<b>' }, 'm');
verifica('i valori fuori tabella tornano al primo', storto.cap === 'corti' && storto.tin === 0 && storto.pel === 0 && storto.occ === 0 && storto.bar === 2 && storto.seg === 0 && !('altro' in storto));
verifica('i lineamenti restano fra -10 e 10', uguali(storto.vis, [10, 0, -10, 3, 0, 0, 0, 0, 0, 0, 0, 0]));
verifica('niente barba sulle donne', A.pulisciAspetto({ bar: 3 }, 'f').bar === 0);
verifica('senza un oggetto non c\'è aspetto', [null, undefined, 'x', 7, []].every((v) => A.pulisciAspetto(v, 'm') === null));
const dati = path.join(RADICE, 'godot/dati/gioco.json');
if (fs.existsSync(dati)) {
  const g = JSON.parse(fs.readFileSync(dati, 'utf8')).ASPETTO;
  verifica('gioco.json porta le stesse tabelle (npm run godot:dati)', !!g && uguali(g.capelli, A.CAPELLI) && uguali(g.volti, A.VOLTI) && uguali(g.classe.ombra.f, A.aspettoDi('ombra', 'f')));
}

// ------------------------------------------------------------------ col server
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-aspetto-'));
const DB = path.join(cartella, 'db.json');
let server = null;
async function accendi() {
  server = spawn('node', ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: DB, GM_ACCOUNTS: 'prova1' }, stdio: ['ignore', 'pipe', 'pipe'] });
  let errori = '';
  server.stderr.on('data', (d) => { errori += d; });
  await new Promise((ok, no) => {
    const t = setTimeout(() => no(new Error('il server non parte ' + errori)), 30000);
    server.stdout.on('data', (d) => { if (String(d).includes('server avviato')) { clearTimeout(t); ok(); } });
    server.on('exit', () => { clearTimeout(t); no(new Error('il server si è chiuso ' + errori)); });
  }).catch((e) => { console.error(e.message); process.exit(1); });
  await attesa(300);
}
async function spegni() {
  const fine = new Promise((r) => server.once('exit', r));
  server.removeAllListeners('exit');
  server.once('exit', () => {});
  server.kill('SIGTERM');
  await Promise.race([fine, attesa(3000)]);
  await attesa(400);
}

class Cliente {
  constructor(user) { this.user = user; this.arrivati = []; }
  async apri(tipo = 'register') {
    this.ws = new WebSocket(`ws://localhost:${PORTA}/ws`);
    this.ws.on('message', (d) => this.arrivati.push(JSON.parse(d)));
    await new Promise((r, n) => { this.ws.once('open', r); this.ws.once('error', n); });
    this.manda({ t: tipo, user: this.user, pass: 'prova' });
    return this.aspetta('chars');
  }
  manda(o) { this.ws.send(JSON.stringify(o)); }
  // aspetta il prossimo messaggio di quel tipo (togliendolo da quelli arrivati)
  async aspetta(tipo, filtro = () => true, ms = 6000) {
    const fine = Date.now() + ms;
    while (Date.now() < fine) {
      const i = this.arrivati.findIndex((m) => m.t === tipo && filtro(m));
      if (i >= 0) return this.arrivati.splice(i, 1)[0];
      await attesa(15);
    }
    return null;
  }
  async chiedi(o, tipo) { this.arrivati = this.arrivati.filter((m) => m.t !== tipo); this.manda(o); return this.aspetta(tipo); }
  chiudi() { this.ws.close(); }
}

console.log('Accesso ed elenco');
await accendi();
const a = new Cliente('prova1');
let elenco = await a.apri();
verifica('account nuovo: elenco vuoto, quattro posti', elenco && elenco.list.length === 0 && elenco.max === 4);
const scelto = { cap: 'coda', tin: 4, pel: 5, occ: 3, bar: 0, seg: 6, sti: 3, tru: 2, vis: [4, 4, 6, -5, 0, 2, 4, 1, 2, -2, 5, -2] };
a.manda({ t: 'create', name: 'Fiammetta', cls: 'lama', kd: 'fenice', sex: 'f', asp: scelto });
const creato = await a.aspetta('creato');
elenco = await a.aspetta('chars');
const f = elenco.list[0];
verifica('creazione: il server dice quale personaggio è nato', creato && creato.id === f.id);
verifica('creazione: l\'aspetto scelto resta com\'è', uguali(f.asp, scelto), JSON.stringify(f.asp));
verifica('elenco: classe, regno, sesso, livello', f.cls === 'lama' && f.kd === 'fenice' && f.sx === 'f' && f.lvl === 1);
verifica('elenco: equipaggiamento addosso', f.w === CLASSES.lama.startWeapon && f.b === 'tunica_canapa' && f.f === 'sandali' && f.wu === 0);
verifica('elenco: la zona è il villaggio del regno', f.zona === KINGDOMS.fenice.villageName, f.zona);
verifica('elenco: mai giocato', f.ult === 0);
a.manda({ t: 'create', name: 'Storto', cls: 'mietitore', kd: 'tigre', sex: 'm', asp: { cap: 'crocchia', tin: 1e9, vis: 'no' } });
elenco = await a.aspetta('chars');
verifica('creazione con valori malfatti: corretti, mai rifiutati', elenco.list[1] && uguali(elenco.list[1].asp, A.pulisciAspetto({ cap: 'crocchia', tin: 1e9, vis: 'no' }, 'm')));
a.manda({ t: 'create', name: 'Antico', cls: 'ombra', kd: 'drago', sex: 'm' });
elenco = await a.aspetta('chars');
verifica('creazione senza aspetto (client vecchi): resta quello della classe', elenco.list[2] && elenco.list[2].asp === null);

console.log('Nomi e limiti');
for (const [nome, perche] of [['Fi', 'troppo corto'], ['1Lama', 'comincia con un numero'], ['Nome Lungo', 'con uno spazio'], ['fiammetta', 'già in uso (senza badare alle maiuscole)']]) {
  const e = await a.chiedi({ t: 'create', name: nome, cls: 'lama', kd: 'fenice', sex: 'm', asp: scelto }, 'auth_err');
  verifica(`nome rifiutato: ${perche}`, !!e, e ? e.m : '');
}
verifica('classe inventata rifiutata', !!(await a.chiedi({ t: 'create', name: 'Buono', cls: 'mago', kd: 'fenice' }, 'auth_err')));
a.manda({ t: 'create', name: 'Quarto', cls: 'negromante', kd: 'drago', sex: 'f', asp: A.aspettoDi('negromante', 'f') });
elenco = await a.aspetta('chars');
verifica('quattro personaggi', elenco.list.length === 4);
verifica('il quinto è rifiutato', !!(await a.chiedi({ t: 'create', name: 'Quinto', cls: 'negromante', kd: 'drago' }, 'auth_err')));

console.log('Cambio d\'aspetto ed eliminazione');
const nuovoAsp = { ...scelto, cap: 'treccia', tin: 8, seg: 1, vis: scelto.vis.map((v) => -v) };
elenco = await a.chiedi({ t: 'aspetto', id: f.id, sex: 'f', asp: nuovoAsp }, 'chars');
verifica('l\'aspetto cambia', uguali(elenco.list[0].asp, nuovoAsp));
verifica('gli altri restano com\'erano', elenco.list[2].asp === null);
elenco = await a.chiedi({ t: 'aspetto', id: f.id, sex: 'm', asp: { ...nuovoAsp, cap: 'corti', bar: 3 } }, 'chars');
verifica('anche da donna a uomo, con la barba', elenco.list[0].sx === 'm' && elenco.list[0].asp.bar === 3 && elenco.list[0].asp.cap === 'corti');
elenco = await a.chiedi({ t: 'aspetto', id: f.id, sex: 'f', asp: nuovoAsp }, 'chars');
verifica('livello, regno ed equipaggiamento non cambiano', elenco.list[0].lvl === 1 && elenco.list[0].kd === 'fenice' && elenco.list[0].w === CLASSES.lama.startWeapon);
verifica('senza aspetto il cambio è rifiutato', !!(await a.chiedi({ t: 'aspetto', id: f.id, sex: 'f' }, 'auth_err')));
const b = new Cliente('prova2');
await b.apri();
verifica('il personaggio di un altro account non si tocca', !!(await b.chiedi({ t: 'aspetto', id: f.id, sex: 'm', asp: scelto }, 'auth_err')));
b.manda({ t: 'delete', id: f.id });
await b.aspetta('chars');
elenco = await a.chiedi({ t: 'chars' }, 'chars');
verifica('né si cancella', elenco.list.length === 4 && uguali(elenco.list[0].asp, nuovoAsp));
elenco = await a.chiedi({ t: 'delete', id: elenco.list[1].id }, 'chars');
verifica('eliminazione di un personaggio proprio', elenco.list.length === 3 && !elenco.list.some((c) => c.name === 'Storto'));

console.log('Nel mondo');
b.manda({ t: 'create', name: 'Vicino', cls: 'mietitore', kd: 'fenice', sex: 'm', asp: A.aspettoDi('mietitore', 'm') });
const el2 = await b.aspetta('chars');
b.manda({ t: 'play', id: el2.list[0].id });
const entrB = await b.aspetta('enter');
verifica('all\'ingresso arriva il proprio aspetto', entrB && uguali(entrB.asp, A.aspettoDi('mietitore', 'm')));
a.manda({ t: 'play', id: f.id });
const entrA = await a.aspetta('enter');
verifica('anche quello cambiato', entrA && uguali(entrA.asp, nuovoAsp) && entrA.sx === 'f');
const trova = async (c, nome) => {
  const fine = Date.now() + 8000;
  while (Date.now() < fine) {
    for (const m of c.arrivati) if (m.t === 'v') for (const lista of Object.values(m)) if (Array.isArray(lista)) for (const x of lista) if (x && x.n === nome && x.k === 'p') return x;
    await attesa(40);
  }
  return null;
};
const visto = await trova(b, 'Fiammetta');
verifica('un altro giocatore vede l\'aspetto scelto', visto && uguali(visto.asp, nuovoAsp), visto ? '' : 'non arrivato');
const vistoB = await trova(a, 'Vicino');
verifica('e viceversa', vistoB && uguali(vistoB.asp, A.aspettoDi('mietitore', 'm')));

console.log('Cambia personaggio');
// `scelta`: si esce dal mondo ma non dall'account, e si può rientrare con un altro (client: Principale.cambia_personaggio)
const sparito = (c, id) => c.aspetta('v', (m) => (m.r || []).includes(id));
const zitto = async (c, tipo, ms = 700) => { c.arrivati = c.arrivati.filter((m) => m.t !== tipo); await attesa(ms); return !c.arrivati.some((m) => m.t === tipo); };
const prima = Date.now();
elenco = await a.chiedi({ t: 'scelta' }, 'chars');
verifica('risponde l\'elenco dei personaggi', elenco && elenco.list.length === 3 && elenco.max === 4);
verifica('l\'ultimo giocato si riconosce', elenco && elenco.list[0].ult >= prima - 1000 && elenco.list.every((c, i) => i === 0 || c.ult < elenco.list[0].ult));
verifica('chi stava accanto non lo vede più', !!(await sparito(b, entrA.id)));
verifica('e legge che è uscito', !!(await b.aspetta('sys', (m) => String(m.m).includes('Fiammetta ha lasciato il mondo'))));
a.manda({ t: 'move', x: 0, z: 0, r: 0 }); a.manda({ t: 'chat', m: 'c\'è nessuno?' }); a.manda({ t: 'scelta' });
verifica('fuori dal mondo non arriva più niente, e una seconda `scelta` non fa nulla', (await zitto(a, 'v')) && !a.arrivati.some((m) => m.t === 'chars'));
verifica('la chat di chi è uscito non si sente', !b.arrivati.some((m) => m.t === 'chat' && String(m.m).includes('nessuno')));
verifica('un personaggio che non esiste non entra', (a.manda({ t: 'play', id: 999999 }), await zitto(a, 'enter')));

const antico = elenco.list.find((c) => c.name === 'Antico');
a.arrivati = [];
a.manda({ t: 'play', id: antico.id });
const entrAnt = await a.aspetta('enter');
verifica('si rientra con un altro personaggio', entrAnt && entrAnt.name === 'Antico' && entrAnt.cls === 'ombra' && entrAnt.id !== entrA.id);
verifica('nel suo regno', entrAnt && entrAnt.kd === 'drago');
const suoi = await a.aspetta('me');
verifica('con il suo stato, non quello di prima', suoi && suoi.lvl === 1);
a.manda({ t: 'chat', m: '/tp -200 -168' });
const spostato = await a.aspetta('pos', (m) => Math.abs(m.x + 200) < 3 && Math.abs(m.z + 168) < 3);
verifica('(si sposta lontano dal villaggio)', !!spostato);
elenco = await a.chiedi({ t: 'scelta' }, 'chars');
const dopo = elenco.list.find((c) => c.name === 'Antico');
verifica('nell\'elenco la zona è quella dove lo si è lasciato', dopo && dopo.zona !== antico.zona && dopo.zona !== KINGDOMS.drago.villageName, dopo ? `${antico.zona} → ${dopo.zona}` : '');
a.arrivati = [];
a.manda({ t: 'play', id: antico.id });
const ancora = await a.aspetta('enter');
verifica('rientrando riparte da lì', ancora && Math.abs(ancora.x + 200) < 6 && Math.abs(ancora.z + 168) < 6, ancora ? `${ancora.x}, ${ancora.z}` : '');

// a metà di qualcosa: in gruppo, con uno scambio aperto, da caduti (Fiammetta e Vicino sono dello stesso regno)
await a.chiedi({ t: 'scelta' }, 'chars');
a.arrivati = []; b.arrivati = [];
a.manda({ t: 'play', id: f.id });
const colPrimo = await a.aspetta('enter');
verifica('si torna col primo, dov\'era e com\'era', colPrimo && colPrimo.name === 'Fiammetta' && Math.hypot(colPrimo.x - entrA.x, colPrimo.z - entrA.z) < 6 && uguali(colPrimo.asp, nuovoAsp));
await trova(b, 'Fiammetta');
b.manda({ t: 'pinv', n: 'Fiammetta' });
await a.aspetta('pinv');
a.manda({ t: 'preply', ok: true });
verifica('(sono in gruppo)', !!(await b.aspetta('party', (m) => (m.members || []).length === 2)));
b.manda({ t: 'chat', m: '/scambia Fiammetta' });
const richiesta = await a.aspetta('scambio', (m) => m.a === 'richiesta');
if (richiesta) a.manda({ t: 'scambio', a: 'rispondi', ok: true });
verifica('(e hanno uno scambio aperto)', !!richiesta && !!(await b.aspetta('scambio', (m) => m.a === 'stato')));
elenco = await a.chiedi({ t: 'scelta' }, 'chars');
const daSolo = await b.aspetta('party', (m) => (m.members || []).length === 1);
verifica('uscendo, il compagno la vede assente nel gruppo', !!elenco && daSolo && (daSolo.off || []).some((q) => q.n === 'Fiammetta'));
verifica('e lo scambio si annulla', !!(await b.aspetta('scambio', (m) => m.a === 'fine')));
a.manda({ t: 'play', id: f.id });
verifica('rientrando con la stessa, torna nel gruppo', !!(await b.aspetta('party', (m) => (m.members || []).length === 2)));
a.manda({ t: 'chat', m: '/vita 0' });
verifica('(cade)', !!(await a.aspetta('dead')));
elenco = await a.chiedi({ t: 'scelta' }, 'chars');
verifica('si esce anche da caduti', elenco && elenco.list.length === 3);
a.arrivati = [];
a.manda({ t: 'play', id: f.id });
verifica('e si può rientrare', !!(await a.aspetta('enter')) && !!(await a.aspetta('me')));
a.chiudi();
await attesa(400);
const a2 = new Cliente('prova1');
elenco = await a2.apri('login');
verifica('uscendo si segna l\'ultima volta in gioco', elenco.list[0].ult > Date.now() - 60000 && elenco.list[2].ult === 0);

console.log('Account aperto altrove');
// chi c'era prima ha perso la rete: il suo collegamento è ancora aperto per il server ma non risponde più (qui: non legge)
a2.manda({ t: 'play', id: f.id });
const vecchia = await a2.aspetta('enter');
await a2.aspetta('me');
b.arrivati = [];
const chiusura = new Promise((r) => a2.ws.once('close', (codice, motivo) => r({ codice, motivo: String(motivo) })));
a2.ws._socket.pause();
const a4 = new Cliente('prova1');
elenco = await a4.apri('login');
verifica('si entra lo stesso, con l\'elenco aggiornato', elenco && elenco.list.length === 3 && elenco.list[0].ult > Date.now() - 5000);
verifica('chi c\'era prima esce subito dal mondo', !!(await b.aspetta('sys', (m) => String(m.m).includes('Fiammetta ha lasciato il mondo'), 1500)));
a4.manda({ t: 'play', id: f.id });
const nuova = await a4.aspetta('enter');
verifica('si rientra con lo stesso personaggio', nuova && nuova.name === 'Fiammetta' && nuova.id !== vecchia.id);
const viste = new Set();
await attesa(600);
for (const m of b.arrivati) if (m.t === 'v') { for (const id of m.r || []) viste.delete(id); for (const l of Object.values(m)) if (Array.isArray(l)) for (const x of l) if (x && x.n === 'Fiammetta' && x.k === 'p') viste.add(x.id ?? x.i); }
verifica('nel mondo ce n\'è una sola', viste.size === 1 && viste.has(nuova.id), [...viste].join(', '));
a2.ws._socket.resume();
const come = await Promise.race([chiusura, attesa(5000).then(() => null)]);
verifica('l\'altro legge perché, nella chiusura stessa', come && come.codice === 4000 && come.motivo.includes('altro dispositivo'), come ? `${come.codice} «${come.motivo}»` : 'mai chiuso');
elenco = await a4.chiedi({ t: 'scelta' }, 'chars');
verifica('e chi è entrato dopo resta collegato', !!elenco && elenco.list.length === 3);
a4.chiudi();

console.log('Nel database');
b.chiudi();
await attesa(300);
await spegni();
await accendi();
const a3 = new Cliente('prova1');
elenco = await a3.apri('login');
verifica('riaccendendo il server tutto resta', elenco.list.length === 3 && uguali(elenco.list[0].asp, nuovoAsp) && elenco.list[0].sx === 'f');
a3.chiudi();
await spegni();
fs.rmSync(cartella, { recursive: true, force: true });

console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

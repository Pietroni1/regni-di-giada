// Prova della tenuta del server (note/server.md, «Prima della beta»): quello che deve reggere quando a giocare sono persone vere, su un server acceso per ore.
//  · il giro del mondo: un passo, un mostro o un giocatore che sbaglia non ferma gli altri, e l'errore si scrive una volta, non venti al secondo;
//  · le notizie: se a uno non si riesce a mandarle, gli altri le ricevono lo stesso;
//  · /segnala: la riga finisce in segnalazioni.log con chi, dove e quello che il gioco sa di sé; i GM in linea lo vedono; /segnalazioni solo per loro;
//  · i salvataggi: una copia al giorno, tenute sette;
//  · un server vero: un messaggio troppo grosso, un indirizzo web malfatto, nomi e campi velenosi, chi non entra; l'impronta delle regole all'accesso (la stessa di gioco.json), cinque password sbagliate e si viene salutati, dodici sbagli al minuto da un
//    indirizzo e non si prova più, le registrazioni che si chiudono (ma chi tiene il server entra sempre), il diario su file, un errore sfuggito a tutti che non
//    fa cadere nessuno e dieci di fila che fanno salvare e uscire;
//  · l'account di chi tiene il server: un nome di gmAccounts si registra solo da questo stesso computer (da fuori: «riservato»), a meno di `gmDaFuori` in
//    config.json; e finché non esiste il server lo dice in chiaro all'avvio. «Da fuori» qui è l'indirizzo di rete di questa macchina al posto di 127.0.0.1.
// La prima parte in un mondo nello stesso processo; la seconda accende da sé tre server con archivio e configurazione temporanei.
// Uso: node tools/prove/tenuta.mjs [porta]   (predefinita 4186; usa anche le due dopo)
import { spawn } from 'node:child_process';
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '4186', 10);
const WebSocket = createRequire(path.join(RADICE, 'package.json'))('ws');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { improntaRegole } = await prendi('server/impronta.js');
const attesa = (ms) => new Promise((ok) => setTimeout(ok, ms));
let fatte = 0, fallite = 0;
const verifica = (nome, ok, extra = '') => { fatte++; if (!ok) fallite++; process.stdout.write(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}\n`); };   // non console.log: nella prima parte il mondo viene zittito
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-tenuta-'));

// ------------------------------------------------------------------ il giro del mondo
console.log('Il giro del mondo');
{
  const db = new DB(path.join(cartella, 'finto.json'));
  const mondo = new World(db, { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: ['capo'], pvp: true, pvpMinLevel: 10 });
  const entra = (utente, nome, gm) => {
    db.createAccount(utente, 'prova'); const ch = db.createChar(utente, newCharacter(nome, 'lama', 'fenice', 'm'));
    const posta = []; const p = mondo.addPlayer({ user: utente, gm, send: (m) => posta.push(m) }, ch); p.posta = posta; return p;
  };
  const uno = entra('uno', 'Primo', false), due = entra('due', 'Secondo', false), capo = entra('capo', 'Custode', true);
  const detti = []; const gridare = console.error, dire = console.log; console.error = (...a) => detti.push(a.map(String).join(' ')); console.log = () => {};
  let t = performance.now(); const giri = (n) => { for (let i = 0; i < n; i++) { t += 50; mondo.tick(0.05, t); } };

  // un modulo che sbaglia a ogni giro: quelli dopo di lui girano lo stesso
  let sociale = 0; const veroSociale = mondo.tickSociale.bind(mondo), veroMercato = mondo.tickMercato;
  mondo.tickSociale = (x) => { sociale++; return veroSociale(x); };
  mondo.tickMercato = () => { throw new Error('mercato finto rotto'); };
  giri(60);
  verifica('un passo che sbaglia a ogni giro non ferma quelli dopo di lui', sociale === 60, `${sociale} giri del passo dopo su 60`);
  const dettiMercato = detti.filter((x) => x.includes('tickMercato'));
  verifica("l'errore si scrive una volta ogni cinque secondi, col conto, non a ogni giro", dettiMercato.length === 1 && /1 volta/.test(dettiMercato[0]), `${dettiMercato.length} righe in tre secondi`);
  giri(60);
  verifica('e dopo cinque secondi lo ridice, con quante volte è successo', detti.filter((x) => x.includes('tickMercato')).length === 2 && /10[0-9] volte/.test(detti.filter((x) => x.includes('tickMercato'))[1]), detti.filter((x) => x.includes('tickMercato'))[1]?.slice(0, 70));
  mondo.tickMercato = veroMercato;

  // un giocatore in uno stato storto: gli altri e i mostri vanno avanti
  const veroGiocatore = mondo.updatePlayer.bind(mondo); let altri = 0, mostri = 0;
  mondo.updatePlayer = (p, ...r) => { if (p === uno) throw new Error('giocatore finto storto'); altri++; return veroGiocatore(p, ...r); };
  const veroMostro = mondo.updateMob.bind(mondo); mondo.updateMob = (e, ...r) => { mostri++; return veroMostro(e, ...r); };
  giri(10);
  verifica('un giocatore che fa sbagliare il giro non ferma gli altri giocatori né i mostri', altri === 20 && mostri > 100 && detti.some((x) => x.includes('giocatore Primo')), `${altri} giri di giocatori, ${mostri} di mostri`);
  mondo.updatePlayer = veroGiocatore;
  // un mostro storto: gli altri mostri girano
  const primo = [...mondo.ents.values()].find((e) => e.kind === 'mob'); mostri = 0;
  mondo.updateMob = (e, ...r) => { if (e === primo) throw new Error('mostro finto storto'); mostri++; return veroMostro(e, ...r); };
  giri(4);
  verifica('un mostro che sbaglia non ferma gli altri mostri', mostri > 100 && detti.some((x) => x.includes(`mostro ${primo.type}`)), `${mostri} giri`);
  mondo.updateMob = veroMostro;

  // le notizie
  const vereNotizie = mondo.notizieA.bind(mondo);
  mondo.notizieA = (p) => { if (p === uno) throw new Error('notizie finte rotte'); return vereNotizie(p); };
  due.posta.length = 0; due.selfDirty = true; mondo.netTick();
  verifica('se a uno le notizie non si riescono a mandare, gli altri le ricevono', due.posta.some((m) => m.t === 'me' || m.t === 'v') && detti.some((x) => x.includes('notizie a Primo')));
  mondo.notizieA = vereNotizie;

  // /segnala
  console.error = gridare;
  const righe = () => { try { return fs.readFileSync(path.join(cartella, 'segnalazioni.log'), 'utf8').trim().split('\n').map((x) => JSON.parse(x)); } catch { return []; } };
  const sys = (p) => p.posta.filter((m) => m.t === 'sys').map((m) => m.m).join(' | ');
  uno.posta.length = 0; mondo.handle(uno, { t: 'chat', m: '/segnala' });
  verifica('/segnala senza testo spiega come si usa, e non scrive niente', /Scrivi che cosa non va/.test(sys(uno)) && righe().length === 0);
  uno.posta.length = 0; capo.posta.length = 0; mondo.handle(uno, { t: 'chat', m: '/segnala il ponte non si attraversa' });
  let r = righe();
  verifica('/segnala scrive una riga con chi, dove e che cosa', r.length === 1 && r[0].nome === 'Primo' && r[0].account === 'uno' && r[0].testo === 'il ponte non si attraversa' && Number.isFinite(r[0].x) && Number.isFinite(r[0].z) && typeof r[0].dove === 'string' && r[0].dove !== '' && r[0].liv === 1 && r[0].classe === 'lama', JSON.stringify(r[0] || {}).slice(0, 140));
  verifica('chi segnala viene ringraziato, e i GM in linea lo leggono subito', /grazie/.test(sys(uno)) && /Segnalazione di Primo: il ponte/.test(sys(capo)));
  uno.posta.length = 0; mondo.handle(uno, { t: 'chat', m: '/segnala di nuovo' });
  verifica('due di fila: la seconda aspetta', /Una segnalazione alla volta/.test(sys(uno)) && righe().length === 1);
  due.posta.length = 0;
  mondo.handle(due, { t: 'segnala', m: 'x'.repeat(900) + '\u0007', info: { fps: 41, qualita: 1, scheda: 'S'.repeat(300), 'chiave cattiva': 1, __proto__: { a: 1 }, annidato: { a: 1 }, schermo: '1920x1080', nan: NaN } });
  r = righe();
  verifica('dal gioco arriva anche quello che sa di sé: tenuto il buono, tagliato il lungo, buttato lo strano', r.length === 2 && r[1].testo.length === 500 && r[1].client.fps === 41 && r[1].client.schermo === '1920x1080' && r[1].client.scheda.length === 80 && !('chiave cattiva' in r[1].client) && !('annidato' in r[1].client) && !('nan' in r[1].client), JSON.stringify(r[1] ? r[1].client : {}).slice(0, 120));
  for (const cattivo of [null, 7, [], { m: {} }, 'x']) { try { mondo.handle(uno, { t: 'segnala', m: cattivo, info: cattivo }); } catch (e) { verifica('una segnalazione malfatta non fa danni', false, String(e)); } }
  capo.posta.length = 0; mondo.handle(capo, { t: 'chat', m: '/segnalazioni' });
  due.posta.length = 0; mondo.handle(due, { t: 'chat', m: '/segnalazioni' });
  verifica('/segnalazioni: il GM rilegge le ultime, gli altri no', /Primo \[1\].*il ponte non si attraversa/.test(sys(capo)) && /Comando sconosciuto/.test(sys(due)));
  // quello che il gioco di ognuno manda da sé
  capo.posta.length = 0; uno.posta.length = 0;
  const rotto = 'Invalid call. Nonexistent function \'pippo\' in base \'Nil\'. — _su_fx (gioco.gd:123)';
  mondo.handle(uno, { t: 'rapporto', err: [`3× ${rotto}`, 7, null, 'x'.repeat(900)], info: { mezzo: 21.5, peggio: 60, qualita: 1, scheda: 'Scheda finta', schermo: '1920x1080', linea: 44 } });
  r = righe();
  verifica('gli errori del gioco arrivano da soli: una riga, chi giocava non legge niente, i GM sì', r.length === 3 && r[2].tipo === 'errori' && r[2].errori.length === 2 && r[2].errori[0] === `3× ${rotto}` && r[2].errori[1].length === 260
    && r[2].client.mezzo === 21.5 && sys(uno) === '' && sys(capo).includes(`Errore nel gioco di Primo: ${rotto}`));
  mondo.handle(uno, { t: 'rapporto', err: ['1× altro'] }); capo.posta.length = 0; due.rapportoDopo = 0;
  mondo.handle(due, { t: 'rapporto', err: [`2× ${rotto}`], info: { mezzo: 8 } });
  verifica('non più di uno ogni tanto, e lo stesso errore di un altro non si ripete ai GM', righe().length === 4 && sys(capo) === '' && mondo.erroriVisti.get(rotto).n === 5 && mondo.erroriVisti.get(rotto).chi.size === 2);
  capo.posta.length = 0; mondo.handle(capo, { t: 'chat', m: '/segnalazioni errori' }); mondo.handle(capo, { t: 'chat', m: '/segnalazioni misure' });
  verifica('/segnalazioni errori e /segnalazioni misure li riassumono', sys(capo).includes(`5× ${rotto} (Primo, `) && /Primo: 47 fotogrammi al secondo, il peggiore 60 ms, grafica media, Scheda finta, 1920x1080, linea 44 ms/.test(sys(capo)));
  for (const cattivo of [null, 7, 'x', { a: 1 }, [[]], [{ toFixed: 1 }]]) { uno.rapportoDopo = 0; try { mondo.handle(uno, { t: 'rapporto', err: cattivo, info: cattivo }); } catch (e) { verifica('un rapporto malfatto non fa danni', false, String(e)); } }
  capo.posta.length = 0; mondo.handle(capo, { t: 'chat', m: '/registrazioni chiudi' });
  verifica('/registrazioni chiudi lo dice e lo ricorda', /chiuse/.test(sys(capo)) && mondo.cfg.registrazioni === false);
  capo.posta.length = 0; mondo.handle(capo, { t: 'chat', m: '/registrazioni apri' });
  verifica('/registrazioni apri le riapre', /aperte/.test(sys(capo)) && mondo.cfg.registrazioni === true);
  console.log = dire;
}

// ------------------------------------------------------------------ le copie dei giorni
console.log('I salvataggi');
{
  const dove = path.join(cartella, 'giorni', 'db.json'); const db = new DB(dove);
  db.createAccount('uno', 'prova'); db.save(); db.faiRiserva();
  const giorni = () => fs.readdirSync(path.dirname(dove)).filter((f) => f.includes('.giorno-')).sort();
  const prima = db.copiaDelGiorno(new Date(2027, 0, 3)), ancora = db.copiaDelGiorno(new Date(2027, 0, 3));
  verifica('una copia dei salvataggi al giorno, una sola', prima === true && ancora === false && giorni().join() === 'db.json.giorno-2027-01-03');
  for (let g = 4; g <= 12; g++) db.copiaDelGiorno(new Date(2027, 0, g));
  verifica('se ne tengono sette: le più vecchie se ne vanno', giorni().length === 7 && giorni()[0] === 'db.json.giorno-2027-01-06' && giorni()[6] === 'db.json.giorno-2027-01-12', giorni().join(' '));
  const copia = JSON.parse(fs.readFileSync(path.join(path.dirname(dove), giorni()[6]), 'utf8'));
  verifica('e dentro ci sono gli account e i personaggi', !!(copia.accounts && copia.accounts.uno));
}

// ------------------------------------------------------------------ un server vero
console.log('Un server vero');
const accendi = async (porta, nome, config, env = {}, argomenti = []) => {
  const dbf = path.join(cartella, `${nome}.json`), cfgf = path.join(cartella, `${nome}.config.json`);
  fs.mkdirSync(path.join(cartella, nome), { recursive: true });
  const dove = path.join(cartella, nome, 'db.json');
  fs.writeFileSync(cfgf, JSON.stringify({ port: porta, gmAccounts: ['capo'], saveIntervalSec: 30, ...config }));
  const srv = spawn(process.execPath, [...argomenti, 'server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(porta), DB_FILE: dove, CONFIG_FILE: cfgf, LIMITI_ANCHE_QUI: '1', ...env }, stdio: ['ignore', 'pipe', 'pipe'] });
  srv.detto = ''; srv.stdout.on('data', (d) => { srv.detto += d; }); srv.stderr.on('data', (d) => { srv.detto += d; });
  srv.uscito = new Promise((ok) => srv.on('exit', (codice) => { srv.codice = codice; ok(codice); }));
  srv.cartella = path.join(cartella, nome); srv.cfg = cfgf; void dbf;
  for (let i = 0; i < 80 && !/server avviato/.test(srv.detto) && srv.codice === undefined; i++) await attesa(100);
  return srv;
};
// l'indirizzo di rete di questa macchina: chi si collega lì, per il server, arriva «da fuori» (non da 127.0.0.1)
const FUORI = (Object.values(os.networkInterfaces()).flat().find((a) => a && a.family === 'IPv4' && !a.internal) || {}).address || '';
const filo = (porta, indirizzo = '127.0.0.1') => new Promise((ok, no) => {
  const ws = new WebSocket(`ws://${indirizzo}:${porta}/ws`); ws.posta = [];
  ws.on('message', (d) => { try { const l = JSON.parse(d); ws.posta.push(...(Array.isArray(l) ? l : [l])); } catch { /* niente */ } });
  ws.chiuso = new Promise((fine) => ws.on('close', (codice, motivo) => { ws.codice = codice; ws.motivo = String(motivo); fine(codice); }));
  ws.dici = (m) => ws.send(JSON.stringify(m));
  ws.aspetta = async (f, ms = 4000) => { for (let t = 0; t < ms; t += 25) { const m = ws.posta.find(f); if (m) return m; await attesa(25); } return null; };
  ws.once('open', () => ok(ws)); ws.once('error', no);
});
const prova = async (porta, t, user, pass, indirizzo) => { const ws = await filo(porta, indirizzo); ws.dici({ t, user, pass }); const m = await ws.aspetta((x) => x.t === 'auth_ok' || x.t === 'auth_err'); return { ws, m }; };

{
  const srv = await accendi(PORTA, 'uno', {}, { ATTESA_ACCESSO_MS: '1500' });
  const gioco = JSON.parse(fs.readFileSync(path.join(RADICE, 'godot/dati/gioco.json'), 'utf8'));
  // l'account di chi tiene il server non esiste ancora: il primo che lo registra è Game Master (/tael, /item: tutta l'economia in mano sua)
  await attesa(300);
  verifica("all'avvio, finché l'account GM non esiste, il server lo dice in chiaro", /ATTENZIONE: l'account GM «capo» NON ESISTE ANCORA/.test(srv.detto) && /da questo computer/.test(srv.detto), srv.detto.split('\n').find((r) => /ATTENZIONE/.test(r)) || 'non lo dice');
  if (FUORI) {
    const ladro = await prova(PORTA, 'register', 'Capo', 'furbizia', FUORI);
    verifica('da un altro computer il nome di chi tiene il server non si registra', ladro.m && ladro.m.t === 'auth_err' && /riservato a chi tiene il server/.test(ladro.m.m), ladro.m && (ladro.m.t === 'auth_ok' ? `entrato, gm = ${ladro.m.gm}` : ladro.m.m));
    ladro.ws.close();
    const amico = await prova(PORTA, 'register', 'amico_di_fuori', 'parola', FUORI);
    verifica('… un altro nome sì, e non è Game Master', amico.m && amico.m.t === 'auth_ok' && amico.m.gm === 0, amico.m && amico.m.m);
    amico.ws.close();
  } else console.log('  --   (questa macchina non ha un indirizzo di rete: «da fuori» non si può provare)');
  let { ws, m } = await prova(PORTA, 'register', 'capo', 'segreta');
  verifica('da questo stesso computer sì, anche coi limiti accesi: ed è Game Master', m && m.t === 'auth_ok' && m.gm === 1, m && m.m);
  verifica("all'accesso il server dice l'impronta delle sue regole", m && m.t === 'auth_ok' && m.imp === improntaRegole(), m && m.imp);
  verifica('i dati che il gioco si porta dietro hanno la stessa impronta (sennò: npm run godot:dati)', gioco.impronta === improntaRegole(), `${gioco.impronta} · ${improntaRegole()}`);
  ws.close();
  // quello che faceva cadere il server a tutti con un colpo solo, anche da chi non era entrato (collaudo del 31 dicembre)
  const vivo = async () => { const x = await prova(PORTA, 'login', 'capo', 'segreta'); x.ws.close(); return srv.codice === undefined && !!x.m && x.m.t === 'auth_ok'; };
  ws = await filo(PORTA); ws.send('x'.repeat(9000)); const perGrosso = await Promise.race([ws.chiuso, attesa(3000).then(() => -1)]);
  verifica('un messaggio più grande di 8 kB chiude quel collegamento, e il server resta in piedi', perGrosso !== -1 && await vivo(), `chiusura ${perGrosso}`);
  const chiedi = (dove) => new Promise((ok) => { const r = http.request({ host: '127.0.0.1', port: PORTA, path: dove }, (res) => { res.resume(); ok(res.statusCode); }); r.on('error', () => ok(0)); r.end(); });
  const stati = []; for (const dove of ['/%', '/%00', '/gioca/%00', '/shared/data.js%00.png', '/%c0%ae%c0%ae/data/db.json', '/../data/db.json', '/server/config.json']) stati.push(await chiedi(dove));
  verifica('un indirizzo web malfatto risponde «richiesta non valida» o «non trovato», mai un file che non deve uscire, e il server resta in piedi', stati.every((x) => x === 400 || x === 404) && await vivo(), stati.join(' '));
  ws = (await prova(PORTA, 'login', 'capo', 'segreta')).ws;
  ws.dici({ t: 'create', name: 'constructor', cls: 'lama', kd: 'fenice', sex: 'm' }); const no1 = await ws.aspetta((x) => x.t === 'auth_err');
  ws.posta.length = 0; ws.dici({ t: 'create', name: 'toString', cls: 'lama', kd: 'fenice', sex: 'm' }); const no2 = await ws.aspetta((x) => x.t === 'auth_err');
  verifica('un personaggio non si può chiamare «constructor» o «toString» (nomi che ogni tabella ha già)', !!no1 && !!no2);
  ws.dici({ t: 'create', name: 'Custode', cls: 'lama', kd: 'fenice', sex: 'm' }); const elenco = await ws.aspetta((x) => x.t === 'chars' && x.list.length === 1);
  ws.dici({ t: 'play', id: elenco.list[0].id }); await ws.aspetta((x) => x.t === 'enter');
  for (const veleno of [{ t: 'chat', m: { toString: 1 } }, { t: 'skill', s: { valueOf: 1 }, id: 1 }, { t: 'skill', s: ['folgorata'], id: 1 }, { t: 'move', x: { toString: null }, z: 1 }, { t: 'merc', a: 'prendi', i: { valueOf: 'x' } }]) ws.dici(veleno);
  ws.posta.length = 0; ws.dici({ t: 'eco' }); const eco = await ws.aspetta((x) => x.t === 'eco');
  await attesa(300);
  verifica('i campi che fingono di essere valori si scartano senza un errore nel diario', !!eco && !/Cannot convert object/.test(fs.readFileSync(path.join(srv.cartella, 'server.log'), 'utf8')));
  ws.close();
  ws = await filo(PORTA); const perMuto = await Promise.race([ws.chiuso, attesa(4000).then(() => -1)]);
  verifica('chi apre il collegamento e non entra viene chiuso (qui dopo un secondo e mezzo, davvero dopo due minuti)', perMuto === 4002, `chiusura ${perMuto}`);
  // cinque sbagli di fila sullo stesso filo
  ws = await filo(PORTA); let ultimi = [];
  for (let i = 0; i < 5; i++) { const da = ws.posta.length; ws.dici({ t: 'login', user: 'capo', pass: 'sbagliata' + i }); await ws.aspetta(() => ws.posta.length > da); ultimi.push(ws.posta[ws.posta.length - 1]); }
  const codice = await Promise.race([ws.chiuso, attesa(3000).then(() => -1)]);
  verifica('cinque password sbagliate di fila: il server saluta e chiude, dicendo perché', codice === 4001 && /Troppi tentativi/.test(ws.motivo) && ultimi.slice(0, 4).every((x) => x && /errati/.test(x.m)), `chiusura ${codice} «${ws.motivo}»`);
  // dodici sbagli al minuto dallo stesso indirizzo (cinque li abbiamo già fatti): poi non si prova più, nemmeno con quella giusta
  for (let i = 0; i < 7; i++) { const x = await prova(PORTA, 'login', 'capo', 'no' + i); x.ws.close(); }
  ({ ws, m } = await prova(PORTA, 'login', 'capo', 'segreta'));
  verifica('dodici sbagli in un minuto da un indirizzo: per un minuto non si prova più, e la password non viene nemmeno guardata', m && m.t === 'auth_err' && /Troppi tentativi da questo indirizzo/.test(m.m), m && m.m);
  ws.close();
  const diario = fs.readFileSync(path.join(srv.cartella, 'server.log'), 'utf8');
  verifica("il diario su file c'è anche fuori dalla solitaria, con l'ora davanti", /^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d {2}.*server avviato/m.test(diario) && /Registrazioni: aperte/.test(diario));
  srv.kill('SIGTERM'); await srv.uscito;
  verifica('alla chiusura salva ed esce pulito', srv.codice === 0, `codice ${srv.codice}`);
}
{
  // registrazioni chiuse; da questo computer senza LIMITI_ANCHE_QUI non si contano i tentativi (la solitaria e le prove)
  const srv = await accendi(PORTA + 1, 'due', { registrazioni: false }, { LIMITI_ANCHE_QUI: '0' });
  let { ws, m } = await prova(PORTA + 1, 'register', 'amico', 'parola');
  verifica('registrazioni chiuse: chi non ha un account non se lo fa, e gli si dice a chi chiedere', m && m.t === 'auth_err' && /registrazioni sono chiuse/.test(m.m), m && m.m);
  ws.close();
  ({ ws, m } = await prova(PORTA + 1, 'register', 'capo', 'segreta'));
  verifica('chi tiene il server il suo account lo fa sempre', m && m.t === 'auth_ok' && m.gm === 1);
  ws.dici({ t: 'create', name: 'Custode', cls: 'lama', kd: 'fenice', sex: 'm' });
  const ch = await ws.aspetta((x) => x.t === 'chars' && x.list.length === 1);
  ws.dici({ t: 'play', id: ch.list[0].id }); await ws.aspetta((x) => x.t === 'enter');
  ws.dici({ t: 'chat', m: '/registrazioni apri' }); await ws.aspetta((x) => x.t === 'sys' && /aperte/.test(x.m));
  const amico = await prova(PORTA + 1, 'register', 'amico', 'parola');
  verifica('riaperte dal gioco (/registrazioni apri), valgono subito e restano scritte nella configurazione', amico.m && amico.m.t === 'auth_ok' && JSON.parse(fs.readFileSync(srv.cfg, 'utf8')).registrazioni === true);
  amico.ws.close();
  let buoni = 0; for (let i = 0; i < 14; i++) { const x = await prova(PORTA + 1, 'login', 'amico', 'no' + i); if (x.m && /errati/.test(x.m.m)) buoni++; x.ws.close(); }
  const dopo = await prova(PORTA + 1, 'login', 'amico', 'parola');
  verifica('da questo stesso computer i tentativi non si contano (la solitaria, le prove)', buoni === 14 && dopo.m && dopo.m.t === 'auth_ok', `${buoni} risposte normali su 14`);
  dopo.ws.close(); ws.close(); srv.kill('SIGTERM'); await srv.uscito;
}
{
  // errori sfuggiti a tutti: una bomba caricata nello stesso processo del server
  const bomba = path.join(cartella, 'bomba.mjs');
  fs.writeFileSync(bomba, "const n = Number(process.env.BOMBE || 1), da = Number(process.env.BOMBE_DA || 1500);\nfor (let i = 0; i < n; i++) setTimeout(() => { throw new Error('bomba finta ' + i); }, da + i * 60);\nif (process.env.PROMESSA) setTimeout(() => { Promise.reject(new Error('promessa finta')); }, da);\n");
  let srv = await accendi(PORTA + 2, 'tre', { gmDaFuori: true, gmAccounts: ['capo', 'lontano'] }, { BOMBE: '2', PROMESSA: '1' }, ['--import', pathToFileURL(bomba).href]);
  if (FUORI) {
    // chi ospita su una macchina lontana non ha un «questo computer» da cui registrarsi: `gmDaFuori: true` in config.json, e il server avvisa che allora vale per chiunque
    const lontano = await prova(PORTA + 2, 'register', 'lontano', 'segreta', FUORI);
    verifica('con gmDaFuori in config.json il nome si registra anche da fuori (e il server avvisa che lo può fare chiunque)', lontano.m && lontano.m.t === 'auth_ok' && lontano.m.gm === 1 && /lo può registrare CHIUNQUE/.test(srv.detto), lontano.m && lontano.m.m);
    lontano.ws.close();
  }
  await attesa(1900);
  const { ws, m } = await prova(PORTA + 2, 'register', 'capo', 'segreta');
  const diario = fs.readFileSync(path.join(srv.cartella, 'server.log'), 'utf8');
  verifica('un errore sfuggito a tutti (un timer, una promessa) finisce nel diario e il server resta in piedi', m && m.t === 'auth_ok' && srv.codice === undefined && /Errore non gestito: Error: bomba finta 0/.test(diario) && /Promessa non gestita: Error: promessa finta/.test(diario) && /bomba\.mjs/.test(diario));
  ws.close(); srv.kill('SIGTERM'); await srv.uscito;
  srv = await accendi(PORTA + 2, 'tre', {}, { BOMBE: '12', BOMBE_DA: '2500' }, ['--import', pathToFileURL(bomba).href]);
  verifica("quando l'account GM esiste già, all'avvio l'avviso non c'è più", /Account GM: capo/.test(srv.detto) && !/NON ESISTE ANCORA/.test(srv.detto));
  const entrato = await prova(PORTA + 2, 'login', 'capo', 'segreta');
  entrato.ws.dici({ t: 'create', name: 'Custode', cls: 'lama', kd: 'fenice', sex: 'm' });
  const ch = await entrato.ws.aspetta((x) => x.t === 'chars' && x.list.length === 1);
  entrato.ws.dici({ t: 'play', id: ch.list[0].id }); await entrato.ws.aspetta((x) => x.t === 'enter');
  entrato.ws.dici({ t: 'chat', m: '/tael 777' });
  const codice = await Promise.race([srv.uscito, attesa(6000).then(() => -1)]);
  const salvato = JSON.parse(fs.readFileSync(path.join(srv.cartella, 'db.json'), 'utf8'));
  const tael = Object.values(salvato.chars || {}).map((c) => c.tael)[0];
  verifica('dieci di fila in dieci secondi: qualcosa è rotto davvero, si salva tutto e si esce', codice === 1 && tael >= 777, `uscita ${codice}, tael salvati ${tael}`);
}
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

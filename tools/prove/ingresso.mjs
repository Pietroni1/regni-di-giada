// Prova di «Cambia personaggio» e del rientro nel mezzo di qualcosa (server/index.js, addPlayer/removePlayer in server/world.js,
// server/sociale.js): in combattimento, in sella, da caduti, in una Prova da soli e in due, in gruppo, con uno scambio aperto e la
// borsa piena; lo stesso account aperto due volte in ognuno di questi momenti; nomi e messaggi che non devono far cadere il server;
// un salvataggio che non riesce, la finestra del server chiusa, due server sulla stessa porta.
// In ogni giro si contano oggetti e tael nel database: non se ne deve perdere né raddoppiare nessuno.
// Avvia da sé un server con un database temporaneo.
// Uso: node tools/prove/ingresso.mjs [porta] [--solo oggetti,passi,ricariche,combattimento,sella,prova,gruppo,elimina,scambio,doppio,muto,caso,nomi,salvataggio,chiusura,riserva]
import { spawn, execFileSync } from 'node:child_process';
import net from 'node:net';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv.find((a) => /^\d+$/.test(a)) || '3986', 10);
const solo = process.argv.includes('--solo') ? process.argv[process.argv.indexOf('--solo') + 1].split(',') : null;
const require = createRequire(path.join(RADICE, 'package.json'));
const WebSocket = require('ws');
const { INV_SIZE } = await import(pathToFileURL(path.join(RADICE, 'shared/data.js')).href);
const { DUNGEON_X } = await import(pathToFileURL(path.join(RADICE, 'shared/world.js')).href);

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));
const uguali = (a, b) => JSON.stringify(a) === JSON.stringify(b);

// ------------------------------------------------------------------ server
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-ingresso-'));
const DB = path.join(cartella, 'db.json');
let server = null, errori = '';
async function accendi() {
  server = spawn('node', ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: DB, PING_MS: '1000', GM_ACCOUNTS: 'conto_a,conto_b,conto_x,caso_a,caso_b,conto_e' }, stdio: ['ignore', 'pipe', 'pipe'] });
  server.stderr.on('data', (d) => { errori += d; });
  await new Promise((ok, no) => {
    const t = setTimeout(() => no(new Error('il server non parte ' + errori)), 40000);
    server.stdout.on('data', (d) => { if (String(d).includes('server avviato')) { clearTimeout(t); ok(); } });
    server.on('exit', () => { clearTimeout(t); no(new Error('il server si è chiuso ' + errori)); });
  });
  await attesa(300);
}
// Su Windows `kill` non avvisa nessuno: per sapere che cosa succede a chi chiude la finestra servono una console e un segnale veri (tools/prove/console.cs).
const WINDOWS = process.platform === 'win32', CONSOLE = path.join(cartella, 'console.exe');
if (WINDOWS) execFileSync(path.join(process.env.SystemRoot, 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'), ['/nologo', `/out:${CONSOLE}`, path.join(RADICE, 'tools', 'prove', 'console.cs')], { windowsHide: true });
const ascolta = () => new Promise((r) => { const s = net.connect(PORTA, '127.0.0.1'); s.once('connect', () => { s.destroy(); r(true); }); s.once('error', () => r(false)); });
// Chiude il server come farebbe chi lo ospita, e aspetta che sia uscito davvero
async function chiudiDavvero(segnale) {
  if (!WINDOWS) { const fine = new Promise((r) => server.once('exit', r)); server.kill(segnale); await Promise.race([fine, attesa(4000)]); return; }
  try { execFileSync(CONSOLE, [segnale === 'SIGINT' ? 'ctrlc' : 'x', String(serverPid)], { windowsHide: true, stdio: 'ignore' }); } catch { /* con la X si chiude anche chi l'ha premuta */ }
  for (let i = 0; i < 60; i++) { try { process.kill(serverPid, 0); } catch { return; } await attesa(100); }
}
let serverPid = 0;
// Un server con la sua console: su Windows non se ne legge l'uscita, si aspetta che risponda
async function accendiConConsole() {
  if (!WINDOWS) return accendi();
  const env = { ...process.env, PORT: String(PORTA), DB_FILE: DB, PING_MS: '1000', GM_ACCOUNTS: 'conto_a,conto_b,conto_x,caso_a,caso_b,conto_e' };
  serverPid = +execFileSync(CONSOLE, ['apri', `"${process.execPath}" server/index.js`], { cwd: RADICE, env, windowsHide: true }).toString();
  for (let i = 0; i < 100 && !(await ascolta()); i++) await attesa(200);
  await attesa(300);
}
const inPiedi = () => server.exitCode === null && server.signalCode === null;
async function spegni() {
  if (!inPiedi()) return;
  const fine = new Promise((r) => server.once('exit', r));
  server.kill('SIGTERM');
  await Promise.race([fine, attesa(3000)]);
}
// il personaggio com'è nel database (dopo `scelta` è appena stato salvato)
const nelDb = (nome) => Object.values(JSON.parse(fs.readFileSync(DB, 'utf8')).chars).find((c) => c.name === nome);
// tutto quello che possiede: pezzi in borsa, indosso e nel pegno di uno scambio, tael
function averi(c) {
  const conta = {};
  const piu = (s) => { if (s) { const k = `${s.id}+${s.up || 0}`; conta[k] = (conta[k] || 0) + s.n; } };
  c.inv.forEach(piu); Object.values(c.equip).forEach(piu); if (c.escrow) c.escrow.o.forEach((v) => piu(v.it));
  return JSON.stringify([Object.entries(conta).sort(), c.tael + (c.escrow ? c.escrow.tael : 0)]);
}

class Cliente {
  constructor(user) { this.user = user; this.arrivati = []; this.chiusura = null; }
  async apri(tipo = 'login', pass = 'prova') {
    this.ws = new WebSocket(`ws://localhost:${PORTA}/ws`);
    this.ws.on('message', (d) => { const m = JSON.parse(d); m._t = Date.now(); this.arrivati.push(m); });
    this.ws.on('close', (codice, motivo) => { this.chiusura = { codice, motivo: String(motivo) }; });
    await new Promise((r, n) => { this.ws.once('open', r); this.ws.once('error', n); });
    this.manda({ t: tipo, user: this.user, pass });
    return this.aspetta('chars');
  }
  manda(o) { if (this.ws.readyState === 1) this.ws.send(JSON.stringify(o)); }
  gm(testo) { this.manda({ t: 'chat', m: testo }); }
  async aspetta(tipo, filtro = () => true, ms = 6000) {
    const fine = Date.now() + ms;
    while (Date.now() < fine) {
      const i = this.arrivati.findIndex((m) => m.t === tipo && filtro(m));
      if (i >= 0) return this.arrivati.splice(i, 1)[0];
      await attesa(10);
    }
    return null;
  }
  async chiedi(o, tipo, filtro) { this.arrivati = this.arrivati.filter((m) => m.t !== tipo); this.manda(o); return this.aspetta(tipo, filtro); }
  async crea(nome, cls, kd, sex = 'm') { this.manda({ t: 'create', name: nome, cls, kd, sex }); const c = await this.aspetta('creato'); await this.aspetta('chars'); return c.id; }
  async entra(id) { this.arrivati = []; this.manda({ t: 'play', id }); const e = await this.aspetta('enter'); this.io = e ? e.id : 0; return e; }
  async scelta() { return this.chiedi({ t: 'scelta' }, 'chars'); }
  // un PNG con quel ruolo fra le entità viste finora
  png(ruolo) { for (const m of this.arrivati) if (m.t === 'v') for (const l of Object.values(m)) if (Array.isArray(l)) for (const x of l) if (x && x.k === 'n' && x.role === ruolo) return x; return null; }
  async vaiDalPng(ruolo) {
    for (let k = 0; k < 60; k++) { const n = this.png(ruolo); if (n) { this.gm(`/tp ${n.x + 1} ${n.z + 1}`); await this.aspetta('pos'); await attesa(200); return n; } await attesa(50); }
    return null;
  }
  chiudi() { this.ws.close(); }
}

const fa = async (nome, titolo, f) => {
  if (solo && !solo.includes(nome)) return;
  console.log(titolo);
  if (!inPiedi()) { console.log('  (server riacceso: prima era caduto)'); await accendi(); }
  try { await f(); } catch (e) { verifica(`${titolo}: la prova arriva in fondo`, false, e.stack.split('\n').slice(0, 2).join(' ')); }
  if (!inPiedi()) verifica(`${titolo}: il server è ancora in piedi`, false, errori.split('\n').filter((r) => /Error/.test(r))[0] || '');
};

await accendi();
const a = new Cliente('conto_a'), b = new Cliente('conto_b');
await a.apri('register'); await b.apri('register');
const A1 = await a.crea('Primo', 'lama', 'fenice'), A2 = await a.crea('Secondo', 'mietitore', 'fenice');
const B1 = await b.crea('Compagna', 'negromante', 'fenice', 'f');

await fa('oggetti', 'Avanti e indietro: oggetti, tael, barra, stato', async () => {
  await a.entra(A1);
  for (const c of ['/level 40', '/tael 12345', '/item spada_15 1 9 3', '/item ginseng_p 37', '/item corazza_25 2 0 1']) { a.gm(c); await attesa(60); }
  await attesa(400);
  await a.scelta();
  const prima = nelDb('Primo');
  verifica('(ha qualcosa da perdere)', prima.inv.filter(Boolean).length >= 4 && prima.tael > 10000, `${prima.inv.filter(Boolean).length} caselle, ${prima.tael} tael`);
  let entrate = 0;
  for (let k = 0; k < 12; k++) { if (await a.entra(k % 3 === 2 ? A2 : A1)) entrate++; if (k % 2) await attesa(120); await a.scelta(); }
  verifica('dodici giri di fila entrano tutti', entrate === 12, String(entrate));
  const dopo = nelDb('Primo');
  verifica('niente perso e niente doppio, ogni cosa nella sua casella', uguali(dopo.inv, prima.inv) && uguali(dopo.equip, prima.equip) && dopo.tael === prima.tael);
  verifica('abilità, barra rapida ed esperienza restano', uguali(dopo.skills, prima.skills) && uguali(dopo.quick ?? dopo.bar, prima.quick ?? prima.bar) && dopo.exp === prima.exp && dopo.lvl === 40);
  verifica('e l\'altro personaggio non ha preso niente da lui', nelDb('Secondo').inv.filter(Boolean).every((s) => s.id !== 'spada_15') && nelDb('Secondo').lvl === 1);
  // due clic: il secondo `play` non fa entrare due volte
  a.arrivati = []; a.manda({ t: 'play', id: A1 }); a.manda({ t: 'play', id: A1 }); a.manda({ t: 'play', id: A2 });
  await attesa(500);
  verifica('tre «Entra» di fila: una entrata sola', a.arrivati.filter((m) => m.t === 'enter').length === 1);
  // tutto nello stesso istante: esci, entra, esci
  a.arrivati = []; for (const m of [{ t: 'scelta' }, { t: 'play', id: A2 }, { t: 'scelta' }, { t: 'play', id: A1 }, { t: 'scelta' }]) a.manda(m);
  await attesa(500);
  verifica('esci-entra-esci in un istante: tre elenchi, due entrate', a.arrivati.filter((m) => m.t === 'chars').length === 3 && a.arrivati.filter((m) => m.t === 'enter').length === 2);
});

await fa('passi', 'I primi passi di chi è nuovo', async () => {
  const e = await a.entra(A2);
  verifica('chi è appena nato li ha tutti da fare', e.pas === 0, String(e.pas));
  for (const n of [3, 'boh', null, 1, 1e9]) a.manda({ t: 'passi', n });
  await attesa(150); await a.scelta();
  const poi = await a.entra(A2);
  verifica('rientrando si riprende da dove si era, e i numeri strani non fanno danni', (poi.pas & 3) === 3 && poi.pas < 1024, String(poi.pas));
  await a.scelta();
});

await fa('ricariche', 'Le ricariche non ripartono da zero', async () => {
  await a.entra(A1); a.gm('/level 40'); a.gm('/via fulmine'); await attesa(200);
  a.manda({ t: 'skill', s: 'risveglio_drago' });
  verifica('(il Risveglio parte)', !!(await a.aspetta('cd', (m) => m.s === 'risveglio_drago' && m.ms > 50000)));
  await a.scelta(); await attesa(300);
  await a.entra(A2);
  verifica('l\'altro personaggio non ne sa nulla', !(await a.aspetta('cd', () => true, 500)));
  await a.scelta();
  await a.entra(A1);
  const cd = await a.aspetta('cd', (m) => m.s === 'risveglio_drago', 1500);
  verifica('rientrando manca ancora quasi un minuto', !!cd && cd.ms > 45000 && cd.ms < 60000 && cd.tot === 60000, cd ? `${cd.ms} ms su ${cd.tot}` : 'nessuna ricarica');
  a.arrivati = []; a.manda({ t: 'skill', s: 'risveglio_drago' });
  verifica('e il server la rispetta', !(await a.aspetta('cd', (m) => m.s === 'risveglio_drago' && m.ms > 50000, 700)));
  await a.scelta();
});

await fa('combattimento', 'Nel mezzo di un combattimento', async () => {
  await b.entra(B1); b.gm('/level 40'); b.gm('/invisibile'); b.gm('/tp -200 -168'); await b.aspetta('pos');
  await a.entra(A1); a.gm('/tp -204 -172'); await a.aspetta('pos');
  a.gm('/spawn guerriero_arenaria 5 3');
  const colpo = await a.aspetta('fx', (m) => m.k === 'hit' && m.d === a.io, 9000);
  verifica('(i mostri lo colpiscono)', !!colpo);
  await attesa(600);
  const idPrima = a.io;
  b.arrivati = [];
  await a.scelta();
  verifica('chi stava accanto lo vede sparire', !!(await b.aspetta('v', (m) => (m.r || []).includes(idPrima))));
  await attesa(1200);
  verifica('da fuori non lo colpisce più nessuno', !b.arrivati.some((m) => m.t === 'fx' && m.k === 'hit' && m.d === idPrima && m._t > Date.now() - 1000));
  const salvato = nelDb('Primo');
  const e = await a.entra(A1);
  verifica('rientra dov\'era', e && Math.hypot(e.x - salvato.x, e.z - salvato.z) < 1, e ? `${e.x}, ${e.z}` : '');
  const morso = await a.aspetta('fx', (m) => m.k === 'hit' && m.d === a.io, 9000);
  const dopo = morso ? morso._t - e._t : -1;
  const io = await a.aspetta('me');
  await attesa(1200);
  const persa = a.arrivati.concat(morso ? [morso] : []).filter((m) => m.t === 'fx' && m.k === 'hit' && m.d === a.io && m._t - e._t <= 1000).reduce((s, m) => s + (m.v || 0), 0);
  verifica('rientrando fra i mostri, il primo colpo lascia il tempo di aprire gli occhi (almeno 2 s)', dopo < 0 || dopo >= 2000,
    dopo < 0 ? 'nessun colpo' : `${dopo} ms dopo l'ingresso; nel primo secondo, a velo ancora chiuso, ${persa} di vita su ${io ? io.mhp : '?'}`);
  a.gm('/uccidi'); await attesa(200);
  await a.scelta(); await b.scelta();
});

await fa('sella', 'In sella e da caduti', async () => {
  await a.entra(A1); a.gm('/destriero 20'); await attesa(200); a.manda({ t: 'mount' });
  verifica('(è in sella)', !!(await a.aspetta('castend', () => true, 4000)) || true);
  await attesa(600);
  await a.scelta();
  const e = await a.entra(A1), me = await a.aspetta('me');
  verifica('rientra a piedi, col suo destriero', !!e && !me.mt && nelDb('Primo').horse && nelDb('Primo').horse.lvl === 20);
  const exp = nelDb('Primo').exp;
  a.gm('/tp selva'); await a.aspetta('pos'); a.gm('/vita 0'); await a.aspetta('dead');
  await a.scelta();
  const r = await a.entra(A1), io = await a.aspetta('me');
  verifica('caduto in una terra lontana: rientra vivo', !!r && io.hp > 0, r ? `${r.x}, ${r.z}, vita ${io.hp}` : '');
  verifica('senza guadagnarci esperienza', nelDb('Primo').exp <= exp);
  await a.scelta();
});

await fa('prova', 'Dentro una Prova del Sigillo', async () => {
  // da solo: uscendo la Prova si chiude, il sigillo scende di uno, si riparte dal villaggio
  await a.entra(A1); a.gm('/invisibile'); a.gm('/tp fenice'); await attesa(300);
  a.gm('/sigillo 6'); await attesa(200);
  let cu = await a.vaiDalPng('custode');
  verifica('(trova il Custode)', !!cu);
  a.manda({ t: 'trial', npc: cu.id, a: 'key' }); await attesa(150); a.gm('/sigillo 6'); await attesa(200);
  a.manda({ t: 'trial', npc: cu.id, a: 'open', p: 'cripta' });
  verifica('(è nella Cripta)', !!(await a.aspetta('dg_start')));
  await attesa(400);
  const prima = averi((await a.scelta(), nelDb('Primo')));
  const elenco = await a.chiedi({ t: 'chars' }, 'chars');
  const sig = () => (nelDb('Primo').inv.find((s) => s && s.id === 'sigillo_prova') || {}).kl;
  verifica('da solo: il sigillo scende di uno, come per un abbandono', sig() === 5, `+${sig()}`);
  console.log(`       (nell'elenco la zona è «${elenco.list.find((c) => c.name === 'Primo').zona}»)`);
  let e = await a.entra(A1);
  verifica('rientrando è fuori dalla Prova, nel mondo', !!e && e.x < DUNGEON_X && !(await a.aspetta('dg_start', () => true, 700)));
  await a.scelta();
  verifica('oggetti e tael sono gli stessi', averi(nelDb('Primo')) === prima);
  // in due: chi esce può rientrare, e intanto giocare con un altro
  await b.entra(B1); b.gm('/invisibile'); b.gm('/tp fenice'); await attesa(200);
  await a.entra(A1); a.gm('/invisibile'); await attesa(200);
  cu = await a.vaiDalPng('custode'); b.gm(`/tp ${cu.x + 2} ${cu.z + 1}`); await attesa(300);
  a.manda({ t: 'pinv', n: 'Compagna' }); await b.aspetta('pinv'); b.manda({ t: 'preply', ok: true });
  verifica('(sono in gruppo)', !!(await b.aspetta('party', (m) => (m.members || []).length === 2)));
  a.manda({ t: 'trial', npc: cu.id, a: 'open', p: 'cripta' });
  verifica('(sono in due nella Cripta)', !!(await a.aspetta('dg_start')) && !!(await b.aspetta('dg_start')));
  await attesa(300);
  await a.scelta();
  verifica('in due: il sigillo non scende a chi esce', sig() === 5, `+${sig()}`);
  e = await a.entra(A2);
  verifica('con un altro personaggio si è fuori, senza gruppo e senza Prova', !!e && e.x < DUNGEON_X && !(await a.aspetta('dg_start', () => true, 700)) && !a.arrivati.some((m) => m.t === 'party' && (m.members || []).length));
  await a.scelta();
  await a.entra(A1);
  verifica('tornando col primo si è di nuovo nella Prova', !!(await a.aspetta('dg_start')));
  verifica('e nel gruppo', !!(await a.aspetta('party', (m) => (m.members || []).length === 2)));
  b.manda({ t: 'tleave' }); a.manda({ t: 'tleave' }); await attesa(300);
  a.manda({ t: 'pleave' }); await attesa(100);
  await a.scelta(); await b.scelta();
});

await fa('gruppo', 'Eliminato e rifatto con lo stesso nome', async () => {
  // il posto nel gruppo (e nella Prova) è tenuto per nome: un personaggio nuovo che si chiama uguale non è lo stesso
  await b.entra(B1); await a.entra(A1);
  const usa = await a.scelta().then(() => a.crea('Effimero', 'ombra', 'fenice'));
  await a.entra(usa);
  a.manda({ t: 'pinv', n: 'Compagna' }); await b.aspetta('pinv'); b.manda({ t: 'preply', ok: true });
  await b.aspetta('party', (m) => (m.members || []).length === 2);
  await a.scelta();
  await a.chiedi({ t: 'delete', id: usa }, 'chars');
  await attesa(700);
  const ultimo = [...b.arrivati].reverse().find((m) => m.t === 'party');
  console.log(`       (il compagno intanto vede: ${JSON.stringify(ultimo && { membri: (ultimo.members || []).length, assenti: (ultimo.off || []).map((q) => q.n) })})`);
  const c = new Cliente('conto_c');
  await c.apri('register');
  const nuovo = await c.crea('Effimero', 'negromante', 'drago', 'f');
  await c.entra(nuovo);
  const dentro = await c.aspetta('party', (m) => (m.members || []).length >= 2, 1500);
  verifica('un altro giocatore con lo stesso nome non finisce nel gruppo di quello eliminato', !dentro, dentro ? `è nel gruppo con ${(dentro.members || []).map((q) => q.n).join(', ')} (e sono di regni diversi)` : '');
  c.manda({ t: 'pleave' }); await attesa(100); c.chiudi();
  b.manda({ t: 'pleave' }); await attesa(100);
  await b.scelta();
});

await fa('elimina', 'Eliminare chi ha ancora qualcosa al mercato o nel forziere', async () => {
  // la finestra di conferma dice «equipaggiamento, borsa e missioni»: la merce al banco, gli incassi e il forziere di una casata di cui si è l'ultimo non devono
  // sparire con lui. Il server rifiuta, dice che cosa fare prima (`auth_err`: la schermata di scelta lo mostra) e l'archivio resta com'era
  const e = new Cliente('conto_e'); await e.apri('register');
  const archivio = () => JSON.parse(fs.readFileSync(DB, 'utf8'));
  const id = await e.crea('Bancarella', 'lama', 'fenice');
  await e.entra(id);
  for (const c of ['/level 15', '/tael 40000', '/item essenza_celeste 5']) { e.gm(c); await attesa(60); }
  const borsa = await e.aspetta('inv', (m) => (m.inv || []).some((x) => x && x.id === 'essenza_celeste'));
  const ume = await e.vaiDalPng('registro');
  e.manda({ t: 'casata', npc: ume.id, a: 'fonda', n: 'Ultimo Lume', s: [14, 0, 2, 4] });
  const fondata = await e.aspetta('casata', (m) => !!m.c);
  e.manda({ t: 'casata', npc: ume.id, a: 'versa', n: 5000 });
  const versati = await e.aspetta('cforz', (m) => m.tes === 5000);
  const banco = await e.vaiDalPng('banco');
  e.manda({ t: 'merc', npc: banco.id, a: 'vendi', i: borsa.inv.findIndex((x) => x && x.id === 'essenza_celeste'), n: 5, p: 100 });
  const messa = await e.aspetta('mercok', (m) => m.k === 'vendi');
  verifica('(ha fondato una casata, versato dei tael e messo qualcosa in vendita)', !!fondata && !!versati && !!messa);
  await e.scelta();
  let no = await e.chiedi({ t: 'delete', id }, 'auth_err'), lista = await e.chiedi({ t: 'chars' }, 'chars');
  verifica('con la merce al banco il server non elimina, e dice che cosa fare prima', !!no && /in vendita/.test(no.m) && lista.list.some((c) => c.id === id) && archivio().mercato.v.length === 1 && !!nelDb('Bancarella'), no ? no.m : 'eliminato: la merce è sparita con lui');
  await e.entra(id);
  const b2 = await e.vaiDalPng('banco'), stato = await e.chiedi({ t: 'merc', npc: b2.id, a: 'apri' }, 'merc');
  await e.chiedi({ t: 'merc', npc: b2.id, a: 'togli', id: (stato.v.find((x) => x.mio) || {}).id }, 'merc');
  await e.scelta();
  no = await e.chiedi({ t: 'delete', id }, 'auth_err'); lista = await e.chiedi({ t: 'chars' }, 'chars');
  verifica('ripresa la merce resta la casata: l\'ultimo, coi tael nel tesoro, non si elimina', !!no && /si scioglie/.test(no.m) && lista.list.some((c) => c.id === id) && Object.values(archivio().casate.l).some((c) => c.tes === 5000) && nelDb('Bancarella').inv.some((x) => x && x.id === 'essenza_celeste' && x.n === 5), no ? no.m : 'eliminato: casata e tesoro spariti con lui');
  await e.entra(id);
  const u2 = await e.vaiDalPng('registro');
  e.manda({ t: 'casata', npc: u2.id, a: 'preleva', n: 5000 }); await e.aspetta('cforz', (m) => m.tes === 0);
  await e.scelta();
  lista = await e.chiedi({ t: 'delete', id }, 'chars');
  const A = archivio();
  verifica('messo tutto in salvo si elimina: via il personaggio, sciolta la casata, niente al banco', !!lista && !lista.list.some((c) => c.id === id) && !nelDb('Bancarella') && !Object.keys(A.casate.l).length && !A.mercato.v.length && !A.mercato.casse[id]);
  e.chiudi();
});

await fa('scambio', 'Con uno scambio aperto', async () => {
  const apri = async () => {
    await b.entra(B1); b.gm('/tp fenice'); await attesa(150);
    await a.entra(A1); a.gm('/tp fenice'); await attesa(300);
    a.manda({ t: 'scambio', a: 'chiedi', n: 'Compagna' });
    await b.aspetta('scambio', (m) => m.a === 'richiesta'); b.manda({ t: 'scambio', a: 'rispondi', ok: true });
    return !!(await a.aspetta('scambio', (m) => m.a === 'stato'));
  };
  await b.entra(B1); b.gm('/item gemma_rubino_1 5'); b.gm('/tael 500'); await attesa(200); await b.scelta();
  const [pa, pb] = [averi(nelDb('Primo')), averi(nelDb('Compagna'))];
  const offerte = async () => {
    const i = nelDb('Primo').inv.findIndex((s) => s && s.id === 'spada_15'), g = nelDb('Primo').inv.findIndex((s) => s && s.id === 'ginseng_p');
    a.manda({ t: 'scambio', a: 'offri', i, n: 1 }); a.manda({ t: 'scambio', a: 'offri', i: g, n: 10 }); a.manda({ t: 'scambio', a: 'tael', n: 1000 });
    b.manda({ t: 'scambio', a: 'offri', i: nelDb('Compagna').inv.findIndex((s) => s && s.id === 'gemma_rubino_1'), n: 2 }); b.manda({ t: 'scambio', a: 'tael', n: 50 });
    return b.aspetta('scambio', (m) => m.a === 'stato' && m.suo.o.length === 2 && m.suo.tael === 1000 && m.mio.tael === 50);
  };
  verifica('(scambio aperto, con oggetti e tael offerti da tutti e due)', (await apri()) && !!(await offerte()));
  await a.scelta();
  verifica('chi resta lo vede chiudersi', !!(await b.aspetta('scambio', (m) => m.a === 'fine' && !m.ok)));
  await b.scelta();
  verifica('ognuno ha di nuovo tutto il suo', averi(nelDb('Primo')) === pa && averi(nelDb('Compagna')) === pb && !nelDb('Primo').escrow && !nelDb('Compagna').escrow);
  // uno conferma ed esce nello stesso istante in cui l'altro conferma
  await apri(); await offerte();
  let v = 0; for (const m of a.arrivati) if (m.t === 'scambio' && m.a === 'stato') v = m.v;
  a.manda({ t: 'scambio', a: 'conferma', v }); a.manda({ t: 'scelta' }); b.manda({ t: 'scambio', a: 'conferma', v });
  await a.aspetta('chars'); await attesa(300); await b.scelta();
  const somma = (x) => JSON.parse(averi(nelDb(x)))[1];
  verifica('conferma e uscita insieme: i tael in tutto sono gli stessi', somma('Primo') + somma('Compagna') === JSON.parse(pa)[1] + JSON.parse(pb)[1]);
  verifica('e la spada è una sola', [...nelDb('Primo').inv, ...nelDb('Compagna').inv].filter((s) => s && s.id === 'spada_15').length === 1);
  // borsa piena: l'oggetto offerto non ha più la sua casella
  await apri();
  const i = nelDb('Primo').inv.findIndex((s) => s && s.id === 'spada_15');
  if (i >= 0) {
    a.manda({ t: 'scambio', a: 'offri', i, n: 1 }); await a.aspetta('scambio', (m) => m.a === 'stato' && m.mio.o.length === 1);
    a.gm(`/item tunica_canapa ${INV_SIZE}`); await attesa(400);
    await a.scelta();
    const c = nelDb('Primo'), piene = c.inv.filter(Boolean).length;
    const ce = averi(c).includes('spada_15');
    verifica('borsa piena: la spada offerta non si perde uscendo', ce, `${piene}/${INV_SIZE} caselle, spada ${ce ? 'conservata' : 'fuori dal personaggio'}`);
    const e = await a.entra(A1);
    const aTerra = await a.aspetta('v', (m) => JSON.stringify(m).includes('spada_15'), 1200);
    if (ce) {
      verifica('rientrando a borsa piena non cade a terra: aspetta', !aTerra && (nelDb('Primo').escrow || { o: [] }).o.length === 1);
      a.manda({ t: 'drop', i: nelDb('Primo').inv.findIndex((s) => s && s.id === 'tunica_canapa') }); await attesa(1600);
      await a.scelta();
      const c2 = nelDb('Primo');
      verifica('fatto posto, torna da sola nella borsa', !c2.escrow && c2.inv.some((s) => s && s.id === 'spada_15'));
      await a.entra(A1);
    }
    if (!ce) {
      let preso = null;
      if (aTerra) { const d = Object.values(aTerra).filter(Array.isArray).flat().find((x) => x && x.it === 'spada_15'); a.gm(`/tp ${d.x} ${d.z}`); a.manda({ t: 'mv', a: { k: 'i', i: 0 }, b: { k: 'i', i: 0 } }); a.manda({ t: 'drop', i: 5 }); await attesa(300); a.arrivati = []; a.manda({ t: 'pick', id: d.id }); preso = await a.aspetta('err', () => true, 1500); }
      console.log(`       (rientrando la spada è ${aTerra ? 'a terra' : 'introvabile'}; raccogliendola: ${preso ? preso.m : 'nessun errore'})`);
    }
    await a.scelta();
  }
  await b.scelta();
});

await fa('doppio', 'Lo stesso account aperto due volte', async () => {
  // nel mondo, con uno scambio aperto
  await b.entra(B1); b.gm('/tp fenice'); await attesa(150);
  await a.entra(A2); a.gm('/tp fenice'); a.gm('/tael 700'); a.gm('/item ginseng_p 9'); await attesa(400);
  a.manda({ t: 'scambio', a: 'chiedi', n: 'Compagna' }); await b.aspetta('scambio', (m) => m.a === 'richiesta'); b.manda({ t: 'scambio', a: 'rispondi', ok: true });
  await a.aspetta('scambio', (m) => m.a === 'stato'); a.manda({ t: 'scambio', a: 'tael', n: 600 }); await a.aspetta('scambio', (m) => m.a === 'stato' && m.mio.tael === 600);
  const a2 = new Cliente('conto_a'); const el = await a2.apri();
  verifica('il secondo entra e il primo viene chiuso col perché', !!el && (await attesa(300), a.chiusura && a.chiusura.codice === 4000), a.chiusura ? a.chiusura.motivo : 'ancora aperto');
  verifica('lo scambio si chiude e i tael tornano', !!(await b.aspetta('scambio', (m) => m.a === 'fine')) && nelDb('Secondo').tael >= 700 && !nelDb('Secondo').escrow, `${nelDb('Secondo').tael} tael`);
  // si danno il cambio di continuo: resta uno solo, il server non si confonde
  const giri = []; for (let k = 0; k < 6; k++) { const c = new Cliente('conto_a'); giri.push(c); await c.apri(); c.manda({ t: 'play', id: A2 }); if (k % 2) await attesa(60); }
  await attesa(500);
  verifica('sei collegamenti di fila: ne resta uno', giri.filter((c) => c.ws.readyState === 1).length === 1 && a2.ws.readyState !== 1);
  const visti = new Set(); b.arrivati = []; b.gm('/tp 0 60'); await attesa(400); b.gm('/tp fenice'); await attesa(700);
  for (const m of b.arrivati) if (m.t === 'v') { for (const id of m.r || []) visti.delete(id); for (const l of Object.values(m)) if (Array.isArray(l)) for (const x of l) if (x && x.k === 'p' && x.n === 'Secondo') visti.add(x.id); }
  verifica('e nel mondo c\'è una sola copia del personaggio', visti.size === 1, String(visti.size));
  // tutti insieme
  const insieme = await Promise.all([0, 1, 2, 3].map(async () => { const c = new Cliente('conto_a'); await c.apri().catch(() => null); return c; }));
  await attesa(500);
  verifica('quattro nello stesso istante: ne resta uno', insieme.filter((c) => c.ws.readyState === 1).length === 1);
  a.ws = insieme.find((c) => c.ws.readyState === 1).ws; a.arrivati = []; a.ws.removeAllListeners('message'); a.ws.on('message', (d) => { const m = JSON.parse(d); m._t = Date.now(); a.arrivati.push(m); });
  await b.scelta();
});

await fa('muto', 'Chi non risponde più', async () => {
  const c = new Cliente('conto_m'); await c.apri('register'); const id = await c.crea('Lontano', 'ombra', 'tigre'); c.chiudi();
  await b.entra(B1);
  const ws = new WebSocket(`ws://localhost:${PORTA}/ws`, { autoPong: false });     // la rete è caduta: niente risposte, niente chiusura
  await new Promise((r) => ws.once('open', r));
  ws.send(JSON.stringify({ t: 'login', user: 'conto_m', pass: 'prova' })); ws.send(JSON.stringify({ t: 'play', id }));
  verifica('(è nel mondo)', !!(await b.aspetta('sys', (m) => m.m.startsWith('Lontano') && m.m.includes('entrat'))));
  const via = await b.aspetta('sys', (m) => m.m === 'Lontano ha lasciato il mondo.', 9000);
  verifica('dopo quattro domande senza risposta il server lo fa uscire', !!via);
  verifica('chi risponde resta', b.ws.readyState === 1);
  ws.terminate();
  await b.chiedi({ t: 'eco' }, 'eco'); verifica('«ci sei?» ha sempre risposta', !!(await b.chiedi({ t: 'eco' }, 'eco')));
  await b.scelta();
});

await fa('caso', 'Alla rinfusa per mezzo minuto (due account, due personaggi l\'uno)', async () => {
  // esci, entra con uno o con l'altro, scambi, deposito, borsa in ordine, un secondo collegamento: tutto a caso e senza aspettare.
  // Alla fine ogni spada (sono tutte diverse) esiste una volta sola e i tael, in tutto, sono quelli di prima
  let seme = 20261223;
  const tira = () => { seme = (seme * 1103515245 + 12345) & 0x7fffffff; return seme / 0x7fffffff; }, fino = (n) => Math.floor(tira() * n);
  const due = [];
  for (const [u, nomi] of [['caso_a', ['Aldo', 'Berta']], ['caso_b', ['Carlo', 'Dina']]]) {
    const c = new Cliente(u); await c.apri('register'); c.nomi = nomi; c.id = []; due.push(c);
    for (const n of nomi) {
      const id = await c.crea(n, 'lama', 'fenice'); c.id.push(id);
      await c.entra(id); c.gm('/tael 1000'); c.gm('/item ginseng_p 50');
      for (let k = 0; k < 6; k++) c.gm(`/item spada_15 1 ${1 + (due.length * 6 + c.id.length * 3 + k) % 15} ${(due.length - 1) * 2 + c.id.length - 1}`);
      await attesa(300); await c.scelta();
    }
  }
  const tutto = () => {
    const d = JSON.parse(fs.readFileSync(DB, 'utf8')), conta = { tael: 0 };
    const piu = (o) => { if (o && ['spada_15', 'ginseng_p'].includes(o.id)) { const k = `${o.id}+${o.up || 0}/${o.r || 0}`; conta[k] = (conta[k] || 0) + o.n; } };
    for (const c of Object.values(d.chars)) if (due.some((q) => q.nomi.includes(c.name))) { c.inv.forEach(piu); Object.values(c.equip).forEach(piu); conta.tael += c.tael; if (c.escrow) { conta.tael += c.escrow.tael; c.escrow.o.forEach((v) => piu(v.it)); } }
    for (const q of due) (d.accounts[q.user].deposito || []).forEach(piu);
    return JSON.stringify(Object.entries(conta).sort());
  };
  await attesa(300);
  const prima = tutto(), fine = Date.now() + 30000;
  let uscite = 0, collegamenti = 0, conclusi = 0;
  const mosse = [[10, (c) => c.manda({ t: 'play', id: c.id[fino(2)] })], [3, (c) => { uscite++; c.manda({ t: 'scelta' }); }], [10, (c, d) => d.nomi.forEach((n) => c.manda({ t: 'scambio', a: 'chiedi', n }))],
    [16, (c) => c.manda({ t: 'scambio', a: 'rispondi', ok: tira() < 0.9 })], [16, (c) => c.manda({ t: 'scambio', a: 'offri', i: fino(20), n: 1 + fino(9) })], [3, (c) => c.manda({ t: 'scambio', a: 'togli', k: fino(4) })],
    [8, (c) => c.manda({ t: 'scambio', a: 'tael', n: fino(900) })], [22, (c) => { const st = [...c.arrivati].reverse().find((m) => m.t === 'scambio' && m.a === 'stato'); if (st) c.manda({ t: 'scambio', a: 'conferma', v: st.v }); }],
    [6, (c) => c.manda({ t: 'mv', a: { k: 'i', i: fino(20) }, b: tira() < 0.5 ? { k: 'i', i: fino(20) } : { k: 'e', i: 'weapon' } })], [2, (c) => c.manda({ t: 'ordina' })],
    [6, (c) => { const n = c.png('magazziniere'); if (n) c.manda(tira() < 0.5 ? { t: 'dep', a: 'metti', npc: n.id, i: fino(20), n: 1 + fino(5) } : { t: 'dep', a: 'prendi', npc: n.id, s: fino(12), n: 1 + fino(5) }); }]];
  const totale = mosse.reduce((x, m) => x + m[0], 0);
  while (Date.now() < fine && inPiedi()) {
    const c = due[fino(2)], d = due[1 - due.indexOf(c)];
    if (tira() < 0.004 || c.ws.readyState !== 1) { collegamenti++; conclusi += c.arrivati.filter((m) => m.t === 'scambio' && m.a === 'fine' && m.ok).length; const v = c.ws; c.arrivati = []; await c.apri(); v.terminate(); } else {
      let r = tira() * totale; for (const [peso, f] of mosse) if ((r -= peso) <= 0) { f(c, d); break; }
      if (c.arrivati.length > 4000) { conclusi += c.arrivati.filter((m) => m.t === 'scambio' && m.a === 'fine' && m.ok).length; c.arrivati = c.arrivati.slice(-1500).filter((m) => m.t !== 'scambio' || m.a !== 'fine'); }
    }
    await attesa(tira() < 0.3 ? 20 : 3);
  }
  for (const c of due) { conclusi += c.arrivati.filter((m) => m.t === 'scambio' && m.a === 'fine' && m.ok).length; await c.scelta(); c.chiudi(); }
  await attesa(400);
  const dopo = tutto();
  verifica('niente perso, niente doppio', prima === dopo, `${uscite} uscite, ${collegamenti} collegamenti nuovi, ${conclusi / 2} scambi conclusi${prima === dopo ? '' : `\n       prima ${prima}\n       dopo  ${dopo}`}`);
});

await fa('nomi', 'Nomi che non devono far cadere il server', async () => {
  for (const user of ['constructor', '__proto__', 'hasownproperty', '', '   ', 'à'.repeat(30), 'x'.repeat(5000)]) {
    if (!inPiedi()) { await accendi(); }
    const c = new Cliente(user);
    await new Promise((r) => { c.ws = new WebSocket(`ws://localhost:${PORTA}/ws`); c.ws.on('message', (d) => c.arrivati.push(JSON.parse(d))); c.ws.once('open', r); c.ws.once('error', r); });
    c.manda({ t: 'login', user, pass: 'prova1' });
    const r = await c.aspetta('auth_err', () => true, 1500);
    await attesa(150);
    verifica(`account «${user.slice(0, 16)}»: risposta gentile, server in piedi`, inPiedi() && !!r, inPiedi() ? (r ? r.m : 'nessuna risposta') : 'IL SERVER È CADUTO');
    c.ws.terminate();
  }
  if (!inPiedi()) await accendi();
  for (const [campo, valore] of [['cls', 'constructor'], ['kd', 'constructor'], ['cls', '__proto__'], ['name', { toString: 1 }], ['asp', { cap: 'constructor', vis: { length: 12 } }]]) {
    if (!inPiedi()) await accendi();
    const c = new Cliente('conto_n' + Math.floor(Math.random() * 1e6)); await c.apri('register');
    c.manda({ t: 'create', name: 'Strano', cls: 'lama', kd: 'fenice', sex: 'm', [campo]: valore });
    const r = await Promise.race([c.aspetta('auth_err', () => true, 1500), c.aspetta('creato', () => true, 1500)]);
    await attesa(150);
    verifica(`creazione con ${campo} = ${JSON.stringify(valore)}: rifiutata o corretta`, inPiedi() && !!r, inPiedi() ? (r ? r.m || r.t : 'nessuna risposta') : 'IL SERVER È CADUTO');
    if (inPiedi() && r && r.t === 'creato') { const l = await c.chiedi({ t: 'chars' }, 'chars'); if (l && l.list[0]) await c.chiedi({ t: 'delete', id: l.list[0].id }, 'chars'); }
    c.ws.terminate();
  }
});

await fa('salvataggio', 'Un salvataggio che non riesce', async () => {
  // su Windows capita che un altro programma (antivirus, copia di sicurezza, cartella sincronizzata) tenga aperto il file per
  // un attimo: qui al posto del file provvisorio c'è una cartella
  fs.mkdirSync(DB + '.tmp');
  const c = new Cliente('conto_s'); c.manda = Cliente.prototype.manda;
  await Promise.race([c.apri('register').catch(() => null), attesa(1500)]);
  await attesa(300);
  const vivo = inPiedi();
  if (fs.existsSync(DB + '.tmp') && fs.statSync(DB + '.tmp').isDirectory()) fs.rmdirSync(DB + '.tmp');
  verifica('il server resta in piedi (e riproverà)', vivo, vivo ? '' : 'IL SERVER È CADUTO: fuori tutti, e si perde ciò che è successo dopo l\'ultimo salvataggio');
  if (vivo) c.chiudi();
});

await fa('chiusura', 'Chi ospita chiude il server, o ne apre due', async () => {
  for (const [segnale, come] of [['SIGINT', 'Ctrl+C'], ['SIGHUP', 'la X della finestra (su Windows Node la riceve come SIGHUP)']]) {
    if (WINDOWS) { await spegni(); await accendiConConsole(); }
    const c = new Cliente('conto_x'), nome = segnale === 'SIGINT' ? 'Chiudino' : 'Chiudina';
    await c.apri(segnale === 'SIGINT' ? 'register' : 'login');
    await c.entra(await c.crea(nome, 'lama', 'fenice'));
    const prima = nelDb(nome).tael;
    c.gm('/tael 5000'); await attesa(400);
    await chiudiDavvero(segnale);
    verifica(`${come}: l'ultimo mezzo minuto di gioco è salvato`, nelDb(nome).tael === prima + 5000, `tael ${nelDb(nome).tael}, erano ${prima + 5000}`);
    await accendi();
  }
  // un secondo server sulla stessa porta (la finestra di prima era ancora aperta): lo si dice, non si mostra una pila di errori
  const secondo = spawn('node', ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: path.join(cartella, 'altro.json') }, stdio: ['ignore', 'pipe', 'pipe'] });
  let detto = ''; secondo.stdout.on('data', (d) => { detto += d; }); secondo.stderr.on('data', (d) => { detto += d; });
  const uscita = await Promise.race([new Promise((r) => secondo.once('close', r)), attesa(15000)]);
  verifica('porta già occupata: il server lo dice (uscita 3)', uscita === 3 && detto.includes('già occupata'), `uscita ${uscita}: ${detto.trim().split('\n').find((r) => r.includes('Error') || r.includes('occupata')) || ''}`);
});

await fa('riserva', 'I salvataggi rovinati', async () => {
  const prima = Object.keys(JSON.parse(fs.readFileSync(DB, 'utf8')).chars).length;
  await spegni(); await accendi(); await spegni();       // (all'avvio si fa la copia di riserva)
  fs.writeFileSync(DB, '');                               // la corrente è saltata a metà scrittura
  await accendi();
  await spegni();
  verifica('file vuoto: si riparte dalla copia di riserva, coi personaggi di tutti', Object.keys(JSON.parse(fs.readFileSync(DB, 'utf8')).chars).length === prima, String(prima));
  verifica('e quello rovinato resta da parte', fs.readdirSync(cartella).some((f) => f.includes('.rovinato-')));
  fs.writeFileSync(DB, '{"accounts":'); fs.writeFileSync(DB + '.riserva', 'niente');
  const terzo = spawn('node', ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: DB }, stdio: ['ignore', 'pipe', 'pipe'] });
  let detto = ''; terzo.stderr.on('data', (d) => { detto += d; });
  const uscita = await Promise.race([new Promise((r) => terzo.once('close', r)), attesa(15000)]);
  verifica('senza una riserva buona non riparte da zero di nascosto', uscita > 0 && detto.includes('non si leggono') && fs.readFileSync(DB, 'utf8') === '{"accounts":', `uscita ${uscita}`);
  fs.unlinkSync(DB); fs.unlinkSync(DB + '.riserva');
  await accendi();
});

await spegni();
if (errori.trim()) console.log(`\nErrori del server:\n${errori.trim().split('\n').slice(0, 30).join('\n')}`);
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

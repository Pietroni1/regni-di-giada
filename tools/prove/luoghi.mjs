// Prova dei luoghi con qualcosa da fare (shared/luoghi.js, server/luoghi.js): riposo ai fuochi e rinascita al fuoco,
// offerta all'altare del Santuario, rito dei tre bracieri nel Tempio.
// Avvia da sé un server con un database temporaneo e l'orologio accelerato (le attese del rito durano minuti).
// Uso: node tools/prove/luoghi.mjs [porta]   (predefinita 3983)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '3983', 10);
const VELOCITA = 6;
const require = createRequire(path.join(RADICE, 'package.json'));
const WebSocket = require('ws');
const { DB } = await import(pathToFileURL(path.join(RADICE, 'server/db.js')).href);
const { newCharacter } = await import(pathToFileURL(path.join(RADICE, 'server/world.js')).href);
const { BUFFS, MOBS, NPC_ROLES, RIPOSO } = await import(pathToFileURL(path.join(RADICE, 'shared/data.js')).href);
const W = await import(pathToFileURL(path.join(RADICE, 'shared/world.js')).href);

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));
const sec = (s) => attesa(s * 1000 / VELOCITA);          // secondi dell'orologio del server

// ------------------------------------------------------------------ senza server
console.log('Dati');
const L = Object.fromEntries(W.LUOGHI.map((l) => [l.id, l]));
const nuovi = ['tempio', 'santuario', 'bivacco', 'fuoco_riva', 'fuoco_pietre'];
verifica('i cinque luoghi nuovi ci sono', nuovi.every((id) => L[id]));
verifica('ogni punto ha un ruolo conosciuto', W.LUOGHI.every((l) => (l.punti || []).every((q) => NPC_ROLES[q.ruolo])));
verifica('il custode del rito esiste ed è un\'élite', !!MOBS[L.tempio.rito.mostro] && MOBS[L.tempio.rito.mostro].hp >= 1000);
verifica('gli effetti dei luoghi esistono', !!BUFFS[RIPOSO.buff] && !!BUFFS[L.santuario.offerta.buff] && BUFFS[RIPOSO.buff].luogo);
const urti = W.buildColliders();
const libero = (x, z) => { const [nx, nz] = W.resolveCollisions(x, z, 0.5, urti); return Math.hypot(nx - x, nz - z) < 0.01; };
for (const id of nuovi) {
  const l = L[id], y = l.piano.y;
  const c = W.luogoMondo(l, 0, l.piano.r0 - 1);
  verifica(`${id}: il terreno è spianato`, Math.abs(W.heightAt(l.x, l.z) - y) < 0.05 && Math.abs(W.heightAt(c.x, c.z) - y) < 0.4, `${W.heightAt(l.x, l.z).toFixed(2)} / ${y}`);
  // si arriva a ogni punto: a due metri, da almeno un lato, non c'è un ostacolo
  const ok = (l.punti || []).every((q) => [[0, 2.1], [2.1, 0], [-2.1, 0], [0, -2.1]].some(([dx, dz]) => { const p = W.luogoMondo(l, q.x + dx, q.z + dz); return libero(p.x, p.z); }));
  verifica(`${id}: i punti si raggiungono`, ok);
  verifica(`${id}: zona col suo nome`, W.zoneAt(l.x, l.z).name === l.nome);
}
// il viale del tempio e la scala del santuario sono liberi da ostacoli
for (const [id, z0, z1] of [['tempio', 40, 12], ['santuario', 40, 2]]) {
  let ok = true;
  for (let z = z0; z >= z1; z -= 0.5) { const p = W.luogoMondo(L[id], 0, z); if (!libero(p.x, p.z)) ok = false; }
  verifica(`${id}: la via d'accesso è libera`, ok);
}
const dati = path.join(RADICE, 'godot/dati/gioco.json');
if (fs.existsSync(dati)) {
  const g = JSON.parse(fs.readFileSync(dati, 'utf8'));
  verifica('gioco.json porta i luoghi nuovi (npm run godot:dati)', nuovi.every((id) => g.LUOGHI.some((l) => l.id === id)) && !!g.RIPOSO && !!g.BUFFS.ben_riposato);
}

// ------------------------------------------------------------------ con il server
const FILE = path.join(os.tmpdir(), `regni-prova-luoghi-${PORTA}.json`);
function database() {
  for (const f of [FILE, FILE + '.riserva']) fs.rmSync(f, { force: true });
  const db = new DB(FILE);
  db.createAccount('admin', 'prova');
  db.createAccount('ospite', 'prova');
  db.createChar('admin', newCharacter('Custode', 'lama', 'fenice', 'm'));
  db.createChar('ospite', newCharacter('Viandante', 'negromante', 'tigre', 'f'));
  db.save();
}
async function avvia() {
  const srv = spawn(process.execPath, ['--import', './tools/sim/orologio.mjs', path.join(RADICE, 'server/index.js')], {
    cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: FILE, SIM_VELOCITA: String(VELOCITA), GM_ACCOUNTS: 'admin,ospite' }, stdio: ['ignore', 'pipe', 'pipe'],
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
  constructor(user) { this.user = user; this.log = []; this.attese = []; this.ents = new Map(); this.me = {}; this.pos = { x: 0, z: 0 }; }
  async entra() {
    this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`);
    await new Promise((ok) => this.ws.on('open', ok));
    this.ws.on('message', (raw) => this.ricevi(JSON.parse(raw)));
    this.manda({ t: 'login', user: this.user, pass: 'prova' });
    const ch = await this.aspetta((m) => m.t === 'chars');
    this.manda({ t: 'play', id: ch.list[0].id });
    const e = await this.aspetta((m) => m.t === 'enter');
    this.id = e.id ?? (e.me && e.me.id);
    await attesa(300);
  }
  ricevi(m) {
    this.log.push(m);
    if (m.t === 'v') {
      for (const i of m.a || []) this.ents.set(i.id, i);
      for (const u of m.u || []) { const e = this.ents.get(u[0]); if (e) { e.x = u[1]; e.z = u[2]; e.hp = u[4]; } }
      for (const id of m.r || []) this.ents.delete(id);
    }
    if (m.t === 'me') Object.assign(this.me, m);
    if (m.t === 'r') Object.assign(this.me, m);
    if (m.t === 'pos') this.pos = { x: m.x, z: m.z };
    if (m.t === 'dead') this.morte = m;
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
  async cmd(c, ms = 300) {
    const da = this.log.length;
    this.manda({ t: 'chat', m: c });
    await attesa(ms);
    return this.testi(da);
  }
  testi(da) { return this.log.slice(da).filter((m) => ['sys', 'notice', 'err', 'dialog'].includes(m.t)).map((m) => m.m).join(' | '); }
  // tocca un'entità (come parlare con un PNG) e restituisce i testi arrivati
  async tocca(id, ms = 300) {
    const da = this.log.length;
    this.manda({ t: 'npc', id });
    await attesa(ms);
    for (let i = 0; i < 16 && !this.testi(da); i++) await attesa(75);          // a macchina carica la risposta può tardare
    return this.testi(da);
  }
  cerca(f) { return [...this.ents.values()].filter(f); }
  ha(buff) { return (this.me.buffs || []).some((b) => b.b === buff); }
  esci() { try { this.ws.close(); } catch {} }
}

let srv = null;
try {
  database();
  srv = await avvia();
  const gm = new Bot('admin'), osp = new Bot('ospite');
  await gm.entra();
  await osp.entra();
  await gm.cmd('/level 30');
  await osp.cmd('/level 30');
  await gm.cmd('/invisibile');           // i mostri non devono disturbare le misure (né abbattere chi ha poca vita)
  await osp.cmd('/invisibile');

  // ---------------------------------------------------------------- fuochi
  console.log('\nFuochi: riposo e rinascita');
  await gm.cmd('/tp bivacco', 600);
  const falo = gm.cerca((e) => e.k === 'n' && e.role === 'falo')[0];
  verifica('al bivacco c\'è il falò, acceso', !!falo && falo.st === 1, falo ? falo.n : 'niente');
  verifica('ci sono la vivandiera e il veterano', gm.cerca((e) => e.k === 'n' && e.role === 'erbe').length === 1 && gm.cerca((e) => e.k === 'n' && e.role === 'veterano').length === 1);
  const vet = gm.cerca((e) => e.role === 'veterano')[0];
  await gm.cmd(`/tp ${falo.x + 2} ${falo.z + 2}`, 500);
  const d1 = gm.log.length;
  gm.manda({ t: 'npc', id: vet.id });
  await attesa(300);
  const dlg = gm.log.slice(d1).find((m) => m.t === 'dialog');
  verifica('il veterano parla', !!dlg && dlg.m.length > 20, dlg ? dlg.n : 'niente');
  await gm.cmd('/vita 30');
  await sec(1.5);
  const vita0 = gm.me.hp;
  await sec(RIPOSO.dopoS + 3);
  verifica('accanto al fuoco la vita torna in fretta', gm.me.hp > vita0 + gm.me.mhp * 0.25, `${vita0} → ${gm.me.hp} di ${gm.me.mhp}`);
  verifica('dopo qualche secondo si è «Ben riposati»', gm.ha(RIPOSO.buff));
  let r = await gm.tocca(falo.id);
  verifica('parlando col fuoco lo si sceglie per rinascere', /rinascere qui/.test(r), r);
  r = await gm.tocca(falo.id);
  verifica('la seconda volta lo dice soltanto', /già il tuo fuoco/.test(r), r);
  // lontano dal fuoco niente riposo
  await osp.cmd('/tp bivacco', 500);
  await osp.cmd(`/tp ${falo.x + 30} ${falo.z}`, 500);
  await osp.cmd('/vita 30');
  await sec(1.5);
  const v1 = osp.me.hp;
  await sec(4);
  verifica('lontano dal fuoco si recupera piano e non ci si riposa', osp.me.hp < v1 + osp.me.mhp * 0.2 && !osp.ha(RIPOSO.buff), `${v1} → ${osp.me.hp}`);
  // morte: si perde il favore, si può rinascere al fuoco
  await gm.cmd('/tp 60 150', 500);
  { const cade = gm.aspetta((m) => m.t === 'dead'); await gm.cmd('/vita 0', 100); await cade; }
  verifica('chi cade nel mondo aperto può rinascere al suo fuoco', !!gm.morte && gm.morte.falo === falo.n, gm.morte ? String(gm.morte.falo) : 'niente');
  await sec(4);
  gm.manda({ t: 'respawn', mode: 'falo' });
  await attesa(500);
  verifica('si rinasce accanto al fuoco, con la vita piena', Math.hypot(gm.pos.x - falo.x, gm.pos.z - falo.z) < 4 && gm.me.hp === gm.me.mhp, `${gm.pos.x},${gm.pos.z}`);
  verifica('cadendo si perde «Ben riposato»', !gm.ha(RIPOSO.buff));
  osp.morte = null;
  { const cade = osp.aspetta((m) => m.t === 'dead'); await osp.cmd('/vita 0', 100); await cade; }
  verifica('chi non ha scelto un fuoco non ha la scelta', !!osp.morte && !osp.morte.falo);
  await sec(4);
  osp.manda({ t: 'respawn', mode: 'falo' });
  await attesa(400);
  const sp = W.KINGDOMS.tigre.village;
  verifica('e chiedendola rinasce al villaggio', Math.hypot(osp.pos.x - sp.x, osp.pos.z - sp.z) < 40, `${osp.pos.x},${osp.pos.z}`);

  // ---------------------------------------------------------------- santuario
  console.log('\nSantuario: l\'offerta');
  await gm.cmd('/tp santuario', 600);
  const altare = gm.cerca((e) => e.k === 'n' && e.role === 'altare')[0];
  verifica('al santuario c\'è l\'altare', !!altare);
  await gm.cmd(`/tp ${altare.x} ${altare.z + 2}`, 500);
  const costo = L.santuario.offerta.taelPerLivello * 30;
  r = await gm.tocca(altare.id);
  verifica('il primo tocco dice quanto costa', new RegExp(`${costo} tael`).test(r) && !gm.ha('favore_santuario'), r.slice(0, 80));
  verifica('il personaggio nuovo non ha abbastanza tael', gm.me.tael < costo, `tael ${gm.me.tael}`);
  r = await gm.tocca(altare.id);
  verifica('senza tael niente favore', /Servono/.test(r) && !gm.ha('favore_santuario'), r);
  await gm.cmd(`/tael ${costo}`);          // /tael aggiunge
  const prima = gm.me.tael;
  await gm.tocca(altare.id);
  r = await gm.tocca(altare.id, 500);
  verifica('il secondo tocco paga e dà il favore', gm.ha('favore_santuario') && gm.me.tael === prima - costo, `tael ${prima} → ${gm.me.tael}`);
  r = await gm.tocca(altare.id);
  verifica('col favore fresco l\'altare non chiede altro', /ancora fresco/.test(r) && gm.me.tael === prima - costo, r);
  // rientro: il favore resta
  gm.esci();
  await attesa(600);
  const gm2 = new Bot('admin');
  await gm2.entra();
  verifica('uscendo e rientrando il favore c\'è ancora', gm2.ha('favore_santuario'));

  // ---------------------------------------------------------------- tempio
  console.log('\nTempio: il rito dei tre bracieri');
  await gm2.cmd('/invisibile');          // è un personaggio rientrato: l'interruttore riparte da spento
  await gm2.cmd('/tp tempio', 700);
  let bracieri = gm2.cerca((e) => e.k === 'n' && e.role === 'braciere');
  verifica('nel tempio ci sono tre bracieri spenti', bracieri.length === 3 && bracieri.every((b) => b.st === 0));
  const spiriti = gm2.cerca((e) => e.k === 'm' && e.ty === 'spirito_lanterna');
  verifica('gli spiriti vegliano il viale', spiriti.length >= 3, String(spiriti.length));
  const stato = () => gm2.cerca((e) => e.k === 'n' && e.role === 'braciere').map((b) => b.st).sort().join('');
  await gm2.cmd(`/tp ${bracieri[0].x + 1.2} ${bracieri[0].z}`, 500);
  r = await gm2.tocca(bracieri[0].id, 400);
  verifica('il primo braciere si accende', stato() === '001' && /1 di 3/.test(r), r);
  // lasciato solo, si spegne
  await sec(L.tempio.rito.accesoS + 4);
  verifica('lasciato solo si spegne', stato() === '000', stato());
  bracieri = gm2.cerca((e) => e.role === 'braciere');
  for (const b of bracieri) { await gm2.cmd(`/tp ${b.x + 1.2} ${b.z}`, 400); r = await gm2.tocca(b.id, 400); }
  const giurato = gm2.cerca((e) => e.k === 'm' && e.ty === L.tempio.rito.mostro)[0];
  verifica('accesi tutti e tre, il custode si desta', !!giurato && /si desta/.test(r), r);
  await gm2.cmd(`/tp ${bracieri[0].x + 1.2} ${bracieri[0].z}`, 400);
  r = await gm2.tocca(bracieri[0].id);
  verifica('a custode desto i bracieri non si toccano', /già desto/.test(r), r);
  const dr0 = gm2.cerca((e) => e.k === 'd').length;
  await gm2.cmd(`/tp ${giurato.x + 2} ${giurato.z}`, 400);
  await gm2.cmd('/uccidi', 800);
  verifica('abbattuto, i bracieri restano braci', stato() === '222', stato());
  verifica('e lascia un pezzo a chi l\'ha abbattuto', gm2.cerca((e) => e.k === 'd').length > dr0, `${dr0} → ${gm2.cerca((e) => e.k === 'd').length}`);
  bracieri = gm2.cerca((e) => e.role === 'braciere');
  await gm2.cmd(`/tp ${bracieri[0].x + 1.2} ${bracieri[0].z}`, 400);          // il custode si era mosso: da dove è caduto il braciere può essere lontano
  r = await gm2.tocca(bracieri[0].id);
  verifica('durante il riposo il rito non riparte', /Torna fra/.test(r), r);
  r = await gm2.cmd('/rito pronto');
  verifica('/rito pronto azzera l\'attesa', stato() === '000', r);
  // custode lasciato solo: torna alla pietra
  bracieri = gm2.cerca((e) => e.role === 'braciere');
  for (const b of bracieri) { await gm2.cmd(`/tp ${b.x + 1.2} ${b.z}`, 400); await gm2.tocca(b.id, 400); }
  verifica('il rito si può ripetere', gm2.cerca((e) => e.k === 'm' && e.ty === L.tempio.rito.mostro).length === 1);
  await gm2.cmd('/tp 0 -150', 500);
  await sec(L.tempio.rito.pazienzaS + 8);
  await gm2.cmd('/tp tempio', 800);
  verifica('lasciato solo, il custode torna alla pietra e i bracieri si spengono', gm2.cerca((e) => e.k === 'm' && e.ty === L.tempio.rito.mostro).length === 0 && stato() === '000', stato());
  gm2.esci(); osp.esci();
} catch (e) {
  fallite++;
  console.error('ERRORE', e);
} finally {
  if (srv) srv.kill();
  for (const f of [FILE, FILE + '.riserva']) fs.rmSync(f, { force: true });
}
console.log(`\n${fatte - fallite} di ${fatte} verifiche superate${fallite ? ` — ${fallite} FALLITE` : ''}.`);
process.exit(fallite ? 1 : 0);

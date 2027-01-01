// Prova delle famiglie nuove delle zone alte (Armi dei Caduti sull'Altopiano, Micelio nella Selva, Serpi delle Dune
// nella Distesa): dati, figure del client, nascita nel mondo, lanci, uccisione, trofei, incarichi.
// Avvia da sé un server con un database temporaneo.
// Uso: node tools/prove/famiglie.mjs [porta]   (predefinita 3982)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '3982', 10);
const require = createRequire(path.join(RADICE, 'package.json'));
const WebSocket = require('ws');
const { DB } = await import(pathToFileURL(path.join(RADICE, 'server/db.js')).href);
const { newCharacter, World } = await import(pathToFileURL(path.join(RADICE, 'server/world.js')).href);
const { MOBS, ITEMS } = await import(pathToFileURL(path.join(RADICE, 'shared/data.js')).href);
const { MAPPE } = await import(pathToFileURL(path.join(RADICE, 'shared/mappe.js')).href);
const { MISSIONI } = await import(pathToFileURL(path.join(RADICE, 'shared/missioni.js')).href);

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
// le ricette delle figure mosse da codice: le armi erranti in famiglie.gd, e ogni famiglia rifatta nel suo file
const gd = ['famiglie', 'serpi', 'funghi', 'lanterne', 'ombre'].map((f) => path.join(RADICE, `godot/script/${f}.gd`)).filter((f) => fs.existsSync(f)).map((f) => fs.readFileSync(f, 'utf8')).join('\n');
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
for (const f of [FILE, FILE + '.riserva']) fs.rmSync(f, { force: true });
{
  const w = new World(new DB(FILE + '.conta'), { rates: { exp: 1, drop: 1, tael: 1 }, pvp: false });
  const n = {};
  for (const e of w.ents.values()) if (e.kind === 'mob') n[e.type] = (n[e.type] || 0) + 1;
  verifica('nascono tutte', TUTTI.every((t) => n[t] > 0), TUTTI.map((t) => `${t} ${n[t] || 0}`).join(', '));
  verifica('i branchi di prima ci sono ancora', n.soldato_terracotta >= 50 && n.lanciere_bronzo >= 20 && n.lupo_canne >= 40 && n.sciacallo_dune >= 40);
  const armi = [...w.ents.values()].filter((e) => e.kind === 'mob' && FAMIGLIE.armi.tipi.includes(e.type));
  verifica("le Armi dei Caduti stanno sull'Altopiano", armi.every((e) => Math.hypot(e.x, e.z - 10) < 100), String(armi.length));
  // il Vegliardo delle Nevi (élite sulla neve attorno al Borgo dell'Aurora; figura: lo yeti importato)
  const { LUOGHI } = await import(pathToFileURL(path.join(RADICE, 'shared/luoghi.js')).href);
  const borgo = LUOGHI.find((l) => l.id === 'borgo');
  const vegliardi = [...w.ents.values()].filter((e) => e.kind === 'mob' && e.type === 'vegliardo_nevi');
  const v = MOBS.vegliardo_nevi;
  verifica('il Vegliardo delle Nevi è una élite con un lancio ad area', !!v && v.hp >= 1000 && v.cast && v.cast.raggio > 0 && !!ITEMS.vello_nevi);
  verifica('due Vegliardi sulla neve attorno al Borgo, fuori dalla sua quiete', vegliardi.length === 2
    && vegliardi.every((e) => { const d = Math.hypot(e.x - borgo.x, e.z - borgo.z); return d > borgo.quiete - 5 && d < borgo.neve.r1 + 8; }),   // i mostri si sparpagliano di qualche metro attorno al punto di nascita
    vegliardi.map((e) => `${e.x.toFixed(0)},${e.z.toFixed(0)}`).join(' '));
  verifica("c'è l'incarico dei Vegliardi", !!MISSIONI.g_nevi);
  // --- Vestigia del Trono Vuoto: la zona nuova (48-56), con la città che fa da ostacolo
  const { urtiMappe, urtiScheletro, urtiReliquie, urtiRadura, stradaMappa, occupatoMappa, mappaAt, piediPietra } = await import(pathToFileURL(path.join(RADICE, 'shared/mappe.js')).href);
  const W = await import(pathToFileURL(path.join(RADICE, 'shared/world.js')).href);
  const V = MAPPE.vestigia;
  const corte = ['segugio_cenere', 'servo_senza_nome', 'pellegrino_cenere', 'armigero_trono', 'sicario_velato', 'officiante_cieco', 'cavaliere_giuramento', 'guardiano_porte'];
  verifica('Vestigia: la mappa e i suoi otto mostri esistono, nei livelli della zona', !!V && corte.every((t) => MOBS[t] && MOBS[t].lvl >= V.liv[0] && MOBS[t].lvl <= V.liv[1]));
  verifica('Vestigia: due élite con lancio ad area, due tiratori con un lancio da interrompere',
    corte.filter((t) => MOBS[t].hp >= 1000).length === 2 && corte.filter((t) => MOBS[t].hp >= 1000 && MOBS[t].cast && MOBS[t].cast.raggio > 0).length === 2
    && corte.filter((t) => MOBS[t].ranged && MOBS[t].cast && !MOBS[t].cast.raggio).length === 2);
  verifica('Vestigia: bottino fatto di oggetti veri, col trofeo', corte.every((t) => MOBS[t].drops.every((d) => ITEMS[d[0]]) && MOBS[t].drops.some((d) => d[0] === 'polvere_trono')));
  const qui = [...w.ents.values()].filter((e) => e.kind === 'mob' && mappaAt(e.x, e.z) === 'vestigia');
  const perTipo = {};
  for (const e of qui) perTipo[e.type] = (perTipo[e.type] || 0) + 1;
  verifica('Vestigia: nascono tutti, obelischi compresi', corte.every((t) => perTipo[t] > 0) && perTipo.obelisco_cenere === 2 && perTipo.obelisco_trono === 1, JSON.stringify(perTipo));
  const urti = urtiMappe();
  const dove = (id) => urti.filter((u) => mappaAt(u.x, u.z) === id).length;
  const piedi = (id) => (MAPPE[id].pietre || []).reduce((n, p) => n + piediPietra(p).length, 0);
  const scolpiti = (id) => (MAPPE[id].scheletro ? urtiScheletro(MAPPE[id].scheletro, MAPPE[id].arrivo).length : 0) + (MAPPE[id].reliquie ? urtiReliquie(id, MAPPE[id].reliquie).length : 0) + (MAPPE[id].radura ? urtiRadura(MAPPE[id].radura).length : 0);
  const nelMondo = new Set(W.buildColliders().map((c) => `${c.x},${c.z}`));
  verifica('Vestigia: la città ha i suoi ostacoli e buildColliders li porta', dove('vestigia') > 50 && urti.every((u) => nelMondo.has(`${u.x},${u.z}`)), String(dove('vestigia')));
  // le rocce scolpite dentro le mappe (MAPPE[id].pietre): fermano chi cammina, e non stanno addosso a niente
  for (const id of ['selva', 'distesa', 'lago']) {
    const M = MAPPE[id];
    verifica(`${M.nome}: le rocce dentro la mappa sono ostacoli`, piedi(id) > 0 && dove(id) === piedi(id) + (M.urti || []).length + scolpiti(id), `${M.pietre.length} rocce, ${piedi(id)} piedi, ${scolpiti(id)} dell'arrivo e delle reliquie`);
    // l'arrivo scolpito: la strada passa fra le guance del Cantore, fra le costole, fra i loti. Chi ci cammina in mezzo non deve toccare niente
    const suoi = urti.filter((u) => mappaAt(u.x, u.z) === id);
    let stretto = 99;
    for (let lz = M.arrivo.z; lz < Math.min(M.arrivo.z + (M.dritto || 40), -6); lz += 0.5) {
      const lx = stradaMappa(M, lz);
      for (const u of suoi) {
        const dx = lx - (u.x - M.cx), dz = lz - (u.z - M.cz), c = Math.cos(u.rot || 0), n = Math.sin(u.rot || 0);
        stretto = Math.min(stretto, u.t === 'circle' ? Math.hypot(dx, dz) - u.r : Math.hypot(Math.max(Math.abs(dx * c - dz * n) - u.hw, 0), Math.max(Math.abs(dx * n + dz * c) - u.hd, 0)));
      }
    }
    verifica(`${M.nome}: dall'arrivo si esce per la strada senza urtare niente`, stretto > 1.0, `${stretto.toFixed(1)} m nel punto più stretto`);
    const presi = [...w.ents.values()].filter((e) => e.kind === 'mob' && mappaAt(e.x, e.z) === id && !MOBS[e.type].stone && occupatoMappa(id, e.x - M.cx, e.z - M.cz, 0));
    verifica(`${M.nome}: nessun mostro nasce dentro una roccia`, presi.length === 0, presi.map((e) => e.type).join(','));
    const posti = [['arrivo', M.arrivo.x, M.arrivo.z], ['guida', M.guida.x, M.guida.z], ['centro', 0, 0], ...M.obelischi.map((o) => [o[0], o[1], o[2]])];
    const chiusi = posti.filter(([, x, z]) => (M.pietre || []).some((p) => piediPietra(p).some(([px, pz, r]) => Math.hypot(px - x, pz - z) < r + 2.5)));
    verifica(`${M.nome}: arrivo, guida, centro e obelischi sono liberi`, chiusi.length === 0, chiusi.map((q) => q[0]).join(','));
  }
  // la Radura delle Canne Cantanti: il posto della Madre. Suolo piano, niente branchi né piante dentro, e la strada ci passa in mezzo senza toccare niente
  const { BOSS_MONDO } = await import(pathToFileURL(path.join(RADICE, 'shared/altolivello.js')).href);
  const S = MAPPE.selva, R = S.radura, tana = BOSS_MONDO.madre_canne, qX = S.cx + R.x, qZ = S.cz + R.z;
  verifica('la Radura: la Madre si desta nel mezzo', tana.luogo === 'selva' && Math.hypot(tana.x - R.x, tana.z - R.z) < 1, `${tana.x}, ${tana.z}`);
  const quote = [0, 6, 12, 18].flatMap((r) => [0, 1, 2, 3, 4, 5, 6, 7].map((k) => W.heightAt(qX + Math.cos(k * 0.785) * r, qZ + Math.sin(k * 0.785) * r)));
  verifica('la Radura: il suolo è piano', Math.max(...quote) - Math.min(...quote) < 0.05, `${Math.min(...quote).toFixed(2)}–${Math.max(...quote).toFixed(2)}`);
  const inTana = [...w.ents.values()].filter((e) => e.kind === 'mob' && !MOBS[e.type].boss && Math.hypot(e.x - qX, e.z - qZ) < R.piano + 4);
  verifica('la Radura: nessun branco ci nasce dentro', inTana.length === 0, inTana.map((e) => e.type).join(','));
  const canne = urtiRadura(R);
  let largo = 99;
  for (let lz = R.z + R.porta[1] - 14; lz < R.z + R.piano + 8; lz += 0.5) for (const u of canne) {
    const dx = stradaMappa(S, lz) - u.x, dz = lz - u.z, c = Math.cos(u.rot || 0), n = Math.sin(u.rot || 0);
    largo = Math.min(largo, u.t === 'c' ? Math.hypot(dx, dz) - u.r : Math.hypot(Math.max(Math.abs(dx * c - dz * n) - u.hw, 0), Math.max(Math.abs(dx * n + dz * c) - u.hd, 0)));
  }
  verifica('la Radura: si entra dalla porta e si esce dall\'altra parte lungo la strada', largo > 1, `${largo.toFixed(1)} m nel punto più stretto`);
  const piante = JSON.parse(fs.readFileSync(path.join(RADICE, 'godot/dati/gioco.json'), 'utf8')).MAPPE?.selva?.vegetazione || {};
  const fitte = Object.entries(piante).filter(([, l]) => l.some((e) => Math.hypot(e[0] - qX, e[2] - qZ) < R.piano));
  verifica('la Radura: niente piante dentro', Object.keys(piante).length > 0 && fitte.length === 0, fitte.map((e) => e[0]).join(',') || `${Object.keys(piante).length} specie guardate`);
  const dentro = qui.filter((e) => MOBS[e.type].stone !== true && occupatoMappa('vestigia', e.x - V.cx, e.z - V.cz, 0));
  verifica('Vestigia: nessun mostro nasce dentro un muro', dentro.length === 0, dentro.map((e) => e.type).join(','));
  const liberi = [[V.arrivo.x, V.arrivo.z], [0, -60], [0, 20], ...V.obelischi.map((o) => [o[1], o[2]])];
  verifica('Vestigia: arrivo, via, terrazza e obelischi sono liberi', liberi.every(([x, z]) => !occupatoMappa('vestigia', x, z, 1)));
  const hT = W.heightAt(V.cx + V.citta.tempio.x, V.cz + V.citta.tempio.z);
  verifica('Vestigia: la terrazza del tempio è piana e rialzata', [[10, 0], [-20, 15], [0, -30], [25, 20]].every(([x, z]) => Math.abs(W.heightAt(V.cx + x, V.cz + V.citta.tempio.z + z) - hT) < 0.05)
    && hT > W.heightAt(V.cx, V.cz + V.citta.tempio.z - 70) + 3, hT.toFixed(1));
  verifica('Vestigia: zona del cielo con la pioggia di cenere, incarichi del giorno', !!(await import(pathToFileURL(path.join(RADICE, 'shared/cielo.js')).href)).CIELO.zone.vestigia.meteo.cenere
    && ['g_servi', 'g_corte'].every((id) => MISSIONI[id] && MISSIONI[id].ob.every((o) => (o.mob || []).every((t) => MOBS[t]) && (!o.item || ITEMS[o.item]))));
  const mgd = fs.readFileSync(path.join(RADICE, 'godot/script/mostri.gd'), 'utf8');
  // --- Lago del Cielo Capovolto (56-64): l'acqua bassa, gli spiazzi asciutti, i custodi
  const L = MAPPE.lago;
  const custodi = ['volpe_lumi', 'novizio_sommerso', 'guardia_portali', 'serpe_lago', 'campana_errante', 'sacerdote_loto', 'leone_giada', 'serpente_sacro'];
  verifica('Lago: la mappa e i suoi otto mostri esistono, nei livelli della zona', !!L && custodi.every((t) => MOBS[t] && MOBS[t].lvl >= L.liv[0] && MOBS[t].lvl <= L.liv[1]));
  verifica('Lago: due sole élite (le altre sotto i 1000 di vita), due che lanciano da lontano',
    custodi.filter((t) => MOBS[t].hp >= 1000).length === 2 && custodi.filter((t) => MOBS[t].hp >= 1000 && MOBS[t].cast && MOBS[t].cast.raggio > 0).length === 2
    && custodi.filter((t) => MOBS[t].ranged && MOBS[t].cast && !MOBS[t].cast.raggio).length === 2);
  verifica('Lago: bottino fatto di oggetti veri, col trofeo', custodi.every((t) => MOBS[t].drops.every((d) => ITEMS[d[0]]) && MOBS[t].drops.some((d) => d[0] === 'squama_specchio')));
  const nelLago = [...w.ents.values()].filter((e) => e.kind === 'mob' && mappaAt(e.x, e.z) === 'lago');
  const perTipoL = {};
  for (const e of nelLago) perTipoL[e.type] = (perTipoL[e.type] || 0) + 1;
  verifica('Lago: nascono tutti, obelischi compresi', custodi.every((t) => perTipoL[t] > 0) && perTipoL.obelisco_ninfee === 2 && perTipoL.obelisco_specchio === 1, JSON.stringify(perTipoL));
  const TL = L.terreno, hL = (x, z) => W.heightAt(L.cx + x, L.cz + z);
  let bagnati = 0, punti = 0, fondoMin = 99;
  for (let x = -150; x <= 150; x += 6) for (let z = -150; z <= 150; z += 6) {
    if (Math.hypot(x, z) > 150) continue;
    punti++;
    const h = hL(x, z);
    if (h < TL.acqua) { bagnati++; fondoMin = Math.min(fondoMin, h); }
  }
  verifica("Lago: più di metà è acqua bassa, e non si affonda mai oltre il ginocchio", bagnati / punti > 0.5 && TL.acqua - fondoMin < 0.5, `${Math.round(bagnati / punti * 100)}% acqua, fondo a -${(TL.acqua - fondoMin).toFixed(2)} m`);
  verifica('Lago: spiazzi e passerelle sono asciutti', TL.spiazzi.every(([x, z, , su]) => Math.abs(hL(x, z) - TL.acqua - su) < 0.05)
    && TL.passerelle.every(([x1, z1, x2, z2]) => [0.2, 0.5, 0.8].every((k) => hL(x1 + (x2 - x1) * k, z1 + (z2 - z1) * k) > TL.acqua + 0.05)));
  verifica("Lago: gli ostacoli dell'isola ci sono e nessuno nasce dentro", dove('lago') === L.urti.length + piedi('lago') + scolpiti('lago')
    && nelLago.every((e) => MOBS[e.type].stone || !occupatoMappa('lago', e.x - L.cx, e.z - L.cz, 0)));
  verifica('Lago: zona del cielo, incarichi del giorno, figure nel client', !!(await import(pathToFileURL(path.join(RADICE, 'shared/cielo.js')).href)).CIELO.zone.lago
    && ['g_custodi', 'g_squame'].every((id) => MISSIONI[id] && MISSIONI[id].ob.every((o) => (o.mob || []).every((t) => MOBS[t]) && (!o.item || ITEMS[o.item])))
    && custodi.every((t) => mgd.includes(`"${t}":`) || gd.includes(`"${t}":`)));
  verifica('Vestigia: il client ha una figura per ognuno', corte.every((t) => mgd.includes(`"${t}":`)), corte.filter((t) => !mgd.includes(`"${t}":`)).join(','));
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
    if (m.t === 'pos') { this.me.x = m.x; this.me.z = m.z; }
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
    // i trofei cadono (a sorte: si prova con venti creature del branco alla volta, al più quattro volte)
    const prima = [...gm.ents.values()].filter((e) => e.k === 'd' && e.it === f.trofeo).length;
    let dopo = prima;
    for (let giro = 0; giro < 4 && dopo <= prima; giro++) {
      await gm.cmd(`/spawn ${f.tipi[0]} 20 5`, 700);
      for (let i = 0; i < 20; i++) await gm.cmd('/uccidi', 120);
      await attesa(500);
      dopo = [...gm.ents.values()].filter((e) => e.k === 'd' && e.it === f.trofeo).length;
    }
    verifica(`${nome}: il trofeo cade (${ITEMS[f.trofeo].name})`, dopo > prima, `${prima} → ${dopo}`);
    await gm.cmd('/invisibile');                 // di nuovo visibile per il lancio della famiglia dopo
    await gm.cmd('/heal');
  }
  // il viaggio alle Vestigia: dal livello minimo, e ci si arriva nello spiazzo sicuro
  await gm.cmd('/level 40');
  await gm.cmd('/tp fenice', 600);
  const guida = [...gm.ents.values()].find((e) => e.k === 'n' && e.role === 'guida');
  if (guida) {
    await gm.cmd(`/tp ${guida.x.toFixed(1)} ${(guida.z + 1.5).toFixed(1)}`, 500);
    await gm.cmd('/tael 20000');
    gm.manda({ t: 'viaggio', npc: guida.id, a: 'vai', m: 'vestigia' });
    await attesa(700);
    verifica('Vestigia: al livello 40 la guida non ti ci porta', !(gm.me.x > 2000), `x ${gm.me.x}`);
    await gm.cmd('/level 50');
    gm.manda({ t: 'viaggio', npc: guida.id, a: 'vai', m: 'vestigia' });
    await attesa(900);
    verifica('Vestigia: al livello 50 si arriva allo spiazzo', Math.hypot(gm.me.x - 9000, gm.me.z + 146) < 8, `${gm.me.x},${gm.me.z}`);
  } else verifica('Vestigia: la guida del villaggio si trova', false);
  gm.esci();
} catch (e) {
  fallite++;
  console.error('ERRORE', e);
} finally {
  if (srv) srv.kill();
  for (const f of [FILE, FILE + '.riserva']) fs.rmSync(f, { force: true });
}
console.log(`\n${fatte - fallite} di ${fatte} verifiche superate${fallite ? ` — ${fallite} FALLITE` : ''}.`);
process.exit(fallite ? 1 : 0);

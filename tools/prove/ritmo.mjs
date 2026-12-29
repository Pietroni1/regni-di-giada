// Prova del ritmo dei colpi (shared/data.js: `ritmo`, WEAPON_TYPES, GCD_*; server/world.js: recalc, onAttack, gainSlancio,
// ritmoTecnica): pochi colpi e pesanti, con la stessa forza al secondo a qualunque Rapidità e destrezza.
//  · prima parte, il mondo nello stesso processo con un orologio finto. Attacchi normali: intervalli e minimi di ogni arma,
//    danno, risorsa e Slancio al secondo confrontati con il riferimento (un colpo «da 1» ogni `passo`). Tecniche: tempo
//    globale, lanci, e quel che rendono al secondo a ogni Rapidità (danno, Postura, cure, risorsa, Slancio, Suprema);
//  · seconda parte, un server vero con un database temporaneo: il primo colpo parte subito, chi manda attacchi troppo presto
//    non guadagna niente, chi rispetta i tempi non perde un colpo, il client riceve `aspd` e `gcd` giusti.
// Uso: node tools/prove/ritmo.mjs [porta]   (predefinita 3986)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '3986', 10);
const require = createRequire(path.join(RADICE, 'package.json'));
const WebSocket = require('ws');
const D = await import(pathToFileURL(path.join(RADICE, 'shared/data.js')).href);
const { DB } = await import(pathToFileURL(path.join(RADICE, 'server/db.js')).href);
const { World, newCharacter, makeEquip } = await import(pathToFileURL(path.join(RADICE, 'server/world.js')).href);
const { WEAPON_TYPES, MANI_NUDE, GCD_MS, GCD_MIN_MS, GCD_PIENO_MS, SKILLS, CLASSES, ITEMS, BONUS_RISORSA, SLANCIO, ritmo } = D;

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const attesa = (ms) => new Promise((r) => setTimeout(r, ms));
const vicino = (a, b, tol) => Math.abs(a / b - 1) <= tol;
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-ritmo-'));

// ------------------------------------------------------------------ la formula
console.log('La formula');
const ATTESI = { sword: [1900, 1400, 1100], daggers: [1350, 1000, 820], bow: [2000, 1500, 1250], scythe: [2050, 1500, 1200], staff: [2000, 1500, 1600] };
for (const [wt, [base, min, passo]] of Object.entries(ATTESI)) {
  const w = WEAPON_TYPES[wt];
  const giri = Array.from({ length: 41 }, (_, k) => 1 + k * 0.05).map((v) => ({ v, ...ritmo(w.aspd, w.min, w.passo, v) }));
  verifica(`${w.name}: un colpo ogni ${base} ms, mai sotto ${min}`, w.aspd === base && w.min === min && w.passo === passo && giri[0].ms === base && giri.every((g) => g.ms >= min) && giri[40].ms === min,
    `da ×${giri[0].peso.toFixed(2)} a ×${giri[40].peso.toFixed(2)}`);
  verifica(`${w.name}: la forza al secondo cresce come la velocità, anche oltre il minimo`, giri.every((g) => vicino(g.peso / g.ms, g.v / w.passo, 1e-9)));
}
verifica('tempo globale: 1 s, con la Rapidità mai sotto 0,9 s', GCD_MS === 1000 && GCD_MIN_MS === 900 && GCD_PIENO_MS < GCD_MIN_MS);
const dati = path.join(RADICE, 'godot/dati/gioco.json');
if (fs.existsSync(dati)) verifica('gioco.json porta gli stessi numeri (npm run godot:dati)', JSON.stringify(JSON.parse(fs.readFileSync(dati, 'utf8')).WEAPON_TYPES) === JSON.stringify(WEAPON_TYPES));

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now, veroCaso = Math.random;
let adesso = veraOra();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
// quel che succede in un colpo: danni (per tecnica), cure e risorsa resa
const conto = { danni: 0, colpi: 0, risorsa: 0, cure: 0 };
mondo.hit = function (src, tgt, base, opts) { const r = World.prototype.hit.call(this, src, tgt, base, opts); conto.danni += r.dmg || 0; conto.colpi++; return r; };
mondo.giveRes = function (p, n) { conto.risorsa += n || 0; return World.prototype.giveRes.call(this, p, n); };
mondo.heal = function (p, ...x) { const prima = p.hp, r = World.prototype.heal.call(this, p, ...x); conto.cure += p.hp - prima; return r; };
const azzera = () => Object.assign(conto, { danni: 0, colpi: 0, risorsa: 0, cure: 0 });

let quanti = 0;
function eroe(cls, arma, { liv = 40, via = null, dex, fretta = 0 } = {}) {
  const ch = newCharacter('Ritmo' + ++quanti, cls, 'fenice');
  Object.assign(ch, { id: 9000 + quanti, lvl: liv, via, x: -228, z: -228 });
  ch.equip.weapon = arma ? makeEquip(arma) : null;
  if (dex !== undefined) ch.stats.dex = dex;
  if (arma) ch.equip.weapon.b = [['haste', fretta]];
  return mondo.addPlayer({ send() {} }, ch);
}
const via = (p) => mondo.removePlayer(p);
const fantoccio = mondo.spawnMob('fantoccio', -228, -226.5, null, true);
const ARMI = { sword: ['lama', 'Lama'], daggers: ['ombra', 'Ombra'], bow: ['ombra', 'Ombra con l\'arco'], scythe: ['mietitore', 'Mietitore'], staff: ['negromante', 'Negromante'] };
const armaDi = (wt) => Object.entries(ITEMS).find(([, it]) => it.type === 'weapon' && it.wt === wt)[0];
const senzaTacche = (p) => { p.slancio = 0; mondo.recalc(p); };   // la Rapidità resta quella della prova

console.log('Attacchi normali: al secondo rendono come un colpo «da 1» ogni `passo`');
for (const [wt, [cls, nome]] of Object.entries(ARMI)) {
  const w = WEAPON_TYPES[wt], esiti = [];
  for (const fretta of [0, 8, 20, 35, 60, 120]) for (const dex of [5, 40, 90]) {
    const p = eroe(cls, armaDi(wt), { dex, fretta });
    const vel = 1 + fretta / 100 + dex * 0.004;
    let tempo = 0, tacche = 0, minimo = Infinity;
    const gira = (caso, n) => {
      Math.random = () => caso; azzera(); tempo = 0; tacche = -p.slancioResto;
      for (let i = 0; i < n; i++) {
        senzaTacche(p);
        const ms = p.aspd, prima = adesso;
        mondo.onAttack(p, fantoccio.id);
        tacche += p.slancio; tempo += ms; minimo = Math.min(minimo, ms);
        adesso = prima + ms;
      }
      tacche += p.slancioResto;
    };
    gira(0.999, 60);                                               // niente critici, danno sempre uguale
    const potenza = CLASSES[cls].autoMagic ? p.matk * 0.8 : p.atk, uno = potenza * (0.9 + 0.2 * 0.999) * 60 / (60 + fantoccio.def);
    const r = { fretta, dex, ms: p.aspd, minimo, colpi: conto.colpi, danno: conto.danni / tempo / (uno * vel / w.passo), tacche: tacche / tempo / (vel / w.passo), ira: conto.risorsa / tempo * 1000 };
    gira(0, 60);                                                   // tutti critici
    r.critici = (conto.risorsa - (CLASSES[cls].autoRes || 0) * tempo / 1000) / tempo / (BONUS_RISORSA.crit * vel / w.passo);
    esiti.push(r);
    via(p);
  }
  const peggio = (k) => esiti.reduce((a, r) => (Math.abs(r[k] - 1) > Math.abs(a - 1) ? r[k] : a), 1);
  verifica(`${nome}: ogni attacco è un colpo solo, mai sotto ${w.min} ms`, esiti.every((r) => r.colpi === 60 && r.minimo >= w.min) && esiti.some((r) => r.ms === w.min), `da ${Math.max(...esiti.map((r) => r.ms))} a ${Math.min(...esiti.map((r) => r.ms))} ms`);
  verifica(`${nome}: danno al secondo invariato in ${esiti.length} casi di Rapidità e destrezza`, esiti.every((r) => vicino(r.danno, 1, 0.012)), `scarto massimo ${((peggio('danno') - 1) * 100).toFixed(2)}%`);
  verifica(`${nome}: risorsa dai critici al secondo invariata`, esiti.every((r) => vicino(r.critici, 1, 0.005)), `scarto massimo ${((peggio('critici') - 1) * 100).toFixed(2)}%`);
  verifica(`${nome}: Slancio al secondo invariato`, esiti.every((r) => vicino(r.tacche, 1, 0.005)), `scarto massimo ${((peggio('tacche') - 1) * 100).toFixed(2)}%`);
  if (CLASSES[cls].autoRes) verifica(`${nome}: Ira dagli attacchi, ${CLASSES[cls].autoRes} al secondo a qualunque Rapidità`, esiti.every((r) => vicino(r.ira, CLASSES[cls].autoRes, 0.005)));
}
{
  const p = eroe('mietitore', null, { dex: 5 });
  verifica('a mani nude: gli intervalli delle armi da pugno, la forza di prima', p.aspd === Math.round(MANI_NUDE.aspd / 1.02) && vicino(p.pesoColpo / p.aspd, 1.02 / MANI_NUDE.passo, 1e-9), `${p.aspd} ms, ×${p.pesoColpo.toFixed(2)}`);
  via(p);
}
{
  // furto di vita: segue il danno
  const p = eroe('lama', armaDi('sword'), { dex: 5 });
  p.ch.equip.weapon.b = [['lifesteal', 5]]; Math.random = () => 0.999; mondo.recalc(p);
  let vita = 0; azzera();
  for (let i = 0; i < 20; i++) { p.hp = 1; mondo.onAttack(p, fantoccio.id); vita += p.hp - 1; adesso += p.aspd; }
  verifica('il furto di vita resta una parte del danno', vicino(vita / conto.danni, 0.05, 0.01), `${(vita / conto.danni * 100).toFixed(2)}%`);
  via(p);
}
{
  // le tacche: un attacco normale ne vale quante pesa, la parte che avanza va al colpo dopo e si perde quando lo Slancio cala
  const p = eroe('lama', armaDi('sword'), { dex: 0 });
  Math.random = () => 0.999;
  const tacche = [];
  for (let i = 0; i < 4; i++) { mondo.onAttack(p, fantoccio.id); tacche.push(p.slancio); adesso += p.aspd; }
  verifica('lo Slancio si riempie fino al massimo e non oltre', tacche[0] === 1 && tacche.at(-1) === SLANCIO.max && p.slancioResto === 0, tacche.join(' → '));
  p.slancioResto = 0.5; adesso = p.slancioUntil + 10;
  mondo.updatePlayer(p, adesso, false, 0.05);
  verifica('se smetti di colpire cala una tacca alla volta', p.slancio === SLANCIO.max - 1 && p.slancioResto === 0);
  via(p);
}

console.log('Tecniche: la Rapidità che non accorcia più il tempo globale diventa peso del colpo');
// quel che rende al secondo una tecnica ripetuta appena si può, con la Rapidità data. caso: che cosa «esce» a ogni tiro
// (0,999: niente critici né Occasioni; 0: sempre critico)
function ripeti(cls, wt, sid, fretta, viaPg, giri = 30, caso = 0.999) {
  const p = eroe(cls, armaDi(wt), { fretta, via: viaPg });
  Math.random = () => caso; azzera();
  let tempo = 0, lancio = 0, gcd = Infinity, postura = 0, suprema = 0, occasioni = 0, tacche = -p.slancioResto;
  for (let i = 0; i < giri; i++) {
    senzaTacche(p);
    const pronta = SKILLS[sid].sup ? 0 : adesso + 600000;          // la Suprema: ancora lontana, per vedere quanto si avvicina
    p.res = p.rmax; p.pts = SKILLS[sid].finale && viaPg ? 5 : 0; p.cds = {};          // (il finale di una Via va preparato: a vuoto rimbalza e tarda, note/mano.md)
    p.buffs = []; p.supAt = pronta; p.hp = 1;
    // il fantoccio torna ogni volta come nuovo: Marchi, veleni e soprattutto lo Squilibrio cambierebbero il danno
    Object.assign(fantoccio, { marchi: {}, dots: [], post: fantoccio.postMax, squil: false, squilUntil: 0 });
    const t0 = adesso;
    mondo.onSkill(p, sid, fantoccio.id);
    if (!SKILLS[sid].offgcd) gcd = Math.min(gcd, p.gcdUntil - t0);
    if (p.casting) { lancio = p.casting.until - t0; adesso = p.casting.until; mondo.updatePlayer(p, adesso, false, 0.05); }
    adesso = Math.max(adesso, p.gcdUntil, t0 + 1); p.waves = []; p.scie = [];
    postura += fantoccio.squilUntil ? fantoccio.postMax : fantoccio.postMax - fantoccio.post;
    suprema += pronta - p.supAt; tacche += p.slancio; if (p.buffs.some((b) => b.id === 'occasione')) occasioni++;
    tempo += adesso - t0;
  }
  tacche += p.slancioResto;
  via(p);
  return { dps: conto.danni / tempo, cure: conto.cure / tempo, colpo: conto.danni / giri, postura: postura / tempo, risorsa: conto.risorsa / tempo, tacche: tacche / tempo, suprema: suprema / tempo, occasioni, gcd, lancio };
}
const FRETTE = [0, 5, 11, 15, 25, 33, 60];
// una delle voci qui sopra, a tutte le Rapidità, resta quella che sarebbe se la Rapidità accorciasse ancora tempo globale e lancio?
const comePrima = (r, voce, sid) => r[0][voce] > 0 && r.every((x, i) => vicino(x[voce] / r[0][voce], Math.min(1 + FRETTE[i] / 100, Math.max(GCD_MS, (SKILLS[sid].cast || 0) * 1000) / GCD_PIENO_MS), 0.005));
for (const [cls, wt, sid] of [['lama', 'sword', 'squarcio'], ['ombra', 'daggers', 'colpo_rapido'], ['mietitore', 'scythe', 'falciata'], ['negromante', 'staff', 'dardo_osso'], ['negromante', 'staff', 'teschio_urlante'], ['negromante', 'staff', 'lancia_osso']]) {
  const base = Math.max(GCD_MS, (SKILLS[sid].cast || 0) * 1000), r = FRETTE.map((h) => ripeti(cls, wt, sid, h));
  // com'era: una ogni base / (1 + Rapidità), mai sotto GCD_PIENO_MS
  const scarti = r.map((x, i) => x.dps / r[0].dps / Math.min(1 + FRETTE[i] / 100, base / GCD_PIENO_MS) - 1);
  verifica(`${SKILLS[sid].name}: danno al secondo come se la Rapidità accorciasse ancora`, scarti.every((s) => Math.abs(s) < 0.012), `scarto massimo ${(Math.max(...scarti.map(Math.abs)) * 100).toFixed(2)}%`);
  if (SKILLS[sid].cost) verifica(`${SKILLS[sid].name}: lo stesso per la Postura tolta`, r[0].postura > 0 && r.every((x, i) => vicino(x.postura / r[0].postura, Math.min(1 + FRETTE[i] / 100, base / GCD_PIENO_MS), 0.005)));
  verifica(`${SKILLS[sid].name}: tempo globale mai sotto ${GCD_MIN_MS} ms`, r.every((x) => x.gcd >= GCD_MIN_MS) && r[0].gcd === GCD_MS && r.at(-1).gcd === GCD_MIN_MS, r.map((x) => x.gcd).join(' '));
  if (SKILLS[sid].cast) verifica(`${SKILLS[sid].name}: il lancio non finisce prima del tempo globale`, r.every((x) => x.lancio >= x.gcd) && r[0].lancio === SKILLS[sid].cast * 1000, r.map((x) => x.lancio).join(' '));
}
{
  const r = FRETTE.map((h) => ripeti('negromante', 'staff', 'trasfusione', h, 'trapasso').cure);
  const scarti = r.map((x, i) => x / r[0] / Math.min(1 + FRETTE[i] / 100, GCD_MS / GCD_PIENO_MS) - 1);
  verifica('Trasfusione: vita resa al secondo come se la Rapidità accorciasse ancora', r[0] > 0 && scarti.every((s) => Math.abs(s) < 0.012), `scarto massimo ${(Math.max(...scarti.map(Math.abs)) * 100).toFixed(2)}%`);
}
for (const [cls, wt, sid] of [['lama', 'sword', 'squarcio'], ['ombra', 'daggers', 'colpo_rapido'], ['mietitore', 'scythe', 'falciata'], ['negromante', 'staff', 'dardo_osso'], ['negromante', 'staff', 'teschio_urlante']]) {
  const [r, crit] = [0.999, 0].map((caso) => FRETTE.map((h) => ripeti(cls, wt, sid, h, null, 30, caso)));
  verifica(`${SKILLS[sid].name}: risorsa e Slancio al secondo come se la Rapidità accorciasse ancora, coi critici e senza`,
    (!SKILLS[sid].gen || comePrima(r, 'risorsa', sid)) && comePrima(crit, 'risorsa', sid) && comePrima(r, 'tacche', sid), `risorsa coi critici ${crit.map((x) => (x.risorsa * 1000).toFixed(1)).join(' ')} al secondo`);
}
{
  const r = FRETTE.map((h) => ripeti('mietitore', 'scythe', 'luna_sangue', h, 'salasso'));
  verifica('i finali avvicinano la Suprema (e curano il Salasso) allo stesso ritmo di prima', comePrima(r, 'suprema', 'luna_sangue') && comePrima(r, 'cure', 'luna_sangue'), `${r.map((x) => x.suprema.toFixed(2)).join(' ')} secondi al secondo`);
  // un'Occasione ogni tanto: la probabilità va a peso (Ombra: dal 10% al 12%)
  const [lento, svelto] = [0, 60].map((h) => ripeti('ombra', 'daggers', 'colpo_rapido', h, null, 5, 0.11).occasioni);
  verifica('le Occasioni restano altrettante: a colpi più radi, un po\' più probabili', lento === 0 && svelto === 5);
}
for (const [cls, wt, sid, viaPg] of [['lama', 'sword', 'carica', null], ['lama', 'sword', 'giudizio_tuoni', 'fulmine'], ['ombra', 'daggers', 'danza_lame', 'pugnali']]) {
  const [a, b] = [0, 60].map((h) => ripeti(cls, wt, sid, h, viaPg, 6).colpo);
  verifica(`${SKILLS[sid].name}: chi ha una ricarica sua colpisce uguale con qualunque Rapidità`, a > 0 && vicino(a, b, 0.005), `${a.toFixed(0)} e ${b.toFixed(0)}`);
}
{
  // più bersagli insieme rendono risorsa: anche quella va a peso (altri due fantocci accanto al primo)
  for (const dx of [-1.2, 1.2]) mondo.spawnMob('fantoccio', -228 + dx, -226.5, null, true);
  const solo = SKILLS.fendente.gen, r = FRETTE.map((h) => ripeti('lama', 'sword', 'fendente', h));
  verifica('Fendente su tre bersagli: risorsa al secondo come se la Rapidità accorciasse ancora', comePrima(r, 'risorsa', 'fendente') && vicino(r[0].risorsa * GCD_MS, solo + 2 * BONUS_RISORSA.multi, 0.005), `${(r[0].risorsa * GCD_MS).toFixed(1)} a colpo, ${solo} su un bersaglio solo`);
}
Date.now = veraOra; Math.random = veroCaso;

// ------------------------------------------------------------------ col server vero
console.log('Col server vero');
const DBF = path.join(cartella, 'db.json');
{
  const db = new DB(DBF);
  for (const [u, cls, wt] of [['ritmo1', 'lama', 'sword'], ['ritmo2', 'ombra', 'daggers'], ['ritmo3', 'negromante', 'staff']]) {
    db.createAccount(u, 'prova');
    const c = newCharacter(u, cls, 'fenice');
    c.lvl = 30; c.equip.weapon = makeEquip(armaDi(wt)); c.equip.weapon.b = [];
    db.createChar(u, c);
  }
  db.save();
}
const server = spawn('node', ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: DBF, GM_ACCOUNTS: 'ritmo1,ritmo2,ritmo3' }, stdio: ['ignore', 'pipe', 'pipe'] });
await new Promise((ok, no) => {
  let errori = '';
  server.stderr.on('data', (d) => { errori += d; });
  server.stdout.on('data', (d) => { if (String(d).includes('server avviato')) ok(); });
  server.on('exit', () => no(new Error('il server non parte ' + errori)));
}).catch((e) => { console.error(e.message); process.exit(1); });

class Cliente {
  constructor(user, dx) { this.user = user; this.dx = dx; this.log = []; this.mob = new Map(); }
  async entra() {
    this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`);
    this.ws.on('message', (d) => this.ricevi(JSON.parse(d)));
    await new Promise((r, n) => { this.ws.once('open', r); this.ws.once('error', n); });
    this.manda({ t: 'login', user: this.user, pass: 'prova' });
    const ch = await this.finche(() => this.personaggi);
    this.manda({ t: 'play', id: ch[0].id });
    await this.finche(() => this.id && this.me);
    this.chat(`/tp ${-228 + this.dx} -228`);
    await attesa(500);
    this.chat('/spawn fantoccio 1 0.05');
    this.bersaglio = await this.finche(() => [...this.mob.values()].find((e) => e.ty === 'fantoccio' && Math.hypot(e.x + 228 - this.dx, e.z + 228) < 3));
    await attesa(300);
  }
  ricevi(m) {
    m.q = performance.now();
    if (m.t === 'chars') this.personaggi = m.list;
    if (m.t === 'enter') this.id = m.id;
    if (m.t === 'me') { this.me = m; this.minAspd = Math.min(this.minAspd || Infinity, m.aspd); this.minGcd = Math.min(this.minGcd || Infinity, m.gcd); }
    if (m.t === 'v') { for (const e of m.a) this.mob.set(e.id, e); for (const id of m.r) this.mob.delete(id); }
    if (m.t === 'fx' || m.t === 'cd' || m.t === 'cast' || m.t === 'skfail') this.log.push(m);
  }
  manda(o) { this.ws.send(JSON.stringify(o)); }
  chat(m) { this.manda({ t: 'chat', m }); }
  async finche(f, ms = 8000) {
    const fine = performance.now() + ms;
    for (;;) { const v = f(); if (v) return v; if (performance.now() > fine) throw new Error(`${this.user}: attesa scaduta`); await attesa(10); }
  }
  attacca() { this.manda({ t: 'atk', id: this.bersaglio.id }); }
  colpi(da = 0) { return this.log.filter((m) => m.t === 'fx' && m.k === 'hit' && m.s === this.id && m.sk === 'auto' && m.q >= da); }
}

try {
  const [lama, ombra, negromante] = [new Cliente('ritmo1', -20), new Cliente('ritmo2', 0), new Cliente('ritmo3', 20)];
  for (const c of [lama, ombra, negromante]) await c.entra();
  verifica('il client riceve l\'intervallo della sua arma', lama.me.aspd > 1700 && lama.me.aspd <= 1900 && lama.me.gcd === GCD_MS, `spada ${lama.me.aspd} ms, pugnali ${ombra.me.aspd} ms, tempo globale ${lama.me.gcd} ms`);
  // il primo colpo parte subito
  let t0 = performance.now(); lama.attacca();
  await lama.finche(() => lama.colpi(t0).length);
  verifica('il primo colpo parte subito', lama.colpi(t0)[0].q - t0 < 150, `${(lama.colpi(t0)[0].q - t0).toFixed(0)} ms`);
  // chi manda attacchi in continuazione, e chi rispetta i tempi, insieme per 9 secondi
  await attesa(6500);
  t0 = performance.now(); lama.minAspd = ombra.minAspd = Infinity;
  let mandati = 0, prossimo = 0;
  while (performance.now() - t0 < 9000) {
    lama.attacca();
    if (performance.now() >= prossimo) { ombra.attacca(); mandati++; prossimo = performance.now() + ombra.me.aspd; }
    await attesa(45);
  }
  await attesa(200);
  const furbo = lama.colpi(t0), onesto = ombra.colpi(t0);
  const medio = (l) => (l.at(-1).q - l[0].q) / (l.length - 1);
  verifica('chi manda attacchi troppo presto non colpisce più spesso', furbo.length > 3 && medio(furbo) >= lama.minAspd - 320 / (furbo.length - 1) && furbo.length <= 2 + 9000 / WEAPON_TYPES.sword.min, `${furbo.length} colpi in 9 s, uno ogni ${medio(furbo).toFixed(0)} ms (intervallo ${lama.minAspd})`);
  verifica('chi rispetta i tempi non perde un colpo', onesto.length === mandati, `${onesto.length} su ${mandati}, uno ogni ${medio(onesto).toFixed(0)} ms (intervallo ${ombra.minAspd})`);
  verifica('nessuno scende sotto il minimo della sua arma', lama.minAspd >= WEAPON_TYPES.sword.min && ombra.minAspd >= WEAPON_TYPES.daggers.min);
  // il lancio del Negromante con lo Slancio pieno: lancio e tempo globale insieme, mai sotto il minimo
  t0 = performance.now();
  for (let i = 0; i < 9; i++) {
    negromante.chat('/risorsa');
    const da = performance.now();
    negromante.manda({ t: 'skill', s: 'dardo_osso', id: negromante.bersaglio.id });
    await negromante.finche(() => negromante.log.some((m) => m.t === 'cd' && m.s === 'dardo_osso' && m.q > da));
    await attesa(60);
  }
  const lanci = negromante.log.filter((m) => m.t === 'cast' && m.q >= t0);
  verifica('il lancio del Negromante dura almeno quanto il tempo globale', lanci.length === 9 && lanci.every((m) => m.ms >= m.gcd && m.ms >= GCD_MIN_MS) && lanci.at(-1).ms === GCD_MIN_MS, lanci.map((m) => m.ms).join(' '));
  verifica('con lo Slancio pieno il tempo globale si ferma al minimo', negromante.minGcd === GCD_MIN_MS, `${negromante.minGcd} ms`);
} catch (e) { verifica('la prova col server arriva in fondo', false, e.message); }

server.removeAllListeners('exit');
server.kill('SIGTERM');
await attesa(300);
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

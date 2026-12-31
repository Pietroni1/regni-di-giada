// Prova del gioco con una linea vera: un client finto che vede tutto con mezzo giro di ritardo, e a cui i comandi ci mettono un altro mezzo giro ad arrivare. Fa i conti come il client
// di Godot (rete.gd `in_tempo`, gioco.gd `_su_pos`, `_su_cd`, `usa_tecnica`) contro il server vero, con un orologio finto: nessuna porta, pochi secondi.
//   · dopo uno scatto nessuno strattone all'indietro   · chi esce da un avviso prima che si chiuda ai suoi occhi è salvo   · il ritmo delle tecniche non dipende dalla linea
// Uso: node tools/prove/linea.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { SKILLS, radiceDi } = await prendi('shared/data.js');
const costante = (f, nome) => +new RegExp(`const ${nome} := ([\\d.]+)`).exec(fs.readFileSync(path.join(RADICE, 'godot/script', f), 'utf8'))[1];
const MARGINE = costante('rete.gd', 'MARGINE'), ANTICIPO = costante('gioco.gd', 'ANTICIPO');          // quelli del client vero

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`);
}
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-linea-'));
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
const X = -228, Z = -228;
const ARMA = { lama: 'spada_gru', ombra: 'pugnali_eclissi', mietitore: 'falce_eclissi', negromante: 'bastone_nubi' };

// ---------------------------------------------------------------- chi gioca, lontano `giro` millesimi
let conta = 9900;
class Chi {
  // `vecchio`: come faceva prima (nessun numero sui passi, avvisi e tempi contati dall'arrivo dei messaggi)
  constructor(cls, via, giro, { vecchio = false } = {}) {
    Object.assign(this, { giro, vecchio, posta: [], fila: [], visti: [], strattoni: 0, arrivi: 0, vel: [0, 0], ultimo: 0, chiudono: [], gcd: 0, lancio: 0, chiesta: false, rifiuti: 0, partite: [] });
    const ch = newCharacter('Lin' + conta, cls, 'fenice');
    Object.assign(ch, { id: conta++, lvl: 48, via, x: X, z: Z });
    ch.equip.weapon = { ...ch.equip.weapon, id: ARMA[cls] };
    for (const s of Object.values(SKILLS)) if (s.cls === cls) ch.skills[radiceDi(s.id)] = 10;
    this.p = mondo.addPlayer({ send: (m) => this.posta.push([adesso + giro / 2, JSON.parse(JSON.stringify(m))]) }, ch);
    Object.assign(this.p, { riparoFino: 0, crit: 0, immortale: true });
    this.x = this.p.x; this.z = this.p.z;
  }
  manda(m) { this.fila.push([adesso + this.giro / 2, m]); }
  in_tempo(ms) { return this.vecchio || !this.giro ? ms : Math.max(ms - this.giro - MARGINE, ms * 0.5); }
  legge(m) {
    if (m.t === 'enter') { this.arrivi = m.n || 0; this.x = m.x; this.z = m.z; }
    else if (m.t === 'pos') {
      const d = Math.hypot(m.x - this.x, m.z - this.z);
      if (m.r === undefined && d > 0.3) this.strattoni++;                       // (con `r` è l'arrivo di uno scatto)
      this.arrivi = m.n; this.x = m.x; this.z = m.z;
    } else if (m.t === 'cd') { if (m.gcd > 0) this.gcd = adesso - (this.vecchio ? 0 : this.giro) + m.gcd; this.chiesta = false; }
    else if (m.t === 'cast') { this.lancio = adesso + m.ms; this.gcd = adesso - (this.vecchio ? 0 : this.giro) + m.gcd; this.chiesta = false; }
    else if (m.t === 'castend') this.lancio = 0;
    else if (m.t === 'skfail') { this.rifiuti++; this.chiesta = false; }
    else if (m.t === 'fx' && m.k === 'warn') this.chiudono.push(adesso + this.in_tempo(m.ms));
    this.visti.push({ ...m, quando: adesso });
  }
  // un fotogramma, a sessanta al secondo
  passo(dt) {
    while (this.posta.length && this.posta[0][0] <= adesso) this.legge(this.posta.shift()[1]);
    this.x += this.vel[0] * dt / 1000; this.z += this.vel[1] * dt / 1000;
    const scade = !this.vecchio && this.chiudono.some((q) => q <= adesso);
    this.chiudono = this.chiudono.filter((q) => q > adesso);
    if (adesso - this.ultimo > 100 || scade) { this.manda({ t: 'move', x: this.x, z: this.z, r: 0, ...(this.vecchio ? {} : { n: this.arrivi }) }); this.ultimo = adesso; }
    while (this.fila.length && this.fila[0][0] <= adesso) mondo.handle(this.p, this.fila.shift()[1]);
  }
  // tiene premuto: la richiede appena il client la manderebbe
  premuta(sid, id) {
    const libera = Math.max(this.gcd, this.lancio ? this.lancio - (this.vecchio ? 0 : this.giro) : 0), prima = this.vecchio ? 30 : ANTICIPO;
    if (this.chiesta || adesso < libera - prima || (this.vecchio && this.lancio)) return;
    this.p.res = this.p.rmax; this.chiesta = true; this.manda({ t: 'skill', s: sid, id });
  }
  via() { mondo.removePlayer(this.p); }
}
let avanzo = 0;
function passa(chi, ms, ogni) {
  for (let t = 0; t < ms; t += 10) {
    adesso += 10; avanzo += 10;
    if (ogni && ogni() === false) return;
    chi.passo(10);
    if (avanzo >= 50) { avanzo -= 50; mondo.tick(0.05, adesso); }
  }
}
const pulisci = () => { mondo.pericoli = []; mondo.altoTimer = []; for (const e of [...mondo.ents.values()]) if (e.kind === 'mob' && Math.hypot(e.x - X, e.z - Z) < 90) mondo.remove(e); };
function mostro(tipo, dx, dz, altro = {}) { const m = mondo.spawnMob(tipo, X + dx, Z + dz, null, true); return Object.assign(m, { maxHp: 1e9, hp: 1e9, atk: 0, stunUntil: adesso + 1e9, nextAttack: adesso + 1e9, nextCast: adesso + 1e9, saltoAt: adesso + 1e9 }, altro); }

console.log('Gli scatti');
for (const [vecchio, nome] of [[true, 'com\'era: senza numero sui passi il server rivede chi è scattato dov\'era prima, e lo tira indietro'], [false, 'coi passi numerati nessuno strattone']]) {
  let quanti = 0;
  for (const giro of vecchio ? [150] : [0, 60, 150, 300]) {
    pulisci();
    const c = new Chi('lama', 'fulmine', giro, { vecchio });
    passa(c, 600); c.vel = [0, 6]; passa(c, 500);
    const m = mostro('soldato_terracotta', 0, 16); m.aggro.set(c.p.id, 1);
    c.p.res = c.p.rmax; c.manda({ t: 'skill', s: 'carica', id: m.id }); passa(c, giro + 60); c.vel = [6, 0]; passa(c, 900);
    const scattato = c.visti.some((q) => q.t === 'pos' && q.r !== undefined);
    if (!scattato) verifica(`lo scatto è partito (${giro} ms)`, false, JSON.stringify(c.visti.filter((q) => q.t === 'err' || q.t === 'skfail').slice(0, 3)));
    quanti += c.strattoni;
    const la = Math.hypot(c.p.x - c.x, c.p.z - c.z);
    if (!vecchio && la > 1.2 + giro * 0.006) verifica(`server e client sono d'accordo su dove si è (${giro} ms)`, false, la.toFixed(1) + ' m');
    c.via();
  }
  verifica(nome, vecchio ? quanti > 0 : quanti === 0, quanti);
}
{
  pulisci();
  const c = new Chi('lama', 'fulmine', 0); passa(c, 400);
  const n = c.p.arrivi || 0; mondo.eccoQui(c.p); const qui = { x: c.p.x, z: c.p.z };
  mondo.handle(c.p, { t: 'move', x: qui.x + 0.5, z: qui.z, r: 0, n });
  verifica('un passo partito prima di saperlo non conta', c.p.x === qui.x && c.p.arrivi === n + 1);
  mondo.handle(c.p, { t: 'move', x: qui.x + 0.5, z: qui.z, r: 0, n: n + 1 });
  verifica('… e quello dopo sì', Math.abs(c.p.x - qui.x - 0.5) < 0.01);
  mondo.handle(c.p, { t: 'move', x: qui.x + 1, z: qui.z, r: 0 });
  verifica('chi non manda il numero (i bot, un client di prima) si muove come sempre', Math.abs(c.p.x - qui.x - 1) < 0.01);
  adesso += 2500; const prima = c.p.arrivi; mondo.handle(c.p, { t: 'move', x: qui.x + 1.5, z: qui.z, r: 0, n: n - 5 });
  verifica('chi dopo due secondi è rimasto a un numero vecchio se lo sente ridire: nessuno resta inchiodato', c.p.arrivi === prima + 1);
  verifica('chi entra riceve il suo numero', c.visti.find((q) => q.t === 'enter').n === 0);
  c.via();
}

console.log('I passi');
{
  pulisci();
  // al largo, sul piano aperto: `quanti` passi al secondo, da `lunghi` metri (o quelli della sua velocità), avanti e indietro per mezzo minuto
  const corre = (quanti, lunghi = 0) => {
    const c = new Chi('lama', 'fulmine', 0); passa(c, 300); lunghi ||= c.p.speed / quanti;
    let fatta = 0, verso = 1, respinti = 0; const x0 = c.p.x;
    for (let i = 0; i < 30 * quanti; i++) {
      adesso += 1000 / quanti; if (Math.abs(c.p.x - x0) > 20) verso = -Math.sign(c.p.x - x0);
      const x = c.p.x, n = c.p.arrivi; mondo.handle(c.p, { t: 'move', x: x + verso * lunghi, z: c.p.z, r: 0, n });
      fatta += Math.abs(c.p.x - x); if (c.p.arrivi !== n) respinti++;
    }
    const v = c.p.speed; c.via();
    return [fatta / 30 / v, respinti];
  };
  const [giusto, no0] = corre(10), [furbo] = corre(50, 1.2);
  verifica('chi corre come si deve non viene mai fermato', no0 === 0 && giusto > 0.9, `${(giusto * 100).toFixed(0)}% della sua velocità, ${no0} fermate`);
  verifica('chi manda tanti passi piccoli non corre più degli altri', furbo < 1.4, `${furbo.toFixed(2)} volte (prima dodici)`);
  // la linea si pianta per tre secondi mentre si corre, poi consegna tutto in un colpo
  const c = new Chi('lama', 'fulmine', 0); passa(c, 5000);
  const v = c.p.speed, n = c.p.arrivi; adesso += 3000;
  for (let i = 1; i <= 30; i++) mondo.handle(c.p, { t: 'move', x: X + v * 0.1 * i, z: c.p.z, r: 0, n });
  verifica('tre secondi di linea piantata, e i passi arrivano tutti insieme: nessuno torna indietro', c.p.arrivi === n && Math.abs(c.p.x - X - v * 3) < 0.2, `${(c.p.x - X).toFixed(1)} m su ${(v * 3).toFixed(1)}`);
  c.via();
}

console.log('Gli avvisi a terra');
{
  // un segno di 4 m sotto i piedi; si corre fuori in modo da passare l'orlo `quanto` millesimi prima che l'avviso si chiuda ai propri occhi (meno di zero: dopo)
  const esce = (giro, quanto, vecchio = false) => {
    pulisci();
    const c = new Chi('lama', 'fulmine', giro, { vecchio }), m = mostro('colosso_ardente', 0, 14, { mc: { atkBase: 100 } }); m.aggro.set(c.p.id, 1);
    passa(c, 500); const x0 = c.x, z0 = c.z;
    mondo.zonaBoss(m, x0, z0, { raggio: 4, ms: 2000, mult: 1 }, adesso);
    c.visti.length = 0; let da = null;
    passa(c, 2800, () => {
      if (da === null && c.chiudono.length) da = c.chiudono[0] - quanto - 4 / 6 * 1000;             // a sei metri al secondo
      c.vel = da !== null && adesso >= da ? [6, 0] : [0, 0]; c.p.lastCombat = adesso;
    });
    const preso = c.visti.some((q) => q.t === 'fx' && q.k === 'hit' && q.d === c.p.id);
    c.via();
    return preso;
  };
  for (const giro of [40, 80, 120, 200, 300]) verifica(`a ${giro} ms chi ne esce appena prima che si chiuda è salvo`, !esce(giro, 30));
  verifica('… e chi ne esce dopo è preso', [40, 120, 200].every((giro) => esce(giro, -giro - 160)));
  verifica('com\'era: a 200 ms ci si vedeva fuori, e si era presi', esce(200, 60, true));
}

console.log('Il ritmo');
{
  const quante = (cls, via, sid, giro, vecchio = false) => {
    pulisci();
    const c = new Chi(cls, via, giro, { vecchio }), m = mostro('fantoccio', 0, 3); m.aggro.set(c.p.id, 1);
    passa(c, 600); c.visti.length = 0; c.rifiuti = 0;
    passa(c, 30000, () => { c.premuta(sid, m.id); });
    const n = c.visti.filter((q) => q.t === 'fx' && q.k === 'sk' && q.sk === sid).length, r = c.rifiuti;
    c.via();
    return [n, r];
  };
  for (const [cls, via, sid] of [['lama', 'fulmine', 'folgorata'], ['negromante', 'ossario', 'punta_osso']]) {
    const [n0, r0] = quante(cls, via, sid, 0), con = [60, 120, 200].map((g) => quante(cls, via, sid, g)), prima = quante(cls, via, sid, 200, true);
    verifica(`${SKILLS[sid].name}: in mezzo minuto se ne fanno quante a fianco del server`, con.every(([n]) => n >= n0 - 1 && n <= n0 + 1), `${n0} · a 60, 120 e 200 ms ${con.map(([n]) => n).join(', ')} · com'era a 200 ms ${prima[0]}`);
    verifica('… senza che il server ne rifiuti nessuna', r0 === 0 && con.every(([, r]) => r === 0), con.map(([, r]) => r).join(', '));
  }
  pulisci();
  const c = new Chi('lama', 'fulmine', 0), m = mostro('fantoccio', 0, 3); m.aggro.set(c.p.id, 1); passa(c, 400);
  const usa = (sid) => { c.p.res = c.p.rmax; mondo.handle(c.p, { t: 'skill', s: sid, id: m.id }); };
  usa('folgorata'); const fine = c.p.gcdUntil, g = mondo.gcdMs(c.p); adesso = fine - 120; usa('folgorata');
  verifica('chi arriva un decimo prima è servito, ma il ritmo non si accorcia', Math.abs(c.p.gcdUntil - fine - g) < 2, Math.round(c.p.gcdUntil - fine) + ' ms');
  c.posta.length = 0; adesso = c.p.gcdUntil - 320; usa('folgorata');
  verifica('troppo presto: il server dice di quanto', c.posta.some(([, q]) => q.t === 'skfail' && q.g === 320));
  c.via();
}
{
  pulisci();
  const c = new Chi('negromante', 'ossario', 0), m = mostro('fantoccio', 0, 6); m.aggro.set(c.p.id, 1); passa(c, 400);
  const usa = (sid) => { c.p.res = c.p.rmax; mondo.handle(c.p, { t: 'skill', s: sid, id: m.id }); };
  usa('punta_osso'); const fine = c.p.casting.until; adesso = fine - 250; c.posta.length = 0; usa('punta_osso');
  verifica('premuta mentre finisce il lancio: aspetta sul server, nessun rifiuto', c.p.casting.until === fine && !c.posta.some(([, q]) => q.t === 'skfail'));
  passa(c, 320);
  verifica('… e parte appena è finito', !!c.p.casting && c.p.casting.sid === 'punta_osso' && c.p.casting.until > fine);
  adesso = c.p.casting.until - 200; usa('punta_osso'); mondo.cancelCast(c.p); passa(c, 400);
  verifica('… ma se il lancio si interrompe se ne va con lui', !c.p.casting);
  c.via();
}

console.log(`\n${fatte - fallite}/${fatte}`);
fs.rmSync(cartella, { recursive: true, force: true });
process.exit(fallite ? 1 : 0);

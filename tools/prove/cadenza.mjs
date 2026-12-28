// Prova della Cadenza (shared/cadenza.js, server/cadenza.js; progetto: note/cadenza.md): la prossima tecnica si preme quando il colpo arriva.
//  · prima parte, le regole pure: le misure dei gesti sono quelle di godot/dati/gesti.json, e ogni tecnica ha una finestra che si può prendere;
//  · seconda parte, il mondo nello stesso processo con un orologio finto: a tempo, presto, tardi, quasi; Slancio, critici, chiusa, Occasioni;
//    lanci, ondate, sella; la rete lenta e chi bara; il colpo grosso che fa barcollare, il contrattempo; il bersaglio che cade mentre si aspetta;
//  · terza parte, un server vero: il passo fra due tecniche a tempo è quello promesso anche con la linea lenta, e chi pesta i tasti va più piano.
// Uso: node tools/prove/cadenza.mjs [porta]   (predefinita 3987)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const PORTA = parseInt(process.argv[2] || '3987', 10);
const require = createRequire(path.join(RADICE, 'package.json'));
const WebSocket = require('ws');
const { SKILLS, ITEMS, SLANCIO, BUFFS, GCD_MS, GCD_MIN_MS } = await import(path.join(RADICE, 'shared/data.js'));
const { CADENZA: C, VARCHI, TEMPI, TEMPI_ARCO, TEMPI_SCATTO, battuta, giudica, attesa, passoSvelto, lancioSvelto } = await import(path.join(RADICE, 'shared/cadenza.js'));
const { DB } = await import(path.join(RADICE, 'server/db.js'));
const { World, newCharacter, makeEquip } = await import(path.join(RADICE, 'server/world.js'));

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`);
}
const attesaMs = (ms) => new Promise((r) => setTimeout(r, ms));
const vicino = (a, b, tol) => Math.abs(a - b) <= tol;
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-cadenza-'));

// ------------------------------------------------------------------ le regole
console.log('Le regole');
{
  const gesti = JSON.parse(fs.readFileSync(path.join(RADICE, 'godot/dati/gesti.json'), 'utf8'));
  const diversi = [];
  const uguale = (id, nome, [segno, libero]) => { const g = gesti[nome]; if (!g || g.segni[0] !== segno || g.libero !== libero) diversi.push(`${id}: qui ${segno}/${libero}, là ${g ? g.segni[0] + '/' + g.libero : 'niente'}`); };
  for (const [id, t] of Object.entries(TEMPI)) uguale(id, id, t);
  for (const [id, t] of Object.entries(TEMPI_ARCO)) uguale(id + ' (arco)', id + '__arco', t);
  for (const [id, t] of Object.entries(TEMPI_SCATTO)) if (!gesti[id] || gesti[id].segni[0] !== t || !(SKILLS[id].scatto && SKILLS[id].dash)) diversi.push(id + ' (scatto)');
  verifica('le misure dei gesti sono quelle di gesti.json', !diversi.length, diversi.join(' · '));
  const aTempo = Object.values(SKILLS).filter((s) => !s.offgcd && !s.mount);
  verifica('ogni tecnica del tempo globale ha le sue misure', aTempo.every((s) => TEMPI[s.id]), aTempo.filter((s) => !TEMPI[s.id]).map((s) => s.id).join(', ') || `${aTempo.length} tecniche`);
  for (const a of ['spada', 'pugnali', 'arco', 'pugni', 'bastone']) if (!gesti['inciampo_' + a] || !gesti['barcolla_' + a]) diversi.push(a);
  verifica('ogni arma ha il gesto di chi inciampa e di chi barcolla', !diversi.length);
  const dati = path.join(RADICE, 'godot/dati/gioco.json');
  if (fs.existsSync(dati)) {
    const g = JSON.parse(fs.readFileSync(dati, 'utf8'));
    verifica('gioco.json porta gli stessi numeri (npm run godot:dati)', JSON.stringify(g.CADENZA) === JSON.stringify(C) && JSON.stringify(g.TEMPI) === JSON.stringify(TEMPI) && JSON.stringify(g.SLANCIO) === JSON.stringify(SLANCIO) && JSON.stringify(g.VARCHI) === JSON.stringify(VARCHI));
  }
  const guai = [];
  let stretto = Infinity, lungo = 0;
  for (const s of aTempo) for (const arma of ['sword', 'bow']) for (const slancio of [0, 5]) for (const legata of [false, true]) {
    const pieno = slancio ? GCD_MIN_MS : GCD_MS;
    const lancio = s.cast ? (legata ? lancioSvelto(s.cast * 1000, pieno, slancio) : s.cast * 1000) : 0;
    const b = battuta({ sk: s, arma, pieno, slancio, lancio, legata }), chi = `${s.id} ${arma} ${slancio} ${legata}`;
    stretto = Math.min(stretto, b.svelto); lungo = Math.max(lungo, b.svelto);
    if (giudica(b, b.segno) !== 'p' || giudica(b, b.segno + C.dopo) !== 't' || giudica(b, b.segno + C.dopo + 1) !== 'l') guai.push(chi + ' finestra');
    if (giudica(b, 0) === 'p' || giudica(b, 0) === 't') guai.push(chi + ' si può premere due volte insieme');
    if (b.onde !== 1 && giudica(b, 20) !== 'x') guai.push(chi + ' chi pesta non inciampa');
    if (b.onde === 1 && giudica(b, 20) === 'x') guai.push(chi + ' inciampa nelle ondate');
    if (b.svelto < C.minimo) guai.push(chi + ' troppo svelta');
    if (!lancio && !(attesa(b, 't') <= attesa(b, 'l') + 60 && attesa(b, 'l') < attesa(b, 'x'))) guai.push(chi + ' il passo');
    if (b.vel < 1 || b.vel > C.fretta) guai.push(chi + ' il gesto');
  }
  verifica('ogni tecnica ha una finestra che si può prendere e una in cui si inciampa', !guai.length, guai.slice(0, 4).join(' · ') || `passo a tempo da ${stretto} a ${lungo} ms`);
  verifica('mai sotto il mezzo secondo bocciato dall\'autore', C.minimo >= 650 && passoSvelto(GCD_MIN_MS, 5) >= C.minimo, `${passoSvelto(GCD_MS, 0)} ms a tacche spente, ${passoSvelto(GCD_MIN_MS, 5)} ms con lo Slancio pieno`);
}

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now, veroCaso = Math.random;
let adesso = veraOra();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
let quanti = 0;
const armaDi = (wt) => Object.entries(ITEMS).find(([, it]) => it.type === 'weapon' && it.wt === wt)[0];
const QUI = { x: -228, z: -228 };
function eroe(cls, wt, { liv = 40, via = null, fretta = 0 } = {}) {
  const ch = newCharacter('Cad' + ++quanti, cls, 'fenice');
  Object.assign(ch, { id: 9000 + quanti, lvl: liv, via, ...QUI });
  ch.equip.weapon = makeEquip(armaDi(wt)); ch.equip.weapon.b = [['haste', fretta]];
  const messaggi = [], p = mondo.addPlayer({ send(m) { messaggi.push({ ...m }); } }, ch);
  p.msg = messaggi; p.riparoFino = 0;
  p.partite = () => messaggi.filter((m) => m.t === 'fx' && m.k === 'sk' && m.s === p.id);
  p.giudizi = () => messaggi.filter((m) => m.t === 'fx' && m.k === 'cad' && m.s === p.id);
  return p;
}
const via = (p) => mondo.removePlayer(p);
const fantoccio = mondo.spawnMob('fantoccio', QUI.x, QUI.z + 1.5, null, true);
const comeNuovo = (e) => Object.assign(e, { marchi: {}, dots: [], debuffs: [], post: e.postMax, squil: false, squilUntil: 0, hp: e.maxHp });
// il tempo passa: a ogni millesimo in cui c'è qualcosa da fare il giocatore va avanti
function passa(p, ms) { const fine = adesso + ms; while (adesso < fine) { adesso = Math.min(fine, adesso + 5); mondo.updatePlayer(p, adesso, false, 0.005); } }
// una premuta data `d` ms dopo l'arrivo del colpo in corso
function batti(p, sid, d, tid = fantoccio.id) {
  p.res = p.rmax;
  passa(p, Math.max(0, p.battuta.t0 + p.battuta.segno + d - adesso));
  mondo.onSkill(p, sid, tid, adesso - p.battuta.t0);
  return p.giudizi().at(-1);
}
// … e il tempo passa finché quella premuta non è partita
const parti = (p) => { while (p.coda) passa(p, 5); };
const prima = (p, sid, tid = fantoccio.id) => { p.res = p.rmax; mondo.onSkill(p, sid, tid, 0); };
Math.random = () => 0.5;

console.log('A tempo, presto, tardi');
{
  const p = eroe('lama', 'sword');
  prima(p, 'squarcio');
  verifica('la prima parte subito e apre la frase', p.partite().length === 1 && p.frase === 1 && p.cadenza === 0 && !p.giudizi().length);
  const t0 = p.battuta.t0, b = { ...p.battuta };
  let g = batti(p, 'squarcio', 0);
  verifica('sul colpo: preciso, due tacche, Cadenza 1', g.q === 'p' && p.slancio === 2 && p.cadenza === 1 && p.frase === 2, JSON.stringify(g));
  verifica('non parte prima che il corpo sia libero', p.partite().length === 1 && p.coda && p.coda.at === t0 + b.svelto);
  passa(p, b.svelto);
  verifica('parte da sé al passo svelto, e il gesto si lega', p.partite().length === 2 && vicino(p.battuta.t0 - t0, b.svelto, 5) && b.svelto < b.pieno, `${p.battuta.t0 - t0} ms invece di ${b.pieno}`);
  g = batti(p, 'fendente', 150);
  verifica('un poco dopo: a tempo, una tacca', g.q === 't' && p.slancio === 3 && p.cadenza === 2);
  parti(p);
  const slancio = p.slancio;
  g = batti(p, 'squarcio', C.dopo + 40);
  const at = p.coda.at - p.battuta.t0;
  verifica('tardi: tempo globale intero, niente di guadagnato e niente di perso', g.q === 'l' && at === p.battuta.pieno && p.slancio === slancio && p.cadenza === 2);
  parti(p);
  g = batti(p, 'squarcio', -300);
  const at2 = p.coda.at - p.battuta.t0;
  verifica('presto: si inciampa', g.q === 'x' && p.cadenza === 0 && p.frase === 0 && p.slancio === Math.max(0, slancio + C.tacche.x) && at2 === p.battuta.pieno + C.inciampo && g.era === 2, `la prossima dopo ${at2} ms`);
  mondo.onSkill(p, 'fendente', fantoccio.id, 200);
  verifica('premere ancora cambia la tecnica in coda, non il giudizio', p.coda.sid === 'fendente' && p.coda.come === 'x' && p.giudizi().filter((m) => m.q === 'x').length === 1);
  parti(p);
  g = batti(p, 'squarcio', 0);
  mondo.onSkill(p, 'squarcio', fantoccio.id, 400);
  const una = p.coda.come;
  mondo.onSkill(p, 'squarcio', fantoccio.id, 430);
  verifica('battere tre volte lo stesso tasto è pestarlo, anche se la prima era giusta', g.q === 'p' && una === 'p' && p.coda.come === 'x' && p.cadenza === 0 && p.coda.at - p.battuta.t0 === p.battuta.pieno + C.inciampo);
  via(p);
}
{
  const p = eroe('lama', 'sword');
  prima(p, 'squarcio');
  const orlo = -(p.battuta.prima + 20);
  let g = batti(p, 'squarcio', orlo);
  verifica('un soffio prima si perdona una volta', g.q === 'q' && p.cadenza === 0 && p.coda.at - p.battuta.t0 === p.battuta.pieno);
  parti(p);
  g = batti(p, 'squarcio', orlo);
  verifica('… due volte di fila è pestare i tasti', g.q === 'x');
  via(p);
}
{
  // dieci secondi a testa: chi va a tempo, chi aspetta, chi preme cinque volte al secondo
  const quante = {};
  for (const mano of ['tempo', 'calma', 'pesta']) {
    const p = eroe('ombra', 'daggers'), inizio = adesso;
    let prossima = adesso;
    while (adesso - inizio < 10000) {
      p.res = p.rmax; comeNuovo(fantoccio);
      const da = p.battuta ? adesso - p.battuta.t0 : 0, b = p.battuta;
      const ora = mano === 'pesta' ? adesso >= prossima : !b || (!p.coda && da >= (mano === 'tempo' ? b.segno : b.pieno));
      if (ora) { mondo.onSkill(p, 'colpo_rapido', fantoccio.id, da); prossima = adesso + 200; }
      passa(p, 5);
    }
    quante[mano] = p.partite().length;
    if (mano === 'pesta') {
      // l'ultimo giudizio prima di ogni colpo: la prima premuta può anche cadere bene per caso, ma poi continua a battere
      const come = []; let ultimo = '';
      for (const m of p.msg) { if (m.k === 'cad') ultimo = m.q; else if (m.k === 'sk' && m.s === p.id) come.push(ultimo); }
      verifica('chi pesta inciampa a ogni colpo', come.length > 5 && come.slice(1).every((q) => q === 'x') && p.slancio === 0 && p.cadenza === 0, come.slice(1).join(' '));
    }
    if (mano === 'tempo') verifica('chi va a tempo non sbaglia mai da solo', p.giudizi().every((m) => m.q === 'p') && p.slancio === SLANCIO.max && p.cadenza === p.giudizi().length, `Cadenza ×${p.cadenza}`);
    via(p);
  }
  verifica('a tempo si va svelti, a pestare i tasti si va piano', quante.tempo >= 13 && quante.calma <= 11 && quante.pesta <= 8, `in 10 s: ${quante.tempo} a tempo, ${quante.calma} con calma, ${quante.pesta} a pestare`);
}

console.log('Che cosa vale un colpo');
{
  const colpi = [];
  const vero = World.prototype.hit;
  mondo.hit = function (src, tgt, base, opts) { const r = vero.call(this, src, tgt, base, opts); if (src.kind === 'player') colpi.push({ base, sk: opts.sk, crit: r.crit, dmg: r.dmg, ve: opts.ve }); return r; };
  // il danno di base dello stesso finale, a fine di frasi diverse
  const finale = (note, d, prologo = 0) => {
    const p = eroe('lama', 'sword', { via: 'montagna' });
    prima(p, 'squarcio');
    for (let i = 1; i < note; i++) { batti(p, 'squarcio', prologo); parti(p); }
    p.pts = 0; p.slancio = 0; mondo.recalc(p); comeNuovo(fantoccio);
    const g = batti(p, 'martello_monte', d);
    p.slancio = 0; mondo.recalc(p); p.pts = 0;
    passa(p, 1400);
    const c = colpi.filter((x) => x.sk === 'martello_monte').at(-1), ch = p.partite().at(-1).ch;
    via(p);
    return { base: c.base, ch, q: g.q, frase: p.frase };
  };
  const tardi = finale(3, C.dopo + 50), bene = finale(3, 150), preciso = finale(3, 0), presto = finale(3, -300), lunga = finale(8, 150);
  verifica('il finale tardi non chiude niente', tardi.q === 'l' && !tardi.ch);
  verifica(`il finale a tempo vale +${C.chiusa}% per nota`, bene.q === 't' && bene.ch === 3 && vicino(bene.base / tardi.base, 1 + 3 * C.chiusa / 100, 0.004), `×${(bene.base / tardi.base).toFixed(3)} con tre note`);
  verifica('… e un poco di più se è preciso', preciso.q === 'p' && vicino(preciso.base / tardi.base, 1 + (3 * C.chiusa + C.chiusaPrecisa) / 100, 0.004), `×${(preciso.base / tardi.base).toFixed(3)}`);
  verifica(`… fino a ${C.chiusaMax} note`, lunga.ch === C.chiusaMax && vicino(lunga.base / tardi.base, 1 + C.chiusaMax * C.chiusa / 100, 0.004));
  verifica('chi inciampa colpisce sporco', presto.q === 'x' && !presto.ch && vicino(presto.base / tardi.base, C.sporco, 0.004), `×${(presto.base / tardi.base).toFixed(3)}`);
  verifica('dopo il finale si ricomincia una frase', bene.frase === 0 && tardi.frase === 0);
  // il critico dei colpi precisi
  const crit = (d) => {
    const p = eroe('lama', 'sword');
    prima(p, 'squarcio'); batti(p, 'squarcio', d);
    Math.random = () => (p.crit + C.critico * 0.5) / 100;
    passa(p, 1500);
    Math.random = () => 0.5;
    via(p);
    return colpi.at(-1).crit;
  };
  verifica('un colpo preciso è più spesso critico, uno a tempo no', crit(0) === true && crit(150) === false);
  // le Occasioni
  const occasione = (d) => {
    const p = eroe('lama', 'sword');
    prima(p, 'squarcio'); batti(p, 'squarcio', d);
    Math.random = () => 0.07;
    passa(p, 1500);
    Math.random = () => 0.5;
    const c = p.buffs.some((b) => b.id === 'occasione');
    via(p);
    return c;
  };
  verifica('le Occasioni cercano chi va a tempo', occasione(0) && !occasione(C.dopo + 50) && !occasione(-300));
  delete mondo.hit;
  const p = eroe('lama', 'sword');
  prima(p, 'fendente');
  p.battuta.preso = false;                                     // un fendente nell'aria
  const g = batti(p, 'fendente', 0);
  verifica('nell\'aria non ci si scalda', g.q === 'p' && p.cadenza === 0 && p.slancio === 0);
  via(p);
}

console.log('Lanci, ondate, sella');
{
  const p = eroe('mistico', 'staff');
  prima(p, 'dardo_luce');
  const primo = p.casting.until - adesso;
  let g = batti(p, 'dardo_luce', 0);
  parti(p);
  const secondo = p.casting ? p.casting.until - p.battuta.t0 : 0;
  verifica('un lancio a tempo è più corto', g.q === 'p' && primo === 1000 && secondo === lancioSvelto(mondo.ritmoTecnica(p, 1).ms, mondo.gcdMs(p), 2), `${primo} → ${secondo} ms`);
  passa(p, secondo);
  verifica('e il colpo parte lo stesso', p.partite().length === 2);
  passa(p, 1500);
  prima(p, 'dardo_luce');
  g = batti(p, 'dardo_luce', -500);
  verifica('nell\'ultima parte del lancio premere non è sbagliato: è come prima', g.q === 'q' && p.coda.at - p.battuta.t0 === p.battuta.pieno);
  parti(p);
  g = batti(p, 'dardo_luce', -500);
  verifica('… anche tutte le volte', g.q === 'q');
  parti(p);
  g = batti(p, 'dardo_luce', -950);
  verifica('ma appena cominciato sì', g.q === 'x');
  const quale = p.casting.sid;
  mondo.cancelCast(p);
  verifica('un lancio annullato si porta via anche la tecnica in coda', quale === 'dardo_luce' && !p.coda && !p.battuta);
  via(p);
  const o = eroe('ombra', 'daggers', { via: 'pugnali' });
  prima(o, 'danza_lame');
  g = batti(o, 'colpo_rapido', -500);
  verifica('durante le ondate non si inciampa', g.q === 'q' && o.battuta.onde === 1);
  via(o);
  const c = eroe('lama', 'sword');
  c.ch.horse = { lvl: 20, exp: 0 }; c.mounted = true; mondo.recalc(c);
  mondo.onSkill(c, 'falciata_sella', null, 0);
  verifica('in sella non c\'è Cadenza', c.partite().length === 1 && !c.battuta && !c.giudizi().length);
  via(c);
}

console.log('La rete');
{
  // la linea fa vedere il colpo dopo e arrivare la premuta tardi: conta quello che ha visto chi gioca
  for (const rete of [0, 120, 300]) {
    const p = eroe('lama', 'sword');
    prima(p, 'squarcio');
    const b = { ...p.battuta };
    passa(p, b.segno + rete);
    p.res = p.rmax;
    mondo.onSkill(p, 'squarcio', fantoccio.id, b.segno);
    const g = p.giudizi().at(-1);
    passa(p, 1000);
    verifica(`con ${rete} ms di rete, preso sul colpo è preciso e il passo non zoppica`, g.q === 'p' && vicino(p.battuta.t0 - b.t0, Math.max(b.svelto, b.segno + rete), 6), `${p.battuta.t0 - b.t0} ms`);
    via(p);
  }
  const p = eroe('lama', 'sword');
  prima(p, 'squarcio');
  passa(p, 40);
  p.res = p.rmax;
  mondo.onSkill(p, 'squarcio', fantoccio.id, p.battuta.segno);              // «l'ho premuta sul colpo», ma il colpo non è ancora arrivato
  verifica('chi bara sull\'istante lo giudica l\'orologio del server', p.giudizi().at(-1).q === 'x');
  via(p);
  const q = eroe('lama', 'sword');
  prima(q, 'squarcio');
  for (const c of [NaN, undefined, 'ciao', null, Infinity, {}]) mondo.handle(q, { t: 'skill', s: 'squarcio', id: fantoccio.id, c });
  verifica('un `c` senza senso non fa danni', q.partite().length === 1 && !q.coda && !q.giudizi().length);
  passa(q, 1000); q.res = q.rmax;
  mondo.handle(q, { t: 'skill', s: 'squarcio', id: fantoccio.id });
  verifica('chi non manda `c` gioca come prima', q.partite().length === 2 && q.slancio === 0);
  mondo.onSkill(q, 'squarcio', fantoccio.id, -1);
  verifica('−1: arriva da sé quando è pronta, senza giudizio che pesi', q.coda && q.coda.come === 'l' && q.coda.at === q.battuta.t0 + q.battuta.pieno);
  via(q);
}

console.log('Il nemico');
{
  const orso = mondo.spawnMob('orso_nero', QUI.x, QUI.z + 2, null, true);
  const p = eroe('lama', 'sword');
  const carica = (chi, mancano) => { chi.cast = { until: adesso + mancano, tid: p.id, def: { ms: 2000, mult: 2, cd: 9000, raggio: 6 } }; comeNuovo(chi); };
  p.cadenza = 3; p.slancio = 1; mondo.tieniCadenza(p); mondo.tieniSlancio(p);
  carica(orso, 1200); p.cds = {}; p.msg.length = 0;
  mondo.onSkill(p, 'carica', orso.id, 1200);
  verifica('interrompere per tempo è un\'interruzione e basta', !p.giudizi().length && !orso.cast && p.cds.carica - adesso === SKILLS.carica.cd * 1000);
  carica(orso, 300); p.cds = {}; p.pts = 0; p.msg.length = 0;
  mondo.onSkill(p, 'carica', orso.id, 300);
  const g = p.giudizi().at(-1);
  verifica('all\'ultimo istante è un contrattempo', g && g.q === 'c' && p.slancio === SLANCIO.max && p.cadenza === 5 && p.pts === 2 && p.cds.carica - adesso === SKILLS.carica.cd * 500, JSON.stringify(g));
  const colpo = p.msg.filter((m) => m.t === 'fx' && m.k === 'hit' && m.sk === 'carica' && m.d === orso.id);
  verifica('il colpo gli torna addosso, e lo squilibra', colpo.length === 2 && colpo[1].c === 1 && colpo[1].v > colpo[0].v * 2 && orso.post < orso.postMax, colpo.map((m) => m.v).join(' e '));
  {
    const note = p.frase;
    p.battuta = null; p.res = p.rmax; mondo.onSkill(p, 'squarcio', fantoccio.id, 0);          // si riprende da fermi: la frase è quella di prima, con una nota in più
    verifica('le due note che regala valgono per la chiusa, anche se si riprende da fermi', note >= 2 && p.frase === note + 1, `${note} → ${p.frase}`);
    p.battuta = null; passa(p, C.tiene + 200); p.res = p.rmax; mondo.onSkill(p, 'squarcio', fantoccio.id, 0);
    verifica('ma non aspettano per sempre', p.frase === 1, `${p.frase}`);
    p.coda = null; p.battuta = null; p.gcdUntil = 0;
  }
  carica(orso, 60); p.cds = {}; p.msg.length = 0;
  passa(p, 5);
  mondo.onSkill(p, 'carica', orso.id, 700);                                 // con la rete lenta chi gioca vedeva ancora sette decimi
  verifica('conta quanto mancava per gli occhi di chi gioca, finché è credibile', !p.giudizi().length || p.giudizi().at(-1).q === 'c');
  {
    const debole = mondo.spawnMob('orso_nero', QUI.x, QUI.z + 2, null, true);
    const q = eroe('lama', 'sword'); q.cadenza = 2; mondo.tieniCadenza(q);
    carica(debole, 200); debole.hp = 1;
    mondo.onSkill(q, 'carica', debole.id, 200);
    verifica('se il colpo lo uccide mentre stava per colpire, l\'istante conta lo stesso', debole.hp <= 0 && q.cadenza === 4 && q.slancio === SLANCIO.max && q.giudizi().at(-1).q === 'c', JSON.stringify(q.giudizi().at(-1)));
    via(q);
  }
  // il colpo grosso
  const botta = (mod) => {
    const q = eroe('lama', 'sword');
    prima(q, 'squarcio'); batti(q, 'squarcio', 0);
    q.cadenza = 12; q.slancio = 4; q.barcollaAt = 0;
    if (mod) mod(q);
    mondo.hit(orso, q, orso.atk, { grosso: true });
    return q;
  };
  let q = botta();
  verifica('un colpo grosso preso in pieno fa barcollare', q.giudizi().at(-1).q === 'h' && q.cadenza === 0 && q.slancio === 0 && !q.coda && q.gcdUntil >= adesso + C.barcolla);
  verifica('e il primato si salva', q.ch.cadenza === 12 && q.msg.some((m) => m.t === 'notice' && /primato/.test(m.m)));
  q.res = q.rmax;
  mondo.onSkill(q, 'squarcio', fantoccio.id, 100);
  verifica('mentre si barcolla non si lancia', q.coda && q.coda.at >= adesso + C.barcolla - 5);
  via(q);
  q = botta();
  const gg = batti(q, 'squarcio', 20);
  verifica('chi preme quando il piede torna a terra riparte a tempo', gg.q === 'p' && q.cadenza === 1);
  via(q);
  q = botta((x) => { x.shield = 1e6; x.shieldUntil = adesso + 5000; });
  verifica('uno scudo che regge tiene in piedi', q.cadenza === 12);
  via(q);
  for (const id of ['baluardo', 'pelle_pietra', 'pelle_bronzo']) {
    q = botta((x) => mondo.addBuff(x, id));
    verifica(`${BUFFS[id].name}: si resta saldi`, q.cadenza === 12);
    via(q);
  }
  mondo.hit(orso, p, 1, {});
  verifica('i colpi normali non spezzano niente', p.cadenza > 0);
  via(p);
  // il bersaglio cade mentre la tecnica è in coda
  const a = eroe('lama', 'sword');
  const [uno, due, tre] = [0, 1, 2].map((i) => mondo.spawnMob('cinghiale', QUI.x + i * 0.4, QUI.z + 1.5, null, true));
  for (const m of [uno, due, tre]) { m.hp = m.maxHp = 5000; m.d = { ...m.d }; }
  due.aggro.set(a.id, 5);
  prima(a, 'squarcio', uno.id);
  batti(a, 'squarcio', 0, uno.id);
  uno.hp = 0;
  const vita = [due.hp, tre.hp];
  passa(a, 900);
  verifica('se il bersaglio cade il colpo in coda passa a chi ci sta già combattendo', due.hp < vita[0] && tre.hp === vita[1] && a.partite().length === 2);
  mondo.playerDie(a, { kind: 'env', id: 0, name: 'prova' });
  verifica('chi cade ricomincia da zero', a.cadenza === 0 && a.slancio === 0 && !a.coda && !a.battuta);
  via(a);
  for (const m of [orso, uno, due, tre]) mondo.remove(m);
}
console.log('I varchi: ogni tecnica premia una situazione');
{
  const senza = Object.entries(SKILLS).filter(([, s]) => s.cls && !s.mount && !s.offgcd && !s.sup && !VARCHI[s.premia]).map(([k]) => k);
  verifica('ogni tecnica del tempo globale ne ha una, e si sa dire', !senza.length && Object.values(VARCHI).every((v) => v.nome && v.dice), senza.join(' '));
  const orso = mondo.spawnMob('orso_nero', QUI.x, QUI.z + 2, null, true);
  const pulito = () => { orso.hp = orso.maxHp = 1e6; orso.cast = null; orso.stunUntil = 0; orso.squil = false; orso.post = orso.postMax; orso.dots = []; orso.r = Math.PI; if (orso.marchi) orso.marchi = {}; };
  // una battuta già in corso, poi la tecnica premuta a tempo (o tardi, d = 400) nella situazione voluta; rende com'è partita e che cosa ha dato
  const prova = (cls, arma, sid, situazione, { d = 0, via: v = '', primo = 'squarcio' } = {}) => {
    const p = eroe(cls, arma, v ? { via: v } : {});
    pulito(); prima(p, primo, orso.id); parti(p); pulito(); p.pts = 1; p.cds = {}; p.scattoAt = 0; p.presoAt = 0; p.msg.length = 0;
    const era = p.frase;
    passa(p, Math.max(0, p.battuta.t0 + p.battuta.segno + d - adesso));
    pulito(); situazione(p);
    p.res = p.rmax; p.pts = 1;
    mondo.onSkill(p, sid, orso.id, adesso - p.battuta.t0);
    const g = p.giudizi().at(-1), frase = p.frase, vita = orso.hp;
    parti(p); if (p.casting) passa(p, 1600);
    const sk = p.partite().at(-1), colpo = p.msg.filter((m) => m.k === 'hit' && m.sk === sid && m.s === p.id).at(-1);
    const r = { p, g, sk, colpo, pts: p.pts, frase: frase - era, danno: vita - orso.hp, cd: (p.cds[sid] || 0) - (p.msg.filter((m) => m.t === 'cd' && m.s === sid).length ? adesso : 0), ultimoCd: p.msg.filter((m) => m.t === 'cd' && m.s === sid).at(-1) };
    via(p);
    return r;
  };
  const carica = () => { orso.cast = { until: adesso + 2000, tid: 0, def: { ms: 2000, mult: 2, cd: 9000 } }; };
  const stordito = () => { orso.stunUntil = adesso + 2500; };
  const niente = () => {};
  let si = prova('lama', 'sword', 'squarcio', carica), no = prova('lama', 'sword', 'squarcio', niente), tardi = prova('lama', 'sword', 'squarcio', carica, { d: 400 });
  verifica('un colpo base nel varco dà un punto in più e la catena cresce di due', si.g.v === 'carica' && si.sk.va === 'carica' && si.pts === no.pts + C.varcoPunti && si.frase === 2 && no.frase === 1 && !no.sk.va, `punti ${no.pts} → ${si.pts}`);
  verifica('fuori tempo il varco non conta', tardi.g.q === 'l' && !tardi.g.v && !tardi.sk.va && tardi.pts === no.pts);
  si = prova('lama', 'sword', 'lama_tuono', stordito, { via: 'fulmine', d: 100 }); no = prova('lama', 'sword', 'lama_tuono', niente, { via: 'fulmine', d: 100 });
  verifica(`un colpo finale nel varco vale +${C.varcoFinale}% e lascia ${C.varcoResto} punti`, si.sk.va === 'scoperto' && si.colpo.va === 1 && si.pts === C.varcoResto && no.pts === 0 && si.danno > no.danno * 1.15, `${no.danno} → ${si.danno}`);
  si = prova('lama', 'sword', 'martello_monte', (p) => mondo.hit(orso, p, p.maxHp * 0.4, {}), { via: 'montagna', d: 100 });
  verifica('rivalsa: dopo un colpo grosso', si.sk.va === 'rivalsa');
  si = prova('lama', 'sword', 'martello_monte', (p) => { p.shield = 1e6; p.shieldUntil = adesso + 5000; mondo.hit(orso, p, p.maxHp * 0.4, {}); }, { via: 'montagna', d: 100 });
  verifica('… anche se l\'ha fermato lo scudo', si.sk.va === 'rivalsa');
  si = prova('lama', 'sword', 'martello_monte', (p) => mondo.hit(orso, p, 1, {}), { via: 'montagna', d: 100 });
  verifica('… ma non dopo un graffio', !si.sk.va);
  si = prova('ombra', 'daggers', 'taglio_finale', () => { orso.hp = orso.maxHp * 0.3; }, { via: 'pugnali', primo: 'colpo_rapido', d: 60 }); no = prova('ombra', 'daggers', 'taglio_finale', () => { orso.hp = orso.maxHp * 0.6; }, { via: 'pugnali', primo: 'colpo_rapido', d: 60 });
  verifica('ferito: sotto un terzo di vita', si.sk.va === 'ferito' && !no.sk.va);
  si = prova('ombra', 'daggers', 'colpo_rapido', () => { orso.r = 0; }, { primo: 'colpo_rapido', d: 60 }); no = prova('ombra', 'daggers', 'colpo_rapido', niente, { primo: 'colpo_rapido', d: 60 });
  verifica('spalle: vale dove il nemico non guarda', si.sk.va === 'spalle' && !no.sk.va);
  si = prova('ombra', 'daggers', 'danza_lame', stordito, { via: 'pugnali', primo: 'colpo_rapido', d: 60 }); no = prova('ombra', 'daggers', 'danza_lame', niente, { via: 'pugnali', primo: 'colpo_rapido', d: 60 });
  verifica('una mossa di Via nel varco torna prima', si.ultimoCd.ms === Math.round(SKILLS.danza_lame.cd * 1000 * C.varcoRicarica) && si.ultimoCd.tot === SKILLS.danza_lame.cd * 1000 && no.ultimoCd.ms === SKILLS.danza_lame.cd * 1000, `${no.ultimoCd.ms} → ${si.ultimoCd.ms} ms`);
  const altri = [1, 2].map((i) => mondo.spawnMob('orso_nero', QUI.x + i, QUI.z + 2, null, true));
  si = prova('monaco', 'fists', 'vortice_interiore', niente, { via: 'loto', primo: 'pugno_ferro', d: 60 });
  for (const m of altri) mondo.remove(m);
  no = prova('monaco', 'fists', 'vortice_interiore', niente, { via: 'loto', primo: 'pugno_ferro', d: 60 });
  verifica('mucchio: tre nemici stretti', si.sk.va === 'mucchio' && !no.sk.va);
  si = prova('mistico', 'staff', 'dardo_luce', carica, { primo: 'dardo_luce' });
  verifica('un lancio lo prende anche se il nemico ha finito mentre la luce si raccoglieva', si.sk.va === 'carica');
  si = prova('mistico', 'staff', 'tocco_curativo', (p) => { p.hp = p.maxHp * 0.3; }, { via: 'benedizione', primo: 'dardo_luce', d: 60 });
  verifica('soccorso: chi cura è premiato quando serve', si.sk.va === 'soccorso');
  // lo scatto è la prima battuta
  pulito();
  const p = eroe('lama', 'sword'); p.z = QUI.z - 8; p.cds = {};
  mondo.onSkill(p, 'carica', orso.id, NaN);
  const cd = p.msg.filter((m) => m.t === 'cd' && m.s === 'carica').at(-1);
  verifica('uno scatto da fermi è già una battuta, senza tempo globale', p.battuta && p.battuta.scatto && cd.ba && cd.ba[0] === Math.round(TEMPI_SCATTO.carica * 1000) && cd.gcd === 0 && p.gcdUntil <= adesso);
  p.res = p.rmax; passa(p, p.battuta.segno);
  mondo.onSkill(p, 'fendente', orso.id, p.battuta.segno);
  verifica('… e chi preme quando arriva apre la catena a tempo, nel varco', p.giudizi().at(-1).q === 'p' && p.partite().at(-1).va === 'arrivo' && p.frase === 2 && p.cadenza === 1, JSON.stringify(p.giudizi().at(-1)));
  via(p);
  const q = eroe('monaco', 'fists'); q.z = QUI.z - 8; q.cds = {};
  mondo.onSkill(q, 'calcio_volante', orso.id, NaN);
  mondo.onSkill(q, 'pugno_ferro', orso.id, 20);
  verifica('chi preme mentre è ancora in volo parte all\'arrivo e non inciampa', q.giudizi().at(-1).q === 'q' && q.coda && q.coda.at === q.battuta.t0 + q.battuta.pieno && q.frase === 1);
  via(q);
  mondo.remove(orso);
}
{
  const p = eroe('lama', 'sword');
  prima(p, 'squarcio'); batti(p, 'squarcio', 0);
  passa(p, 900 + C.tiene + 200);
  verifica('smettendo, la Cadenza si spegne da sola', p.cadenza === 0);
  p.cadenza = 7; mondo.tieniCadenza(p); p.serie = 3; p.serieUntil = adesso + 9000;
  passa(p, C.tiene + 1500);
  verifica('in Serie resta viva fra un branco e l\'altro', p.cadenza === 7);
  via(p);
}
Date.now = veraOra; Math.random = veroCaso;

// ------------------------------------------------------------------ col server vero
console.log('Col server vero');
const DBF = path.join(cartella, 'db.json');
{
  const db = new DB(DBF);
  for (const u of ['cad1', 'cad2', 'cad3']) {
    db.createAccount(u, 'prova');
    const c = newCharacter(u, 'lama', 'fenice');
    c.lvl = 30; c.equip.weapon = makeEquip(armaDi('sword')); c.equip.weapon.b = [];
    db.createChar(u, c);
  }
  db.save();
}
const server = spawn('node', ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: DBF, GM_ACCOUNTS: 'cad1,cad2,cad3' }, stdio: ['ignore', 'pipe', 'pipe'] });
let errori = '';
server.stderr.on('data', (d) => { errori += d; });
await new Promise((ok, no) => {
  server.stdout.on('data', (d) => { if (String(d).includes('server avviato')) ok(); });
  server.on('exit', () => no(new Error('il server non parte ' + errori)));
}).catch((e) => { console.error(e.message); process.exit(1); });

// Un giocatore con la sua linea: `ritardo` ms all'andata e altrettanti al ritorno.
class Cliente {
  constructor(user, dx, ritardo, mano) { Object.assign(this, { user, dx, ritardo, mano, log: [], mob: new Map() }); }
  async entra() {
    this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`);
    this.ws.on('message', (d) => { const m = JSON.parse(d); m.vero = performance.now(); setTimeout(() => this.ricevi(m), this.ritardo); });
    await new Promise((r, n) => { this.ws.once('open', r); this.ws.once('error', n); });
    this.manda({ t: 'login', user: this.user, pass: 'prova' });
    const ch = await this.finche(() => this.personaggi);
    this.manda({ t: 'play', id: ch[0].id });
    await this.finche(() => this.id && this.me);
    this.manda({ t: 'chat', m: `/tp ${-228 + this.dx} -228` });
    await attesaMs(500);
    this.manda({ t: 'chat', m: '/spawn fantoccio 1 0.05' });
    this.bersaglio = await this.finche(() => [...this.mob.values()].find((e) => e.ty === 'fantoccio' && Math.hypot(e.x + 228 - this.dx, e.z + 228) < 3));
  }
  ricevi(m) {
    m.arrivo = performance.now();
    if (m.t === 'chars') this.personaggi = m.list;
    if (m.t === 'enter') this.id = m.id;
    if (m.t === 'me') this.me = m;
    if (m.t === 'v') { for (const e of m.a) this.mob.set(e.id, e); for (const id of m.r) this.mob.delete(id); }
    if (m.t === 'fx' || m.t === 'skfail') this.log.push(m);
    if (m.t === 'cd' && m.ba && this.gioca) this.programma(m);
  }
  manda(o) { setTimeout(() => this.ws.readyState === 1 && this.ws.send(JSON.stringify(o)), this.ritardo); }
  async finche(f, ms = 8000) {
    const fine = performance.now() + ms;
    for (;;) { const v = f(); if (v) return v; if (performance.now() > fine) throw new Error(`${this.user}: attesa scaduta`); await attesaMs(10); }
  }
  programma(m) {
    const quando = this.mano === 'pesta' ? 90 : m.ba[0];
    setTimeout(() => { if (this.gioca) this.manda({ t: 'skill', s: 'squarcio', id: this.bersaglio.id, c: Math.round(performance.now() - m.arrivo) }); }, quando);
  }
  passi() { const l = this.log.filter((m) => m.t === 'fx' && m.k === 'sk' && m.s === this.id).map((m) => m.vero); return l.slice(1).map((v, i) => v - l[i]); }
}
try {
  const vicinoC = new Cliente('cad1', -20, 1, 'tempo'), lontano = new Cliente('cad2', 0, 90, 'tempo'), pesta = new Cliente('cad3', 20, 1, 'pesta');
  await Promise.all([vicinoC, lontano, pesta].map((c) => c.entra()));
  await attesaMs(400);
  for (const c of [vicinoC, lontano, pesta]) { c.gioca = true; c.manda({ t: 'skill', s: 'squarcio', id: c.bersaglio.id, c: 0 }); }
  await attesaMs(9000);
  for (const c of [vicinoC, lontano, pesta]) c.gioca = false;
  const media = (l) => l.reduce((a, b) => a + b, 0) / l.length;
  for (const [c, nome] of [[vicinoC, 'da vicino'], [lontano, 'con 180 ms di rete']]) {
    const passi = c.passi().slice(4), voluto = passoSvelto(GCD_MIN_MS, SLANCIO.max), gg = c.log.filter((m) => m.k === 'cad' && m.s === c.id);
    verifica(`${nome}: a tempo il passo è quello promesso e non zoppica`, passi.length > 5 && passi.every((v) => vicino(v, voluto, 30)), `${passi.length} colpi, da ${Math.min(...passi).toFixed(0)} a ${Math.max(...passi).toFixed(0)} ms (voluto ${voluto})`);
    verifica(`${nome}: sempre a tempo`, gg.length > 6 && gg.every((m) => m.q === 'p' || m.q === 't') && gg.at(-1).sl === SLANCIO.max, `Cadenza ×${gg.at(-1).n}`);
  }
  const lenti = pesta.passi();
  verifica('chi pesta i tasti va quasi alla metà', media(lenti) > 1250 && media(lenti) < 1400, `${media(lenti).toFixed(0)} ms fra un colpo e l'altro`);
  verifica('nessun errore nel server', !errori, errori.slice(0, 200));
} catch (e) { verifica('la prova col server arriva in fondo', false, e.message); }

server.removeAllListeners('exit');
server.kill('SIGTERM');
await attesaMs(300);
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

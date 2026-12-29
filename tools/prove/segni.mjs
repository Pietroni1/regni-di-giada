// Prova dei segni (shared/segni.js, server/segni.js; progetto: note/segni.md): i colpi base lasciano segni, il finale li fa esplodere, chi muore segnato scoppia.
//  · prima parte, i dati: ogni Via ha il suo segno, il suo lampo e un finale che esplode; gioco.json porta gli stessi numeri;
//  · seconda parte, il mondo nello stesso processo con un orologio finto: segni, esplosioni che corrono, morti a catena, lampi, Slancio, colpi a vuoto,
//    maestrie, coda, chi barcolla, lumi;
//  · terza parte, un server vero: la tecnica premuta in anticipo parte al millesimo anche con la linea lenta, e pestare i tasti non costa e non rende niente.
// Uso: node tools/prove/segni.mjs [porta]   (predefinita 3987)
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
const { SKILLS, ITEMS, SLANCIO, BUFFS, VIE, CLASSES, MOBS, SEGNI: S, SEGNO, LAMPI, CODA_MS, GCD_MS, segnoDi, lampoDi } = await import(path.join(RADICE, 'shared/data.js'));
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
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-segni-'));

// ------------------------------------------------------------------ i dati
console.log('I dati');
{
  const guai = [];
  for (const [via, V] of Object.entries(VIE)) {
    const mie = Object.values(SKILLS).filter((s) => s.cls === V.cls && !s.mount && (!s.via || s.via === via) && !s.finoVia);
    if (!segnoDi(V.cls, via) || !lampoDi(V.cls, via)) guai.push(via + ' senza segno o senza lampo');
    if (mie.filter((s) => s.ruolo === 'accumulo' && s.marca >= 1).length !== 2) guai.push(via + ': due colpi base che segnano');
    if (mie.filter((s) => s.finale && s.esplode).length !== 1) guai.push(via + ': un finale che esplode');
    const L = LAMPI[via], B = L && BUFFS[L.buff];
    if (!B || !B.lampo || !(B.consume || []).some((id) => mie.some((s) => s.id === id))) guai.push(via + ': il lampo non accende niente di suo');
    if (mie.some((s) => s.finale && s.cost < 9)) guai.push(via + ': il finale non costa abbastanza');
  }
  for (const c of Object.keys(CLASSES)) if (!SEGNO[c] || !LAMPI[c]) guai.push(c + ' prima della Via');
  verifica('ogni Via ha il suo segno, due colpi base che lo lasciano, un finale che li fa esplodere e un lampo', !guai.length, guai.join(' · '));
  const resti = Object.values(SKILLS).filter((s) => s.pts || s.premia || s.risonanza || s.ptsCost || s.spend);
  verifica('punti, varchi e Risonanza non ci sono più', !resti.length && !BUFFS.risonanza && !CLASSES.lama.pts, resti.map((s) => s.id).join(', '));
  const dati = path.join(RADICE, 'godot/dati/gioco.json');
  if (fs.existsSync(dati)) {
    const g = JSON.parse(fs.readFileSync(dati, 'utf8')), stesso = (k, v) => JSON.stringify(g[k]) === JSON.stringify(v);
    verifica('gioco.json porta gli stessi numeri (npm run godot:dati)', stesso('SEGNI', S) && stesso('SEGNO', SEGNO) && stesso('LAMPI', LAMPI) && stesso('SLANCIO', SLANCIO) && stesso('SKILLS', SKILLS) && stesso('BUFFS', BUFFS));
  }
}

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now, veroCaso = Math.random, veraSveglia = globalThis.setTimeout;
let adesso = veraOra();
Date.now = () => adesso;
globalThis.setTimeout = (f, ms, ...a) => (new Error().stack.includes('segni.js') ? 0 : veraSveglia(f, ms, ...a));          // le sveglie del combattimento le fa `passa`
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
let quanti = 0;
const QUI = { x: -228, z: -228 };
const armaDi = (wt, liv) => Object.entries(ITEMS).filter(([, it]) => it.type === 'weapon' && it.wt === wt && it.lvl <= liv).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];
const ARMA = { fulmine: 'sword', montagna: 'sword', pugnali: 'daggers', arco: 'bow', ferro: 'fists', loto: 'fists', tempesta: 'staff', benedizione: 'staff' };
function eroe(via, { liv = 40, party = null } = {}) {
  const cls = VIE[via].cls, ch = newCharacter('Seg' + ++quanti, cls, 'fenice');
  Object.assign(ch, { id: 9000 + quanti, lvl: liv, via, ...QUI });
  ch.equip.weapon = makeEquip(armaDi(ARMA[via], liv)); ch.equip.weapon.b = [];
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); } }, ch);
  p.msg = msg; p.riparoFino = 0; p.r = 0; if (party) p.party = party;
  p.fx = (k, f = () => true) => msg.filter((m) => m.t === 'fx' && m.k === k && f(m));
  return p;
}
const via = (p) => mondo.removePlayer(p);
const mostri = [];
function mostro(dx, dz, hp = 1e6, ty = 'soldato_terracotta') {
  const m = mondo.spawnMob(ty, QUI.x + dx, QUI.z + dz, null, true);
  m.hp = m.maxHp = hp; m.stunUntil = adesso + 1e9; m.def = 0; mostri.push(m); return m;
}
const combattono = (p, ...l) => { for (const m of l) m.aggro.set(p.id, 1); };          // ce l'hanno già con p: le esplosioni prendono solo questi
const via_mostri = () => { for (const m of mostri.splice(0)) mondo.remove(m); };
function passa(p, ms) { const fine = adesso + ms; while (adesso < fine) { adesso = Math.min(fine, adesso + 5); mondo.updatePlayer(p, adesso, false, 0.005); } }
const pronto = (p) => { p.res = p.rmax; p.cds = {}; p.gcdUntil = 0; p.casting = null; p.coda = null; };
function usa(p, sid, e) { pronto(p); mondo.onSkill(p, sid, e ? e.id : 0); if (p.casting) passa(p, p.casting.until - adesso + 5); }
const senzaEffetti = (p) => { p.buffs = []; p.lampoConta = 0; p.presi = 0; mondo.recalc(p); };
Math.random = () => 0.999;                                     // niente critici, niente lampi, danno sempre uguale

console.log('I segni e il colpo finale');
{
  const p = eroe('fulmine'), a = mostro(0, 1.6);
  for (let i = 0; i < 7; i++) usa(p, 'squarcio', a);
  verifica('un segno a colpo, fino a cinque', mondo.segniDi(a, p) === S.max && p.fx('segni', (m) => m.d === a.id && m.g === 'statica').map((m) => m.n).join() === '1,2,3,4,5,5,5');
  passa(p, S.dur * 1000 + 50);
  verifica(`dopo ${S.dur} secondi senza colpi se ne vanno`, mondo.segniDi(a, p) === 0);
  // quanto vale il finale a 0, 1, 3, 4, 5 segni
  const danni = {};
  for (const n of [0, 1, 2, 3, 4, 5]) {
    p.slancio = 2; p.slancioUntil = adesso + 5000; senzaEffetti(p); a.segni = {}; a.hp = 1e6; a.post = a.postMax; if (n) mondo.mettiSegni(p, a, n);
    p.msg.length = 0; usa(p, 'lama_tuono', a); danni[n] = 1e6 - a.hp;
    danni['c' + n] = p.fx('hit', (m) => m.sk === 'lama_tuono' && m.d === a.id)[0].c === 1;
    danni['vu' + n] = p.fx('sk')[0].vu === 1; danni['sl' + n] = p.slancio;
  }
  const pct = SKILLS.lama_tuono.esplode.pct / 100;
  verifica('ogni segno vale altrettanto in più', vicino(danni[1] / danni[0], 1 + pct, 0.02) && vicino(danni[3] / danni[0], 1 + 3 * pct, 0.02) && vicino(danni[4] / danni[0], 1 + 4 * pct, 0.02), [0, 1, 3, 4, 5].map((n) => danni[n]).join(' '));
  verifica('con cinque è sempre critico, con meno no', danni.c5 && !danni.c4 && !danni.c0 && vicino(danni[5] / danni[0], (1 + 5 * pct) * p.critMult, 0.06), `×${(danni[5] / danni[0]).toFixed(2)}`);
  verifica('con uno o nessuno è a vuoto, da due in su no', danni.vu0 && danni.vu1 && !danni.vu3 && !danni.vu5);
  verifica('Slancio: due tacche in più con cinque segni, niente con tre o quattro, una in meno con due, due in meno a vuoto', [0, 1, 2, 3, 4, 5].map((n) => danni['sl' + n] - 2).join() === '-2,-2,-1,0,0,2', [0, 1, 2, 3, 4, 5].map((n) => danni['sl' + n] - 2).join(' '));
  p.slancio = 4; mondo.recalc(p); a.segni = {}; const passo = mondo.gcdMs(p); usa(p, 'lama_tuono', a);
  verifica('a vuoto se ne perdono due, e la tecnica dopo tarda', p.slancio === 4 + S.slancio.vuoto && p.gcdUntil - adesso === passo + S.rimbalzo, `${p.gcdUntil - adesso} ms invece di ${passo}`);
  a.hp = 50; a.segni = {}; p.slancio = 3; p.msg.length = 0; usa(p, 'lama_tuono', a);
  verifica('chi finisce un nemico non lo fa mai a vuoto, e ci guadagna', a.hp <= 0 && p.slancio === 3 + S.slancio.uccide && !p.fx('sk')[0].vu);
  via(p); via_mostri();
}

console.log("L'esplosione corre, e i morti scoppiano");
{
  const p = eroe('fulmine');
  // una fila: ognuno a cinque metri dal precedente; il finale parte dal primo
  const fila = [0, 5, 10, 15].map((d) => mostro(0, 1.6 + d)), fuori = mostro(0, 1.6 + 15 + S.raggio + 3), senza = mostro(-2, 1.6);
  for (const m of [...fila, fuori]) mondo.mettiSegni(p, m, 3);
  p.slancio = SLANCIO.max; mondo.recalc(p);                    // già pieno: sennò i salti crescerebbero con le tacche appena prese
  p.msg.length = 0; usa(p, 'lama_tuono', fila[0]); passa(p, 700);
  const boom = p.fx('segni', (m) => m.boom);
  verifica('salta dal più vicino al più vicino, uno per volta', boom.map((m) => m.d).join() === fila.map((m) => m.id).join() && boom.slice(1).every((m, i) => m.da === fila[i].id), boom.map((m) => m.da || '-').join(' → '));
  const [primo, ...altri] = fila.map((m) => 1e6 - m.hp);
  verifica(`chi viene dopo prende il ${S.catena}%`, altri.every((d) => vicino(d / primo, S.catena / 100, 0.02)), altri.map((d) => Math.round(d / primo * 100) + '%').join(' '));
  verifica('non salta su chi è troppo lontano, né su chi non è segnato', fuori.hp === 1e6 && mondo.segniDi(fuori, p) === 3 && senza.hp === 1e6);
  via_mostri();
  // il lampo del Fulmine prende anche chi non è segnato
  const a = mostro(0, 1.6), b = mostro(2, 1.6), c = mostro(-2, 1.6), ignaro = mostro(0, 4); combattono(p, a, b, c);
  mondo.addBuff(p, 'scintilla'); p.msg.length = 0; usa(p, 'lama_tuono', a); passa(p, 400);
  verifica('col Cielo Carico il fulmine salta anche su chi non ha Scintille, gratis, e non è a vuoto', b.hp < 1e6 && c.hp < 1e6 && p.res >= p.rmax && !p.fx('sk')[0].vu && p.fx('sk')[0].la === 1 && p.fx('salto').length === 2);
  verifica('… ma non sveglia chi non sta combattendo', ignaro.hp === 1e6 && !ignaro.aggro.size);
  via_mostri();
  // un branco che cade a catena: nessuno muore del primo colpo tranne il primo
  const uno = Math.max(p.atk, p.matk) * S.morte.mult * (1 + p.dmgPct / 100);
  const branco = Array.from({ length: 6 }, (_, i) => mostro(Math.sin(i) * 0.4 + (i - 2) * 1.5, 1.8, i ? Math.round(uno * 2.5) : 10));
  for (const m of branco) mondo.mettiSegni(p, m, 3);
  combattono(p, ...branco);
  p.slancio = 0; p.msg.length = 0;
  mondo.applyDamage(branco[0], 99, p);
  const t0 = adesso; let prima = null;
  while (adesso - t0 < 2500 && branco.some((m) => m.hp > 0)) { passa(p, 10); if (prima === null && branco.filter((m) => m.hp <= 0).length > 1) prima = adesso - t0; }
  verifica('chi muore segnato scoppia, e chi ne muore scoppia a sua volta', branco.every((m) => m.hp <= 0) && p.fx('scoppio').length >= 4, `${p.fx('scoppio').length} scoppi in ${adesso - t0} ms, il primo dopo ${prima}`);
  verifica('ogni scoppio che uccide dà Slancio', p.slancio >= 2, `${p.slancio} tacche`);
  via_mostri();
  p.scoppi = [];
  const vivo = mostro(1.5, 1.6), m0 = mostro(0, 1.6, 10), quieto = mostro(-1.5, 1.6); combattono(p, vivo); mondo.mettiSegni(p, m0, 2); p.msg.length = 0;
  mondo.applyDamage(m0, 99, p); passa(p, S.morte.fra + 20);
  const colpo = p.fx('hit', (m) => m.sk === 'scoppio')[0];
  verifica('lo scoppio vale tanto quanti erano i segni, e segna chi resta', colpo && vicino(colpo.v / (uno * 2 * 1.0998 * 60 / (60 + vivo.def)), 1, 0.03) && mondo.segniDi(vivo, p) === S.morte.segna, colpo ? `${colpo.v}` : 'nessun colpo');
  verifica('lo scoppio di chi cade non sveglia i branchi vicini', quieto.hp === 1e6 && !quieto.aggro.size && !mondo.segniDi(quieto, p));
  const solo = mostro(9, 9, 10); p.msg.length = 0; mondo.applyDamage(solo, 99, p); passa(p, 400);
  verifica('chi muore senza segni non scoppia', !p.fx('scoppio').length);
  via(p); via_mostri();
}

console.log('Ogni Via a modo suo');
{
  const p = eroe('fulmine'), a = mostro(0, 1.6), b = mostro(2, 1.6), c = mostro(-2, 1.6), d = mostro(0, 4);
  for (const m of [b, c, d]) m.aggro.set(p.id, 1);
  usa(p, 'squarcio', a);
  verifica('Fulmine: ogni Squarcio fa saltare una Scintilla su un altro nemico', [b, c, d].filter((m) => mondo.segniDi(m, p)).length === 1);
  mondo.mettiSegni(p, a, 5); usa(p, 'squarcio', a);
  verifica('… su tre, se il bersaglio era già pieno', [b, c, d].every((m) => mondo.segniDi(m, p)));
  const lontano = mostro(3, 3); for (const m of [a, b, c, d]) m.segni = {};
  usa(p, 'squarcio', a); mondo.mettiSegni(p, a, 5); usa(p, 'squarcio', a);
  verifica('… ma mai su chi non sta combattendo con te', mondo.segniDi(lontano, p) === 0);
  p.slancio = 0; mondo.recalc(p); a.segni = {}; a.hp = 1e6; mondo.mettiSegni(p, a, 3); let peso = mondo.ritmoTecnica(p).peso; usa(p, 'lama_tuono', a); const x = (1e6 - a.hp) / peso;
  p.slancio = 5; mondo.recalc(p); a.segni = {}; a.hp = 1e6; mondo.mettiSegni(p, a, 3); peso = mondo.ritmoTecnica(p).peso; usa(p, 'lama_tuono', a);
  verifica('… e il finale cresce con lo Slancio', vicino((1e6 - a.hp) / peso / x, 1 + 5 * VIE.fulmine.maestria.slancio / 100, 0.02));
  via(p); via_mostri();
}
{
  const p = eroe('montagna'), a = mostro(0, 1.6), b = mostro(2, 1.6);
  mondo.mettiSegni(p, a, 5); mondo.mettiSegni(p, b, 5); usa(p, 'martello_monte', a); passa(p, 300);
  verifica('Montagna: ogni Crepa che si frantuma fa da scudo', vicino(p.shield, p.maxHp * VIE.montagna.maestria.scudo / 100 * 10, 3) && p.shieldUntil > adesso, `${p.shield} su ${p.maxHp}`);
  for (let i = 0; i < 9; i++) { mondo.mettiSegni(p, a, 5); usa(p, 'martello_monte', a); }
  verifica('… ma mai più del 30% della vita', p.shield <= Math.round(p.maxHp * 0.3));
  senzaEffetti(p); p.shield = 0;
  for (let i = 0; i < LAMPI.montagna.presi - 1; i++) mondo.hit(a, p, 5, { auto: 1 });
  const ancora = p.buffs.some((q) => q.id === 'contraccolpo'); mondo.hit(a, p, 5, { auto: 1 });
  verifica(`… e ogni ${LAMPI.montagna.presi} colpi presi si accende il Contraccolpo`, !ancora && p.buffs.some((q) => q.id === 'contraccolpo'));
  senzaEffetti(p); mondo.hit(a, p, 5, { grosso: true });
  verifica('… o con uno grosso', p.buffs.some((q) => q.id === 'contraccolpo'));
  p.shield = 0; a.segni = {}; b.segni = {}; mondo.mettiSegni(p, a, 5); usa(p, 'martello_monte', a);
  verifica('… che raddoppia lo scudo', vicino(p.shield, p.maxHp * VIE.montagna.maestria.scudo / 100 * 5 * 2, 3) && !p.buffs.some((q) => q.id === 'contraccolpo'));
  via(p); via_mostri();
}
{
  const p = eroe('pugnali'), a = mostro(0, 1.6), b = mostro(1.5, 1.6);
  a.r = Math.PI; usa(p, 'colpo_rapido', a); const davanti = mondo.segniDi(a, p);
  a.segni = {}; a.r = 0; usa(p, 'colpo_rapido', a);
  verifica('Pugnali: alle spalle due Marchi, e ogni Marchio avvelena', davanti === 1 && mondo.segniDi(a, p) === 2 && a.dots.some((d) => d.sid === 'veleno'));
  combattono(p, b); a.hp = 5; mondo.applyDamage(a, 9, p); passa(p, S.morte.fra + 20);
  verifica('… chi muore marchiato passa il veleno ai vicini', b.dots.some((d) => d.sid === 'veleno'));
  const c = mostro(0, 1.8, 40); p.cds.passo_ombra = adesso + 8000; mondo.mettiSegni(p, c, 3); p.res = 60; p.gcdUntil = 0; mondo.onSkill(p, 'taglio_finale', c.id);
  verifica("… e se l'Esecuzione uccide, Energia e Passo d'Ombra tornano", c.hp <= 0 && p.cds.passo_ombra <= adesso && p.res >= 60);
  via(p); via_mostri();
}
{
  const p = eroe('arco'), a = mostro(0, 12); p.cds.pioggia_frecce = adesso + 9000;
  mondo.accendiLampo(p);
  verifica('Arco: il Fuoco Rapido rende subito pronta la Pioggia di Frecce, e gratis', p.cds.pioggia_frecce <= adesso && mondo.costOf(p, SKILLS.pioggia_frecce) === 0);
  p.gcdUntil = 0; mondo.onSkill(p, 'pioggia_frecce', a.id); passa(p, 1400);
  verifica('… quattro scrosci, quattro Marchi', mondo.segniDi(a, p) === 4 && !p.buffs.some((b) => b.id === 'fuoco_rapido'));
  via(p); via_mostri();
}
{
  const p = eroe('ferro'), a = mostro(0, 1.4);
  usa(p, 'pugno_ferro', a); usa(p, 'pugno_ferro', a); const uguali = mondo.segniDi(a, p);
  a.segni = {}; p.ultimoBase = null; usa(p, 'pugno_ferro', a); usa(p, 'calcio_gru', a); usa(p, 'pugno_ferro', a);
  verifica('Pugno di Ferro: alternando i colpi base le Braci crescono il doppio', uguali === 2 && mondo.segniDi(a, p) === 5);
  via(p); via_mostri();
}
{
  const p = eroe('loto'), a = mostro(0, 5), b = mostro(2, 5);
  mondo.mettiSegni(p, a, 5); mondo.mettiSegni(p, b, 5); p.hp = 100; usa(p, 'vortice_interiore', a); passa(p, 300);
  const cura = p.hp - 100;
  verifica('Loto: ogni Seme che fiorisce cura', vicino(cura, p.maxHp * VIE.loto.maestria.curaSegno / 100 * 10, 12), `${Math.round(cura)} di vita`);
  const c = mostro(1, 4, 5); mondo.mettiSegni(p, c, 4); p.hp = 100; mondo.applyDamage(c, 9, p); passa(p, S.morte.fra + 20);
  verifica('… anche quelli di chi muore', vicino(p.hp - 100, p.maxHp * VIE.loto.maestria.curaSegno / 100 * 4, 8), `${Math.round(p.hp - 100)} di vita`);
  via(p); via_mostri();
}
{
  const p = eroe('tempesta'), a = mostro(0, 9);
  mondo.mettiSegni(p, a, 4); p.crit = 0; Math.random = () => 0.15;          // 15%: critico solo grazie alle Stelle (4 × 4 punti)
  p.msg.length = 0; usa(p, 'dardo_luce', a);
  verifica('Tempesta: le Stelle danno critico ai colpi base', p.fx('hit', (m) => m.sk === 'dardo_luce')[0].c === 1);
  a.segni = {}; mondo.mettiSegni(p, a, 4); p.lampoConta = 0; Math.random = () => 0.999; senzaEffetti(p); a.segni = {};
  mondo.addBuff(p, 'tempesta_imminente'); pronto(p); mondo.onSkill(p, 'dardo_luce', a.id);
  verifica('… con la Tempesta Imminente il Dardo parte subito e appende tre Stelle', !p.casting && mondo.segniDi(a, p) === 3 && !p.buffs.some((b) => b.id === 'tempesta_imminente'));
  via(p); via_mostri();
}
{
  const p = eroe('benedizione'), q = eroe('fulmine'), a = mostro(0, 9), b = mostro(3, 9), c = mostro(-3, 9);
  mondo.parties.set(77, { id: 77, leader: p.id, members: [p.id, q.id] }); p.party = q.party = 77;
  const cura = (n, altri = []) => { senzaEffetti(p); for (const m of [a, b, c]) m.segni = {}; if (n) mondo.mettiSegni(p, a, n); for (const m of altri) mondo.mettiSegni(p, m, 1); q.maxHp = 1e7; q.hp = 10; p.hp = p.maxHp; usa(p, 'tocco_curativo', q); const r = q.hp - 10; passa(p, 500); return r; };
  const zero = cura(0), cinque = cura(5);
  verifica('Benedizione: ogni Petalo sui nemici rende la cura più grande', vicino(cinque / zero, 1 + 5 * SKILLS.tocco_curativo.esplode.pct / 100, 0.02), `×${(cinque / zero).toFixed(2)}`);
  verifica('… i Petali si staccano, tagliano chi li aveva e volano da chi si cura', mondo.segniDi(a, p) === 0 && a.hp < 1e6 && p.fx('segni', (m) => m.verso === q.id && m.boom === 5).length === 1);
  p.hp = 50; p.maxHp = 1e7; const era = p.hp; cura(1, [b, c]);
  verifica('… con tre nemici segnati la cura arriva a tutti', p.fx('sk', (m) => m.sk === 'tocco_curativo').at(-1).ris === 1);
  senzaEffetti(p); p.lampoAt = 0; q.maxHp = 1000; q.hp = 510; mondo.hit(a, q, 80, {});
  verifica('… e quando un compagno scende sotto metà vita si accende la Fonte di Giada', p.buffs.some((x) => x.id === 'fonte_giada') && mondo.costOf(p, SKILLS.tocco_curativo) === 0);
  p.slancio = 3; usa(p, 'tocco_curativo', q); verifica('chi cura non lo fa mai a vuoto', p.slancio >= 3);
  via(p); via(q); via_mostri();
}

console.log('I lampi');
{
  const p = eroe('fulmine'), a = mostro(0, 1.6);
  // quanti colpi ci vogliono in media, e mai un'attesa infinita
  let seme = 7; Math.random = () => { seme = (seme * 16807) % 2147483647; return seme / 2147483647; };
  const attese = []; let conta = 0;
  for (let i = 0; i < 1500; i++) { usa(p, 'squarcio', a); conta++; if (p.buffs.some((b) => b.id === 'scintilla')) { attese.push(conta); conta = 0; senzaEffetti(p); } a.hp = 1e6; }
  const media = attese.reduce((x, y) => x + y, 0) / attese.length;
  verifica('un lampo ogni sei-nove colpi base, e mai più di trenta senza', media > 6 && media < 9.5 && Math.max(...attese) <= 30, `in media ${media.toFixed(1)}, al più ${Math.max(...attese)}`);
  Math.random = () => 0.999;
  mondo.addBuff(p, 'scintilla'); mondo.addBuff(p, 'occasione'); p.slancio = 0; mondo.mettiSegni(p, a, 2); usa(p, 'lama_tuono', a);
  verifica("il lampo si consuma e dà una tacca; l'Occasione resta da parte", !p.buffs.some((b) => b.id === 'scintilla') && p.buffs.some((b) => b.id === 'occasione') && p.slancio >= 2);
  a.segni = {}; p.msg.length = 0; usa(p, 'lama_tuono', a);
  verifica("con l'Occasione il finale vale come con cinque segni: critico sicuro", p.fx('hit', (m) => m.sk === 'lama_tuono')[0].c === 1 && p.fx('sk')[0].mk === 5);
  const giovane = eroe('arco', { liv: 6 }); mondo.accendiLampo(giovane);
  verifica('chi non conosce ancora la tecnica del suo lampo ha un\'Occasione', giovane.buffs.some((b) => b.id === 'occasione'));
  via(p); via(giovane); via_mostri();
}

console.log('Il passo, la coda, chi barcolla');
{
  const p = eroe('fulmine'), a = mostro(0, 1.6), b = mostro(1.4, 1.6); a.aggro.set(p.id, 1); b.aggro.set(p.id, 1);
  p.slancio = 0; mondo.recalc(p); const lento = mondo.gcdMs(p); p.slancio = SLANCIO.max; mondo.recalc(p); const svelto = mondo.gcdMs(p);
  verifica('con lo Slancio il tempo globale si accorcia, ma mai sotto i 700 ms', lento === GCD_MS && svelto < lento * 0.87 && svelto >= 700, `${lento} → ${svelto} ms`);
  pronto(p); p.msg.length = 0; mondo.onSkill(p, 'squarcio', a.id);
  verifica('il gesto va svelto quanto il passo', p.fx('sk')[0].ve > 1.1 && p.fx('hit')[0].ve === p.fx('sk')[0].ve, `×${p.fx('sk')[0].ve}`);
  p.slancio = 0; mondo.recalc(p); pronto(p); p.msg.length = 0;
  const t0 = adesso; mondo.onSkill(p, 'squarcio', a.id); const fine = p.gcdUntil;
  passa(p, 300); mondo.onSkill(p, 'fendente', 0);
  verifica('premere troppo presto non costa niente: si aspetta e si ripreme', !p.coda && p.gcdUntil === fine);
  passa(p, fine - adesso - CODA_MS + 60); mondo.onSkill(p, 'fendente', 0); mondo.onSkill(p, 'squarcio', b.id);
  verifica("nell'ultimo mezzo secondo la tecnica va in coda, e vale l'ultima premuta", p.coda && p.coda.sid === 'squarcio' && p.coda.at === fine);
  passa(p, fine - adesso + 5);
  const partite = p.fx('sk');
  verifica('… e parte da sé appena può', partite.length === 2 && partite[1].sk === 'squarcio' && vicino(adesso - t0, GCD_MS, 10));
  passa(p, 700); mondo.onSkill(p, 'squarcio', b.id); b.hp = 0; b.segni = {};
  passa(p, 500);
  verifica('se il bersaglio cade mentre si aspetta, il colpo va a chi ti sta addosso', p.fx('sk').at(-1).d === a.id);
  // il bersaglio è caduto un istante prima che il server lo sapesse premuto (uno scoppio): a schermo sta ancora in piedi
  senzaEffetti(p); a.segni = {}; pronto(p); p.msg.length = 0; mondo.onSkill(p, 'squarcio', b.id);
  verifica('… anche se era caduto appena prima di premere, e senza dire niente', p.fx('sk').at(-1).d === a.id && !p.msg.some((m) => m.t === 'err'));
  a.segni = {}; mondo.mettiSegni(p, a, 1); p.slancio = 3; pronto(p); p.msg.length = 0; mondo.onSkill(p, 'lama_tuono', b.id);
  verifica('il colpo finale invece non si spreca su chi ha un segno solo', !p.fx('sk').length && p.res === p.rmax && p.slancio === 3 && !p.msg.some((m) => m.t === 'err') && p.msg.some((m) => m.t === 'skfail'));
  const c2 = mostro(-1.4, 1.6); combattono(p, c2); mondo.mettiSegni(p, c2, 4); pronto(p); p.msg.length = 0; mondo.onSkill(p, 'lama_tuono', b.id);
  verifica('… va a chi ne ha di più', p.fx('sk')[0] && p.fx('sk')[0].d === c2.id && p.fx('sk')[0].mk === 4);
  pronto(p); p.msg.length = 0; mondo.onSkill(p, 'squarcio', 0);
  verifica('senza nessun bersaglio invece lo dice', p.msg.some((m) => m.t === 'err') && !p.fx('sk').length);
  mondo.remove(mostri.pop()); a.segni = {};
  {
    const q = eroe('tempesta'), d = mostro(2, 6), e = mostro(-2, 6); combattono(q, d, e); pronto(q); q.msg.length = 0;
    mondo.onSkill(q, 'dardo_luce', d.id); const lancia = !!q.casting; passa(q, 200); d.hp = 0; d.segni = {}; passa(q, 1200);
    verifica('un lancio già cominciato non va perso se il bersaglio cade: passa al vicino', lancia && q.fx('sk').length === 1 && q.fx('sk')[0].d === e.id && !q.msg.some((m) => m.t === 'err'));
    via(q);
  }
  p.slancio = 5; pronto(p); mondo.hit(a, p, 10, { grosso: true });
  verifica('un colpo grosso preso in pieno: si barcolla e lo Slancio se ne va', p.slancio === 0 && p.gcdUntil - adesso === S.barcolla && p.fx('barcolla').length === 1);
  p.barcollaAt = 0; p.slancio = 5; p.gcdUntil = 0; mondo.addBuff(p, 'baluardo'); mondo.hit(a, p, 10, { grosso: true });
  verifica('chi è saldo resta in piedi', p.slancio === 5 && p.gcdUntil === 0);
  via(p); via_mostri();
}

console.log('I lumi');
{
  const p = eroe('fulmine'); p.hp = p.maxHp * 0.3; p.res = 0;
  Math.random = () => 0.01;                                    // esce sempre, ed è di vita
  const m = mostro(0, 8, 10); m.aggro.set(p.id, 1); p.msg.length = 0; mondo.applyDamage(m, 99, p);
  const nato = p.fx('lume', (q) => !q.preso)[0], vita = p.hp;
  passa(p, S.lumi.dopo + 200);
  verifica('da chi cade esce un lume, e resta lì finché non ci si passa vicino', nato && nato.v === 1 && p.lumi.length === 1 && p.hp === vita);
  p.x = m.x; p.z = m.z - 2; passa(p, 20);
  verifica(`passandoci vicino si raccoglie: ${S.lumi.vita}% della vita`, !p.lumi.length && vicino(p.hp - vita, p.maxHp * S.lumi.vita / 100, 3) && p.fx('lume', (q) => q.preso).length === 1);
  const el = mostro(0, 8, 1500); el.aggro.set(p.id, 1); p.msg.length = 0; p.x = QUI.x; p.z = QUI.z; mondo.applyDamage(el, 9999, p);
  verifica("un'élite ne lascia due", p.fx('lume').length === S.lumi.elite);
  passa(p, S.lumi.dur * 1000 + 100);
  verifica('dopo un poco si spengono', !p.lumi.length);
  via(p); via_mostri();
}
Date.now = veraOra; Math.random = veroCaso; globalThis.setTimeout = veraSveglia;

// ------------------------------------------------------------------ col server vero
console.log('Col server vero');
const DBF = path.join(cartella, 'db.json');
{
  const db = new DB(DBF);
  for (const u of ['segni1', 'segni2', 'segni3']) {
    db.createAccount(u, 'prova');
    const c = newCharacter(u, 'lama', 'fenice');
    c.lvl = 30; c.via = 'fulmine'; c.equip.weapon = makeEquip(armaDi('sword', 30)); c.equip.weapon.b = [];
    db.createChar(u, c);
  }
  db.save();
}
const server = spawn('node', ['server/index.js'], { cwd: RADICE, env: { ...process.env, PORT: String(PORTA), DB_FILE: DBF, GM_ACCOUNTS: 'segni1,segni2,segni3' }, stdio: ['ignore', 'pipe', 'pipe'] });
await new Promise((ok, no) => {
  let errori = '';
  server.stderr.on('data', (d) => { errori += d; });
  server.stdout.on('data', (d) => { if (String(d).includes('server avviato')) ok(); });
  server.on('exit', () => no(new Error('il server non parte ' + errori)));
}).catch((e) => { console.error(e.message); process.exit(1); });

class Cliente {
  constructor(user, dx, linea) { this.user = user; this.dx = dx; this.linea = linea; this.log = []; this.mob = new Map(); }
  async entra() {
    this.ws = new WebSocket(`ws://127.0.0.1:${PORTA}/ws`);
    this.ws.on('message', (d) => { const m = JSON.parse(d); if (this.linea) setTimeout(() => this.ricevi(m), this.linea); else this.ricevi(m); });
    await new Promise((r, n) => { this.ws.once('open', r); this.ws.once('error', n); });
    this.manda({ t: 'login', user: this.user, pass: 'prova' });
    const ch = await this.finche(() => this.personaggi);
    this.manda({ t: 'play', id: ch[0].id });
    await this.finche(() => this.id && this.me);
    this.chat(`/tp ${-228 + this.dx} -228`);
    await attesaMs(500);
    this.chat('/spawn fantoccio 1 0.05');
    this.bersaglio = await this.finche(() => [...this.mob.values()].find((e) => e.ty === 'fantoccio' && Math.hypot(e.x + 228 - this.dx, e.z + 228) < 3));
    await attesaMs(200);
  }
  ricevi(m) {
    m.q = performance.now();
    if (m.t === 'chars') this.personaggi = m.list;
    if (m.t === 'enter') this.id = m.id;
    if (m.t === 'me') this.me = m;
    if (m.t === 'v') { for (const e of m.a) this.mob.set(e.id, e); for (const id of m.r) this.mob.delete(id); }
    if (m.t === 'fx' && m.k === 'sk' && m.s === this.id) this.log.push(m);
    if (m.t === 'cd' && m.gcd) this.fine = m.q + m.gcd;
  }
  manda(o) { const s = JSON.stringify(o); if (this.linea) setTimeout(() => this.ws.send(s), this.linea); else this.ws.send(s); }
  chat(m) { this.manda({ t: 'chat', m }); }
  async finche(f, ms = 8000) {
    const fine = performance.now() + ms;
    for (;;) { const v = f(); if (v) return v; if (performance.now() > fine) throw new Error(`${this.user}: attesa scaduta`); await attesaMs(5); }
  }
}
try {
  const pronta = new Cliente('segni1', -30, 0), lenta = new Cliente('segni2', 0, 90), pesta = new Cliente('segni3', 30, 0);
  await Promise.all([pronta, lenta, pesta].map((c) => c.entra()));
  for (const c of [pronta, lenta, pesta]) { c.chat('/immortale'); c.log.length = 0; }
  await attesaMs(400);
  const fino = performance.now() + 9500;
  // due tengono premuto il tasto come fa il client (lo rimanda 320 ms prima che il tempo globale finisca), uno lo pesta venti volte al secondo
  const tiene = async (c) => { while (performance.now() < fino) { if (!(c.fine > performance.now() + 320) && !(c.mandato > performance.now() - 250)) { c.mandato = performance.now(); c.manda({ t: 'skill', s: 'squarcio', id: c.bersaglio.id }); } await attesaMs(4); } };
  const batte = async (c) => { while (performance.now() < fino) { c.manda({ t: 'skill', s: 'squarcio', id: c.bersaglio.id }); await attesaMs(50); } };
  await Promise.all([tiene(pronta), tiene(lenta), batte(pesta)]);
  await attesaMs(500);
  const passo = (c) => { const l = c.log.map((m) => m.q), d = l.slice(1).map((q, i) => q - l[i]); return { n: l.length, medio: (l.at(-1) - l[0]) / (l.length - 1), massimo: Math.max(...d) }; };
  const [a, b, c] = [pronta, lenta, pesta].map(passo);
  verifica('col tasto tenuto premuto non si perde un istante', a.n >= 9 && vicino(a.medio, GCD_MS, 14) && a.massimo < GCD_MS + 60, `una ogni ${a.medio.toFixed(0)} ms`);
  verifica('anche con 180 ms di linea', b.n >= 9 && vicino(b.medio, GCD_MS, 20), `una ogni ${b.medio.toFixed(0)} ms`);
  verifica('pestare i tasti non rende di più e non costa niente', vicino(c.medio, GCD_MS, 14), `una ogni ${c.medio.toFixed(0)} ms`);
} catch (e) { verifica('la prova col server arriva in fondo', false, e.message); }

server.removeAllListeners('exit');
server.kill('SIGTERM');
await attesaMs(300);
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

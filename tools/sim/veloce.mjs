// Quanto fa male ogni Via, in pochi secondi: il mondo del server gira in questo stesso processo con un orologio finto, e i bot giocano come in
// simula.mjs (stesse rotazioni, tools/sim/rotazioni.mjs). Per tarare in fretta; prima di chiudere si rifanno i conti con simula.mjs e farming.mjs, che
// passano dalla rete vera.
//   boss     un bersaglio che non si muove e in un minuto passa da tutta la vita a niente (conta per chi vive di nemici feriti)
//   branco   cinque nemici che si difendono: caduti tutti, ne arrivano altri cinque. Danni utili al secondo, vita persa, cure
//   legami   i branchi veri di una Prova che hanno chi li tiene insieme (LEGAMI, shared/prove.js), uno dopo l'altro, da soli: quanto ci mette e quanto
//            subisce chi abbatte lui per primo (e interrompe) contro chi colpisce il più vicino. --prova cripta|forgia|giardino
// Uso: node tools/sim/veloce.mjs [--livello 45] [--modo boss|branco|tutti|legami] [--vie a,b] [--ripeti 6] [--secondi 60] [--dettagli]
//      --pezzi id,id li indossa (i pezzi unici: shared/unici.js; le armi solo a chi le sa usare) · --spenti: gli stessi pezzi, coi poteri che tacciono
//      --mano buona|media|scarsa quanto è bravo il bot (rotazioni.mjs, conMano) · --anima id|muta gli mette in mano un'arma leggendaria con quell'anima, o senza (note/anime.md)
//      --radice DIR misura un'altra copia del gioco · --rotazioni FILE con rotazioni sue (per confrontarsi con una versione di prima)
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url)), A = process.argv.slice(2);
const arg = (n, d) => { const i = A.indexOf('--' + n); return i < 0 ? d : A[i + 1]; };
const RADICE = path.resolve(arg('radice', path.join(QUI, '../..')));
const prendi = (f) => import(pathToFileURL(path.resolve(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const D = await prendi('shared/data.js');
const { ROTAZIONI, conMano } = await import(pathToFileURL(path.resolve(arg('rotazioni', path.join(QUI, 'rotazioni.mjs')))).href);
const L = +arg('livello', 45), T = +arg('secondi', 60), N = +arg('ripeti', 6), MODI = arg('modo', 'tutti') === 'tutti' ? ['boss', 'branco'] : [arg('modo')];
const VIE = arg('vie', Object.keys(D.VIE).join(',')).split(',');
const { SKILLS, BUFFS, CLASSES, ITEMS } = D;
const BERSAGLIATE = ['strike', 'aoe_target', 'debuff', 'taunt', 'cavalca'];
const [X, Z] = [-228, -228];

let adesso = Date.now(), sorte = 1;
Date.now = () => adesso;
Math.random = () => { sorte = (sorte * 1103515245 + 12345) % 2147483648; return sorte / 2147483648; };
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-veloce-'));
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 0, drop: 0, tael: 0 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
mondo.initNpcs = mondo.initSpawns = () => {};
for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e);
mondo.spawners.length = 0; mondo.tickBranchi = () => {};
const fx = mondo.fx.bind(mondo);
if (A.includes('--spenti')) mondo.haPotere = () => false;
let conta = null;
mondo.fx = (e, m) => { if (conta) conta(m); return fx(e, m); };

function nasce(via) {
  const cls = D.VIE[via].cls, c = CLASSES[cls], R = ROTAZIONI[via], ch = newCharacter('B' + via, cls, 'fenice');
  Object.assign(ch, { id: 5000 + sorte % 1e6, lvl: L, via, x: X, z: Z });
  const arma = Object.entries(ITEMS).filter(([, it]) => it.type === 'weapon' && it.wt === R.arma && it.lvl <= L && !it.boss).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];
  ch.equip.weapon = { id: arma, n: 1, up: 0, r: 0, b: [], s: [], fs: 0 };
  for (const k of ['body', 'head', 'feet']) {
    const pz = Object.entries(ITEMS).filter(([, it]) => it.type === k && it.lvl <= L && !it.boss).sort((a, b) => b[1].lvl - a[1].lvl)[0];
    ch.equip[k] = pz ? { id: pz[0], n: 1, up: 0, r: 0, b: [], s: [], fs: 0 } : null;
  }
  for (const id of (arg('pezzi', '') || '').split(',').filter((q) => q && (!ITEMS[q].wt || ITEMS[q].wt === R.arma))) ch.equip[ITEMS[id].type] = { id, n: 1, up: 0, r: 0, b: [], s: [], fs: 0 };
  const prim = c.primary === 'dex' ? 'dex' : c.primary === 'int' ? 'int' : 'str', quota = R.vitalita ?? 1 / 3;
  for (let i = 0, vit = 0; i < (L - 1) * 3; i++) {
    const inVit = (vit + 1) / (i + 1) <= quota + 1e-9;
    if (inVit) vit++;
    let k = inVit ? 'vit' : prim;
    if (ch.stats[k] >= D.STAT_MAX) k = k === 'vit' ? prim : 'vit';
    if (ch.stats[k] >= D.STAT_MAX) k = ['dex', 'str', 'int'].find((x) => ch.stats[x] < D.STAT_MAX);
    ch.stats[k]++;
  }
  const mie = Object.values(SKILLS).filter((s) => s.cls === cls && !s.mount && (!s.via || s.via === via) && !(s.finoVia && s.resta !== via) && s.lvl <= L && (s.ruolo || s.sup));
  for (const s of mie) ch.skills[D.radiceDi ? D.radiceDi(s.id) : s.id] = Math.min(10, 1 + Math.floor((L - 1) / mie.length));
  const p = mondo.addPlayer({ send() {} }, ch);
  p.riparoFino = 0; p.immortale = true;
  const an = arg('anima', '');          // con «muta» la stessa arma leggendaria, che tace: è il paragone giusto
  if (an) { ch.equip.weapon.r = 4; if (an === 'muta') delete ch.equip.weapon.an; else ch.equip.weapon.an = an; mondo.recalc(p); }
  return p;
}

function vede(p, primo, t) {
  const bl = (id) => { const b = p.buffs.find((q) => q.id === id); return b ? b.until - t : 0; };
  const vivi = [...mondo.ents.values()].filter((e) => e.kind === 'mob' && e.hp > 0), vicino = (e, m) => Math.hypot(e.x - p.x, e.z - p.z) <= m;
  const ferito = (e) => e.dots.some((d) => d.src === p.id && d.sid === 'ferita'), soglia = bl('luna_rossa') ? 50 : 30, maturo = (e) => e.hp / e.maxHp * 100 <= soglia;
  const segnati = vivi.filter((e) => mondo.marchiDi(e, p));
  return {
    sup: (Object.values(SKILLS).find((s) => s.sup && s.cls === p.cls && (!s.via || s.via === p.ch.via)) || {}).id, risv: (Object.values(SKILLS).find((s) => s.risveglio && s.cls === p.cls && (!s.via || s.via === p.ch.via)) || {}).id,
    pts: p.pts, res: p.res, rmax: p.rmax, vita: p.hp / p.maxHp, multi: vivi.length >= 3, quanti: vivi.filter((e) => vicino(e, 5.9)).length, par: {}, ultimoBase: p.ultimoBase,
    b: bl, sa: (id) => mondo.lvlOf(p, id) > 0, eta: () => Infinity,
    ok: (id) => { const sk = SKILLS[id]; return !!sk && mondo.lvlOf(p, id) > 0 && (p.cds[id] || 0) <= t && !mondo.checkSkill(p, sk, 1, BERSAGLIATE.includes(sk.type) ? primo.id : 0).err; },
    marchi: mondo.marchiDi(primo, p), legato: !!mondo.marchiDi(primo, p), maturo: maturo(primo), ferito: ferito(primo), lungo: !!(primo.d.boss || primo.d.dummy),
    carichi: segnati.filter((e) => vicino(e, 14)).length, fili: segnati.length, maturi: vivi.filter((e) => vicino(e, 6) && maturo(e)).length, feriti: vivi.filter((e) => ferito(e) && vicino(e, 14)).length,
    frecce: mondo.frecceFuori ? mondo.frecceFuori(p) : 0, servi: p.servi ? (p.servi.lista || []).length : 0, giu: p.hp / p.maxHp, gruppo: false, anima: arg('anima', ''),
  };
}

const MANO = arg('mano', 'buona');
function prova(via, modo) {
  for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e);
  const p = nasce(via), R = { ...ROTAZIONI[via], gcd: conMano ? conMano(via, MANO) : ROTAZIONI[via].gcd }, m = { utili: 0, totale: 0, per: {}, usi: {}, subiti: 0, minVita: 1, morti: 0, uccisi: 0, ondate: 0, sommaVita: 0, giri: 0, cure: 0 };
  const boss = modo === 'boss', VITA = Math.round(60 * L * (1 + L / 60)), ATK = Math.round(20 + L * 5.2);
  const arriva = () => {
    m.ondate++;
    for (let i = 0; i < 5; i++) {
      const a = i / 5 * 6.283, e = mondo.spawnMob('predone', X + Math.cos(a) * 5, Z + Math.sin(a) * 5, null, true);
      Object.assign(e, { maxHp: VITA, hp: VITA, def: Math.round(L * 0.9), lvl: L, atk: ATK, chiamato: true, target: p.id }); e.aggro.set(p.id, 1);
      e.d = { ...e.d, atk: ATK };
    }
  };
  let primo = null;
  if (boss) { primo = mondo.spawnMob('fantoccio', X, Z + R.distanza, null, true); primo.maxHp = 1e8; primo.hp = 1e8; primo.r = Math.PI; } else arriva();
  conta = (q) => {
    if (q.k === 'hit') {
      if (q.s === p.id) { m.per[q.sk] = (m.per[q.sk] || 0) + q.v; m.totale += q.v; } else if (q.d === p.id) m.subiti += q.v;
    } else if (q.k === 'heal' && q.d === p.id) m.cure += q.v;
    else if (q.k === 'die') m.uccisi++;
  };
  const t0 = adesso, casa = { x: p.x, z: p.z };
  let auraT = 0;
  while (adesso - t0 < T * 1000) {
    adesso += 50;
    mondo.tick(0.05, adesso);
    if (boss) { primo.hp = primo.maxHp * Math.max(0.02, 1 - (adesso - t0) / (T * 1000)); primo.squil = false; primo.post = primo.postMax; primo.squilUntil = 0; } else {
      const vivi = [...mondo.ents.values()].filter((e) => e.kind === 'mob' && e.hp > 0);
      if (!vivi.length) { for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e); arriva(); }
      if (!primo || primo.hp <= 0 || !mondo.ents.has(primo.id)) primo = [...mondo.ents.values()].filter((e) => e.kind === 'mob' && e.hp > 0).sort((a, b) => Math.hypot(a.x - p.x, a.z - p.z) - Math.hypot(b.x - p.x, b.z - p.z))[0];
      // chi combatte da vicino va dal bersaglio, chi combatte da lontano indietreggia piano
      const d = Math.hypot(primo.x - p.x, primo.z - p.z), passo = 7 * 0.05;
      if (R.distanza < 3 && d > R.distanza + 0.8) { p.x += (primo.x - p.x) / d * Math.min(passo, d); p.z += (primo.z - p.z) / d * Math.min(passo, d); }
    }
    if (boss && Math.hypot(p.x - casa.x, p.z - casa.z) > 0.5) { p.x = casa.x; p.z = casa.z; }
    m.giri++; m.pieno = (m.pieno || 0) + (p.slancio >= 5 ? 1 : 0); m.sommaVita += p.hp / p.maxHp; m.minVita = Math.min(m.minVita, p.hp / p.maxHp);
    if (p.hp <= 1.5) { m.morti++; p.hp = p.maxHp * 0.6; }
    const S = vede(p, primo, adesso);
    if (!p.casting && adesso >= p.nextAttack) mondo.onAttack(p, primo.id);
    const usa = (id) => { const sk = SKILLS[id], prima = p.cds[id], g = p.gcdUntil; mondo.onSkill(p, id, BERSAGLIATE.includes(sk.type) ? primo.id : sk.type === 'heal_target' || sk.type === 'shield' ? 0 : 0); if (p.cds[id] !== prima || p.gcdUntil !== g) m.usi[id] = (m.usi[id] || 0) + 1; };
    for (const [id, cond] of Object.entries({ ...R.fuori, ...(S.risv ? { [S.risv]: () => true } : {}) })) {
      if (!S.ok(id) || !cond(S) || p.casting) continue;
      if (SKILLS[id].aura) { if (p.aura || adesso < auraT) continue; auraT = adesso + 3000; }
      usa(id);
    }
    if (primo.hp > 0 && !p.casting && adesso >= p.gcdUntil) { const id = R.gcd(vede(p, primo, adesso)); if (id && S.ok(id)) usa(id); }
  }
  conta = null;
  m.utili = boss ? m.totale : m.uccisi * VITA + [...mondo.ents.values()].filter((e) => e.kind === 'mob' && e.hp > 0).reduce((a, e) => a + e.maxHp - e.hp, 0);
  mondo.removePlayer(p);
  return m;
}

// Un giro dei branchi con un legame. Torna { tempo, subiti, vita minima } sommati sui branchi.
async function giroLegami(via, quale, attento) {
  const { LEGAMI } = await prendi('shared/prove.js'), p = nasce(via), R = ROTAZIONI[via], ch = p.ch, m = { t: 0, subiti: 0, min: 1, lunghi: 0, rialzati: 0 };
  p.piantaForzata = 0; ch.inv[ch.inv.findIndex((q) => !q)] = { id: 'sigillo_prova', n: 1, kl: +arg('sigillo', 2) };
  mondo.openTrial(p, { x: p.x, z: p.z }, quale);
  const inst = mondo.instances.get(p.inst), spezza = Object.values(SKILLS).find((s) => s.interrupt && s.cls === p.cls && !s.via);
  conta = (q) => { if (q.k === 'hit' && q.d === p.id) m.subiti += q.v; };
  for (const b of inst.dg.packs.filter((q) => q.mobs.some((ty) => LEGAMI[ty]) && q.mobs.some((ty) => !LEGAMI[ty]))) {
    const suoi = () => [...inst.mobs].map((id) => mondo.ents.get(id)).filter((e) => e && e.pk === b.id && e.hp > 0), t0 = adesso;
    Object.assign(p, { x: inst.ox + b.x, z: inst.oz + b.z - Math.min(4, R.distanza), hp: p.maxHp, res: p.rmax, cds: {}, gcdUntil: 0 });
    for (const e of suoi()) { e.aggro.set(p.id, 1); e.target = p.id; e.chiamato = true; }
    let primo = null;
    while (suoi().length && adesso - t0 < 120000) {
      adesso += 50; mondo.tick(0.05, adesso);
      const vivi = suoi().sort((a, c) => Math.hypot(a.x - p.x, a.z - p.z) - Math.hypot(c.x - p.x, c.z - p.z));
      if (!vivi.length) break;
      const capo = vivi.find((e) => LEGAMI[e.type]);
      if (attento && capo) { if (!primo || !LEGAMI[primo.type] || primo.hp <= 0) primo = capo; } else if (!primo || primo.hp <= 0 || !mondo.ents.has(primo.id)) primo = vivi[0];
      const d = Math.hypot(primo.x - p.x, primo.z - p.z);
      if (R.distanza < 3 && d > R.distanza + 0.8) { p.x += (primo.x - p.x) / d * Math.min(0.35, d); p.z += (primo.z - p.z) / d * Math.min(0.35, d); }
      m.min = Math.min(m.min, p.hp / p.maxHp); if (p.hp <= 1.5) p.hp = p.maxHp * 0.6;
      if (!p.casting && adesso >= p.nextAttack) mondo.onAttack(p, primo.id);
      const spegne = attento && spezza && vivi.find((e) => e.cast && e.cast.def && e.cast.def.riaccende);
      if (spegne && (p.cds[spezza.id] || 0) <= adesso) mondo.onSkill(p, spezza.id, spegne.id);
      const S = vede(p, primo, adesso), usa = (id) => { const sk = SKILLS[id]; mondo.onSkill(p, id, BERSAGLIATE.includes(sk.type) ? primo.id : sk.type === 'heal_target' || sk.type === 'shield' ? p.id : 0); };
      for (const [id, cond] of Object.entries({ ...R.fuori, ...(S.risv ? { [S.risv]: () => true } : {}) })) if (S.ok(id) && cond(S) && !p.casting && !(SKILLS[id].aura && p.aura)) usa(id);
      if (primo.hp > 0 && !p.casting && adesso >= p.gcdUntil) { const id = R.gcd(vede(p, primo, adesso)); if (id && S.ok(id)) usa(id); }
    }
    m.t += (adesso - t0) / 1000; m.rialzati += (inst.legami.get(b.id) || { compagni: [] }).compagni.filter((e) => e.riacceso).length; if (suoi().length) m.lunghi++;
  }
  conta = null; mondo.leaveTrial(p); mondo.removePlayer(p);
  return m;
}
if (MODI[0] === 'legami') {
  const quale = arg('prova', 'cripta'), media = (l, k) => l.reduce((a, q) => a + q[k], 0) / l.length;
  console.log(`Branchi con un legame, ${quale}, livello ${L}, ${N} giri: secondi e danni subiti di chi abbatte per primo chi lega → di chi colpisce il più vicino`);
  const tutti = [[], []];
  for (const via of VIE) {
    const r = [[], []];
    for (let i = 0; i < N; i++) for (const a of [1, 0]) r[1 - a].push(await giroLegami(via, quale, !!a));
    r.forEach((l, i) => tutti[i].push(...l));
    console.log(`${via.padEnd(10)} ${media(r[0], 't').toFixed(0).padStart(4)} s → ${media(r[1], 't').toFixed(0).padStart(4)} s (${((media(r[1], 't') / media(r[0], 't') - 1) * 100).toFixed(0)}%)   subiti ${Math.round(media(r[0], 'subiti'))} → ${Math.round(media(r[1], 'subiti'))} (${((media(r[1], 'subiti') / media(r[0], 'subiti') - 1) * 100).toFixed(0)}%)   vita minima ${(media(r[0], 'min') * 100).toFixed(0)}% → ${(media(r[1], 'min') * 100).toFixed(0)}%${quale === 'giardino' ? `   rialzati ${media(r[0], 'rialzati').toFixed(1)} → ${media(r[1], 'rialzati').toFixed(1)}` : ''}${r.flat().some((q) => q.lunghi) ? '   (qualcuno non finito in due minuti)' : ''}`);
  }
  console.log(`tutte (${quale})  tempo ${((media(tutti[1], 't') / media(tutti[0], 't') - 1) * 100).toFixed(0)}%   subiti ${((media(tutti[1], 'subiti') / media(tutti[0], 'subiti') - 1) * 100).toFixed(0)}%`);
  fs.rmSync(cartella, { recursive: true, force: true });
  process.exit(0);
}

const num = (v) => Math.round(v).toLocaleString('it-IT');
for (const modo of MODI) {
  console.log(`\n${modo === 'boss' ? 'Un boss che in un minuto cade' : 'Branchi di cinque, uno dopo l\'altro'} — livello ${L}, ${N} prove da ${T} s`);
  for (const via of VIE) {
    const r = Array.from({ length: N }, () => prova(via, modo)), md = (f) => r.reduce((a, x) => a + f(x), 0) / N;
    const dps = md((x) => x.utili) / T, tot = md((x) => x.totale);
    const per = {}; for (const x of r) for (const [k, v] of Object.entries(x.per)) per[k] = (per[k] || 0) + v / N;
    const usi = {}; for (const x of r) for (const [k, v] of Object.entries(x.usi)) usi[k] = (usi[k] || 0) + v / N;
    const righe = Object.entries(per).sort((a, b) => b[1] - a[1]).map(([k, v]) => `${k} ${(v / tot * 100).toFixed(0)}%${usi[k] ? '×' + usi[k].toFixed(0) : ''}`);
    console.log(`${via.padEnd(10)} ${num(dps).padStart(7)}/s   subiti ${num(md((x) => x.subiti) / T).padStart(4)}/s   vita media ${(md((x) => x.sommaVita / x.giri) * 100).toFixed(0).padStart(3)}%  minima ${(Math.min(...r.map((x) => x.minVita)) * 100).toFixed(0).padStart(3)}%  a terra ${md((x) => x.morti).toFixed(1)}${modo === 'branco' ? `   uccisi ${md((x) => x.uccisi).toFixed(0)}` : ''}   di corsa ${(md((x) => (x.pieno || 0) / x.giri) * 100).toFixed(0).padStart(3)}%`);
    if (A.includes('--dettagli')) console.log('           ' + righe.join(' · ') + '\n           ' + Object.entries(usi).filter(([k]) => !per[k]).map(([k, v]) => `${k}×${v.toFixed(0)}`).join(' · '));
  }
}
fs.rmSync(cartella, { recursive: true, force: true });
process.exit(0);

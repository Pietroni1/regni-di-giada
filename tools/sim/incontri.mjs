// Gli incontri (shared/incontri.js) giocati dai bot, uno per Via, al livello della loro missione: riescono? quanto durano, e quanto si rischia? Il mondo gira in questo processo con un orologio finto.
//   node tools/sim/incontri.mjs [--mano buona|media|scarsa] [--quali fuoco,secondo] [--vie messe] [--ripeti 3] [--indietro 2: livelli sotto la missione]
// I bot vanno prima da chi soffia sul fuoco e da chi tira i fili, corrono fra i bracieri senza fermarsi, non bevono pozioni e non escono dalle zone a terra: una persona sveglia fa meglio.
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url)), RADICE = path.join(QUI, '../..'), A = process.argv.slice(2);
const arg = (n, d) => { const i = A.indexOf('--' + n); return i < 0 ? d : A[i + 1]; };
const prendi = (f) => import(pathToFileURL(path.resolve(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const D = await prendi('shared/data.js');
const { datiDi, contando, postoIncontro, doveSiTocca, postoSoldato, postoCespo, postoCanna } = await prendi('shared/incontri.js');
const { MAPPE } = await prendi('shared/mappe.js');
const { ROTAZIONI, conMano } = await import(pathToFileURL(path.join(QUI, 'rotazioni.mjs')).href);
const { occhiDi, BERSAGLIATE } = await import(pathToFileURL(path.join(QUI, 'occhi.mjs')).href);
const { SKILLS, CLASSES, ITEMS, CATENA } = D;
const MANO = arg('mano', 'media'), N = +arg('ripeti', 3), INDIETRO = +arg('indietro', 0), CORRE = 6.2;
const CAPISCE = { buona: 0.95, media: 0.75, scarsa: 0.45 }[MANO] ?? 0.75, RIFLESSI = { buona: 300, media: 550, scarsa: 850 }[MANO] ?? 550;          // nella Selva: quante volte si capisce chi è quello giusto, e in quanto
let adesso = Date.now(), sorte = 7;
Date.now = () => adesso;
Math.random = () => { sorte = (sorte * 1103515245 + 12345) % 2147483648; return sorte / 2147483648; };
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-incontri-'));
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 0, drop: 0, tael: 0 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e);
mondo.spawners = [];
const vede = occhiDi(mondo, SKILLS, () => '');
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);

function nasce(via, L) {
  const cls = D.VIE[via].cls, c = CLASSES[cls], R = ROTAZIONI[via], ch = newCharacter('B' + via, cls, 'fenice');
  Object.assign(ch, { id: 5000 + sorte % 1e6, lvl: L, via });
  const pezzo = (f) => Object.entries(ITEMS).filter(([, it]) => f(it) && it.lvl <= L - 4 && !it.boss).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];          // addosso i pezzi di una decina di livelli fa, +5: come chi gioca
  ch.equip.weapon = { id: pezzo((it) => it.type === 'weapon' && it.wt === R.arma), n: 1, up: 5, r: 1, b: [], s: [], fs: 0 };
  for (const k of ['body', 'head', 'feet']) ch.equip[k] = { id: pezzo((it) => it.type === k), n: 1, up: 5, r: 1, b: [], s: [], fs: 0 };
  const prim = c.primary === 'dex' ? 'dex' : c.primary === 'int' ? 'int' : 'str', quota = R.vitalita ?? 1 / 3;
  for (let i = 0, vit = 0; i < (L - 1) * 3; i++) {
    let k = (vit + 1) / (i + 1) <= quota + 1e-9 ? 'vit' : prim;
    if (ch.stats[k] >= D.STAT_MAX) k = ['vit', prim, 'dex', 'str', 'int'].find((x) => ch.stats[x] < D.STAT_MAX);
    if (k === 'vit') vit++;
    ch.stats[k]++;
  }
  const mie = Object.values(SKILLS).filter((s) => s.cls === cls && !s.mount && (!s.via || s.via === via) && !(s.finoVia && s.resta !== via) && s.lvl <= L && (s.ruolo || s.sup));
  for (const s of mie) ch.skills[D.radiceDi(s.id)] = Math.min(10, 1 + Math.floor((L - 1) / mie.length));
  const p = mondo.addPlayer({ send() {} }, ch);
  p.riparoFino = 0; p.immortale = true; p.gm = true;
  return p;
}
function agisce(p, primo, R) {
  const S = vede(p, primo, adesso);
  if (!p.casting && adesso >= p.nextAttack) mondo.onAttack(p, primo.id);
  const usa = (id) => mondo.onSkill(p, id, BERSAGLIATE.includes(SKILLS[id].type) ? primo.id : 0);
  for (const [id, cond] of Object.entries({ ...R.fuori, ...(S.risv ? { [S.risv]: () => true } : {}) })) if (S.ok(id) && cond(S) && !p.casting && !SKILLS[id].aura) usa(id);
  if (primo.hp > 0 && !p.casting && adesso >= p.gcdUntil) { const id = R.gcd(vede(p, primo, adesso)); if (id && S.ok(id)) usa(id); }
}
const verso = (p, q, fin = 0, corre = CORRE) => { const d = dist(p, q), s = Math.min(corre * (p.slowUntil > adesso ? 0.5 : 1) * 0.05, Math.max(0, d - fin)); if (d > 1e-6) { p.r = Math.atan2(q.x - p.x, q.z - p.z); p.x += (q.x - p.x) / d * s; p.z += (q.z - p.z) / d * s; } };

function gioca(via, id) {
  for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e);
  const I0 = datiDi(id, 'fenice'), L = CATENA.find((m) => m.id === I0.mis).liv - INDIETRO, p = nasce(via, L), R = { ...ROTAZIONI[via], gcd: conMano ? conMano(via, MANO) : ROTAZIONI[via].gcd };
  mondo.command(p, `/missione ${I0.mis}`);
  const c = doveSiTocca(I0), t0 = adesso, m = { t: 0, prove: 0, min: 1, giu: 0, preso: 0 };
  Object.assign(p, id === 'bracieri' ? postoIncontro(I0, 0, -108) : id === 'voce' ? { x: c.x + 24, z: c.z } : id === 'facce' ? postoIncontro(I0, 0, -6) : c);
  let prima = p.hp;
  while (adesso - t0 < 300000 && mondo.incontroAperto(p, id)) {
    adesso += 50;
    let I = mondo.incontroDi(p, id);
    if (!I && I0.tocca) { Object.assign(p, id === 'fila' ? p : c); mondo.handle(p, { t: 'incontro', id, a: 'tocca' }); I = mondo.incontroDi(p, id); m.prove++; }
    const vivi = I ? mondo.vivi(I) : [], conto = (q) => (q.inc && q.inc.fa && !q.aggro.size ? -20 : 0) + dist(q, id === 'fuoco' ? c : p);
    let primo = vivi.slice().sort((a, b) => conto(a) - conto(b))[0];
    if (id === 'bracieri') { const k = I ? I.fino.findIndex((f) => !f) : 0; verso(p, postoIncontro(I0, ...I0.punti[Math.max(0, k)])); primo = null; }
    if (id === 'orme' && (!I || !I.preda)) { verso(p, postoIncontro(I0, ...I0.strada[I ? I.k : 0])); primo = null; }
    if (id === 'ritardatario' && I && !primo) verso(p, mondo.postoDi(I), 2);
    if (id === 'fiamma' && I && !primo) verso(p, postoIncontro(I0, ...I0.fine));
    // --- la Selva: si va da chi si crede quello giusto (una volta su tante ci si sbaglia); prima, chi è già addosso
    if (id === 'richiami' && I && I.chiamano && !primo) {
      if (m.giro !== I.chiamano) { m.giro = I.chiamano; m.da = adesso + 2600 + RIFLESSI; const f = I.chiamano.filter((q) => !q.vero); m.scelto = Math.random() < CAPISCE ? I.chiamano.find((q) => q.vero) : f[Math.floor(Math.random() * f.length)]; }
      if (m.scelto.via) m.scelto = I.chiamano.find((q) => q.vero);
      if (adesso > m.da) verso(p, m.scelto);
    } else if (id === 'richiami' && I && !primo) verso(p, c, 1);
    if (id === 'quattro' && I && !I.m) {
      if (I.posti && I.detti === 3) { if (m.giro !== I.posti) { m.giro = I.posti; m.da = adesso + RIFLESSI; m.scelto = Math.random() < CAPISCE ? postoCespo(I0, I.posti[3]) : null; } if (m.scelto && adesso > m.da) verso(p, m.scelto); } else verso(p, postoIncontro(I0));
    }
    if (id === 'voce') {
      const k = I ? I.k : 0, centro = postoIncontro(I0, ...I0.strada[k]);
      if (!primo) {
        const chiave = I ? `${k}|${I.rotte.size}` : '';
        if (I && I.parlato && m.giro !== chiave) { m.giro = chiave; m.da = adesso + RIFLESSI; const l = [0, 1, 2, 3, 4].filter((i) => i !== I.vero && !I.rotte.has(i)); m.scelto = Math.random() < CAPISCE || !l.length ? I.vero : l[Math.floor(Math.random() * l.length)]; }
        if (I && I.parlato && adesso > m.da && dist(p, centro) < 12) verso(p, postoCanna(I0, k, m.scelto)); else if (dist(p, centro) > 3) verso(p, centro);
      }
    }
    // --- prima del 30, di corsa (otto metri al secondo, il passo vero)
    if (id === 'facce' && !(I && I.mischia)) {          // uno spaventapasseri alla volta: ci si va, lo si gira, si aspetta la raffica. Chi non ha capito non aspetta
      primo = null;
      const k = I ? I.pali.findIndex((q, i) => q !== 2 && i >= (m.k || 0)) : 0;
      if (!I || k < 0) verso(p, postoIncontro(I0, 0, I ? I0.sotto + 2 : 2), 0, 8);
      else {
        const q = postoIncontro(I0, I0.pali[k][0], I0.pali[k][1] - 1.2);
        if (I.pali[k] === 0) { if (dist(p, q) > 0.4) { verso(p, q, 0, 8); m.da = adesso + RIFLESSI * 0.5; } else if (adesso > m.da) { mondo.handle(p, { t: 'incontro', id, a: 'tocca', i: k }); m.sbaglia = Math.random() > CAPISCE; } }
        else if (m.sbaglia) { m.k = k + 1; m.sbaglia = false; }
      }
    }
    if (id === 'volti' && I && I.vero >= 0 && !primo) {          // si gira fra i soldati finché il coccio non batte forte, e ogni tanto si sbaglia di uno
      if (m.giro !== I.vero * 100 + I.fuori.size) { m.giro = I.vero * 100 + I.fuori.size; m.da = adesso + RIFLESSI * 5 + Math.random() * 5000; const l = [...Array(12).keys()].filter((i) => i !== I.vero && !I.fuori.has(i) && !I.messi.includes(i)).sort((a, b) => dist(postoSoldato(I0, a), postoSoldato(I0, I.vero)) - dist(postoSoldato(I0, b), postoSoldato(I0, I.vero))); m.scelto = Math.random() < CAPISCE ? I.vero : l[0]; }
      const q = postoSoldato(I0, m.scelto); verso(p, adesso < m.da ? postoSoldato(I0, Math.floor(adesso / 900) % 12) : q, 1.4, 8);
      if (adesso > m.da && dist(p, q) < 2.5) mondo.handle(p, { t: 'incontro', id, a: 'tocca', i: m.scelto });
    }
    if (id === 'lacci' && I && !I.m) {          // si cammina in tondo; quando le orme si muovono, il laccio, e non ci si ferma
      primo = null; m.a = (m.a ?? 0) + 8 * 0.05 / 13; const q = postoIncontro(I0, Math.sin(m.a) * 13, Math.cos(m.a) * 13);
      if (dist(p, q) > 1.5) { verso(p, q, 0, 8); m.a -= 8 * 0.05 / 13; } else Object.assign(p, q);
      if (I.stato !== 'segue') m.da = 0; else if (!m.da) m.da = adesso + RIFLESSI + 400 + (Math.random() < CAPISCE ? 0 : 3500); else if (adesso > m.da && !I.laccio) mondo.handle(p, { t: 'incontro', id, a: 'tocca' });
    }
    mondo.tick(0.05, adesso);
    if (Math.floor(adesso / 50) % 20 === 0) for (const e of [...mondo.ents.values()]) if (e.kind === 'mob' && e.d.mondo) mondo.remove(e);          // i boss del mondo qui non c'entrano
    if (primo && primo.hp > 0 && mondo.ents.has(primo.id)) {
      if (!(id === 'secondo' && I.inchino)) { if (R.distanza < 3 || dist(p, primo) > R.distanza + 6) verso(p, primo, R.distanza); agisce(p, primo, R); }
    }
    if (p.hp < prima) m.preso += prima - p.hp;
    if (p.hp <= 1.5) { m.giu++; p.hp = p.maxHp; if (['secondo', 'fiamma'].includes(id)) { const J = mondo.incontroDi(p, id); if (J) mondo.chiudiIncontro(J, false, ''); } }
    prima = p.hp; m.min = Math.min(m.min, p.hp / p.maxHp);
  }
  m.t = (adesso - t0) / 1000; m.ok = !mondo.incontroAperto(p, id); m.vite = m.preso / p.maxHp;
  mondo.incontriEsce(p); mondo.removePlayer(p);
  return m;
}
const quali = arg('quali', 'facce,volti,lacci,richiami,quattro,voce,fuoco,ritardatario,bracieri,orme,secondo,fiamma,fili').split(','), vie = arg('vie', Object.keys(D.VIE).join(',')).split(',');
console.log(`Mano ${MANO}, ${N} volte a testa${INDIETRO ? `, ${INDIETRO} livelli sotto` : ''}: secondi · tentativi · quante volte la propria vita si perde in tutto (†: quante volte si cade)\n${''.padEnd(13)}${vie.map((v) => v.padEnd(19)).join('')}`);
for (const id of quali) {
  const righe = vie.map((via) => { const l = Array.from({ length: N }, () => gioca(via, id)), md = (f) => l.reduce((a, q) => a + f(q), 0) / N; return `${md((q) => q.t).toFixed(0)}s ${md((q) => q.prove).toFixed(1)}× ${md((q) => q.vite).toFixed(1)}${md((q) => q.giu) ? ` †${md((q) => q.giu).toFixed(1)}` : ''}${l.every((q) => q.ok) ? '' : ' NO'}`.padEnd(19); });
  console.log(id.padEnd(13) + righe.join(''));
}
fs.rmSync(cartella, { recursive: true, force: true });
process.exit(0);

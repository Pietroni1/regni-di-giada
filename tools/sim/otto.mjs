// Otto in gruppo, una per Via: quanto fa ognuna su branchi da quindici e su un boss vero (30 secondi l'uno, tre turni). Il mondo gira qui dentro con un orologio finto, come veloce.mjs; le
// rotazioni sono le stesse. Da soli un branco cade per mano propria: in gruppo i nemici cadono per mano di tutti, e chi vive di chi cade (gli scoppi, le Fauci) cambia molto.
// Uso: node tools/sim/otto.mjs [--armi] [--semi 4] [--radice DIR]      --armi: con le armi leggendarie in mano, a turno · --radice: un'altra copia del gioco, per confrontare
// (Che niente si rompa lo guarda tools/prove/compagnia.mjs.)
import { spawnSync } from 'node:child_process';
import path from 'node:path';
import fs from 'node:fs';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const QUI = path.join(path.dirname(fileURLToPath(import.meta.url)), '../..'), A = process.argv.slice(2), opz = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; };
const R = path.resolve(opz('radice', QUI)), armi = A.includes('--armi') ? 'armi' : 'mute', seme = +opz('seme', 0), prendi = (r, f) => import(pathToFileURL(path.join(r, f)).href);
if (!seme) {          // ogni partita in un processo suo (l'orologio finto è uno solo), poi la media
  const T = {}, semi = +opz('semi', 4);
  for (let i = 1; i <= semi; i++) {
    const q = spawnSync(process.execPath, [fileURLToPath(import.meta.url), ...A, '--seme', String(i * 11)], { encoding: 'utf8' });
    if (q.status) { console.error(q.stderr.slice(0, 600)); process.exit(1); }
    for (const [k, v] of Object.entries(JSON.parse(q.stdout))) T[k] = (T[k] || 0) + v / semi / 90;
  }
  const { VIE } = await prendi(R, 'shared/data.js');
  console.log(`Otto in gruppo${armi === 'armi' ? ', con le armi leggendarie' : ''}: danni al secondo, media di ${semi} partite\n${''.padEnd(12)}branchi     boss`);
  for (const v of Object.keys(VIE)) console.log(v.padEnd(12) + ['branchi', 'boss'].map((f) => Math.round(T[`${f} ${v}`] || 0).toString().padStart(6)).join('   '));
  process.exit(0);
}
const D = await prendi(R, 'shared/data.js'), { SKILLS, ITEMS, VIE, CLASSES, radiceDi } = D, { DB } = await prendi(R, 'server/db.js'), { World, newCharacter, makeEquip } = await prendi(R, 'server/world.js');
const { ROTAZIONI } = await prendi(QUI, 'tools/sim/rotazioni.mjs'), { occhiDi, BERSAGLIATE } = await prendi(QUI, 'tools/sim/occhi.mjs');
let adesso = Date.now(), sorte = seme; Date.now = () => adesso; Math.random = () => { sorte = (sorte * 1103515245 + 12345) % 2147483648; return sorte / 2147483648; };
const veraSveglia = globalThis.setTimeout; globalThis.setTimeout = (f, ms, ...a) => (new Error().stack.includes('mano.js') ? 0 : veraSveglia(f, ms, ...a));
const mondo = new World(new DB(path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-otto-')), 'f.json')), { port: 0, rates: { exp: 0, drop: 0, tael: 0 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
for (const e of [...mondo.ents.values()]) if (e.kind === 'mob') mondo.remove(e); mondo.spawners.length = 0; mondo.tickBranchi = mondo.tickBossMondo = () => {};
const X = -228, Z = -228, LIV = 52, vede = occhiDi(mondo, SKILLS, (p) => p.ch.equip.weapon.an || '');
let n = 0; const danni = {}; let fase = 'branchi'; const fx = mondo.fx.bind(mondo);
mondo.fx = (e, m) => { const c = mondo.ents.get(m.s); if (m.k === 'hit' && c && c.via) { const k = fase + ' ' + c.via; danni[k] = (danni[k] || 0) + m.v; } return fx(e, m); };
const mig = (t, wt) => Object.entries(ITEMS).filter(([, it]) => it.type === t && (!wt || it.wt === wt) && it.lvl <= LIV && !it.boss).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];
function eroe(via, turno) {
  const cls = VIE[via].cls, ch = newCharacter('G' + ++n, cls, 'fenice'); Object.assign(ch, { id: 9600 + n, lvl: LIV, via, x: X + n % 8 - 4, z: Z - 6 });
  ch.stats[CLASSES[cls].primary] += 90; ch.stats.vit += 60; for (const q of Object.values(SKILLS)) if (q.cls === cls) ch.skills[radiceDi(q.id)] = 10;
  for (const k of ['body', 'head', 'feet']) { ch.equip[k] = makeEquip(mig(k), 2); ch.equip[k].b = []; }
  const w = makeEquip(mig('weapon', ROTAZIONI[via].arma), 4); w.b = []; delete w.an; if (armi === 'armi') { const l = D.animePer(ROTAZIONI[via].arma, via); w.an = l[turno % l.length]; } ch.equip.weapon = w;
  const p = mondo.addPlayer({ send() {} }, ch); if (armi !== 'armi') { delete w.an; mondo.recalc(p); } Object.assign(p, { riparoFino: 0, immortale: true, via }); return p;
}
const mostri = () => [...mondo.ents.values()].filter((e) => e.kind === 'mob'), vivi = () => mostri().filter((e) => e.hp > 0), dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const chiama = (t, x, z, sq, k = {}) => { const m = mondo.spawnMob(t, X + x, Z + z, null, true); Object.assign(m, { maxHp: m.maxHp * 7, hp: m.maxHp * 7, atk: Math.round(m.atk * 1.8) }, k); for (const p of sq) m.aggro.set(p.id, 1); m.target = sq[Math.floor(Math.random() * sq.length)].id; return m; };
function giro(sq) {
  adesso += 50; mondo.tick(0.05, adesso); const nem = vivi(); if (!nem.length) return;
  for (const p of sq) {
    if (p.dead) continue; if (p.hp < p.maxHp * 0.1) p.hp = p.maxHp * 0.6;
    const Q = ROTAZIONI[p.via], da = nem.reduce((a, b) => (dist(b, p) < dist(a, p) ? b : a)), mira = mondo.ents.get(p.mira), primo = mira && mira.hp > 0 ? mira : da; p.mira = primo.id;
    const d = dist(primo, p), v = Q.distanza < 3 ? Q.distanza : 11; if (d > v + 0.6 && !(p.stunUntil > adesso)) { p.x += (primo.x - p.x) / d * Math.min(0.35, d - v); p.z += (primo.z - p.z) / d * Math.min(0.35, d - v); mondo.touch(p); }
    const fer = sq.filter((q) => !q.dead).sort((a, b) => a.hp / a.maxHp - b.hp / b.maxHp)[0], S = { ...vede(p, primo, adesso), gruppo: true, giu: fer.hp / fer.maxHp };
    const usa = (id) => { const sk = SKILLS[id]; mondo.onSkill(p, id, BERSAGLIATE.includes(sk.type) ? primo.id : ['heal_target', 'shield'].includes(sk.type) ? fer.id : 0); };
    if (!p.casting && adesso >= p.nextAttack) mondo.onAttack(p, primo.id);
    for (const [id, c] of Object.entries({ ...Q.fuori, ...(S.risv ? { [S.risv]: () => true } : {}) })) if (S.ok(id) && !p.casting && c(S) && !(SKILLS[id].aura && p.aura)) usa(id);
    if (!p.casting && adesso >= p.gcdUntil) { const id = Q.gcd(S); if (id && S.ok(id)) usa(id); }
  }
}
const B = ['servo_senza_nome', 'servo_senza_nome', 'soldato_terracotta', 'armigero_trono'];
for (let t = 0; t < 3; t++) {
  const sq = Object.keys(VIE).map((v) => eroe(v, t)); fase = 'branchi';
  for (const [k, m] of [sq.slice(0, 5), sq.slice(5)].entries()) { const g = { id: 700 + t * 10 + k, leader: m[0].id, members: m.map((p) => p.id) }; mondo.parties.set(g.id, g); for (const p of m) p.party = g.id; }
  for (let i = 0; i < 600; i++) { if (!vivi().length) { for (const m of mostri()) mondo.remove(m); for (let k = 0; k < 14; k++) { const a = k * 2.4; chiama(B[k % 4], Math.cos(a) * (1.5 + k * 0.35), Math.sin(a) * (1.5 + k * 0.35), sq); } chiama('statua_muschio', 0, 5, sq); } giro(sq); }
  for (const m of mostri()) mondo.remove(m); fase = 'boss';
  const b = chiama(['colosso_ardente', 're_miraggio', 'generale'][t], 0, 3, sq, { maxHp: 4e6, hp: 4e6 }); for (let i = 0; i < 600; i++) { if (b.hp > 0) b.hp = Math.min(b.hp, b.maxHp * Math.max(0.03, 1 - i / 600)); giro(sq); }
  for (const m of mostri()) mondo.remove(m); mondo.pericoli = []; mondo.altoTimer = []; for (const p of sq) mondo.removePlayer(p);
}
console.log(JSON.stringify(danni)); process.exit(0);

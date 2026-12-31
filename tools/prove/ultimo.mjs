// Prova dell'ultimo livello (shared/ultimo.js, note/crescita.md): al 64 la barra si riempie e aspetta, la campana fa salire, il drago scende con la Suprema; chi era oltre il 65 torna al 65.
// Il mondo gira nello stesso processo con un orologio finto: nessuna porta, due secondi.   Uso: node tools/prove/ultimo.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { MAX_LEVEL, ULTIMO, CATENA, SBLOCCHI, VIE, SKILLS, SUPREMA, expToNext, ITEMS } = await prendi('shared/data.js');
const { campanaDi } = await prendi('server/missioni.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-ultimo-'));
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
const passa = (s) => { for (let i = 0; i < Math.round(s * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); } };
const posta = []; let conta = 9700;
const dove = (id) => CATENA.findIndex((m) => m.id === id), [X, Z] = [-228, -228];
function chi({ liv = 64, r = '', campana = 0, a = 'n10', cls = 'lama', via = 'fulmine', exp = 0, sp = 0, kp = 0 } = {}) {
  const ch = newCharacter('Cima' + conta, cls, 'fenice');
  Object.assign(ch, { id: conta++, lvl: liv, via, x: X, z: Z, exp, statPts: sp, skillPts: kp, ...(campana ? { campana } : {}) });
  ch.mis = { cat: dove(a), id: a, att: {}, gg: null, ...(r ? { risposta: r } : {}) };
  const p = mondo.addPlayer({ send(m) { posta.push({ ...m, per: ch.id }); } }, ch);
  Object.assign(p, { x: X, z: Z, immortale: true });
  passa(0.2);
  return p;
}
const di = (t, p) => posta.filter((m) => m.t === t && (!p || m.per === p.ch.id)), pieno = expToNext(MAX_LEVEL - 1);
const allaCorda = (p) => { const c = campanaDi('fenice'); Object.assign(p, { x: c.x + 1, z: c.z + 1 }); };

console.log('Il limite');
{
  verifica('il gioco si ferma al 65', MAX_LEVEL === 65 && ULTIMO.lvl === 65);
  verifica('nessun pezzo e nessuna missione chiede di più', Object.values(ITEMS).every((i) => (i.lvl || 0) <= 65) && CATENA.every((m) => m.liv <= 64));
  verifica('al 64 e al 65 chi sale legge che cosa cambia', !!SBLOCCHI[64] && !!SBLOCCHI[65]);
  const v = chi({ liv: 99, sp: 200, kp: 40, exp: 5000 });
  verifica('chi era al 99 torna al 65, e perde solo i punti non spesi di troppo', v.lvl === 65 && v.ch.lvl === 65 && v.ch.exp === 0 && v.ch.statPts === 200 - 34 * 3 && v.ch.skillPts === 6, `${v.ch.statPts} e ${v.ch.skillPts}`);
  const w = chi({ liv: 80, sp: 0, kp: 0 });
  verifica('chi li aveva già spesi se li tiene', w.lvl === 65 && w.ch.statPts === 0 && w.ch.skillPts === 0);
}
console.log('Al 64');
{
  const p = chi({ exp: pieno - 100 }); posta.length = 0;
  mondo.gainExp(p, 60); verifica('si sale come sempre', p.ch.exp === pieno - 40 && di('gain', p).length === 1);
  mondo.gainExp(p, 9999); verifica('a barra piena non si passa: si aspetta', p.lvl === 64 && p.ch.exp === pieno && mondo.barraFerma(p) && mondo.meMsg(p).ferma === 1);
  verifica('e si legge perché, una volta sola', di('sys', p).filter((m) => m.m === ULTIMO.piena).length === 1);
  posta.length = 0; mondo.gainExp(p, 500); passa(0.2); verifica('altri mostri non dicono più niente', !di('gain', p).length && !di('sys', p).length && p.ch.exp === pieno);
  const m = CATENA[dove('n10')], tael = p.ch.tael;
  verifica('i premi di chi non può più salire diventano tael', mondo.expMissione(p, m) === 0 && mondo.taelMissione(p, m) > (m.premio.tael || 0) && !mondo.premioDati(p, m).some((q) => q.k === 'exp'), `${mondo.taelMissione(p, m)} tael`);
  p.ch.exp -= 50; verifica('chi cade ne perde un poco, e la riempie di nuovo', !mondo.barraFerma(p)); mondo.gainExp(p, 60); verifica('senza che glielo si ripeta', mondo.barraFerma(p) && !di('sys', p).length);
  allaCorda(p); mondo.onCampana(p); passa(8); verifica('chi non ha risposto a Tegata non passa', p.lvl === 64);
  void tael;
}
console.log('La campana');
{
  const p = chi({ r: 'no', a: 'n11', exp: 1000 }), q = chi({ liv: 12, a: 'c10' }); allaCorda(p); posta.length = 0;
  mondo.onCampana(p); passa(ULTIMO.fra / 1000 - 0.6); verifica('non al primo rintocco: le lanterne devono salire', p.lvl === 64);
  passa(1); verifica('poi la carpa passa: livello 65, anche se la barra non era piena', p.lvl === 65 && p.ch.lvl === 65 && di('sblocchi', p).some((m) => m.lvl === 65 && m.m.includes(SBLOCCHI[65])));
  verifica('lo vedono e lo sanno tutti', di('fx').some((m) => m.k === 'lvl' && m.s === p.id) && di('sys', q).some((m) => m.m.includes(p.name) && m.m.includes('65')));
  verifica('tre punti e una abilità, come a ogni livello', p.ch.statPts === 3 && p.ch.skillPts === 1);
  verifica('la barra resta piena, e non si sale più', mondo.meMsg(p).exp === mondo.meMsg(p).need && (mondo.gainExp(p, 1e9), p.lvl === 65));
  mondo.removePlayer(p); mondo.removePlayer(q);
  const s = chi({ r: 'si', campana: 1, exp: pieno, a: 'n11' }); passa(6); verifica('chi esce a metà dei rintocchi lo trova quando rientra', s.lvl === 65);
  const n = chi({ r: 'si', campana: 1, exp: 0, a: 'n11' }); passa(6); verifica('chi l\'aveva suonata prima di tutto questo sale riempiendo la barra', n.lvl === 64); mondo.gainExp(n, pieno); verifica('…e basta', n.lvl === 65);
}
console.log('Il drago');
{
  const vie = { lama: ['fulmine', 'montagna'], ombra: ['pugnali', 'arco'], mietitore: ['messe', 'salasso'], negromante: ['ossario', 'trapasso'] };
  for (const [cls, due] of Object.entries(vie)) for (const via of due) for (const liv of [64, 65]) {
    const p = chi({ liv, cls, via, a: 'n11', r: 'no', campana: 1 });
    p.ch.equip.weapon = mondo.pezzoNuovo(mondo.armaMigliore(60, via === 'arco' ? 'bow' : { lama: 'sword', ombra: 'daggers', mietitore: 'scythe', negromante: 'staff' }[cls]), 2, 6, via); mondo.recalc(p); p.hp = p.maxHp * 0.5; p.res = p.rmax; p.pts = 5;
    const f = mondo.spawnMob('fantoccio', X + 2, Z, null, true); f.aggro.set(p.id, 1); passa(0.1); posta.length = 0; p.supAt = 0;
    const sup = Object.values(SKILLS).find((k) => k.sup && k.via === via).id, prima = f.hp;
    mondo.onSkill(p, sup, f.id); passa(3.5);
    const scende = di('fx', p).filter((m) => m.k === 'drago' && m.s === p.id), morso = di('fx', p).filter((m) => m.k === 'hit' && m.sk === 'drago' && m.s === p.id);
    if (liv === 65) verifica(`${VIE[via].name}: con la Suprema scende anche lui`, scende.length === 1 && morso.length >= 1, `${scende.length} · ${morso.length} colpi · ${Math.round(prima - f.hp)}`);
    else if (scende.length || morso.length) verifica(`${VIE[via].name}: al 64 no`, false);
    mondo.remove(f); mondo.removePlayer(p);
  }
}
void SUPREMA;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

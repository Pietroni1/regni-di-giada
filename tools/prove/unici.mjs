// Prova dei pezzi unici degli Esattori (shared/unici.js, server/unici.js): ognuno ha figura, bonus e potere; il potere fa quello che c'è scritto e niente di più;
// si trovano battendo il loro Esattore, con la garanzia. Il mondo gira nello stesso processo con un orologio finto: nessuna porta, un paio di secondi.
// Uso: node tools/prove/unici.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { CLASSES, SKILLS, BUFFS, ITEMS, BONUS_STATS, equipSlotOf, radiceDi } = await prendi('shared/data.js');
const { POTERI, OGGETTI_UNICI, UNICI_DI, PREMI_UNICI } = await prendi('shared/unici.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-unici-'));
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
const X = -228, Z = -228;
// nessuno schiva: il due per cento delle volte il colpo che doveva ucciderlo andava a vuoto, e la prova cadeva senza colpa di nessuno
const veriNumeri = mondo.recalc; mondo.recalc = function (p) { veriNumeri.call(this, p); p.evade = 0; };
const passa = (s, ogni) => { for (let i = 0; i < Math.round(s * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); ogni?.(); } };
let conta = 8800;
const posta = [], eventi = [];
const veroFx = mondo.fx.bind(mondo);
mondo.fx = (e, m) => { eventi.push({ ...m, quando: adesso }); return veroFx(e, m); };
function chi(cls, via, unici, altro = {}) {
  const ch = newCharacter('Unico' + conta, cls, 'fenice');
  Object.assign(ch, { id: conta++, lvl: 60, via, x: X, z: Z });
  const arma = { lama: 'spada_60', ombra: via === 'arco' ? 'arco_60' : 'pugnali_60', mietitore: 'falce_60', negromante: 'bastone_60' }[cls];
  ch.equip.weapon = { ...ch.equip.weapon, id: arma };
  for (const id of unici) ch.equip[equipSlotOf(ITEMS[id])] = mondo.pezzoUnico(id, 3);
  for (const s of Object.values(SKILLS)) if (s.cls === cls) ch.skills[radiceDi(s.id)] = 10;
  const p = mondo.addPlayer({ send(m) { posta.push({ ...m, a: ch.id }); } }, ch);
  mondo.recalc(p); Object.assign(p, { x: X, z: Z, riparoFino: 0, crit: 0, hp: p.maxHp, ...altro });
  passa(0.3); eventi.length = 0;
  return p;
}
const nemico = (dx, dz, su, vita = 1e6, tipo = 'predone') => { const m = mondo.spawnMob(tipo, X + dx, Z + dz, null, true); Object.assign(m, { maxHp: vita, hp: vita, def: 0, stunUntil: adesso + 1e6 }); if (su) { m.aggro.set(su.id, 1); m.target = su.id; m.chiamato = true; } return m; };
const colpo = (p, e, o = {}) => mondo.hit(p, e, 100, { sk: 'prova', ...o });
const unici = (u) => eventi.filter((m) => m.k === 'unico' && m.u === u);
const danni = (sk) => eventi.filter((m) => m.k === 'hit' && m.sk === sk);
const esce = (p) => { mondo.removePlayer(p); for (const e of [...mondo.ents.values()]) if (e.kind === 'mob' && Math.hypot(e.x - X, e.z - Z) < 70) mondo.remove(e); eventi.length = 0; };

console.log('Gli oggetti');
{
  const tutti = Object.entries(OGGETTI_UNICI);
  verifica('otto pezzi, ognuno col suo potere e la sua spiegazione', tutti.length === 8 && new Set(tutti.map(([, v]) => v.potere)).size === 8 && tutti.every(([, v]) => POTERI[v.potere] && POTERI[v.potere].spiega && POTERI[v.potere].nome));
  verifica('i numeri scritti nelle spiegazioni sono quelli veri', [['prestito', '14 secondi', '3%', '9 secondi'], ['due_facce', '2%', '4 secondi'], ['pennello', '9 secondi', '9%'], ['mai_scritto', '30%', '4 secondi'], ['campana_muta', '7 secondi', '8%']].every(([k, ...t]) => t.every((x) => POTERI[k].spiega.includes(x)))
    && POTERI.prestito.dur === 14 && POTERI.prestito.pct === 3 && POTERI.prestito.grossi === 9 && POTERI.due_facce.riso === 2 && POTERI.pennello.pct === 9 && POTERI.pennello.dur === 9 && POTERI.mai_scritto.torna === 30 && POTERI.mai_scritto.attesa === 180 && POTERI.campana_muta.scudo === 8 && POTERI.sipario.colpi === 8 && POTERI.rintocco.colpi === 9 && POTERI.registro.basi === 7);
  verifica('stanno fra gli oggetti del gioco, coi bonus fissi che esistono', tutti.every(([id, v]) => ITEMS[id] === v && v.fissi.length === 2 && v.fissi.every(([k]) => BONUS_STATS[k])));
  verifica('ogni Esattore lascia un copricapo, e fra tutti un\'arma per ogni tipo', Object.values(UNICI_DI).length === 3 && Object.values(UNICI_DI).every((l) => l.filter((id) => ITEMS[id].type === 'head').length === 1) && new Set(tutti.filter(([, v]) => v.wt).map(([, v]) => v.wt)).size === 5);
  const di = (wt) => Object.values(ITEMS).find((v) => v.lvl === 60 && v.wt === wt && !v.boss), forza = (v) => (v.matk || v.atk);
  verifica('un\'arma unica vale fra il 5 e il 9% più di una normale dello stesso livello', tutti.filter(([, v]) => v.wt).every(([, v]) => { const k = forza(v) / forza(di(v.wt)); return k > 1.05 && k < 1.09; }));
  verifica('gli effetti hanno nome e segno', BUFFS.volto_prestito && BUFFS.pianto && BUFFS.volto_prestito.stats.dmgPct[0] === 3);
}

console.log('Omote: i volti');
{
  const p = chi('lama', 'fulmine', ['volto_omote']);
  const base = p.dmgPct;
  for (let i = 1; i <= 5; i++) { const m = nemico(2, i, p, 10); colpo(p, m); verifica(`${i} ${i > 1 ? 'uccisioni' : 'uccisione'}: +${Math.min(4, i) * 3}% di danni`, Math.abs(p.dmgPct - base - Math.min(4, i) * 3) < 0.01, String(p.dmgPct - base)); }
  verifica('la faccia vola da chi è caduto', unici('prestito').length === 5 && unici('prestito').at(-1).n === 4);
  passa(14.5);
  verifica('dopo 14 secondi le facce tornano a casa', Math.abs(p.dmgPct - base) < 0.01);
  eventi.length = 0;
  const g = nemico(3, 0, p, 1e6, 'terracotta'); colpo(p, g);
  verifica('un\'élite non la lascia al primo colpo', unici('prestito').length === 0);
  for (let i = 0; i < 19; i++) { passa(1); colpo(p, g); }
  verifica('ma una ogni nove secondi di lotta sì', unici('prestito').length === 2, String(unici('prestito').length));
  for (let i = 0; i < 20; i++) { passa(1); colpo(p, g); }
  verifica('e mai più di due', unici('prestito').at(-1).n === 2);
  esce(p);
}
{
  const p = chi('ombra', 'pugnali', ['pugnali_riso']), m = nemico(1, 1, p);
  p.crit = 0; for (let i = 0; i < 6; i++) { colpo(p, m); passa(1.3); }
  verifica('senza critici le due facce tacciono', unici('due_facce').length === 0);
  p.crit = 100; p.lifesteal = 0; p.hp = p.maxHp * 0.5; const prima = p.hp; colpo(p, m);
  verifica('il primo critico ride: cura il 2%', unici('due_facce').at(-1)?.a === 'riso' && Math.abs(p.hp - prima - p.maxHp * 0.02) < 2);
  colpo(p, m); verifica('non due volte in un secondo', unici('due_facce').length === 1);
  passa(1.3); p.crit = 100; colpo(p, m);
  verifica('il secondo piange: il nemico sanguina', unici('due_facce').at(-1)?.a === 'pianto' && m.dots.some((d) => d.sid === 'pianto'));
  p.crit = 0; eventi.length = 0; passa(5);
  verifica('per quattro secondi', eventi.filter((e) => e.k === 'hit' && e.d === m.id).length === 4 || eventi.filter((e) => e.k === 'dot' && e.d === m.id).length === 4, JSON.stringify(eventi.filter((e) => e.d === m.id).map((e) => e.k)));
  esce(p);
}
{
  const p = chi('mietitore', 'messe', ['falce_sipario']), a = nemico(0, 2, p), b = nemico(3, 2, p), lontano = nemico(0, 12, p), altrui = nemico(-3, 2, null);
  for (let i = 0; i < 7; i++) colpo(p, a);
  verifica('sette colpi: il sipario è su', unici('sipario').length === 0);
  colpo(p, a);
  verifica('all\'ottavo cala, su chi è in lotta e vicino', unici('sipario').length === 1 && danni('sipario').map((e) => e.d).sort().join() === [a.id, b.id].sort().join(), String(danni('sipario').length));
  verifica('non sveglia chi non c\'entra', !altrui.aggro.has(p.id));
  for (let i = 0; i < 20; i++) colpo(p, a);
  verifica('al più una volta ogni tre secondi', unici('sipario').length === 1);
  passa(3.1); colpo(p, a);
  verifica('e i colpi in più non si perdono', unici('sipario').length === 2);
  esce(p); void lontano;
}

console.log('Nanashi: i nomi');
{
  const p = chi('ombra', 'arco', ['velo_nanashi']), m = nemico(2, 2, p), t0 = p.maxHp;
  m.stunUntil = 0;
  mondo.hit(m, p, 1e7, {});
  verifica('il colpo che lo ucciderebbe non lo trova', !p.dead && Math.abs(p.hp / t0 - 0.30) < 0.01 && unici('mai_scritto').length === 1, `${Math.round(p.hp / t0 * 100)}%`);
  verifica('i mostri si scordano di lui', !m.aggro.has(p.id) && m.target !== p.id && !mondo.validMobTarget(p));
  mondo.hit(m, p, 1e7, {});
  verifica('per un attimo niente lo tocca', !p.dead && Math.abs(p.hp / t0 - 0.30) < 0.01);
  passa(5); p.hp = p.maxHp; mondo.hit(m, p, 1e7, {});
  verifica('una volta sola ogni tre minuti', p.dead);
  p.dead = false; p.hp = p.maxHp; adesso += 181000; mondo.hit(m, p, 1e7, {});
  verifica('poi il nome sparisce di nuovo', !p.dead);
  verifica('uscire e rientrare non lo ricarica', p.ch.maiAt > adesso);
  esce(p);
}
{
  const p = chi('ombra', 'arco', ['arco_pennello']), a = nemico(0, 6, p), b = nemico(2, 6, p);
  for (let i = 0; i < 4; i++) colpo(p, a);
  verifica('quattro frecce non fanno un nome', !a.scritto);
  colpo(p, a);
  verifica('la quinta lo scrive: +9% da chi l\'ha scritto', a.scritto && mondo.unicoPct(p, a) === 9 && mondo.unicoPct(p, b) === 0 && unici('pennello').length === 1);
  a.hp = 5; colpo(p, a);
  verifica('se cade scritto, l\'inchiostro schizza sul vicino', unici('schizzo').length === 1 && danni('pennello').length === 1 && danni('pennello')[0].d === b.id);
  for (let i = 0; i < 5; i++) colpo(p, b); passa(9.2);
  verifica('dopo nove secondi il nome si cancella', mondo.unicoPct(p, b) === 0);
  esce(p);
}
{
  const p = chi('negromante', 'ossario', ['bastone_registro']), m = nemico(0, 8, p), vero = Math.random;
  Math.random = () => 0.999;                                    // niente Occasioni per caso
  const base = () => { p.gcdUntil = 0; p.cds = {}; p.res = p.rmax; mondo.resolveSkill(p, 'punta_osso', m.id, 0, 0); };
  for (let i = 0; i < 6; i++) base();
  const prima = p.buffs.some((b) => b.id === 'occasione'); base();
  verifica('il settimo colpo base chiude il registro: finale gratis e pieno', !prima && p.buffs.some((b) => b.id === 'occasione') && unici('registro').length === 1, `${prima} ${unici('registro').length}`);
  Math.random = vero; esce(p);
}

console.log('Kotoba: le parole');
{
  const p = chi('lama', 'montagna', ['campana_kotoba']), a = nemico(2, 0, p), b = nemico(-3, 0, p), lontano = nemico(0, 11, p);
  for (const e of [a, b, lontano]) e.stunUntil = 0;
  for (let i = 0; i < 7; i++) mondo.hit(a, p, 5, {});
  verifica('sette colpi presi: la campana è muta', unici('campana_muta').length === 0 && !(p.shield > 0));
  p.evade = 0; mondo.hit(a, p, 5, {}); for (let i = 0; i < 4 && !unici('campana_muta').length; i++) mondo.hit(a, p, 5, {});
  verifica('all\'ottavo suona: stordisce chi è vicino', unici('campana_muta').length === 1 && a.stunUntil > adesso && b.stunUntil > adesso && !(lontano.stunUntil > adesso));
  verifica('e copre con uno scudo dell\'8%', Math.abs(p.shield / p.maxHp - 0.08) < 0.004, (p.shield / p.maxHp * 100).toFixed(1) + '%');
  for (let i = 0; i < 20; i++) mondo.hit(a, p, 5, {});
  verifica('una volta ogni sette secondi', unici('campana_muta').length === 1);
  esce(p);
}
{
  const p = chi('lama', 'montagna', ['spada_rintocco']), a = nemico(0, 2, p), b = nemico(4, 0, p), fuori = nemico(0, 9, p);
  for (let i = 0; i < 9; i++) colpo(p, a);
  verifica('al nono colpo la spada suona, su tutti quelli attorno', unici('rintocco').length === 1 && danni('rintocco').map((e) => e.d).sort().join() === [a.id, b.id].sort().join());
  const v = danni('rintocco').find((e) => e.d === b.id).v;
  verifica('e chi la sente si volta dalla sua parte', b.aggro.get(p.id) > v * p.threat * 2.9, `${Math.round(b.aggro.get(p.id))} di minaccia per ${v} di danno`);
  colpo(p, a, { unico: true });
  verifica('i colpi dei poteri non ne fanno scattare altri', p.unici.rintocco === 0);
  esce(p); void fuori;
}

console.log('Come si trovano');
{
  const p = chi('lama', 'fulmine', []), vero = Math.random;
  Math.random = () => 0.99;
  const presi = [1, 2, 3, 4].map(() => mondo.premioUnico(p, 'esa_kotoba'));
  verifica('senza fortuna, garantito alla quarta', !presi[0] && !presi[1] && !presi[2] && !!presi[3] && PREMI_UNICI.pieta === 4);
  verifica('almeno Epico, coi suoi bonus fissi in testa', presi[3].r >= 3 && JSON.stringify(presi[3].b.slice(0, 2)) === JSON.stringify(ITEMS[presi[3].id].fissi));
  Math.random = () => 0.05;
  verifica('se l\'Esattore ha la tua arma, spesso è lei', mondo.premioUnico(p, 'esa_kotoba').id === 'spada_rintocco');
  verifica('sennò il copricapo: mai l\'arma di un altro', mondo.premioUnico(p, 'esa_omote').id === 'volto_omote' && mondo.premioUnico(p, 'esa_nanashi').id === 'velo_nanashi');
  Math.random = vero;
  let n = 0; for (let i = 0; i < 4000; i++) if (mondo.premioUnico(p, 'esa_omote')) n++;
  verifica('in media uno ogni due vittorie e mezza', n / 4000 > 0.36 && n / 4000 < 0.44, (n / 40).toFixed(1) + '%');
  esce(p);
}
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

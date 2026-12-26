// Prova del Mietitore e del Negromante, le due classi del 26 dicembre: chi giocava Monaco o Mistico si ritrova convertito senza perdere niente (server/conversione.js),
// l'Uncino che trascina, la Messe che pesa sui feriti, il Salasso e il Trapasso che curano, i Servi d'Ossa (server/servi.js), il lancio che passa al vicino se il bersaglio cade.
// Il mondo gira nello stesso processo con un orologio finto: nessuna porta, pochi secondi.
// Uso: node tools/prove/classi.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { convertiArchivio } = await prendi('server/conversione.js');
const { CLASSES, VIE, SKILLS, BUFFS, ITEMS, supremaOf } = await prendi('shared/data.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-classi-'));

console.log('Le classi');
for (const cls of ['mietitore', 'negromante']) {
  const c = CLASSES[cls];
  verifica(`${cls}: tecniche, Vie, Suprema e arma di partenza esistono`, c && c.baseSkills.every((s) => SKILLS[s]?.cls === cls) && c.vie.every((v) => VIE[v]?.cls === cls) && !!supremaOf(cls) && c.weapons.includes(ITEMS[c.startWeapon].wt));
  verifica(`${cls}: ogni tecnica «effetto» ha il suo effetto`, Object.values(SKILLS).filter((s) => s.cls === cls && s.buff).every((s) => BUFFS[s.buff]));
}
verifica('di Monaco e Mistico non resta niente', !CLASSES.monaco && !CLASSES.mistico && !Object.values(SKILLS).some((s) => ['monaco', 'mistico'].includes(s.cls)) && !Object.values(ITEMS).some((i) => i.wt === 'fists'));

console.log('Chi giocava prima');
{
  const file = path.join(cartella, 'vecchio.json');
  const pezzo = (id, up = 0, r = 0) => ({ id, n: 1, up, r, b: [['crit', 4]], s: ['gemma_rubino_2'], fs: 0 });
  const base = newCharacter('Vecchio', 'lama', 'drago');
  const vecchio = (id, cls, via, skills, stats, arma) => ({ ...structuredClone(base), id, name: cls, cls, via, lvl: 40, exp: 1234, tael: 9999, skills, stats, statPts: 2, skillPts: 1,
    equip: { ...base.equip, weapon: pezzo(arma, 9, 3) }, inv: [pezzo('pugni_35', 7, 2), { id: 'ginseng_g', n: 5 }, ...Array(Math.max(0, base.inv.length - 2)).fill(null)],
    qb: [{ k: 's', id: Object.keys(skills)[0] }, { k: 's', id: Object.keys(skills)[1] }, { k: 'i', id: 'ginseng_g' }, ...base.qb.slice(3)] });
  const dati = { accounts: { uno: { salt: 'x', hash: 'y', chars: [1, 2, 3], deposito: [pezzo('artigli_tigre', 5, 4), null] } }, nextChar: 4, chars: {
    1: vecchio(1, 'monaco', 'ferro', { pugno_ferro: 10, calcio_gru: 8, raffica: 9, respiro_drago: 4, drago_celeste: 6 }, { vit: 34, str: 65, dex: 9, int: 13 }, 'guanti_sole'),
    2: vecchio(2, 'mistico', 'benedizione', { dardo_luce: 7, sfera_celeste: 10, tocco_curativo: 9, collera_cielo: 5 }, { vit: 33, str: 2, dex: 3, int: 78 }, 'bastone_nubi'),
    3: { ...structuredClone(base), id: 3, name: 'lama', lvl: 12 } } };
  const atteso = structuredClone(dati);
  fs.writeFileSync(file, JSON.stringify(dati));
  const db = new DB(file);
  const n = convertiArchivio(db);
  const [a, b, c] = [1, 2, 3].map((i) => db.data.chars[i]);
  verifica('due convertiti, la Lama resta com\'è', n === 2 && c.cls === 'lama' && JSON.stringify(c.skills) === JSON.stringify(atteso.chars[3].skills), `${n} convertiti`);
  verifica('il Monaco è Mietitore, con la Via e la falce', a.cls === 'mietitore' && a.via === 'messe' && ITEMS[a.equip.weapon.id].wt === 'scythe', `${a.via}, ${a.equip.weapon.id}`);
  verifica('il Mistico è Negromante, con la Via che cura e il suo bastone', b.cls === 'negromante' && b.via === 'trapasso' && b.equip.weapon.id === 'bastone_nubi');
  verifica('l\'arma tiene livello, potenziamento, rarità, bonus e gemme', ITEMS[a.equip.weapon.id].lvl === 30 && a.equip.weapon.up === 9 && a.equip.weapon.r === 3 && a.equip.weapon.b[0][0] === 'crit' && a.equip.weapon.s[0] === 'gemma_rubino_2');
  verifica('anche quelle nella borsa e nel deposito', a.inv[0].id === 'falce_35' && a.inv[0].up === 7 && db.data.accounts.uno.deposito[0].id === 'falce_corvo' && a.inv[1].id === 'ginseng_g');
  verifica('livello, esperienza, tael e punti da dare sono gli stessi', [a, b].every((q) => q.lvl === 40 && q.exp === 1234 && q.tael === 9999 && q.statPts === 2 && q.skillPts === 1));
  verifica('le tecniche passano col loro livello', a.skills.falciata === 10 && a.skills.decapitazione === 9 && a.skills.grande_messe === 6 && b.skills.trasfusione === 9 && b.skills.signore_ossa === 5);
  verifica('nessuna tecnica vecchia resta', [a, b].every((q) => Object.keys(q.skills).every((s) => SKILLS[s])));
  verifica('la barra ha le tecniche nuove', a.qb[0].id === 'falciata' && b.qb[1].id === 'teschio_urlante' && a.qb[2].id === 'ginseng_g');
  const somma = (s) => Object.values(s).reduce((x, y) => x + y, 0), partenza = (cls) => somma(CLASSES[cls].start);
  verifica('nessun punto statistica va perso', somma(a.stats) - partenza('mietitore') === 34 + 65 + 9 + 13 - 16 && somma(b.stats) - partenza('negromante') === 33 + 2 + 3 + 78 - 16, JSON.stringify(a.stats));
  verifica('accanto resta la copia di prima', JSON.parse(fs.readFileSync(file + '.prima-del-mietitore', 'utf8')).chars[1].cls === 'monaco');
  verifica('la seconda volta non tocca niente', convertiArchivio(db) === 0);
  const riletto = new DB(file);
  verifica('e al riavvio è già tutto salvato', riletto.data.chars[1].cls === 'mietitore');
}

let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
const X = -228, Z = -228;                                                                // la radura delle prove, senza branchi attorno
const passa = (secondi, ogni) => { for (let i = 0; i < Math.round(secondi * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); ogni?.(); } };
let conta = 9900;
function chi(cls, via, x = X, z = Z) {
  const ch = newCharacter('Prova' + conta, cls, 'fenice');
  Object.assign(ch, { id: conta++, lvl: 48, via, x, z });
  for (const s of Object.values(SKILLS)) if (s.cls === cls && (!s.via || s.via === via)) ch.skills[s.id] = 10;
  const p = mondo.addPlayer({ send() {} }, ch);
  Object.assign(p, { x, z, riparoFino: 0, crit: 0, immortale: true });
  passa(0.3);
  return p;
}
const nemico = (tipo, x, z, su) => { const m = mondo.spawnMob(tipo, x, z, null, true); Object.assign(m, { maxHp: 1e6, hp: 1e6, def: 0 }); if (su) { m.aggro.set(su.id, 1); m.target = su.id; } return m; };
const colpi = [];
const veroFx = mondo.fx.bind(mondo);
mondo.fx = (e, m) => { colpi.push({ ...m, quando: adesso }); return veroFx(e, m); };
const usa = (p, sid, id = 0) => { p.gcdUntil = 0; p.cds = {}; p.res = p.rmax; p.crit = 0; mondo.onSkill(p, sid, id); };
const pulisci = () => { for (const e of [...mondo.ents.values()]) if (e.kind === 'mob' && Math.hypot(e.x - X, e.z - Z) < 60) mondo.remove(e); colpi.length = 0; };
const esce = (p) => mondo.removePlayer(p);
const danni = (sk, d) => colpi.filter((m) => m.k === 'hit' && m.sk === sk && (!d || m.d === d.id));

console.log('Il Mietitore');
{
  const p = chi('mietitore', 'messe');
  const m = nemico('predone', X, Z + 9, p);
  usa(p, 'uncino', m.id);
  const d = Math.hypot(m.x - p.x, m.z - p.z);
  verifica('l\'Uncino trascina il nemico ai piedi', d < 4 && danni('uncino', m).length === 1, `da 9 a ${d.toFixed(1)} m`);
  verifica('e gli altri lo vedono arrivare da dov\'era', colpi.some((c) => c.tira && Math.abs(c.fz - (Z + 9)) < 0.6 && Math.hypot(c.tx - p.x, c.tz - p.z) < 4));
  verifica('chi è agganciato resta stordito', m.stunUntil > adesso);
  pulisci();
  const e = mondo.spawnMob('generale', X, Z + 9, null, true);
  Object.assign(e, { maxHp: 1e6, hp: 1e6 }); colpi.length = 0;
  usa(p, 'uncino', e.id);
  verifica('un boss resta dov\'è (ma il colpo lo prende)', Math.hypot(e.x - X, e.z - Z - 9) < 0.6 && danni('uncino', e).length === 1);
  pulisci();

  // la Messe: lo stesso colpo finale su un bersaglio intero e su uno quasi finito
  const misura = (quota, via) => {
    p.ch.via = via; mondo.recalc(p); p.crit = 0;
    const m = nemico('predone', X, Z + 2, null);
    let tot = 0; const N = 40;
    for (let i = 0; i < N; i++) { m.maxHp = 1e7; m.hp = 1e7 * quota; m.squil = false; p.pts = 5; p.buffs = []; mondo.recalc(p); p.crit = 0; colpi.length = 0; usa(p, 'decapitazione', m.id); tot += danni('decapitazione', m)[0]?.v || 0; }
    pulisci();
    return tot / N;
  };
  const intero = misura(1, 'messe'), ferito = misura(0.1, 'messe');
  verifica('Via della Messe: il colpo finale pesa sui feriti (+35% al massimo)', ferito / intero > 1.2 && ferito / intero < 1.40, `×${(ferito / intero).toFixed(2)} su chi ha il 10% di vita`);
  esce(p);
}
{
  const p = chi('mietitore', 'salasso');
  const m = nemico('predone', X, Z + 8, null);
  p.hp = Math.round(p.maxHp * 0.4); p.pts = 5;
  const prima = p.hp;
  usa(p, 'luna_sangue', m.id);
  verifica('Via del Salasso: la Luna di Sangue arriva a otto passi e cura', danni('luna_sangue', m).length === 1 && p.hp >= prima + p.maxHp * 0.05, `+${((p.hp - prima) / p.maxHp * 100).toFixed(1)}% della vita`);
  const q = p.hp;
  usa(p, 'patto_sangue');
  passa(8.5);
  verifica('il Patto di Sangue continua a curare per otto secondi', p.hp > q + p.maxHp * 0.15 || p.hp === p.maxHp, `+${((p.hp - q) / p.maxHp * 100).toFixed(0)}%`);
  pulisci(); esce(p);
}

console.log('Il Negromante');
{
  const p = chi('negromante', 'ossario');
  const a = nemico('predone', X, Z + 5, p), b = nemico('predone', X + 6, Z + 5, p), c = nemico('predone', X - 14, Z + 14, null);
  usa(p, 'evoca_servi');
  verifica('i Servi si vedono arrivare', colpi.some((m) => m.k === 'servi' && m.n === 3 && m.ms === BUFFS.evoca_servi.dur * 1000));
  mondo.ents.get(p.id).ultimoColpito = a.id;
  let chiamate = 0; const branco = mondo.chiamaBranco; mondo.chiamaBranco = () => { chiamate++; };
  colpi.length = 0; a.chiamato = b.chiamato = false;
  passa(10);
  const S = SKILLS.evoca_servi.servi, suB = danni('evoca_servi', b).length, atteso = S.quanti * (10 - 1.1) / S.ogni;
  verifica('tre scheletri colpiscono al loro ritmo', Math.abs(danni('evoca_servi').filter((m) => m.i).length - atteso) <= 3, `${danni('evoca_servi').filter((m) => m.i).length} colpi in dieci secondi, attesi ${atteso.toFixed(0)}`);
  verifica('vanno sull\'altro nemico, non su quello che stai già colpendo', suB > 0 && suB > danni('evoca_servi', a).filter((m) => m.i).length);
  verifica('chi non ce l\'ha con te lo lasciano stare', danni('evoca_servi', c).length === 0 && !c.aggro.has(p.id));
  verifica('e non fanno chiamare il branco a nessuno', chiamate === 0);
  mondo.chiamaBranco = branco;
  mondo.remove(b); colpi.length = 0; passa(3);
  verifica('rimasto uno solo, vanno su quello', danni('evoca_servi', a).length > 0);
  colpi.length = 0; passa(9);
  verifica('dopo diciotto secondi se ne vanno', !p.servi && colpi.some((m) => m.k === 'servi' && m.n === 0));
  pulisci();

  // il lancio che resta senza bersaglio
  const x = nemico('predone', X, Z + 6, p), y = nemico('predone', X + 3, Z + 7, p), z = nemico('predone', X - 3, Z + 4, null);
  usa(p, 'dardo_osso', x.id);
  verifica('il Dardo d\'Osso ha il suo lancio', !!p.casting);
  mondo.remove(x); passa(1.6);
  verifica('caduto il bersaglio a metà lancio, il colpo passa al vicino che ce l\'ha con te', danni('dardo_osso', y).length === 1 && danni('dardo_osso', z).length === 0);
  pulisci(); esce(p);
}
{
  const p = chi('negromante', 'trapasso'), am = chi('lama', 'montagna', X + 4, Z);
  p.party = am.party = null;
  const m = nemico('predone', X, Z + 6, p);
  am.hp = Math.round(am.maxHp * 0.3);
  // alleati: dello stesso gruppo
  mondo.alleato = (a, b) => [p, am].includes(a) && [p, am].includes(b);
  let prima = am.hp; p.pts = 5;
  usa(p, 'trasfusione', am.id);
  verifica('Via del Trapasso: la Trasfusione cura l\'alleato scelto', am.hp > prima, `+${am.hp - prima}`);
  prima = am.hp; p.pts = 5;
  usa(p, 'trasfusione', m.id);
  verifica('e se il bersaglio è un nemico, il più ferito', am.hp > prima);
  am.hp = Math.round(am.maxHp * 0.3); prima = am.hp;
  usa(p, 'dardo_osso', m.id); passa(1.6);
  verifica('Travaso: i colpi base curano chi sta peggio', am.hp > prima, `+${am.hp - prima}`);
  usa(p, 'gabbia_ossa', am.id);
  verifica('la Gabbia d\'Ossa assorbe i danni di un compagno', am.shield > 0, `${Math.round(am.shield)} punti`);
}

fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

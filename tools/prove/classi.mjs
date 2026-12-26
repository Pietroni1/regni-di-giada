// Prova del Mietitore e del Negromante, le due classi del 26 dicembre: chi giocava Monaco o Mistico si ritrova convertito senza perdere niente (server/conversione.js),
// l'Uncino che trascina, il lancio che passa al vicino se il bersaglio cade. Le Vie si provano in tools/prove/vie.mjs.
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

  esce(p);
}
console.log('Il Negromante');
{
  const p = chi('negromante', null);
  // il lancio che resta senza bersaglio
  const x = nemico('predone', X, Z + 6, p), y = nemico('predone', X + 3, Z + 7, p), z = nemico('predone', X - 3, Z + 4, null);
  usa(p, 'dardo_osso', x.id);
  verifica('il Dardo d\'Osso ha il suo lancio', !!p.casting);
  mondo.remove(x); passa(1.6);
  verifica('caduto il bersaglio a metà lancio, il colpo passa al vicino che ce l\'ha con te', danni('dardo_osso', y).length === 1 && danni('dardo_osso', z).length === 0);
  pulisci(); esce(p);
}
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

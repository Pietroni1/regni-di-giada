// Prova della mischia (server/mischia.js): i mostri che danno addosso alla stessa persona non finiscono uno dentro l'altro. Il mondo gira nello stesso
// processo con un orologio finto: nessuna porta, pochi secondi.
// Uso: node tools/prove/mischia.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const { DB } = await import(pathToFileURL(path.join(RADICE, 'server/db.js')).href);
const { World, newCharacter } = await import(pathToFileURL(path.join(RADICE, 'server/world.js')).href);
const { calpestabile } = await import(pathToFileURL(path.join(RADICE, 'shared/prove.js')).href);

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-mischia-'));
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
let colpi = 0;
mondo.hit = (src) => { if (src.kind === 'mob') colpi++; return { dmg: 0 }; };          // nessuno muore: qui conta dove stanno
const X = -228, Z = -228;                                                                // la radura delle prove, senza branchi attorno
const ch = newCharacter('Mischia', 'lama', 'fenice');
Object.assign(ch, { id: 9900, lvl: 48, x: X, z: Z });
const p = mondo.addPlayer({ send() {} }, ch);
Object.assign(p, { x: X, z: Z, riparoFino: 0 });                                         // (chi è appena entrato per qualche secondo non si tocca)

const passa = (secondi, ogni) => { for (let i = 0; i < Math.round(secondi * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); ogni?.(); } };
const branco = (tipi, x = X, z = Z + 11, sparsi = 0) => tipi.map((tipo, i) => {
  const m = mondo.spawnMob(tipo, x + Math.cos(i * 2.4) * sparsi, z + Math.sin(i * 2.4) * sparsi, null, true);
  m.aggro.set(p.id, 100); m.target = p.id;
  return m;
});
const via = (b) => { for (const m of b) mondo.remove(m); };
const portata = (m) => (m.d.range || 2.2) + mondo.radiusOf(m) * 0.5 + 0.4;
const lontano = (m) => Math.hypot(m.x - p.x, m.z - p.z);
const vicini = (b) => { let d = Infinity; for (let i = 0; i < b.length; i++) for (let j = i + 1; j < b.length; j++) d = Math.min(d, Math.hypot(b[i].x - b[j].x, b[i].z - b[j].z)); return d; };

console.log('Nel mondo aperto');
for (const [nome, tipi, minimo] of [['cinque lupi', Array(5).fill('lupo_alfa'), 1.1], ['sei predoni', Array(6).fill('predone'), 0.85], ['due orsi e tre lupi', ['orso_nero', 'orso_nero', 'lupo', 'lupo', 'lupo'], 0.85]]) {
  const b = branco(tipi);
  passa(5);
  verifica(`${nome} partiti dallo stesso punto si aprono`, vicini(b) >= minimo, `i due più vicini a ${vicini(b).toFixed(2)} m`);
  verifica(`${nome}: tutti a portata`, b.every((m) => lontano(m) <= portata(m)), b.map((m) => lontano(m).toFixed(1)).join(' '));
  const prima = b.map((m) => [m.x, m.z]);
  passa(3);
  verifica(`${nome}: preso posto, nessuno si muove più`, b.every((m, i) => Math.hypot(m.x - prima[i][0], m.z - prima[i][1]) < 0.12), b.map((m, i) => Math.hypot(m.x - prima[i][0], m.z - prima[i][1]).toFixed(2)).join(' '));
  via(b);
}
{
  const b = branco(Array(16).fill('lupo_branco'), X, Z + 9, 2);
  passa(8);
  let corsa = 0, visti = b.map((m) => [m.x, m.z]);
  passa(4, () => { b.forEach((m, i) => { corsa += Math.hypot(m.x - visti[i][0], m.z - visti[i][1]); visti[i] = [m.x, m.z]; }); });
  verifica('in sedici ci si stringe e si sta fermi lo stesso', corsa / 16 / 4 < 0.05, `${(corsa / 16 / 4).toFixed(3)} m al secondo a testa, i due più vicini a ${vicini(b).toFixed(2)} m`);
  verifica('in sedici: tutti a portata', b.every((m) => lontano(m) <= portata(m)));
  via(b);
}
{
  // gli stessi attacchi di prima: farsi largo non fa perdere colpi
  const conta = (largo) => {
    const vero = mondo.faiLargo;
    if (!largo) mondo.faiLargo = () => {};
    const b = branco(Array(6).fill('lupo_alfa'));
    colpi = 0; passa(20);
    mondo.faiLargo = vero; via(b);
    return colpi;
  };
  const senza = conta(false), con = conta(true);
  verifica('nessun colpo va perso', Math.abs(con - senza) <= 3, `${senza} colpi in venti secondi prima, ${con} adesso`);
}
{
  const b = branco(['lupo_alfa', 'lupo_alfa', 'lupo_alfa']);
  passa(1.2);
  const fermo = b[1];
  fermo.cast = { until: adesso + 4000, tid: p.id, def: { cd: 5000, mult: 0 } };
  const qui = [fermo.x, fermo.z];
  passa(3);
  verifica('chi sta lanciando non si sposta', fermo.x === qui[0] && fermo.z === qui[1]);
  verifica('… e gli altri gli fanno posto', vicini(b) >= 1.1, `${vicini(b).toFixed(2)} m`);
  via(b);
}
{
  const b = branco(['lupo_alfa']);
  passa(4);
  const dritto = Math.abs(b[0].x - X) < 1e-6;
  verifica('da solo un mostro va dritto come prima', dritto && lontano(b[0]) <= portata(b[0]));
  via(b);
}
{
  // chi scappa: il branco gli corre dietro affiancato, senza restare indietro
  const b = branco(Array(4).fill('lupo_alfa'), X, Z + 5);
  passa(1);
  const x0 = p.x;
  for (let i = 0; i < 60; i++) { p.x -= 0.24; passa(0.05); }
  verifica('chi scappa se li trova dietro, affiancati', b.every((m) => lontano(m) < 6) && vicini(b) >= 0.65, `a ${b.map((m) => lontano(m).toFixed(1)).join(' ')} m, i due più vicini a ${vicini(b).toFixed(2)}`);
  p.x = x0; via(b);
}

console.log('Dentro una Prova');
{
  ch.inv[ch.inv.findIndex((q) => !q)] = { id: 'sigillo_prova', n: 1, kl: 2 };
  mondo.openTrial(p, { x: p.x, z: p.z }, 'cripta');
  const inst = mondo.instances.get(p.inst);
  verifica('la Cripta si apre', !!inst);
  if (inst) {
    // nel passaggio più stretto della pianta, otto addosso: contro il muro ci si stringe, ma nessuno ci entra
    const [x1, z1, x2, z2] = [...inst.dg.rooms].sort((a, b) => Math.min(a[2] - a[0], a[3] - a[1]) - Math.min(b[2] - b[0], b[3] - b[1]))[0];
    const cx = inst.ox + (x1 + x2) / 2, cz = inst.oz + (z1 + z2) / 2;
    Object.assign(p, { x: cx, z: cz });
    const lungo = x2 - x1 > z2 - z1 ? [1, 0] : [0, 1];
    const b = Array.from({ length: 8 }, () => {
      const m = mondo.spawnTrialMob(inst, 'ombra_cripta', cx + lungo[0] * 1.8, cz + lungo[1] * 1.8, { hp: 1, dmg: 1 });
      m.aggro.set(p.id, 100); m.target = p.id;
      return m;
    });
    let fuori = 0;
    passa(6, () => { for (const m of b) if (!calpestabile(m.x - inst.ox, m.z - inst.oz, 0.2, inst.dg)) fuori++; });
    verifica(`in un passaggio largo ${Math.min(x2 - x1, z2 - z1)} m nessuno finisce nel muro`, fuori === 0, `${fuori} volte fuori`);
    verifica('… e un po\' di posto se lo fanno lo stesso', vicini(b) >= 0.4, `i due più vicini a ${vicini(b).toFixed(2)} m`);
    via(b);
  }
}

console.log(`\n${fatte - fallite} di ${fatte} verifiche superate.`);
fs.rmSync(cartella, { recursive: true, force: true });
process.exit(fallite ? 1 : 0);

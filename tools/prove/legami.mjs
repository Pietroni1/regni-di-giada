// Prova di chi tiene insieme i branchi delle Prove del Sigillo (LEGAMI in shared/prove.js, server/prove.js): il velo delle Lanterne, il mantice degli Spiriti, i Lumi che
// riaccendono i caduti; che cosa succede quando chi lega cade, e che nessuno rende forze due volte.
// Il mondo gira nello stesso processo con un orologio finto: nessuna porta, pochi secondi.
// Uso: node tools/prove/legami.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { MOBS, PROVE } = await prendi('shared/data.js');
const { LEGAMI } = await prendi('shared/prove.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-legami-'));
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
const passa = (secondi) => { for (let i = 0; i < Math.round(secondi * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); } };
const posta = [];
let conta = 9100;

function entra(prova, pianta = 0) {
  const ch = newCharacter('Lega' + conta, 'lama', 'fenice');
  Object.assign(ch, { id: conta++, lvl: 60, via: 'fulmine', x: -228, z: -228 });
  const p = mondo.addPlayer({ send(m) { posta.push(m); } }, ch);
  Object.assign(p, { riparoFino: 0, immortale: true, piantaForzata: pianta });
  passa(0.3);
  ch.inv[ch.inv.findIndex((q) => !q)] = { id: 'sigillo_prova', n: 1, kl: 2 };
  mondo.openTrial(p, { x: p.x, z: p.z }, prova);
  const inst = mondo.instances.get(p.inst);
  // si va in mezzo a un branco: gli altri dormono
  const branco = (id) => [...inst.mobs].map((q) => mondo.ents.get(q)).filter((m) => m && m.pk === id && m.hp > 0);
  const sveglia = (id) => { const b = inst.dg.packs.find((q) => q.id === id); Object.assign(p, { x: inst.ox + b.x, z: inst.oz + b.z }); for (const m of branco(id)) { m.aggro.set(p.id, 1); m.target = p.id; m.chiamato = true; } passa(0.6); };
  return { p, inst, branco, sveglia, via() { mondo.leaveTrial(p); mondo.removePlayer(p); posta.length = 0; } };
}
const uccidi = (m, p) => { m.hp = 1; mondo.applyDamage(m, 10, p); };
const danno = (p, m) => { p.crit = 0; const q = []; for (let i = 0; i < 40; i++) { m.hp = m.maxHp; q.push(mondo.hit(p, m, 1000, {}).dmg); } m.hp = m.maxHp; return q.reduce((a, b) => a + b, 0) / q.length; };
const legami = () => posta.filter((m) => m.t === 'fx' && m.k === 'legame');

console.log('Le regole');
verifica('ogni Prova ne ha una, e i suoi mostri esistono', Object.values(PROVE).every((P) => new Set(P.packs.flatMap((b) => b.mobs).filter((ty) => LEGAMI[ty])).size === 1) && Object.keys(LEGAMI).every((ty) => MOBS[ty]));

console.log('Il velo (Cripta)');
{
  const { p, inst, branco, sveglia, via } = entra('cripta');
  const s = branco('rotonda').find((m) => m.type === 'sentinella_cripta');
  sveglia('rotonda');
  const con = danno(p, s);
  verifica('si dice a tutti chi abbattere, una volta sola', posta.filter((m) => m.t === 'notice' && /Lanterne/.test(m.m)).length === 1);
  verifica('e si manda chi è legato a chi', legami().some((m) => m.ti === 'velo' && m.d.includes(s.id)));
  const l = branco('rotonda').filter((m) => m.type === 'lanterna_cripta');
  verifica('chi lega balza lontano da chi gli sta addosso, e resta nella stanza', l.every((m) => Math.hypot(m.x - p.x, m.z - p.z) > 5 && mondo.vedeProva(m, p)) && posta.some((m) => m.t === 'fx' && m.k === 'balzo'), l.map((m) => Math.hypot(m.x - p.x, m.z - p.z).toFixed(1) + ' m').join(', '));
  verifica('le Lanterne non si velano fra loro', l.every((m) => !m.velato));
  uccidi(l[0], p); passa(0.5);
  verifica('con una Lanterna ancora in piedi il velo resta', s.velato > 0);
  uccidi(l[1], p); passa(0.5);
  const senza = danno(p, s);
  verifica('cadute tutte, il velo cade', !s.velato && Math.abs(con / senza - (1 - LEGAMI.lanterna_cripta.meno)) < 0.06, `${Math.round(con)} contro ${Math.round(senza)}`);
  verifica('chi sta in un altro branco non è velato', branco('sigilli').every((m) => !m.velato || m.type !== 'sentinella_cripta') && branco('discesa').every((m) => !m.velato));
  via();
  verifica('uscendo la Prova si chiude', !mondo.instances.has(inst.id));
}

console.log('Il mantice (Forgia)');
{
  const { p, branco, sveglia, via } = entra('forgia');
  sveglia('magli');
  const m = branco('magli').find((q) => q.type === 'martellatore_bronzo'), sp = branco('magli').find((q) => q.type === 'spirito_fornace');
  verifica('i compagni colpiscono più forte e più spesso', m.attizzato === LEGAMI.spirito_fornace.danni && m.aspdMul === LEGAMI.spirito_fornace.fretta && !sp.attizzato);
  uccidi(sp, p); passa(0.5);
  verifica('spento lo Spirito, tornano come prima', !m.attizzato && m.aspdMul === 1);
  via();
}

console.log('I Lumi (Giardino)');
{
  const { p, inst, branco, sveglia, via } = entra('giardino', 2);          // il viale di mezzo e il bosco a ovest ci sono tutti e due
  sveglia('spore');
  const volpi = branco('spore').filter((m) => m.type === 'volpe_luna'), lume = branco('spore').find((m) => m.type === 'lume_senza_nome');
  const forze0 = inst.forces;
  for (const v of volpi) uccidi(v, p);
  const forze1 = inst.forces;
  passa(0.6);
  verifica('caduti i compagni, il Lume comincia a riaccenderli', !!(lume.cast && lume.cast.def && lume.cast.def.riaccende) && posta.some((m) => m.t === 'fx' && m.k === 'riaccende' && m.p.length === 2));
  mondo.interrompi(p, lume); passa(3);
  verifica('interrotto, non rialza nessuno', branco('spore').length === 1 && !lume.cast);
  passa(16);
  const tornati = branco('spore').filter((m) => m.type === 'volpe_luna');
  verifica('lasciato fare, li rialza con parte della vita', tornati.length === 2 && tornati.every((m) => m.riacceso && m.hp <= m.maxHp * (LEGAMI.lume_senza_nome.vita + 0.02)), `${tornati.length} volpi`);
  for (const v of tornati) uccidi(v, p);
  verifica('chi è stato rialzato non rende forze di nuovo', forze1 > forze0 && inst.forces === forze1, `${forze0} → ${forze1} → ${inst.forces}`);
  passa(16);
  verifica('e non si rialza una seconda volta', branco('spore').length === 1);
  uccidi(lume, p); passa(0.5);
  verifica('caduto il Lume, il branco è finito', inst.vivi.get('spore') === 0, `${inst.vivi.get('spore')}`);
  // il cancello si apre solo quando il branco è a terra per davvero
  sveglia('giardiniere');
  for (const m of branco('giardiniere')) uccidi(m, p);
  passa(0.5);
  verifica('un branco senza Lumi apre il suo cancello come prima', inst.dg.porte.spine !== 0);
  via();
}

fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

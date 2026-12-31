// Prova delle lotte coi boss (server/giganti.js): uscire per un soffio da un segno a terra, il colpo che riporta sul boss senza posarsi in mezzo ai segni, il boss che salta altrove, i finali che gli salgono
// addosso quando è Squilibrato. Il mondo gira nello stesso processo con un orologio finto: nessuna porta, pochi secondi.
// Uso: node tools/prove/giganti.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { SKILLS, MOBS, GIGANTI, SLANCIO, radiceDi } = await prendi('shared/data.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-giganti-'));
let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: false, pvpMinLevel: 10 });
const X = -228, Z = -228, dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const passa = (secondi, ogni) => { for (let i = 0; i < Math.round(secondi * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); if (ogni && ogni() === false) return; } };
const posta = [], visto = [];
const veroFx = mondo.fx.bind(mondo);
mondo.fx = (e, m) => { visto.push({ ...m, quando: adesso }); return veroFx(e, m); };
const ARMA = { lama: 'spada_gru', ombra: 'pugnali_eclissi', mietitore: 'falce_eclissi', negromante: 'bastone_nubi' };
let conta = 8800;
function chi(cls, via, x = X, z = Z) {
  const ch = newCharacter('Gig' + conta, cls, 'fenice');
  Object.assign(ch, { id: conta++, lvl: 48, via, x, z });
  ch.equip.weapon = { ...ch.equip.weapon, id: via === 'arco' ? 'arco_autunno' : ARMA[cls] };
  for (const s of Object.values(SKILLS)) if (s.cls === cls) ch.skills[radiceDi(s.id)] = 10;
  const p = mondo.addPlayer({ send(m) { posta.push({ ...m, a: ch.id }); } }, ch);
  Object.assign(p, { x, z, riparoFino: 0, crit: 0, immortale: true });
  passa(0.3);
  return p;
}
const boss = (tipo, x, z, su) => { const m = mondo.spawnMob(tipo, x, z, null, true); Object.assign(m, { maxHp: 1e8, hp: 1e8, atk: 1, nextAttack: adesso + 1e7, nextCast: adesso + 1e7, saltoAt: adesso + 1e7, saltoVisto: adesso }); for (const p of su) { m.aggro.set(p.id, 1); p.lastCombat = adesso; } if (su[0]) m.target = su[0].id; return m; };
const pulisci = () => { mondo.pericoli = []; mondo.altoTimer = []; mondo.pozze = []; for (const e of [...mondo.ents.values()]) if (e.kind === 'mob' && Math.hypot(e.x - X, e.z - Z) < 90) mondo.remove(e); visto.length = posta.length = 0; };
const esce = (p) => { mondo.viaPulisci(p); mondo.removePlayer(p); pulisci(); };
const usa = (p, sid, id = 0) => { p.gcdUntil = 0; p.res = p.rmax; mondo.onSkill(p, sid, id); };
const va = (p, x, z) => { Object.assign(p, { x, z }); };
const soffi = () => visto.filter((m) => m.k === 'soffio').length;

console.log('Per un soffio');
{
  const p = chi('lama', 'fulmine'), m = boss('colosso_ardente', X, Z + 14, [p]);
  const prova = (esceMs) => {                       // un segno di 3,5 m sotto i piedi, e lui che ne esce `esceMs` prima dello scoppio
    p.soffioProssimo = 0; p.soffio = 0; p.slancio = 0; p.lastCombat = adesso; visto.length = 0;
    va(p, X, Z);
    mondo.zonaBoss(m, X, Z, { raggio: 3.5, ms: 2000, mult: 1 }, adesso);
    const via = adesso + 2000 - esceMs;
    passa(2.3, () => { va(p, adesso >= via ? X + 6 : X, Z); p.lastCombat = adesso; });
    return soffi();
  };
  verifica('chi esce mezzo secondo prima dello scoppio riparte lanciato', prova(500) === 1 && p.soffio > adesso);
  verifica('e ha lo Slancio pieno', p.slancio === SLANCIO.max);
  verifica('chi esce con comodo no', prova(1500) === 0);
  verifica('chi resta dentro nemmeno', prova(-500) === 0);
  p.cds.carica = adesso + 9000;
  prova(400);
  verifica('lo scatto torna pronto', p.cds.carica <= adesso);
  p.soffioProssimo = adesso + 3000;
  visto.length = 0;
  va(p, X, Z); mondo.zonaBoss(m, X, Z, { raggio: 3.5, ms: 1000, mult: 1 }, adesso);
  passa(1.2, () => va(p, visto.length && adesso > 0 && mondo.pericoli[0] && mondo.pericoli[0].fino - adesso < 400 ? X + 6 : p.x, Z));
  verifica(`non più di una volta ogni ${GIGANTI.soffio.ancora / 1000} secondi`, soffi() === 0);
  // un riparo: ci si salva stando dentro
  p.soffioProssimo = 0; visto.length = 0; va(p, X + 14, Z);
  mondo.segna(m, { f: 'cerchio', x: X, z: Z, r: 7 }, 2000, { riparo: true });
  const entra = adesso + 1600;
  passa(2.2, () => { va(p, adesso >= entra ? X + 4 : X + 14, Z); p.lastCombat = adesso; });
  verifica('vale anche per chi rientra all\'ultimo in un riparo', soffi() === 1);
  esce(p);
}

console.log('Il colpo che riporta sul boss');
for (const [cls, via, sid] of [['lama', 'fulmine', 'folgorata'], ['ombra', 'pugnali', 'colpo_rapido'], ['mietitore', 'messe', 'primo_taglio']]) {
  const p = chi(cls, via), m = boss('colosso_ardente', X, Z + 18, [p]), sk = SKILLS[sid];
  usa(p, sid, m.id);
  verifica(`${sk.name}: da 18 metri non ci arriva`, dist(p, m) > 17);
  p.soffio = adesso + 4000;
  usa(p, sid, m.id);
  const fx = visto.filter((q) => q.k === 'sk').pop() || {};
  verifica(`${sk.name}: dopo un soffio sì, e lo dice al client`, dist(p, m) < 5.2 && fx.so === m.id && p.soffio === 0, dist(p, m).toFixed(1) + ' m');
  // due colpi uguali, con e senza
  const danno = (s) => { visto.length = 0; p.fila = null; p.slancio = 0; for (const b of ['flusso', 'occasione']) p.buffs = p.buffs.filter((q) => q.id !== b); m.marchi = {}; p.soffio = s ? adesso + 4000 : 0; passa(1); usa(p, sid, m.id); return visto.filter((q) => q.k === 'hit' && q.sk === sid).reduce((a, q) => a + q.v, 0); };
  let con = 0, senza = 0;
  const dadi = Math.random; Math.random = () => 0.5;      // senza dadi: con quelli veri, i critici dei pugnali davano da 1,1 a 1,5
  for (let i = 0; i < 6; i++) { con += danno(true); senza += danno(false); }
  Math.random = dadi;
  verifica(`${sk.name}: il colpo del ritorno fa circa il ${GIGANTI.soffio.pct}% in più`, con / senza > 1.17 && con / senza < 1.42, (con / senza).toFixed(2));
  esce(p);
}
{
  const p = chi('lama', 'fulmine', X, Z), m = boss('colosso_ardente', X, Z + 9, [p]);
  // un segno proprio dove si poserebbe
  mondo.segna(m, { f: 'cerchio', x: X, z: Z + 6, r: 2.6 }, 3000);
  usa(p, 'folgorata', m.id);
  verifica('non si posa dentro a un segno: gira attorno', dist(p, m) < 5.2 && !mondo.pericoloIn(p, p.x, p.z), `a ${dist(p, m).toFixed(1)} m, ${Math.round(Math.atan2(p.x - m.x, p.z - m.z) * 57)}°`);
  mondo.pericoli = []; va(p, X, Z - 1); posta.length = 0;
  mondo.segna(m, { f: 'cerchio', x: m.x, z: m.z, r: 8 }, 1500);
  usa(p, 'folgorata', m.id);
  const a = posta.find((q) => q.t === 'aspetta');
  verifica('se attorno è tutto segnato aspetta lo scoppio, senza spendere niente', !!a && a.ms > 1000 && dist(p, m) > 9 && !p.gcdUntil, a ? a.ms + ' ms' : 'nessuna attesa');
  passa(1.7); usa(p, 'folgorata', m.id);
  verifica('e subito dopo parte', dist(p, m) < 5.2);
  mondo.pozze.push({ x: X, z: Z + 6, r: 3, fino: adesso + 9000, dmg: 0, src: m.id, inst: 0, next: adesso + 9000 });
  va(p, X, Z - 1); usa(p, 'folgorata', m.id);
  verifica('scansa anche le pozze che bruciano', dist(p, m) < 5.2 && !mondo.pericoloIn(p, p.x, p.z));
  // un nemico qualunque resta com'era
  pulisci();
  const n = boss('predone', X, Z + 8, [p]); va(p, X, Z);
  mondo.segna(n, { f: 'cerchio', x: n.x, z: n.z, r: 5 }, 1500);
  usa(p, 'folgorata', n.id);
  verifica('contro i nemici normali il colpo parte sempre', dist(p, n) < 3);
  esce(p);
}

console.log('Il boss va altrove');
for (const tipo of ['colosso_ardente', 'madre_canne', 're_miraggio', 'colui_che_sedeva', 'dormiente_lago', 'yan_fornace', 'dama_luna', 'generale']) {
  const p = chi('lama', 'fulmine', X, Z), S = MOBS[tipo].salto || MOBS[tipo].mecc.salto;
  const m = boss(tipo, X, Z + 4, [p]);
  Object.assign(m, { atk: 100, inst: 0 });
  if (MOBS[tipo].dungeonBoss) m.temp = true;
  const da = { x: m.x, z: m.z }; let segni = 0, colpito = 0;
  m.saltoAt = adesso; passa(0.1);
  const s = m.salto;
  if (!s) { verifica(`${MOBS[tipo].name}: salta`, false); esce(p); continue; }
  segni = visto.filter((q) => q.k === 'warn').length;
  const fermo = visto.length;
  passa((s.parte - adesso) / 1000 - 0.1);
  const stava = dist(m, da) < 0.5;
  passa(0.3);
  const arrivato = dist(m, da);
  visto.length = 0; usa(p, 'folgorata', m.id);
  const attesa = posta.some((q) => q.t === 'aspetta');
  passa((s.arriva - adesso) / 1000 + 0.1);
  p.cds = {}; usa(p, 'folgorata', m.id);
  verifica(`${MOBS[tipo].name}: ${S.name} (${S.come}), ${segni} segni, ${arrivato.toFixed(0)} m, e un colpo solo lo raggiunge`, stava && arrivato > 5 && segni >= (S.come === 'carica' ? 2 : S.come === 'miraggio' ? 2 : 1) && dist(p, m) < 5.6, `${dist(p, m).toFixed(1)} m${attesa ? ', ha aspettato' : ''}`);
  void fermo; void colpito;
  esce(p);
}
{
  const p = chi('lama', 'fulmine', X, Z), lontano = chi('ombra', 'arco', X, Z - 12), m = boss('colosso_ardente', X, Z + 4, [p, lontano]);
  m.saltoAt = adesso; passa(0.1);
  verifica('se qualcuno sta lontano salta da lui', m.salto && Math.hypot(m.salto.x - lontano.x, m.salto.z - lontano.z) < 0.5);
  mondo.gigantePiegato(m);
  verifica('Squilibrato mentre si raccoglie: non salta più, e il segno si richiude', !m.salto && visto.some((q) => q.k === 'spegni') && mondo.pericoli.every((q) => q.via));
  visto.length = 0; passa(2.5);
  verifica('e quel segno non scoppia', !visto.some((q) => q.k === 'slam'));
  mondo.removePlayer(lontano); esce(p);
}

console.log('Addosso al gigante');
for (const [cls, via, sid] of [['lama', 'fulmine', 'lama_tuono'], ['lama', 'montagna', 'affondo_ira'], ['ombra', 'pugnali', 'taglio_finale'], ['mietitore', 'messe', 'decapitazione']]) {
  const vero = Object.values(SKILLS).find((s) => s.posto === 'finale' && s.cls === cls && s.via === via) || SKILLS[sid];
  const p = chi(cls, via, X, Z), m = boss('colosso_ardente', X, Z + 3, [p]);
  p.pts = 5; usa(p, vero.id, m.id);
  const prima = visto.filter((q) => q.k === 'sk').pop() || {};
  verifica(`${vero.name}: con il boss in piedi si resta dove si è`, !prima.sc && Math.hypot(p.x - X, p.z - Z) < 0.3);
  p.slancio = 0; p.cds = {};
  mondo.colpisciPostura(m, 1e6);
  verifica(`${vero.name}: allo Squilibrio si riparte lanciati`, p.slancio === SLANCIO.max && m.squil);
  p.pts = 5; visto.length = 0; usa(p, vero.id, m.id);
  const fx = visto.filter((q) => q.k === 'sk').pop() || {};
  const giro = Math.abs(Math.atan2(p.x - m.x, p.z - m.z) - Math.atan2(X - m.x, Z - m.z)), oltre = Math.min(giro, Math.PI * 2 - giro) > 1.4;
  verifica(`${vero.name}: gli sale addosso e scende dall'altro fianco`, fx.sc === 1 && oltre && dist(p, m) < 5.2, `${dist(p, m).toFixed(1)} m`);
  esce(p);
}
{
  const p = chi('lama', 'fulmine', X, Z), m = boss('colosso_ardente', X, Z + 3, [p]);
  let bene = 0;
  for (let i = 0; i < 16; i++) {
    const a = i * 0.7, vista = i * 1.1;                    // da ogni parte, guardato da ogni parte
    va(p, m.x + Math.sin(a) * 3, m.z + Math.cos(a) * 3);
    mondo.colpisciPostura(m, 1e6); m.squil = true; p.pts = 5; p.cds = {}; p.vista = vista;
    usa(p, 'lama_tuono', m.id);
    const giu = Math.atan2(p.x - m.x, p.z - m.z), altro = a * 2 - giu;            // l'altro fianco in cui poteva scendere
    if (Math.cos(giu - vista) >= Math.cos(altro - vista) - 0.01) bene++;
  }
  verifica('scende dal fianco che chi gioca vede', bene === 16, bene + ' su 16');
  esce(p);
}
{
  const p = chi('ombra', 'arco', X, Z), m = boss('colosso_ardente', X, Z + 12, [p]);
  mondo.colpisciPostura(m, 1e6); p.pts = 5;
  usa(p, Object.values(SKILLS).find((s) => s.via === 'arco' && s.posto === 'finale').id, m.id);
  verifica('chi tira con l\'arco resta dov\'è', Math.hypot(p.x - X, p.z - Z) < 0.3);
  esce(p);
}
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche superate`);
process.exit(fallite ? 1 : 0);

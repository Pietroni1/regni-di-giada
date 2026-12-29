// Prova delle otto Vie (shared/vie.js, server/vie.js, server/servi.js): ognuna ha tecniche sue e la sua meccanica fa quello che dice; il livello delle
// tecniche e i posti della barra si conservano cambiando Via; i salvataggi di prima si ritrovano al loro posto.
// Il mondo gira nello stesso processo con un orologio finto: nessuna porta, pochi secondi.
// Uso: node tools/prove/vie.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { DB } = await prendi('server/db.js');
const { World, newCharacter } = await prendi('server/world.js');
const { CLASSES, VIE, SKILLS, BUFFS, ITEMS, supremaOf, risveglioOf, dellaVia, radiceDi, PTS_MAX } = await prendi('shared/data.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra ? '  — ' + extra : ''}`);
}
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-vie-'));
const ARMA = { lama: 'spada_gru', ombra: 'pugnali_eclissi', mietitore: 'falce_eclissi', negromante: 'bastone_nubi' };

console.log('Le tecniche');
const POSTI = ['colpo', 'area', 'finale', 'mossa', 'risveglio', 'suprema'];
const mie = (cls, via) => Object.values(SKILLS).filter((s) => s.cls === cls && !s.mount && dellaVia(s, via));
for (const [cls, c] of Object.entries(CLASSES)) {
  const [a, b] = c.vie, A = mie(cls, a), B = mie(cls, b), comuni = A.filter((s) => B.includes(s)).map((s) => s.id);
  verifica(`${cls}: due Vie, ognuna con colpi base, finale, mossa, Risveglio e Suprema suoi`, c.vie.length === 2 && [A, B].every((l) => POSTI.every((q) => l.filter((s) => s.posto === q).length === 1)));
  verifica(`${cls}: in comune solo interruzione, scatto e aura`, comuni.every((id) => SKILLS[id].interrupt || SKILLS[id].scatto || SKILLS[id].aura), comuni.join(', '));
  verifica(`${cls}: non più di otto tasti`, [A, B].every((l) => l.length <= 9), `${A.length} e ${B.length}`);
}
verifica('ogni tecnica «effetto» ha il suo effetto, e ogni Via il suo Risveglio', Object.values(SKILLS).filter((s) => s.buff).every((s) => BUFFS[s.buff]) && Object.keys(VIE).every((v) => BUFFS[risveglioOf(v).buff].risveglio && supremaOf(VIE[v].cls, v).via === v));

let adesso = Date.now();
Date.now = () => adesso;
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
mondo.provaLampo = () => {};                                                              // i lampi, che si accendono a caso, hanno la loro prova (mano.mjs)
const X = -228, Z = -228;                                                                // la radura delle prove, senza branchi attorno
const passa = (secondi, ogni) => { for (let i = 0; i < Math.round(secondi * 20); i++) { adesso += 50; mondo.tick(0.05, adesso); ogni?.(); } };
let conta = 7700;
function chi(cls, via, x = X, z = Z, arma = ARMA[cls]) {
  const ch = newCharacter('Via' + conta, cls, 'fenice');
  Object.assign(ch, { id: conta++, lvl: 48, via, x, z });
  ch.equip.weapon = { ...ch.equip.weapon, id: via === 'arco' ? 'arco_autunno' : arma };
  for (const s of Object.values(SKILLS)) if (s.cls === cls) ch.skills[radiceDi(s.id)] = 10;
  const p = mondo.addPlayer({ send(m) { if (m.t === 'err' || m.t === 'cd' || m.t === 'notice') posta.push({ ...m, a: ch.id }); } }, ch);
  Object.assign(p, { x, z, riparoFino: 0, crit: 0, immortale: true });
  passa(0.3);
  return p;
}
const posta = [];
const nemico = (x, z, su, vita = 1e6, tipo = 'predone') => { const m = mondo.spawnMob(tipo, x, z, null, true); Object.assign(m, { maxHp: vita, hp: vita, def: 0 }); if (su) { m.aggro.set(su.id, 1); m.target = su.id; m.chiamato = true; } return m; };
const colpi = [];
const veroFx = mondo.fx.bind(mondo);
mondo.fx = (e, m) => { colpi.push({ ...m, quando: adesso }); return veroFx(e, m); };
const usa = (p, sid, id = 0) => { p.gcdUntil = 0; p.cds = {}; p.res = p.rmax; p.crit = 0; p.supAt = 0; mondo.onSkill(p, sid, id); if (p.casting) { p.casting.until = adesso; passa(0.05); } };
const pulisci = () => { for (const e of [...mondo.ents.values()]) if (e.kind === 'mob' && Math.hypot(e.x - X, e.z - Z) < 70) mondo.remove(e); colpi.length = 0; };
const esce = (p) => { mondo.viaPulisci(p); mondo.removePlayer(p); pulisci(); };
const danni = (sk, d) => colpi.filter((m) => m.k === 'hit' && m.sk === sk && (!d || m.d === d.id));
const somma = (l) => l.reduce((a, m) => a + m.v, 0);
const fermi = (...l) => { for (const m of l) m.stunUntil = adesso + 1e6; };

console.log('La Lama scorre');
{
  const p = chi('lama', 'fulmine'), a = nemico(X, Z + 8, p), m = nemico(X + 0.6, Z + 4, p), l = nemico(X, Z + 24, p);
  fermi(a, m, l); colpi.length = 0;
  usa(p, 'folgorata', a.id);
  const sk = colpi.find((q) => q.k === 'sk' && q.sk === 'folgorata');
  verifica('un colpo base porta addosso al nemico da 8 metri', Math.hypot(p.x - a.x, p.z - a.z) < 3 && sk && sk.pa === 1 && sk.co === 1, `a ${Math.hypot(p.x - a.x, p.z - a.z).toFixed(1)} m`);
  verifica('di passaggio taglia chi sta sulla strada, e lo carica', danni('folgorata', m).length >= 1 && mondo.marchiDi(m, p) === 1);
  verifica('chi è lontano resta lontano', (() => { const z = p.z; usa(p, 'folgorata', l.id); return p.z === z; })());
  const media = (dz) => { let s = 0; for (let k = 0; k < 40; k++) { Object.assign(p, { x: a.x, z: a.z - dz }); mondo.togliMarchi(p, a); colpi.length = 0; usa(p, 'folgorata', a.id); s += danni('folgorata', a)[0].v; } return s / 40; };
  const forte = media(8), piano = media(2);
  verifica('arrivare di corsa paga', forte / piano > 1.14 && forte / piano < 1.26 && !colpi.find((q) => q.k === 'sk').pa, `${Math.round(forte)} contro ${Math.round(piano)}`);
  Object.assign(p, { x: X, z: Z - 1 }); for (const e of [m]) mondo.remove(e); usa(p, 'cerchio_saette', a.id);
  verifica('il Cerchio entra in mezzo a loro', Math.hypot(p.x - a.x, p.z - a.z) < 3);
  p.pts = 5; p.cds.cavalca_fulmine = adesso + 14000; p.gcdUntil = 0; p.res = p.rmax; Object.assign(p, { x: a.x, z: a.z - 2 });
  mondo.onSkill(p, 'lama_tuono', a.id);
  verifica('la Lama del Tuono riporta pronto il Cavalcafulmine', Math.abs(p.cds.cavalca_fulmine - adesso - (14000 - 5 * 1400)) < 60, `${((p.cds.cavalca_fulmine - adesso) / 1000).toFixed(1)} s`);
  p.slancio = 0; mondo.recalc(p); const v0 = p.speed; p.slancio = 5; mondo.recalc(p);
  verifica('a Slancio pieno corre di più, e il tempo globale scende di un soffio', p.speed / v0 > 1.1 && mondo.gcdMs(p) < 900 && mondo.gcdMs(p) >= 850, `+${Math.round((p.speed / v0 - 1) * 100)}%, ${mondo.gcdMs(p)} ms`);
  esce(p);
  const q = chi('lama', 'montagna'), b = nemico(X, Z + 5, q); fermi(b);
  q.pts = 5; q.gcdUntil = 0; q.res = q.rmax; mondo.onSkill(q, 'frana', b.id);
  const subito = q.pts; passa(1.9);
  verifica('dopo la Frana metà delle pietre torna indietro', subito === 0 && q.pts >= 3 && colpi.some((m) => m.k === 'tornano'), `${subito} poi ${q.pts}`);
  esce(q);
  const o = chi('negromante', 'ossario'), d = nemico(X, Z + 8, o); fermi(d); const z = o.z; usa(o, 'punta_osso', d.id);
  verifica('il Negromante resta dov\'è', o.z === z);
  esce(o);
}

console.log('L\'Ombra sparisce e ricompare');
{
  const p = chi('ombra', 'pugnali'), a = nemico(X, Z + 8, p), m = nemico(X + 0.6, Z + 4, p), l = nemico(X, Z + 24, p);
  fermi(a, m, l); a.r = Math.PI; colpi.length = 0;
  const vicina = (e) => Math.hypot(p.x - e.x, p.z - e.z) < 3;
  usa(p, 'colpo_rapido', a.id);
  const sk = colpi.find((q) => q.k === 'sk' && q.sk === 'colpo_rapido'), lato1 = Math.sign(p.x - a.x);
  verifica('il Colpo Rapido la fa riapparire accanto al nemico da 8 metri', vicina(a) && sk.pa === 1 && sk.co === 1);
  verifica('al fianco, non alle spalle: un Marchio solo', Math.abs(p.x - a.x) > 1.5 && !mondo.isBehind(p, a) && mondo.marchiDi(a, p) === 1, `${mondo.marchiDi(a, p)} Marchi`);
  verifica('chi stava sulla strada non la vede passare', danni('colpo_rapido', m).length === 0);
  Object.assign(p, { x: X, z: Z }); usa(p, 'colpo_rapido', a.id);
  verifica('la volta dopo riappare dall\'altra parte', vicina(a) && Math.sign(p.x - a.x) === -lato1);
  verifica('chi è lontano resta lontano', (() => { const z = p.z; usa(p, 'colpo_rapido', l.id); return p.z === z; })());
  passa(2.2); a.r = Math.PI; Object.assign(p, { x: a.x, z: a.z - 2 }); mondo.togliMarchi(p, a);
  const dove = [1, 2, 3, 4].map(() => { a.r = Math.PI; usa(p, 'colpo_rapido', a.id); return mondo.isBehind(p, a); });
  verifica('il terzo colpo di fila la porta alle sue spalle, e il quarto incide due Marchi', !dove[0] && !dove[1] && dove[2] && mondo.marchiDi(a, p) === 5, `${dove.map((q) => q ? 'dietro' : 'davanti').join(', ')} · ${mondo.marchiDi(a, p)} Marchi`);
  p.immagine = null; p.immagineProssima = 0; Object.assign(p, { x: X, z: Z }); usa(p, 'colpo_rapido', a.id);
  const vita = p.hp; colpi.length = 0; mondo.mobAttack(a, p); mondo.mobAttack(a, p);
  verifica('appena svanita, i mostri colpiscono la sua immagine', p.hp === vita && colpi.filter((q) => q.im === 1).length === 2);
  adesso += 1200; p.evade = 0; mondo.mobAttack(a, p);
  verifica('dopo un momento la ritrovano', p.hp < vita); p.hp = p.maxHp;
  usa(p, 'colpo_rapido', m.id); verifica('l\'immagine non torna a ogni colpo', !(p.immagine > adesso));
  Object.assign(p, { x: a.x, z: a.z - 2 }); mondo.togliMarchi(p, a); mondo.mettiMarchi(p, a, 5, 10); a.maxHp = a.hp = 1e6;
  p.cds.passo_ombra = adesso + 7000; p.gcdUntil = 0; p.res = 100; mondo.onSkill(p, 'taglio_finale', a.id);
  verifica('il Morso le esce alle spalle, anche da vicino', mondo.isBehind(p, a) && vicina(a));
  verifica('e ogni Marchio scoppiato avvicina il Passo d\'Ombra', Math.abs(p.cds.passo_ombra - adesso - 2000) < 60, `${((p.cds.passo_ombra - adesso) / 1000).toFixed(1)} s`);
  const B = mondo.spawnMob('generale', X + 30, Z, null, true); fermi(B); B.r = Math.PI; Object.assign(p, { x: B.x, z: B.z - 3 }); const xb = p.x, zb = p.z;
  mondo.mettiMarchi(p, B, 5, 10); p.gcdUntil = 0; p.res = 100; mondo.onSkill(p, 'taglio_finale', B.id);
  verifica('a un boss no: lì dove stare lo decide chi gioca', B.d.boss && p.x === xb && p.z === zb && danni('taglio_finale', B).length > 0); mondo.remove(B);
  p.slancio = 0; mondo.recalc(p); const v0 = p.speed; p.slancio = 5; mondo.recalc(p);
  verifica('a Slancio pieno corre di più', p.speed / v0 > 1.1 && mondo.gcdMs(p) >= 850);
  esce(p);
  const q = chi('ombra', 'arco'), b = nemico(X, Z + 9, q); fermi(b); b.maxHp = b.hp = 1e6; const z = q.z;
  usa(q, 'freccia_piantata', b.id);
  verifica('con l\'arco si tira da dove si è', q.z === z);
  mondo.togliMarchi(q, b); mondo.mettiMarchi(q, b, 5, 10); q.terra = []; q.cds.ala_vento = adesso + 10000; q.gcdUntil = 0; q.res = 100; mondo.onSkill(q, 'richiamo', 0);
  verifica('ogni freccia richiamata avvicina l\'Ala di Vento', Math.abs(q.cds.ala_vento - adesso - 6000) < 60, `${((q.cds.ala_vento - adesso) / 1000).toFixed(1)} s`);
  esce(q);
}

console.log('La falce trascina il Mietitore');
{
  const p = chi('mietitore', 'messe'), a = nemico(X, Z + 8, p), m = nemico(X + 0.6, Z + 4, p);
  fermi(a, m); m.maxHp = m.hp = a.maxHp = a.hp = 1e6; colpi.length = 0;
  usa(p, 'primo_taglio', a.id);
  const sk = colpi.find((q) => q.k === 'sk' && q.sk === 'primo_taglio'), d = (e) => Math.hypot(p.x - e.x, p.z - e.z);
  verifica('il Primo Taglio lo porta dal nemico da 8 metri', d(a) < 3 && sk.pa === 1);
  verifica('chi sta sulla strada prende il filo e viene trascinato con lui', danni('primo_taglio', m).length === 1 && d(m) < 3 && sk.st && sk.st[0] === m.id, `a ${d(m).toFixed(1)} m`);
  const b = nemico(p.x + 5, p.z, p); fermi(b); b.maxHp = b.hp = 1e6; const era = d(b); usa(p, 'andana', a.id);
  verifica('l\'Andana li stringe attorno a lui', d(b) < era - 1 && d(b) > 1.5, `da ${era.toFixed(1)} a ${d(b).toFixed(1)} m`);
  p.slancio = 0; colpi.length = 0; usa(p, 'primo_taglio', a.id); const prima = danni('primo_taglio', m).length;
  p.slancio = 5; colpi.length = 0; usa(p, 'primo_taglio', a.id);
  verifica('a Slancio pieno la falce non si ferma sul primo', prima === 0 && danni('primo_taglio', m).length === 1 && danni('primo_taglio', m)[0].v < danni('primo_taglio', a)[0].v * 0.6, `${prima} poi ${danni('primo_taglio', m).map((q) => q.v)} contro ${danni('primo_taglio', a).map((q) => q.v)}, a ${Math.hypot(m.x - a.x, m.z - a.z).toFixed(1)} m`);
  verifica('ma il tempo globale resta il suo', mondo.gcdMs(p) >= 900);
  p.cds.balzo_corvo = adesso + 8000; a.hp = a.maxHp * 0.1; p.gcdUntil = 0; p.res = p.rmax; p.pts = 5; mondo.onSkill(p, 'decapitazione', a.id);
  verifica('una testa ridà il Balzo del Corvo', a.hp <= 0 && p.cds.balzo_corvo <= adesso);
  esce(p);
  const q = chi('mietitore', 'salasso'), n = nemico(X, Z + 11, q), n2 = nemico(X, Z + 6, q); fermi(n, n2); n.maxHp = n.hp = n2.maxHp = n2.hp = 1e6;
  const z = q.z; usa(q, 'vena_aperta', n2.id);
  verifica('la Vena Aperta da 6 metri non lo muove', q.z === z);
  usa(q, 'vena_aperta', n.id); const lontano = Math.hypot(q.x - n.x, q.z - n.z);
  verifica('da 11 il sangue lo tira, ma non fin sotto', lontano < 6 && lontano > 3, `a ${lontano.toFixed(1)} m`);
  q.cds.balzo_corvo = adesso + 9000; q.gcdUntil = 0; q.res = q.rmax; q.pts = 5; mondo.onSkill(q, 'luna_sangue', n.id);
  verifica('ogni ferito che la Luna prende avvicina il Balzo', q.cds.balzo_corvo - adesso < 9000 - 1100, `${((q.cds.balzo_corvo - adesso) / 1000).toFixed(1)} s`);
  q.hp = q.maxHp; passa(0.1); const v0 = q.speed; q.hp = q.maxHp * 0.4; passa(0.1);
  verifica('ferito corre di più', q.speed / v0 > 1.08, `+${Math.round((q.speed / v0 - 1) * 100)}%`);
  esce(q);
}

console.log('Via del Fulmine');
{
  const p = chi('lama', 'fulmine'), a = nemico(X, Z + 2, p), b = nemico(X + 2.6, Z + 1.5, p), c = nemico(X - 2.6, Z + 1.5, p);
  fermi(a, b, c);
  usa(p, 'folgorata', a.id);
  verifica('la Folgorata carica il nemico', mondo.marchiDi(a, p) === 1 && p.pts === 1 && danni('folgorata', b).length === 0);
  usa(p, 'folgorata', b.id); colpi.length = 0;
  usa(p, 'folgorata', c.id);
  verifica('e la folgore salta sugli altri carichi, più debole', danni('folgorata', a).length === 1 && danni('folgorata', b).length === 1 && danni('folgorata', a)[0].v < danni('folgorata', c)[0].v * 0.5, `${danni('folgorata', c)[0]?.v} → ${danni('folgorata', a)[0]?.v}`);
  colpi.length = 0;
  const [vicino, lontano] = [nemico(X + 1, Z + 4, p), nemico(X + 1, Z + 26, p)];
  usa(p, 'lama_tuono', c.id);
  verifica('la Lama del Tuono colpisce tutti i carichi e solo loro', [a, b, c].every((e) => danni('lama_tuono', e).length === 1 && !mondo.marchiDi(e, p)) && !danni('lama_tuono', vicino).length && !danni('lama_tuono', lontano).length && p.pts === 0);
  colpi.length = 0; usa(p, 'cavalca_fulmine', a.id);
  const f = colpi.find((m) => m.k === 'sk' && m.sk === 'cavalca_fulmine');
  verifica('il Cavalcafulmine attraversa quattro nemici diversi e li carica', new Set(f.a).size === 4 && f.via.length === 5 && f.a.every((id) => mondo.marchiDi(mondo.ents.get(id), p)), `${f.a.length} passaggi`);
  usa(p, 'carica', a.id); p.cds.carica = adesso + 9000;
  const d = nemico(X, Z + 2, p, 10); fermi(d); p.x = X; p.z = Z; p.gcdUntil = 0; p.res = 100; mondo.onSkill(p, 'folgorata', d.id);
  verifica('chi uccide ritrova la Carica pronta', d.hp <= 0 && p.cds.carica <= adesso);
  esce(p);
}

console.log('Via della Montagna');
{
  const p = chi('lama', 'montagna'), a = nemico(X, Z + 2, p), b = nemico(X + 2, Z + 3, p);
  p.pts = 0;
  passa(6);
  verifica('i colpi presi alzano pietre', p.pts >= 2, `${p.pts} in sei secondi`);
  verifica('e si vedono', colpi.some((m) => m.k === 'pietre' && m.n === p.pts));
  p.pts = 0; const nudo = mondo.mitigate(p, 1000, a).dmg; p.pts = 5; const coperto = mondo.mitigate(p, 1000, a).dmg;
  verifica('cinque pietre fermano un quarto dei danni', Math.abs(coperto / nudo - 0.75) < 0.02, `${nudo} → ${coperto}`);
  fermi(a, b);
  colpi.length = 0; usa(p, 'frana', a.id); const forte = danni('frana', a)[0].v;
  verifica('la Frana le scaglia: prende il bersaglio e chi gli sta vicino, e stordisce', danni('frana', b).length === 1 && p.pts === 0 && colpi.some((m) => m.k === 'stun' && m.d === a.id));
  colpi.length = 0; usa(p, 'frana', a.id);
  verifica('senza pietre fa molto meno', danni('frana', a)[0].v < forte * 0.6, `${forte} → ${danni('frana', a)[0].v}`);
  const l = nemico(X + 7, Z, null); p.pts = 4; colpi.length = 0;
  usa(p, 'radici_monte');
  verifica('le Radici le sbattono a terra: attirano tutti e danno la Pelle di Pietra', l.target === p.id && p.pts === 0 && p.buffs.some((q) => q.id === 'pelle_pietra') && colpi.find((m) => m.k === 'stun' && m.d === l.id)?.ms >= 1900);
  usa(p, 'cuore_monte'); passa(3.2);
  verifica('col Cuore di Pietra ne sale una al secondo', p.pts >= 3, `${p.pts}`);
  usa(p, 'monte_cade', a.id);
  verifica('la Montagna Cade lascia cinque pietre e una corazza', p.pts === 5 && p.shield >= p.maxHp * 0.17);
  esce(p);
}

console.log('Via dei Pugnali');
{
  const p = chi('ombra', 'pugnali'), a = nemico(X, Z + 2, p, 60), b = nemico(X + 2, Z + 3, p), c = nemico(X - 2, Z + 3, p);
  fermi(a, b, c);
  mondo.mettiMarchi(p, a, 5, 10); p.cds.passo_ombra = adesso + 5000; p.gcdUntil = 0; p.res = 100; mondo.onSkill(p, 'taglio_finale', a.id);
  verifica('il Morso che uccide passa il veleno ai vicini', a.hp <= 0 && mondo.marchiDi(b, p) === 2 && mondo.marchiDi(c, p) === 2 && b.dots.some((d) => d.sid === 'veleno'));
  verifica('e il Passo d\'Ombra torna pronto', p.cds.passo_ombra <= adesso);
  esce(p);
}

console.log("Via dell'Arco");
{
  const p = chi('ombra', 'arco'), a = nemico(X, Z + 14, p), b = nemico(X + 0.4, Z + 7, p), c = nemico(X + 9, Z + 7, p);
  fermi(a, b, c);
  usa(p, 'richiamo');
  verifica('senza frecce fuori il Richiamo non parte', !danni('richiamo').length && posta.some((m) => m.t === 'err' && /frecce/.test(m.m)));
  usa(p, 'freccia_piantata', a.id); usa(p, 'freccia_piantata', a.id); usa(p, 'freccia_piantata', a.id);
  verifica('le frecce restano piantate', mondo.marchiDi(a, p) === 3 && colpi.some((m) => m.k === 'marchi' && m.ti === 'frecce' && m.n === 3));
  colpi.length = 0; usa(p, 'richiamo');
  verifica('il Richiamo le strappa e trapassa chi sta in mezzo, non chi sta di lato', danni('richiamo', a).length === 1 && danni('richiamo', b).length === 1 && !danni('richiamo', c).length && !mondo.marchiDi(a, p), `${danni('richiamo', a)[0]?.v}, in mezzo ${danni('richiamo', b)[0]?.v}`);
  const d = nemico(X, Z + 12, p, 5); fermi(d); mondo.mettiMarchi(p, d, 2, 1); colpi.length = 0;
  usa(p, 'freccia_piantata', d.id);
  verifica('chi cade lascia le frecce per terra', d.hp <= 0 && p.terra.length === 1 && p.terra[0].n >= 2 && colpi.some((m) => m.k === 'terra'));
  passa(0.2); usa(p, 'richiamo');
  verifica('e anche quelle tornano', p.terra.length === 0 && colpi.some((m) => m.k === 'sk' && m.sk === 'richiamo' && m.q.some((v) => v[0] < 0)));
  usa(p, 'pioggia_frecce', a.id); passa(1.2);
  verifica('la Pioggia ne pianta quattro in chi prende e tre a terra', mondo.marchiDi(a, p) === 4 && p.terra.length === 3, `${mondo.marchiDi(a, p)} e ${p.terra.length}`);
  p.x = X; p.z = Z + 5; usa(p, 'ala_vento', b.id);
  const laccio = p.lacci[0]; b.stunUntil = 0; b.x = laccio.x; b.z = laccio.z; passa(0.5);
  verifica("l'Ala di Vento lascia un laccio che inchioda chi ci passa", !p.lacci.length && b.stunUntil > adesso);
  p.x = X; p.z = Z; colpi.length = 0; usa(p, 'cielo_frecce', a.id); passa(2.4);
  verifica('il Cielo Cade: quattro scrosci, poi tornano tutte da sole', danni('cielo_frecce', a).length === 4 && danni('richiamo', a).length >= 1);
  esce(p);
}

console.log('Via della Messe');
{
  const p = chi('mietitore', 'messe'), a = nemico(X, Z + 2, p, 1e5), b = nemico(X + 2, Z + 3, p, 1e5), c = nemico(X - 2, Z + 3, p, 1e5);
  fermi(a, b, c);
  p.pts = 5; usa(p, 'decapitazione', a.id);
  verifica('chi è intero non perde la testa', a.hp > 0 && p.pts === 0);
  a.hp = 2.9e4; b.hp = 2.5e4; colpi.length = 0; p.pts = 2; usa(p, 'decapitazione', a.id);
  verifica('sotto il 30% la Decapitazione uccide, e con lui i maturi attorno', a.hp <= 0 && b.hp <= 0 && c.hp > 0 && danni('decapitazione', a)[0].mz === 1);
  verifica('le teste rendono il Sangue e tre Teschi', p.pts === 3 && p.res >= p.rmax - 1, `${p.pts} Teschi, ${Math.round(p.res)} Sangue`);
  usa(p, 'luna_rossa'); c.hp = 4.8e4; usa(p, 'decapitazione', c.id);
  verifica('sotto la Luna Rossa basta metà della vita', c.hp <= 0);
  const g = nemico(X, Z + 2, p, 1e6, 'generale'); fermi(g); p.buffs = []; mondo.recalc(p); p.crit = 0;
  const m1 = (() => { let s = 0; for (let i = 0; i < 30; i++) { g.hp = 1e6; p.pts = 5; colpi.length = 0; g.squil = false; usa(p, 'decapitazione', g.id); s += danni('decapitazione', g)[0].v; } return s; })();
  const m2 = (() => { let s = 0; for (let i = 0; i < 30; i++) { g.hp = 2e5; p.pts = 5; colpi.length = 0; g.squil = false; usa(p, 'decapitazione', g.id); s += danni('decapitazione', g)[0].v; } return s; })();
  verifica('un boss maturo non muore sul colpo, ma lo sente il 60% in più', g.hp > 0 && m2 / m1 > 1.45 && m2 / m1 < 1.75, `×${(m2 / m1).toFixed(2)}`);
  pulisci();
  const l = [0, 1, 2, 3].map((i) => nemico(X + Math.cos(i * 1.6) * 8.5, Z + Math.sin(i * 1.6) * 8.5, p)); usa(p, 'sudario');
  verifica('il Covone li lega tutti ai piedi', l.every((m) => Math.hypot(m.x - p.x, m.z - p.z) < 4.2), l.map((m) => Math.hypot(m.x - p.x, m.z - p.z).toFixed(1)).join(' '));
  esce(p);
}

console.log('Via del Salasso');
{
  const p = chi('mietitore', 'salasso'), a = nemico(X, Z + 6, p), b = nemico(X + 3, Z + 7, p), c = nemico(X - 4, Z + 8, p);
  fermi(a, b, c); p.hp = p.maxHp;
  usa(p, 'vena_aperta', a.id);
  verifica('la Vena Aperta costa il 5% della vita e lascia il nemico ferito', Math.abs(p.hp / p.maxHp - 0.95) < 0.004 && mondo.sanguina(p, a), `${(p.hp / p.maxHp * 100).toFixed(1)}%`);
  const media = (quota) => { let s = 0; for (let i = 0; i < 40; i++) { p.hp = p.maxHp * quota; colpi.length = 0; p.pts = 0; usa(p, 'vena_aperta', a.id); s += danni('vena_aperta', a)[0].v; } return s / 40; };
  const pieno = media(1), poco = media(0.15);
  verifica('meno vita hai, più fai male', poco / pieno > 1.40 && poco / pieno < 1.62, `×${(poco / pieno).toFixed(2)} col 15% di vita`);
  p.hp = p.maxHp * 0.1; const v0 = p.hp; usa(p, 'vena_aperta', a.id);
  verifica('sotto il 12% il debito si sospende', p.hp >= v0 - 1);
  p.hp = p.maxHp * 0.4; mondo.applyDot(p, b, { id: 'ferita', dot: SKILLS.vena_aperta.dot }, 10, 0, p.atk, 0); colpi.length = 0; const v1 = p.hp; usa(p, 'luna_sangue', a.id);
  verifica('la Luna di Sangue passa sui feriti e basta, e cura', danni('luna_sangue', a).length === 1 && danni('luna_sangue', b).length === 1 && !danni('luna_sangue', c).length && p.hp > v1 + p.maxHp * 0.06, `+${((p.hp - v1) / p.maxHp * 100).toFixed(1)}%`);
  p.hp = p.maxHp * 0.97; colpi.length = 0; usa(p, 'patto_sangue');
  verifica('il Patto beve quello che resta e l\'avanzo diventa scudo', danni('patto_sangue', a).length === 1 && danni('patto_sangue', b).length === 1 && !mondo.sanguina(p, a) && p.shield > p.maxHp * 0.05, `scudo ${Math.round(p.shield)}`);
  p.hp = p.maxHp * 0.5; usa(p, 'marea_rossa', a.id); passa(1.6);
  verifica('la Marea Rossa ferisce tutti', [a, b, c].every((e) => mondo.sanguina(p, e)) && danni('marea_rossa', a).length === 4);
  esce(p);
}

console.log("Via dell'Ossario");
{
  const p = chi('negromante', 'ossario'), a = nemico(X, Z + 6, p), b = nemico(X + 8, Z + 6, p), c = nemico(X - 14, Z + 14, null);
  fermi(a, b);
  usa(p, 'evoca_servi');
  verifica('senza Ossa non si rialza nessuno', !p.servi);
  p.pts = 3; usa(p, 'evoca_servi');
  verifica('ogni Osso uno scheletro', p.servi.lista.length === 3 && p.pts === 0 && colpi.some((m) => m.k === 'servi' && m.su.length === 3));
  let chiamate = 0; const branco = mondo.chiamaBranco; mondo.chiamaBranco = () => { chiamate++; };
  a.chiamato = b.chiamato = false; usa(p, 'punta_osso', b.id); chiamate = 0; colpi.length = 0; passa(8);
  const S = VIE.ossario.motore.servi, atteso = 3 * (8 - 0.9) / S.ogni;
  verifica('colpiscono al loro ritmo chi hai indicato', Math.abs(danni('evoca_servi', b).filter((m) => m.i).length - atteso) <= 3 && !danni('evoca_servi', a).filter((m) => m.i).length, `${danni('evoca_servi', b).length} colpi, attesi ${atteso.toFixed(0)}`);
  verifica('e non svegliano nessuno', chiamate === 0 && !c.aggro.has(p.id));
  mondo.chiamaBranco = branco;
  p.pts = 5; usa(p, 'evoca_servi');
  verifica('al più cinque, e le Ossa che avanzano restano', p.servi.lista.length === 5 && p.pts === 3);
  colpi.length = 0; const altro = nemico(b.x + 2, b.z, p); fermi(altro); usa(p, 'fauci_tomba', b.id);
  verifica('le Fauci li fanno scoppiare tutti, e le Ossa restano', !p.servi && danni('fauci_tomba', b).length === 6 && danni('fauci_tomba', altro).length === 1 && p.pts === 3);
  p.pts = 0; const d = nemico(X, Z + 4, p, 5); usa(p, 'punta_osso', d.id);
  verifica('chi ti muore vicino lascia un Osso', d.hp <= 0 && p.pts === 2, `${p.pts}`);
  p.pts = 1; usa(p, 'evoca_servi'); passa(S.dur + 1.5);
  verifica('passato il loro tempo se ne vanno', !p.servi);
  esce(p);
}

console.log('Via del Trapasso');
{
  const p = chi('negromante', 'trapasso'), am = chi('lama', 'montagna', X + 4, Z);
  const l = [0, 1, 2, 3].map((i) => nemico(X - 3 + i * 2, Z + 7, p)); fermi(...l);
  mondo.alleato = (a, b) => [p, am].includes(a) && [p, am].includes(b);
  am.hp = am.maxHp * 0.3; let prima = am.hp;
  usa(p, 'filo_anime', l[0].id);
  verifica("il Filo lega il nemico", mondo.quantiFili(p) === 1 && colpi.some((m) => m.k === 'marchi' && m.ti === 'filo'));
  usa(p, 'filo_anime', l[0].id);
  verifica('quello che gli fai cura il più ferito', am.hp > prima + am.maxHp * 0.01, `+${Math.round(am.hp - prima)}`);
  prima = am.hp; am.crit = 0; mondo.hit(am, l[0], 2000, {}); const legato = am.hp - prima; prima = am.hp; mondo.hit(am, l[1], 2000, {});
  verifica('quello che gli fanno i compagni cura loro (e solo sui legati)', legato > 0 && am.hp === prima, `+${Math.round(legato)}`);
  usa(p, 'corteo_perduti', l[2].id); usa(p, 'filo_anime', l[3].id);
  verifica('al più tre fili insieme', mondo.quantiFili(p) === 3);
  p.hp = 1; am.hp = 1; p.pts = 0; let q0 = p.hp; prima = am.hp; usa(p, 'trasfusione', am.id);
  const suo = am.hp - prima, altri = p.hp - q0;
  verifica('la Trasfusione cura il compagno scelto e, per i fili, anche gli altri', suo > 0 && altri / suo > 0.5 && altri / suo < 0.7, `+${Math.round(suo)} e +${Math.round(altri)}`);
  mondo.togliMarchi(p, l[0]); usa(p, 'gabbia_ossa', am.id); l[0].stunUntil = 0; mondo.hit(l[0], am, 500, {}); if (!mondo.marchiDi(l[0], p)) mondo.hit(l[0], am, 500, {});
  verifica('chi colpisce la Gabbia resta legato', mondo.marchiDi(l[0], p) === 1);
  am.immortale = false; mondo.playerDie(am, { kind: 'env', id: 0, name: 'prova' }); usa(p, 'traghettatore'); 
  verifica('il Traghettatore riporta in piedi chi è caduto', !am.dead && am.hp > am.maxHp * 0.35);
  prima = am.hp; passa(2.6);
  verifica('e a ogni remata cura', am.hp > prima + am.maxHp * 0.1);
  mondo.removePlayer(am); esce(p);
}

console.log('Cambiare Via');
{
  const ch = newCharacter('Salvato', 'lama', 'fenice');
  Object.assign(ch, { id: conta++, lvl: 40, via: 'montagna', x: X, z: Z, skillPts: 0, skills: { squarcio: 8, affondo_ira: 4, martello_monte: 10, radici_monte: 6, giudizio_tuoni: 7, risveglio_drago: 3 } });
  ch.qb = [{ k: 's', id: 'fendente' }, { k: 's', id: 'squarcio' }, { k: 's', id: 'carica' }, { k: 's', id: 'martello_monte' }, { k: 's', id: 'radici_monte' }, { k: 's', id: 'risveglio_drago' }, { k: 's', id: 'grido_guerra' }, null, { k: 'i', id: 'ginseng_g' }, null];
  const p = mondo.addPlayer({ send(m) { if (m.t === 'err') posta.push(m); } }, ch);
  const barra = () => p.ch.qb.map((q) => (q ? q.id : '-')).join(' ');
  verifica('un salvataggio di prima ritrova le sue tecniche, col livello, nello stesso posto della barra', barra() === 'scossa_monte colpo_roccia carica frana radici_monte cuore_monte grido_guerra - ginseng_g -', barra());
  verifica('livelli tenuti, punti doppi resi', mondo.lvlOf(p, 'colpo_roccia') === 8 && mondo.lvlOf(p, 'frana') === 10 && mondo.lvlOf(p, 'monte_cade') === 7 && p.ch.skillPts === 3, `${p.ch.skillPts} punti resi`);
  posta.length = 0; mondo.onVia(p, 'fulmine');
  verifica('lontano dal Maestro non si cambia', p.ch.via === 'montagna' && posta.some((m) => /Maestro/.test(m.m)));
  const maestro = [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'maestro'); p.x = maestro.x + 1; p.z = maestro.z + 1; p.lastCombat = 0; mondo.onVia(p, 'fulmine');
  verifica('dal Maestro sì, e la barra resta in ordine', p.ch.via === 'fulmine' && barra() === 'cerchio_saette folgorata carica lama_tuono cavalca_fulmine risveglio_drago grido_guerra - ginseng_g -', barra());
  verifica('coi livelli di prima', mondo.lvlOf(p, 'folgorata') === 8 && mondo.lvlOf(p, 'cavalca_fulmine') === 6 && mondo.lvlOf(p, 'colpo_roccia') === 0);
}
{
  const ch = newCharacter('Annodata', 'negromante', 'drago');
  Object.assign(ch, { id: conta++, lvl: 40, via: 'trapasso', x: X, z: Z, skills: { filo_anime: 5, rete_anime: 9 } });
  ch.qb = ch.qb.map((q, i) => (i === 1 ? { k: 's', id: 'rete_anime' } : q));
  ch.equip.head = { id: 'elmo_drago', up: 12, r: 3 };
  const p = mondo.addPlayer({ send() {} }, ch), i = mondo.info(p);
  verifica("chi aveva la Rete d'Anime ritrova il Corteo dei Perduti, col livello e al suo posto", mondo.lvlOf(p, 'corteo_perduti') === 9 && p.ch.qb[1]?.id === 'corteo_perduti', p.ch.qb.map((q) => (q ? q.id : '-')).join(' '));
  verifica('del copricapo si sa anche quanto è potenziato', i.h === 'elmo_drago' && i.hu === 12 && i.hr === 3);
  esce(p);
}
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche riuscite`);
process.exit(fallite ? 1 : 0);

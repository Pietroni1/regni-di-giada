// Prova dei Segreti della Via (shared/segreti.js, server/segreti.js; progetto: note/segreti.md): dal livello 20 si sceglie come cambiano le proprie tecniche.
//  · i dati: tre per gradino, per ogni Via; i testi dicono i numeri veri; gioco.json porta le stesse voci;
//  · la scelta: livello, Via, fuori dal combattimento, una per gradino, si ritrova tornando alla Via; l'avviso, il Maestro;
//  · tutti e sessanta, uno per uno, in un mondo con l'orologio finto: con il Segreto succede, senza no.
// Uso: node tools/prove/segreti.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { SKILLS, ITEMS, VIE, CLASSES, BUFFS, SEGRETI, GRADINI, PER_SEGRETO, segretiPer, segretoVale, fondi, radiceDi, MANO } = await prendi('shared/data.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');
const { conRegola } = await prendi('server/segreti.js');

let fatte = 0, fallite = 0;
const provati = new Set();
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`);
}
// di un Segreto: il nome davanti, e si segna che è stato provato
function segreto(id, che, ok, extra = '') { provati.add(id); verifica(`${SEGRETI[id].nome}: ${che}`, ok, extra); }
const vicino = (a, b, tol) => Math.abs(a - b) <= tol;
const circa = (a, b, parte = 0.02) => Math.abs(a - b) <= Math.abs(b) * parte + 1;
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-segreti-'));
const ARMA = { fulmine: 'sword', montagna: 'sword', pugnali: 'daggers', arco: 'bow', messe: 'scythe', salasso: 'scythe', ossario: 'staff', trapasso: 'staff' };
const armaDi = (wt, liv) => Object.entries(ITEMS).filter(([, it]) => it.type === 'weapon' && it.wt === wt && it.lvl <= liv).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];

// ------------------------------------------------------------------ i dati
console.log('I dati');
{
  const guai = [], NUOVI = ['un_ago.motore.salto.torna', 'radici_lunghe.sk.radici_monte.stringe'];          // campi che esistono solo grazie al loro Segreto
  for (const v of Object.keys(VIE)) { const q = segretiPer(VIE[v].cls, v); for (const g of GRADINI) if (q[g].length !== 3) guai.push(`${v} ${g}: ${q[g].length}`); }
  verifica('ogni Via ne ha tre per gradino', !guai.length && Object.keys(SEGRETI).length === GRADINI.length * 3 * 8 - 12, guai.join(' · ') || `${Object.keys(SEGRETI).length} in tutto`);
  guai.length = 0;
  const PAROLE = { 2: 'due', 3: 'tre', 4: 'quattro', 5: 'cinque', 6: 'sei', 7: 'sette', 8: 'otto', 9: 'nove', 10: 'dieci' };
  const numeri = (id, desc, dove, base, pezzi) => {
    for (const [k, v] of Object.entries(pezzi)) {
      const qui = `${dove}.${k}`;
      if (!base || (!(k in base) && !NUOVI.includes(qui))) { guai.push(`${qui}: campo che non c'è`); continue; }
      if (v && typeof v === 'object' && !Array.isArray(v)) { if (!('per' in v) && !('piu' in v)) numeri(id, desc, qui, base[k], v); continue; }
      if (typeof v !== 'number' || ['vita', 'torna', 'stringe', 'marchi', 'raccoglie', 'cd', 'parte', 'ms', 'larga', 'passa'].includes(k) || (k === 'raggio' && v < 1)) continue;          // (questi li dice con altre parole)
      if (!desc.includes(String(v).replace('.', ',')) && !(PAROLE[v] && desc.toLowerCase().includes(PAROLE[v]))) guai.push(`${qui} = ${v}, e il testo non lo dice`);
    }
  };
  for (const [id, s] of Object.entries(SEGRETI)) {
    const cls = s.cls || VIE[s.via].cls;
    if (!SKILLS[s.tec] || SKILLS[s.tec].cls !== cls || (SKILLS[s.tec].via && SKILLS[s.tec].via !== s.via)) guai.push(`${id}: la tecnica ${s.tec} non è sua`);
    if (!s.nome || !/[.»]$/.test(s.desc) || !/[.»?]$/.test(s.detto) || !PER_SEGRETO[s.per]) guai.push(`${id}: testi`);
    if (!GRADINI.includes(s.liv)) guai.push(`${id}: gradino`);
    for (const q of ['motore', 'maestria', 'segni']) if (s[q]) numeri(id, s.desc, `${id}.${q}`, VIE[s.via][q], s[q]);
    for (const [sid, pezzi] of Object.entries(s.sk || {})) { if (!SKILLS[sid] || SKILLS[sid].cls !== cls) guai.push(`${id}: ${sid}`); else numeri(id, s.desc, `${id}.sk.${sid}`, SKILLS[sid], pezzi); }
    for (const [b, q] of Object.entries(s.durate || {})) if (!BUFFS[b] || !s.desc.includes(String(q))) guai.push(`${id}: durata di ${b}`);
    if (s.n && s.n.buff && !BUFFS[s.n.buff]) guai.push(`${id}: ${s.n.buff}`);
    if (!s.motore && !s.maestria && !s.segni && !s.sk && !s.durate && !conRegola(id)) guai.push(`${id}: non fa niente`);
    if (s.n && !conRegola(id)) guai.push(`${id}: ha numeri ma nessuna regola li legge`);
  }
  if (new Set(Object.values(SEGRETI).map((s) => s.nome)).size !== Object.keys(SEGRETI).length) guai.push('nomi ripetuti');
  if (new Set(Object.values(SEGRETI).map((s) => s.detto)).size !== Object.keys(SEGRETI).length) guai.push('detti ripetuti');
  verifica('ognuno cambia cose vere, sue, e il testo dice i numeri giusti', !guai.length, guai.slice(0, 8).join(' · '));
  const misto = Object.keys(VIE).filter((v) => { const q = segretiPer(VIE[v].cls, v); return !GRADINI.every((g) => new Set(q[g].map((id) => SEGRETI[id].per)).size === 3); });
  verifica('a ogni gradino i tre servono a cose diverse', !misto.length, misto.join(' · '));
  const base = VIE.pugnali.maestria, era = JSON.stringify(base);
  verifica('fondere non tocca i numeri di partenza', circa(fondi(base, SEGRETI.veleno_vecchio.maestria).veleno.mult[0], base.veleno.mult[0] * 1.5, 0.001) && JSON.stringify(base) === era);
  const dati = path.join(RADICE, 'godot/dati/gioco.json');
  if (fs.existsSync(dati)) verifica('gioco.json porta le stesse voci (npm run godot:dati)', JSON.stringify(JSON.parse(fs.readFileSync(dati, 'utf8')).SEGRETI) === JSON.stringify(SEGRETI));
}

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now, veroCaso = Math.random, veraSveglia = globalThis.setTimeout;
let adesso = veraOra();
Date.now = () => adesso;
globalThis.setTimeout = (f, ms, ...a) => (new Error().stack.includes('mano.js') ? 0 : veraSveglia(f, ms, ...a));
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
let quanti = 0;
const QUI = { x: -228, z: -228 };
function eroe(via, sg = [], { liv = 45, party = null } = {}) {
  const cls = VIE[via] ? VIE[via].cls : via, ch = newCharacter('Seg' + ++quanti, cls, 'fenice');
  Object.assign(ch, { id: 9500 + quanti, lvl: liv, via: VIE[via] ? via : null, ...QUI, sg: [].concat(sg) });
  for (const q of Object.values(SKILLS)) if (q.cls === cls) ch.skills[radiceDi(q.id)] = 10;
  ch.equip.weapon = makeEquip(armaDi(ARMA[via] || CLASSES[cls].weapons[0], liv), 0); ch.equip.weapon.b = [];
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); } }, ch);
  p.msg = msg; p.riparoFino = 0; p.r = 0; p.lastCombat = 0; if (party) p.party = party;
  p.fx = (k, f = () => true) => msg.filter((m) => m.t === 'fx' && m.k === k && f(m));
  p.vede = (id, f = () => true) => p.fx('segreto', (m) => m.g === id && f(m));
  p.errori = () => msg.filter((m) => m.t === 'err' || m.t === 'skfail').map((m) => m.m);
  return p;
}
const via = (...pp) => { for (const p of pp) mondo.removePlayer(p); };
const mostri = [];
function mostro(dx, dz, { hp = 1e6, contro = null, ty = 'soldato_terracotta', sveglio = true } = {}) {
  const m = mondo.spawnMob(ty, QUI.x + dx, QUI.z + dz, null, true);
  m.hp = m.maxHp = hp; m.stunUntil = adesso + 1e9; m.def = 0; if (contro && sveglio) m.aggro.set(contro.id, 1); mostri.push(m); return m;
}
const via_mostri = () => { for (const m of mostri.splice(0)) mondo.remove(m); };
function passa(p, ms) { const fine = adesso + ms; while (adesso < fine) { adesso = Math.min(fine, adesso + 5); mondo.updatePlayer(p, adesso, false, 0.005); } }
const pronto = (p) => { p.res = p.rmax; p.cds = {}; p.gcdUntil = 0; p.casting = null; };
function usa(p, sid, e) { pronto(p); mondo.onSkill(p, sid, e ? e.id : 0); if (p.casting) passa(p, p.casting.until - adesso + 5); }
const perso = (m) => 1e6 - m.hp;
const colpi = (p, sk, e) => p.fx('hit', (m) => m.sk === sk && (!e || m.d === e.id));
const uno = (p) => Math.max(p.atk, p.matk) * (1 + p.dmgPct / 100) * 1.0998;          // col caso finto ogni colpo è il più alto della sua forchetta
const mira = (p, x, z) => { p.x = QUI.x + x; p.z = QUI.z + z; };
// Quanto fa il primo colpo di una tecnica su un nemico messo lì apposta: con i Segreti, e senza.
function due(v, id, sid, { dz = 2, prima = () => {}, ty } = {}) {
  return [[], [id]].map((sg) => { const p = eroe(v, sg), a = mostro(0, dz, { contro: p, ty }); prima(p, a); p.msg.length = 0; usa(p, sid, a); const v0 = (colpi(p, sid, a)[0] || {}).v || 0; via(p); via_mostri(); return v0; });
}
// Un nemico lo colpisce: quanta vita perde.
function preso(p, m, quanto = 1000) { const h = p.hp; mondo.hit(m, p, quanto, {}); return h - p.hp; }
Math.random = () => 0.999;                                     // niente critici, niente lampi, danno sempre uguale

console.log('La scelta');
{
  const p = eroe('fulmine', [], { liv: 19 });
  mondo.onSegreto(p, 'affamata');
  verifica('sotto il livello del gradino non si sceglie', !p.ch.sg.length && p.errori().some((m) => m.includes('20')), p.errori().at(-1));
  p.msg.length = 0; mondo.command(p, '/exp 1'); p.gm = true; p.ch.exp = 0; mondo.gainExp(p, 1e9 > 0 ? (await prendi('shared/data.js')).expToNext(19) : 0);
  const avviso = p.msg.find((m) => m.t === 'sblocchi');
  verifica('al 20 l\'avviso dice che c\'è un Segreto da scegliere', p.lvl === 20 && avviso && avviso.m.some((q) => q.includes('Segreto')), avviso && avviso.m.find((q) => q.includes('Segreto')));
  verifica('… e il gradino aspetta', mondo.segretiLiberi(p).join() === '20');
  const maestro = [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'maestro' && e.kingdom === 'fenice'), era = { x: p.x, z: p.z };
  p.x = maestro.x; p.z = maestro.z; p.msg.length = 0; const mis = p.ch.mis; p.ch.mis = null; mondo.onNpc(p, maestro.id); p.ch.mis = mis;          // (se ha una missione da dare, prima quella)
  verifica('… il Maestro lo ricorda', p.msg.some((m) => m.t === 'dialog' && m.m.includes('segreti da dirti')));
  Object.assign(p, era);
  p.msg.length = 0; mondo.onSegreto(p, 'chi_tocca'); mondo.onSegreto(p, 'danza_larga'); mondo.onSegreto(p, 'sette_passaggi'); mondo.onSegreto(p, 'non_esiste');
  verifica('quelli di un\'altra Via, di un\'altra classe o più in alto no', !p.ch.sg.length && p.errori().length === 3, p.errori().join(' · '));
  p.lastCombat = adesso; mondo.onSegreto(p, 'affamata'); const no = p.ch.sg.length; p.lastCombat = 0;
  p.msg.length = 0; mondo.handle(p, { t: 'segreto', id: 'affamata' }); mondo.netTick();
  verifica('mentre si combatte no, appena finito sì', !no && p.ch.sg.join() === 'affamata' && p.msg.some((m) => m.t === 'segreto' && m.id === 'affamata') && p.vede('affamata', (m) => m.f === 'impara').length === 1);
  verifica('… e il client lo sa', p.msg.some((m) => m.t === 'me' && m.sg.join() === 'affamata'));
  mondo.onSegreto(p, 'un_ago');
  verifica('uno per gradino: il nuovo prende il posto dell\'altro', p.ch.sg.join() === 'un_ago' && mondo.motore(p).salto.torna === 26 && mondo.motore(p).salto.quanti === 3);
  mondo.command(p, '/level 40'); mondo.onSegreto(p, 'crepa'); mondo.onSegreto(p, 'sette_passaggi');
  verifica('se ne tengono tre', mondo.segretiAttivi(p).length === 3 && !mondo.segretiLiberi(p).length && mondo.tecnicaDi(p, 'cavalca_fulmine').salti === 7);
  mondo.cambiaVia(p, 'montagna');
  verifica('cambiata Via resta quello della classe, e gli altri due aspettano', mondo.segretiAttivi(p).join() === 'crepa' && mondo.segretiLiberi(p).join() === '20,40' && mondo.motore(p) === VIE.montagna.motore);
  mondo.tieniSegreto(p, 'pietre_pesanti');
  mondo.cambiaVia(p, 'fulmine');
  verifica('… e tornando indietro si ritrova tutto', mondo.segretiAttivi(p).sort().join() === 'crepa,sette_passaggi,un_ago' && p.ch.sg.includes('pietre_pesanti'));
  mondo.command(p, '/level 25');
  verifica('scesi di livello (Game Master) quelli più in alto tacciono', mondo.segretiAttivi(p).join() === 'un_ago' && mondo.tecnicaDi(p, 'cavalca_fulmine') === SKILLS.cavalca_fulmine);
  const q = eroe('lama', ['crepa'], { liv: 45 });
  verifica('senza una Via non ce n\'è', !mondo.segretiAttivi(q).length && !mondo.segretiLiberi(q).length && !segretoVale('crepa', 'lama', null, 45));
  via(p, q);
}
{
  // l'arma leggendaria e il Segreto cambiano la stessa tecnica: valgono tutti e due
  const p = eroe('fulmine', ['sempre_corsa']); p.ch.equip.weapon = makeEquip('spada_40', 4); p.ch.equip.weapon.an = 'passatuono'; mondo.recalc(p);
  const q = mondo.tecnicaDi(p, 'carica');
  verifica('con un\'arma leggendaria che cambia la stessa tecnica valgono tutti e due', q.cd === 7 && q.oltre === 4 && SKILLS.carica.cd === 12 && !SKILLS.carica.oltre);
  const a = mostro(0, 8, { contro: p }); usa(p, 'carica', a);
  verifica('… e la ricarica che vede il client è quella nuova', p.msg.some((m) => m.t === 'cd' && m.s === 'carica' && (m.ms === 7000 || m.tot === 7000)));
  mondo.comandoSegreto(p, 'tutti duelli');
  verifica('/segreto tutti duelli: per ogni gradino quello per i duelli', mondo.segretiAttivi(p).every((id) => SEGRETI[id].per === 'duelli') && mondo.segretiAttivi(p).length === 3, mondo.segretiAttivi(p).join(' · '));
  mondo.comandoSegreto(p, 'nessuno');
  verifica('/segreto nessuno: torna tutto com\'era', !p.ch.sg.length && mondo.tecnicaDi(p, 'cavalca_fulmine') === SKILLS.cavalca_fulmine);
  const q2 = eroe('pugnali', [], { liv: 30 }); q2.gm = true; mondo.comandoSegreto(q2, 'temporale');
  const arco = ITEMS[q2.ch.equip.weapon.id].wt; mondo.comandoSegreto(q2, 'danza_larga');
  verifica('/segreto porta con sé Via, livello e arma: quelli dell\'Arco mettono in mano un arco', arco === 'bow' && ITEMS[q2.ch.equip.weapon.id].wt === 'daggers' && q2.lvl === 40 && q2.ch.via === 'pugnali');
  via(p, q2); via_mostri();
}

console.log('Lama: Fulmine');
{
  const quanti_presi = (sg) => { const p = eroe('fulmine', sg), a = mostro(0, 2, { contro: p }), altri = Array.from({ length: 8 }, (_, i) => mostro(Math.sin(i) * 7, 6 + i * 0.7, { contro: p })); for (const e of [a, ...altri]) mondo.mettiMarchi(p, e, 1); p.pts = 0; usa(p, 'folgorata', a); const l = altri.filter((e) => perso(e) > 0), n = [l.length, perso(l[0]), p.pts]; via(p); via_mostri(); return n; }, [n0, n1] = [quanti_presi([]), quanti_presi(['affamata'])];
  segreto('affamata', 'la folgore ne prende sei, forte il doppio, e rende due Statiche in più', n0[0] === 3 && n1[0] === 6 && circa(n1[1], n0[1] * 2) && n0[2] === 1 && n1[2] === 3, `${n0} e ${n1}`);
  const p = eroe('fulmine', 'un_ago'), a = mostro(0, 2, { contro: p });
  usa(p, 'folgorata', a); p.msg.length = 0; usa(p, 'folgorata', a);
  const c = colpi(p, 'folgorata', a).map((m) => m.v);
  segreto('un_ago', 'su uno solo torna due volte', c.length === 3 && circa(c[1], c[0] * 0.44, 0.03) && circa(c[2], c[0] * 0.26, 0.03), c.join(' + '));
  const b = mostro(4, 4, { contro: p }); mondo.mettiMarchi(p, b, 1); p.msg.length = 0; usa(p, 'folgorata', a);
  verifica('… se ce n\'è un altro carico passa a lui, e basta', colpi(p, 'folgorata', a).length === 1 && colpi(p, 'folgorata', b).length === 1);
  via(p); via_mostri();
  const q = eroe('fulmine', 'passo_lungo'), s = eroe('fulmine'), l = mostro(0, 14.5, { contro: q }); q.hp = q.maxHp * 0.5; const h = q.hp;
  usa(s, 'folgorata', l); const senza = perso(l); usa(q, 'folgorata', l);
  segreto('passo_lungo', 'da 14 metri si arriva addosso, e si riprende vita', !senza && perso(l) > 0 && circa(q.hp - h, q.maxHp * 0.02), `${Math.round(q.hp - h)} su ${q.maxHp}`);
  via(q, s); via_mostri();
}
{
  const p = eroe('fulmine', ['sette_passaggi']), l = [0, 1, 2, 3, 4, 5, 6].map((i) => mostro(i % 2 ? 5 : -5, 4 + i * 2, { contro: p }));
  usa(p, 'cavalca_fulmine', l[0]); const f = p.fx('sk')[0];
  segreto('sette_passaggi', 'attraversa sette nemici', f.a.length === 7 && new Set(f.a).size === 7 && f.via.length === 8);
  via(p); via_mostri();
  const [senza, con] = due('fulmine', 'nel_lampo', 'lama_tuono', { prima: (q, a) => { usa(q, 'cavalca_fulmine', a); mira(q, 0, 0); q.pts = 0; } });
  segreto('nel_lampo', 'dopo il Cavalcafulmine la Lama del Tuono fa il 40% in più', vicino(con / senza, 1.4, 0.01), `${senza} e ${con}`);
  const tuono = (sg) => { const q = eroe('fulmine', sg), a = mostro(0, 3, { contro: q }), b = mostro(3, 5, { contro: q }); usa(q, 'cavalca_fulmine', a); mondo.mettiMarchi(q, b, 1); mira(q, 0, 0); q.pts = 0; q.msg.length = 0; usa(q, 'lama_tuono', a); const v = colpi(q, 'lama_tuono', b)[0].v; via(q); via_mostri(); return v; };
  verifica('… al bersaglio soltanto: gli altri carichi prendono come prima', tuono([]) === tuono(['nel_lampo']));
  const q = eroe('fulmine', 'nel_lampo'), a = mostro(0, 3, { contro: q }); usa(q, 'cavalca_fulmine', a); const acceso = q.buffs.some((b) => b.id === 'nel_lampo'); usa(q, 'folgorata', a); const ancora = q.buffs.some((b) => b.id === 'nel_lampo'); usa(q, 'lama_tuono', a);
  verifica('… solo lei, e una volta sola', acceso && ancora && !q.buffs.some((b) => b.id === 'nel_lampo'));
  via(q); via_mostri();
  const r = eroe('fulmine', 'pelle_folgore'), m = mostro(0, 3, { contro: r }); const pieno = preso(r, m, 400); usa(r, 'cavalca_fulmine', m); const meno = preso(r, m, 400); passa(r, 3100); const poi = preso(r, m, 400);
  segreto('pelle_folgore', 'per un paio di secondi il 30% in meno', circa(meno, pieno * 0.7) && circa(poi, pieno), `${pieno}, ${meno}, ${poi}`);
  via(r); via_mostri();
}

console.log('Lama: Montagna');
{
  const con = (sg) => { const p = eroe('montagna', sg), m = mostro(0, 3, { contro: p }); p.pts = 0; p.pietraAt = adesso + 1e9; const v0 = preso(p, m); p.pts = 5; const v5 = preso(p, m); via(p); via_mostri(); return v5 / v0; };
  segreto('pietre_pesanti', 'cinque pietre fermano il 35%', vicino(con([]), 0.75, 0.01) && vicino(con(['pietre_pesanti']), 0.65, 0.01));
  const p = eroe('montagna', 'chi_tocca'), a = mostro(0, 3, { contro: p });
  preso(p, a, 200); const prima = perso(a); passa(p, 200); const v = colpi(p, 'segreto_chi_tocca', a);
  segreto('chi_tocca', 'chi alza una pietra prende la scheggia', !prima && v.length === 1 && circa(v[0].v, uno(p) * 0.66) && p.pts === 1);
  preso(p, a, 200); passa(p, 200);
  verifica('… non a ogni colpo: solo quando si alza una pietra', colpi(p, 'segreto_chi_tocca').length === 1);
  via(p); via_mostri();
  const q = eroe('montagna', 'punto_debole'), b = mostro(0, 2, { contro: q }), c = mostro(1.5, 2, { contro: q });
  for (let i = 0; i < 8; i++) usa(q, 'colpo_roccia', b);
  const l = colpi(q, 'colpo_roccia', b).map((m) => m.v); usa(q, 'colpo_roccia', c); usa(q, 'colpo_roccia', b); const da_capo = colpi(q, 'colpo_roccia', b).at(-1).v;
  segreto('punto_debole', 'ogni colpo di fila fa il 5% in più, fino al 25', vicino(l[1] / l[0], 1.05, 0.005) && vicino(l[5] / l[0], 1.25, 0.005) && l[7] === l[5] && da_capo === l[0], l.join(' '));
  via(q); via_mostri();
}
{
  const p = eroe('montagna', 'radici_lunghe'), a = mostro(0, 11.5, { contro: p }), s = eroe('montagna'); p.pts = 5;
  usa(s, 'radici_monte'); const senza = perso(a), z = a.z; usa(p, 'radici_monte');
  segreto('radici_lunghe', 'arrivano a 12 metri e tirano di due', !senza && perso(a) > 0 && vicino(z - a.z, 2, 0.2), `${(z - a.z).toFixed(1)} m`);
  via(p, s); via_mostri();
  const post = (sg, pts) => { const q = eroe('montagna', sg), e = mostro(0, 3, { contro: q, ty: 'fantoccio' }); q.pts = pts; const era = e.post; usa(q, 'radici_monte'); const v = era - e.post; via(q); via_mostri(); return v; };
  segreto('fino_osso', 'tolgono Postura: 10, e 12 per pietra', post([], 5) === 0 && post(['fino_osso'], 0) === 10 && post(['fino_osso'], 5) === 70, `${post(['fino_osso'], 5)} con cinque pietre`);
  const r = eroe('montagna', 'non_mi_sposti'); usa(r, 'radici_monte'); const b = r.buffs.find((q) => q.id === 'pelle_pietra');
  segreto('non_mi_sposti', 'Pelle di Pietra per 12 secondi, Radici ogni 13', b.until - adesso === 12000 && r.cds.radici_monte - adesso === 13000);
  via(r);
}
{
  const p = eroe('fulmine', 'crepa'), a = mostro(0, 8, { contro: p }), b = mostro(3, 8, { contro: p }), o = eroe('fulmine');
  usa(p, 'carica', a);
  segreto('crepa', 'chi è preso dalla Carica subisce il 12% in più, da chi gliel\'ha data', mondo.vulnFrom(a, p) === 12 && !mondo.vulnFrom(b, p) && !mondo.vulnFrom(a, o) && p.fx('aff', (m) => m.a === 'crepa' && m.d === a.id).length === 1);
  passa(p, 6100); a.debuffs = a.debuffs.filter((d) => d.until > adesso);
  verifica('… per sei secondi', !mondo.vulnFrom(a, p));
  via(p, o); via_mostri();
  const q = eroe('montagna', 'sempre_corsa'), c = mostro(0, 8, { contro: q }); usa(q, 'carica', c);
  segreto('sempre_corsa', 'la Carica torna in 7 secondi', q.cds.carica - adesso === 7000);
  via(q); via_mostri();
  const r = eroe('montagna', 'seconda_pelle'); r.hp = r.maxHp * 0.36; passa(r, 20); const no = r.shield; r.hp = r.maxHp * 0.34; passa(r, 20); const s = r.shield; r.shield = 0; passa(r, 20); const ancora = r.shield; passa(r, 60000); const poi = r.shield;
  segreto('seconda_pelle', 'sotto il 35% uno scudo di un quarto della vita, una volta al minuto', !no && circa(s, r.maxHp * 0.25) && !ancora && circa(poi, r.maxHp * 0.25));
  via(r);
}

console.log('Ombra: Pugnali');
{
  const veleno = (sg) => { const p = eroe('pugnali', sg), a = mostro(0, 2, { contro: p }); mondo.mettiMarchi(p, a, 1, 10); const d = a.dots[0], v = [d.dmg, d.until - adesso, d.every]; via(p); via_mostri(); return v; }, [n, v] = [veleno([]), veleno(['veleno_vecchio'])];
  segreto('veleno_vecchio', 'morde ogni secondo, in tutto una volta e mezza, per 14 secondi', vicino(v[0] / v[2] / (n[0] / n[2]), 1.5, 0.02) && v[2] === 1000 && n[1] === 10000 && v[1] === 14000, `${n} e ${v}`);
  const marchi = (sg) => { const p = eroe('pugnali', sg), a = mostro(0, 2, { contro: p }); a.r = 0; mira(p, 0, 0); usa(p, 'colpo_rapido', a); const q = mondo.marchiDi(a, p); via(p); via_mostri(); return q; };
  segreto('lingua_doppia', 'alle spalle tre Marchi', marchi([]) === 2 && marchi(['lingua_doppia']) === 3, `${marchi([])} e ${marchi(['lingua_doppia'])}`);
  const p = eroe('pugnali', 'fumo_addosso'), a = mostro(0, 8, { contro: p }); const pieno = preso(p, a, 400); usa(p, 'passo_ombra', a); const meno = preso(p, a, 400); passa(p, 2100); const poi = preso(p, a, 400);
  segreto('fumo_addosso', 'riapparso, per due secondi il 25% in meno', circa(meno, pieno * 0.75) && circa(poi, pieno), `${pieno}, ${meno}, ${poi}`);
  p.buffs = []; mondo.recalc(p); usa(p, 'colpo_gola', a);
  verifica('… un colpo da fermi no', !p.buffs.some((b) => b.id === 'fumo_addosso'));
  via(p); via_mostri();
}
{
  const danza = (sg, altri) => { const p = eroe('pugnali', sg), a = mostro(0, 2, { contro: p }), b = altri ? mostro(0, 2 + altri, { contro: p }) : null; usa(p, 'danza_lame', a); passa(p, 1600); const q = { a: colpi(p, 'danza_lame', a).map((m) => m.v), b: b ? colpi(p, 'danza_lame', b).length : 0, m: mondo.marchiDi(a, p), una: p.fx('marchi', (m) => m.d === a.id)[0].n }; via(p); via_mostri(); return q; };
  const [s, l] = [danza([], 7), danza(['danza_larga'], 7)];
  segreto('danza_larga', 'cinque fendenti fino a 8 metri', s.a.length === 4 && s.b === 0 && l.a.length === 5 && l.b === 5);
  const [n, q, d] = [danza([]), danza(['quattr_occhi']), danza(['quattr_occhi'], 3)];
  segreto('quattr_occhi', 'da soli ogni fendente fa l\'80% in più e incide due Marchi', q.a.length === 4 && q.a.every((v, i) => circa(v, n.a[i] * 1.8)) && q.una === 2 && n.una === 1 && q.m === 5, `${n.a} e ${q.a}`);
  verifica('… in due no', circa(d.a[0], n.a[0]) && d.una === 1);
  const p = eroe('pugnali', 'fuori_scena'), a = mostro(0, 2, { contro: p }); const pieno = preso(p, a, 400); usa(p, 'danza_lame', a); passa(p, 1500); const meno = preso(p, a, 400); passa(p, 1600); const poi = preso(p, a, 400);
  segreto('fuori_scena', 'durante la Danza il 70% in meno', circa(meno, pieno * 0.3) && circa(poi, pieno), `${pieno}, ${meno}, ${poi}`);
  via(p); via_mostri();
}

console.log('Ombra: Arco');
{
  const p = eroe('arco', 'punta_lunga'), a = mostro(0, 9, { contro: p }), b = mostro(0.3, 14, { contro: p }), l = mostro(0, 15), f = mostro(5, 13, { contro: p });
  usa(p, 'freccia_piantata', a); const va = colpi(p, 'freccia_piantata', a)[0].v, vb = colpi(p, 'freccia_piantata', b);
  segreto('punta_lunga', 'chi sta dietro prende metà e resta con una freccia', vb.length === 1 && circa(vb[0].v, va * 0.5, 0.15) && mondo.marchiDi(b, p) === 1 && !perso(f) && p.vede('punta_lunga')[0].su.length === 1, `${va} e ${vb.map((m) => m.v)}`);
  verifica('… chi dorme là dietro non si sveglia', !perso(l) && !l.aggro.size);
  via(p); via_mostri();
  const [senza, con] = due('arco', 'occhio_lungo', 'freccia_piantata', { dz: 12, ty: 'fantoccio' }), [sv, cv] = due('arco', 'occhio_lungo', 'freccia_piantata', { dz: 5, ty: 'fantoccio' }), [sm, cm] = due('arco', 'occhio_lungo', 'freccia_piantata', { dz: 12 });
  segreto('occhio_lungo', 'da lontano, ai più grossi, il 20% invece del 12', vicino(con / senza, 1.2 / 1.12, 0.005) && sv === cv && sm === cm, `${senza} e ${con}`);
  const ala = (sg) => { const q = eroe('arco', sg), e = mostro(0, 9, { contro: q }); mondo.mettiMarchi(q, e, 5); q.cds.ala_vento = adesso + 15000; q.res = q.rmax; mondo.onSkill(q, 'richiamo', 0); const v = 15000 - (q.cds.ala_vento - adesso); via(q); via_mostri(); return v; };
  segreto('vento_ritorno', 'cinque frecce tolgono otto secondi all\'Ala di Vento', vicino(ala([]), 4000, 2) && vicino(ala(['vento_ritorno']), 8000, 2), `${ala([])} e ${ala(['vento_ritorno'])} ms`);
}
{
  const pioggia = (sg) => { const p = eroe('arco', sg), a = mostro(0, 9, { contro: p }), b = mostro(4.5, 9, { contro: p }), l = mostro(0, 16.5, { contro: p }); usa(p, 'pioggia_frecce', a); passa(p, 2600); const q = { a: colpi(p, 'pioggia_frecce', a).map((m) => m.v), b: colpi(p, 'pioggia_frecce', b).length, l: colpi(p, 'pioggia_frecce', l).length, terra: p.terra.length }; via(p); via_mostri(); return q; };
  const n = pioggia([]), t = pioggia(['temporale']), g = pioggia(['grandine']);
  segreto('temporale', 'cinque scrosci un po\' più leggeri, fino a 8 metri', n.a.length === 4 && !n.l && t.a.length === 5 && t.l === 5 && circa(t.a[0], n.a[0] * 0.88), `${n.a[0]} e ${t.a[0]}`);
  segreto('grandine', 'stretta a 3 metri, il 25% più forte', g.a.length === 4 && n.b === 4 && !g.b && g.a.every((v, i) => circa(v, n.a[i] * 1.25)), `${n.a[0]} e ${g.a[0]}`);
  const p = eroe('arco', 'selva_aste'), a = mostro(0, 9, { contro: p });
  usa(p, 'pioggia_frecce', a); passa(p, 4500); const q = p.terra[0], e = mostro(0, 0, { contro: p }), l = mostro(0, 0), f = mostro(9, -9, { contro: p }); e.x = l.x = q.x; e.z = l.z = q.z + 0.5; passa(p, 500);
  segreto('selva_aste', 'sei frecce a terra, e chi ci passa rallenta', n.terra === 3 && p.terra.length === 6 && e.slowUntil > adesso && !((l.slowUntil || 0) > adesso) && !((f.slowUntil || 0) > adesso));
  via(p); via_mostri();
}
{
  const p = eroe('arco', 'gola_aperta'), a = mostro(0, 6, { contro: p }); usa(p, 'colpo_gola', a);
  segreto('gola_aperta', 'anche con l\'arco: il 12% in più per sei secondi', mondo.vulnFrom(a, p) === 12 && a.debuffs[0].until - adesso === 6000);
  via(p); via_mostri();
  const q = eroe('pugnali', 'due_passi'), r = eroe('arco', 'due_passi'), b = mostro(0, 8, { contro: q }); b.aggro.set(r.id, 1); usa(q, 'passo_ombra', b); usa(r, 'ala_vento', b);
  segreto('due_passi', 'Passo d\'Ombra ogni 5, Ala di Vento ogni 12', q.cds.passo_ombra - adesso === 5000 && r.cds.ala_vento - adesso === 12000);
  via(q, r); via_mostri();
  const s = eroe('pugnali', 'non_cero'), m = mostro(0, 2, { contro: s }); s.hp = s.maxHp * 0.4;
  const poco = preso(s, m, 100), h = s.hp; preso(s, m, 1e6); const salvo = s.hp === h && s.vede('non_cero').length === 1; preso(s, m, 1e6); const ancora = s.hp === h; passa(s, 1600); s.hp = s.maxHp * 0.4; preso(s, m, s.maxHp * 0.4); const dopo = s.hp / s.maxHp;
  segreto('non_cero', 'il colpo che porta sotto un quarto prende un\'ombra', poco > 0 && salvo && ancora);
  verifica('… per un secondo e mezzo niente tocca, poi serve un minuto abbondante', dopo < 0.25 || s.dead, s.dead ? 'caduta' : Math.round(dopo * 100) + '%');
  if (!s.dead) { passa(s, 75000); s.hp = s.maxHp * 0.4; preso(s, m, 1e6); verifica('… e poi torna', !s.dead && s.vede('non_cero').length === 2); }
  via(s); via_mostri();
}

console.log('Mietitore: Messe');
{
  const giro = (sg) => { const p = eroe('messe', sg), a = mostro(0, 3, { contro: p }), b = mostro(6.9, 0.5, { contro: p }), x = b.x; usa(p, 'andana', a); const q = [perso(b) > 0, x - b.x]; via(p); via_mostri(); return q; };
  const [n, l] = [giro([]), giro(['falce_larga'])];
  segreto('falce_larga', 'falcia a 7,5 metri e stringe di più', !n[0] && l[0] && vicino(l[1], 2.6, 0.2), `tirato di ${l[1].toFixed(1)} m`);
  const p = eroe('messe', 'occhio_boia'), o = eroe('messe'), a = mostro(0, 2, { contro: p }), g = mostro(2, 2, { contro: p, ty: 'fantoccio' }); a.hp = g.hp = 4.4e5;
  segreto('occhio_boia', 'i più grossi sono maturi sotto il 45%', mondo.maturo(p, g) && !mondo.maturo(o, g) && !mondo.maturo(p, a));
  mondo.remove(a); p.pts = o.pts = 5; usa(p, 'decapitazione', g); const v = colpi(p, 'decapitazione', g)[0].v; g.hp = 4.4e5; mira(o, 0, 0); usa(o, 'decapitazione', g);
  verifica('… e la Decapitazione gli fa il 60% in più', vicino(v / colpi(o, 'decapitazione', g).at(-1).v, 1.6, 0.02), `${colpi(o, 'decapitazione', g).at(-1).v} e ${v}`);
  via(p, o); via_mostri();
  const q = eroe('messe', 'pane_rosso'), b = mostro(0, 2, { contro: q }), c = mostro(2, 3, { contro: q }), d = mostro(-2, 3, { contro: q }); b.hp = c.hp = 2e5; q.hp = q.maxHp * 0.3; const h = q.hp; usa(q, 'decapitazione', b);
  segreto('pane_rosso', 'due teste, il 10% della vita', b.hp <= 0 && c.hp <= 0 && d.hp > 0 && circa(q.hp - h, q.maxHp * 0.1), `${Math.round((q.hp - h) / q.maxHp * 100)}%`);
  via(q); via_mostri();
}
{
  const p = eroe('messe', 'covone_grande'), s = eroe('messe'), a = mostro(0, 15, { contro: p }), g = mostro(3, 5, { contro: p, ty: 'fantoccio' });
  usa(s, 'sudario'); const lontano = perso(a); usa(p, 'sudario'); a.hp = g.hp = 4.4e5;
  segreto('covone_grande', 'raccoglie fino a 16 metri, e chi ci finisce dentro è maturo sotto il 45%', !lontano && Math.hypot(a.x - p.x, a.z - p.z) < 5 && mondo.maturo(p, a) && !mondo.maturo(s, a) && !mondo.maturo(p, g));
  usa(p, 'decapitazione', a);
  verifica('… e la testa cade davvero', a.hp <= 0);
  const b = mostro(3, 5, { contro: p }); usa(p, 'sudario'); b.hp = 4.4e5; passa(p, 8100);
  verifica('… per otto secondi', !mondo.maturo(p, b));
  via(p, s); via_mostri();
  const q = eroe('messe', 'nodo'), h = mostro(0, 5, { contro: q, ty: 'fantoccio' }), m = mostro(3, 5, { contro: q }); usa(q, 'sudario');
  segreto('nodo', 'chi non si trascina resta annodato, il 16% in più per otto secondi', mondo.vulnFrom(h, q) === 16 && !mondo.vulnFrom(m, q) && h.debuffs[0].until - adesso === 8000);
  via(q); via_mostri();
  const r = eroe('messe', 'catene_strette'); usa(r, 'sudario');
  segreto('catene_strette', 'dodici secondi, e torna in 17', r.buffs.find((b) => b.id === 'sudario').until - adesso === 12000 && r.cds.sudario - adesso === 17000);
  via(r);
}

console.log('Mietitore: Salasso');
{
  const p = eroe('salasso', 'cerchio_largo'), s = eroe('salasso'), a = mostro(0, 7.6, { contro: p }), l = mostro(0, 12, { contro: p });
  usa(s, 'cerchio_sangue'); const senza = perso(a); usa(p, 'cerchio_sangue');
  segreto('cerchio_largo', 'arriva a 8 metri', !senza && perso(a) > 0);
  mondo.remove(a); mira(p, 0, 0); usa(p, 'cerchio_sangue', l);
  verifica('… e da 11 tira in mezzo a loro', perso(l) > 0 && p.z > QUI.z + 4, `${(p.z - QUI.z).toFixed(1)} m fatti`);
  via(p, s); via_mostri();
  const costo = (sg) => { const q = eroe('salasso', sg), b = mostro(0, 3, { contro: q }), h = q.hp; usa(q, 'vena_aperta', b); const v = [(h - q.hp) / q.maxHp * 100, colpi(q, 'vena_aperta', b)[0].v]; const h2 = q.hp; usa(q, 'cerchio_sangue'); v.push((h2 - q.hp) / q.maxHp * 100); via(q); via_mostri(); return v; };
  const [n, c, t] = [costo([]), costo(['sangue_caro']), costo(['sangue_tirchio'])];
  segreto('sangue_caro', 'costa il 7% e fa il 5% in più', vicino(n[0], 5, 0.05) && vicino(c[0], 7, 0.05) && c[1] / n[1] > 1.05 && c[1] / n[1] < 1.08, `${n[1]} e ${c[1]} (chi ha meno vita fa più male)`);
  segreto('sangue_tirchio', 'costano metà', vicino(t[0], 2.5, 0.05) && vicino(n[2], 6, 0.05) && vicino(t[2], 3, 0.05));
}
{
  const p = eroe('salasso', 'coppa_comune', { party: 7 }), q = eroe('montagna', [], { party: 7 }), a = mostro(0, 4, { contro: p });
  mondo.parties.set(7, { id: 7, leader: p.id, members: [p.id, q.id] }); q.x += 5; p.hp = p.maxHp * 0.3; q.hp = q.maxHp * 0.3; mondo.ferisci(p, a); const [h, k] = [p.hp, q.hp]; usa(p, 'patto_sangue');
  segreto('coppa_comune', 'il compagno beve la metà', p.hp > h && circa(q.hp - k, (p.hp - h) / 2, 0.02), `${Math.round(p.hp - h)} e ${Math.round(q.hp - k)}`);
  via(p, q); via_mostri();
  const beve = (sg, dopo = 0) => { const r = eroe('salasso', sg), b = mostro(0, 4, { contro: r }); mondo.ferisci(r, b); usa(r, 'patto_sangue'); r.shield = 0; if (dopo) passa(r, dopo); r.hp = r.maxHp; r.msg.length = 0; usa(r, 'uncino', b); const v = colpi(r, 'uncino', b)[0].v; via(r); via_mostri(); return v; };
  segreto('coppa_piena', 'per tre secondi si colpisce come in fin di vita', vicino(beve(['coppa_piena']) / beve([]), 1.6, 0.02) && beve(['coppa_piena'], 3100) === beve([]), `${beve([])} e ${beve(['coppa_piena'])}`);
  const molti = (sg, vita = 1) => { const r = eroe('salasso', sg); r.hp = r.maxHp * vita; const l = [0, 1, 2, 3, 4].map((i) => mostro(i - 2, 5, { contro: r })); for (const e of l) mondo.ferisci(r, e); usa(r, 'patto_sangue'); const v = r.shield / r.maxHp * 100; via(r); via_mostri(); return v; };
  segreto('crosta', 'metà di quello che si beve resta addosso, fino al 35%', vicino(molti([]), 15, 0.1) && vicino(molti(['crosta']), 34.5, 0.6) && molti([], 0.3) === 0 && vicino(molti(['crosta'], 0.3), 11.5, 0.2), `a vita piena ${molti([]).toFixed(0)}% e ${molti(['crosta']).toFixed(0)}%, da feriti ${molti([], 0.3).toFixed(0)}% e ${molti(['crosta'], 0.3).toFixed(1)}%`);
}
{
  const p = eroe('messe', 'tre_punte'), a = mostro(0, 9, { contro: p }), b = mostro(3, 10, { contro: p }), c = mostro(-3, 10, { contro: p }), d = mostro(6, 13, { contro: p }), l = mostro(1, 9.5);
  usa(p, 'uncino', a);
  segreto('tre_punte', 'ne tira altri due, e chi è preso subisce il 12% in più', [a, b, c].every((e) => Math.hypot(e.x - p.x, e.z - p.z) < 5 && perso(e) > 0 && mondo.vulnFrom(e, p) === 12) && !perso(d) && !perso(l) && p.vede('tre_punte')[0].su.length === 2);
  via(p); via_mostri();
  const q = eroe('salasso', 'ali_larghe'), e = mostro(0, 19, { contro: q }); usa(q, 'balzo_corvo', e);
  segreto('ali_larghe', 'si balza da 18 metri, ogni 7 secondi', perso(e) > 0 && q.cds.balzo_corvo - adesso === 7000);
  via(q); via_mostri();
  const r = eroe('messe', 'pelle_dura'), m = mostro(0, 3, { contro: r }); r.hp = r.maxHp * 0.45; const pieno = preso(r, m, 300); r.hp = r.maxHp * 0.39; const meno = preso(r, m, 300);
  segreto('pelle_dura', 'sotto il 40% di vita un quarto in meno', circa(meno, pieno * 0.75), `${pieno} e ${meno}`);
  via(r); via_mostri();
}

console.log('Negromante: Ossario');
{
  const p = eroe('ossario', 'terra_grassa'), a = mostro(0, 9, { contro: p }), b = mostro(6.2, 9, { contro: p }), c = mostro(-6.2, 9, { contro: p }); p.pts = 0; usa(p, 'eruzione_ossa', a);
  segreto('terra_grassa', 'copre 6,5 metri, e tre nemici rendono tre Ossa', perso(b) > 0 && perso(c) > 0 && p.pts === 3, `${p.pts} Ossa`);
  via(p); via_mostri();
  const servo = (sg) => { const q = eroe('ossario', sg), e = mostro(0, 6, { contro: q }); mondo.rialzaGratis(q, 1); usa(q, 'punta_osso', e); q.msg.length = 0; passa(q, 8500); const v = colpi(q, 'evoca_servi', e).map((m) => m.v); via(q); via_mostri(); return v; };
  const [n, d, f] = [servo([]), servo(['dito_puntato']), servo(['fretta_morti'])];
  segreto('dito_puntato', 'gli scheletri fanno il 90% in più a chi si indica', vicino(d[0] / n[0], 1.9 / 1.25, 0.02), `${n[0]} e ${d[0]}`);
  segreto('fretta_morti', 'un colpo ogni 1,2 secondi', f.length > n.length && f.length >= 7 && n.length <= 6 && f[0] === n[0], `${n.length} e ${f.length} colpi`);
  const para = (sg) => { const q = eroe('ossario', sg), e = mostro(0, 6, { contro: q }), v0 = preso(q, e, 300); mondo.rialzaGratis(q, 5); const v = preso(q, e, 300) / v0; via(q); via_mostri(); return v; };
  segreto('guardia_ossa', 'cinque scheletri fermano il 45%', vicino(para([]), 0.8, 0.01) && vicino(para(['guardia_ossa']), 0.55, 0.01));
}
{
  const p = eroe('ossario', 'non_restano'), a = mostro(0, 6, { contro: p, hp: 10 }), b = mostro(0, 7, { contro: p }); mondo.rialzaGratis(p, 3); usa(p, 'fauci_tomba', a); const subito = p.servi ? p.servi.lista.length : 0; passa(p, 850);
  segreto('non_restano', 'se uccidono, uno si rialza', !subito && p.servi && p.servi.lista.length === 1);
  p.servi = null; usa(p, 'fauci_tomba', b); passa(p, 850);
  verifica('… se non uccidono no', !p.servi);
  via(p); via_mostri();
  const q = eroe('ossario', 'posto_tuo'), m = mostro(0, 3, { contro: q }); mondo.rialzaGratis(q, 3); q.hp = q.maxHp * 0.5; const h = q.hp; preso(q, m, 1e6); const uno_in_meno = q.hp === h && q.servi.lista.length === 2 && q.fx('servi', (x) => x.giu).length === 1; q.immortale = true; preso(q, m, 1e6); const poi = q.hp < h; q.immortale = false;
  segreto('posto_tuo', 'uno scheletro prende il colpo e si sbriciola', uno_in_meno && poi);
  q.hp = q.maxHp * 0.5; passa(q, 10000); const h2 = q.hp; if (!q.servi) mondo.rialzaGratis(q, 1); preso(q, m, 1e6);
  verifica('… di nuovo dopo dieci secondi', q.hp === h2 && !q.dead);
  via(q); via_mostri();
}

console.log('Negromante: Trapasso');
{
  const fili = (sg) => { const p = eroe('trapasso', sg), l = [0, 1, 2, 3, 4].map((i) => mostro(i * 2 - 4, 8, { contro: p })); for (const e of l) usa(p, 'filo_anime', e); const n = mondo.quantiFili(p); via(p); via_mostri(); return n; };
  segreto('quarto_filo', 'quattro fili insieme', fili([]) === 3 && fili(['quarto_filo']) === 4);
  const cura = (sg, dist = 5) => { const p = eroe('trapasso', sg, { party: 8 }), q = eroe('montagna', [], { party: 8 }), e = mostro(0, 5, { contro: p }); mondo.parties.set(8, { id: 8, leader: p.id, members: [p.id, q.id] }); q.x -= dist; mondo.mettiMarchi(p, e, 1); const ms = e.marchi[p.id].until - adesso; q.hp = 1; p.msg.length = 0; usa(p, 'mano_sepolta', e); const v = [(q.hp - 1) / colpi(p, 'mano_sepolta', e)[0].v, ms]; via(p, q); via_mostri(); return v; };
  segreto('filo_teso', 'cura il 52% invece del 40', vicino(cura(['filo_teso'])[0] / cura([])[0], 52 / 40, 0.02));
  segreto('filo_lungo', 'i fili durano 20 secondi e curano fino a 34 metri', cura([])[1] === 12000 && cura(['filo_lungo'])[1] === 20000 && !cura([], 32)[0] && cura(['filo_lungo'], 32)[0] > 0);
}
{
  const p = eroe('trapasso', 'due_gabbie', { party: 9 }), q = eroe('montagna', [], { party: 9 }), r = eroe('fulmine', [], { party: 9 }); mondo.parties.set(9, { id: 9, leader: p.id, members: [p.id, q.id, r.id] });
  q.x += 3; r.x -= 3; r.hp = r.maxHp * 0.5; usa(p, 'gabbia_ossa', q);
  segreto('due_gabbie', 'si chiude anche attorno al più ferito, forte la metà', q.shield > 0 && circa(r.shield, q.shield / 2) && !p.shield && r.gabbia.di === p.id && p.vede('due_gabbie')[0].d === r.id, `${q.shield} e ${r.shield}`);
  via(p, q, r);
  const s = eroe('trapasso', 'gabbia_spine'), a = mostro(0, 3, { contro: s }); usa(s, 'gabbia_ossa', s); mondo.hit(a, s, 50, {}); const v = colpi(s, 'segreto_gabbia_spine', a); mondo.hit(a, s, 50, {});
  segreto('gabbia_spine', 'chi colpisce la gabbia si punge', v.length === 1 && circa(v[0].v, uno(s) * 0.25) && colpi(s, 'segreto_gabbia_spine', a).length === 1);
  passa(s, 400); s.shield = 0; mondo.hit(a, s, 50, {});
  verifica('… rotta la gabbia non punge più', colpi(s, 'segreto_gabbia_spine', a).length === 1);
  via(s); via_mostri();
  const stretta = (sg) => { const t = eroe('trapasso', sg); usa(t, 'gabbia_ossa', t); const z = [t.shield, t.cds.gabbia_ossa - adesso]; via(t); return z; }, [n, g] = [stretta([]), stretta(['gabbia_stretta'])];
  segreto('gabbia_stretta', 'il 30% più forte, ogni 8 secondi', circa(g[0], n[0] * 1.3) && n[1] === 10000 && g[1] === 8000, `${n[0]} e ${g[0]}`);
}
{
  const p = eroe('ossario', 'mani_sepolte'), a = mostro(0, 9, { contro: p }), b = mostro(3, 9, { contro: p }), c = mostro(-3, 9, { contro: p }), d = mostro(7, 9, { contro: p }), l = mostro(1, 10); for (const m of [a, b, c, d, l]) m.stunUntil = 0;
  usa(p, 'mano_sepolta', a);
  segreto('mani_sepolte', 'altre due sotto i nemici vicini', [a, b, c].every((e) => perso(e) > 0 && e.stunUntil > adesso) && !perso(d) && !perso(l) && p.vede('mani_sepolte')[0].su.length === 2);
  via(p); via_mostri();
  const q = eroe('trapasso', 'nebbia_densa'), m = mostro(0, 3, { contro: q }), pieno = preso(q, m, 300); usa(q, 'passo_nebbia'); const meno = preso(q, m, 300); passa(q, 3100); const poi = preso(q, m, 300);
  segreto('nebbia_densa', 'il 40% in meno per tre secondi, ogni 7', circa(meno, pieno * 0.6) && circa(poi, pieno) && q.fx('sk', (x) => x.sk === 'passo_nebbia').length === 1 && mondo.tecnicaDi(q, 'passo_nebbia').cd === 7, `${pieno}, ${meno}, ${poi}`);
  via(q); via_mostri();
  const r = eroe('ossario', 'tributo'), e = mostro(0, 10, { contro: r }), f = mostro(0, 26, { contro: r }); r.hp = r.maxHp * 0.3; r.res = 0; const h = r.hp; r.lumi = []; mondo.mobDie(e, r); const v = (r.hp - h) / r.maxHp * 100, k = r.res / r.rmax * 100; const h2 = r.hp; mondo.segretiMorte(f);
  segreto('tributo', 'chi cade vicino rende il 3% di vita e di Mana', vicino(v, 3, 0.1) && k >= 3 && r.hp === h2, `${v.toFixed(1)}% e ${k.toFixed(1)}%`);
  via(r); via_mostri();
}
console.log('Al 50: i colpi finali');
{
  // --- Fulmine
  const p = eroe('fulmine', 'tuono_rotola', { liv: 55 }), l = [0, 1, 2, 3, 4].map((i) => mostro(i - 2, 4, { contro: p })); for (const e of l) mondo.mettiMarchi(p, e, 1); p.pts = 5;
  usa(p, 'lama_tuono', l[2]); const prima = colpi(p, 'segreto_tuono_rotola').length; l[0].hp = 0; passa(p, 950); const v = colpi(p, 'segreto_tuono_rotola');
  segreto('tuono_rotola', 'un attimo dopo ripassa su chi è in piedi', !prima && v.length === 4 && circa(v[0].v, uno(p), 0.03), `${v.length} colpi da ${v[0] && v[0].v}`);
  p.msg.length = 0; for (const e of l.slice(3)) mondo.mettiMarchi(p, e, 1); p.pts = 5; usa(p, 'lama_tuono', l[3]); passa(p, 950); verifica('… in meno di quattro no', !colpi(p, 'segreto_tuono_rotola').length);
  via(p); via_mostri();
  const q = eroe('fulmine', 'fulmine_resta', { liv: 55 }), a = mostro(0, 3, { contro: q }); q.pts = 5; usa(q, 'lama_tuono', a); passa(q, 4100); const r = colpi(q, 'segreto_fulmine_resta', a);
  q.msg.length = 0; q.pts = 4; usa(q, 'lama_tuono', a); passa(q, 4100);
  segreto('fulmine_resta', 'con cinque Statiche quattro scosse, una al secondo; con quattro nessuna', r.length === 4 && circa(r[0].v, uno(q) * 0.7, 0.03) && !colpi(q, 'segreto_fulmine_resta').length, r.map((m) => m.v).join(' '));
  via(q); via_mostri();
  const s = eroe('fulmine', 'rombo', { liv: 55 }), n = [0, 1, 2, 3].map((i) => mostro(i - 1, 4, { contro: s })); s.pts = 5; usa(s, 'lama_tuono', n[1]);
  segreto('rombo', 'uno scudo del 4% per tre secondi', vicino(s.shield / s.maxHp, 0.04, 0.001) && s.shieldUntil - adesso === 3000, `${(s.shield / s.maxHp * 100).toFixed(1)}%`);
  via(s); via_mostri();
}
{
  // --- Montagna
  const p = eroe('montagna', 'valanga', { liv: 55 }), a = mostro(0, 9, { contro: p }), mezzo = mostro(0.6, 4.5, { contro: p }), spalle = mostro(0, -3, { contro: p }), lato = mostro(7, 5, { contro: p }), dorme = mostro(0.4, 3); p.pts = 5; usa(p, 'frana', a);
  const colpiti = () => [a, mezzo, spalle, lato, dorme].map((e) => colpi(p, 'segreto_valanga', e).length), prima = colpiti(); passa(p, 2600);
  segreto('valanga', 'le pietre che tornano travolgono chi è per strada e chi gli sta attorno', !prima.some(Boolean) && colpiti().join() === '1,1,1,0,0', `${prima} e ${colpiti()}`);
  p.msg.length = 0; p.pts = 0; usa(p, 'frana', a); passa(p, 2600); verifica('… senza pietre non torna niente', !colpi(p, 'segreto_valanga').length);
  via(p); via_mostri();
  const frana = (sg) => { const q = eroe('montagna', sg, { liv: 55 }), e = mostro(0, 5, { contro: q }), f = mostro(3, 5, { contro: q }); q.pts = 5; usa(q, 'frana', e); const r = [perso(e), perso(f), (q.tornano || {}).n, (q.tornano || {}).at - adesso]; via(q); via_mostri(); return r; };
  const n = frana([]), g = frana(['sasso_grosso']), c = frana(['pietre_casa']);
  segreto('sasso_grosso', 'tutto sul bersaglio, il 30% in più, e attorno niente', circa(g[0], n[0] * 1.3) && n[1] > 0 && !g[1], `${n[0]} e ${g[0]}`);
  segreto('pietre_casa', 'tornano quattro pietre su cinque, e prima', n[2] === 3 && c[2] === 4 && c[3] < n[3], `${n[2]} dopo ${n[3]} ms, ${c[2]} dopo ${c[3]}`);
}
{
  // --- Pugnali
  const contagio = (sg) => { const p = eroe('pugnali', sg, { liv: 55 }), a = mostro(0, 2, { contro: p, hp: 50 }), altri = [3, 5, 7, 9, 10.5, 11.5].map((d) => mostro(0, 2 + d, { contro: p })); mondo.mettiMarchi(p, a, 3); usa(p, 'taglio_finale', a); const r = altri.map((e) => mondo.marchiDi(e, p)); via(p); via_mostri(); return r; };
  const [n, l] = [contagio([]), contagio(['contagio_lungo'])];
  segreto('contagio_lungo', 'il veleno passa a cinque entro 12 metri, tre Marchi a testa', n.filter((q) => q === 2).length === 3 && l.filter((q) => q === 3).length === 5, `${n} e ${l}`);
  const denti = (marchi) => { const p = eroe('pugnali', 'due_denti', { liv: 55 }), a = mostro(0, 2, { contro: p }); mondo.mettiMarchi(p, a, marchi); usa(p, 'taglio_finale', a); const r = mondo.marchiDi(a, p); via(p); via_mostri(); return r; };
  segreto('due_denti', 'da cinque Marchi ne restano due; da quattro nessuno', denti(5) === 2 && denti(4) === 0);
  const s = eroe('pugnali', 'sparire_due', { liv: 55 }), m = mostro(0, 2, { contro: s }); usa(s, 'taglio_finale', m); const primo = preso(s, m, 400), secondo = preso(s, m, 400); usa(s, 'taglio_finale', m); passa(s, 1600); const tardi = preso(s, m, 400);
  segreto('sparire_due', 'il primo colpo non trova nessuno, il secondo sì; e dura un secondo e mezzo', primo === 0 && secondo > 0 && tardi > 0, `${primo}, ${secondo}, ${tardi}`);
  via(s); via_mostri();
}
{
  // --- Arco
  const stormo = (sg) => { const p = eroe('arco', sg, { liv: 55 }), a = mostro(0, 14, { contro: p }), b = mostro(0.2, 7, { contro: p }), c = mostro(2.4, 7, { contro: p }); mondo.mettiMarchi(p, a, 5); usa(p, 'richiamo'); const r = [perso(b), perso(c)]; via(p); via_mostri(); return r; };
  const [n, l] = [stormo([]), stormo(['strada_larga'])];
  segreto('strada_larga', 'strada larga il doppio, e chi è trapassato prende un terzo in più', n[0] > 0 && !n[1] && l[1] > 0 && vicino(l[0] / n[0], 43 / 32, 0.02), `${n} e ${l}`);
  const resta = (k) => { const p = eroe('arco', 'una_resta', { liv: 55 }), a = mostro(0, 9, { contro: p }); mondo.mettiMarchi(p, a, k); usa(p, 'richiamo'); const r = mondo.marchiDi(a, p); via(p); via_mostri(); return r; };
  segreto('una_resta', 'di cinque frecce due restano; di quattro nessuna', resta(5) === 2 && resta(4) === 0);
  const q = eroe('arco', 'mani_piene', { liv: 55 }), e = mostro(0, 9, { contro: q }), f = mostro(3, 9, { contro: q }), g = mostro(-3, 9, { contro: q }); mondo.mettiMarchi(q, e, 4); q.hp = q.maxHp * 0.3; let h = q.hp; usa(q, 'richiamo'); const quattro = (q.hp - h) / q.maxHp * 100; for (const x of [e, f, g]) mondo.mettiMarchi(q, x, 5); q.hp = q.maxHp * 0.3; h = q.hp; usa(q, 'richiamo');
  segreto('mani_piene', "l'1% a freccia, fino al 10", vicino(quattro, 4, 0.1) && vicino((q.hp - h) / q.maxHp * 100, 10, 0.1), `${quattro.toFixed(1)}% e ${((q.hp - h) / q.maxHp * 100).toFixed(1)}%`);
  via(q); via_mostri();
}
{
  // --- Messe
  const giro = (vita) => { const p = eroe('messe', 'altro_giro', { liv: 55 }), a = mostro(0, 2, { contro: p }), b = mostro(3, 2, { contro: p }), l = mostro(0, 11, { contro: p }); a.hp = vita; usa(p, 'decapitazione', a); const primo = colpi(p, 'segreto_altro_giro').length; passa(p, 950); const r = [primo, colpi(p, 'segreto_altro_giro', b).length, colpi(p, 'segreto_altro_giro', l).length]; via(p); via_mostri(); return r.join(); };
  segreto('altro_giro', 'presa una testa la falce fa un altro giro; se no si ferma', giro(2e5) === '0,1,0' && giro(1e6) === '0,0,0', `${giro(2e5)} e ${giro(1e6)}`);
  const boia = (sg) => { const p = eroe('messe', sg, { liv: 55 }), g = mostro(0, 2, { contro: p, ty: 'fantoccio' }); g.hp = 2e5; p.pts = 5; usa(p, 'decapitazione', g); const v = colpi(p, 'decapitazione', g)[0].v; via(p); via_mostri(); return v; };
  segreto('collo_duro', 'ai più grossi il 105% invece del 60', vicino(boia(['collo_duro']) / boia([]), 2.05 / 1.6, 0.01), `${boia([])} e ${boia(['collo_duro'])}`);
  const q = eroe('messe', 'teste_parlano', { liv: 55 }), m = mostro(0, 2, { contro: q }), b = mostro(1, 2, { contro: q }); const pieno = preso(q, b, 400); m.hp = 2e5; usa(q, 'decapitazione', m); const meno = preso(q, b, 400); passa(q, 5100); const poi = preso(q, b, 400);
  segreto('teste_parlano', 'presa una testa, per cinque secondi il 18% in meno', circa(meno, pieno * 0.82) && circa(poi, pieno), `${pieno}, ${meno}, ${poi}`);
  via(q); via_mostri();
}
{
  // --- Salasso
  const luna = (sg) => { const p = eroe('salasso', sg, { liv: 55 }), a = mostro(0, 4, { contro: p }), l = [5, 7, 9.5, 10.5].map((d) => mostro(d, 4, { contro: p })); for (const e of [a, ...l]) mondo.ferisci(p, e); p.hp = p.maxHp * 0.3; const h = p.hp; const era = l.map(perso); usa(p, 'luna_sangue', a); const r = [l.map((e, i) => perso(e) - era[i]), colpi(p, 'luna_sangue', a)[0].v, (p.hp - h) / p.maxHp * 100]; via(p); via_mostri(); return r; };
  const n = luna([]), g = luna(['luna_piena']), t = luna(['alta_marea']);
  segreto('luna_piena', 'arriva a 11 metri, il 58% del colpo invece del 44', n[0].filter((v) => v > 0).length === 2 && g[0].filter((v) => v > 0).length === 4 && vicino(g[0][0] / g[1], 0.58, 0.02) && vicino(n[0][0] / n[1], 0.44, 0.02), `${n[0]} e ${g[0]}`);
  segreto('alta_marea', 'il 10% della vita, e 2,2 per ferito', vicino(n[2], 6 + 1.2 * 3, 0.15) && vicino(t[2], 10 + 2.2 * 3, 0.15), `${n[2].toFixed(1)}% e ${t[2].toFixed(1)}%`);
  const mezza = (altri) => { const p = eroe('salasso', 'mezzaluna', { liv: 55 }), a = mostro(0, 4, { contro: p }), b = mostro(3, 4, { contro: p }); mondo.ferisci(p, a); if (altri) mondo.ferisci(p, b); usa(p, 'luna_sangue', a); passa(p, 950); const r = colpi(p, "segreto_mezzaluna", a); via(p); via_mostri(); return r; };
  segreto('mezzaluna', 'da solo torna e taglia di nuovo; con un altro ferito no', mezza(false).length === 1 && !mezza(true).length, `${mezza(false).map((m) => m.v)}`);
}
{
  // --- Ossario
  const fossa = (sg) => { const p = eroe('ossario', sg, { liv: 55 }), a = mostro(0, 8, { contro: p }), b = mostro(3, 8, { contro: p }), c = mostro(6.3, 8, { contro: p }); mondo.rialzaGratis(p, 5); usa(p, 'fauci_tomba', a); const r = [perso(b), perso(c)]; via(p); via_mostri(); return r; };
  const [n, l] = [fossa([]), fossa(['fossa_comune'])];
  segreto('fossa_comune', 'scoppiano fino a 7 metri, e attorno fanno l\'80% invece del 66', !n[1] && l[1] > 0 && vicino(l[0] / n[0], 80 / 66, 0.02), `${n} e ${l}`);
  const morsi = (k) => { const p = eroe('ossario', 'morsi_contati', { liv: 55 }), a = mostro(0, 8, { contro: p }); mondo.rialzaGratis(p, k); usa(p, 'fauci_tomba', a); const r = mondo.vulnFrom(a, p); via(p); via_mostri(); return r; };
  segreto('morsi_contati', 'con quattro scheletri il 12% in più, con tre niente', morsi(4) === 12 && morsi(3) === 0);
  const q = eroe('ossario', 'lapidi', { liv: 55 }), e = mostro(0, 8, { contro: q }); mondo.rialzaGratis(q, 5); usa(q, 'fauci_tomba', e);
  segreto('lapidi', 'uno scudo dell\'1,5% per scheletro', vicino(q.shield / q.maxHp, 0.075, 0.001) && q.shieldUntil - adesso === 6000, `${(q.shield / q.maxHp * 100).toFixed(1)}%`);
  via(q); via_mostri();
}
{
  // --- Trapasso
  const versa = (sg, { sotto = 0.5, dist = 5, fili = 2 } = {}) => {
    const p = eroe('trapasso', sg, { liv: 55, party: 11 }), q = eroe('montagna', [], { liv: 55, party: 11 }), r = eroe('fulmine', [], { liv: 55, party: 11 }); mondo.parties.set(11, { id: 11, leader: p.id, members: [p.id, q.id, r.id] });
    for (let i = 0; i < fili; i++) mondo.mettiMarchi(p, mostro(i * 2, 9, { contro: p }), 1);
    q.x += 2; r.x = q.x + dist; q.maxHp = r.maxHp = 1e5; q.hp = q.maxHp * sotto; r.hp = r.maxHp * 0.1; p.pts = 5; q.shield = 0; const [h, k] = [q.hp, r.hp]; usa(p, 'trasfusione', q); const v = [q.hp - h, r.hp - k, q.shield / q.maxHp * 100]; via(p, q, r); via_mostri(); return v;
  };
  const n = versa([]), c = versa(['vasi']), lontano = versa([], { dist: 18 }), lungo = versa(['vasi'], { dist: 18 });
  segreto('vasi', 'per filo il 32% invece del 20, e fino a 20 metri', vicino(n[1] / n[0], 0.4, 0.01) && vicino(c[1] / c[0], 0.64, 0.01) && !lontano[1] && lungo[1] > 0, `${Math.round(n[1])} e ${Math.round(c[1])}`);
  segreto('ultima_anima', 'sotto il 35% cura il 35% in più, sopra no', vicino(versa(['ultima_anima'], { sotto: 0.3 })[0] / versa([], { sotto: 0.3 })[0], 1.35, 0.01) && circa(versa(['ultima_anima'])[0], n[0]));
  const pieno = versa(['avanza'], { sotto: 0.99 }), quasi = versa([], { sotto: 0.99 });
  segreto('avanza', 'quello che non serve resta come scudo, fino al 15%', pieno[2] > 1 && pieno[2] <= 15.01 && !quasi[2] && !versa(['avanza'])[2], `${pieno[2].toFixed(1)}%`);
}
console.log('Al 60: il Segreto ritrovato');
{
  const p = eroe('salasso', ['cerchio_largo', 'ali_larghe', 'crosta', 'alta_marea'], { liv: 59 });
  mondo.onSegreto(p, 'sangue_caro', true); verifica('prima del 60 no', mondo.segretiAttivi(p).length === 4 && p.errori().at(-1).includes('60'));
  p.lvl = p.ch.lvl = 60; mondo.recalc(p); verifica('al 60 il posto aspetta', mondo.segretiLiberi(p).join() === '60');
  mondo.onSegreto(p, 'sangue_caro', true); mondo.netTick();
  verifica('se ne riprende uno lasciato, e vale in più', mondo.segretiAttivi(p).length === 5 && mondo.tecnicaDi(p, 'vena_aperta').vita === 7 && mondo.tecnicaDi(p, 'cerchio_sangue').radius === 8 && !mondo.segretiLiberi(p).length && p.msg.some((m) => m.t === 'me' && m.rit === 'sangue_caro'));
  mondo.onSegreto(p, 'mezzaluna', true); verifica('ce n\'è uno solo: il nuovo prende il posto del vecchio', mondo.segretoRitrovato(p) === 'mezzaluna' && mondo.segretiAttivi(p).length === 5 && mondo.tecnicaDi(p, 'vena_aperta').vita === 5);
  p.msg.length = 0; mondo.onSegreto(p, 'cerchio_largo', true); mondo.onSegreto(p, 'crepa', true); verifica('uno che si ha già, o di un\'altra classe, no', mondo.segretoRitrovato(p) === 'mezzaluna');
  mondo.onSegreto(p, 'mezzaluna'); verifica('se lo si sceglie nel suo gradino il posto del 60 torna libero', mondo.segretiScelti(p).includes('mezzaluna') && !mondo.segretoRitrovato(p) && mondo.segretiLiberi(p).join() === '60');
  mondo.onSegreto(p, 'sangue_caro'); p.msg.length = 0; mondo.onSegreto(p, 'sangue_tirchio', true); verifica('due che dicono il contrario insieme non stanno', !mondo.segretoRitrovato(p) && p.errori().at(-1).includes('contrario'), p.errori().at(-1));
  mondo.onSegreto(p, 'cerchio_largo'); mondo.onSegreto(p, 'sangue_tirchio', true); mondo.onSegreto(p, 'sangue_caro'); verifica('… nemmeno se il contrario arriva dopo', !mondo.segretoRitrovato(p));
  mondo.onSegreto(p, 'crosta', true); mondo.cambiaVia(p, 'messe'); const altra = mondo.segretoRitrovato(p); mondo.onSegreto(p, 'nodo', true); mondo.cambiaVia(p, 'salasso');
  verifica('uno per Via: cambiando e tornando si ritrova', altra === null && (p.ch.rit.messe === 'nodo') && p.ch.rit.salasso === undefined, JSON.stringify(p.ch.rit));
  p.gm = true; mondo.comandoSegreto(p, 'ritrova tre_punte'); verifica('/segreto ritrova id', mondo.segretoRitrovato(p) === 'tre_punte');
  p.msg.length = 0; p.lvl = p.ch.lvl = 59; p.ch.exp = 0; mondo.gainExp(p, (await prendi('shared/data.js')).expToNext(59)); const a = p.msg.find((m) => m.t === 'sblocchi');
  verifica('l\'avviso del 60 lo dice', a && a.m.some((q) => q.includes('ritrovato')));
  via(p);
}
verifica('provati tutti e ottantaquattro', provati.size === Object.keys(SEGRETI).length, Object.keys(SEGRETI).filter((id) => !provati.has(id)).join(' · '));

console.log('Chi cade, chi cambia');
{
  const p = eroe('montagna', ['punto_debole', 'seconda_pelle']), a = mostro(0, 2, { contro: p }); usa(p, 'colpo_roccia', a); usa(p, 'colpo_roccia', a);
  mondo.playerDie(p, a);
  verifica('caduti, i colpi di fila si ricontano da capo', !p.ricorda.punto);
  via(p); via_mostri();
  const q = eroe('pugnali', 'fuori_scena'), b = mostro(0, 2, { contro: q }); usa(q, 'danza_lame', b); q.lastCombat = 0; mondo.onSegreto(q, 'danza_larga');
  verifica('cambiato Segreto, quello che aveva messo addosso si spegne', !q.buffs.some((x) => x.id === 'fuori_scena') && !q.dmgTaken);
  via(q); via_mostri();
  void MANO;
}

Date.now = veraOra; Math.random = veroCaso;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

// Prova della mano (shared/mano.js, server/mano.js; progetto: note/mano.md): che cosa rende giocare bene la propria Via, e che cosa costa giocarla a caso.
//  · i dati: un lampo per ogni Via, che accende una tecnica sua; gioco.json porta le stesse voci;
//  · il colpo finale: pieno fa accelerare, a vuoto rimbalza, e fino alla Via non giudica nessuno;
//  · gli otto lampi, uno per uno; chi cade carico scoppia, e solo addosso a chi sta già combattendo;
//  · le zone a terra fanno barcollare, i lumi si raccolgono passandoci vicino.
// Uso: node tools/prove/mano.mjs   (orologio finto, nessuna porta)
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { SKILLS, ITEMS, VIE, BUFFS, MANO, LAMPI, SLANCIO, CORSA, radiceDi } = await prendi('shared/data.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`);
}
const vicino = (a, b, tol) => Math.abs(a - b) <= tol;
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-mano-'));
const ARMA = { lama: 'sword', pugnali: 'daggers', arco: 'bow', ombra: 'daggers', mietitore: 'scythe', negromante: 'staff' };
const armaDi = (wt, liv) => Object.entries(ITEMS).filter(([, it]) => it.type === 'weapon' && it.wt === wt && it.lvl <= liv && !it.unico).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];

console.log('I dati');
{
  const guai = [];
  for (const via of Object.keys(VIE)) {
    const L = LAMPI[via], b = L && BUFFS[L.buff];
    if (!b || !b.lampo) { guai.push(via + ': niente lampo'); continue; }
    if (!b.consume.every((s) => SKILLS[s] && SKILLS[s].via === via)) guai.push(via + ': accende una tecnica che non è sua');
    if (!b.consume.every((s) => b.desc.includes(SKILLS[s].name.split(' ')[0]))) guai.push(via + ': il testo non la nomina');
    if (!L.quando) guai.push(via + ': non dice quando arriva');
  }
  verifica('ogni Via ha il suo lampo, che accende una tecnica sua e lo dice', !guai.length, guai.join(' · '));
  const dati = path.join(RADICE, 'godot/dati/gioco.json');
  if (fs.existsSync(dati)) { const g = JSON.parse(fs.readFileSync(dati, 'utf8')); verifica('gioco.json porta le stesse voci (npm run godot:dati)', JSON.stringify(g.MANO) === JSON.stringify(MANO) && JSON.stringify(g.LAMPI) === JSON.stringify(LAMPI)); }
}

const veraOra = Date.now, veroCaso = Math.random, veraSveglia = globalThis.setTimeout;
let adesso = veraOra();
Date.now = () => adesso;
globalThis.setTimeout = (f, ms, ...a) => (new Error().stack.includes('mano.js') ? 0 : veraSveglia(f, ms, ...a));
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
const QUI = { x: -228, z: -228 };
let quanti = 0;
function eroe(cls, via, { liv = 40, party = null } = {}) {
  const ch = newCharacter('Man' + ++quanti, cls, 'fenice');
  Object.assign(ch, { id: 9300 + quanti, lvl: liv, via, ...QUI });
  for (const q of Object.values(SKILLS)) if (q.cls === cls) ch.skills[radiceDi(q.id)] = 10;
  ch.equip.weapon = makeEquip(armaDi(ARMA[via] || ARMA[cls], liv), 0); ch.equip.weapon.b = [];
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); } }, ch);
  Object.assign(p, { msg, riparoFino: 0, r: 0, immortale: true }); if (party) p.party = party;
  p.fx = (k, f = () => true) => msg.filter((m) => m.t === 'fx' && m.k === k && f(m));
  return p;
}
const via = (p) => mondo.removePlayer(p);
const mostri = [];
function mostro(dx, dz, { hp = 1e6, contro = null, ty = 'soldato_terracotta' } = {}) {
  const m = mondo.spawnMob(ty, QUI.x + dx, QUI.z + dz, null, true);
  m.hp = m.maxHp = hp; m.stunUntil = adesso + 1e9; m.def = 0; if (contro) m.aggro.set(contro.id, 1); mostri.push(m); return m;
}
const via_mostri = () => { for (const m of mostri.splice(0)) mondo.remove(m); };
function passa(p, ms) { const fine = adesso + ms; while (adesso < fine) { adesso = Math.min(fine, adesso + 5); mondo.updatePlayer(p, adesso, false, 0.005); } }
function usa(p, sid, e) { p.res = p.rmax; p.cds = {}; p.gcdUntil = 0; p.casting = null; mondo.onSkill(p, sid, e ? e.id : 0); if (p.casting) passa(p, p.casting.until - adesso + 5); }
const perso = (m) => m.maxHp - m.hp;
const FINALE = Object.fromEntries(Object.keys(VIE).map((v) => [v, Object.values(SKILLS).find((s) => s.via === v && s.finale).id]));
Math.random = () => 0.999;

console.log('Il colpo finale');
{
  const p = eroe('lama', 'fulmine'), a = mostro(0, 2, { contro: p });
  p.slancio = 2; p.pts = 5; p.msg.length = 0; usa(p, 'lama_tuono', a);
  verifica('pieno fa accelerare: due tacche di Slancio', p.slancio === 4 && p.fx('sk')[0].pr === 5 && !p.fx('sk')[0].vu);
  p.slancio = 4; p.pts = 1; p.msg.length = 0; usa(p, 'lama_tuono', a);
  const cd = p.msg.find((m) => m.t === 'cd' && m.s === 'lama_tuono');
  verifica('a vuoto la lama rimbalza: due tacche in meno, e la tecnica dopo tarda', p.slancio === 2 && p.fx('sk')[0].vu === 1 && vicino(p.gcdUntil - adesso, mondo.gcdMs(p) + MANO.rimbalzo, 70) && cd.gcd > 1100, Math.round(p.gcdUntil - adesso) + ' ms');
  p.slancio = 4; p.pts = 2; p.msg.length = 0; usa(p, 'lama_tuono', a);
  verifica('scarso toglie una tacca sola', p.slancio === 3 && !p.fx('sk')[0].vu);
  p.slancio = 0; a.hp = 1; p.pts = 0; usa(p, 'lama_tuono', a);
  verifica('se abbatte il nemico va bene comunque', p.slancio > 0 && a.hp <= 0);
  via(p); via_mostri();
}
{
  const p = eroe('lama', 'fulmine'), a = mostro(0, 2, { contro: p });
  p.slancio = 0; p.slancioResto = 0; for (let i = 0; i < 9; i++) usa(p, 'folgorata', a);
  verifica('coi soli colpi base si arriva a tre tacche', p.slancio === MANO.daSole, p.slancio);
  verifica('… e non si corre: a correre è chi arriva a cinque', !mondo.inCorsa(p) && (p.pts = 5, usa(p, 'lama_tuono', a), mondo.inCorsa(p)));
  mondo.lanciato(p);
  verifica('un «per un soffio» riempie lo Slancio come prima', p.slancio === SLANCIO.max);
  via(p); via_mostri();
}
{
  const p = eroe('lama', null, { liv: 4 }), a = mostro(0, 2, { contro: p });
  p.slancio = 4; p.pts = 0; p.msg.length = 0; usa(p, 'affondo_ira', a);
  verifica('prima della Via non giudica nessuno', p.slancio >= 4 && !p.fx('sk')[0].vu);
  via(p); via_mostri();
}
{
  // quanto era preparato, Via per Via: la stessa cosa detta coi motori di ognuna
  const prova = (cls, v, prepara, sid = FINALE[v]) => {
    const p = eroe(cls, v), a = mostro(0, 3, { contro: p }), esito = [];
    for (const n of [0, 5]) { p.slancio = 3; p.pts = 0; p.msg.length = 0; prepara(p, a, n); p.msg.length = 0; usa(p, sid, a); esito.push(p.fx('sk', (m) => m.sk === sid)[0]); }
    via(p); via_mostri();
    return esito;
  };
  const punti = (p, a, n) => { p.pts = n; };
  const casi = {
    montagna: prova('lama', 'montagna', punti), salasso: prova('mietitore', 'salasso', punti),
    pugnali: prova('ombra', 'pugnali', (p, a, n) => { mondo.togliMarchi(p, a); mondo.mettiMarchi(p, a, n); }),
    messe: prova('mietitore', 'messe', punti), ossario: prova('negromante', 'ossario', (p, a, n) => { mondo.congedaServi(p); mondo.rialzaGratis(p, n); }),
  };
  verifica('ogni Via misura il suo: punti, pietre, Marchi, scheletri', Object.values(casi).every(([v, q]) => v.vu === 1 && !q.vu && q.pr === 5), Object.entries(casi).map(([k, [v, q]]) => `${k} ${v.pr}→${q.pr}`).join(' · '));
  const p = eroe('mietitore', 'messe'), a = mostro(0, 2, { contro: p, ty: 'fantoccio' }); a.hp = a.maxHp * 0.2; p.pts = 0; p.slancio = 1; p.msg.length = 0; usa(p, 'decapitazione', a);
  verifica('… e su chi è maturo la falce va sempre bene', p.slancio === 3 && !p.fx('sk')[0].vu);
  via(p); via_mostri();
  const h = eroe('negromante', 'trapasso'); h.slancio = 3; h.pts = 0; h.hp = h.maxHp * 0.7; h.msg.length = 0; usa(h, 'trasfusione', h);
  verifica('… e una cura non è mai a vuoto', h.slancio >= 3 && !h.fx('sk')[0].vu);
  via(h);
  const f = eroe('ombra', 'arco'), b = mostro(0, 9, { contro: f }); mondo.mettiMarchi(f, b, 5); f.slancio = 0; f.msg.length = 0; usa(f, 'richiamo');
  verifica('… e l\'arco conta le frecce che tornano', f.fx('sk')[0].pr === 5 && f.slancio === 2);
  via(f); via_mostri();
}

console.log('I lampi');
{
  const p = eroe('lama', 'fulmine'), a = mostro(0, 2, { contro: p }), b = mostro(3, 3, { contro: p }), z = mostro(4, 4);
  Math.random = () => 0.001; usa(p, 'folgorata', a); Math.random = () => 0.999;
  verifica('un colpo base può accenderlo, e chi gioca lo sa', p.buffs.some((q) => q.id === 'cielo_carico') && p.fx('proc', (m) => m.b === 'cielo_carico').length === 1);
  mondo.togliMarchi(p, b); p.pts = 0; p.res = 0; p.slancio = 0; p.msg.length = 0; p.cds = {}; p.gcdUntil = 0; const hz = z.hp; mondo.onSkill(p, 'lama_tuono', a.id);
  verifica('Cielo Carico: Lama del Tuono gratis e piena, e cade anche su chi non è carico', p.fx('sk')[0].la === 1 && p.fx('sk')[0].pr === 5 && perso(b) > 0 && z.hp === hz && p.slancio >= 3, p.slancio + ' tacche');
  verifica('… e si spende', !p.buffs.some((q) => q.id === 'cielo_carico'));
  via(p); via_mostri();
}
{
  const p = eroe('lama', 'montagna'), a = mostro(0, 3, { contro: p });
  for (let i = 0; i < LAMPI.montagna.presi; i++) mondo.hit(a, p, 1, {});
  verifica('Contraccolpo arriva di sicuro ogni sei colpi presi', p.buffs.some((q) => q.id === 'contraccolpo'));
  p.pts = 0; usa(p, 'frana', a); passa(p, 1900);
  verifica('… la Frana vale come con cinque pietre, e tornano tutte', p.pts === 5, p.pts);
  via(p); via_mostri();
}
{
  const p = eroe('ombra', 'pugnali'), a = mostro(0, 2, { contro: p });
  mondo.accendiLampo(p); p.msg.length = 0; usa(p, 'taglio_finale', a);
  verifica('Nell\'Ombra: il Morso trova almeno tre Marchi', p.fx('sk')[0].mk === 3 && p.fx('sk')[0].pr === 5);
  via(p); via_mostri();
}
{
  const p = eroe('ombra', 'arco'), a = mostro(0, 9, { contro: p });
  p.cds.pioggia_frecce = adesso + 9000; mondo.accendiLampo(p);
  verifica('Fuoco Rapido: la Pioggia di Frecce torna pronta e gratis', p.cds.pioggia_frecce <= adesso && mondo.costOf(p, SKILLS.pioggia_frecce) === 0);
  p.slancio = 0; p.gcdUntil = 0; mondo.onSkill(p, 'pioggia_frecce', a.id);
  verifica('… usarla dà una tacca', p.slancio >= 1 && !p.buffs.some((q) => q.id === 'fuoco_rapido'));
  via(p); via_mostri();
  const g = eroe('ombra', 'arco', { liv: 6 }); g.ch.skills = {}; mondo.accendiLampo(g);
  verifica('… e prima di conoscerla vale un\'Occasione', g.buffs.some((q) => q.id === 'occasione'));
  via(g);
}
{
  const p = eroe('mietitore', 'messe'), a = mostro(0, 2, { contro: p });
  a.hp = a.maxHp * 0.42; usa(p, 'decapitazione', a); const vivo = a.hp > 0; a.hp = a.maxHp * 0.42; mondo.accendiLampo(p); usa(p, 'decapitazione', a);
  verifica('Filo Nuovo: la testa cade anche a chi ha il 42% di vita', vivo && a.hp <= 0 && p.maturoOra === 0);
  via(p); via_mostri();
}
{
  const p = eroe('mietitore', 'salasso'), a = mostro(0, 4, { contro: p }), cura = () => { p.hp = p.maxHp * 0.3; const h = p.hp; p.pts = 5; usa(p, 'luna_sangue', a); return p.hp - h; };
  const una = cura(); mondo.accendiLampo(p); const due = cura();
  verifica('Ultima Goccia: la Luna ridà il doppio della vita', vicino(due / una, 2, 0.05), `${Math.round(una)} e ${Math.round(due)}`);
  via(p); via_mostri();
}
{
  const p = eroe('negromante', 'ossario'), a = mostro(0, 6, { contro: p });
  mondo.rialzaGratis(p, 5); mondo.accendiLampo(p); usa(p, 'fauci_tomba', a); const giu = !p.servi; passa(p, 1000);
  verifica('Danza Macabra: gli scheletri si gettano nelle Fauci e si rialzano', giu && p.servi && p.servi.lista.length === 5);
  via(p); via_mostri();
}
{
  const p = eroe('negromante', 'trapasso', { party: 7 }), q = eroe('lama', 'montagna', { party: 7 }), a = mostro(0, 4, { contro: q });
  mondo.parties.set(7, { id: 7, leader: p.id, members: [p.id, q.id] });
  q.hp = q.maxHp * 0.45; mondo.hit(a, q, 1, {});
  verifica('Dall\'Altra Riva: si accende quando un compagno scende sotto metà vita', p.buffs.some((b) => b.id === 'altra_riva'));
  p.buffs = p.buffs.filter((b) => b.id !== 'altra_riva'); mondo.hit(a, q, 1, {});
  verifica('… e non di nuovo subito', !p.buffs.some((b) => b.id === 'altra_riva'));
  via(p); via(q); via_mostri();
}
{
  const p = eroe('mietitore', 'messe'), a = mostro(0, 2, { contro: p }); mondo.accendiLampo(p); mondo.cambiaVia(p, 'salasso');
  verifica('cambiata la Via il lampo si spegne', !p.buffs.some((b) => BUFFS[b.id].lampo));
  via(p); via_mostri(); void a;
}
{
  // quanto spesso: in media uno ogni otto-undici colpi base, mai di fila
  Math.random = veroCaso;
  const p = eroe('mietitore', 'messe'), a = mostro(0, 2, { contro: p }), fra = [];
  for (let i = 0, da = 0; i < 1500; i++) { da++; usa(p, 'primo_taglio', a); a.hp = a.maxHp; if (p.buffs.some((b) => b.id === 'filo_nuovo')) { fra.push(da); da = 0; p.buffs = p.buffs.filter((b) => b.id !== 'filo_nuovo'); } }
  const media = fra.reduce((s, v) => s + v, 0) / fra.length;
  verifica('in media un lampo ogni otto colpi base circa', media > 6.5 && media < 10, media.toFixed(1));
  Math.random = () => 0.999;
  via(p); via_mostri();
}

console.log('Chi cade carico');
for (const [cls, v, carica] of [['lama', 'fulmine', (p, m) => mondo.mettiMarchi(p, m, 1)], ['ombra', 'pugnali', (p, m) => mondo.mettiMarchi(p, m, 4)], ['mietitore', 'salasso', (p, m) => mondo.ferisci(p, m)]]) {
  const p = eroe(cls, v), a = mostro(0, 3, { contro: p, hp: 500 }), b = mostro(2, 4, { contro: p }), l = mostro(-2, 4), S = MANO.scoppio[v];
  carica(p, a); p.msg.length = 0; mondo.applyDamage(a, 1e5, p); const subito = perso(b); passa(p, MANO.scoppio.fra + 40);
  verifica(`${VIE[v].name}: scoppia addosso ai vicini, un attimo dopo`, !subito && p.fx('scoppio').length === 1 && p.fx('scoppio')[0].g === S.tipo && p.fx('hit', (m) => m.sk === 'scoppio' && m.d === b.id).length === 1);
  verifica('… e li carica; chi non combatteva non è toccato', mondo.carico(p, b) > 0 && !perso(l) && !l.aggro.size);
  via(p); via_mostri();
}
{
  // a catena: dieci in fila, con poca vita
  const p = eroe('lama', 'fulmine'), l = Array.from({ length: 8 }, (_, i) => mostro(i * 2.5, 6, { contro: p, hp: 15 }));
  mondo.mettiMarchi(p, l[0], 1); mondo.applyDamage(l[0], 1e5, p); passa(p, 3000);
  verifica('uno scoppio che uccide passa solo da chi è carico: la catena si prepara', l.filter((m) => m.hp <= 0).length >= 2);
  via(p); via_mostri();
}
{
  const p = eroe('lama', 'montagna'), a = mostro(0, 3, { contro: p, hp: 500 }), b = mostro(2, 4, { contro: p });
  mondo.applyDamage(a, 1e5, p); passa(p, 400);
  verifica('chi non lascia carica non fa scoppiare nessuno', !p.fx('scoppio').length && !perso(b));
  via(p); via_mostri();
}

console.log('Zone a terra e lumi');
{
  const p = eroe('lama', 'fulmine'), a = mostro(0, 3, { contro: p });
  p.slancio = 5; p.gcdUntil = 0; mondo.hit(a, p, 50, { grosso: true });
  verifica('una zona presa in pieno fa barcollare: via lo Slancio, e per un attimo non si lancia', p.slancio === 0 && vicino(p.gcdUntil - adesso, MANO.barcolla, 5) && p.fx('barcolla').length === 1);
  p.slancio = 5; mondo.hit(a, p, 50, { grosso: true });
  verifica('… due zone insieme, una volta sola', p.slancio === 5);
  adesso += 2000; p.shield = 1e6; p.shieldUntil = adesso + 9000; mondo.hit(a, p, 50, { grosso: true });
  verifica('… e chi ha uno scudo che regge non barcolla', p.slancio === 5);
  p.shield = 0; mondo.hit(a, p, 50, {});
  verifica('un colpo normale non fa niente', p.slancio === 5);
  via(p); const q = eroe('lama', 'montagna'); q.pts = 3; q.slancio = 5; mondo.hit(a, q, 50, { grosso: true });
  verifica('con tre pietre attorno si è saldi', q.slancio === 5);
  via(q); via_mostri();
}
{
  const p = eroe('mietitore', 'messe'), a = mostro(0, 3, { contro: p, hp: 500 });
  Math.random = () => 0.001; mondo.applyDamage(a, 1e5, p); Math.random = () => 0.999;
  p.hp = p.maxHp * 0.5; const h = p.hp; passa(p, 300); const presto = p.hp === h; passa(p, 600);
  verifica('i lumi si raccolgono passandoci vicino, dopo un attimo', p.fx('lume', (m) => m.v !== undefined).length === 1 && presto && p.hp > h && !p.lumi.length);
  via(p); via_mostri();
}
verifica('la corsa di ogni classe resta quella di prima: qui non si tocca', CORSA.lama.gcdMin === 850 && !CORSA.mietitore.gcdMin);

Date.now = veraOra; Math.random = veroCaso;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

// Prova della settimana del Sigillo (shared/cofani.js, server/cofani.js; note/prove.md): i tre cofani del Custode Yun, l'albo, e i premi delle Prove e dei boss
// fino ai pezzi più alti del gioco. In un mondo con l'orologio finto: il lunedì arriva quando serve.
// Uso: node tools/prove/cofani.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { SKILLS, ITEMS, VIE, CLASSES, MOBS, PROVE, BOSS_MONDO, ANIME, animePer, radiceDi, equipSlotOf } = await prendi('shared/data.js');
const { COFANI, ORDINE_COFANI, SIGILLI_MAX, valeCofano, dentroFerro, livPremioProva, LIV_PEZZI_MAX } = await prendi('shared/cofani.js');
const { settimana, TITOLI } = await prendi('shared/altolivello.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-cofani-'));
const SETTE = 7 * 86400000;

console.log('I dati');
verifica('tre cofani, dal più facile, e nomi e voci per tutti', ORDINE_COFANI.map((id) => COFANI[id].n).join() === '1,3,6' && ORDINE_COFANI.every((id) => COFANI[id].nome && /\.$/.test(COFANI[id].che) && /»$/.test(COFANI[id].detto)) && COFANI.giada.n === SIGILLI_MAX);
verifica('vale il sigillo più basso fra quelli che servono', valeCofano([12, 9, 4, 3, 3, 2], 'ferro') === 12 && valeCofano([12, 9, 4, 3, 3, 2], 'lacca') === 4 && valeCofano([12, 9, 4, 3, 3, 2], 'giada') === 2 && valeCofano([12, 9], 'lacca') === 0);
verifica('nel ferro ci sono cose che esistono', dentroFerro(8).oggetti.every(([id, n]) => ITEMS[id] && n > 0) && dentroFerro(8).tael === 80000, dentroFerro(8).oggetti.map(([id, n]) => `${ITEMS[id].name} x${n}`).join(', '));
verifica('non si promettono pezzi più alti di quelli che ci sono', Math.max(...Object.values(ITEMS).filter((i) => i.type === 'weapon' && !i.unico && !i.boss).map((i) => i.lvl)) === LIV_PEZZI_MAX);
const dati = path.join(RADICE, 'godot/dati/gioco.json');
if (fs.existsSync(dati)) verifica('gioco.json porta le stesse voci (npm run godot:dati)', JSON.stringify(JSON.parse(fs.readFileSync(dati, 'utf8')).COFANI) === JSON.stringify(COFANI));

// ------------------------------------------------------------------ il mondo, con un orologio finto (mercoledì 6 gennaio 2027, a mezzogiorno)
const veraOra = Date.now, veroCaso = Math.random;
let adesso = Date.UTC(2027, 0, 6, 12);
Date.now = () => adesso;
const db = new DB(path.join(cartella, 'finto.json'));
const mondo = new World(db, { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
const yun = [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'custode' && e.kingdom === 'fenice');
let quanti = 0;
const ARMA = { fulmine: 'sword', montagna: 'sword', pugnali: 'daggers', arco: 'bow', messe: 'scythe', salasso: 'scythe', ossario: 'staff', trapasso: 'staff' };
const pezzoDa = (slot, liv, wt) => Object.entries(ITEMS).filter(([, i]) => (slot === 'weapon' ? i.type === 'weapon' && i.wt === wt : i.type === slot) && i.lvl <= liv && !i.boss && !i.unico).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];
function eroe(via, liv = 50, nome = 'Cof' + ++quanti) {
  const cls = VIE[via].cls, ch = newCharacter(nome, cls, 'fenice');
  Object.assign(ch, { id: 9700 + ++quanti, lvl: liv, via, x: yun.x + 1.5, z: yun.z + 1.5 });
  for (const q of Object.values(SKILLS)) if (q.cls === cls) ch.skills[radiceDi(q.id)] = 10;
  ch.equip.weapon = makeEquip(pezzoDa('weapon', liv, ARMA[via]), 1);
  for (const s of ['head', 'body', 'feet']) ch.equip[s] = makeEquip(pezzoDa(s, liv), 2, 5);
  ch.inv.fill(null);
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); }, acc: { user: ch.name } }, ch);
  p.msg = msg; p.riparoFino = 0; p.r = 0;
  p.ultimo = (t) => msg.filter((m) => m.t === t).at(-1);
  p.detto = (q) => msg.some((m) => ['sys', 'err', 'notice'].includes(m.t) && String(m.m).includes(q));
  p.errore = () => (msg.filter((m) => m.t === 'err').at(-1) || {}).m;
  return p;
}
const via = (...pp) => { for (const p of pp) mondo.removePlayer(p); };
const batti = () => { mondo._altoT = 0; mondo.tickAltoLivello(adesso); };
// Una Prova finita: si apre davvero, si dà per vinta dopo `s` secondi.
function prova(chi, id, kl, s) {
  const p = chi[0];
  for (const q of chi) { const i = q.ch.inv.findIndex((x) => x && x.id === 'sigillo_prova'); if (i >= 0) q.ch.inv[i] = null; q.x = yun.x + 1.5; q.z = yun.z + 1.5; q.lastCombat = 0; }
  p.ch.inv[44] = { id: 'sigillo_prova', n: 1, kl };
  mondo.openTrial(p, yun, id);
  const inst = mondo.instances.get(p.inst);
  if (!inst) throw new Error('la Prova non si apre: ' + p.errore());
  inst.start = adesso - s * 1000;
  mondo.completeTrial(inst);
  for (const q of chi) mondo.leaveTrial(q);
  if (mondo.instances.get(inst.id)) mondo.closeTrial(inst);
  for (const q of chi) q.ch.inv.fill(null);
}

console.log('I sigilli');
{
  const p = eroe('fulmine');
  verifica('entrando si sa a che punto si è', p.ultimo('cofani') && p.ultimo('cofani').k.length === 0 && p.ultimo('cofani').p === null && p.ultimo('cofani').fine > 0);
  p.msg.length = 0; prova([p], 'cripta', 6, 300);
  verifica('una Prova in tempo mette un sigillo, e si dice che cosa si apre', p.ch.cofani.k.join() === '6' && p.detto('Cofano di Ferro si apre') && p.ultimo('cofani').nuovo === 6);
  p.msg.length = 0; prova([p], 'cripta', 8, PROVE.cripta.timeLimit + 30);
  verifica('fuori tempo no', p.ch.cofani.k.join() === '6' && !p.detto('Sigillo 2'));
  prova([p], 'forgia', 9, 400);
  verifica('il secondo: quanti ne mancano', p.ch.cofani.k.join() === '9,6' && p.detto('ancora uno e si apre il Cofano di Lacca'));
  for (const kl of [4, 4, 3, 2]) prova([p], 'cripta', kl, 300);
  p.msg.length = 0; prova([p], 'cripta', 5, 300);
  verifica('oltre i sei resta il migliore', p.ch.cofani.k.join() === '9,6,5,4,4,3' && p.detto('la migliora') === false && p.detto('li migliora'), p.ch.cofani.k.join());
  p.x = yun.x + 1.5; p.z = yun.z + 1.5;          // (uscendo dalla Prova si torna in piazza)
  mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: 'ferro' });
  verifica('prima del lunedì non si apre niente', p.detto('si apriranno lunedì') && p.ch.cofani.k.length === 6);
  const a = eroe('arco'), b = eroe('trapasso');
  mondo.command(a, '/invita ' + b.name); if (!a.party) { mondo.partyInvite && mondo.partyInvite(a, b.name); }
  if (a.party !== b.party || !a.party) { const g = { id: 77, leader: a.id, members: [a.id, b.id] }; mondo.parties.set(77, g); a.party = b.party = 77; }
  prova([a, b], 'cripta', 7, 350);
  verifica('in gruppo un sigillo a testa', a.ch.cofani.k.join() === '7' && b.ch.cofani.k.join() === '7');
  via(p, a, b);
}

console.log('Il lunedì');
{
  const p = eroe('fulmine', 52);
  p.ch.cofani = { s: settimana(adesso), k: [9, 6, 6, 5, 5, 4], pronti: null };
  adesso = Date.UTC(2027, 0, 10, 23, 59, 50); batti();
  verifica('domenica sera ancora niente', !p.ch.cofani.pronti && p.ch.cofani.k.length === 6);
  adesso += 15000; p.msg.length = 0; batti();
  verifica('passata la mezzanotte i cofani sono pronti, e i sigilli ripartono', p.ch.cofani.pronti && p.ch.cofani.pronti.k.length === 6 && !p.ch.cofani.k.length && p.detto('Il Custode Yun ha dei cofani') && p.ultimo('cofani').p.length === 6);
  p.ch.equip.feet = makeEquip(pezzoDa('feet', 20), 0);
  p.msg.length = 0; mondo.onNpc(p, yun.id); if (!p.ultimo('trial')) mondo.sendTrialInfo(p, yun.id);
  const D = p.ultimo('trial').cof.dentro;
  verifica('si vede che cosa c\'è dentro', D.ferro && D.lacca && D.giada, `${ITEMS[D.lacca.id].name} +${D.lacca.up} · ${ANIME[D.giada.an].nome} +${D.giada.up}`);
  verifica('la lacca è il pezzo più indietro, da indossare subito, già battuto', equipSlotOf(ITEMS[D.lacca.id]) === 'feet' && ITEMS[D.lacca.id].lvl === 50 && D.lacca.r === 3 && D.lacca.up === 5);
  verifica('la giada è leggendaria, della sua arma, con un\'anima che parla alla sua Via', D.giada.r === 4 && ITEMS[D.giada.id].wt === 'sword' && ITEMS[D.giada.id].lvl === 50 && animePer('sword', 'fulmine').includes(D.giada.an) && D.giada.up === 2);
  mondo.sendTrialInfo(p, yun.id);
  verifica('tornare a guardare non cambia niente', JSON.stringify(p.ultimo('trial').cof.dentro) === JSON.stringify(D));
  p.ch.via = 'montagna'; mondo.recalc(p); mondo.sendTrialInfo(p, yun.id);
  const M = p.ultimo('trial').cof.dentro;
  verifica('cambiata Via, la giada parla a quella nuova', animePer('sword', 'montagna').includes(M.giada.an) && M.lacca.id === D.lacca.id);
  p.ch.via = 'fulmine'; mondo.recalc(p); mondo.sendTrialInfo(p, yun.id);
  verifica('… e tornando indietro si ritrova quella di prima', JSON.stringify(p.ultimo('trial').cof.dentro.giada) === JSON.stringify(D.giada));
  const pieno = () => { for (let i = 0; i < p.ch.inv.length; i++) p.ch.inv[i] = { id: 'spada_ferro', n: 1, up: 0, r: 0, b: [], s: [], fs: 0 }; };
  pieno(); mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: 'giada' });
  verifica('con la borsa piena non si perde niente', p.detto('Inventario pieno') && !!p.ch.cofani.pronti);
  p.ch.inv[0] = p.ch.inv[1] = null; mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: 'ferro' });
  verifica('… e il ferro non si apre finché non ci sta tutto', /non si apre finché non ci sta tutto/.test(p.errore()) && !!p.ch.cofani.pronti, p.errore());
  mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: '__proto__' }); mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano' });
  p.ch.sete = 900; p.msg.length = 0;
  mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: 'giada' });
  const preso = p.ch.inv.find((s) => s && s.an);
  verifica('se ne apre uno: il pezzo è nella borsa, uguale a quello visto', preso && preso.an === D.giada.an && preso.up === D.giada.up && preso.id === D.giada.id && p.ultimo('cofano').q === 'giada' && p.ch.sete === 0);
  verifica('gli altri due si richiudono, e la finestra lo dice', !p.ch.cofani.pronti && p.ultimo('trial').cof.p === null && p.ultimo('trial').cof.dentro === null && p.ultimo('cofani').p === null);
  mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: 'ferro' });
  verifica('… e non se ne apre un secondo', /lunedì/.test(p.errore()));
  // l'arma nuova: non una che si ha già
  const altre = new Set();
  for (let i = 0; i < 12; i++) { p.ch.cofani.pronti = { k: [8, 8, 8, 8, 8, 8], cosa: {} }; altre.add(mondo.dentroCofani(p).giada.an); }
  verifica('la giada dà un nome che non si ha ancora, finché ce n\'è', !altre.has(D.giada.an) && altre.size === animePer('sword', 'fulmine').length - 1, [...altre].map((a) => ANIME[a].nome).join(', '));
  p.ch.inv.fill(null); animePer('sword', 'fulmine').forEach((an, i) => { p.ch.inv[i] = { ...makeEquip(D.giada.id, 4), an }; });
  p.ch.cofani.pronti = { k: [8, 8, 8, 8, 8, 8], cosa: {} };
  verifica('… e quando si hanno tutti ne dà comunque una', animePer('sword', 'fulmine').includes(mondo.dentroCofani(p).giada.an));
  via(p);
}
{
  const p = eroe('messe', 44); const tael = p.ch.tael;
  p.ch.cofani = { s: settimana(adesso) - 1, k: [6], pronti: null };
  mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: 'lacca' });
  verifica('con un sigillo solo la lacca resta chiusa', /vuole 3 sigilli/.test(p.errore()), p.errore());
  mondo.handle(p, { t: 'trial', npc: yun.id, a: 'cofano', p: 'ferro' });
  verifica('il ferro: roba per il fabbro e tael', dentroFerro(6).oggetti.every(([id, n]) => mondo.countItem(p, id) === n) && p.ch.tael === tael + 60000);
  p.ch.cofani.pronti = { k: [4], cosa: {} }; p.ch.cofani.s = settimana(adesso) - 3; p.ch.cofani.k = [];
  verifica('chi non è venuto lo ritrova, anche dopo settimane', mondo.cofaniDi(p).pronti.k.join() === '4');
  p.ch.cofani.s = settimana(adesso) - 1; p.ch.cofani.k = [7, 5];
  verifica('… finché non ne guadagna di nuovi', mondo.cofaniDi(p).pronti.k.join() === '7,5');
  const lontano = eroe('ossario'); lontano.ch.cofani = { s: settimana(adesso), k: [], pronti: { k: [5], cosa: {} } }; lontano.x += 60;
  mondo.handle(lontano, { t: 'trial', npc: yun.id, a: 'cofano', p: 'ferro' });
  verifica('da lontano non si apre niente', !!lontano.ch.cofani.pronti);
  const giro = JSON.parse(JSON.stringify(p.ch.cofani));
  verifica('tutto sta nel salvataggio', JSON.stringify(giro) === JSON.stringify(p.ch.cofani));
  via(p, lontano);
}

console.log("L'albo");
{
  const a = eroe('fulmine', 50, 'Shiro'), b = eroe('arco', 50, 'Yumi'), c = eroe('messe', 50, 'Ren');
  mondo.db.data.albo = null;
  prova([a], 'cripta', 6, 400); prova([a], 'cripta', 6, 500);
  verifica('di ogni compagnia resta la migliore', mondo.albo().r.cripta.length === 1 && mondo.primoAlbo('cripta').t === 400);
  c.msg.length = 0; prova([b], 'cripta', 7, 700);
  verifica('chi passa in testa si sa', mondo.primoAlbo('cripta').n.join() === 'Yumi' && c.detto('in testa Yumi con un +7 in 11:40'));
  prova([c], 'forgia', 7, 540);
  mondo.sendTrialInfo(c, yun.id);
  const righe = Object.fromEntries(c.ultimo('trial').prove.map((x) => [x.id, x.albo]));
  verifica('la finestra di Yun la mostra, Prova per Prova', righe.cripta.n.join() === 'Yumi' && righe.forgia.n.join() === 'Ren' && righe.giardino === null);
  adesso += SETTE; a.msg.length = c.msg.length = 0; batti();
  verifica('il lunedì il titolo va a chi ha fatto la più alta; a parità, a chi aveva più tempo avanzato', mondo.titoliDi(c.ch).includes('sigillo_alto') && !mondo.titoliDi(b.ch).includes('sigillo_alto') && !!TITOLI.sigillo_alto && c.detto(TITOLI.sigillo_alto.nome) && a.detto('Il Sigillo più alto della settimana: +7 di Ren'));
  verifica('… e l\'albo riparte vuoto', !Object.keys(mondo.albo().r).length && a.ch.cofani.pronti && a.ch.cofani.pronti.k.join() === '6,6');
  mondo.mettiTitolo(c, 'sigillo_alto');
  const portato = c.ch.titolo; adesso += SETTE; batti();
  verifica('dopo una settimana senza Prove il titolo torna a Yun', portato === 'sigillo_alto' && c.ch.titolo !== 'sigillo_alto' && !mondo.titoliDi(c.ch).includes('sigillo_alto'));
  via(a, b, c);
}

console.log('I premi, fino in cima');
{
  const livelli = (p, id, kl) => { const out = []; const vera = mondo.addItem.bind(mondo); mondo.addItem = (q, it, n, up, inst) => { if (inst && ITEMS[it].lvl) out.push(ITEMS[it].lvl); return vera(q, it, n, up, inst); }; mondo.trialRewards(p, kl, true, PROVE[id]); delete mondo.addItem; p.ch.inv.fill(null); return out; };
  const alto = eroe('fulmine', 62), mezzo = eroe('fulmine', 45), basso = eroe('fulmine', 30);
  const A = livelli(alto, 'giardino', 6), B = livelli(mezzo, 'forgia', 8), C = livelli(basso, 'cripta', 12);
  verifica('al 62 le Prove danno pezzi del 60 (prima si fermavano al 45)', A.length > 2 && A.every((l) => l === 60), [...new Set(A)].join());
  verifica('al 45 non più di cinque livelli sopra', Math.max(...B) === 50, [...new Set(B)].join());
  verifica('al 30 com\'era prima', Math.max(...C) === 45 && livPremioProva(30, 2) === 32 && livPremioProva(20, 2) === 30, [...new Set(C)].join());
  const da = (id) => { const p = alto, visti = []; for (let i = 0; i < 6; i++) { const prima = p.ch.inv.length; void prima; mondo.premiBoss(p, id, BOSS_MONDO[id], { ...MOBS[id], name: id, tael: [1, 2] }); for (const s of p.ch.inv) if (s && ITEMS[s.id].lvl && !ITEMS[s.id].boss && !ITEMS[s.id].unico) visti.push(ITEMS[s.id].lvl); p.ch.inv.fill(null); } return visti; };
  const D = da('dormiente_lago'), S = da('colui_che_sedeva'), K = da('colosso_ardente');
  verifica('i boss del mondo danno pezzi del loro livello', D.length && D.every((l) => l === 60) && S.every((l) => l === 55 || l === 60) && K.every((l) => l === 35), `Dormiente ${[...new Set(D)]} · Colui che Sedeva ${[...new Set(S)]} · Colosso ${[...new Set(K)]}`);
  via(alto, mezzo, basso);
}

console.log('I comandi per provare');
{
  const p = eroe('salasso', 48); p.gm = true;
  mondo.command(p, '/cofani pronti 6 8');
  verifica('/cofani pronti 6 8', p.ch.cofani.pronti.k.join() === '8,8,8,8,8,8');
  mondo.command(p, '/cofani sigillo 5'); mondo.command(p, '/cofani lunedi');
  verifica('/cofani sigillo, poi lunedi', p.ch.cofani.pronti.k.join() === '5' && p.ch.cofani.s === settimana(adesso));
  mondo.command(p, '/cofani albo forgia 9 391 Shiro,Yumi'); mondo.command(p, '/cofani');
  verifica('/cofani albo', mondo.primoAlbo('forgia').kl === 9 && p.detto('+9 6:31 Shiro Yumi') && p.detto('Sigilli di questa settimana'));
  const q = eroe('salasso', 48); mondo.command(q, '/cofani pronti 6 8');
  verifica('chi non è Game Master non può', !q.ch.cofani.pronti);
  via(p, q);
}

Date.now = veraOra; Math.random = veroCaso; void CLASSES;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

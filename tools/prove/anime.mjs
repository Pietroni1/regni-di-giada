// Prova delle anime delle armi leggendarie (shared/anime.js, server/anime.js; progetto: note/anime.md): ogni anima cambia una tecnica.
//  · i dati: nomi, tecniche, Vie; gioco.json porta le stesse voci;
//  · gli oggetti: chi trova un'arma leggendaria trova un'anima che parla alla sua Via; ascensione, armi di prima, borsa, travaso dal fabbro;
//  · i poteri, uno per uno, in un mondo con l'orologio finto; nessuno sveglia chi non sta combattendo; cambiata l'arma tutto si spegne.
// Uso: node tools/prove/anime.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);          // (su Windows un percorso nudo non si importa)
const { SKILLS, ITEMS, VIE, CLASSES, ANIME, animePer, TRAVASO, costoTravaso, SETE, radiceDi } = await prendi('shared/data.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`);
}
const vicino = (a, b, tol) => Math.abs(a - b) <= tol;
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-anime-'));
const ARMA = { fulmine: 'sword', montagna: 'sword', pugnali: 'daggers', arco: 'bow', messe: 'scythe', salasso: 'scythe', ossario: 'staff', trapasso: 'staff' };
const armaDi = (wt, liv) => Object.entries(ITEMS).filter(([, it]) => it.type === 'weapon' && it.wt === wt && it.lvl <= liv).sort((a, b) => b[1].lvl - a[1].lvl)[0][0];

// ------------------------------------------------------------------ i dati
console.log('I dati');
{
  const guai = [];
  for (const [id, a] of Object.entries(ANIME)) {
    const sk = SKILLS[a.tec];
    if (!sk || sk.cls !== a.cls) guai.push(`${id}: ${a.tec} non è della classe`);
    else if (sk.via && sk.via !== a.via) guai.push(`${id}: ${a.tec} è di un'altra Via`);
    if (!a.wt.every((w) => CLASSES[a.cls].weapons.includes(w))) guai.push(`${id}: arma non della classe`);
    if (!a.nome || !a.storia || !/[.»]$/.test(a.desc) || !['branchi', 'duelli', 'difesa', 'cura'].includes(a.per)) guai.push(`${id}: testi`);
    if (!a.desc.includes(sk.name) && !a.desc.includes(sk.name.split(' ')[0])) guai.push(`${id}: la descrizione non nomina ${sk.name}`);
  }
  if (new Set(Object.values(ANIME).map((a) => a.nome)).size !== Object.keys(ANIME).length) guai.push('nomi ripetuti');
  verifica('ogni anima cambia una tecnica della sua classe e della sua Via, e ha nome, testo e storia', !guai.length, guai.join(' · '));
  const quante = Object.keys(VIE).map((v) => [v, animePer(ARMA[v], v)]);
  verifica('ogni Via ne ha almeno due fra cui scegliere, tutte sue o della classe', quante.every(([v, l]) => l.length >= 2 && l.every((id) => !ANIME[id].via || ANIME[id].via === v)), quante.map(([v, l]) => `${v} ${l.length}`).join(' · '));
  const dati = path.join(RADICE, 'godot/dati/gioco.json');
  if (fs.existsSync(dati)) verifica('gioco.json porta le stesse voci (npm run godot:dati)', JSON.stringify(JSON.parse(fs.readFileSync(dati, 'utf8')).ANIME) === JSON.stringify(ANIME));
}

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now, veroCaso = Math.random, veraSveglia = globalThis.setTimeout;
let adesso = veraOra();
Date.now = () => adesso;
globalThis.setTimeout = (f, ms, ...a) => (new Error().stack.includes('mano.js') ? 0 : veraSveglia(f, ms, ...a));
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
let quanti = 0;
const QUI = { x: -228, z: -228 };
function eroe(via, anima = null, { liv = 40, party = null } = {}) {
  const cls = VIE[via].cls, ch = newCharacter('Ani' + ++quanti, cls, 'fenice');
  Object.assign(ch, { id: 9000 + quanti, lvl: liv, via, ...QUI });
  for (const q of Object.values(SKILLS)) if (q.cls === cls) ch.skills[radiceDi(q.id)] = 10;
  ch.equip.weapon = makeEquip(armaDi(ARMA[via], liv), anima ? 4 : 0); ch.equip.weapon.b = [];
  if (anima) ch.equip.weapon.an = anima;
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); } }, ch);
  p.msg = msg; p.riparoFino = 0; p.r = 0; if (party) p.party = party;
  p.fx = (k, f = () => true) => msg.filter((m) => m.t === 'fx' && m.k === k && f(m));
  p.vede = (f = () => true) => p.fx('anima', f);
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
const pronto = (p) => { p.res = p.rmax; p.cds = {}; p.gcdUntil = 0; p.casting = null; p.coda = null; };
function usa(p, sid, e) { pronto(p); mondo.onSkill(p, sid, e ? e.id : 0); if (p.casting) passa(p, p.casting.until - adesso + 5); }
const perso = (m) => 1e6 - m.hp;
const colpi = (p, id, e) => p.fx('hit', (m) => m.sk === 'anima_' + id && (!e || m.d === e.id));
const uno = (p) => Math.max(p.atk, p.matk) * (1 + p.dmgPct / 100) * 1.0998;          // col caso finto ogni colpo è il più alto della sua forchetta
Math.random = () => 0.999;                                     // niente critici, niente lampi, danno sempre uguale

console.log('Gli oggetti');
{
  Math.random = veroCaso;
  const guai = [];
  for (const v of Object.keys(VIE)) {
    const buone = animePer(ARMA[v], v), viste = new Set();
    for (let i = 0; i < 120; i++) { const s = makeEquip(armaDi(ARMA[v], 40), 4, 0, v); viste.add(s.an); if (!buone.includes(s.an)) guai.push(`${v}: ${s.an}`); }
    if (viste.size !== buone.length) guai.push(`${v}: ne escono solo ${viste.size}`);
  }
  verifica('ogni arma leggendaria nasce con un\'anima che parla a chi l\'ha guadagnata, e prima o poi escono tutte', !guai.length, guai.slice(0, 4).join(' · '));
  verifica('le altre rarità, le armature e i pezzi unici degli Esattori no', !makeEquip('spada_40', 3).an && !makeEquip('corazza_40', 4).an && !makeEquip('falce_sipario', 4).an);
  const p = eroe('fulmine'), vecchia = makeEquip('spada_40', 4); delete vecchia.an;
  p.ch.inv[0] = vecchia; mondo.equip(p, 0);
  verifica('un\'arma leggendaria di prima si desta quando la si impugna', animePer('sword', 'fulmine').includes(p.ch.equip.weapon.an) && p.msg.some((m) => m.t === 'sys' && m.m.includes('si desta')));
  const orfana = makeEquip('spada_40', 4); orfana.an = 'centounesimo'; p.ch.inv[0] = orfana; mondo.equip(p, 0);
  verifica('… e così una con l\'anima di una classe che non c\'è più', animePer('sword', 'fulmine').includes(p.ch.equip.weapon.an));
  p.ch.inv[1] = makeEquip('spada_40', 3); p.ch.inv[2] = { id: 'sigillo_ascensione', n: 1, up: 0 };
  Math.random = () => 0.1; mondo.onApply(p, 2, { k: 'i', i: 1 }); Math.random = veroCaso;
  verifica('l\'Ascensione che riesce ne desta una', p.ch.inv[1].r === 4 && animePer('sword', 'fulmine').includes(p.ch.inv[1].an));
  // cadere a terra, raccogliere, passare di mano: l'anima resta con l'arma
  const s = makeEquip('spada_40', 4, 5, 'montagna'), an = s.an;
  mondo.dropInstance(s, p.x, p.z, p.id); const d = [...mondo.ents.values()].find((e) => e.kind === 'drop');
  const vista = mondo.info(d).an; p.ch.inv.fill(null); mondo.onPickup(p, d.id);
  verifica('a terra si vede quale anima è, e raccolta è ancora lei', vista === an && p.ch.inv[0].an === an && p.msg.some((m) => m.t === 'gain' && m.an === an));
  // il travaso
  const fabbro = [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'fabbro'), era = { x: p.x, z: p.z };
  p.x = fabbro.x; p.z = fabbro.z; p.ch.tael = 1e6;
  p.ch.inv[0] = makeEquip('spada_45', 4, 3, 'fulmine'); p.ch.inv[0].an = 'chiodo';
  p.ch.inv[1] = makeEquip('spada_gru', 4, 0, 'fulmine'); p.ch.inv[1].an = 'passatuono'; p.ch.inv[1].s[0] = 'gemma_rubino_1'; mondo.addItem(p, TRAVASO.mat, 10);
  const tael = p.ch.tael, ess = mondo.countItem(p, TRAVASO.mat), prezzo = costoTravaso(45);
  mondo.onTravaso(p, fabbro.id, 0, 1);
  verifica('dal fabbro l\'anima passa alla spada migliore; la vecchia si scioglie e rende le gemme', p.ch.inv[0].id === 'spada_45' && p.ch.inv[0].up === 3 && p.ch.inv[0].an === 'passatuono' && mondo.countItem(p, 'gemma_rubino_1') === 1 && !p.ch.inv.some((x) => x && x.id === 'spada_gru')
    && tael - p.ch.tael === prezzo.tael && ess - mondo.countItem(p, TRAVASO.mat) === prezzo.essenze, `${prezzo.tael} tael e ${prezzo.essenze} essenze`);
  verifica('… al livello 10 costa poco: la prima arma si può tenere viva', costoTravaso(10).tael <= 3000 && costoTravaso(10).essenze === 0, `${costoTravaso(10).tael} tael`);
  p.ch.inv[5] = makeEquip('arco_40', 4, 0, 'arco'); p.ch.inv[6] = makeEquip('spada_40', 3); p.msg.length = 0;
  mondo.onTravaso(p, fabbro.id, 0, 5); mondo.onTravaso(p, fabbro.id, 0, 6); mondo.onTravaso(p, fabbro.id, 6, 0); mondo.onTravaso(p, fabbro.id, 0, 0);
  verifica('fra armi diverse, o non leggendarie, non passa niente e non si paga', p.ch.inv[0].an === 'passatuono' && p.ch.inv[5] && p.ch.inv[6] && !p.ch.inv[6].an && p.msg.filter((m) => m.t === 'err').length === 3 && p.ch.tael === tael - prezzo.tael);
  Object.assign(p, era); p.ch.inv.fill(null);
  // la sete: prima o poi arriva, mai a raffica, mai mai. Si guarda la massa: il più fortunato di duecento può trovarla anche dopo cento nemici, e va bene così
  const attese = [];
  for (let i = 0, n = 0; attese.length < 200 && i < 1500000; i++) { n++; if (mondo.assetato(p, SETE.mob)) { attese.push(n); n = 0; } }
  attese.sort((q, z) => q - z);
  verifica('la sete: un\'arma leggendaria arriva dopo circa duemila nemici, di rado prima di cinquecento e mai oltre seimila', attese.length === 200 && attese[100] > 1800 && attese[100] < 2900 && attese[9] > 500 && attese[199] < 6500, `uno su venti entro ${attese[9]}, la metà entro ${attese[100]}, l'ultimo ${attese[199]}`);
  p.ch.sete = 1e6; const m = mostro(2, 2, { contro: p }), prima = new Set(mondo.ents.keys()); m.aggro.set(p.id, 100); mondo.mobDie(m, p);
  const sua = [...mondo.ents.values()].find((e) => e.kind === 'drop' && !prima.has(e.id) && e.item.r === 4);
  verifica('… cade per lui solo, del suo livello, con un\'anima che gli parla; e la sete si calma', !!sua && sua.owner === p.id && !sua.ownerParty && animePer('sword', 'fulmine').includes(sua.item.an) && ITEMS[sua.item.id].lvl === 40 && p.ch.sete === 0);
  p.ch.sete = 1e6; const f = mondo.spawnMob('fantoccio', p.x, p.z, null, true); f.aggro.set(p.id, 100); mondo.mobDie(f, p);
  verifica('… i fantocci non dissetano', p.ch.sete === 1e6);
  via(p);
  Math.random = () => 0.999;
}

console.log('Le spade');
{
  const A = ANIME.passatuono, p = eroe('fulmine', 'passatuono'), a = mostro(0, 8, { contro: p }), b = mostro(0.6, 4, { contro: p }), l = mostro(9, 5, { contro: p }), z = mostro(0.4, 6);
  usa(p, 'carica', a);
  verifica('Passatuono: la Carica attraversa il bersaglio e finisce dietro', p.z > a.z + 2.5, `${(p.z - a.z).toFixed(1)} m oltre`);
  verifica('… chi stava sulla strada è preso, chi è di lato no', perso(b) > 0 && !perso(l));
  verifica('… e ogni nemico attraversato la fa tornare un secondo prima', vicino(p.cds.carica - adesso, SKILLS.carica.cd * 1000 - 3000, 60), Math.round(p.cds.carica - adesso) + ' ms');
  passa(p, A.fra + 300);
  verifica('… poi il tuono, uno a testa, e li lascia carichi', colpi(p, 'passatuono', a).length === 1 && colpi(p, 'passatuono', b).length === 1 && mondo.marchiDi(a, p) === 1 && vicino(colpi(p, 'passatuono', a)[0].v, uno(p) * A.mult, uno(p) * 0.08));
  via(p); via_mostri(); void z;
}
{
  const A = ANIME.chiodo, p = eroe('fulmine', 'chiodo'), a = mostro(0, 2, { contro: p }), b = mostro(4, 3, { contro: p }), l = mostro(3, 5);
  usa(p, 'lama_tuono', a);
  verifica('Chiodo del Cielo: la spada resta piantata dove cade la Lama del Tuono', p.vede((m) => m.f === 'pianta').length === 1);
  usa(p, 'folgorata', a); passa(p, 600);
  verifica('… un colpo base ne fa partire una saetta sui nemici che combattono, e li carica', colpi(p, 'chiodo', a).length === 1 && colpi(p, 'chiodo', b).length === 1 && mondo.marchiDi(b, p) === 1);
  verifica('… chi non c\'entrava non è toccato', !perso(l) && !l.aggro.size);
  passa(p, A.dur * 1000); p.msg.length = 0; usa(p, 'folgorata', a); passa(p, 600);
  verifica('… e dopo sette secondi non c\'è più', !colpi(p, 'chiodo').length);
  usa(p, 'lama_tuono', a); mondo.ch; p.ch.inv[0] = makeEquip('spada_40', 1); mondo.equip(p, 0); p.msg.length = 0; usa(p, 'folgorata', a); passa(p, 600);
  verifica('… cambiata l\'arma si spegne', !colpi(p, 'chiodo').length);
  via(p); via_mostri();
}
{
  const A = ANIME.frana, p = eroe('montagna', 'frana'), a = mostro(0, 6, { contro: p }), b = mostro(3, 7, { contro: p }), l = mostro(0, 11.4);          // l: fuori dalla Frana, dentro alla corona
  p.pts = 5; usa(p, 'frana', a); passa(p, A.fra - 60);
  const prima = colpi(p, 'frana').length;
  passa(p, 120);
  verifica('Frana Paziente: la terra risponde un attimo dopo, attorno al bersaglio', !prima && colpi(p, 'frana', a).length === 1 && colpi(p, 'frana', b).length === 1 && !perso(l));
  passa(p, 1800);
  verifica('… e le pietre tornano tutte e cinque, non metà', p.pts === 5, p.pts);
  via(p); via_mostri();
}
{
  const A = ANIME.monte, p = eroe('montagna', 'monte'), a = mostro(0, 2, { contro: p }), l = mostro(2, 1);
  usa(p, 'radici_monte'); p.msg.length = 0; p.pts = 0; l.hp = l.maxHp; l.aggro.clear();
  passa(p, A.fermo * 2 + 60);
  const fermo = p.vede((m) => m.f === 'passo').length;
  verifica('Monte che Cammina: da fermi il monte respira piano', fermo === 2, fermo + ' passi');
  p.msg.length = 0; for (let i = 0; i < 4; i++) { p.x += i % 2 ? -3 : 3; passa(p, A.svelto + 20); }
  verifica('… camminando ogni passo fa saltare la terra', p.vede((m) => m.f === 'passo').length === 4 && colpi(p, 'monte', a).length === 4);
  verifica('… e ogni due passi a segno si alza una pietra', p.pts === 3, p.pts);
  verifica('… chi viene colpito si volta', a.aggro.get(p.id) > perso(a) * 3);
  passa(p, A.dur * 1000); p.msg.length = 0; p.x += 5; passa(p, 1500);
  verifica('… dopo otto secondi il monte si ferma', !p.vede((m) => m.f === 'passo').length);
  via(p); via_mostri();
}

console.log('Pugnali e archi');
{
  const A = ANIME.mezzanotte, p = eroe('pugnali', 'mezzanotte'), a = mostro(0, 6, { contro: p });
  usa(p, 'passo_ombra', a);
  verifica('Doppia Mezzanotte: dove si stava resta l\'ombra', p.vede((m) => m.f === 'resta').length === 1);
  mondo.togliMarchi(p, a); p.msg.length = 0; usa(p, 'colpo_rapido', a); const v = p.fx('hit', (m) => m.sk === 'colpo_rapido')[0].v, m0 = mondo.marchiDi(a, p); passa(p, 700);
  verifica('… che ripete il colpo base, più piano, e incide un Marchio anche lei', colpi(p, 'mezzanotte', a).length === 1 && colpi(p, 'mezzanotte', a)[0].v < v * 0.7 && mondo.marchiDi(a, p) === m0 + 1, `${v} e ${colpi(p, 'mezzanotte', a)[0].v}`);
  passa(p, A.dur * 1000); p.msg.length = 0; usa(p, 'colpo_rapido', a); passa(p, 700);
  verifica('… per sei secondi', !colpi(p, 'mezzanotte').length);
  via(p); via_mostri();
}
{
  const A = ANIME.serpi, p = eroe('pugnali', 'serpi'), a = mostro(0, 2, { contro: p }), b = mostro(7, 2, { contro: p }), d = mostro(-7, 2, { contro: p }), l = mostro(3, 7);
  mondo.mettiMarchi(p, a, 5); usa(p, 'taglio_finale', a); passa(p, 2500);
  verifica('Madre delle Serpi: cinque Marchi, tre serpi; due vanno dagli altri e mordono forte', colpi(p, 'serpi', b).length === 1 && colpi(p, 'serpi', d).length === 1 && mondo.marchiDi(b, p) === A.marca);
  verifica('… la terza torna dal bersaglio, piano; chi non combatte non la vede', colpi(p, 'serpi', a).length === 1 && colpi(p, 'serpi', a)[0].v < colpi(p, 'serpi', b)[0].v * 0.6 && !perso(l));
  p.msg.length = 0; mondo.togliMarchi(p, a); usa(p, 'taglio_finale', a); passa(p, 2000);
  verifica('… senza Marchi non nasce niente', !colpi(p, 'serpi').length);
  via(p); via_mostri();
}
{
  const A = ANIME.airone, p = eroe('arco', 'airone'), a = mostro(0, 14, { contro: p }), b = mostro(4, 10, { contro: p }), d = mostro(-4, 8, { contro: p }), l = mostro(3, 12);
  usa(p, 'freccia_piantata', a); usa(p, 'richiamo'); 
  verifica('Airone di Ritorno: le frecce tornano, e l\'airone parte', p.vede().length === 1 && mondo.marchiDi(a, p) === 0);
  passa(p, 2500);
  verifica('… passa sopra a tutti quelli che combattono e pianta una freccia in ognuno', [a, b, d].every((e) => colpi(p, 'airone', e).length === 1 && mondo.marchiDi(e, p) === 1) && !perso(l));
  verifica('… così il Richiamo dopo ha di che tornare', mondo.frecceFuori(p) === 3);
  via(p); via_mostri(); void A;
}
{
  const A = ANIME.autunno, p = eroe('arco', 'autunno'), a = mostro(0, 9, { contro: p });
  usa(p, 'pioggia_frecce', a);
  verifica('Autunno Fermo: ne restano a terra otto', p.terra.length === 8 && p.vede((m) => m.f === 'restano')[0].q.length === 8);
  passa(p, 900 + 900 + A.ogni * 2 + 300); mondo.togliMarchi(p, a);
  const salti = p.vede((m) => m.f === 'salta').length;
  verifica('… una alla volta si strappano da terra e si piantano nel nemico', salti >= 2 && salti <= 4 && p.terra.length === 8 - salti && colpi(p, 'autunno', a).length >= 2, `${salti} saltate`);
  passa(p, A.ogni * 9); usa(p, 'freccia_piantata', a);
  verifica('… e finite quelle, basta', !p.terra.length && p.acceso.autunno === null);
  via(p); via_mostri();
}

console.log('Le falci');
{
  const A = ANIME.testa, p = eroe('messe', 'testa'), a = mostro(0, 2, { contro: p }), b = mostro(5, 5, { contro: p }), l = mostro(-7, 9);
  a.hp = 2e5; usa(p, 'decapitazione', a); passa(p, 2500);
  verifica('Una Tira l\'Altra: la testa rotola dal più vicino e scoppia', a.hp <= 0 && colpi(p, 'testa', b).length === 1 && !perso(l));
  p.msg.length = 0; usa(p, 'decapitazione', b); passa(p, 2500);
  verifica('… chi non è maturo non perde la testa, e non rotola niente', b.hp > 0 && !colpi(p, 'testa').length);
  const g = mostro(3, 3, { contro: p, ty: 'fantoccio' }); g.hp = 2e5; p.msg.length = 0; usa(p, 'decapitazione', g); passa(p, 2500);
  verifica('… da un grosso maturo esce solo la risata, e va a segno', g.hp > 0 && colpi(p, 'testa').length >= 1);
  via(p); via_mostri(); void A;
}
{
  const A = ANIME.covone, p = eroe('messe', 'covone'), a = mostro(2, 3, { contro: p }), b = mostro(-2, 3, { contro: p }), d = mostro(0, 4, { contro: p }), l = mostro(14, 0, { contro: p });
  usa(p, 'sudario');
  verifica('Nessuno Cade Solo: le catene restano su chi è stato preso', p.vede((m) => m.f === 'lega')[0].su.length === 3);
  p.msg.length = 0; const h = [b.hp, d.hp, l.hp]; usa(p, 'primo_taglio', a); const v = p.fx('hit', (m) => m.sk === 'primo_taglio' && m.d === a.id)[0].v;
  verifica('… un colpo a uno arriva in parte agli altri due', vicino(h[0] - b.hp, v * A.pct / 100, 2) && vicino(h[1] - d.hp, v * A.pct / 100, 2) && l.hp === h[2], `${v} e ${h[0] - b.hp}`);
  passa(p, A.dur * 1000 + 100); const q = b.hp; usa(p, 'primo_taglio', a);
  verifica('… per otto secondi', b.hp === q);
  via(p); via_mostri();
}
{
  const A = ANIME.corvi, p = eroe('salasso', 'corvi'), a = mostro(0, 7, { contro: p }), l = mostro(4, 9);
  usa(p, 'balzo_corvo', a); p.pts = 0; p.msg.length = 0; passa(p, A.dur * 1000 + 600);
  const n = colpi(p, 'corvi', a).length;
  verifica('Parlamento dei Corvi: per sei secondi lo stormo becca chi si sta colpendo', n >= 9 && n <= 11 && !perso(l), n + ' beccate');
  verifica('… e ogni quattro beccate rende una Goccia', p.pts === Math.floor(p.vede((m) => m.f === 'becca').length / A.pts), p.pts);
  via(p); via_mostri();
}
{
  const A = ANIME.luna, p = eroe('salasso', 'luna'), a = mostro(0, 6, { contro: p }), b = mostro(2, 7, { contro: p }), l = mostro(-2, 7);
  usa(p, 'luna_sangue', a); passa(p, A.ogni + 60);
  const v = colpi(p, 'luna', a)[0].v;
  verifica('Luna Prigioniera: resta sospesa, e la sua luce ferisce chi ci sta sotto', colpi(p, 'luna', b).length === 1 && mondo.sanguina(p, b) && !perso(l));
  usa(p, 'luna_sangue', a); p.msg.length = 0; passa(p, A.ogni + 60);
  verifica('… rilanciata cresce', vicino(colpi(p, 'luna', a)[0].v, v * 2, v * 0.1) && p.acceso.luna.fase === 2, `${v} e ${colpi(p, 'luna', a)[0].v}`);
  a.hp = 0; mondo.remove(a); passa(p, A.ogni + 60);
  verifica('… caduto chi aveva sotto scivola sopra il più vicino', p.acceso.luna.su === b.id && p.vede((m) => m.f === 'va').length === 1);
  passa(p, A.dur * 1000 + 200);
  verifica('… e dopo sette secondi tramonta', p.acceso.luna === null);
  via(p); via_mostri();
}
{
  const A = ANIME.gelo, p = eroe('salasso', 'gelo'), a = mostro(0, 3, { contro: p }), l = mostro(2, 4);
  p.hp = p.maxHp * 0.3; usa(p, 'patto_sangue');
  verifica('Sangue Freddo: lo scudo c\'è anche quando non avanza niente', vicino(p.shield, p.maxHp * A.scudo / 100, 2) && !!p.guscio);
  p.shield = 0; passa(p, 400);
  verifica('… rotto, i cristalli feriscono chi sta attorno', colpi(p, 'gelo', a).length === 1 && mondo.sanguina(p, a) && !perso(l) && !p.guscio);
  p.msg.length = 0; usa(p, 'patto_sangue'); passa(p, A.dura * 1000 + 300);
  verifica('… e anche se finisce da solo', colpi(p, 'gelo', a).length === 1);
  via(p); via_mostri();
}

console.log('I bastoni d\'ossa');
{
  const A = ANIME.fame, p = eroe('ossario', 'fame'), a = mostro(0, 6, { contro: p }), b = mostro(2, 7, { contro: p, hp: 1e6 }), l = mostro(-2, 7);
  usa(p, 'fauci_tomba', a); passa(p, A.ogni * 2 + 100);
  verifica('Fame Antica: le Fauci restano aperte e masticano chi ci sta sopra', colpi(p, 'fame', a).length === 2 && colpi(p, 'fame', b).length === 2 && !perso(l));
  const era = p.servi ? p.servi.lista.length : 0; b.hp = 1; passa(p, A.ogni + 50);
  verifica('… chi ci muore dentro si rialza dalla parte di chi le ha aperte', b.hp <= 0 && p.servi && p.servi.lista.length === era + 1);
  passa(p, A.dur * 1000); p.msg.length = 0; passa(p, 2500);
  verifica('… per sei secondi', !colpi(p, 'fame').length);
  via(p); via_mostri();
}
{
  const A = ANIME.dado, p = eroe('ossario', 'dado'), l = [mostro(0, 8, { contro: p }), mostro(3, 9, { contro: p }), mostro(6, 10, { contro: p }), mostro(9, 11, { contro: p }), mostro(12, 12, { contro: p })];
  usa(p, 'punta_osso', l[0]); const v0 = p.vede()[0]; p.pts = 0; passa(p, 2500);
  verifica('Dado Truccato: rimbalza su quattro nemici', v0.su.length === 4 && l.slice(1).every((e) => colpi(p, 'dado', e).length === 1));
  verifica('… col sei rende un Osso', v0.su.every((q) => q[2] === 6) && p.pts === 4, p.pts);
  Math.random = () => 0.001; p.msg.length = 0; usa(p, 'punta_osso', l[0]); const v1 = p.vede()[0]; passa(p, 2500); Math.random = () => 0.999;
  verifica('… l\'uno non esce mai: il più basso è due, e fa un terzo', v1.su.every((q) => q[2] === 2) && colpi(p, 'dado', l[1])[0].v < uno(p) * 1.7);
  for (const m of l.slice(1)) mondo.remove(m);
  p.msg.length = 0; usa(p, 'punta_osso', l[0]); passa(p, 2500);
  verifica('… se il nemico è solo ricade su di lui, più piano', colpi(p, 'dado', l[0]).length === 1);
  via(p); via_mostri(); void A;
}
{
  const p = eroe('trapasso', 'ciliegio', { party: 5 }), q = eroe('montagna', null, { party: 5 }), a = mostro(0, 4, { contro: q }), l = mostro(3, 5);
  mondo.parties.set(5, { id: 5, leader: p.id, members: [p.id, q.id] }); q.x += 2;
  q.hp = q.maxHp * 0.4; usa(p, 'trasfusione', q);
  verifica('Ciliegio Ostinato: fiorisce su chi è curato', p.vede((m) => m.f === 'fiorisce')[0].d === q.id && !!q.ciliegio);
  a.stunUntil = 0; mondo.hit(a, q, 10, {});
  verifica('… chi lo colpisce resta legato a un filo del guaritore', mondo.marchiDi(a, p) === 1 && !mondo.marchiDi(l, p) && p.vede((m) => m.f === 'petalo').length === 1);
  const h = q.hp = q.maxHp * 0.5; for (let i = 0; i < 60; i++) { adesso += 50; mondo.updatePlayer(q, adesso, true, 0.05); }
  verifica('… e intanto le ferite si chiudono', q.hp > h);
  via(p); via(q); via_mostri();
}
{
  const A = ANIME.osso, p = eroe('trapasso', 'osso', { party: 6 }), q = eroe('montagna', null, { party: 6 }), a = mostro(2, 3, { contro: q }), l = mostro(3, 5);
  mondo.parties.set(6, { id: 6, leader: p.id, members: [p.id, q.id] }); a.aggro.set(p.id, 1); q.x += 2;
  usa(p, 'gabbia_ossa', q); const pieno = q.shield; q.hp = q.maxHp * 0.4; q.shield = 0; const h = q.hp;
  mondo.updatePlayer(q, adesso, false, 0.005); passa(p, 300);
  verifica('Osso Duro: rotta la Gabbia, le schegge feriscono e legano chi sta attorno', colpi(p, 'osso', a).length === 1 && mondo.marchiDi(a, p) === 1 && !perso(l));
  verifica('… e a chi la portava torna in vita una parte di quello che ha fermato', vicino(q.hp - h, pieno * A.resa / 100 * (1 + p.healPct / 100), pieno * 0.05), `${Math.round(q.hp - h)} su ${pieno}`);
  p.msg.length = 0; usa(p, 'gabbia_ossa', q); const prima = q.guscio; pronto(p); mondo.onSkill(p, 'gabbia_ossa', q.id); passa(p, 300);
  verifica('… rilanciata prima che finisca, scoppia quella di prima', q.guscio !== prima && colpi(p, 'osso', a).length === 1 && q.shield > 0);
  via(p); via(q); via_mostri();
}

console.log('Chi non la sente');
{
  const p = eroe('salasso', 'testa'), a = mostro(0, 3, { contro: p });
  verifica('un\'anima dell\'altra Via tace', mondo.anima(p) === null);
  mondo.cambiaVia(p, 'messe');
  verifica('… e cambiando Via si sveglia', mondo.anima(p) && mondo.anima(p).id === 'testa');
  a.hp = 2e5; const b = mostro(4, 4, { contro: p }); usa(p, 'decapitazione', a); mondo.playerDie(p, a); p.msg.length = 0; adesso += 3000; mondo.passoOra(p, adesso);
  verifica('caduto chi la porta, i colpi in viaggio si perdono', !colpi(p, 'testa', b).length);
  via(p); via_mostri();
}

Date.now = veraOra; Math.random = veroCaso;
fs.rmSync(cartella, { recursive: true, force: true });
// I moduli del server si montano tutti sulla stessa classe: due metodi con lo stesso nome e il secondo copre il primo, in silenzio (era successo coi raid: tickAnime, rompiSpecchio).
{
  const src = fs.readFileSync(new URL('../../server/world.js', import.meta.url), 'utf8'), di = {};
  const VOLUTI = ['canAttack', 'mitigate', 'alleato'];          // mappe.js e incursioni.js ci mettono davanti una regola loro, e poi chiamano quello di prima
  for (const m of new Set([...src.matchAll(/^ {2}(?:async )?([a-zA-Z_]\w*)\(.*\) \{/gm)].map((q) => q[1]))) di[m] = ['world'];
  for (const [, nome] of new Set([...src.matchAll(/import \{[^}]*installa\w+[^}]*\} from '\.\/(\w+)\.js'/g)])) {
    const mod = await import(new URL(`../../server/${nome}.js`, import.meta.url));
    for (const [k, installa] of Object.entries(mod)) {
      if (!k.startsWith('installa')) continue;
      class Finto {}
      installa(Finto);
      for (const q of Object.getOwnPropertyNames(Finto.prototype)) if (q !== 'constructor') (di[q] ||= []).push(nome);
    }
  }
  const doppi = Object.entries(di).filter(([k, l]) => l.length > 1 && !VOLUTI.includes(k));
  verifica('nessun modulo del server copre un metodo di un altro', Object.keys(di).length > 200 && !doppi.length, doppi.map(([k, l]) => `${k}: ${l.join(' e ')}`).join(' · '));
}

console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

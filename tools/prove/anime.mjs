// Prova delle anime delle armi leggendarie (shared/anime.js, server/anime.js; progetto: note/anime.md): ogni anima cambia una tecnica.
//  · i dati: nomi, tecniche, Vie; gioco.json porta le stesse voci;
//  · gli oggetti: chi trova un'arma leggendaria trova un'anima che parla alla sua Via; ascensione, armi di prima, borsa, travaso dal fabbro;
//  · i poteri, uno per uno, in un mondo con l'orologio finto; nessuno sveglia chi non sta combattendo; cambiata l'arma tutto si spegne.
// Uso: node tools/prove/anime.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const { SKILLS, ITEMS, VIE, CLASSES, ANIME, animePer, TRAVASO, costoTravaso, SETE, SEGNI } = await import(path.join(RADICE, 'shared/data.js'));
const { DB } = await import(path.join(RADICE, 'server/db.js'));
const { World, newCharacter, makeEquip } = await import(path.join(RADICE, 'server/world.js'));

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') {
  fatte++;
  if (!ok) fallite++;
  console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`);
}
const vicino = (a, b, tol) => Math.abs(a - b) <= tol;
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-anime-'));
const ARMA = { fulmine: 'sword', montagna: 'sword', pugnali: 'daggers', arco: 'bow', ferro: 'fists', loto: 'fists', tempesta: 'staff', benedizione: 'staff' };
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
globalThis.setTimeout = (f, ms, ...a) => (new Error().stack.includes('segni.js') ? 0 : veraSveglia(f, ms, ...a));
const mondo = new World(new DB(path.join(cartella, 'finto.json')), { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
let quanti = 0;
const QUI = { x: -228, z: -228 };
function eroe(via, anima = null, { liv = 40, party = null } = {}) {
  const cls = VIE[via].cls, ch = newCharacter('Ani' + ++quanti, cls, 'fenice');
  Object.assign(ch, { id: 9000 + quanti, lvl: liv, via, ...QUI });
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
  verifica('le altre rarità e le armature no', !makeEquip('spada_40', 3).an && !makeEquip('corazza_40', 4).an);
  const p = eroe('fulmine'), vecchia = makeEquip('spada_40', 4); delete vecchia.an;
  p.ch.inv[0] = vecchia; mondo.equip(p, 0);
  verifica('un\'arma leggendaria di prima si desta quando la si impugna', animePer('sword', 'fulmine').includes(p.ch.equip.weapon.an) && p.msg.some((m) => m.t === 'sys' && m.m.includes('si desta')));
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

console.log('A chi parla');
{
  const p = eroe('montagna', 'chiodo'), a = mostro(0, 1.6, { contro: p });
  usa(p, 'squarcio', a); usa(p, 'martello_monte', a); passa(p, 1500);
  verifica('un\'anima dell\'altra Via tace', !p.vede().length && mondo.anima(p) === null);
  p.ch.equip.weapon.an = 'frana'; usa(p, 'martello_monte', a);
  verifica('… quella della propria parla', p.vede((m) => m.a === 'frana').length === 1);
  p.ch.inv[0] = makeEquip('spada_40', 0); p.msg.length = 0; mondo.equip(p, 0); const dopo = p.vede((m) => m.f === 'via').length;
  usa(p, 'martello_monte', a); passa(p, 900);
  verifica('cambiata l\'arma tutto quello che era acceso si spegne', dopo === 1 && !p.vede((m) => m.a).length && !Object.keys(p.poteri).length);
  via(p); via_mostri();
}

console.log('Le spade');
{
  const p = eroe('fulmine', 'passatuono'), A = ANIME.passatuono;
  const fila = [6, 8, 10].map((d) => mostro(0, d, { contro: p })), lato = mostro(6, 8, { contro: p });
  usa(p, 'carica', fila[1]);
  const presi = fila.map((m) => perso(m));
  verifica('Passatuono: la Carica passa oltre e prende tutti quelli sulla strada', presi.every((d) => d > 0) && perso(lato) === 0 && p.z > QUI.z + 8 + 3 && fila.every((m) => mondo.segniDi(m, p) === 2), `arriva ${(p.z - QUI.z - 8).toFixed(1)} m più in là`);
  verifica('… e torna pronta prima, tanto per ognuno', vicino(p.cds.carica - adesso, SKILLS.carica.cd * 1000 - 3 * A.resa, 20), `${p.cds.carica - adesso} ms`);
  passa(p, A.fra + 300);
  verifica('… poi arriva il tuono, su ognuno', fila.every((m, i) => vicino(perso(m) - presi[i], uno(p) * A.mult, uno(p) * 0.08)) && colpi(p, 'passatuono').length === 3);
  via(p); via_mostri();
}
{
  const p = eroe('fulmine', 'chiodo'), A = ANIME.chiodo, a = mostro(0, 1.6, { contro: p }), b = mostro(3, 1.6, { contro: p }), ignaro = mostro(-3, 1.6);
  for (let i = 0; i < 3; i++) usa(p, 'squarcio', a);
  const prima = colpi(p, 'chiodo').length;
  usa(p, 'lama_tuono', a); const pianta = p.vede((m) => m.f === 'pianta')[0];
  usa(p, 'squarcio', a); passa(p, 600);
  verifica('Chiodo del Cielo: la spada resta piantata, e il colpo base dopo la fa scaricare su chi le sta vicino', !prima && pianta && colpi(p, 'chiodo', a).length === 1 && colpi(p, 'chiodo', b).length === 1);
  verifica('… mai su chi non sta combattendo', ignaro.hp === 1e6 && !ignaro.aggro.size);
  passa(p, A.dur * 1000); p.msg.length = 0; usa(p, 'squarcio', a); passa(p, 600);
  verifica('… e dopo sette secondi non c\'è più', !colpi(p, 'chiodo').length);
  via(p); via_mostri();
}
{
  const p = eroe('montagna', 'frana'), A = ANIME.frana, a = mostro(0, 1.6, { contro: p }), b = mostro(3.5, 1.6, { contro: p }), c = mostro(A.raggio + 4, 1.6, { contro: p });
  mondo.mettiSegni(p, a, 5); usa(p, 'martello_monte', a); const subito = mondo.segniDi(a, p); passa(p, A.fra + 20);
  verifica('Frana Paziente: la terra risponde attorno al bersaglio e lascia una Crepa', subito === 0 && mondo.segniDi(a, p) === 1 && mondo.segniDi(b, p) === 1 && colpi(p, 'frana').length === 2 && c.hp === 1e6);
  via(p); via_mostri();
}
{
  const p = eroe('montagna', 'monte'), A = ANIME.monte, a = mostro(0, 2, { contro: p }), b = mostro(12, 2, { contro: p });
  usa(p, 'radici_monte'); p.hp = p.maxHp = 1e6; a.segni = {};
  const colpisce = (m) => { mondo.hit(m, p, 10, { auto: 1 }); passa(p, A.ogni + 10); };
  for (let i = 0; i < 4; i++) colpisce(a);
  for (let i = 0; i < 4; i++) colpisce(b);
  passa(p, 800);
  verifica('Monte che Cammina: sei macigni, uno per ogni colpo preso, a chi l\'ha dato', colpi(p, 'monte', a).length === 4 && colpi(p, 'monte', b).length === 2 && mondo.segniDi(a, p) === 4, p.vede((m) => m.f === 'parte').map((m) => m.n).join(' '));
  p.msg.length = 0; usa(p, 'radici_monte'); usa(p, 'martello_monte', a); passa(p, 1200);
  verifica('… e il Martello ne scaglia due sul bersaglio', colpi(p, 'monte', a).length === A.martello && p.poteri.sassi.n === A.n - A.martello);
  via(p); via_mostri();
}

console.log('Pugnali e archi');
{
  const p = eroe('pugnali', 'mezzanotte'), A = ANIME.mezzanotte, a = mostro(0, 6, { contro: p });
  usa(p, 'passo_ombra', a); const o = p.vede((m) => m.f === 'resta')[0]; a.segni = {}; const prima = perso(a);
  a.r = Math.atan2(p.x - a.x, p.z - a.z); p.buffs = [];
  usa(p, 'colpo_rapido', a); const mio = perso(a) - prima, segni = mondo.segniDi(a, p); passa(p, A.fra + 300);
  verifica('Doppia Mezzanotte: l\'ombra resta e ripete il colpo base, col suo Marchio', o && o.x === QUI.x && colpi(p, 'mezzanotte', a).length === 1 && vicino(colpi(p, 'mezzanotte', a)[0].v / mio, A.pct / 100, 0.05) && mondo.segniDi(a, p) === segni + 1, `${Math.round(colpi(p, 'mezzanotte', a)[0].v / mio * 100)}%`);
  passa(p, A.dur * 1000); p.msg.length = 0; usa(p, 'colpo_rapido', a); passa(p, 600);
  verifica('… per sei secondi', !colpi(p, 'mezzanotte').length);
  via(p); via_mostri();
}
{
  const p = eroe('pugnali', 'serpi'), A = ANIME.serpi, a = mostro(0, 1.6, { contro: p }), altri = [2, 4, 6, 8].map((d) => mostro(d, 1.6, { contro: p })), lontano = mostro(0, A.raggio + 6, { contro: p });
  mondo.mettiSegni(p, a, 5); usa(p, 'taglio_finale', a); passa(p, 2500);
  const morsi = altri.map((m) => colpi(p, 'serpi', m).length);
  verifica('Madre delle Serpi: da cinque Marchi tre serpi, sui tre più vicini, tre Marchi e il veleno', morsi.join() === '1,1,1,0' && altri.slice(0, 3).every((m) => mondo.segniDi(m, p) === 3 && m.dots.some((d) => d.sid === 'veleno')) && !colpi(p, 'serpi', lontano).length && !colpi(p, 'serpi', a).length, morsi.join(' '));
  via_mostri(); const solo = mostro(0, 1.6, { contro: p }); mondo.mettiSegni(p, solo, 3); p.msg.length = 0; usa(p, 'taglio_finale', solo); passa(p, 1500);
  verifica('… se è solo tornano da lui: morsi piccoli, e un Marchio solo', colpi(p, 'serpi', solo).length === 2 && mondo.segniDi(solo, p) === 1 && vicino(colpi(p, 'serpi', solo)[0].v / uno(p), ANIME.serpi.piccolo, 0.05));
  p.msg.length = 0; solo.segni = {}; usa(p, 'taglio_finale', solo); passa(p, 1500);
  verifica('… e senza Marchi non nasce niente', !colpi(p, 'serpi').length);
  via(p); via_mostri();
}
{
  const p = eroe('arco', 'airone'), A = ANIME.airone, a = mostro(0, 8, { contro: p }), dietro = [11, 15].map((d) => mostro(0, d, { contro: p })), lato = mostro(5, 11, { contro: p });
  usa(p, 'freccia_perforante', a); p.res = 0; passa(p, 2600);
  verifica('Airone di Ritorno: passa chi sta dietro e ripassa tornando, e lascia un Marchio', dietro.every((m) => colpi(p, 'airone', m).length === 2 && mondo.segniDi(m, p) === 1) && colpi(p, 'airone', a).length === 1 && mondo.segniDi(a, p) === 1 && lato.hp === 1e6);
  verifica('… e rende Energia per ognuno', p.res > 3 * A.energia, `${p.res.toFixed(0)} con quella che torna da sé`);
  via(p); via_mostri();
}
{
  const p = eroe('arco', 'autunno'), A = ANIME.autunno, a = mostro(0, 10, { contro: p }), b = mostro(1.8, 10, { contro: p }), c = mostro(12, 10, { contro: p });
  usa(p, 'pioggia_frecce', a); passa(p, 1500); p.msg.length = 0;
  usa(p, 'freccia_perforante', c); passa(p, 1800);
  const tot = colpi(p, 'autunno', c).reduce((s, m) => s + m.v, 0);
  verifica('Autunno Fermo: la Freccia Perforante chiama tutte quelle rimaste a terra', colpi(p, 'autunno', c).length === A.volate && vicino(tot / (uno(p) * A.mult), 1, 0.08) && p.vede((m) => m.f === 'chiama').length === 1, `${(tot / uno(p)).toFixed(1)} attacchi`);
  p.msg.length = 0; usa(p, 'freccia_perforante', a); passa(p, 1500);
  verifica('… una volta sola', !colpi(p, 'autunno').length);
  void b; via(p); via_mostri();
}

console.log('I pugni');
{
  const p = eroe('ferro', 'gru'), a = mostro(0, 1.6, { contro: p }), l1 = mostro(9, 0, { contro: p }), l2 = mostro(-12, 0, { contro: p }), l3 = mostro(0, -14, { contro: p }), ignaro = mostro(7, 0);
  usa(p, 'calcio_gru'); passa(p, 1800);
  verifica('Due Gru Bianche: vanno dai due più vicini che il calcio non ha preso, e li segnano', [l1, l2].every((m) => colpi(p, 'gru', m).length === 1 && mondo.segniDi(m, p) === 1) && !colpi(p, 'gru', l3).length && !colpi(p, 'gru', a).length && ignaro.hp === 1e6);
  via_mostri(); const b = mostro(0, 1.6, { contro: p }); p.msg.length = 0; usa(p, 'calcio_gru'); passa(p, 1200);
  verifica('… se sono tutti lì picchiano su di loro, senza un segno in più', colpi(p, 'gru', b).length === 2 && mondo.segniDi(b, p) === 1);
  via(p); via_mostri();
}
{
  const p = eroe('ferro', 'centounesimo'), A = ANIME.centounesimo, a = mostro(0, 1.6, { contro: p }), dietro = mostro(0.6, 7, { contro: p }), lato = mostro(5, 5, { contro: p }), spalle = mostro(0, -3, { contro: p });
  mondo.mettiSegni(p, a, 5); usa(p, 'raffica', a); const subito = colpi(p, 'centounesimo').length; passa(p, A.fra + 400);
  verifica('Centounesimo: dopo la Raffica un pugno attraversa il bersaglio e chi ha dietro, e lascia una Brace', !subito && [a, dietro].every((m) => colpi(p, 'centounesimo', m).length === 1 && mondo.segniDi(m, p) === 1) && lato.hp === 1e6 && spalle.hp === 1e6);
  via(p); via_mostri();
}
{
  const p = eroe('ferro', 'fornace'), A = ANIME.fornace, a = mostro(0, 2, { contro: p }), b = mostro(5, 2, { contro: p });
  p.hp = p.maxHp = 1e6; usa(p, 'pelle_bronzo');
  for (let i = 0; i < 4; i++) mondo.hit(a, p, 10, { auto: 1 });
  p.gcdUntil = 0; const cd = p.cds.pelle_bronzo; mondo.onSkill(p, 'pelle_bronzo', 0); passa(p, 200);
  verifica('Fornace Chiusa: si scalda coi colpi presi, e a ripremerla si apre su chi c\'è attorno', cd > adesso && [a, b].every((m) => vicino(perso(m) / (uno(p) * (A.mult + 4 * A.colpo)), 1, 0.08) && mondo.segniDi(m, p) === 2) && !p.buffs.some((q) => q.id === 'pelle_bronzo'), `${(perso(a) / uno(p)).toFixed(2)} attacchi`);
  const prima = perso(a); pronto(p); mondo.onSkill(p, 'pelle_bronzo', 0); passa(p, A.dur * 1000 + 400);
  verifica('… o da sola quando finisce', perso(a) > prima);
  usa(p, 'pelle_bronzo'); a.segni = {}; mondo.mettiSegni(p, a, 4); usa(p, 'raffica', a);
  verifica('… e la scaldano anche le Braci che si fanno esplodere', p.poteri.calore.n === 4);
  via(p); via_mostri();
}
{
  const p = eroe('loto', 'fiore'), A = ANIME.fiore, a = mostro(0, 3, { contro: p }), b = mostro(3, 3, { contro: p }), c = mostro(12, 3, { contro: p });
  usa(p, 'vortice_interiore', a); p.hp = p.maxHp * 0.5; const vita = p.hp; passa(p, A.dur * 1000 + 300);
  const n = colpi(p, 'fiore', b).length;
  verifica('Fiore che Resta: per sei secondi ferisce, e un secondo su due lascia un Seme a chi ci sta dentro', n === A.dur && mondo.segniDi(b, p) === Math.min(SEGNI.max, A.dur / A.marcaOgni) && c.hp === 1e6, `${n} volte`);
  verifica('… e cura chi l\'ha aperto', p.hp - vita > p.maxHp * A.cura / 100 * (A.dur - 1), `${Math.round((p.hp - vita) / p.maxHp * 100)}% della vita`);
  p.msg.length = 0; passa(p, 2000); verifica('… poi si chiude', !colpi(p, 'fiore').length);
  via(p); via_mostri();
}

console.log('I bastoni');
{
  const p = eroe('tempesta', 'sasso'), A = ANIME.sasso, l = [0, 5, 10, 15, 20, 25].map((d) => mostro(d, 8, { contro: p })), ignaro = mostro(0, 10);
  usa(p, 'dardo_luce', l[0]); passa(p, 2600);
  const v = l.map((m) => (colpi(p, 'sasso', m)[0] || {}).v || 0);
  verifica('Sasso sull\'Acqua: quattro rimbalzi, dal più vicino al più vicino, ognuno più forte, e un segno', A.salti === 4 && v[0] === 0 && v[5] === 0 && v[1] < v[2] && v[2] < v[3] && v[3] < v[4] && l.slice(1, 5).every((m) => mondo.segniDi(m, p) === 1) && ignaro.hp === 1e6, v.join(' '));
  via(p); via_mostri();
}
{
  const p = eroe('tempesta', 'luna'), A = ANIME.luna, a = mostro(0, 8, { contro: p }), b = mostro(3, 8, { contro: p });
  usa(p, 'sfera_celeste', a); passa(p, A.ogni * 2 + 50); const una = colpi(p, 'luna', b)[0].v; usa(p, 'sfera_celeste', a); passa(p, A.ogni * 2);
  const due = colpi(p, 'luna', b).at(-1).v;
  verifica('Luna Prigioniera: resta sul bersaglio e la sua luce cade; rilanciata cresce', vicino(due / una, 2, 0.12) && p.vede((m) => m.f === 'sorge').map((m) => m.fase).join() === '1,2', `${una} → ${due}`);
  a.hp = 0; p.msg.length = 0; passa(p, A.ogni + 60);
  verifica('… se chi ha sotto cade scivola sul più vicino', p.vede((m) => m.f === 'va')[0].d === b.id && colpi(p, 'luna', b).length >= 1);
  passa(p, A.dur * 1000); p.msg.length = 0; passa(p, 2500); verifica('… e tramonta', !colpi(p, 'luna').length);
  via(p); via_mostri();
}
{
  const p = eroe('tempesta', 'ultima'), A = ANIME.ultima, a = mostro(0, 8, { contro: p }), peso = () => p.vede((m) => m.a === 'ultima').map((m) => `${m.era}→${m.peso}`).join(' ');
  const giudizio = (n) => { mondo.mettiSegni(p, a, n); usa(p, 'giudizio_cielo', a); passa(p, 900); };
  giudizio(5); const una = mondo.segniDi(a, p), niente = colpi(p, 'ultima').length;
  for (let i = 0; i < 3; i++) giudizio(4);
  const v = colpi(p, 'ultima', a).map((m) => m.v / uno(p));
  verifica('Ultima a Cadere: una Stella resta appesa, e a ogni Giudizio pieno cade più pesante, fino a tre volte', una === 1 && !niente && v.length === 3 && [1, 2, 3].every((k, i) => vicino(v[i], A.mult * k, 0.06)) && mondo.segniDi(a, p) === 1, peso());
  passa(p, A.dur * 1000 + 100); a.segni = {}; p.msg.length = 0; giudizio(5);
  verifica('… dopo quaranta secondi se n\'è andata da sola', !colpi(p, 'ultima', a).length && a.ultima.peso === 1);
  p.msg.length = 0; giudizio(2);
  verifica('… se le Stelle non erano cinque cade lei, e si ricomincia', colpi(p, 'ultima', a).length === 1 && mondo.segniDi(a, p) === 0 && !a.ultima, peso());
  via(p); via_mostri();
}
{
  const p = eroe('benedizione', 'ciliegio', { party: 77 }), q = eroe('montagna', null, { party: 77 }), A = ANIME.ciliegio, a = mostro(0, 3, { contro: q }), b = mostro(3, 3, { contro: q });
  mondo.parties.set(77, { id: 77, leader: p.id, members: [p.id, q.id] });
  q.hp = q.maxHp * 0.4; usa(p, 'tocco_curativo', q); q.hp = q.maxHp * 0.3; const vita = q.hp;
  mondo.hit(a, q, 5, { auto: 1 }); mondo.hit(a, q, 5, { auto: 1 }); mondo.hit(b, q, 5, { auto: 1 });
  verifica('Ciliegio Ostinato: chi colpisce chi hai curato si ritrova un Petalo (uno per volta)', mondo.segniDi(a, p) === 1 && mondo.segniDi(b, p) === 1);
  passa(q, A.dur * 1000 + 100);
  verifica('… e le ferite continuano a chiudersi', q.hp - vita > q.maxHp * A.cura / 100 * (A.dur - 1), `${Math.round((q.hp - vita) / q.maxHp * 100)}% della vita`);
  mondo.hit(a, q, 5, { auto: 1 }); verifica('… per sette secondi', mondo.segniDi(a, p) === 1);
  via(p); via(q); via_mostri();
}
{
  const p = eroe('benedizione', 'specchio', { party: 78 }), q = eroe('montagna', null, { party: 78 }), A = ANIME.specchio, a = mostro(0, 3, { contro: q });
  mondo.parties.set(78, { id: 78, leader: p.id, members: [p.id, q.id] });
  usa(p, 'scudo_giada', q); const pieno = q.shield; q.maxHp = 1e5; q.hp = 5e4; mondo.hit(a, q, pieno * 4, { auto: 1 }); const vita = q.hp; passa(q, 20); passa(p, 200);
  verifica('Specchio Infranto: rotto, ferisce chi c\'è attorno e lascia due Petali', q.shield === 0 && !q.specchio && colpi(p, 'specchio', a).length === 1 && mondo.segniDi(a, p) === 2);
  verifica('… e rende in vita una parte di quello che ha fermato', vicino((q.hp - vita) / (pieno * A.resa / 100 * (1 + p.healPct / 100)), 1, 0.1), `${Math.round(q.hp - vita)} di ${pieno}`);
  usa(p, 'scudo_giada', q); usa(p, 'scudo_giada', q); passa(p, 200);
  verifica('… e se se ne mette un altro il primo scoppia', colpi(p, 'specchio', a).length === 2 && q.shield === pieno && !!q.specchio);
  adesso += 15100; mondo.updatePlayer(q, adesso, false, 0.005); passa(p, 200); verifica('… o quando finisce', colpi(p, 'specchio', a).length === 3);
  via(p); via(q); via_mostri();
}
{
  // i comandi per provarle
  const p = eroe('fulmine'), a = mostro(0, 6, { contro: p }); p.gm = true; usa(p, 'carica', a); p.msg.length = 0;
  mondo.comandoAnima(p, 'monte');
  verifica('/anima mette in mano l\'arma, cambia la Via se serve e rende pronte le tecniche', p.ch.via === 'montagna' && p.ch.equip.weapon.an === 'monte' && p.ch.equip.weapon.r === 4 && !Object.keys(p.cds).length && p.msg.some((m) => m.t === 'cd' && m.s === 'carica' && m.ms === 0));
  p.ch.inv.fill(null); mondo.comandoAnima(p, 'borsa'); const [u, v] = p.ch.inv;
  verifica('… /anima borsa ne mette due nella borsa, pronte per il travaso', u && v && u.an && v.an && u.an !== v.an && ITEMS[u.id].wt === ITEMS[v.id].wt && mondo.countItem(p, TRAVASO.mat) >= 2);
  mondo.comandoAnima(p, 'nessuna'); verifica('… e /anima nessuna la toglie', !p.ch.equip.weapon.an && p.ch.equip.weapon.r === 3);
  via(p); via_mostri();
}
{
  // cadere spegne tutto, e non resta niente in coda
  const p = eroe('fulmine', 'chiodo'), a = mostro(0, 1.6, { contro: p });
  usa(p, 'lama_tuono', a); usa(p, 'squarcio', a); const acceso = !!p.poteri.chiodo; mondo.applyDamage(p, 1e9, a); adesso += 3000;
  verifica('chi cade perde quello che aveva acceso', acceso && p.dead && !p.poteri.chiodo && !p.scoppi.length);
  via(p); via_mostri();
}

Date.now = veraOra; Math.random = veroCaso; globalThis.setTimeout = veraSveglia;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

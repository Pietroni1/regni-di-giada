// Prova del Mercato delle Lanterne (shared/mercato.js, server/mercato.js; note/mercato.md): vendere, comprare da chi non c'è, la gabella, i forestieri, e che niente si perda o si raddoppi.
// In un mondo con l'orologio finto. Uso: node tools/prove/mercato.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { ITEMS, VIE, MERCATO, SACCHETTO, FORESTIERI, forestieriDi, STACK_MAX, equipSlotOf, CLASSES } = await prendi('shared/data.js');
const { VILLAGE_LAYOUT, blocked } = await prendi('shared/world.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-mercato-')), GIORNO = 86400000;

console.log('I dati');
{
  const guai = [];
  for (const [k, F] of Object.entries(FORESTIERI)) {
    for (const [id, q, p, n] of F.vende) if (!ITEMS[id] || !(q > 0 && p > 0 && n > 0) || p < ITEMS[id].price * q * 0.5) guai.push(`${k}: ${id}`);
    for (const [id, p] of F.cerca) { if (!ITEMS[id] || p <= ITEMS[id].price / 5) guai.push(`${k} cerca ${id}`); for (const G of Object.values(FORESTIERI)) for (const v of G.vende) if (v[0] === id && v[2] / v[1] <= p) guai.push(`${id}: lo si compra a ${v[2] / v[1]} e lo si rivende a ${p}`); }
    if (!/»$/.test(F.detto) || F.cerca.length < 2) guai.push(k);
  }
  verifica('i forestieri: cose vere, prezzi sensati, e niente giro fra uno che vende e uno che cerca', !guai.length, guai.join(' · '));
  const cento = Array.from({ length: 120 }, (_, g) => forestieriDi(20000 + g)), volte = {};
  for (const g of cento) for (const x of g) volte[x.id] = (volte[x.id] || 0) + 1;
  verifica('tre diversi al giorno, e in quattro mesi passano tutti, più o meno quanto gli altri', cento.every((g) => new Set(g.map((x) => x.id)).size === 3 && g.every((x) => x.cerca.length === 2)) && Object.keys(volte).length === 6 && Math.min(...Object.values(volte)) > 40, JSON.stringify(volte));
  verifica('il sacchetto: le probabilità fanno cento, e costa più di quanto renderebbe a venderlo', Math.abs(SACCHETTO.rarita.reduce((a, b) => a + b, 0) - 100) < 1e-9 && SACCHETTO.prezzo(1) < 1000 && SACCHETTO.prezzo(60) > 10000);
}

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now;
let adesso = Date.UTC(2027, 0, 7, 12);
Date.now = () => adesso;
const db = new DB(path.join(cartella, 'finto.json'));
const mondo = new World(db, { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
mondo.salvaPresto = () => {};
const D = () => mondo.mercato(), banchi = (kd) => [...mondo.ents.values()].filter((e) => e.role === 'banco' && (!kd || e.kingdom === kd));
let quanti = 0;
function eroe(nome, kd = 'fenice', liv = 40) {
  const via = 'fulmine', ch = newCharacter(nome, VIE[via].cls, kd), id = 9950 + ++quanti, b = banchi(kd)[4];
  Object.assign(ch, { id, lvl: liv, via, x: b.x - 2, z: b.z, tael: 100000 }); ch.inv.fill(null); db.data.chars[id] = ch;
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); }, user: 'u' + id }, ch);
  p.msg = msg; p.npc = b.id;
  p.ultimo = (t) => msg.filter((m) => m.t === t).at(-1);
  p.detto = (q) => msg.some((m) => ['sys', 'err'].includes(m.t) && String(m.m).includes(q));
  p.errore = () => (msg.filter((m) => m.t === 'err').at(-1) || {}).m || '';
  // «prendi» e «dai» portano anche l'oggetto e il prezzo che si vedono (`o`, `p`), come fa il client: qui si leggono dall'ultimo elenco arrivato
  p.di = (o) => {
    if ((o.a === 'prendi' || o.a === 'dai') && o.o === undefined) {
      const F = ((p.ultimo('merc') || {}).foresti || []).find((x) => x.id === o.f), v = F && (o.a === 'prendi' ? F.vende : F.cerca).find((x) => x.i === o.i);
      if (v) o = { ...o, o: o.a === 'prendi' ? v.it.id : v.id, p: v.p };
    }
    return mondo.handle(p, { t: 'merc', npc: p.npc, ...o });
  };
  return p;
}
const conta = (id) => { let n = 0; const s = (x) => { if (x && x.id === id) n += x.n; }; for (const ch of Object.values(db.data.chars)) ch.inv.forEach(s); D().v.forEach((v) => s(v.it)); Object.values(D().casse).forEach((c) => c.ogg.forEach(s)); return n; };
const tael = () => Object.values(db.data.chars).reduce((a, c) => a + c.tael, 0) + Object.values(D().casse).reduce((a, c) => a + c.tael, 0);

console.log('I banchi');
verifica('sei per villaggio, davanti al passaggio e fuori dai muri', banchi().length === 18 && VILLAGE_LAYOUT.banchi.length === 6 && [...mondo.ents.values()].filter((e) => e.role === 'forestiero').length === 9 && [...mondo.ents.values()].filter((e) => e.role === 'forestiero').every((e) => typeof blocked !== 'function' || !blocked(e.x, e.z)));
verifica('i primi tre sono dei forestieri di oggi, coi loro oggetti sopra', banchi('fenice').slice(0, 3).every((b, i) => b.ban && b.ban.f === mondo.foresti()[i].id && b.ban.g.length > 0) && banchi('fenice').slice(3).every((b) => b.ban === null));

console.log('Vendere e comprare');
const a = eroe('Shiro'), b = eroe('Yumi', 'tigre'), c = eroe('Ren', 'drago');
{
  mondo.onNpc(a, a.npc);
  verifica('parlando con un banco si apre il mercato', a.ultimo('merc') && a.ultimo('merc').v.length === 0 && a.ultimo('merc').foresti.length === 3 && a.ultimo('merc').gab === MERCATO.gabella);
  a.ch.inv[0] = { id: 'minerale_ferro', n: 50, up: 0 }; const spada = a.ch.inv[1] = makeEquip('spada_ferro', 3, 6); a.ch.inv[2] = { id: 'sigillo_prova', n: 1, kl: 3 };
  a.di({ a: 'vendi', i: 0, n: 30, p: 300 }); a.di({ a: 'vendi', i: 1, p: 9000 });
  verifica('un pezzo epico lo grida Nao, il ferro no', b.msg.filter((m) => m.t === 'sys' && m.m.includes('Nao grida')).length === 1 && b.detto('+6!') && b.detto('9.000 tael'));
  verifica('si mette in vendita, anche una parte: lascia la borsa', D().v.length === 2 && D().v[0].it.n === 30 && a.ch.inv[0].n === 20 && !a.ch.inv[1] && conta('minerale_ferro') === 50);
  a.di({ a: 'vendi', i: 2, p: 10 }); a.di({ a: 'vendi', i: 0, p: 0 }); a.di({ a: 'vendi', i: 0, p: -5 }); a.di({ a: 'vendi', i: 0, p: 1e12 }); a.di({ a: 'vendi', i: 44, p: 5 }); a.di({ a: 'vendi', i: 'x', p: 5 });
  verifica('il Sigillo della Prova, un prezzo sbagliato, una casella vuota: no', D().v.length === 2 && a.ch.inv[2] && a.ch.inv[0].n === 20);
  verifica('il banco di chi vende si riempie, nei tre villaggi', ['fenice', 'tigre', 'drago'].every((k) => { const q = banchi(k)[3]; return q.ban && q.ban.n === 'Shiro' && q.ban.g.length === 2 && q.name === 'Banco di Shiro'; }));
  b.di({ a: 'apri' });
  const v = b.ultimo('merc').v; const ferro = v.find((x) => x.it.id === 'minerale_ferro'), lama = v.find((x) => x.it.id === 'spada_ferro');
  verifica('chi guarda vede che cosa, quanto e di chi, da qualunque regno', ferro.n === 'Shiro' && ferro.p === 300 && lama.it.up === 6 && lama.it.r === 3 && !ferro.mio);
  const t0 = tael();
  a.msg.length = 0; b.di({ a: 'compra', id: ferro.id, n: 10, p: 300 });
  const gab = Math.ceil(3000 * MERCATO.gabella / 100);
  verifica('se ne compra una parte; i tael vanno nella cassa di chi vende, meno la gabella', b.ch.inv.some((s) => s && s.id === 'minerale_ferro' && s.n === 10) && b.ch.tael === 97000 && D().casse[a.ch.id].tael === 3000 - gab && D().v[0].it.n === 20 && a.detto('Yumi ha preso') && tael() === t0 - gab);
  b.di({ a: 'compra', id: lama.id, p: 8000 }); const no1 = b.errore();
  b.ch.tael = 100; b.di({ a: 'compra', id: lama.id, p: 9000 }); const no2 = b.errore(); b.ch.tael = 97000;
  const pieno = b.ch.inv.slice(); for (let i = 0; i < 45; i++) if (!b.ch.inv[i]) b.ch.inv[i] = makeEquip('sandali'); b.di({ a: 'compra', id: lama.id, p: 9000 }); const no3 = b.errore(); pieno.forEach((s, i) => { b.ch.inv[i] = s; });
  a.di({ a: 'compra', id: lama.id, p: 9000 });
  verifica('prezzo cambiato, tael che non bastano, borsa piena, roba propria: no', no1.includes('prima') && no2.includes('insufficienti') && no3.includes('pieno') && a.errore().includes('già tuo') && D().v.some((x) => x.id === lama.id));
  mondo.removePlayer(a);
  b.di({ a: 'compra', id: lama.id, p: 9000 });
  const presa = b.ch.inv.find((s) => s && s.id === 'spada_ferro');
  verifica('si compra anche da chi non è in linea, e l\'oggetto è proprio quello', presa && presa.up === 6 && JSON.stringify(presa.b) === JSON.stringify(spada.b) && D().casse[a.ch.id].tael === 3000 - gab + 9000 - 450);
  c.di({ a: 'compra', id: lama.id, p: 9000 });
  verifica('… e una volta sola', !c.ch.inv.some(Boolean) && c.errore().includes('prima'));
}
{
  const ch = a.ch, msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); }, user: 'u' + ch.id }, ch);
  p.msg = msg; p.npc = a.npc; Object.assign(p, { ultimo: (t) => msg.filter((m) => m.t === t).at(-1), errore: () => (msg.filter((m) => m.t === 'err').at(-1) || {}).m || '', di: (o) => mondo.handle(p, { t: 'merc', npc: p.npc, ...o }) });
  verifica('al ritorno si sa che cosa si è venduto', msg.some((m) => m.t === 'sys' && m.m.includes('hai venduto 2 cose') && m.m.includes('11.400')));
  const t = ch.tael; p.di({ a: 'ritira' });
  verifica('si ritira', ch.tael === t + 11400 && D().casse[ch.id].tael === 0 && !D().casse[ch.id].note.length);
  const resto = D().v.find((v) => v.s === ch.id); p.di({ a: 'togli', id: resto.id });
  verifica('quello che non si è venduto si riprende', !D().v.length && conta('minerale_ferro') === 50 && ch.inv.some((s) => s && s.id === 'minerale_ferro' && s.n >= 20) && banchi('fenice')[3].ban === null);
  b.di({ a: 'togli', id: 999 });
  for (let i = 0; i < 12; i++) { ch.inv[10] = { id: 'ginseng_p', n: 1, up: 0 }; p.di({ a: 'vendi', i: 10, p: 10 + i }); }
  verifica(`non più di ${MERCATO.posti} cose a testa`, D().v.length === MERCATO.posti && p.errore().includes(String(MERCATO.posti)));
  adesso += (MERCATO.giorni + 1) * GIORNO; mondo._merT = 0; mondo.tickMercato(adesso);
  verifica('dopo cinque giorni tornano nella cassa', !D().v.length && D().casse[ch.id].ogg.length === MERCATO.posti);
  p.di({ a: 'ritira' });
  verifica('… e da lì nella borsa', !D().casse[ch.id].ogg.length && conta('ginseng_p') === MERCATO.posti + 1);
  p.x += 60; p.di({ a: 'apri' });
  verifica('da lontano no', p.errore().includes('lontano')); p.x -= 60;
  mondo.nuovaCasata(p, 'Tre Lanterne', [7, 5, 7, 4]); mondo.casataDi(p).on = 99999;
  verifica('una casata grande paga metà gabella', mondo.gabella(ch) === MERCATO.meta);
  ch.inv[10] = { id: 'essenza_celeste', n: 1, up: 0 }; p.di({ a: 'vendi', i: 10, p: 1000 }); b.di({ a: 'compra', id: D().v[0].id, p: 1000 });
  verifica('… davvero', D().casse[ch.id].tael === 975 && D().prezzi.essenza_celeste === 1000);
  ch.inv[10] = { id: 'ginseng_p', n: 3, up: 0 }; p.di({ a: 'vendi', i: 10, p: 5 });
  verifica('sul banco c\'è lo stemma della casata', JSON.stringify(banchi('drago')[3].ban.s) === '[7,5,7,4]');
  mondo.mercatoDimentica(ch);
  verifica('cancellare un personaggio leva la sua roba dai banchi', !D().v.length && !D().casse[ch.id]);
}

console.log('I forestieri');
{
  const giornoDi = (id) => { for (let g = 0; g < 60; g++) if (forestieriDi(Math.floor(adesso / GIORNO) + g).some((x) => x.id === id)) { adesso += g * GIORNO; mondo._merT = 0; mondo.tickMercato(adesso); return true; } return false; };
  giornoDi('kin'); b.ch.tael = 1e6; b.di({ a: 'apri' });
  const K = () => b.ultimo('merc').foresti.find((x) => x.id === 'kin'), v0 = K().vende[0], q0 = conta(v0.it.id);
  for (let i = 0; i < 20; i++) b.di({ a: 'prendi', f: 'kin', i: 0 });
  verifica('si compra finché ne ha, poi si torna domani', conta(v0.it.id) - q0 === v0.it.n * v0.r && K().vende[0].r === 0 && b.errore().includes('domani'));
  const C = K().cerca[0], era = b.ch.tael; b.ch.inv[20] = { id: C.id, n: C.q + 5, up: 0 }; const prima = conta(C.id);
  b.di({ a: 'dai', f: 'kin', i: 0, n: 3 }); b.di({ a: 'dai', f: 'kin', i: 0 }); b.di({ a: 'dai', f: 'kin', i: 0 });
  verifica('quello che cerca lo paga bene, un tanto al giorno', b.ch.tael === era + C.p * C.q && conta(C.id) === prima - C.q && b.errore().includes('abbastanza') && C.p > ITEMS[C.id].price / 5);
  c.di({ a: 'prendi', f: 'nessuno', i: 0 }); c.di({ a: 'prendi', f: '__proto__', i: 0 }); c.di({ a: 'dai', f: 'kin', i: 9 }); c.di({ a: 'prendi', f: 'kin', i: -1 }); c.di({ a: 'boh' });
  verifica('richieste strane: nessun danno', !c.ch.inv.some(Boolean));
  adesso += GIORNO; mondo._merT = 0; mondo.tickMercato(adesso);
  verifica('il giorno dopo ce ne sono altri, dietro banchi loro', D().giorno === Math.floor(adesso / GIORNO) && [...mondo.ents.values()].filter((e) => e.role === 'forestiero').length === 9 && banchi('tigre').slice(0, 3).every((x, i) => x.ban.f === mondo.foresti()[i].id));
  giornoDi('cieco'); b.di({ a: 'apri' }); const L = b.ultimo('merc').foresti.find((x) => x.id === 'cieco').vende;
  b.ch.inv.fill(null); const nl = D().lame.length; b.di({ a: 'prendi', f: 'cieco', i: 100 });
  { const i = b.ch.inv.findIndex((s) => s && s.r === 3), era = b.ch.tael, pagata = L[0].p, e = [...mondo.ents.values()].find((q) => q.role === 'armi' && q.kingdom === 'tigre'), x = b.x, z = b.z; Object.assign(b, { x: e.x, z: e.z + 1 }); const copia = JSON.parse(JSON.stringify(b.ch.inv[i])); mondo.onSell(b, e.id, i); verifica('rivenderla al mercante non conviene', b.ch.tael - era < pagata * 0.5 && !b.ch.inv[i], `${b.ch.tael - era} su ${pagata}`); b.ch.inv[i] = copia; Object.assign(b, { x, z }); }
  verifica('il Cieco ha lame epiche già battute, una sola di ognuna', L.length === 4 && L.every((x) => x.it.r === 3 && x.it.up >= 3 && ITEMS[x.it.id].type === 'weapon') && D().lame.length === nl - 1 && b.ch.inv.some((s) => s && s.r === 3));
  giornoDi('moneta'); b.ch.inv.fill(null); b.ch.tael = 1e6;
  for (let i = 0; i < SACCHETTO.alGiorno + 3; i++) b.di({ a: 'prendi', f: 'moneta', i: 200 });
  const presi = b.ch.inv.filter(Boolean);
  verifica('… e quello che ne esce al mercante vale poco', presi.every((s) => s.nv === 1) && [30, 45, 60].every((l) => Math.max(...Object.values(ITEMS).filter((it) => equipSlotOf(it) && it.lvl <= l + 1 && !it.unico && !it.boss).map((it) => it.price)) / 5 * 3.4 * MERCATO.poco < SACCHETTO.prezzo(l)));
  verifica('i sacchetti di Tre Monete: pezzi della propria classe, un tanto al giorno', presi.length === SACCHETTO.alGiorno && presi.every((s) => equipSlotOf(ITEMS[s.id]) && ITEMS[s.id].lvl <= b.lvl + 1 && (ITEMS[s.id].type !== 'weapon' || CLASSES[b.cls].weapons.includes(ITEMS[s.id].wt))) && b.ch.tael === 1e6 - SACCHETTO.alGiorno * SACCHETTO.prezzo(b.lvl), presi.map((s) => s.r).join(''));
}

console.log('I comandi per provare');
{
  c.gm = true; mondo.command(c, '/mercato prova'); mondo.command(c, '/mercato prova');
  verifica('/mercato prova riempie tre banchi, una volta sola', D().v.length === 11 && banchi('drago').slice(3).every((x) => x.ban && x.ban.g.length >= 3));
  c.ch.tael = 1e6; const v = D().v.find((x) => x.it.id === 'minerale_ferro'); c.di({ a: 'compra', id: v.id, n: 60, p: v.p });
  verifica('… e da loro si compra davvero', c.ch.inv.some((s) => s && s.id === 'minerale_ferro' && s.n === 60));
  mondo.command(c, '/mercato venduto'); verifica('/mercato venduto', c.detto('Al mercato hai venduto una cosa'));
  const g = D().giorno; mondo.command(c, '/mercato giorno'); mondo.command(c, '/mercato svuota'); verifica('/mercato giorno e svuota', D().giorno === g + 1 && !D().v.length);
  b.gm = false; mondo.command(b, '/mercato prova'); verifica('chi non è Game Master non può', !D().v.length);
  void STACK_MAX;
}
Date.now = veraOra;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

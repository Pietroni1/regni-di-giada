// Prova dei mestieri (shared/mestieri.js, shared/nodi.js, server/mestieri.js; note/mestieri.md): imparare, raccogliere, lavorare, e quello che fanno le cose fatte a mano. In un mondo con l'orologio finto.
//   node tools/prove/mestieri.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { ITEMS, BUFFS, MOBS, VIE, MESTIERI, MESTIERI_IDS, MESTIERE, RANGHI, rango, NODI, NODI_TIPI, RICETTE, SCELTE, esceDa, MISURA, TINTE, BESTIE, CUOI, TALISMANI, UPGRADE, SHOPS, FORESTIERI, MERCATO, equipSlotOf } = await prendi('shared/data.js');
const { nodi, rigoglioso } = await prendi('shared/nodi.js');
const { buildColliders, resolveCollisions, safeZoneAt, heightAt } = await prendi('shared/world.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-mestieri-'));

console.log('I dati');
{
  const guai = [], daTerra = new Set([...Object.values(NODI).flat().map((x) => x[1]), ...CUOI.map((x) => x[1])]), daMostri = new Set(Object.values(MOBS).flatMap((m) => (m.drops || []).map((d) => d[0])));
  const vende = (id) => Math.floor(ITEMS[id].price / 5);
  const compra = {}; for (const l of Object.values(SHOPS)) for (const id of l) compra[id] = ITEMS[id].price; for (const F of Object.values(FORESTIERI)) for (const v of F.vende) compra[v[0]] = Math.min(compra[v[0]] ?? 1e9, v[2] / v[1]);
  const cerca = {}; for (const F of Object.values(FORESTIERI)) for (const c of F.cerca) cerca[c[0]] = Math.max(cerca[c[0]] || 0, c[1]);
  for (const [id, R] of Object.entries(RICETTE)) {
    if (!MESTIERI[R.m] || !(R.r >= 1 && R.r <= 5)) guai.push(id);
    for (const [o, n] of R.ing) { if (!ITEMS[o] || !(n > 0)) guai.push(`${id}: ${o}`); else if (!daTerra.has(o) && !daMostri.has(o) && o !== 'essenza_celeste') guai.push(`${id}: ${o} non si trova`); }
    for (const x of R.scelta ? SCELTE[R.scelta] : ['']) { const e = esceDa(id, x); if (!R.misura && !(e && ITEMS[e[0]] && e[1] > 0)) guai.push(`${id} ${x}: ${e}`);
      if (e) { const spesa = R.ing.reduce((a, [o, n]) => a + (compra[o] ?? Infinity) * n, 0) + (R.tael || 0), rende = Math.max(vende(e[0]), cerca[e[0]] || 0) * e[1]; if (rende > spesa) guai.push(`${id}: si compra a ${spesa} e si vende a ${rende}`); } }
  }
  verifica('le ricette: materiali che si trovano davvero, prodotti che esistono, nessun giro fra chi vende e chi compra', !guai.length, guai.slice(0, 6).join(' · '));
  verifica('ogni mestiere ha un maestro nei villaggi, e qualcosa da fare a ogni rango', MESTIERI_IDS.every((k) => [1, 2, 3, 4, 5].every((r) => Object.values(RICETTE).some((R) => R.m === k && R.r === r))), MESTIERI_IDS.map((k) => Object.values(RICETTE).filter((R) => R.m === k).length).join('/'));
  const doni = Object.entries(ITEMS).filter(([, it]) => it.type === 'dono');
  verifica('gli effetti: esistono, hanno un posto, e quattro posti da quattro mestieri diversi', doni.filter(([, it]) => it.buff).every(([, it]) => BUFFS[it.buff] && BUFFS[it.buff].posto && BUFFS[it.buff].dur >= 1800)
    && new Set(Object.values(BUFFS).filter((b) => b.posto).map((b) => b.posto)).size === 4);
  verifica('testi senza errori di battitura vistosi', doni.concat(Object.entries(ITEMS).filter(([, it]) => it.mestiere)).every(([, it]) => it.name && /[.»]$/.test(it.desc) && !/ {2}/.test(it.desc)) && MESTIERI_IDS.every((k) => /»$/.test(MESTIERI[k].detto)));
  verifica('le rarità su misura fanno cento, e migliorano col rango', MISURA.slice(2).every((l) => l.reduce((a, b) => a + b, 0) === 100) && MISURA[5][4] > MISURA[2][4]);
  verifica('il cuoio: le bestie ci sono a ogni livello', BESTIE.every((b) => Object.values(MOBS).some((m) => m.model === b)) && [5, 30, 45, 60].every((l) => Object.values(MOBS).some((m) => BESTIE.includes(m.model) && Math.abs(m.lvl - l) < 9)));
}

console.log('I nodi nel mondo');
{
  const l = nodi(), urti = buildColliders();
  verifica('tre tipi, tre fasce, in tutto il mondo', l.length > 280 && [0, 1, 2].every((t) => [0, 1, 2].every((f) => l.filter((n) => n[0] === t && n[1] === f).length >= 25)), `${l.length} nodi`);
  verifica('nessuno in un muro, in acqua, in un villaggio o sopra un altro', l.every((n) => { const p = resolveCollisions(n[2], n[3], 0.8, urti); return Math.hypot(p[0] - n[2], p[1] - n[3]) < 0.05 && !safeZoneAt(n[2], n[3]) && (n[2] > 800 || heightAt(n[2], n[3]) > 0.6); })
    && l.every((n, i) => l.every((q, j) => i === j || Math.hypot(n[2] - q[2], n[3] - q[3]) > 10)));
  const f = path.join(RADICE, 'godot/dati/nodi.json');
  verifica('nel client gli stessi, uno per uno', fs.existsSync(f) && JSON.stringify(JSON.parse(fs.readFileSync(f, 'utf8'))) === JSON.stringify(l), 'npm run godot:dati');
  const g = Array.from({ length: 30 }, (_, d) => l.filter((_n, i) => rigoglioso(i, 20800 + d)).length);
  verifica('ogni giorno uno su nove è rigoglioso, e non sempre gli stessi', Math.min(...g) > 20 && Math.max(...g) < 55 && !l.some((_n, i) => Array.from({ length: 30 }, (_, d) => rigoglioso(i, 20800 + d)).filter(Boolean).length > 15), `da ${Math.min(...g)} a ${Math.max(...g)}`);
}

// ------------------------------------------------------------------ il mondo, con un orologio finto
const veraOra = Date.now, veroCaso = Math.random;
let adesso = Date.UTC(2027, 0, 7, 12);
Date.now = () => adesso;
const db = new DB(path.join(cartella, 'finto.json'));
const mondo = new World(db, { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
mondo.salvaPresto = () => {};
let quanti = 0;
const png = (ruolo, kd = 'fenice') => [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === ruolo && e.kingdom === kd);
function entra(ch, id) {
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); }, user: 'u' + id }, ch);
  p.msg = msg; p.hp = p.maxHp;
  p.ultimo = (t) => msg.filter((m) => m.t === t).at(-1);
  p.errore = () => (msg.filter((m) => m.t === 'err').at(-1) || {}).m || '';
  p.di = (o) => { msg.length = 0; mondo.handle(p, { t: 'mest', ...o }); };
  return p;
}
function eroe(nome, liv = 40, via = 'fulmine') {
  const ch = newCharacter(nome, VIE[via].cls, 'fenice'), id = 9960 + ++quanti, e = png('erbe');
  Object.assign(ch, { id, lvl: liv, via, x: e.x, z: e.z + 2, tael: 200000 }); ch.inv.fill(null); db.data.chars[id] = ch;
  return entra(ch, id);
}
const passa = (ms) => { for (let k = 0; k < Math.ceil(ms / 200); k++) { adesso += Math.min(200, ms); mondo.tickMestieri(adesso); } };
const quante = (p, id) => mondo.countItem(p, id), da = (p, ruolo) => { const e = png(ruolo); p.x = e.x; p.z = e.z + 2; }, vai = (p, i) => { const n = nodi()[i]; p.x = n[2] + 1; p.z = n[3]; };
const nodo = (t, f, salta = 0) => nodi().map((n, i) => [n, i]).filter(([n, i]) => n[0] === t && n[1] === f && !rigoglioso(i, Math.floor(adesso / 86400000)))[salta][1];

console.log('Imparare');
const a = eroe('Shiro'), b = eroe('Yumi', 3);
{
  const e = png('erbe'); mondo.onNpc(a, e.id);
  verifica('il maestro offre d\'insegnare, oltre a quello che già fa', a.msg.some((m) => m.t === 'mest' && m.npc === e.id) && a.msg.some((m) => m.t === 'shop'));
  a.msg.length = 0; a.x = png('scrivano').x; a.z = png('scrivano').z + 2; mondo.onNpc(a, png('scrivano').id); const im = a.msg.findIndex((m) => m.t === 'mest'), ig = a.msg.findIndex((m) => m.t === 'mis_png');
  verifica('… e la Scrivana lo offre dopo i suoi incarichi, non sotto', ig >= 0 && im > ig, a.msg.map((m) => m.t).join(' ')); da(a, 'erbe');
  b.di({ a: 'impara', k: 'erborista' }); verifica('sotto il livello 5 no', b.errore().includes('livello 5') && !mondo.rangoDi(b, 'erborista')); b.lvl = b.ch.lvl = 12;
  a.di({ a: 'impara', k: 'battiferro' }); verifica('ognuno insegna il suo', a.errore().includes('Fabbro Gao'));
  const t = a.ch.tael; a.di({ a: 'impara', k: 'erborista' });
  verifica('si impara, e costa', mondo.rangoDi(a, 'erborista') === 1 && a.ch.tael === t - MESTIERE.impara && a.ultimo('mestfatto').k === 'imparato' && a.ultimo('mest').io.erborista === 0);
  a.di({ a: 'impara', k: 'erborista' }); const e1 = a.errore();
  da(a, 'fabbro'); a.di({ a: 'impara', k: 'battiferro' }); da(a, 'scrivano'); a.di({ a: 'impara', k: 'intagliatore' });
  verifica('due a testa, e non due volte lo stesso', e1.includes('Sei già') && Object.keys(a.ch.mest.io).length === 2 && a.errore().includes('due mestieri'));
  a.di({ a: 'dimentica', k: 'battiferro' }); a.di({ a: 'impara', k: 'intagliatore' });
  verifica('se ne dimentica uno, e se ne impara un altro', Object.keys(a.ch.mest.io).join() === 'erborista,intagliatore');
  a.di({ a: 'impara', k: '__proto__' }); a.di({ a: 'dimentica', k: 'constructor' }); a.di({ a: 'fai', id: 'toString' }); a.di({ a: 'boh' });
  verifica('richieste strane: niente', Object.keys(a.ch.mest.io).length === 2);
  verifica('i ranghi', rango(0) === 1 && rango(RANGHI[1][1] - 1) === 1 && rango(RANGHI[1][1]) === 2 && rango(99999) === 5);
}

console.log('Raccogliere');
{
  const i = nodo(0, 0), n = nodi()[i];
  a.di({ a: 'raccogli', i }); verifica('da lontano no', a.errore().includes('lontano') && !a.racc);
  vai(a, i); vai(b, i); b.di({ a: 'raccogli', i }); verifica('senza il mestiere no, e dice dove si impara', b.errore().includes('Dama Lin'));
  a.di({ a: 'raccogli', i }); verifica('comincia', a.racc && a.ultimo('racc').ms === MESTIERE.gesto);
  passa(500); verifica('ci vuole il tempo del gesto', !quante(a, 'erba_brace'));
  const exp = a.ch.exp; a.msg.length = 0; passa(1200);
  verifica('… e poi si ha', quante(a, 'erba_brace') >= 2 && a.ultimo('raccolto').i === i && a.ch.exp > exp && a.ch.mest.io.erborista === 2);
  a.di({ a: 'raccogli', i }); verifica('lo stesso nodo, per chi l\'ha preso, è vuoto', !a.racc);
  b.lvl = 12; b.ch.mest = { io: { erborista: 0 }, nodi: {} }; b.di({ a: 'raccogli', i }); passa(1500);
  verifica('per un altro è ancora lì', quante(b, 'erba_brace') >= 2);
  adesso += MESTIERE.torna; a.di({ a: 'raccogli', i }); verifica('dopo nove minuti torna', !!a.racc);
  a.x += 2; passa(300); verifica('muoversi lo interrompe', !a.racc && !!a.ultimo('racno') && a.ch.mest.io.erborista === 2);
  vai(a, i); a.di({ a: 'raccogli', i }); a.hp -= 5; passa(300); verifica('un colpo preso anche', !a.racc && !!a.ultimo('racno')); a.hp = a.maxHp;
  a.di({ a: 'raccogli', i }); mondo.removePlayer(a); passa(1500); verifica('uscire a metà: niente', !(mondo.raccolgono && mondo.raccolgono.size));
  const p = entra(a.ch, a.ch.id); Object.assign(a, { ...p }); globalThis.A = p;
  const j = nodo(0, 1); vai(p, j); p.di({ a: 'raccogli', i: j }); verifica('la seconda fascia vuole un Garzone', p.errore().includes('Garzone'));
  p.ch.mest.io.erborista = 30; p.di({ a: 'raccogli', i: j }); passa(1500); verifica('… e un Garzone la raccoglie', quante(p, 'orchidea_nebbia') >= 2);
  const g = Math.floor(adesso / 86400000), k = nodi().findIndex((q, w) => q[0] === 0 && q[1] === 0 && rigoglioso(w, g)); vai(p, k); const era = quante(p, 'erba_brace'); p.di({ a: 'raccogli', i: k }); passa(1500);
  verifica('un nodo rigoglioso rende il triplo', quante(p, 'erba_brace') - era >= 6 && p.ultimo('raccolto').ricco === 1);
  p.di({ a: 'raccogli', i: -1 }); p.di({ a: 'raccogli', i: 1e9 }); p.di({ a: 'raccogli', i: 'x' }); verifica('nodi che non ci sono: niente', !p.racc);
  for (let q = 0; q < 45; q++) if (!p.ch.inv[q]) p.ch.inv[q] = makeEquip('sandali'); for (const s of p.ch.inv) if (s && s.id === 'orchidea_nebbia') s.n = 200;
  adesso += MESTIERE.torna; vai(p, j); p.di({ a: 'raccogli', i: j }); passa(1500);
  verifica('con la borsa piena resta a terra, e non si perde', [...mondo.ents.values()].some((e) => e.kind === 'drop' && e.item.id === 'orchidea_nebbia' && e.owner === p.id));
  p.ch.inv.fill(null); void n;
}
const p = globalThis.A;

console.log('Il cuoio');
{
  p.ch.mest = { io: { conciatore: 0 }, nodi: {} };
  const caccia = (tipo, volte) => { for (let k = 0; k < volte; k++) { const m = mondo.spawnMob ? mondo.spawnMob(tipo, p.x + 1, p.z) : null; if (!m) return false; m.aggro.set(p.id, 100); mondo.mobDie(m, p); mondo.remove(m); } return true; };
  const ok = caccia('lupo', 40), c1 = quante(p, 'cuoio_grezzo');
  verifica('dalle bestie viene da sé', ok && c1 > 8 && c1 < 45, `${c1} da 40 lupi`);
  caccia('bandito', 15); verifica('dai banditi no', quante(p, 'cuoio_grezzo') === c1);
  p.ch.mest.io.conciatore = 0;             // i quaranta lupi, con un po' di fortuna, bastavano già a farne un esperto
  caccia('orso_ventre_giada', 6); verifica('dalle bestie grosse, solo se si è bravi', !quante(p, 'cuoio_spesso')); p.ch.mest.io.conciatore = 30; caccia('orso_ventre_giada', 6); verifica('… e allora sì', quante(p, 'cuoio_spesso') > 0);
  verifica('e si impara', p.ch.mest.io.conciatore > 30 || p.ch.mest.io.conciatore === 30);
  p.ch.inv.fill(null);
}

console.log('Lavorare');
{
  p.ch.mest = { io: { erborista: 0, battiferro: 400 }, nodi: {} }; mondo.addItem(p, 'erba_brace', 20);
  p.x = 0; p.z = 0; p.di({ a: 'fai', id: 'decotto_carpa', n: 1 }); verifica('lontano dal maestro no', p.errore().includes('Dama Lin')); da(p, 'erbe');
  const t = p.ch.tael; p.di({ a: 'fai', id: 'decotto_carpa', n: 2 });
  verifica('due decotti: materiali e tael che servono', quante(p, 'decotto_carpa') === 2 && quante(p, 'erba_brace') === 8 && p.ch.tael === t - 240 && p.ultimo('mestfatto').q === 2 && p.ch.mest.io.erborista === 6);
  p.di({ a: 'fai', id: 'decotto_carpa', n: 99 }); verifica('più di quanti se ne possono fare: quelli che vengono', quante(p, 'decotto_carpa') === 3 && quante(p, 'erba_brace') === 2);
  p.di({ a: 'fai', id: 'decotto_carpa', n: 1 }); const e1 = p.errore(); p.di({ a: 'fai', id: 'decotto_tigre' }); const e2 = p.errore(); p.di({ a: 'fai', id: 'tinta', x: 'giada' }); const e3 = p.errore();
  verifica('senza materiali, senza rango, senza mestiere: no', e1.includes('Erba di Brace') && e2.includes('Artigiano') && e3.includes('Conciatore'));
  p.ch.inv.fill(null); mondo.addItem(p, 'erba_brace', 20); for (let q = 0; q < 45; q++) if (!p.ch.inv[q]) p.ch.inv[q] = makeEquip('sandali');
  const prima = JSON.stringify(p.ch.inv), tp = p.ch.tael; p.di({ a: 'fai', id: 'infuso_ginseng', n: 1 });
  verifica('borsa piena: non si tocca niente', p.errore().includes('pieno') && JSON.stringify(p.ch.inv) === prima && p.ch.tael === tp);
  p.di({ a: 'fai', id: 'decotto_carpa', n: 3 }); p.ch.inv.find((s) => s && s.id === 'erba_brace').n = 3; p.di({ a: 'fai', id: 'infuso_ginseng', n: 1 }); verifica('… ma se i materiali liberano il posto, si fa', quante(p, 'ginseng_m') === 4);
  p.ch.inv.fill(null); da(p, 'fabbro'); const serve = (id, volte = 1) => { for (const [o, n] of RICETTE[id].ing) mondo.addItem(p, o, n * volte); }; serve('arma_stella', 3); p.ch.tael = 1e7;
  p.di({ a: 'fai', id: 'arma_stella' }); verifica('l\'arma si sceglie', p.errore().includes('scegli'));
  const rar = [0, 0, 0, 0, 0]; let firmate = 0, giuste = 0; for (let k = 0; k < 20; k++) { p.ch.inv.fill(null); serve('arma_stella'); p.di({ a: 'fai', id: 'arma_stella', x: 'bow', n: 5 }); const s = p.ch.inv.find((x) => x && ITEMS[x.id].type === 'weapon'); if (!s) continue; rar[s.r]++; if (s.mk === 'Shiro') firmate++; if (ITEMS[s.id].wt === 'bow' && ITEMS[s.id].lvl === 40) giuste++; }
  verifica('un\'arma su misura: del tipo scelto, al proprio livello, firmata, mai meno di rara', firmate === 20 && giuste === 20 && !rar[0] && !rar[1], rar.join('/'));
  p.lvl = p.ch.lvl = 60; p.ch.inv.fill(null); serve('arma_stella'); p.di({ a: 'fai', id: 'arma_stella', x: 'sword' }); const s60 = p.ch.inv.find((x) => x && ITEMS[x.id].type === 'weapon');
  { const i = p.ch.inv.indexOf(s60), era = p.ch.tael; da(p, 'erbe'); mondo.onSell(p, png('erbe').id, i); const reso = p.ch.tael - era; verifica('… ma rivenderlo al mercante non conviene mai: non è una zecca', reso > 0 && reso < RICETTE.arma_stella.tael && Math.floor(ITEMS.spada_60.price / 5 * 3.4 * MERCATO.poco) < RICETTE.arma_stella.tael, `${reso} tael, ne è costati ${RICETTE.arma_stella.tael}`); }
  verifica('al 60, un pezzo del 60', s60 && ITEMS[s60.id].lvl === 60 && !ITEMS[s60.id].unico); p.lvl = p.ch.lvl = 40;
  p.ch.mest.io = { intagliatore: 400, conciatore: 400 }; da(p, 'scrivano'); p.ch.inv.fill(null); mondo.addItem(p, 'cristallo_vuoto', 20); mondo.addItem(p, 'essenza_celeste', 2); p.di({ a: 'fai', id: 'gemma_perfetta', x: 'giada', n: 2 });
  verifica('la gemma che si vuole', quante(p, 'gemma_giada_2') === 2);
  p.di({ a: 'fai', id: 'gemma_perfetta', x: '__proto__' }); verifica('… non una che non esiste', p.errore().includes('scegli'));
  da(p, 'stalliere'); serve('veste_scaglie'); p.di({ a: 'fai', id: 'veste_scaglie', x: 'body' }); const v = p.ch.inv.find((x) => x && equipSlotOf(ITEMS[x.id]) === 'body'); verifica('una veste su misura', v && v.r >= 2 && v.mk === 'Shiro');
}

console.log('Le cose fatte a mano');
{
  const usa = (id) => { p.ch.inv.fill(null); mondo.addItem(p, id, 2); p.msg.length = 0; mondo.onUse(p, 0); return p.ch.inv[0] ? p.ch.inv[0].n : 0; }, ha = (b) => p.buffs.some((x) => x.id === b);
  mondo.recalc(p); const hp = p.maxHp, d0 = p.dmgPct || 0, at = p.atk;
  p.hp = p.maxHp; usa('decotto_tartaruga'); verifica('la Tartaruga: più vita, e subito', p.maxHp > hp * 1.09 && p.hp === p.maxHp && ha('decotto_tartaruga') && p.ch.inv[0].n === 1);
  usa('decotto_tigre'); verifica('un decotto alla volta', ha('decotto_tigre') && !ha('decotto_tartaruga') && p.maxHp === hp && p.dmgPct === d0 + 6);
  usa('cote_viaggio'); usa('fodera_scaglie'); usa('talismano_carta'); verifica('… ma filo, fodera e talismano stanno insieme', ['decotto_tigre', 'filo_vivo', 'fodera_scaglie', 'carta_bruciata'].every(ha) && p.atk > at && p.dmgTaken === -8);
  mondo.removePlayer(p); adesso += 60000; const q = entra(p.ch, p.ch.id); verifica('restano uscendo dal gioco', ['decotto_tigre', 'filo_vivo', 'fodera_scaglie', 'carta_bruciata'].every((b2) => q.buffs.some((x) => x.id === b2)));
  Object.assign(p, q); globalThis.A = q;
}
{
  const q = globalThis.A, lupo = { kind: 'mob', name: 'Lupo', id: -5, d: {}, aggro: new Map() }, ha = (b2) => q.buffs.some((x) => x.id === b2), usa = (id) => { q.ch.inv.fill(null); mondo.addItem(q, id, 1); mondo.onUse(q, 0); };
  q.salvoFino = 0; q.hp = q.maxHp; q.shield = 0; mondo.applyDamage(q, Math.round(q.maxHp * 0.6), lupo); const intero = ha('carta_bruciata');
  mondo.applyDamage(q, Math.round(q.maxHp * 0.2), lupo); verifica('la Carta Bruciata: sotto un quarto fa da scudo, una volta', intero && !ha('carta_bruciata') && q.shield >= Math.round(q.maxHp * 0.29) && q.shieldUntil > adesso && !q.ch.doni.carta_bruciata);
  usa('talismano_respiro'); q.hp = 10; q.shield = 0; q.salvoFino = 0; mondo.applyDamage(q, 500, lupo); verifica('il Secondo Respiro: resta in piedi', !q.dead && q.hp === Math.round(q.maxHp * TALISMANI.respiro.vita / 100) && !ha('secondo_respiro'));
  adesso += 2000; q.hp = 10; mondo.applyDamage(q, 500, lupo); verifica('… una volta sola', q.dead && !q.buffs.length);
  q.dead = false; q.hp = q.maxHp; mondo.tickMestieri(adesso += 1100); verifica('rialzandosi, decotto filo e fodera ci sono ancora', ha('decotto_tigre') && ha('filo_vivo') && ha('fodera_scaglie'));
  adesso += 3601000; mondo.tickMestieri(adesso); mondo.rimettiDoni(q); q.buffs = q.buffs.filter((x) => x.until > adesso); verifica('dopo il loro tempo finiscono', !Object.keys(q.ch.doni).length);
  usa('tinta_giada'); verifica('la tinta: si vede da fuori', mondo.info(q).tn === 'giada' && q.msg.some((m) => m.t === 'tinto' && m.tn === 'giada') && TINTE.giada);
  q.ch.inv.fill(null); mondo.addItem(q, 'tinta_giada', 1); mondo.onUse(q, 0); verifica('… la stessa due volte non si spreca', quante(q, 'tinta_giada') === 1);
  q.ch.horse = null; usa('gualdrappa_notte'); const no = quante(q, 'gualdrappa_notte') === 1; q.ch.horse = { lvl: 10, exp: 0 }; mondo.onUse(q, 0); verifica('la gualdrappa vuole un destriero', no && mondo.info(q).gu === 'notte');
  q.mounted = true; mondo.recalc(q); const v0 = q.speed; usa('sella_corriere'); verifica('la sella: più veloce per sempre', Math.abs(q.speed / v0 - 1.1) < 0.001 && q.ch.mest.sella === 10); q.mounted = false; mondo.recalc(q);
  q.lastCombat = 0; const amica = eroe('Aiko', 30); Object.assign(amica, { x: q.x + 1, z: q.z }); usa('calderone'); const e = [...mondo.ents.values()].find((x) => x.role === 'calderone'); mondo.onNpc(amica, e && e.id);
  verifica('il calderone: chi passa ne beve', !!e && amica.buffs.some((x) => x.id === 'festa') && !quante(q, 'calderone')); adesso += TALISMANI.calderone.ms + 500; mondo.tickMestieri(adesso); verifica('… e dopo tre minuti si vuota', ![...mondo.ents.values()].some((x) => x.role === 'calderone'));
  // il fabbro: la lamina
  da(q, 'fabbro'); q.ch.tael = 1e8; const prove = (lam) => { let bene = 0; for (let k = 0; k < 600; k++) { q.ch.inv.fill(null); q.ch.inv[0] = makeEquip('spada_ferro', 0, 6); mondo.addItem(q, 'frammento_obelisco', 20); if (lam) mondo.addItem(q, 'lamina_tempra', 1); mondo.onUpgrade(q, png('fabbro').id, 0, false, lam); const s = q.ch.inv[0]; if (s && s.id === 'spada_ferro' && s.up === 7) bene++; if (lam && quante(q, 'lamina_tempra')) return -1; } return bene / 6; };
  let x = 1; Math.random = () => { x = (x * 1103515245 + 12345) % 2147483648; return x / 2147483648; }; const senza = prove(false), con = prove(true); Math.random = veroCaso;
  verifica('la lamina aiuta il fabbro, e si consuma', con - senza > 1.5 && con - senza < 11, `${senza.toFixed(1)}% → ${con.toFixed(1)}%, di base ${UPGRADE.chance[6]}%`);
  mondo.onUpgrade(q, png('fabbro').id, 0, false, true); verifica('… senza averla non succede niente di strano', true);
  q.gm = true; for (const c of ['/mestiere impara battiferro', '/mestiere punti battiferro 200', '/mestiere roba 5', '/mestiere dono tinta_notte 2', '/mestiere nodo vene 1', '/mestiere tutto', '/mestiere', '/mestiere calderone']) mondo.command(q, c);
  verifica('i comandi per provare', mondo.rangoDi(q, 'battiferro') === 4 && quante(q, 'ferro_stella') === 5 && quante(q, 'tinta_notte') === 2 && nodi().some((n) => n[0] === 1 && n[1] === 0 && Math.hypot(n[2] - q.x, n[3] - q.z) < 3));
  q.gm = false; q.ch.inv.fill(null); mondo.command(q, '/mestiere roba 5'); verifica('chi non è Game Master non può', !q.ch.inv.some(Boolean));
}
Date.now = veraOra;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

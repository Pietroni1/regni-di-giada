// Prova della casata (shared/casata.js, server/casata.js; note/casata.md): fondarla, entrarci, i ruoli, il forziere, gli onori e i gradi, gli impegni della settimana, lo stendardo che chiama.
// In un mondo con l'orologio finto. Uso: node tools/prove/casata.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { ITEMS, VIE, PROVE, MOBS, CASATA, GRADI_CASATA, gradoCasata, ONORI, insieme, IMPEGNI, impegniDi, stemmaValido, FIGURE_STEMMA, SCUDI_STEMMA, TINTE_STEMMA, RUOLI_CASATA, PREMI_IMPEGNI, NPC_ROLES } = await prendi('shared/data.js');
const { settimana } = await prendi('shared/altolivello.js');
const { MAPPE } = await prendi('shared/mappe.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-casata-'));

console.log('I dati');
verifica('i gradi salgono, e il forziere non si restringe mai', GRADI_CASATA.length === 10 && GRADI_CASATA.every((g, i) => !i || (g.onori > GRADI_CASATA[i - 1].onori && g.forziere >= GRADI_CASATA[i - 1].forziere && g.esp >= GRADI_CASATA[i - 1].esp)) && gradoCasata(0) === 1 && gradoCasata(1e9) === 10 && gradoCasata(119) === 1 && gradoCasata(120) === 2);
verifica('gli stemmi: figure, scudi, tinte, e non due volte la stessa tinta', FIGURE_STEMMA.length === 24 && SCUDI_STEMMA.length === 8 && TINTE_STEMMA.every((t) => /^#[0-9a-f]{6}$/.test(t[1])) && stemmaValido([1, 0, 2, 4]) && ![[1, 0, 2, 2], [24, 0, 1, 2], [1, 0, 2], [1.5, 0, 1, 2], 'abc', null, [0, 0, 0, 99]].some(stemmaValido));
verifica('tre impegni diversi, gli stessi a guardarli due volte, un\'altra settimana ne porta altri', (() => { const a = impegniDi(150, 3, 4, 50), b = impegniDi(150, 3, 4, 50); const molti = new Set(Array.from({ length: 30 }, (_, i) => impegniDi(150 + i, 3, 4, 50).map((x) => x.k).join())); return a.length === 3 && new Set(a.map((x) => x.k)).size === 3 && JSON.stringify(a) === JSON.stringify(b) && molti.size > 8; })());
verifica('a misura: chi è solo e al livello 15 non riceve Prove né cose da fare in due', Array.from({ length: 60 }, (_, i) => impegniDi(i, 1, 1, 15)).flat().every((x) => IMPEGNI[x.k].liv <= 15 && !IMPEGNI[x.k].min) && impegniDi(5, 1, 8, 60).every((x) => x.n >= 1));
verifica('insieme vale di più', insieme(1) === 1 && insieme(2) === 2.5 && insieme(5) === 7);
const dati = path.join(RADICE, 'godot/dati/gioco.json');
if (fs.existsSync(dati)) { const G = JSON.parse(fs.readFileSync(dati, 'utf8')); verifica('gioco.json porta le stesse voci (npm run godot:dati)', JSON.stringify(G.CASATA?.gradi) === JSON.stringify(GRADI_CASATA) && JSON.stringify(G.CASATA?.tinte) === JSON.stringify(TINTE_STEMMA)); }

// ------------------------------------------------------------------ il mondo, con un orologio finto (giovedì 7 gennaio 2027)
const veraOra = Date.now;
let adesso = Date.UTC(2027, 0, 7, 12);
Date.now = () => adesso;
const db = new DB(path.join(cartella, 'finto.json'));
const mondo = new World(db, { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
mondo.salvaPresto = () => {};
const ume = (kd) => [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'registro' && e.kingdom === kd);
let quanti = 0;
function eroe(nome, liv = 40, kd = 'fenice', via = 'fulmine') {
  const ch = newCharacter(nome, VIE[via].cls, kd), id = 9900 + ++quanti, u = ume(kd);
  Object.assign(ch, { id, lvl: liv, via: liv >= 5 ? via : null, x: u.x + 1.5, z: u.z + 2, tael: 100000 });
  ch.inv.fill(null); db.data.chars[id] = ch;
  return entra(ch);
}
function entra(ch) {
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); }, user: 'u' + ch.id }, ch);
  p.msg = msg; p.lastCombat = 0; p.riparoFino = 0;
  p.ultimo = (t, f = () => true) => msg.filter((m) => m.t === t && f(m)).at(-1);
  p.detto = (q) => msg.some((m) => ['sys', 'err', 'notice', 'chat'].includes(m.t) && String(m.m).includes(q));
  p.errore = () => (msg.filter((m) => m.t === 'err').at(-1) || {}).m || '';
  p.di = (o) => { const u = ume(p.kingdom); mondo.handle(p, { t: 'casata', npc: u.id, ...o }); };
  return p;
}
const via = (...pp) => { for (const p of pp) mondo.removePlayer(p); };
const batti = () => { mondo._altoT = 0; mondo._casT = 0; mondo.tickAltoLivello(adesso); mondo.tickCasata(adesso); };
const presso = (p) => { const u = ume(p.kingdom); p.x = u.x + 1.5; p.z = u.z + 2; };

console.log('Fondarla');
const a = eroe('Shiro'), b = eroe('Yumi', 42, 'fenice', 'arco'), c = eroe('Ren', 30, 'fenice', 'messe'), d = eroe('Tora', 40, 'tigre');
{
  verifica('chi entra sa di non averne', a.ultimo('casata').c === null && !!a.ultimo('casate'));
  a.x += 40; a.di({ a: 'fonda', n: 'Lame Storte', s: [14, 0, 2, 4] });
  verifica('lontano da Ume no', a.errore().includes('Vecchia Ume')); presso(a);
  const no = [['Ab', [1, 0, 2, 4]], ['Troppolungopercristonome', [1, 0, 2, 4]], ['L4me', [1, 0, 2, 4]], ['<b>ciao', [1, 0, 2, 4]], ['Lame Storte', [1, 0, 2, 2]], ['Lame Storte', 'x']].every(([n, s]) => { a.di({ a: 'fonda', n, s }); return !a.ch.cas; });
  verifica('nomi e stemmi sbagliati no', no && a.ch.tael === 100000 || a.ch.cas == null, a.errore());
  const giovane = eroe('Kiku', 10); giovane.di({ a: 'fonda', n: 'Germogli', s: [1, 0, 2, 4] });
  verifica(`prima del livello ${CASATA.liv} no`, !giovane.ch.cas && giovane.errore().includes(String(CASATA.liv))); via(giovane);
  a.ch.tael = 10; a.di({ a: 'fonda', n: 'Lame Storte', s: [14, 0, 2, 4] }); const povera = !a.ch.cas; a.ch.tael = 100000;
  verifica('senza tael no', povera && a.errore().includes('15.000'));
  a.msg.length = b.msg.length = 0; a.di({ a: 'fonda', n: "  Lame   d'Ombra ", s: [14, 0, 2, 4] });
  const S = a.ultimo('casata').c;
  verifica('fondata: nome ripulito, capo, tael spesi, e lo sanno tutti', S && S.n === "Lame d'Ombra" && S.r === 'capo' && S.g === 1 && a.ch.tael === 100000 - CASATA.tael && b.detto('Una nuova casata') && b.ultimo('casate').l.fenice[0].n === "Lame d'Ombra");
  verifica('gli altri vedono lo stemma su chi la porta', JSON.stringify(mondo.info(a).cas) === JSON.stringify({ n: "Lame d'Ombra", s: [14, 0, 2, 4], g: 1 }) && mondo.info(b).cas === null);
  b.di({ a: 'fonda', n: "lame d'ombra", s: [1, 0, 2, 4] }); d.di({ a: 'fonda', n: "Lame d'Ombra", s: [1, 0, 2, 4] });
  verifica('un nome è di una casata sola, anche fra regni diversi', !b.ch.cas && !d.ch.cas && b.errore().includes('già preso'));
  a.di({ a: 'fonda', n: 'Seconda', s: [1, 0, 2, 4] });
  verifica('non se ne fondano due', a.errore() === 'Sei già in una casata');
}
const C = () => mondo.casataDi(a);

console.log('Entrare, ruoli, uscire');
{
  a.di({ a: 'invita', n: 'Tora' });
  verifica('solo del proprio regno', a.errore().includes('regno solo') && !d.ultimo('cinv'));
  a.di({ a: 'invita', n: 'Yumi' });
  const I = b.ultimo('cinv');
  verifica('l\'invito dice chi e quale', I && I.n === "Lame d'Ombra" && I.da === 'Shiro' && I.s.length === 4);
  adesso += 130000; b.di({ a: 'rispondi', ok: 1 });
  verifica('un invito vecchio non vale', !b.ch.cas && b.errore().includes('più valido'));
  a.di({ a: 'invita', n: 'yumi' }); b.di({ a: 'rispondi', ok: 0 });
  verifica('si può dire di no', !b.ch.cas && a.detto('ha detto di no'));
  a.di({ a: 'invita', n: 'Yumi' }); b.di({ a: 'rispondi', ok: 1 });
  verifica('entra, come membro', b.ch.cas === C().id && C().m[b.ch.id].r === 'membro' && a.detto('Yumi è entrat') && a.ultimo('casata').c.m.length === 2 && a.ultimo('casata').c.m[0].n === 'Shiro');
  b.di({ a: 'invita', n: 'Ren' });
  verifica('un membro non invita', !c.ultimo('cinv') && b.errore() === 'Non tocca a te');
  a.di({ a: 'ruolo', n: 'Yumi', r: 'anziano' }); b.di({ a: 'invita', n: 'Ren' }); c.di({ a: 'rispondi', ok: 1 });
  verifica('un anziano sì', C().m[b.ch.id].r === 'anziano' && C().m[c.ch.id].r === 'membro');
  b.di({ a: 'manda', n: 'Shiro' }); b.di({ a: 'ruolo', n: 'Ren', r: 'anziano' }); c.di({ a: 'manda', n: 'Yumi' }); a.di({ a: 'manda', n: 'Shiro' });
  verifica('nessuno tocca chi gli sta sopra, né sé stesso', Object.keys(C().m).length === 3 && C().m[c.ch.id].r === 'membro');
  c.msg.length = d.msg.length = 0; mondo.handle(a, { t: 'chat', m: '%stasera Cripta?' }); mondo.command(b, '/c ci sono');
  verifica('la chat della casata resta fra loro', c.ultimo('chat', (m) => m.ch === 'casa' && m.n === 'Shiro').m === 'stasera Cripta?' && c.ultimo('chat', (m) => m.n === 'Yumi').m === 'ci sono' && !d.ultimo('chat'));
  a.di({ a: 'bacheca', m: 'Sabato  alle nove,\n Forgia.' });
  verifica('la bacheca', C().b === 'Sabato alle nove, Forgia.' && c.detto('Sabato alle nove'));
  c.di({ a: 'bacheca', m: 'ciao' });
  verifica('… e un membro non ci scrive', C().b.startsWith('Sabato'));
  a.di({ a: 'stemma', s: [6, 2, 5, 1] });
  verifica('rifare lo stemma costa, e si vede addosso a tutti', C().s.join() === '6,2,5,1' && mondo.info(c).cas.s.join() === '6,2,5,1' && a.ch.tael === 100000 - CASATA.tael - CASATA.stemma);
  b.di({ a: 'manda', n: 'Ren' });
  verifica('l\'anziano può mandare via un membro', c.ch.cas === null && c.detto('Non sei più in') && c.ultimo('casata').c === null);
  a.di({ a: 'invita', n: 'Ren' }); c.di({ a: 'rispondi', ok: 1 });
  a.di({ a: 'capo', n: 'Yumi' });
  verifica('il comando si passa', C().m[b.ch.id].r === 'capo' && C().m[a.ch.id].r === 'anziano');
  b.di({ a: 'esci' });
  verifica('se il capo se ne va tocca all\'anziano', C().m[a.ch.id].r === 'capo' && !b.ch.cas && c.detto('Il capo adesso è Shiro'));
  a.di({ a: 'invita', n: 'Yumi' }); b.di({ a: 'rispondi', ok: 1 });
  for (const m of [{}, { a: 'invita' }, { a: 'manda', n: {} }, { a: 'ruolo', n: ['x'] }, { a: '__proto__' }, { a: 'metti', i: 'x' }, { a: 'prendi', s: -1 }, { a: 'versa', n: -5 }, { a: 'preleva', n: 1e99 }]) a.di(m);
  verifica('messaggi strani: nessun danno', C().m[a.ch.id].r === 'capo' && C().tes === 0);
}

console.log('Il forziere');
{
  const tutti = () => { const n = {}; for (const l of [a.ch.inv, b.ch.inv, c.ch.inv, C().forz]) for (const s of l) if (s) n[s.id] = (n[s.id] || 0) + s.n; return JSON.stringify(Object.entries(n).sort()); };
  presso(a); presso(b); presso(c);
  a.ch.inv[0] = { id: 'minerale_ferro', n: 30, up: 0 }; a.ch.inv[1] = { ...makeEquip('spada_ferro', 3, 5) }; c.ch.inv[0] = { id: 'ginseng_p', n: 9, up: 0 }; a.ch.inv[2] = { id: 'sigillo_prova', n: 1, kl: 4 };
  const prima = tutti();
  a.di({ a: 'forziere' });
  verifica('al grado 1 ha sedici caselle', a.ultimo('cforz').slots.length === GRADI_CASATA[0].forziere && a.ultimo('cforz').puo === 1);
  a.di({ a: 'metti', i: 0, n: 12, s: 3 }); a.di({ a: 'metti', i: 1 });
  verifica('si mette, anche una parte, e resta scritto', C().forz[3].id === 'minerale_ferro' && C().forz[3].n === 12 && a.ch.inv[0].n === 18 && !a.ch.inv[1] && C().reg.length === 2 && C().reg[0].n === 'Shiro' && C().reg[0].q === 12 && C().reg[1].u === 5);
  a.di({ a: 'metti', i: 2 });
  verifica('il Sigillo della Prova no', a.ch.inv[2] && a.errore().includes('Sigillo della Prova')); a.ch.inv[2] = null;
  c.di({ a: 'prendi', s: 3, n: 5 });
  verifica('alla nascita dal forziere prendono solo il capo e gli anziani', C().pr === 'anziani' && !c.ch.inv.some((s) => s && s.id === 'minerale_ferro') && c.errore().includes('capo e gli anziani'));
  a.di({ a: 'chiavi', v: 'tutti' }); c.di({ a: 'prendi', s: 3, n: 5 });
  verifica('chi fonda allarga, e allora chi è della casata prende, e chi ce l\'ha aperto lo vede', c.ch.inv.some((s) => s && s.id === 'minerale_ferro' && s.n === 5) && a.ultimo('cforz').slots[3].n === 7 && C().reg.at(-1).a === '-');
  a.di({ a: 'chiavi', v: 'anziani' }); c.di({ a: 'prendi', s: 3 }); c.di({ a: 'metti', i: 0, s: 3 });
  verifica('con le chiavi agli anziani un membro mette ma non prende, nemmeno scambiando', C().forz[3].id === 'minerale_ferro' && C().forz.some((s) => s && s.id === 'ginseng_p') && c.errore().includes('capo e gli anziani'));
  b.di({ a: 'prendi', s: 3 }); a.di({ a: 'ruolo', n: 'Yumi', r: 'anziano' }); b.di({ a: 'prendi', s: 3 });
  verifica('un anziano sì', b.ch.inv.some((s) => s && s.id === 'minerale_ferro'));
  verifica('niente si è perso né raddoppiato', tutti() === prima.replace(/\["sigillo_prova",1\],?/, '').replace(',]', ']'), tutti());
  d.di({ a: 'forziere' }); a.x += 30; a.msg.length = 0; a.di({ a: 'forziere' });
  verifica('da lontano, o senza casata, non si apre', !d.ultimo('cforz') && !a.ultimo('cforz')); presso(a);
  const t0 = a.ch.tael + c.ch.tael; c.di({ a: 'versa', n: 5000 }); c.di({ a: 'preleva', n: 1000 });
  verifica('i tael: tutti versano, prelevano solo capo e anziani', C().tes === 5000 && c.errore().includes('capo e gli anziani'));
  a.di({ a: 'preleva', n: 6000 }); a.di({ a: 'preleva', n: 2000 });
  verifica('… e non più di quanti ce ne sono', C().tes === 3000 && a.ch.tael + c.ch.tael + C().tes === t0);
  a.di({ a: 'chiavi', v: 'tutti' });
}

console.log('Onori e gradi');
{
  C().imp = { s: settimana(adesso), l: [{ k: 'obelischi', n: 2, v: 0 }, { k: 'prove', n: 1, v: 0 }, { k: 'sigillo', n: 8, v: 0 }], tutti: 0 };
  const muore = (ty, chi) => { const m = mondo.spawnMob(ty, chi[0].x + 2, chi[0].z, null, true); for (const q of chi) { q.x = chi[0].x; q.z = chi[0].z; m.aggro.set(q.id, 50); } mondo.mobDie(m, chi[0]); mondo.remove(m); };
  a.party = b.party = 55; mondo.parties.set(55, { id: 55, leader: a.id, members: [a.id, b.id] });
  C().on = 0; muore('obelisco_minore', [a]);
  verifica('un obelisco in due della casata vale due volte e mezzo', C().on === Math.round(ONORI.obelisco * 2.5) && C().m[b.ch.id].on > 0, String(C().on));
  verifica('… e manda avanti l\'impegno', C().imp.l[0].v === 1);
  C().on = 0; muore('lupo_grigio' in MOBS ? 'lupo_grigio' : Object.keys(MOBS)[0], [a]);
  verifica('i nemici comuni non danno onori', C().on === 0);
  const oro = C().tes, ferro = C().forz.reduce((s, x) => s + (x && x.id === 'frammento_obelisco' ? x.n : 0), 0); a.msg.length = 0; muore('obelisco_minore', [a]);
  verifica('impegno mantenuto: onori, e Ume mette qualcosa nel forziere', C().imp.l[0].v === 2 && C().tes === oro + PREMI_IMPEGNI.uno.tael && C().forz.reduce((s, x) => s + (x && x.id === 'frammento_obelisco' ? x.n : 0), 0) === ferro + 1 && a.detto('Impegno mantenuto') && C().on === Math.round(ONORI.obelisco * 2.5) + ONORI.impegno);
  verifica('… e la casata è salita di grado', a.detto('sale al grado 2') && a.ultimo('cgrado').g === 2 && mondo.info(a).cas.g === 2);
  // una Prova vera, in due
  const yun = [...mondo.ents.values()].find((e) => e.kind === 'npc' && e.role === 'custode' && e.kingdom === 'fenice');
  const prova = (kl, s) => { for (const q of [a, b]) { q.x = yun.x + 1; q.z = yun.z + 1; q.lastCombat = 0; } a.ch.inv[44] = { id: 'sigillo_prova', n: 1, kl }; mondo.openTrial(a, yun, 'cripta'); const inst = mondo.instances.get(a.inst); inst.start = adesso - s * 1000; mondo.completeTrial(inst); for (const q of [a, b]) mondo.leaveTrial(q); mondo.closeTrial(inst); a.ch.inv[44] = null; };
  let era = C().on; prova(5, 300);
  verifica('una Prova +5 in due', C().on - era === Math.round((6 + 5) * 2.5) + ONORI.impegno && C().imp.l[1].v === 1 && C().imp.l[2].v === 5, `${C().on - era} onori`);
  era = C().on; prova(9, PROVE.cripta.timeLimit + 60);
  verifica('fuori tempo vale metà, e non conta per il sigillo', C().on - era === Math.round(8 * 2.5) && C().imp.l[2].v === 5);
  era = C().on; a.msg.length = 0; prova(9, 300);
  verifica('tutti e tre: il premio grosso', C().imp.tutti === 1 && C().on - era === Math.round(15 * 2.5) + ONORI.impegno + ONORI.tutti && a.detto('Tutti e tre') && C().forz.some((x) => x && x.id === 'essenza_celeste'));
  a.party = b.party = null; mondo.parties.delete(55);
  // esperienza accanto a uno della casata
  C().on = GRADI_CASATA[5].onori;
  verifica('accanto a uno della casata si impara di più, da soli o con altri no', mondo.casataEsp(a, [a, b]) === 1.07 && mondo.casataEsp(a, [a]) === 1 && mondo.casataEsp(a, [a, d]) === 1);
  // il forziere pieno: il premio aspetta
  presso(a); a.di({ a: 'forziere' });
  verifica('il forziere cresce col grado', C().forz.length === GRADI_CASATA[5].forziere);
  const n0 = C().forz.length; C().forz = Array.from({ length: n0 }, () => ({ id: 'spada_ferro', n: 1, up: 0, r: 0, b: [], s: [], fs: 0 }));
  mondo.premiaCasata(C(), PREMI_IMPEGNI.uno, 0);
  verifica('se è pieno, quello che non ci sta aspetta', C().att.length === 2);
  C().forz[0] = C().forz[1] = null; a.di({ a: 'forziere' });
  verifica('… e ci va appena c\'è posto', !C().att.length && C().forz.some((x) => x.id === 'minerale_ferro'));
  C().forz.fill(null);
  adesso += 7 * 86400000; batti();
  verifica('la settimana dopo gli impegni sono altri, a misura di chi si vede', mondo.impegniCasata(C()).s === settimana(adesso) && mondo.impegniCasata(C()).l.length === 3 && mondo.impegniCasata(C()).l.every((x) => x.v === 0) && mondo.misuraCasata(C()).g === 3);
  // da soli
  era = C().on; C().imp.l = []; muore('obelisco_minore', [c]);
  verifica('da soli vale uno', C().on - era === ONORI.obelisco);
}

console.log('Lo stendardo');
{
  const arriva = MAPPE.selva; for (const q of [a, b, c]) { q.lastCombat = 0; q.msg.length = 0; }
  c.ch.lvl = c.lvl = 20;
  a.x = arriva.cx + 30; a.z = arriva.cz + 20; a.r = 0;
  a.lastCombat = adesso; a.di({ a: 'aduna' });
  verifica('mentre si combatte no', a.errore().includes('combattere')); a.lastCombat = 0;
  a.di({ a: 'aduna' });
  const v = [...mondo.ents.values()].find((e) => e.role === 'vessillo');
  verifica('lo stendardo è piantato davanti a chi chiama, con lo stemma', v && Math.hypot(v.x - a.x, v.z - a.z) < 2.5 && mondo.info(v).cas.s.join() === C().s.join() && b.ultimo('adunata').n === 'Shiro' && !d.ultimo('adunata'));
  b.lastCombat = adesso; b.di({ a: 'vengo', ok: 1 }); const no = Math.hypot(b.x - v.x, b.z - v.z) > 50; b.lastCombat = 0;
  b.di({ a: 'vengo', ok: 1 });
  verifica('chi risponde arriva lì accanto; chi combatte può riprovare', no && Math.hypot(b.x - v.x, b.z - v.z) < 4 && a.detto('Yumi è allo stendardo'));
  c.di({ a: 'vengo', ok: 1 });
  verifica('dove serve un livello, serve', c.x < 5000 && c.errore().includes(String(MAPPE.selva.minLvl)));
  a.di({ a: 'aduna' });
  verifica('non se ne pianta un altro subito', a.errore().includes('fra'), a.errore());
  adesso += CASATA.adunata.ms + 1000; batti(); c.ch.lvl = c.lvl = 30; c.di({ a: 'vengo', ok: 1 });
  verifica('dopo un po\' lo si toglie, e non si risponde più', ![...mondo.ents.values()].some((e) => e.role === 'vessillo') && c.x < 5000 && c.errore().includes('non c\'è più'));
  adesso += CASATA.adunata.ogni; b.di({ a: 'vengo', ok: 0 }); a.x = MAPPE.arena.cx; a.z = MAPPE.arena.cz; a.di({ a: 'aduna' });
  verifica('nell\'Arena no', a.errore().includes('Qui non può')); presso(a); presso(b); presso(c);
}

console.log('Uscire, rientrare, sciogliere');
{
  via(c); const chC = db.data.chars[c.ch.id];
  verifica('chi non è in linea resta nell\'elenco, spento', a.ultimo('casata').c.m.find((m) => m.n === 'Ren').on === 0);
  a.di({ a: 'manda', n: 'Ren' });
  verifica('si può mandare via anche chi non c\'è', chC.cas === null && Object.keys(C().m).length === 2);
  chC.cas = C().id; const c2 = entra(chC);
  verifica('chi rientra con un nome che non è più suo resta senza', c2.ch.cas === null && c2.ultimo('casata').c === null); via(c2);
  const giro = JSON.parse(JSON.stringify(db.data.casate));
  verifica('tutto sta nel salvataggio', JSON.stringify(giro) === JSON.stringify(db.data.casate) && giro.l[C().id].n === "Lame d'Ombra");
  mondo.dimentica(b.ch);
  verifica('cancellare un personaggio lo toglie anche da qui', Object.keys(C().m).length === 1);
  C().forz[0] = { id: 'ginseng_p', n: 1, up: 0 }; a.di({ a: 'esci' });
  verifica('l\'ultimo che esce la scioglie, ma prima svuota il forziere', !!C() && a.errore().includes('svuota')); C().forz[0] = null;
  const id = C().id, t = a.ch.tael, tes = C().tes; a.di({ a: 'esci' });
  verifica('… e i tael tornano a lui', !mondo.casate().l[id] && a.ch.tael === t + tes && a.ultimo('casate').l.fenice === undefined);
}

console.log('I comandi per provare');
{
  a.gm = true; mondo.command(a, '/casata fonda Tre Lanterne 7 5 7 4'); mondo.command(a, '/casata grado 5');
  verifica('/casata fonda e grado', C().n === 'Tre Lanterne' && C().s.join() === '7,5,7,4' && gradoCasata(C().on) === 5);
  mondo.command(a, '/casata membro Ren'); mondo.command(a, '/casata impegno'); mondo.command(a, '/casata impegno'); mondo.command(a, '/casata impegno'); mondo.command(a, '/casata onori 50');
  verifica('membro, impegno, onori', Object.keys(C().m).length === 2 && C().imp.tutti === 1);
  mondo.command(a, '/casata stendardo'); verifica('stendardo', [...mondo.ents.values()].some((e) => e.role === 'vessillo'));
  mondo.command(a, '/casata sciogli'); verifica('sciogli', !C() && !Object.keys(mondo.casate().l).length);
  d.gm = false; mondo.command(d, '/casata fonda Ladri'); verifica('chi non è Game Master non può', !d.ch.cas && d.detto('Vecchia Ume'));
}
void ITEMS; void RUOLI_CASATA; void NPC_ROLES;
Date.now = veraOra;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

// Prova del Guardaroba (shared/guardaroba.js, server/guardaroba.js; note/guardaroba.md): quello che si può scegliere, come si trova, che cosa vedono gli altri, e quello che arriva storto.
//   node tools/prove/guardaroba.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { ITEMS, CLASSES, TITOLI, TINTE } = await prendi('shared/data.js');
const G = await prendi('shared/guardaroba.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-guardaroba-'));
const uguali = (a, b) => JSON.stringify(a) === JSON.stringify(b);

console.log('I dati');
{
  const voci = Object.entries(G.voci());
  verifica('ogni cosa ha un nome e dice come si trova', voci.every(([, v]) => v && v.nome && (v.libera || v.come)), `${voci.length} cose: ${voci.filter(([, v]) => !v || !(v.libera || v.come)).map(([k]) => k).join(' ')}`);
  // ognuna si può avere davvero: dal livello, da un oggetto che esiste, da un titolo che esiste, comprandola, usando una tinta
  const dai = new Set([...Object.keys(CLASSES).flatMap((c) => [...G.dalLivello(c, 65), ...Object.keys(ITEMS).flatMap((i) => G.daOggetto(i, c))]), ...Object.keys(TITOLI).flatMap(G.dalTitolo), ...Object.keys(TINTE).map((k) => 't:' + k)]);
  const mai = voci.filter(([k, v]) => !v.libera && !v.prezzo && !dai.has(k)).map(([k]) => k);
  verifica('nessuna è impossibile da avere', !mai.length, mai.join(' '));
  verifica('titoli e oggetti che le danno esistono', [...Object.values(G.COLORI), ...Object.values(G.AUREE)].every((v) => !v.da || ((v.da.titoli || []).every((t) => TITOLI[t]) && (!v.da.pezzo || ITEMS[v.da.pezzo]) && (!v.da.tinta || TINTE[v.da.tinta]))));
  const f = path.join(RADICE, 'godot/dati/zone_armature.json'), Z = JSON.parse(fs.readFileSync(f, 'utf8')), lettere = new Set(Object.values(Z).flatMap((l) => Object.values(l).flatMap(([, , s]) => s.split(' ').map((q) => q[0]))));
  verifica('i pezzi dei modelli sono quelli che si scelgono', [...lettere].every((l) => G.PEZZI[l]) && G.PEZZI_IDS.every((l) => l === 'e' || lettere.has(l)), [...lettere].sort().join(''));
}

console.log('Quello che arriva da fuori');
{
  for (const x of [null, 5, 'x', [], { z: null }, { z: [1] }, { z: { q: 'lama3', s: 'lama9', p: '-', i: '-', e: 'lama0', m: { a: 1 }, __proto__: { s: 'lama2' } } }, { a: { sword: 'bow2', spada: 'sword1', bow: 'falce_sipario' } }, { t: { st: 'nessuno', xx: 'fumo', dr: 'constructor' } }, { ba: 'x', bc: 1, au: 'toString', ac: '__proto__', dr: 5 }, { co: 'toString' }, { co: 3 }])
    if (!uguali(G.pulisci(x).ap, {})) verifica('quello che non esiste si butta', false, JSON.stringify(x));
  const buono = { z: { e: 'campana_kotoba', s: 'ombra4', p: 'lama2', m: '-', i: 'negromante1' }, a: { sword: 'sword2', bow: 'arco_pennello' }, t: { dr: 'giada', pi: 'fumo' }, ba: 'sangue', bc: '-', co: 'ombra', au: 'corvi', ac: 'viola', dr: 0 };
  verifica('quello che non esiste si butta, e il buono resta com\'è', uguali(G.pulisci({ ...buono, altro: 1, z: { ...buono.z, zz: 'lama1' } }).ap, buono));
  verifica('ogni scelta ha la sua chiave', G.pulisci(buono).serve.every((l) => l.every((k) => G.voce(k))) && G.pulisci(buono).serve.length === 11, G.pulisci(buono).serve.map((l) => l.join('/')).join(' '));
}

// ------------------------------------------------------------------ il mondo
const veraOra = Date.now;
let adesso = Date.UTC(2027, 0, 7, 12);
Date.now = () => adesso;
const db = new DB(path.join(cartella, 'finto.json'));
const mondo = new World(db, { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 });
mondo.salvaPresto = () => {};
function personaggio(nome, cls, lvl, conto) {
  if (!db.account(conto)) db.createAccount(conto, 'segreto1');
  const ch = newCharacter(nome, cls, 'drago'); ch.lvl = lvl; ch.hp = 0;
  db.createChar(conto, ch);
  return ch;
}
function entra(ch, conto) {
  const msg = [], p = mondo.addPlayer({ user: conto, gm: false, send: (o) => msg.push(o) }, ch);
  Object.assign(p, { msg, di: (m) => mondo.handle(p, { t: 'gua', ...m }), errore: () => { const e = msg.filter((m) => m.t === 'err').pop(); msg.length = 0; return e ? e.m : ''; }, lastCombat: 0 });
  return p;
}
const passa = (ms) => { adesso += ms; };

console.log('Trovare');
const chA = personaggio('Vesta', 'lama', 32, 'vesta'), chB = personaggio('Vestina', 'ombra', 12, 'vesta');
chB.mest = { io: {}, nodi: {}, tn: 'glicine' };
let p = entra(chA, 'vesta');
let ho = mondo.guardaHo(p);
verifica('chi entra ha quello del suo livello, di tutti i suoi personaggi', ['c:lama4', 'e:lama3', 'a:sword4', 'c:ombra2', 'a:bow2', 'n:guerra', 'n:ombra', 'g:fulmine'].every((k) => ho.has(k)) && !ho.has('c:ombra3') && !ho.has('c:mietitore1') && !ho.has('n:corvi'), `${ho.size} cose`);
verifica('… e la tinta che si era già messa (di prima del Guardaroba)', ho.has('t:glicine') && mondo.tintaDi(chB) === 'glicine' && uguali(chB.gua.ap, { t: { dr: 'glicine' } }) && !chB.mest.tn);
verifica('… e il client lo sa', p.msg.some((m) => m.t === 'gua' && m.ho.includes('c:lama4') && Array.isArray(m.compl)));
p.msg.length = 0; mondo.addItem(p, 'veste_specchio', 1); passa(3000); mondo.tickGuardaroba(adesso);
verifica('un pezzo che capita in mano resta nel guardaroba', p.msg.some((m) => m.t === 'gua_nuovo' && m.k.includes('t:specchio')) && mondo.guardaHo(p).has('t:specchio'), (p.msg.find((m) => m.t === 'gua_nuovo') || {}).k + '');
p.ch.inv.fill(null); p.msg.length = 0; passa(3000); mondo.tickGuardaroba(adesso);
verifica('… anche quando non lo si ha più, e non si ridice', mondo.guardaHo(p).has('t:specchio') && !p.msg.some((m) => m.t === 'gua_nuovo'));
mondo.addItem(p, 'campana_kotoba', 1); p.ch.titoli = ['senza_volto']; passa(3000); mondo.tickGuardaroba(adesso);
verifica('un pezzo unico, un titolo', ['u:campana_kotoba', 'g:brace', 'n:maschere'].every((k) => mondo.guardaHo(p).has(k)));
p.ch.lvl = p.lvl = 65; passa(3000); mondo.tickGuardaroba(adesso);
verifica('l\'ultimo livello', mondo.guardaHo(p).has('t:oro'));

console.log('Vestirsi');
const q = entra(personaggio('Guarda', 'mietitore', 5, 'altri'), 'altri');
const vis = p.vis; p.errore();
p.di({ a: 'metti', ap: { z: { s: 'ombra2', m: '-', e: '-' }, t: { dr: 'specchio', pi: 'fumo' }, au: 'maschere', ac: 'viola', bc: '-' } });
verifica('si sceglie pezzo per pezzo', p.errore() === '' && uguali(p.ch.gua.ap, { z: { s: 'ombra2', m: '-', e: '-' }, t: { dr: 'specchio', pi: 'fumo' }, bc: '-', au: 'maschere', ac: 'viola' }), JSON.stringify(p.ch.gua.ap));
verifica('gli altri lo vedono, e vedono anche quello che si indossa davvero', p.vis > vis && uguali(mondo.info(p).gr, p.ch.gua.ap) && mondo.info(p).b === p.ch.equip.body.id && mondo.info(p).tn === 'specchio');
verifica('chi non ha scelto niente non pesa', mondo.info(q).gr === null && mondo.info(q).tn === null);
verifica('una copia di chi gioca si veste come chi gioca', mondo.info({ kind: 'mob', id: 999, copia: p, type: 'esa_tegata', lvl: 60, x: 0, z: 0, r: 0, hp: 1, maxHp: 1, vis: 0 }).cp?.gr === p.ch.gua.ap || (() => { try { return uguali(mondo.info({ ...mondo.ents.values().next().value, copia: p }).cp.gr, p.ch.gua.ap); } catch { return false; } })());
const prima = structuredClone(p.ch.gua.ap), nega = (ap) => { passa(500); p.errore(); p.di({ a: 'metti', ap }); const e = p.errore(); return uguali(p.ch.gua.ap, prima) ? e : ''; };
verifica('quello che non si è trovato no, e dice come si trova', /Trova Il Volto in Prestito/.test(nega({ z: { e: 'volto_omote' } })) && /Mietitore di livello 30/.test(nega({ z: { p: 'mietitore4' } })) && /Firma di Sangue/.test(nega({ au: 'catene' })) && /Tinta Giada/.test(nega({ t: { st: 'giada' } })) && /Arena/.test(nega({ au: 'loto' })), nega({ z: { p: 'mietitore4' } }));
p.lastCombat = adesso; verifica('non mentre si combatte', /combatti/.test(nega({}))); p.lastCombat = 0;
p.dead = true; verifica('né da a terra', /rialzati/i.test(nega({}))); p.dead = false;
passa(500); p.errore(); p.di({ a: 'metti', ap: {} }); p.di({ a: 'metti', ap: prima });
verifica('non cento volte al secondo', uguali(p.ch.gua.ap, {}) && p.msg.some((m) => m.t === 'gua'));
passa(500); p.di({ a: 'metti', ap: { z: { i: 'ombra2' } } });
verifica('gli stivali vengono con la corazza', uguali(p.ch.gua.ap, { z: { i: 'ombra2' } }));
verifica('i numeri restano quelli di prima', (() => { const n = () => { mondo.recalc(p); return JSON.stringify(p.stats || [p.maxHp, p.atk, p.def]); }, s = n(); passa(500); p.di({ a: 'metti', ap: { z: { p: 'ombra2', e: '-' } } }); return n() === s && p.ch.gua.ap.z.e === '-'; })());

console.log('Farsi fare quello di un\'altra classe');
p.ch.tael = 110000; p.errore(); p.di({ a: 'sblocca', k: 'c:mietitore4' });
verifica('si paga, e c\'è', p.ch.tael === 110000 - G.PREZZI.grado[4] && mondo.guardaHo(p).has('c:mietitore4') && p.msg.some((m) => m.t === 'gua_nuovo'));
p.di({ a: 'sblocca', k: 'c:mietitore4' }); p.di({ a: 'sblocca', k: 't:sangue' }); p.di({ a: 'sblocca', k: 'u:velo_nanashi' }); p.di({ a: 'sblocca', k: 'constructor' }); p.di({ a: 'sblocca', k: { x: 1 } }); p.di({ a: 'sblocca' });
verifica('due volte no, e quello che si trova non si compra', p.ch.tael === 110000 - G.PREZZI.grado[4] && !mondo.guardaHo(p).has('t:sangue') && !mondo.guardaHo(p).has('u:velo_nanashi'));
p.errore(); p.di({ a: 'sblocca', k: 'e:mietitore4' }); verifica('senza tael no', /tael/.test(p.errore()) && !mondo.guardaHo(p).has('e:mietitore4'));

console.log('I completi');
passa(500); p.di({ a: 'metti', ap: { z: { p: 'mietitore4' }, au: '-' } }); p.di({ a: 'salva', i: 2, n: '<b>Notte</b>\n di {caccia}' });
passa(500); p.di({ a: 'metti', ap: {} }); passa(500); p.di({ a: 'indossa', i: 2 });
verifica('si salva, ci si cambia, si torna a com\'era', uguali(p.ch.gua.ap, { z: { p: 'mietitore4' }, au: '-' }) && p.ch.gua.compl.length === 3 && p.ch.gua.compl[0] === null && !/[<>{}\n]/.test(p.ch.gua.compl[2].n), p.ch.gua.compl[2].n);
p.ch.gua.ap.z.p = 'lama1'; verifica('il completo salvato non cambia con quello che si indossa', p.ch.gua.compl[2].ap.z.p === 'mietitore4'); p.ch.gua.ap.z.p = 'mietitore4';
for (const i of [-1, 99, 1.5, '0', null]) { p.di({ a: 'salva', i, n: 'x' }); p.di({ a: 'indossa', i }); p.di({ a: 'scorda', i }); }
verifica('posti che non esistono', p.ch.gua.compl.length === 3);
p.di({ a: 'scorda', i: 2 }); passa(500); p.di({ a: 'indossa', i: 2 }); verifica('si scorda', p.ch.gua.compl[2] === null && uguali(p.ch.gua.ap, { z: { p: 'mietitore4' }, au: '-' }));

console.log('Un altro personaggio, e le tinte');
mondo.removePlayer(p); p = entra(chB, 'vesta');
verifica('quello che si è trovato vale per tutto l\'account', ['t:specchio', 'c:mietitore4', 'u:campana_kotoba', 't:oro', 'c:lama4'].every((k) => mondo.guardaHo(p).has(k)) && uguali(chB.gua.ap, { t: { dr: 'glicine' } }));
chB.inv.fill(null); mondo.addItem(p, 'tinta_giada', 2); p.errore(); mondo.onUse(p, 0);
verifica('la tinta va sui drappi e resta nel guardaroba', mondo.info(p).tn === 'giada' && mondo.info(p).gr.t.dr === 'giada' && mondo.guardaHo(p).has('t:giada'));
p.cds = {}; p.errore(); mondo.onUse(p, 0); verifica('la stessa due volte non si spreca', /già/.test(p.errore()) && chB.inv.find(Boolean).n !== 0);
passa(500); p.di({ a: 'metti', ap: { t: { st: 'giada', or: 'giada', dr: 'glicine' } } }); verifica('e si mette dove si vuole', uguali(chB.gua.ap, { t: { st: 'giada', or: 'giada', dr: 'glicine' } }));
{
  const solo = { ...newCharacter('Solo', 'negromante', 'drago'), id: 777 }, r = mondo.addPlayer({ user: 'nessuno', gm: true, send() {} }, solo);
  verifica('senza un account non succede niente di strano', mondo.guardaHo(r).has('c:negromante1'));
  for (const c of ['/guardaroba tutto', '/guardaroba z.s=ombra4 z.m=- t.dr=inchiostro au=catene ac=luna dr=0', '/guardaroba x y=', '/guardaroba caso']) r.gm = true, mondo.command(r, c);
  verifica('i comandi per provare', mondo.guardaHo(r).size > 90 && Object.keys(solo.gua.ap.z || {}).length === 9, `${mondo.guardaHo(r).size} cose`);
  r.gm = true, mondo.command(r, '/guardaroba niente'); verifica('… e tornare a com\'era', mondo.guardaHo(r).size < 20 && uguali(solo.gua.ap, {}));
}
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
Date.now = veraOra;
fs.rmSync(cartella, { recursive: true, force: true });
process.exit(fallite ? 1 : 0);

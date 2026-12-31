// Prova dell'economia (note/mercato.md, note/casata.md, note/server.md, note/prove.md: «I buchi dell'economia»). Una verifica per ogni buco trovato dal collaudo prima
// della beta: ognuna falliva sul codice di prima. La regola che le tiene insieme: nessuno deve CERCARE una cosa a più di quanto costa PROCURARSELA, smontaggio compreso;
// e quello che è «a testa» o «a settimana» lo è davvero, anche per chi crea ed elimina personaggi, o scioglie e rifonda una casata.
//  · la zecca dei sandali: comprato dal mercante → smontato dal fabbro → dato a un forestiero; i personaggi usa e getta; il «tanto a testa» per account;
//  · i sacchetti di Tre Monete ai livelli bassi, e «Vendi i comuni» che pagava venti volte «Vendi»;
//  · la casata sciolta e rifondata, il forziere di chi è appena entrato, la misura degli impegni presa al primo sguardo;
//  · i forestieri per posizione: l'elenco che scivola, la mezzanotte con la finestra aperta;
//  · eliminare un personaggio con merce al banco, incassi da ritirare, o il forziere di una casata di cui è l'ultimo; il server che cade subito dopo;
//  · il Cofano di Ferro con le pile quasi piene; la raccolta durante un lancio; i tael dei mostri in gruppo; classifica e titoli che andavano per nome.
// (Quello che vuole un server vero sta altrove: l'eliminazione rifiutata in ingresso.mjs, il nome di chi tiene il server in tenuta.mjs.)
// In un mondo nello stesso processo, con l'orologio finto. Uso: node tools/prove/economia.mjs
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RADICE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const prendi = (f) => import(pathToFileURL(path.join(RADICE, f)).href);
const { ITEMS, VIE, SHOPS, MERCATO, SACCHETTO, FORESTIERI, forestieriDi, STACK_MAX, INV_SIZE, equipSlotOf, IMPEGNI, PREMI_IMPEGNI, CASATA } = await prendi('shared/data.js');
const { settimana, fineSettimana, ARENA } = await prendi('shared/altolivello.js');
const { dentroFerro } = await prendi('shared/cofani.js');
const { nodi } = await prendi('shared/nodi.js');
const { DB } = await prendi('server/db.js');
const { World, newCharacter, makeEquip } = await prendi('server/world.js');

let fatte = 0, fallite = 0;
function verifica(nome, ok, extra = '') { fatte++; if (!ok) fallite++; console.log(`${ok ? '  ok ' : '  NO '} ${nome}${extra !== '' ? '  — ' + extra : ''}`); }
const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'rdg-economia-')), GIORNO = 86400000;
// Un capitolo: se si rompe a metà (sul codice di prima succede) conta come una verifica fallita, e gli altri si fanno lo stesso.
function blocco(titolo, f) { console.log(titolo); try { f(); } catch (e) { verifica(`${titolo}: la prova arriva in fondo`, false, String(e.stack).split('\n').slice(0, 2).join(' ')); } }

// ------------------------------------------------------------------ il mondo, con un orologio finto (giovedì 7 gennaio 2027)
const veraOra = Date.now;
let adesso = Date.UTC(2027, 0, 7, 12);
Date.now = () => adesso;
const db = new DB(path.join(cartella, 'finto.json'));
const CFG = { port: 0, rates: { exp: 1, drop: 1, tael: 1 }, gmAccounts: [], pvp: true, pvpMinLevel: 10 };
const mondo = new World(db, CFG);
mondo.salvaPresto = () => {};
const png = (ruolo, kd) => [...mondo.ents.values()].filter((e) => e.kind === 'npc' && e.role === ruolo && (!kd || e.kingdom === kd));
let quanti = 0;
// Un personaggio col suo account, entrato nel mondo. `utente`: per averne due sullo stesso account.
function eroe(nome, { liv = 40, tael = 100000, utente = null, via = 'fulmine', kd = 'fenice' } = {}) {
  const ch = newCharacter(nome, VIE[via].cls, kd), id = 9900 + ++quanti, u = utente || 'u' + id;
  Object.assign(ch, { id, lvl: liv, via: liv >= 5 ? via : null, tael, owner: u.toLowerCase() }); ch.inv.fill(null);
  db.data.chars[id] = ch;
  const acc = db.data.accounts[u.toLowerCase()] || (db.data.accounts[u.toLowerCase()] = { user: u, salt: '', hash: '', chars: [], created: 0 });
  acc.chars.push(id);
  return entra(ch, u);
}
function entra(ch, u) {
  const msg = [], p = mondo.addPlayer({ send(m) { msg.push(JSON.parse(JSON.stringify(m))); }, user: u }, ch);
  p.msg = msg; p.lastCombat = 0; p.riparoFino = 0;
  p.ultimo = (t, f = () => true) => msg.filter((m) => m.t === t && f(m)).at(-1);
  p.errore = () => (msg.filter((m) => m.t === 'err').at(-1) || {}).m || '';
  p.detto = (q) => msg.some((m) => ['sys', 'err', 'notice', 'chat'].includes(m.t) && String(m.m).includes(q));
  p.presso = (ruolo) => { const e = png(ruolo, p.kingdom)[ruolo === 'banco' ? 4 : 0] || png(ruolo)[0]; p.x = e.x + 1; p.z = e.z; return e.id; };
  // al mercato «prendi» e «dai» dicono anche l'oggetto e il prezzo che si vedono (`o`, `p`), come fa il client: qui si leggono dall'ultimo elenco arrivato
  p.merc = (o) => {
    const npc = p.presso('banco');
    if ((o.a === 'prendi' || o.a === 'dai') && o.o === undefined) {
      const F = ((p.ultimo('merc') || {}).foresti || []).find((x) => x.id === o.f), v = F && (o.a === 'prendi' ? F.vende : F.cerca).find((x) => x.i === o.i);
      if (v) o = { ...o, o: o.a === 'prendi' ? v.it.id : v.id, p: v.p };
    }
    return mondo.handle(p, { t: 'merc', npc, ...o });
  };
  p.casa = (o) => mondo.handle(p, { t: 'casata', npc: p.presso('registro'), ...o });
  p.dep = (o) => mondo.handle(p, { t: 'dep', npc: p.presso('magazziniere'), ...o });
  p.fabbro = (t, o) => mondo.handle(p, { t, npc: p.presso('fabbro'), ...o });
  p.mercante = (t, o) => mondo.handle(p, { t, npc: p.presso('armi'), ...o });
  p.ha = (id) => p.ch.inv.reduce((s, x) => s + (x && x.id === id ? x.n : 0), 0);
  return p;
}
const via = (...pp) => { for (const p of pp) mondo.removePlayer(p); };
const D = () => mondo.mercato();
// Va al primo giorno (da oggi) in cui i forestieri sono come si vuole, e rifà i banchi.
const giornoCon = (f) => { for (let g = 0; g < 400; g++) { if (f(forestieriDi(Math.floor(adesso / GIORNO)))) break; adesso += GIORNO; } mondo._merT = 0; mondo.tickMercato(adesso); };
const kinCercaFerro = (l) => { const k = l.find((x) => x.id === 'kin'); return !!k && k.cerca.some((c) => c[0] === 'minerale_ferro'); };
const terraPulita = () => { for (const e of [...mondo.ents.values()]) if (e.kind === 'drop') mondo.remove(e); };
// Quello che fa server/index.js al messaggio `delete` (prima: toglieva dall'archivio e poi dimenticava, senza chiedere niente).
const elimina = (p) => {
  const ch = p.ch, u = p.sess.user; via(p);
  const perche = typeof mondo.nonSiElimina === 'function' ? mondo.nonSiElimina(ch) : '';
  if (perche) return perche;
  mondo.dimentica(ch); db.deleteChar(u, ch.id);
  return '';
};

// ================================================================== la zecca dei sandali
blocco('La zecca dei sandali: comprare, smontare, dare a un forestiero', () => {
  // la regola sui dati: quello che un forestiero cerca non lo vende nessun mercante a meno (né un altro forestiero: quello lo guarda mercato.mjs)
  const giri = Object.entries(FORESTIERI).flatMap(([f, F]) => F.cerca.filter(([id, paga]) => Object.values(SHOPS).flat().includes(id) && ITEMS[id].price <= paga).map(([id, paga]) => `${f}: ${id} a ${paga}, dal mercante ${ITEMS[id].price}`));
  verifica('nessun mercante vende una cosa a meno di quanto un forestiero la cerca', !giri.length, giri.join(' · '));
  giornoCon(kinCercaFerro);
  const p = eroe('Furbo', { liv: 1, tael: 300 });
  // tutto quello che i mercanti vendono e si indossa
  const pezzi = Object.values(SHOPS).flat().filter((id) => equipSlotOf(ITEMS[id]));
  const nati = pezzi.map((id) => { p.ch.inv.fill(null); p.ch.tael = ITEMS[id].price; mondo.handle(p, { t: 'buy', npc: p.presso('armi'), it: id, n: 1 }); return p.ch.inv.find(Boolean); });
  verifica('un pezzo comprato dal mercante nasce «vale poco», come quelli dei forestieri', nati.length > 10 && nati.every((s) => s && s.nv === 1), nati.filter((s) => !s || s.nv !== 1).length + ' senza');
  p.ch.inv.fill(null); p.ch.tael = 300; p.msg.length = 0;
  p.mercante('buy', { it: 'sandali', n: 1 }); const i = p.ch.inv.findIndex(Boolean);
  p.fabbro('salvage', { i });
  verifica('smontarlo non rende materiali: il fabbro lo dice, e il pezzo resta', !!p.ch.inv[i] && p.ch.inv[i].id === 'sandali' && !p.ha('minerale_ferro') && p.errore().includes('non rende materiali'), p.errore() || 'smontato');
  p.mercante('sell', { i }); const reso = p.ch.tael - (300 - ITEMS.sandali.price);
  verifica('rivenderlo al mercante rende un ventesimo del solito', reso === Math.floor(ITEMS.sandali.price / 5 * MERCATO.poco) && !p.ch.inv[i], `${reso} tael`);
  // il giro intero, quaranta volte: comprare, smontare, dare il ferro a Kin
  p.ch.inv.fill(null); p.ch.tael = 300; p.merc({ a: 'apri' });
  const quale = p.ultimo('merc').foresti.find((x) => x.id === 'kin').cerca.find((c) => c.id === 'minerale_ferro');
  for (let giro = 0; giro < 14; giro++) {
    for (let k = Math.min(3, Math.floor(p.ch.tael / ITEMS.sandali.price)); k > 0; k--) p.mercante('buy', { it: 'sandali', n: 1 });
    for (let k = 0; k < INV_SIZE; k++) if (p.ch.inv[k] && p.ch.inv[k].id === 'sandali') p.fabbro('salvage', { i: k });
    p.merc({ a: 'dai', f: 'kin', i: quale.i, n: 200 });
    for (let k = 0; k < INV_SIZE; k++) if (p.ch.inv[k] && p.ch.inv[k].id === 'sandali') p.mercante('sell', { i: k });
  }
  verifica('comprare, smontare e dare a Kin non rende: da 300 tael non si sale', p.ch.tael <= 300, `${p.ch.tael} tael (prima: 9.900 in un giorno, senza uscire dal villaggio)`);
  // nessun pezzo che si compra coi tael da un mercante o da un forestiero vale, smontato, più di niente
  const nuovo = newCharacter('Appena', 'ombra', 'fenice');
  const corredo = [...Object.values(nuovo.equip), ...nuovo.inv].filter((s) => s && equipSlotOf(ITEMS[s.id]));
  verifica('il corredo di chi nasce «vale poco»: creare un personaggio non è ferro gratis', corredo.length >= 4 && corredo.every((s) => s.nv === 1), corredo.map((s) => `${s.id}${s.nv ? '' : ' NO'}`).join(' '));
  via(p);
});

blocco('Il «tanto a testa» dei forestieri è per account', () => {
  giornoCon(kinCercaFerro);
  const a = eroe('Uno', { utente: 'famiglia', tael: 0 }), b = eroe('Due', { utente: 'famiglia', tael: 0 }), c = eroe('Altro', { utente: 'vicino', tael: 0 });
  a.merc({ a: 'apri' });
  const voce = a.ultimo('merc').foresti.find((x) => x.id === 'kin').cerca.find((x) => x.id === 'minerale_ferro'), max = voce.q;
  a.ch.inv[0] = { id: 'minerale_ferro', n: 160, up: 0 }; c.ch.inv[0] = { id: 'minerale_ferro', n: max, up: 0 };
  a.merc({ a: 'dai', f: 'kin', i: voce.i, n: 200 });
  a.dep({ a: 'metti', i: 0, n: 100, s: 0 }); b.dep({ a: 'prendi', s: 0, n: 100, i: 0 });          // il deposito è dell'account: il ferro passa al secondo personaggio
  b.merc({ a: 'apri' }); const vista = b.ultimo('merc').foresti.find((x) => x.id === 'kin').cerca.find((x) => x.id === 'minerale_ferro');
  b.merc({ a: 'dai', f: 'kin', i: voce.i, n: 200 });
  verifica('due personaggi dello stesso account danno in tutto quanto uno', a.ch.tael === max * voce.p && b.ch.tael === 0 && b.ha('minerale_ferro') === 100 && b.errore().includes('abbastanza'), `Uno ${a.ch.tael}, Due ${b.ch.tael} tael`);
  verifica('… e il secondo lo vede già nella finestra', vista.q === 0, `«ancora ${vista.q}»`);
  c.merc({ a: 'apri' }); c.merc({ a: 'dai', f: 'kin', i: voce.i, n: 200 });
  verifica('un altro account ha il suo', c.ch.tael === max * voce.p);
  // i personaggi usa e getta: nato, spogliato, smontato, il ferro a Kin, i tael al personaggio vero, eliminato. Cinque volte
  const vero = eroe('Vero', { utente: 'furbo', tael: 0, liv: 12 });
  for (let k = 0; k < 5; k++) {
    const ch = db.createChar('furbo', newCharacter('Getta' + 'abcde'[k], 'lama', 'fenice', 'm')), g = entra(ch, 'furbo');
    ['weapon', 'body', 'feet'].forEach((slot, n) => mondo.handle(g, { t: 'mv', a: { k: 'e', i: slot }, b: { k: 'i', i: 40 + n } }));
    for (let n = 0; n < INV_SIZE; n++) if (g.ch.inv[n] && equipSlotOf(ITEMS[g.ch.inv[n].id])) g.fabbro('salvage', { i: n });
    g.merc({ a: 'apri' }); g.merc({ a: 'dai', f: 'kin', i: voce.i, n: 200 });
    vero.ch.tael += g.ch.tael; g.ch.tael = 0;                                                       // (comunque glieli passi: al mercato, o con uno scambio)
    elimina(g);
  }
  verifica('creare, smontare ed eliminare personaggi non rende più dei 300 tael con cui nascono', vero.ch.tael <= 5 * 300, `${vero.ch.tael} tael in cinque giri (prima: 9.600 a giro)`);
  via(a, b, c, vero);
});

// ================================================================== i sacchetti
blocco('I sacchetti di Tre Monete', () => {
  const p = eroe('Doppio', { liv: 60, tael: 0 });
  p.ch.inv[0] = { ...makeEquip('spada_60', 0, 0), nv: 1 }; p.ch.inv[1] = { ...makeEquip('spada_60', 0, 0), nv: 1 };
  p.mercante('sell', { i: 0 }); const uno = p.ch.tael;
  mondo.handle(p, { t: 'vendi_comuni', npc: p.presso('armi') }); const due = p.ch.tael - uno;
  verifica('«Vendi i comuni» paga un pezzo che vale poco quanto «Vendi»', uno === due && uno === Math.floor(ITEMS.spada_60.price / 5 * MERCATO.poco), `${uno} e ${due} tael`);
  p.ch.inv[0] = makeEquip('spada_60', 0, 0); p.ch.tael = 0; mondo.handle(p, { t: 'vendi_comuni', npc: p.presso('armi') });
  verifica('… e uno trovato a caccia quanto prima', p.ch.tael === Math.floor(ITEMS.spada_60.price / 5));
  via(p);
  // i conti, livello per livello: il contenuto, liquidato nel modo migliore (smontato e dato a Kin senza contare il suo limite, oppure venduto al mercante), contro il prezzo
  const KIN = Object.fromEntries(FORESTIERI.kin.cerca.map(([id, pr]) => [id, pr])), righe = [];
  let guadagni = 0, smontati = 0;
  for (const liv of [1, 2, 3, 30, 60]) {
    const q = eroe('Sacco' + liv, { liv, tael: 0 }), prezzo = SACCHETTO.prezzo(liv);
    let n = 0, reso = 0;
    for (let g = 0; g < 20; g++) {
      adesso += GIORNO; giornoCon((l) => l.some((x) => x.id === 'moneta'));
      q.merc({ a: 'apri' });
      for (let k = 0; k < SACCHETTO.alGiorno; k++) {
        q.ch.tael = prezzo; q.ch.inv.fill(null);
        q.merc({ a: 'prendi', f: 'moneta', i: 200 });
        const s = q.ch.inv.find(Boolean);
        if (!s) continue;
        n++;
        if (s.r >= 4) continue;                                       // un leggendario si tiene
        const copia = JSON.parse(JSON.stringify(s));
        q.fabbro('salvage', { i: q.ch.inv.indexOf(s) });
        let a = 0; for (const x of q.ch.inv) if (x && KIN[x.id]) { a += KIN[x.id] * x.n; smontati++; }
        terraPulita();
        q.ch.inv.fill(null); q.ch.inv[0] = copia; q.ch.tael = 0;
        mondo.handle(q, { t: 'vendi_comuni', npc: q.presso('armi') });
        const i = q.ch.inv.findIndex(Boolean); if (i >= 0) q.mercante('sell', { i });
        reso += Math.max(a, q.ch.tael);
      }
    }
    righe.push(`liv. ${liv}: ${prezzo} → ${Math.round(reso / n)}`);
    if (reso / n >= prezzo * 0.5) guadagni++;
    via(q);
  }
  verifica('smontato o rivenduto, il contenuto di un sacchetto rende meno della metà del prezzo: livelli 1, 2, 3, 30, 60', guadagni === 0 && smontati === 0, righe.join(' · '));
});

// ================================================================== i forestieri per posizione
blocco('I forestieri: quello che si è visto, non la posizione', () => {
  adesso += GIORNO; giornoCon((l) => l.some((x) => x.id === 'cieco'));
  const a = eroe('Primo', { tael: 5000000 }), b = eroe('Secondo', { tael: 5000000 });
  a.merc({ a: 'apri' }); b.merc({ a: 'apri' });
  const vista = b.ultimo('merc').foresti.find((x) => x.id === 'cieco').vende, voluta = vista[1];
  a.merc({ a: 'prendi', f: 'cieco', i: vista[0].i });
  const t0 = b.ch.tael; b.msg.length = 0;
  b.merc({ a: 'prendi', f: 'cieco', i: voluta.i, o: voluta.it.id, p: voluta.p });                  // Secondo clicca la seconda riga della SUA finestra, che è ancora quella di prima
  const tornato = b.ultimo('merc');
  verifica('un altro ha preso una lama e l\'elenco è scivolato: non si compra quella accanto', !b.ch.inv.some(Boolean) && b.ch.tael === t0 && b.errore().includes('Il banco è cambiato'), b.ch.inv.some(Boolean) ? `ha pagato ${t0 - b.ch.tael} per ${b.ch.inv.find(Boolean).id}, voleva ${voluta.it.id} a ${voluta.p}` : b.errore());
  const ora = tornato && tornato.foresti.find((x) => x.id === 'cieco').vende.find((v) => v.it.id === voluta.it.id && v.p === voluta.p);
  verifica('… e l\'elenco torna subito, con la lama al suo posto nuovo', !!ora && ora.i === voluta.i - 1);
  if (ora) b.merc({ a: 'prendi', f: 'cieco', i: ora.i, o: ora.it.id, p: ora.p });
  const presa = b.ch.inv.find(Boolean);
  verifica('guardando di nuovo si compra quella voluta, al prezzo visto', !!presa && presa.id === voluta.it.id && JSON.stringify(presa.b) === JSON.stringify(voluta.it.b) && t0 - b.ch.tael === voluta.p);
  const prima = JSON.stringify([b.ch.inv, b.ch.tael, D().lame.length, D().resta]), l0 = D().lame[0];
  b.merc({ a: 'prendi', f: 'cieco', i: 100, o: null }); b.merc({ a: 'prendi', f: 'cieco', i: 100, o: l0.it.id, p: l0.p - 100 }); b.merc({ a: 'prendi', f: 'cieco', i: 100, o: l0.it.id, p: '1' });
  verifica('senza dire che cosa si è visto, o a un altro prezzo, non si compra', JSON.stringify([b.ch.inv, b.ch.tael, D().lame.length, D().resta]) === prima);
  via(a, b);
  // la mezzanotte con la finestra aperta: lo stesso forestiero c'è anche domani, e alla stessa riga cerca un'altra cosa
  let trovato = null;
  for (let g = Math.floor(adesso / GIORNO) + 1; g < Math.floor(adesso / GIORNO) + 400 && !trovato; g++) {
    for (const o of forestieriDi(g)) { const d = forestieriDi(g + 1).find((x) => x.id === o.id); if (d && d.cerca[0][0] !== o.cerca[0][0] && !o.cerca.some((c) => c[0] === d.cerca[0][0])) { trovato = { g, f: o.id, ieri: o.cerca[0], oggi: d.cerca[0] }; break; } }
  }
  adesso = trovato.g * GIORNO + GIORNO - 20000; mondo._merT = 0; mondo.tickMercato(adesso);          // le 23:59:40
  const p = eroe('Nottambulo', { tael: 0 });
  p.ch.inv[0] = { id: trovato.ieri[0], n: 60, up: 0 }; p.ch.inv[1] = { id: trovato.oggi[0], n: 60, up: 0 };
  p.merc({ a: 'apri' });
  const riga = p.ultimo('merc').foresti.find((x) => x.id === trovato.f).cerca[0];
  adesso += 40000; mondo._merT = 0; mondo.tickMercato(adesso);                                       // le 00:00:20, la finestra è ancora quella
  p.msg.length = 0; p.merc({ a: 'dai', f: trovato.f, i: riga.i, n: 60, o: riga.id, p: riga.p });
  verifica('a mezzanotte con la finestra aperta non si vende un\'altra cosa', riga.id === trovato.ieri[0] && p.ha(trovato.oggi[0]) === 60 && p.ha(trovato.ieri[0]) === 60 && p.ch.tael === 0 && p.errore().includes('Il banco è cambiato') && !!p.ultimo('merc'), p.ch.tael ? `venduti ${60 - p.ha(trovato.oggi[0])} ${ITEMS[trovato.oggi[0]].name} per ${p.ch.tael} tael` : p.errore());
  const nuova = p.ultimo('merc').foresti.find((x) => x.id === trovato.f).cerca.find((c) => c.id === trovato.oggi[0]);
  p.merc({ a: 'dai', f: trovato.f, i: nuova.i, n: 5, o: nuova.id, p: nuova.p });
  verifica('… e con l\'elenco nuovo davanti sì', p.ch.tael === 5 * nuova.p && p.ha(trovato.oggi[0]) === 55);
  via(p);
});

// ================================================================== la casata
blocco('La casata sciolta e rifondata', () => {
  adesso = fineSettimana(settimana(adesso)) + 3 * GIORNO + 3600000;                                  // un giovedì: la settimana è cominciata da un pezzo
  const p = eroe('Solo', { tael: 100000 }), C = () => mondo.casataDi(p);
  const giro = (nome) => {
    p.casa({ a: 'fonda', n: nome, s: [14, 0, 2, 4] });
    const I = mondo.impegniCasata(C()), quali = I.l.map((v) => v.k).join();
    for (const v of I.l) mondo.casataFatto([p], 0, { [v.k]: v.n });                                 // col gancio vero del mondo (mobDie, completeTrial, raccolto…)
    const premiati = I.l.filter((v) => v.v >= v.n).length, tutti = I.tutti;
    p.casa({ a: 'forziere' }); p.casa({ a: 'preleva', n: C().tes });
    for (let s = 0; s < C().forz.length; s++) if (C().forz[s]) p.casa({ a: 'prendi', s });
    p.casa({ a: 'esci' });
    return { quali, premiati, tutti };
  };
  const uno = giro('Casa Prima'), t1 = p.ch.tael, due = giro('Casa Seconda'), tre = giro('Casa Terza');
  verifica('la prima casata della settimana premia i suoi tre impegni', uno.premiati === 3 && uno.tutti === 1 && t1 === 100000 - CASATA.tael + 3 * PREMI_IMPEGNI.uno.tael + PREMI_IMPEGNI.tutti.tael && !C());
  verifica('scioglierla e rifondarla non fa riscuotere di nuovo: tre premi a testa a settimana, qualunque casata sia', due.premiati === 0 && tre.premiati === 0 && !due.tutti && p.ch.tael === t1 - 2 * CASATA.tael, `premiati ${uno.premiati + due.premiati + tre.premiati} impegni, tael ${p.ch.tael}`);
  verifica('… e nemmeno cambia gli impegni (escono da chi fonda, non dal numero della casata)', uno.quali === due.quali && due.quali === tre.quali, `${uno.quali} · ${due.quali} · ${tre.quali}`);
  verifica('… e lo dice', p.detto('non si chiude') && p.detto('già avuto'));
  // in una casata di altri: l'impegno resta a un passo finché non lo chiude uno che ha ancora premi
  const capo = eroe('Capo', { tael: 100000 }), socio = eroe('Socio', { tael: 0 });
  capo.casa({ a: 'fonda', n: 'Lume Nuovo', s: [3, 0, 2, 4] }); capo.casa({ a: 'invita', n: 'Solo' }); p.casa({ a: 'rispondi', ok: 1 });
  const L = mondo.casataDi(capo), I = mondo.impegniCasata(L), primo = I.l[0];
  mondo.casataFatto([p], 0, { [primo.k]: primo.n });
  verifica('chi ha già avuto i suoi premi non chiude l\'impegno di un\'altra casata: resta a un passo', primo.v === primo.n - 1 && L.tes === 0);
  mondo.casataFatto([capo], 0, { [primo.k]: IMPEGNI[primo.k].alto ? primo.n : 1 });
  verifica('… lo chiude un altro, e il premio arriva', primo.v === primo.n && L.tes === PREMI_IMPEGNI.uno.tael);
  mondo.casataFatto([capo, p], 0, { [I.l[1].k]: I.l[1].n });
  verifica('insieme a uno che ne ha ancora si chiude', I.l[1].v === I.l[1].n && L.tes === 2 * PREMI_IMPEGNI.uno.tael);
  // la settimana dopo si ricomincia
  adesso += 7 * GIORNO;
  const I2 = mondo.impegniCasata(L); mondo.casataFatto([p], 0, { [I2.l[0].k]: I2.l[0].n });
  verifica('il lunedì si ricomincia: tre a testa', I2.l[0].v === I2.l[0].n && L.tes === 3 * PREMI_IMPEGNI.uno.tael);
  // il forziere di chi è appena entrato
  capo.casa({ a: 'forziere' }); capo.ch.inv[0] = makeEquip('spada_60', 4, 12); capo.casa({ a: 'metti', i: 0, s: 0 });
  const dove = L.forz.findIndex((s) => s && s.id === 'spada_60');
  capo.casa({ a: 'invita', n: 'Socio' }); socio.casa({ a: 'rispondi', ok: 1 }); socio.casa({ a: 'forziere' });
  for (let s = 0; s < L.forz.length; s++) socio.casa({ a: 'prendi', s });
  verifica('alla nascita dal forziere prendono solo capo e anziani: chi è appena entrato non lo svuota', !socio.ch.inv.some(Boolean) && dove >= 0 && !!L.forz[dove] && socio.errore().includes('capo e gli anziani'), socio.ch.inv.filter(Boolean).map((s) => `${s.id} ×${s.n}`).join(', '));
  capo.casa({ a: 'chiavi', v: 'tutti' }); socio.casa({ a: 'prendi', s: dove });
  verifica('… e chi fonda può allargare', socio.ch.inv.some((s) => s && s.id === 'spada_60'));
  via(p, capo, socio);
});

blocco('La misura degli impegni', () => {
  const tutti = Array.from({ length: 8 }, (_, i) => eroe('Otto' + 'abcdefgh'[i], { tael: 100000 })), [capo, ...altri] = tutti;
  capo.casa({ a: 'fonda', n: 'Otto Lanterne', s: [14, 0, 2, 4] });
  const dentro = () => { for (const q of altri) { capo.casa({ a: 'invita', n: q.name }); q.casa({ a: 'rispondi', ok: 1 }); } };
  dentro();
  const C = mondo.casataDi(capo);
  adesso = fineSettimana(settimana(adesso)) - 3600000;                                               // la domenica sera: sette escono
  for (const q of altri) q.casa({ a: 'esci' });
  adesso += 3600000 + 1000;                                                                          // il lunedì chi resta guarda da solo: quote da uno
  const da1 = mondo.impegniCasata(C).l.map((v) => v.n);
  dentro();                                                                                          // e gli altri rientrano
  const I = mondo.impegniCasata(C), g = mondo.misuraCasata(C).g;
  verifica('uscire in sette la domenica e rientrare il lunedì non lascia le quote da uno', g === 8 && I.l.every((v) => v.n === IMPEGNI[v.k].q(8)) && I.l.some((v, i) => v.n > da1[i]), `da soli ${da1.join(', ')} · in otto ${I.l.map((v) => v.n).join(', ')}`);
  const era = I.l.map((v) => v.n); altri[0].casa({ a: 'esci' });
  verifica('… e chi esce non le fa scendere', I.l.every((v, i) => v.n === era[i]));
  via(...tutti);
});

// ================================================================== eliminare un personaggio
blocco('Eliminare un personaggio', () => {
  const a = eroe('Alt', { utente: 'conto', tael: 1000 }), b = eroe('Amico', { tael: 500000 });
  a.ch.inv[0] = makeEquip('spada_60', 4, 9); a.ch.inv[1] = { id: 'essenza_celeste', n: 40, up: 0 }; a.ch.inv[2] = makeEquip('corazza_60', 3, 7);
  a.merc({ a: 'vendi', i: 0, p: 300000 }); a.merc({ a: 'vendi', i: 1, n: 40, p: 2000 }); a.merc({ a: 'vendi', i: 2, p: 90000 });
  b.merc({ a: 'apri' }); b.merc({ a: 'compra', id: b.ultimo('merc').v.find((x) => x.it.id === 'corazza_60').id, p: 90000 });
  const incasso = D().casse[a.ch.id].tael;
  let no = elimina(a);
  verifica('chi ha merce al banco non si elimina, e gli si dice che cosa fare', !!db.data.chars[a.ch.id] && D().v.filter((v) => v.s === a.ch.id).length === 2 && D().casse[a.ch.id].tael === incasso && /in vendita/.test(no), no || 'eliminato: sparite due cose in vendita e l\'incasso');
  let q = entra(a.ch, 'conto'); for (const v of D().v.filter((x) => x.s === a.ch.id)) q.merc({ a: 'togli', id: v.id });
  no = elimina(q);
  verifica('… e nemmeno chi ha incassi da ritirare', !!db.data.chars[a.ch.id] && incasso > 0 && /aspettano Alt/.test(no) && no.includes(incasso.toLocaleString('it-IT', { useGrouping: 'always' })), no);
  q = entra(a.ch, 'conto'); q.merc({ a: 'ritira' }); no = elimina(q);
  verifica('ripresa la merce e ritirato l\'incasso, sì', no === '' && !db.data.chars[a.ch.id] && !D().casse[a.ch.id] && !D().v.some((v) => v.s === a.ch.id));
  // l'ultimo di una casata
  const c = eroe('Ultimo', { utente: 'conto2', tael: 200000 });
  c.casa({ a: 'fonda', n: 'Ultima Lanterna', s: [14, 0, 2, 4] }); c.casa({ a: 'forziere' });
  c.ch.inv[0] = makeEquip('spada_60', 4, 12); c.casa({ a: 'metti', i: 0, s: 0 }); c.casa({ a: 'versa', n: 150000 });
  const cas = mondo.casataDi(c);
  no = elimina(c);
  verifica('l\'ultimo di una casata col forziere pieno non si elimina', !!mondo.casate().l[cas.id] && !!cas.forz[0] && cas.tes === 150000 && /forziere/.test(no), no || 'eliminato: spariti la casata, il forziere e 150.000 tael');
  q = entra(c.ch, 'conto2'); q.casa({ a: 'forziere' }); q.casa({ a: 'prendi', s: 0 }); no = elimina(q);
  verifica('… né coi tael nel tesoro', !!mondo.casate().l[cas.id] && cas.tes === 150000 && /tael/.test(no), no);
  q = entra(c.ch, 'conto2'); q.casa({ a: 'preleva', n: 150000 }); no = elimina(q);
  verifica('svuotati forziere e tesoro, sì: e la casata si scioglie', no === '' && !mondo.casate().l[cas.id] && !db.data.chars[c.ch.id]);
  // il capo di una casata con altri dentro: si può, il comando passa
  const k = eroe('Vecchio', { tael: 100000 }), m = eroe('Giovane', { tael: 0 });
  k.casa({ a: 'fonda', n: 'Tre Ponti', s: [3, 0, 2, 4] }); k.casa({ a: 'invita', n: 'Giovane' }); m.casa({ a: 'rispondi', ok: 1 }); k.casa({ a: 'versa', n: 50000 });
  const tp = mondo.casataDi(k); no = elimina(k);
  verifica('il capo di una casata con altri dentro si elimina: il comando passa e il tesoro resta', no === '' && tp.m[m.ch.id].r === 'capo' && tp.tes === 50000);
  via(b, m);
  // il server cade fra l'eliminazione e il salvataggio dopo: al riavvio la merce di chi non esiste più non è al banco
  const f = eroe('Sparito', { utente: 'conto3' }), r = eroe('Resta', { utente: 'conto4', tael: 500000 });
  f.ch.inv[0] = makeEquip('spada_60', 4, 9); f.merc({ a: 'vendi', i: 0, p: 200000 });
  via(f, r); db.save();
  const rotto = JSON.parse(fs.readFileSync(db.file, 'utf8')); delete rotto.chars[f.ch.id]; rotto.accounts.conto3.chars = [];          // l'archivio com'era a metà strada, col giro di prima
  const copia = path.join(cartella, 'dopo_la_caduta.json'); fs.writeFileSync(copia, JSON.stringify(rotto));
  const dire = console.log; console.log = () => {};
  const db2 = new DB(copia), mondo2 = new World(db2, CFG); mondo2.salvaPresto = () => {};
  console.log = dire;
  verifica('al riavvio non resta al banco la merce di chi non esiste più', !db2.data.mercato.v.some((v) => v.s === f.ch.id) && !db2.data.mercato.casse[f.ch.id], db2.data.mercato.v.map((v) => `${v.it.id} di «${v.n}»`).join(', '));
  void mondo2;
  elimina(entra(f.ch, 'conto3'));
});

// ================================================================== il Cofano di Ferro
blocco('Il Cofano di Ferro con le pile quasi piene', () => {
  const p = eroe('Colmo', { liv: 60, tael: 0 }), kl = 8, F = dentroFerro(kl);
  p.ch.cofani = { s: settimana(adesso), k: [], pronti: { k: Array(6).fill(kl), cosa: {} } };          // come dopo sei Prove a +8 la settimana scorsa
  F.oggetti.forEach(([id], i) => { p.ch.inv[i] = { id, n: STACK_MAX - 1 - i, up: 0 }; });             // quattro pile quasi piene
  for (let i = F.oggetti.length; i < INV_SIZE - 1; i++) p.ch.inv[i] = makeEquip('sandali');           // il resto occupato: una casella libera
  const prima = Object.fromEntries(F.oggetti.map(([id]) => [id, p.ha(id)]));
  const apri = () => mondo.handle(p, { t: 'trial', npc: p.presso('custode'), a: 'cofano', p: 'ferro' });
  apri();
  const persi = F.oggetti.reduce((s, [id, n]) => s + (p.ch.cofani.pronti ? 0 : n - (p.ha(id) - prima[id])), 0);
  verifica('se non entra tutto non si apre, e lo dice: niente sparisce', !!p.ch.cofani.pronti && p.ch.tael === 0 && persi === 0 && p.errore().includes('non si apre'), p.ch.cofani.pronti ? p.errore() : `aperto: ${persi} oggetti persi`);
  p.ch.inv[INV_SIZE - 2] = null; apri();
  verifica('fatto posto, arriva tutto', p.ch.cofani.pronti === null && p.ch.tael === F.tael && F.oggetti.every(([id, n]) => p.ha(id) - prima[id] === n));
  via(p);
});

// ================================================================== le piccole
blocco('Le piccole', () => {
  const p = eroe('Coglie', { liv: 20 });
  p.ch.mest = { io: { erborista: 0 }, nodi: {} };
  const i = nodi().findIndex((n) => n[0] === 0 && n[1] === 0), n = nodi()[i];
  p.x = n[2] + 1; p.z = n[3];
  p.casting = { sid: 'squarcio', x: p.x, z: p.z, until: adesso + 3000 };                              // sta lanciando una tecnica
  mondo.handle(p, { t: 'mest', a: 'raccogli', i });
  verifica('con un lancio in corso la raccolta non comincia', !p.racc);
  p.casting = null; mondo.handle(p, { t: 'mest', a: 'raccogli', i });
  const cominciata = !!p.racc;
  p.casting = { sid: 'squarcio', x: p.x, z: p.z, until: adesso + 3000 };
  adesso += 400; mondo.tickMestieri(adesso); const lasciata = !p.racc;
  adesso += 2000; mondo.tickMestieri(adesso);
  verifica('… e un lancio la interrompe', cominciata && lasciata && !p.ch.inv.some(Boolean));
  p.casting = null; adesso += 60000; mondo.handle(p, { t: 'mest', a: 'raccogli', i }); adesso += 3000; mondo.tickMestieri(adesso);
  verifica('senza lanci si raccoglie', p.ch.inv.some(Boolean));
  via(p);
  // i tael di un mostro, in cinque: 3 tael restano 3
  const gruppo = Array.from({ length: 5 }, (_, k) => eroe('Cinque' + 'abcde'[k], { tael: 0 }));
  gruppo.forEach((q) => { q.party = 77; q.x = gruppo[0].x; q.z = gruppo[0].z; });
  mondo.parties.set(77, { id: 77, leader: gruppo[0].id, members: gruppo.map((q) => q.id) });
  const tipo = Object.keys(mondo.ents.size ? Object.fromEntries([...mondo.ents.values()].filter((e) => e.kind === 'mob' && e.d.tael && !e.d.boss && !e.d.stone).map((e) => [e.type, 1])) : {})[0];
  const muore = (quanti3) => { const m = mondo.spawnMob(tipo, gruppo[0].x + 2, gruppo[0].z, null, true); m.d = { ...m.d, tael: [quanti3, quanti3], drops: [] }; for (const q of gruppo) m.aggro.set(q.id, 50); mondo.mobDie(m, gruppo[0]); mondo.remove(m); };
  muore(3);
  const dati3 = gruppo.reduce((s, q) => s + q.ch.tael, 0);
  verifica('in gruppo i tael di un mostro si dividono senza crearne: 3 in cinque restano 3', dati3 === 3, `${dati3} tael`);
  for (let k = 0; k < 4; k++) muore(3);
  verifica('… e quello che avanza va a turno: dopo cinque mostri, 3 a testa', gruppo.every((q) => q.ch.tael === 3), gruppo.map((q) => q.ch.tael).join(' '));
  for (const q of gruppo) q.ch.tael = 0; muore(7); muore(104);
  verifica('… e nessuno ne perde: 7 e 104 fanno 111', gruppo.reduce((s, q) => s + q.ch.tael, 0) === 111 && Math.max(...gruppo.map((q) => q.ch.tael)) - Math.min(...gruppo.map((q) => q.ch.tael)) <= 2, gruppo.map((q) => q.ch.tael).join(' '));
  mondo.parties.delete(77); for (const q of gruppo) q.party = null;
  via(...gruppo);
});

// ================================================================== classifica e titoli per nome
blocco('Eliminato e rifatto con lo stesso nome', () => {
  const kaze = eroe('Kaze', { utente: 'vecchio', tael: 0 }), altro = eroe('Altro', { utente: 'terzo', tael: 0 });
  mondo.voceArena(kaze).p = 500; mondo.voceArena(kaze).u = 20; mondo.voceArena(altro).p = 10;
  mondo.segnaAlbo('cripta', 12, 300, ['Kaze', 'Altro']);
  db.data.arena.campioni = ['Kaze']; mondo.albo().primi = ['Kaze', 'Altro'];
  elimina(kaze);
  db.createAccount('ladro', 'pass1');
  const nuovo = entra(db.createChar('ladro', newCharacter('Kaze', 'lama', 'fenice', 'm')), 'ladro');
  verifica('chi rifà un personaggio con lo stesso nome non ne eredita i punti dell\'Arena né i titoli della settimana', !mondo.titoliDi(nuovo.ch).length && !mondo.classificaStagione(9).some((v) => v.n === 'Kaze'), `titoli ${mondo.titoliDi(nuovo.ch).join(', ')}; punti ${(mondo.classificaStagione(9).find((v) => v.n === 'Kaze') || { p: 0 }).p}`);
  verifica('… e nell\'albo la compagnia resta, senza di lui', JSON.stringify((mondo.primoAlbo('cripta') || {}).n) === '["Altro"]' && mondo.titoliDi(altro.ch).includes('sigillo_alto'));
  const t0 = nuovo.ch.tael, a0 = altro.ch.tael;
  adesso += 7 * GIORNO; mondo._altoT = 0; mondo.tickAltoLivello(adesso);
  verifica('… né il premio del lunedì, che va a chi c\'è ancora', nuovo.ch.tael === t0 && !(nuovo.ch.onore > 0) && altro.ch.tael === a0 + ARENA.premiSettimana[0].tael, `${nuovo.ch.tael - t0} tael al nuovo Kaze`);
  via(nuovo, altro);
});

Date.now = veraOra;
fs.rmSync(cartella, { recursive: true, force: true });
console.log(`\n${fatte - fallite}/${fatte} verifiche passate`);
process.exit(fallite ? 1 : 0);

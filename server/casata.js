// La casata: fondarla, entrarci, il forziere in comune, gli onori che la fanno crescere, gli impegni della settimana, lo stendardo che chiama gli altri. Metodi aggiunti a World
// (installaCasata in fondo a server/world.js). Nomi, testi e numeri stanno in shared/casata.js, il progetto in note/casata.md.
//
//   db.data.casate = { prox, l: { id: casata } }      ch.cas = id della propria
//   casata = { id, n nome, kd regno, s stemma, da fondata il, on onori, b bacheca, tes tael, forz caselle, reg righe del registro, pr chi può prendere ('tutti' | 'anziani'),
//              m: { idPersonaggio: { r ruolo, da, on onori portati } }, imp { s settimana, l [{ k, n, v }], tutti }, att oggetti che non ci stavano, ad ultimo stendardo piantato,
//              seme: chi l'ha fondata (da lui escono gli impegni: rifondarla non li cambia) }
//   ch.impSett = { s settimana, n }     quanti premi degli impegni ha già avuto questa settimana, in QUALUNQUE casata: al più tre (PREMI_A_SETTIMANA). Sta sul personaggio perché
//                                       la casata si scioglie e si rifonda in un minuto, e i premi si riscuotevano di nuovo.
//
// Dal client { t: 'casata', a: … }: info · fonda n s · invita n · rispondi ok · esci · manda n · ruolo n r · capo n · bacheca m · stemma s · chiavi v · versa n · preleva n ·
//   forziere (apri) · metti i n s · prendi s n i · sposta da a2 n · ordina · aduna · vengo ok
// Al client: casata (lo stato: c = null se non se ne ha una) · cforz (il forziere) · cinv (un invito) · adunata (qualcuno ha piantato lo stendardo) · casate (quelle dei tre regni, per
//   gli stendardi davanti alle sale) · chat con ch: 'casa'. Nelle informazioni di chi gioca, `cas` = { n, s, g }.
import { ITEMS, INV_SIZE, NPC_ROLES, CASATA, RUOLI_CASATA, GRADI_CASATA, gradoCasata, ONORI, insieme, IMPEGNI, impegniDi, PREMI_IMPEGNI, stemmaValido } from '../shared/data.js';
import { settimana, fineSettimana } from '../shared/altolivello.js';
import { mappaAt, MAPPE } from '../shared/mappe.js';
import { zoneAt } from '../shared/world.js';
import { entrano, inserisci, sposta } from './sociale.js';
import { nomeDi } from './anime.js';
import { oa } from './world.js';

const NOW = () => Date.now();
const intero = (v) => (Number.isSafeInteger(v) ? v : NaN);
const pulito = (t, max) => String(t || '').replace(/[\u0000-\u001f\u200b-\u200f\u2028\u2029]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, max);
const NOME = new RegExp(`^[\\p{L}][\\p{L}'’ ]{${CASATA.nome[0] - 1},${CASATA.nome[1] - 1}}$`, 'u');
const elenco = (l) => (l.length < 2 ? l.join('') : `${l.slice(0, -1).join(', ')} e ${l[l.length - 1]}`);
const PREMI_A_SETTIMANA = 3;          // quanti impegni premia una casata in una settimana: tanti ne può avere un personaggio, qualunque casata sia

const metodi = {
  // ------------------------------------------------------------ chi e quale
  casate() { return this.db.data.casate || (this.db.data.casate = { prox: 1, l: {} }); },
  casataDi(p) {
    const ch = p && p.ch;
    if (!ch || !ch.cas) return null;
    const c = this.casate().l[ch.cas];
    if (c && c.m[ch.id]) return c;
    ch.cas = null;                                  // mandato via o sciolta mentre non c'era
    return null;
  },
  puoCasata(p, che) { const c = this.casataDi(p); return !!c && RUOLI_CASATA[c.m[p.ch.id].r].puo.includes(che); },
  suoiInLinea(c) { return [...this.players].filter((q) => q.online && c.m[q.ch.id] && q.ch.cas === c.id); },
  vessilloDi(ch) { const c = this.casataDi({ ch }); return c ? { n: c.n, s: c.s, g: gradoCasata(c.on) } : null; },
  dilloCasata(c, m) { for (const q of this.suoiInLinea(c)) this.send(q, { t: 'chat', ch: 'casa', n: '', m }); },
  rivestiCasata(c) { for (const q of this.suoiInLinea(c)) { q.vis++; this.touch(q); } },

  // ------------------------------------------------------------ quello che il client deve sapere
  statoCasata(p) {
    const c = this.casataDi(p);
    if (!c) return null;
    const online = new Map(this.suoiInLinea(c).map((q) => [q.ch.id, q])), g = gradoCasata(c.on), imp = this.impegniCasata(c);
    const m = Object.entries(c.m).map(([id, v]) => {
      const q = online.get(+id), ch = q ? q.ch : this.db.data.chars[id];
      if (!ch) return null;
      return { n: ch.name, r: v.r, cls: ch.cls, lvl: q ? q.lvl : ch.lvl, on: q ? 1 : 0, o: Math.round(v.on || 0), ...(q ? { z: this.doveCasata(q) } : { v: ch.visto || 0 }) };
    }).filter(Boolean).sort((a, b) => RUOLI_CASATA[b.r].grado - RUOLI_CASATA[a.r].grado || b.on - a.on || b.o - a.o);
    return { id: c.id, n: c.n, s: c.s, kd: c.kd, da: c.da, r: c.m[p.ch.id].r, g, on: Math.round(c.on), b: c.b || '', tes: c.tes, pr: c.pr, m,
      imp: { l: imp.l, tutti: imp.tutti, fine: Math.max(0, fineSettimana(imp.s) - NOW()) }, ad: Math.max(0, (c.ad || 0) + CASATA.adunata.ogni - NOW()) };
  },
  doveCasata(q) { return q.inst ? 'In una Prova' : zoneAt(q.x, q.z).name; },
  mandaCasata(p, npc) { this.send(p, { t: 'casata', c: this.statoCasata(p), ...(npc ? { npc: npc.id } : {}) }); },
  aggiornaCasata(c) { for (const q of this.suoiInLinea(c)) this.mandaCasata(q); },
  // Quelle dei tre regni, dalla più grande: gli stendardi davanti alle sale.
  mandaCasate(chi = this.players) {
    const l = {};
    for (const c of Object.values(this.casate().l)) (l[c.kd] = l[c.kd] || []).push({ n: c.n, s: c.s, g: gradoCasata(c.on), o: c.on });
    for (const k of Object.keys(l)) l[k] = l[k].sort((a, b) => b.o - a.o).slice(0, 4).map(({ o, ...v }) => v);          // eslint-disable-line no-unused-vars
    for (const q of chi) this.send(q, { t: 'casate', l });
  },
  casataEntra(p) {
    const c = this.casataDi(p);
    this.mandaCasate([p]);
    this.mandaCasata(p);
    if (!c) return;
    this.dilloCasata(c, `${p.name} è in linea.`);
    if (c.b) this.sys(p, `Bacheca di ${c.n}: ${c.b}`);
    for (const q of this.suoiInLinea(c)) if (q !== p) this.mandaCasata(q);
  },
  casataEsce(p) { const c = this.casataDi(p); if (c) for (const q of this.suoiInLinea(c)) if (q !== p) this.mandaCasata(q); },
  // L'ultimo di una casata con qualcosa nel forziere o nel tesoro non si elimina: sparirebbe tutto con lui («esci» lo impedisce già). Torna che cosa fare prima, o ''.
  casataTrattiene(ch) {
    const c = ch.cas && this.casate().l[ch.cas];
    if (!c || !c.m[ch.id] || Object.keys(c.m).length > 1) return '';
    const cose = c.forz.some(Boolean) || c.att.length > 0;
    if (!cose && !(c.tes > 0)) return '';
    return `Con ${ch.name} la casata ${c.n} si scioglie, e ${cose ? 'nel forziere c\'è ancora qualcosa' : 'nel tesoro ci sono ancora dei tael'}: prima ${cose ? `svuotalo${c.tes > 0 ? ' e preleva i tael' : ''}` : 'prelevali'} da ${NPC_ROLES.registro.name}.`;
  },
  casataDimentica(ch) {
    const c = ch.cas && this.casate().l[ch.cas];
    if (c && c.m[ch.id]) this.togliDaCasata(c, ch.id, ch.name);
  },

  // ------------------------------------------------------------ i messaggi
  onCasata(p, m) {
    const c = this.casataDi(p), serve = (che) => { if (this.puoCasata(p, che)) return true; this.err(p, c ? 'Non tocca a te' : 'Non sei in una casata'); return false; };
    switch (m.a) {
      case 'info': return this.mandaCasata(p);
      case 'fonda': return this.fondaCasata(p, pulito(m.n, 60), m.s, this.nearNpc(p, m.npc | 0, ['registro']));
      case 'invita': if (serve('invita')) this.invitaCasata(p, this.playerByName(String(m.n || ''))); return;
      case 'rispondi': return this.rispondiCasata(p, !!m.ok);
      case 'vengo': return this.vengoAdunata(p, !!m.ok);
      case 'aduna': return this.adunaCasata(p);
    }
    if (!c) return this.err(p, 'Non sei in una casata');
    switch (m.a) {
      case 'esci': return this.esciCasata(p);
      case 'manda': case 'ruolo': case 'capo': return this.cambiaCasata(p, c, m);
      case 'bacheca': if (serve('bacheca')) { c.b = pulito(m.m, CASATA.bacheca); this.dilloCasata(c, c.b ? `${p.name} ha scritto in bacheca: ${c.b}` : `${p.name} ha pulito la bacheca.`); this.aggiornaCasata(c); this.salvaPresto(); } return;
      case 'chiavi': if (serve('chiavi')) { c.pr = m.v === 'anziani' ? 'anziani' : 'tutti'; this.dilloCasata(c, c.pr === 'tutti' ? 'Dal forziere adesso prendono tutti.' : 'Dal forziere adesso prendono solo il capo e gli anziani.'); this.aggiornaCasata(c); this.salvaPresto(); } return;
      case 'stemma': if (serve('stemma')) this.rifaiStemma(p, c, m.s, this.nearNpc(p, m.npc | 0, ['registro'])); return;
      case 'versa': case 'preleva': case 'forziere': case 'metti': case 'prendi': case 'sposta': case 'ordina': return this.forziereCasata(p, c, m);
    }
  },

  // ------------------------------------------------------------ nascere, entrare, uscire
  fondaCasata(p, nome, stemma, npc) {
    if (!npc) return this.err(p, `Una casata si fonda da ${NPC_ROLES.registro.name}, davanti alla sala grande`);
    if (this.casataDi(p)) return this.err(p, 'Sei già in una casata');
    if (p.lvl < CASATA.liv) return this.err(p, `Serve il livello ${CASATA.liv}`);
    if (npc.kingdom !== p.kingdom) return this.err(p, 'Ogni regno scrive le sue');
    if (!NOME.test(nome)) return this.err(p, `Il nome: da ${CASATA.nome[0]} a ${CASATA.nome[1]} lettere, senza numeri`);
    if (Object.values(this.casate().l).some((c) => c.n.toLowerCase() === nome.toLowerCase())) return this.err(p, 'Questo nome l\'ha già preso qualcuno');
    if (!stemmaValido(stemma)) return this.err(p, 'Lo stemma non è completo');
    if (p.ch.tael < CASATA.tael) return this.err(p, `Servono ${CASATA.tael.toLocaleString('it-IT', { useGrouping: 'always' })} tael`);
    p.ch.tael -= CASATA.tael; p.selfDirty = true;
    const c = this.nuovaCasata(p, nome, stemma);
    this.broadcast({ t: 'notice', m: `Una nuova casata: ${c.n}!` });
    this.sys(p, `${NPC_ROLES.registro.name}: «Ecco. ${c.n}. Adesso è scritto, e una firma di tanti non la riscuote nessuno.»`);
  },
  nuovaCasata(p, nome, stemma) {
    const D = this.casate(), id = D.prox++;
    // `pr: 'anziani'`: alla nascita dal forziere prendono solo capo e anziani, e chi fonda può allargare («chiavi»). Con 'tutti' un invitato appena entrato lo svuotava.
    // `seme`: gli impegni escono da chi fonda, non dal numero della casata: scioglierla e rifondarla (15.000 tael) non li cambia.
    const c = D.l[id] = { id, n: nome, kd: p.kingdom, s: stemma.slice(), da: NOW(), on: 0, b: '', tes: 0, forz: [], reg: [], pr: 'anziani', m: {}, imp: null, att: [], ad: 0, seme: p.ch.id };
    this.mettiInCasata(c, p, 'capo');
    this.mandaCasate();
    return c;
  },
  mettiInCasata(c, p, ruolo = 'membro') {
    c.m[p.ch.id] = { r: ruolo, da: NOW(), on: 0 };
    p.ch.cas = c.id; p.vis++; this.touch(p);
    this.rimisuraImpegni(c);
    this.aggiornaCasata(c);
    this.salvaPresto();
  },
  invitaCasata(p, q) {
    const c = this.casataDi(p);
    if (!q || !q.online) return this.err(p, 'Giocatore non trovato');
    if (q === p) return;
    if (q.kingdom !== c.kd) return this.err(p, 'Una casata è di un regno solo');
    if (this.casataDi(q)) return this.err(p, `${q.name} è già in una casata`);
    if (Object.keys(c.m).length >= CASATA.max) return this.err(p, 'La casata è al completo');
    q.invitoCasata = { id: c.id, da: p.name, at: NOW() };
    this.send(q, { t: 'cinv', n: c.n, s: c.s, da: p.name, q: Object.keys(c.m).length });
    this.sys(p, `Invito mandato a ${q.name}.`);
  },
  rispondiCasata(q, ok) {
    const I = q.invitoCasata, c = I && this.casate().l[I.id];
    q.invitoCasata = null;
    if (!I || NOW() - I.at > 120000 || !c) return this.err(q, "L'invito non è più valido");
    const p = this.playerByName(I.da);
    if (!ok) { if (p) this.sys(p, `${q.name} ha detto di no.`); return; }
    if (this.casataDi(q)) return this.err(q, 'Sei già in una casata');
    if (Object.keys(c.m).length >= CASATA.max) return this.err(q, 'La casata è al completo');
    this.mettiInCasata(c, q);
    this.dilloCasata(c, `${q.name} è entrat${oa(q)} nella casata.`);
    this.mandaCasate([q]);
  },
  esciCasata(p) {
    const c = this.casataDi(p);
    if (Object.keys(c.m).length === 1) {                                   // l'ultimo che esce la scioglie: prima si svuota il forziere
      if (c.forz.some(Boolean) || c.att.length) return this.err(p, 'Prima svuota il forziere: con te la casata si scioglie');
      p.ch.tael += c.tes; p.selfDirty = true;
    }
    this.togliDaCasata(c, p.ch.id, p.name);
    this.sys(p, `Non sei più in ${c.n}.`);
  },
  // Via uno, per qualunque motivo. Se era il capo la casata passa all'anziano, o al membro, che ha portato più onori; se era l'ultimo si scioglie.
  togliDaCasata(c, id, nome) {
    const era = c.m[id], q = [...this.players].find((x) => x.ch.id === +id), ch = q ? q.ch : this.db.data.chars[id];
    delete c.m[id];
    if (ch) ch.cas = null;
    if (q) { q.vis++; this.touch(q); this.mandaCasata(q); }
    const resto = Object.entries(c.m);
    if (!resto.length) delete this.casate().l[c.id];
    else {
      this.dilloCasata(c, `${nome} ha lasciato la casata.`);
      if (era.r === 'capo') {
        const [nuovo, v] = resto.sort(([, a], [, b]) => RUOLI_CASATA[b.r].grado - RUOLI_CASATA[a.r].grado || b.on - a.on || a.da - b.da)[0];
        v.r = 'capo';
        this.dilloCasata(c, `Il capo adesso è ${(this.db.data.chars[nuovo] || {}).name}.`);
      }
      this.aggiornaCasata(c);
    }
    this.mandaCasate();
    this.salvaPresto();
  },
  // Mandare via, cambiare ruolo, passare il comando.
  cambiaCasata(p, c, m) {
    const nome = String(m.n || '').toLowerCase(), io = RUOLI_CASATA[c.m[p.ch.id].r];
    const voce = Object.entries(c.m).find(([id]) => ((this.db.data.chars[id] || {}).name || '').toLowerCase() === nome);
    if (!voce) return this.err(p, 'Non è della casata');
    const [id, v] = voce, chi = this.db.data.chars[id].name;
    if (+id === p.ch.id) return this.err(p, 'Su di te non decidi tu');
    if (!io.puo.includes(m.a === 'manda' ? 'manda' : 'ruoli') || io.grado <= RUOLI_CASATA[v.r].grado) return this.err(p, 'Non tocca a te');
    if (m.a === 'manda') { this.togliDaCasata(c, id, chi); const q = this.playerByName(chi); if (q) this.sys(q, `Non sei più in ${c.n}.`); return; }
    if (m.a === 'capo') { v.r = 'capo'; c.m[p.ch.id].r = 'anziano'; this.dilloCasata(c, `${p.name} ha passato il comando a ${chi}.`); }
    else { v.r = m.r === 'anziano' ? 'anziano' : 'membro'; this.dilloCasata(c, `${chi} adesso è ${RUOLI_CASATA[v.r].nome.toLowerCase()}.`); }
    this.aggiornaCasata(c);
    this.salvaPresto();
  },
  rifaiStemma(p, c, s, npc) {
    if (!npc) return this.err(p, `Lo stemma lo ridisegna ${NPC_ROLES.registro.name}, davanti alla sala grande`);
    if (!stemmaValido(s)) return this.err(p, 'Lo stemma non è completo');
    if (s.join() === c.s.join()) return;
    if (p.ch.tael < CASATA.stemma) return this.err(p, `Servono ${CASATA.stemma.toLocaleString('it-IT', { useGrouping: 'always' })} tael`);
    p.ch.tael -= CASATA.stemma; p.selfDirty = true;
    c.s = s.slice();
    this.dilloCasata(c, `${p.name} ha cambiato lo stemma.`);
    this.rivestiCasata(c); this.aggiornaCasata(c); this.mandaCasate(); this.salvaPresto();
  },

  // ------------------------------------------------------------ il forziere
  mandaForziere(p, c, npc) {
    const quante = GRADI_CASATA[gradoCasata(c.on) - 1].forziere;
    while (c.forz.length < quante) c.forz.push(null);
    while (c.att.length && entrano(c.forz, [c.att[0]])) inserisci(c.forz, c.att.shift());          // quello che non ci stava
    this.send(p, { t: 'cforz', npc: npc.id, slots: c.forz, tes: c.tes, reg: c.reg.slice(-CASATA.registro), pr: c.pr, puo: this.prendeDalForziere(p, c) ? 1 : 0, att: c.att.length });
  },
  prendeDalForziere(p, c) { return c.pr !== 'anziani' || RUOLI_CASATA[c.m[p.ch.id].r].grado > 0; },
  segnaForziere(c, nome, segno, cosa, n, up = 0) { c.reg.push({ t: NOW(), n: nome, a: segno, c: cosa, q: n, ...(up ? { u: up } : {}) }); if (c.reg.length > CASATA.registro) c.reg = c.reg.slice(-CASATA.registro); },
  forziereCasata(p, c, m) {
    if (p.dead) return;
    const npc = this.nearNpc(p, m.npc | 0, ['registro']);
    if (!npc) return this.err(p, `Il forziere lo tiene ${NPC_ROLES.registro.name}, davanti alla sala grande`);
    if (npc.kingdom !== c.kd) return this.err(p, 'Questo è il registro di un altro regno');
    if (m.a !== 'forziere' && !c.forz.length) this.mandaForziere(p, c, npc);
    const inv = p.ch.inv, i = intero(m.i), s = intero(m.s), dentro = (k) => k >= 0 && k < c.forz.length, prende = this.prendeDalForziere(p, c);
    let e = null;
    switch (m.a) {
      case 'forziere': break;
      case 'metti': {
        if (!(i >= 0 && i < INV_SIZE) || !inv[i]) return;
        const era = { ...inv[i] }, pref = dentro(s) && (!c.forz[s] || (c.forz[s].id === era.id && ITEMS[era.id].stack)) ? s : -1;          // (sopra un'altra cosa non si scambia: chi non può prendere avrebbe preso)
        e = sposta(inv, i, c.forz, m.n, pref);
        if (!e) { p.invDirty = true; this.segnaForziere(c, p.name, '+', nomeDi(era), era.n - (inv[i] ? inv[i].n : 0), era.up); }
        break;
      }
      case 'prendi': {
        if (!dentro(s) || !c.forz[s]) return;
        if (!prende) return this.err(p, 'Dal forziere prendono solo il capo e gli anziani');
        const era = { ...c.forz[s] };
        e = sposta(c.forz, s, inv, m.n, i >= 0 && i < INV_SIZE && !inv[i] ? i : -1);
        if (!e) { p.invDirty = true; this.segnaForziere(c, p.name, '-', nomeDi(era), era.n - (c.forz[s] ? c.forz[s].n : 0), era.up); }
        break;
      }
      case 'sposta': { const a = intero(m.da), b = intero(m.a2); if (!dentro(a) || !dentro(b)) return; e = sposta(c.forz, a, c.forz, m.n, b); break; }
      case 'ordina': this.ordinaLista(c.forz); break;
      case 'versa': {
        const n = intero(m.n);
        if (!(n > 0)) return;
        if (p.ch.tael < n) return this.err(p, 'Tael insufficienti');
        p.ch.tael -= n; c.tes += n; p.selfDirty = true; this.segnaForziere(c, p.name, '+', 'tael', n);
        break;
      }
      case 'preleva': {
        const n = intero(m.n);
        if (!(n > 0)) return;
        if (!this.puoCasata(p, 'cassa')) return this.err(p, 'I tael li muovono il capo e gli anziani');
        if (c.tes < n) return this.err(p, 'Nel forziere non ce ne sono tanti');
        c.tes -= n; p.ch.tael += n; p.selfDirty = true; this.segnaForziere(c, p.name, '-', 'tael', n);
        break;
      }
    }
    if (e) this.err(p, e);
    for (const q of this.suoiInLinea(c)) { const v = q === p ? npc : this.vicinoAlRegistro(q); if (v) this.mandaForziere(q, c, v); }          // chi ce l'ha aperto lo vede cambiare
    if (m.a !== 'forziere') this.salvaPresto();
  },
  vicinoAlRegistro(q) { for (const e of this.ents.values()) if (e.kind === 'npc' && e.role === 'registro' && this.nearNpc(q, e.id)) return e; return null; },

  // ------------------------------------------------------------ onori e impegni
  // È successo qualcosa di buono: `chi` c'era. `base`: quanti onori vale fatta da soli; insieme vale di più. `che`: gli impegni che fa andare avanti, { nome: quanto }.
  casataFatto(chi, base, che = {}, dice = '') {
    const per = new Map();
    for (const q of chi) { const c = this.casataDi(q); if (c) per.set(c, [...(per.get(c) || []), q]); }
    for (const [c, qq] of per) {
      if (base) {
        const tot = Math.round(base * insieme(qq.length));
        for (const q of qq) c.m[q.ch.id].on = (c.m[q.ch.id].on || 0) + base;
        if (dice) this.dilloCasata(c, `${elenco(qq.map((q) => q.name))}: ${dice}. +${tot} onori alla casata.`);
        this.onoriCasata(c, tot);
      }
      for (const [k, v] of Object.entries(che)) if (qq.length >= (k === 'insieme' ? 2 : 1)) this.avantiImpegno(c, k, v, qq);
    }
  },
  onoriCasata(c, n) {
    const prima = gradoCasata(c.on);
    c.on += n;
    const g = gradoCasata(c.on);
    if (g > prima) {
      this.dilloCasata(c, `${c.n} sale al grado ${g}. ${GRADI_CASATA[g - 1].dice}`);
      for (const q of this.suoiInLinea(c)) this.send(q, { t: 'cgrado', g, n: c.n, s: c.s, m: GRADI_CASATA[g - 1].dice });
      this.rivestiCasata(c); this.mandaCasate();
    }
    c.sporca = true;                                    // il client lo sa al prossimo giro (tickCasata): in una caccia arriverebbe un messaggio al secondo
  },
  // Quanti si vedono davvero, e fin dove sono arrivati.
  misuraCasata(c) {
    const vivi = Object.keys(c.m).map((id) => ({ ch: this.db.data.chars[id], q: [...this.players].find((x) => x.ch.id === +id) })).filter((x) => x.ch && (x.q || NOW() - (x.ch.visto || 0) < CASATA.attivi));
    return { g: Math.max(1, Math.min(8, vivi.length)), liv: Math.max(1, ...vivi.map((x) => (x.q ? x.q.lvl : x.ch.lvl))) };
  },
  impegniCasata(c) {
    const s = settimana(NOW());
    if (!c.imp || c.imp.s !== s) { const { g, liv } = this.misuraCasata(c); c.imp = { s, l: impegniDi(s, c.seme || c.id, g, liv), tutti: 0 }; }
    return c.imp;
  },
  // Chi entra a settimana cominciata fa crescere le quote degli impegni non ancora mantenuti (mai scendere). La misura si prendeva una volta sola, al primo sguardo
  // della settimana: in otto si usciva in sette la domenica, il lunedì chi restava guardava (quote da uno) e gli altri rientravano.
  rimisuraImpegni(c) {
    const I = c.imp;
    if (!I || I.s !== settimana(NOW())) return;
    const { g } = this.misuraCasata(c);
    let cresciuti = 0;
    for (const v of I.l) { const n = IMPEGNI[v.k].q(g); if (v.v < v.n && n > v.n) { v.n = n; cresciuti++; } }
    if (cresciuti) { c.sporca = true; this.dilloCasata(c, 'Siete di più: gli impegni non ancora mantenuti crescono a misura.'); }
  },
  // Quanti premi degli impegni ha già avuto questa settimana, in qualunque casata.
  premiAvuti(ch) { return ch && ch.impSett && ch.impSett.s === settimana(NOW()) ? ch.impSett.n || 0 : 0; },
  // Ume ha messo un premio nel forziere: lo ha avuto ognuno di quelli che ci sono dentro adesso.
  contaPremio(c) {
    const s = settimana(NOW());
    for (const id of Object.keys(c.m)) {
      const q = [...this.players].find((x) => x.ch.id === +id), ch = q ? q.ch : this.db.data.chars[id];
      if (ch) ch.impSett = { s, n: this.premiAvuti(ch) + 1 };
    }
  },
  // `chi`: quelli che l'hanno fatto andare avanti adesso (null: un comando dei Game Master). Un impegno lo CHIUDE solo chi ha ancora premi da avere questa settimana:
  // sennò resta a un passo dalla fine, finché non lo chiude un altro della casata. Così tre impegni a settimana sono tre a testa, anche per chi scioglie la casata e la rifonda.
  avantiImpegno(c, k, quanto, chi = null) {
    const I = this.impegniCasata(c), v = I.l.find((x) => x.k === k);
    if (!v || v.v >= v.n) return;
    let nuovo = Math.min(v.n, IMPEGNI[k].alto ? (quanto >= v.n ? v.n : Math.max(v.v, Math.min(quanto, v.n - 1))) : v.v + quanto);
    if (nuovo >= v.n && chi && !chi.some((q) => this.premiAvuti(q.ch) < PREMI_A_SETTIMANA)) {
      nuovo = v.n - 1;
      if (!v.fermo) {
        v.fermo = 1;
        this.dilloCasata(c, `Impegno a un passo dalla fine, ma non si chiude: ${elenco(chi.map((q) => q.name))} ${chi.length > 1 ? 'hanno' : 'ha'} già avuto da ${NPC_ROLES.registro.name} i premi di questa settimana (${PREMI_A_SETTIMANA} a testa, in qualunque casata). Lo chiuda un altro della casata, o se ne riparla lunedì.`);
      }
    }
    if (nuovo !== v.v) c.sporca = true;
    v.v = nuovo;
    if (v.v < v.n) return;
    delete v.fermo;
    this.dilloCasata(c, `Impegno mantenuto: ${IMPEGNI[k].t.replace('{n}', v.n).toLowerCase()}. Nel forziere c'è qualcosa in più.`);
    this.premiaCasata(c, PREMI_IMPEGNI.uno, ONORI.impegno);
    this.contaPremio(c);
    if (!I.tutti && I.l.every((x) => x.v >= x.n)) {
      I.tutti = 1;
      this.dilloCasata(c, 'Tutti e tre gli impegni della settimana. Ume ha messo da parte il meglio.');
      this.premiaCasata(c, PREMI_IMPEGNI.tutti, ONORI.tutti);
    }
    this.salvaPresto();
  },
  premiaCasata(c, P, onori) {
    c.tes += P.tael; this.segnaForziere(c, NPC_ROLES.registro.name, '+', 'tael', P.tael);
    while (c.forz.length < GRADI_CASATA[gradoCasata(c.on) - 1].forziere) c.forz.push(null);
    for (const [id, n] of P.oggetti) {
      const voce = { id, n, up: 0 };
      if (entrano(c.forz, [voce])) inserisci(c.forz, voce); else c.att.push(voce);
      this.segnaForziere(c, NPC_ROLES.registro.name, '+', ITEMS[id].name, n);
    }
    this.onoriCasata(c, onori);
  },
  // Accanto a un altro della casata si impara di più.
  casataEsp(q, vicini) {
    const c = q.ch.cas && this.casataDi(q);
    if (!c || !vicini.some((x) => x !== q && x.ch.cas === c.id)) return 1;
    return 1 + GRADI_CASATA[gradoCasata(c.on) - 1].esp / 100;
  },
  tickCasata(t) {
    if (t - (this._casT || 0) < 2000) return;
    this._casT = t;
    for (const c of Object.values(this.casate().l)) if (c.sporca) { delete c.sporca; this.aggiornaCasata(c); }
  },

  // ------------------------------------------------------------ lo stendardo che chiama
  adunaCasata(p) {
    const c = this.casataDi(p), t = NOW();
    if (!c) return this.err(p, 'Non sei in una casata');
    if (p.dead) return;
    const manca = (c.ad || 0) + CASATA.adunata.ogni - t, m = mappaAt(p.x, p.z);
    if (manca > 0) return this.err(p, `Lo stendardo si pianta di nuovo fra ${manca > 60000 ? `${Math.ceil(manca / 60000)} minuti` : `${Math.ceil(manca / 1000)} secondi`}`);
    if (p.inst || (m && MAPPE[m].tipo === 'arena')) return this.err(p, 'Qui non può arrivare nessuno');
    if (t - p.lastCombat < 6000) return this.err(p, 'Prima finisci di combattere');
    const altri = this.suoiInLinea(c).filter((q) => q !== p);
    if (!altri.length) return this.err(p, 'Degli altri non c\'è nessuno in linea');
    c.ad = t;
    const a = p.r || 0, x = p.x + Math.sin(a) * 1.8, z = p.z + Math.cos(a) * 1.8;
    const v = this.add({ kind: 'npc', role: 'vessillo', kingdom: c.kd, name: c.n, x, z, r: a, cas: this.vessilloDi(p.ch), da: NOW() });
    this.altoTimer.push({ at: t + CASATA.adunata.ms, fn: () => this.remove(v) });
    const dove = zoneAt(p.x, p.z).name;
    this.dilloCasata(c, `${p.name} pianta lo stendardo: ${dove}.`);
    for (const q of altri) {
      if (q.dead || q.inst) continue;
      q.chiamata = { da: p.name, x, z, fino: t + CASATA.adunata.ms, c: c.id };
      this.send(q, { t: 'adunata', n: p.name, z: dove, s: c.s, ms: CASATA.adunata.ms });
    }
    this.aggiornaCasata(c);
  },
  vengoAdunata(q, ok) {
    const C = q.chiamata, t = NOW();
    q.chiamata = null;
    if (!ok) return;
    const c = this.casataDi(q);
    if (!C || C.fino < t || !c || c.id !== C.c) return this.err(q, 'Lo stendardo non c\'è più');
    const m = mappaAt(C.x, C.z);
    const no = q.dead ? 'Prima devi rialzarti' : q.inst ? 'Prima finisci la Prova del Sigillo' : t - q.lastCombat < 6000 ? 'Prima finisci di combattere' : m && q.lvl < MAPPE[m].minLvl ? `Laggiù serve il livello ${MAPPE[m].minLvl}` : '';
    if (no) { q.chiamata = C; return this.err(q, no); }
    const g = Math.random() * Math.PI * 2;
    this.viaggia(q, C.x + Math.sin(g) * 2.4, C.z + Math.cos(g) * 2.4);
    this.dilloCasata(c, `${q.name} è allo stendardo.`);
    this.avantiImpegno(c, 'adunata', 1, [q]);
  },

  // ------------------------------------------------------------ chat e comandi
  parlaCasata(p, m) {
    const c = this.casataDi(p);
    if (!c) return this.sys(p, 'Non sei in una casata.');
    if (m) for (const q of this.suoiInLinea(c)) this.send(q, { t: 'chat', ch: 'casa', n: p.name, kd: p.kingdom, m });
  },
  // Per tutti: /c testo · /aduna · /casata. Per i Game Master /casata fonda Nome · onori n · grado n · impegno [quale] · membro Nome · stendardo · sciogli
  comandoCasata(p, cmd, a) {
    if (cmd === 'c') { this.parlaCasata(p, this.collegaOggetti(p, a.join(' '))); return true; }
    if (cmd === 'aduna') { this.adunaCasata(p); return true; }
    if (cmd !== 'casata') return false;
    const c = this.casataDi(p), n = parseInt(a[1], 10) || 0;
    if (p.gm && a[0] === 'fonda') {
      if (c) { this.err(p, 'Sei già in una casata: /casata sciogli'); return true; }
      const caso = (k) => Math.floor(Math.random() * k), nome = pulito(a.slice(1).filter((x) => !/^\d+$/.test(x)).join(' ') || 'Lame Storte', CASATA.nome[1]), s = a.slice(1).filter((x) => /^\d+$/.test(x)).map(Number);
      this.nuovaCasata(p, nome, stemmaValido(s) ? s : [caso(24), caso(8), 2, 4]);
    } else if (!c) this.sys(p, `Non sei in una casata. Se ne fonda una da ${NPC_ROLES.registro.name}, davanti alla sala grande del villaggio, o ci si fa invitare.`);
    else if (p.gm && a[0] === 'onori') this.onoriCasata(c, n || 100);
    else if (p.gm && a[0] === 'grado') { c.on = 0; this.onoriCasata(c, GRADI_CASATA[Math.max(1, Math.min(GRADI_CASATA.length, n || 2)) - 1].onori); this.rivestiCasata(c); this.mandaCasate(); }
    else if (p.gm && a[0] === 'impegno') { const I = this.impegniCasata(c), v = I.l.find((x) => x.k === a[1]) || I.l.find((x) => x.v < x.n); if (v) this.avantiImpegno(c, v.k, v.n); }
    else if (p.gm && a[0] === 'membro') {                                                             // uno che non è in linea, per vedere com'è in tanti
      const ch = this.personaggioPerNome(a[1]);
      if (!ch || ch.cas || ch.kingdom !== c.kd) this.err(p, 'Serve un personaggio di questo regno senza casata');
      else { ch.cas = c.id; c.m[ch.id] = { r: 'membro', da: NOW(), on: Math.round(Math.random() * 200) }; this.aggiornaCasata(c); }
    } else if (p.gm && a[0] === 'stendardo') { c.ad = 0; const v = this.add({ kind: 'npc', role: 'vessillo', kingdom: c.kd, name: c.n, x: p.x + Math.sin(p.r || 0) * 2.4, z: p.z + Math.cos(p.r || 0) * 2.4, r: p.r || 0, cas: this.vessilloDi(p.ch), da: NOW() }); this.altoTimer.push({ at: NOW() + CASATA.adunata.ms, fn: () => this.remove(v) }); }
    else if (p.gm && a[0] === 'sciogli') { c.forz = []; c.att = []; for (const id of Object.keys(c.m)) this.togliDaCasata(c, id, (this.db.data.chars[id] || {}).name || ''); }
    else this.sys(p, `${c.n}, grado ${gradoCasata(c.on)}, ${Math.round(c.on)} onori, ${Object.keys(c.m).length} in tutto. Chat della casata: %testo oppure /c testo.`);
    if (this.casataDi(p)) this.aggiornaCasata(this.casataDi(p));
    return true;
  },
};

export function installaCasata(World) { Object.assign(World.prototype, metodi); }

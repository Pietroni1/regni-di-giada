// Il Mercato delle Lanterne: mettere in vendita, comprare da chi non è in linea, i forestieri del giorno. Metodi aggiunti a World (installaMercato in fondo a server/world.js).
// Nomi, prezzi e forestieri stanno in shared/mercato.js, il progetto in note/mercato.md.
//
//   db.data.mercato = { prox, v: [{ id, s idPersonaggio, n nome, it oggetto (con quanti ce ne sono), p prezzo l'uno, da }], casse: { idPersonaggio: { tael, ogg, note } }, prezzi: { oggetto: l'ultimo },
//                       giorno, resta: { 'forestiero/i': quanti ne ha ancora }, lame: [pezzi del Cieco], presi: { 'account/forestiero/oggetto': quanti gliene ha già dati oggi } }
// Il «tanto a testa» dei forestieri è per ACCOUNT (`contoDi`), non per personaggio: coi personaggi usa e getta lo si aggirava.
// Un oggetto in vendita ha LASCIATO la borsa: sta in `v` finché non lo si compra, lo si riprende o scade (e allora va nella cassa). Ogni passaggio è una funzione sola, sincrona, che controlla
// lo spazio prima di toccare qualcosa: un oggetto sta sempre in un posto solo.
//
// Dal client { t: 'merc', npc, a: … }: apri · vendi i n p · togli id · compra id n p · ritira · prendi f i o p (da un forestiero) · dai f i n o p (quello che cerca)
// `o` e `p`: l'oggetto e il prezzo che chi gioca ha VISTO. `i` è solo una posizione, e l'elenco cambia (un altro compra una lama, passa la mezzanotte): se non coincidono
// non si fa niente, lo si dice («Il banco è cambiato») e si rimanda l'elenco.
// Al client: { t: 'merc', npc, chi, v, io, foresti, gab } lo stato intero · { t: 'mercok', … } quando un affare è fatto. I banchi sono PNG col ruolo `banco`: nelle informazioni `ban` = { n, s, f, g }.
import { ITEMS, INV_SIZE, STACK_MAX, NPC_ROLES, MERCATO, SACCHETTO, FORESTIERI, forestieriDi, META_GABELLA, gradoCasata, CLASSES } from '../shared/data.js';
import { KINGDOM_IDS, VILLAGE_LAYOUT, villageFrame, toWorld } from '../shared/world.js';
import { entrano, inserisci } from './sociale.js';
import { nomeDi } from './anime.js';
import { makeEquip } from './world.js';

const NOW = () => Date.now();
const intero = (v) => (Number.isSafeInteger(v) ? v : NaN);
const clona = (o) => JSON.parse(JSON.stringify(o));
const migliaia = (n) => Math.round(n).toLocaleString('it-IT', { useGrouping: 'always' });
const impila = (id) => !!(ITEMS[id] && ITEMS[id].stack);
const RUOLI = ['banco', 'banditore', 'forestiero'];
const CAMBIATO = 'Il banco è cambiato: guarda di nuovo';

const metodi = {
  mercato() {
    return this.db.data.mercato || (this.db.data.mercato = { prox: 1, v: [], casse: {}, prezzi: {}, giorno: -1, resta: {}, lame: [], presi: {} });
  },
  cassaDi(id) { const D = this.mercato(); return D.casse[id] || (D.casse[id] = { tael: 0, ogg: [], note: [] }); },
  // La «testa» del tanto a testa: l'account. (`#id` solo per chi non ne ha uno: i mondi di prova.)
  contoDi(p) { const u = (p.sess && p.sess.user) || p.ch.owner; return u ? String(u).toLowerCase() : `#${p.ch.id}`; },
  // Merce e casse di personaggi che non esistono più (un archivio di prima, o il server caduto fra un'eliminazione e il salvataggio): chi la comprava non pagava nessuno.
  mercatoPulisci() {
    const D = this.mercato(), vivi = this.db.data.chars, prima = D.v.length;
    D.v = D.v.filter((v) => !(v.s > 0) || vivi[v.s]);          // i banchi finti di /mercato prova hanno un numero negativo: restano
    for (const id of Object.keys(D.casse)) if (!vivi[id]) delete D.casse[id];
    if (D.v.length < prima) console.log(`Mercato: tolte ${prima - D.v.length} cose in vendita di personaggi che non esistono più.`);
  },

  // ------------------------------------------------------------ i banchi nel mondo
  // Sei per villaggio: i primi tre sono dei forestieri, che ci stanno dietro; gli altri di chi ha messo in vendita qualcosa per ultimo.
  creaBanchi() {
    this.banchi = [];
    for (const kid of KINGDOM_IDS) {
      const f = villageFrame(kid);
      VILLAGE_LAYOUT.banchi.forEach((b, i) => {
        const q = toWorld(f, b.x, b.z), e = this.add({ kind: 'npc', role: 'banco', kingdom: kid, name: NPC_ROLES.banco.name, x: q.x, z: q.z, r: f.a + b.face, ban: null });
        const d = toWorld(f, b.x - Math.sin(b.face) * 1.25, b.z - Math.cos(b.face) * 1.25);
        this.banchi.push({ i, e, d, r: f.a + b.face, kid, chi: null });
      });
    }
    this.mercatoPulisci();
    this.giornoMercato();
  },
  // Il giorno dei forestieri: chi c'è, quanto hanno, che lame ha portato il Cieco. Il resto (quello che si è già comprato) si azzera.
  giornoMercato(forza = false) {
    const D = this.mercato(), g = Math.floor(NOW() / 86400000) + (this.mercatoScarto || 0);
    if (D.giorno !== g || forza) {
      Object.assign(D, { giorno: g, resta: {}, presi: {}, lame: [] });
      for (const { id } of forestieriDi(g)) {
        const F = FORESTIERI[id];
        F.vende.forEach((v, i) => { D.resta[`${id}/${i}`] = v[3]; });
        for (let i = 0; i < (F.lame || 0); i++) {
          const liv = [18, 32, 46, 58][i % 4] + Math.floor(Math.random() * 4), cls = Object.keys(CLASSES)[Math.floor(Math.random() * 4)], wt = CLASSES[cls].weapons[Math.floor(Math.random() * CLASSES[cls].weapons.length)];
          const pz = this.idPremioEquip({ cls, lvl: liv, ch: { equip: {} } }, liv, 'weapon'), buone = Object.keys(ITEMS).filter((k) => ITEMS[k].type === 'weapon' && ITEMS[k].wt === wt && !ITEMS[k].boss && !ITEMS[k].unico && ITEMS[k].lvl <= liv).sort((a, b) => ITEMS[b].lvl - ITEMS[a].lvl);
          const it = { ...makeEquip(buone[0] || pz, 3, 3 + Math.floor(Math.random() * 4)), nv: 1 };
          D.lame.push({ it, p: Math.round((ITEMS[it.id].price * 0.55 + 2500 * it.up * it.up / 4) / 100) * 100 });
        }
      }
    }
    this.vestiBanchi();
  },
  foresti() { return forestieriDi(this.mercato().giorno); },
  // Rifà quello che si vede sui banchi. Cambia solo chi è cambiato davvero.
  vestiBanchi() {
    if (!this.banchi) return;
    const D = this.mercato(), oggi = this.foresti(), visti = new Map();
    for (const v of D.v) { const q = visti.get(v.s) || { da: 0, l: [], n: v.n, s: v.s }; q.da = Math.max(q.da, v.da); q.l.push(v); visti.set(v.s, q); }
    const loro = [...visti.values()].sort((a, b) => b.da - a.da).slice(0, 3);
    const mostra = (l) => l.slice(0, 6).map((x) => ({ id: x.id, up: x.up || 0, r: x.r || 0, ...(x.an ? { an: x.an } : {}) }));
    for (const b of this.banchi) {
      let ban = null;
      if (b.i < 3) {
        const F = FORESTIERI[oggi[b.i].id], id = oggi[b.i].id;
        ban = { n: F.nome, f: id, g: mostra([...F.vende.filter((v, i) => D.resta[`${id}/${i}`] > 0).map((v) => ({ id: v[0] })), ...(F.lame ? D.lame.map((x) => x.it) : []), ...(F.sacchetti ? [{ id: 'sacchetto_chiuso' }, { id: 'sacchetto_chiuso' }] : [])]) };
        if (b.chi !== id) {                                                                  // dietro il banco c'è lui
          if (b.png) this.remove(b.png);
          b.chi = id;
          b.png = this.add({ kind: 'npc', role: 'forestiero', kingdom: b.kid, name: F.nome, x: b.d.x, z: b.d.z, r: b.r, fo: id });
        }
      } else if (loro[b.i - 3]) { const q = loro[b.i - 3], ch = this.db.data.chars[q.s]; ban = { n: q.n, s: ch ? (this.vessilloDi(ch) || {}).s || null : q.l[0].st || null, g: mostra(q.l.map((v) => v.it)) }; }
      const era = JSON.stringify(b.e.ban);
      if (era === JSON.stringify(ban)) continue;
      b.e.ban = ban; b.e.name = ban ? `Banco di ${ban.n}` : NPC_ROLES.banco.name; b.e.vis++; this.touch(b.e);
    }
  },
  tickMercato(t) {
    if (t - (this._merT || 0) < 5000) return;
    this._merT = t;
    const D = this.mercato();
    if (D.giorno !== Math.floor(t / 86400000) + (this.mercatoScarto || 0)) this.giornoMercato();
    const scade = D.v.filter((v) => t - v.da > MERCATO.giorni * 86400000);
    if (!scade.length) return;
    for (const v of scade) { const C = this.cassaDi(v.s); C.ogg.push(v.it); this.notaCassa(C, { t, k: 'torna', c: nomeDi(v.it), q: v.it.n }); }
    D.v = D.v.filter((v) => !scade.includes(v));
    this.vestiBanchi(); this.salvaPresto();
  },

  // ------------------------------------------------------------ quello che vede chi guarda
  gabella(ch) { const c = this.casataDi({ ch }); return c && gradoCasata(c.on) >= META_GABELLA ? MERCATO.meta : MERCATO.gabella; },
  notaCassa(C, n) { C.note.push(n); if (C.note.length > MERCATO.note) C.note = C.note.slice(-MERCATO.note); },
  mercatoEntra(p) {
    const C = this.mercato().casse[p.ch.id];
    if (!C || (!C.tael && !C.ogg.length)) return;
    const n = C.note.filter((x) => x.k === 'venduto').length;
    this.sys(p, `Al mercato ${n ? `hai venduto ${n === 1 ? 'una cosa' : `${n} cose`}: ` : ''}${C.tael ? `${migliaia(C.tael)} tael` : ''}${C.tael && C.ogg.length ? ' e ' : ''}${C.ogg.length ? 'delle cose tue' : ''} ti aspettano a un banco qualunque.`);
  },
  mandaMercato(p, npc, chi = null) {
    const D = this.mercato(), C = D.casse[p.ch.id] || { tael: 0, ogg: [], note: [] }, conto = this.contoDi(p);
    this.send(p, {
      t: 'merc', npc: npc.id, chi: chi || (npc.ban ? npc.ban.f || npc.ban.n : npc.fo || ''), gab: this.gabella(p.ch), posti: MERCATO.posti, prezzi: D.prezzi,
      v: D.v.map((v) => ({ id: v.id, n: v.n, it: v.it, p: v.p, ...(v.s === p.ch.id ? { mio: 1, da: v.da } : {}) })), io: { tael: C.tael, ogg: C.ogg, note: C.note },
      foresti: this.foresti().map(({ id, cerca }) => {
        const F = FORESTIERI[id];
        return { id, n: F.nome, d: F.detto,
          vende: [...F.vende.map(([o, q, pr], i) => ({ i, it: { id: o, n: q }, p: pr, r: D.resta[`${id}/${i}`] || 0 })), ...(F.lame ? D.lame.map((x, i) => ({ i: 100 + i, it: x.it, p: x.p, r: 1 })) : []),
            ...(F.sacchetti ? [{ i: 200, it: { id: 'sacchetto_chiuso', n: 1 }, p: SACCHETTO.prezzo(p.lvl), r: SACCHETTO.alGiorno - (D.presi[`${conto}/${id}/sacchetto`] || 0) }] : [])],
          cerca: cerca.map(([o, pr, q], i) => ({ i, id: o, p: pr, q: q - (D.presi[`${conto}/${id}/${o}`] || 0) })) };
      }),
    });
  },

  onMercato(p, m) {
    if (p.dead) return;
    const npc = this.nearNpc(p, m.npc | 0, RUOLI);
    if (!npc) return this.err(p, 'Sei troppo lontano dai banchi');
    const D = this.mercato();
    let e = null;
    switch (m.a) {
      case 'apri': break;
      case 'vendi': e = this.mettiInVendita(p, intero(m.i), intero(m.n), intero(m.p)); break;
      case 'togli': {
        const v = D.v.find((x) => x.id === m.id && x.s === p.ch.id);
        if (!v) { e = 'Non c\'è più'; break; }
        if (!entrano(p.ch.inv, [v.it])) { e = 'Inventario pieno'; break; }
        D.v.splice(D.v.indexOf(v), 1); inserisci(p.ch.inv, v.it); p.invDirty = true;
        break;
      }
      case 'compra': e = this.compraAlMercato(p, m.id, intero(m.n), intero(m.p)); break;
      case 'ritira': {
        const C = this.cassaDi(p.ch.id);
        if (C.tael) { p.ch.tael += C.tael; p.selfDirty = true; this.send(p, { t: 'mercok', k: 'ritira', tael: C.tael }); C.tael = 0; }
        while (C.ogg.length && entrano(p.ch.inv, [C.ogg[0]])) { inserisci(p.ch.inv, C.ogg.shift()); p.invDirty = true; }
        if (C.ogg.length) e = 'Il resto non ci sta: fai posto nella borsa'; else C.note = [];
        break;
      }
      case 'prendi': e = this.compraDalForestiero(p, String(m.f || ''), intero(m.i), typeof m.o === 'string' ? m.o : '', intero(m.p)); break;
      case 'dai': e = this.dalloAlForestiero(p, String(m.f || ''), intero(m.i), intero(m.n), typeof m.o === 'string' ? m.o : '', intero(m.p)); break;
      default: return;
    }
    if (e) this.err(p, e); else if (m.a !== 'apri') { this.vestiBanchi(); this.salvaPresto(); }
    this.mandaMercato(p, npc, typeof m.chi === 'string' ? m.chi : null);
  },

  // ------------------------------------------------------------ vendere e comprare
  mettiInVendita(p, i, n, prezzo) {
    const D = this.mercato(), s = i >= 0 && i < INV_SIZE ? p.ch.inv[i] : null;
    if (!s || !ITEMS[s.id]) return 'Non c\'è niente da vendere';
    if (ITEMS[s.id].type === 'key') return 'Questo non si vende';
    if (!(prezzo >= 1) || prezzo > MERCATO.prezzoMax) return `Il prezzo: da 1 a ${migliaia(MERCATO.prezzoMax)} tael`;
    if (D.v.filter((v) => v.s === p.ch.id).length >= MERCATO.posti) return `Sul banco ci stanno ${MERCATO.posti} cose`;
    n = impila(s.id) ? Math.min(Math.max(1, n || s.n), s.n) : 1;
    const it = n === s.n ? s : { ...clona(s), n };
    if (n === s.n) p.ch.inv[i] = null; else s.n -= n;
    p.invDirty = true;
    D.v.push({ id: D.prox++, s: p.ch.id, n: p.name, it, p: prezzo, da: NOW() });
    this.send(p, { t: 'mercok', k: 'vendi', c: nomeDi(it), q: n, p: prezzo });
    if ((it.r || 0) >= 3 && NOW() - (this._naoT || 0) > 20000) {          // un pezzo epico: la Banditrice lo grida, e lo sentono nei tre regni
      this._naoT = NOW();
      this.broadcast({ t: 'sys', m: `Nao grida dal mercato: «Al banco di ${p.name}: ${nomeDi(it)}${it.up ? ` +${it.up}` : ''}!» Lo dà via per ${migliaia(prezzo)} tael.` });
    }
    return null;
  },
  // `prezzo`: quello che ha visto chi compra. Se intanto è cambiato (tolto e rimesso) non si compra.
  compraAlMercato(p, id, n, prezzo) {
    const D = this.mercato(), v = D.v.find((x) => x.id === id);
    if (!v || v.p !== prezzo) return 'Qualcuno è arrivato prima';
    if (v.s === p.ch.id) return 'È già tuo: riprendilo';
    n = impila(v.it.id) ? Math.min(Math.max(1, n || v.it.n), v.it.n, STACK_MAX) : 1;
    const tot = v.p * n;
    if (p.ch.tael < tot) return 'Tael insufficienti';
    const it = n === v.it.n ? v.it : { ...clona(v.it), n };
    if (!entrano(p.ch.inv, [it])) return 'Inventario pieno';
    if (n === v.it.n) D.v.splice(D.v.indexOf(v), 1); else v.it.n -= n;
    inserisci(p.ch.inv, it); p.invDirty = true;
    p.ch.tael -= tot; p.selfDirty = true;
    const ch = this.db.data.chars[v.s];
    if (ch) {
      const suo = tot - Math.ceil(tot * this.gabella(ch) / 100), C = this.cassaDi(v.s), q = this.playerByName(ch.name);
      C.tael += suo;
      this.notaCassa(C, { t: NOW(), k: 'venduto', c: nomeDi(it), q: n, p: suo, a: p.name });
      if (q) this.sys(q, `Al mercato: ${p.name} ha preso ${nomeDi(it)}${n > 1 ? ` ×${n}` : ''}. ${migliaia(suo)} tael ti aspettano a un banco qualunque.`);
    }
    if (impila(it.id)) D.prezzi[it.id] = v.p;
    this.send(p, { t: 'mercok', k: 'compra', c: nomeDi(it), q: n, p: tot, s: it });
    return null;
  },

  // ------------------------------------------------------------ i forestieri
  // `cosa` e `visto`: l'oggetto e il prezzo che chi compra aveva davanti. Se lì adesso c'è altro (o lo stesso a un altro prezzo) non si compra.
  compraDalForestiero(p, f, i, cosa, visto) {
    const D = this.mercato(), oggi = this.foresti().find((x) => x.id === f), F = oggi && FORESTIERI[f];
    if (!F) return 'Oggi non c\'è';
    let it, prezzo, dopo;
    if (i >= 200 && F.sacchetti) {
      const k = `${this.contoDi(p)}/${f}/sacchetto`;
      prezzo = SACCHETTO.prezzo(p.lvl);
      if (cosa !== 'sacchetto_chiuso' || visto !== prezzo) return CAMBIATO;          // (il prezzo va col livello: chi sale con la finestra aperta lo rivede)
      if ((D.presi[k] || 0) >= SACCHETTO.alGiorno) return '«Per oggi basta. Domani la fortuna ha un\'altra faccia.»';
      if (p.ch.tael < prezzo) return 'Tael insufficienti';
      if (!p.ch.inv.some((s) => !s)) return 'Inventario pieno';
      let c = Math.random() * 100, r = 0;
      while (r < 4 && c >= SACCHETTO.rarita[r]) { c -= SACCHETTO.rarita[r]; r++; }
      it = this.premioEquip(p, p.lvl, null, r);
      if (!it) return 'Il sacchetto è vuoto. Tre Monete ride';
      it.nv = 1;                                              // al mercante vale poco: sennò si compravano sacchetti per rivenderne il contenuto
      dopo = () => { D.presi[k] = (D.presi[k] || 0) + 1; };
    } else if (i >= 100 && F.lame) {
      const x = D.lame[i - 100];
      if (!x) return 'Qualcuno è arrivato prima';
      if (cosa !== x.it.id || visto !== x.p) return CAMBIATO;          // un altro ne ha presa una e l'elenco è scivolato, o è passata la mezzanotte
      it = x.it; prezzo = x.p; dopo = () => D.lame.splice(D.lame.indexOf(x), 1);
    } else {
      const v = F.vende[i], k = `${f}/${i}`;
      if (!v || cosa !== v[0] || visto !== v[2]) return CAMBIATO;
      if (!(D.resta[k] > 0)) return 'Finito: torna domani';
      it = { id: v[0], n: v[1], up: 0 }; prezzo = v[2]; dopo = () => { D.resta[k]--; };
      if (!impila(v[0])) it = { ...makeEquip(v[0]), nv: 1 };          // un pezzo da indossare comprato coi tael «vale poco», da chiunque lo si compri
    }
    if (p.ch.tael < prezzo) return 'Tael insufficienti';
    if (!entrano(p.ch.inv, [it])) return 'Inventario pieno';
    dopo();
    p.ch.tael -= prezzo; p.selfDirty = true;
    inserisci(p.ch.inv, it); p.invDirty = true;
    this.send(p, { t: 'mercok', k: i >= 200 ? 'sacchetto' : 'compra', c: nomeDi(it), q: it.n || 1, p: prezzo, s: it });
    return null;
  },
  // Quello che cercano: lo pagano più dei mercanti, un tanto a testa (per account) al giorno. `cosa` e `visto`: come sopra, quello che chi dà aveva davanti.
  dalloAlForestiero(p, f, i, n, cosa, visto) {
    const D = this.mercato(), oggi = this.foresti().find((x) => x.id === f), c = oggi && oggi.cerca[i];
    if (!c) return 'Oggi non lo cerca';
    if (cosa !== c[0] || visto !== c[1]) return CAMBIATO;          // a mezzanotte, con la finestra aperta, alla stessa riga cercava un'altra cosa
    const [id, prezzo, max] = c, k = `${this.contoDi(p)}/${f}/${id}`, puo = Math.min(n > 0 ? n : max, max - (D.presi[k] || 0), this.countItem(p, id));
    if (puo <= 0) return this.countItem(p, id) ? '«Per oggi me ne hai dati abbastanza.»' : `Non hai ${ITEMS[id].name}`;
    this.takeItem(p, id, puo); p.invDirty = true;
    D.presi[k] = (D.presi[k] || 0) + puo;
    p.ch.tael += prezzo * puo; p.selfDirty = true;
    this.send(p, { t: 'mercok', k: 'dai', c: ITEMS[id].name, q: puo, p: prezzo * puo });
    return null;
  },

  // Chi ha merce al banco o qualcosa nella cassa non si elimina: sparirebbero con lui, e la finestra di conferma non lo dice. Torna che cosa fare prima, o ''.
  mercatoTrattiene(ch) {
    const D = this.mercato(), n = D.v.filter((v) => v.s === ch.id).length, C = D.casse[ch.id];
    if (n) return `${ch.name} ha ancora ${n === 1 ? 'una cosa' : `${n} cose`} in vendita al Mercato delle Lanterne: prima ${n === 1 ? 'riprendila' : 'riprendile'} da un banco (o aspetta che si ${n === 1 ? 'venda' : 'vendano'}).`;
    if (C && (C.tael > 0 || C.ogg.length)) return `Al Mercato delle Lanterne ${C.tael > 0 ? `${migliaia(C.tael)} tael` : ''}${C.tael > 0 && C.ogg.length ? ' e ' : ''}${C.ogg.length ? 'delle cose' : ''} aspettano ${ch.name}: prima ritira tutto da un banco qualunque.`;
    return '';
  },
  mercatoDimentica(ch) { const D = this.mercato(); D.v = D.v.filter((v) => v.s !== ch.id); delete D.casse[ch.id]; this.vestiBanchi(); },

  // ------------------------------------------------------------ comandi per le prove
  // /mercato prova (qualche banco pieno, di gente che non c'è) · /mercato giorno (domani: altri forestieri) · /mercato svuota · /mercato venduto (come se avessero comprato una cosa tua)
  comandoMercato(p, a) {
    const D = this.mercato();
    if (a[0] === 'prova') {
      const eq = (tipo, liv, r, up, wt) => { const id = Object.keys(ITEMS).filter((k) => ITEMS[k].type === tipo && (!wt || ITEMS[k].wt === wt) && !ITEMS[k].boss && !ITEMS[k].unico && ITEMS[k].lvl <= liv).sort((x, y) => ITEMS[y].lvl - ITEMS[x].lvl)[0]; return makeEquip(id, r, up); };
      const finti = [['Yumi', [1, 1, 7, 1], [[eq('weapon', 45, 3, 5, 'bow'), 62000], [{ id: 'gemma_giada_1', n: 2, up: 0 }, 3100], [{ id: 'essenza_celeste', n: 6, up: 0 }, 6900], [eq('head', 40, 2, 3), 14500]]],
        ['Ren', [16, 6, 0, 3], [[eq('weapon', 50, 4, 2, 'scythe'), 148000], [{ id: 'minerale_ferro', n: 60, up: 0 }, 280], [{ id: 'pergamena_mutamento', n: 2, up: 0 }, 6200], [eq('body', 45, 3, 4), 71000]]],
        ['Aiko', null, [[{ id: 'sigillo_fabbro', n: 3, up: 0 }, 14800], [{ id: 'ginseng_g', n: 80, up: 0 }, 290], [eq('feet', 35, 2, 6), 21000]]]];
      finti.forEach(([n, st, l], k) => { if (!D.v.some((v) => v.s === -1 - k)) for (const [it, pr] of l) D.v.push({ id: D.prox++, s: -1 - k, n, st, it, p: pr, da: NOW() - k }); });
    } else if (a[0] === 'giorno') { this.mercatoScarto = (this.mercatoScarto || 0) + 1; this.giornoMercato(); }
    else if (a[0] === 'svuota') D.v = D.v.filter((v) => v.s > 0);
    else if (a[0] === 'venduto') { const C = this.cassaDi(p.ch.id); C.tael += 12400; this.notaCassa(C, { t: NOW(), k: 'venduto', c: 'Zucca di Ginseng', q: 40, p: 12400, a: 'Yumi' }); this.mercatoEntra(p); }
    else return this.sys(p, `In vendita ${D.v.length} cose. Oggi ci sono ${this.foresti().map((x) => FORESTIERI[x.id].nome).join(', ')}. Uso: /mercato prova | giorno | venduto | svuota`);
    this.vestiBanchi();
  },
};

export function installaMercato(World) { Object.assign(World.prototype, metodi); }

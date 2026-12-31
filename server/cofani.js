// La settimana del Sigillo: i tre cofani del Custode Yun e l'albo delle Prove. Metodi aggiunti a World (installaCofani in fondo a server/world.js).
// Nomi, testi e numeri stanno in shared/cofani.js; la nota in note/prove.md.
//
//   ch.cofani = { s, k, pronti }     s la settimana in corso · k i livelli delle Prove finite in tempo, dal più alto (al massimo sei)
//                                    pronti = { k, cosa } quello che si può aprire adesso: i sigilli di allora e i pezzi già tirati a sorte
//   db.data.albo = { sett, r, primi, ultimo }     r[prova] le cinque migliori della settimana { kl, t secondi, n nomi } · primi: chi porta il titolo
//
// Messaggi al client: { t: 'cofani', k, p, fine } quando cambia qualcosa (p: i sigilli dei cofani pronti, o null) · dentro `trial`: `cof` (statoCofani) e, per ogni
// Prova, `albo` · { t: 'cofano', q, got, s } quando uno si apre. Dal client: { t: 'trial', npc, a: 'cofano', p: 'ferro' | 'lacca' | 'giada' }.
import { ITEMS, PROVE, animePer } from '../shared/data.js';
import { settimana, fineSettimana, TITOLI } from '../shared/altolivello.js';
import { COFANI, ORDINE_COFANI, SIGILLI_MAX, valeCofano, dentroFerro, PIU_COFANO, RARITA_LACCA } from '../shared/cofani.js';
import { colNome } from './anime.js';
import { makeEquip } from './world.js';
import { entrano } from './sociale.js';

const NOW = () => Date.now();
const mmss = (s) => `${Math.floor(s / 60)}:${String(Math.round(s % 60)).padStart(2, '0')}`;
const elenco = (l) => (l.length < 2 ? l.join('') : `${l.slice(0, -1).join(', ')} e ${l[l.length - 1]}`);
const migliore = (a, b) => b.kl - a.kl || a.t - b.t;
const quota = (v) => v.t / ((PROVE[v.id] || {}).timeLimit || 1000);          // fra Prove diverse conta quanto tempo è avanzato, non i minuti

const metodi = {
  // ------------------------------------------------------------ i sigilli
  // Passato il lunedì, quello che si era sigillato si può aprire. Chi non è venuto a prenderlo se lo ritrova: lo sostituiscono solo sigilli nuovi.
  cofaniDi(p) {
    const s = settimana(NOW()), C = p.ch.cofani || (p.ch.cofani = { s, k: [], pronti: null });
    if (C.s !== s) {
      if (C.k.length) C.pronti = { k: C.k, cosa: {} };
      C.s = s; C.k = [];
    }
    return C;
  },

  // Una Prova finita in tempo mette un sigillo.
  cofaniProva(p, kl) {
    const C = this.cofaniDi(p), prima = C.k.length;
    C.k = [...C.k, kl].sort((a, b) => b - a).slice(0, SIGILLI_MAX);
    const n = C.k.length, aperto = n > prima && ORDINE_COFANI.find((id) => COFANI[id].n === n), manca = ORDINE_COFANI.find((id) => COFANI[id].n > n);
    this.mandaCofani(p, kl);
    if (aperto) this.sys(p, `Sigillo ${n} di ${SIGILLI_MAX}: lunedì, dal Custode Yun, il ${COFANI[aperto].nome} si apre.`);
    else if (manca) { const m = COFANI[manca].n - n; this.sys(p, `Sigillo ${n} di ${SIGILLI_MAX}: ${m === 1 ? 'ancora uno' : `ancora ${m}`} e si apre il ${COFANI[manca].nome}.`); }
    else this.sys(p, `Sigilli della settimana: ${C.k.map((v) => '+' + v).join(' ')}. Una Prova più alta della più bassa li migliora.`);
  },

  mandaCofani(p, nuovo = 0) {
    const C = this.cofaniDi(p);
    this.send(p, { t: 'cofani', k: C.k, p: C.pronti ? C.pronti.k : null, fine: Math.max(0, fineSettimana(C.s) - NOW()), ...(nuovo ? { nuovo } : {}) });
  },

  cofaniEntra(p) {
    this.mandaCofani(p);
    if (p.ch.cofani.pronti) this.sys(p, 'Il Custode Yun ha dei cofani per te. Ne aprirai uno solo.');
  },

  // ------------------------------------------------------------ che cosa c'è dentro
  // Si tira a sorte la prima volta che si guarda, e resta quello: tornare a guardare non cambia niente. La giada ne tiene una per Via, perché la Via si può cambiare.
  dentroCofani(p) {
    const P = this.cofaniDi(p).pronti;
    if (!P) return null;
    const out = {}, S = P.cosa || (P.cosa = {});
    const ferro = valeCofano(P.k, 'ferro'), lacca = valeCofano(P.k, 'lacca'), giada = valeCofano(P.k, 'giada');
    if (ferro) out.ferro = dentroFerro(ferro);
    if (lacca) out.lacca = S.lacca || (S.lacca = this.pezzoCofano(p, this.slotIndietro(p), RARITA_LACCA(lacca), PIU_COFANO.lacca(lacca)));
    if (giada) {
      const chiave = 'giada_' + (p.ch.via || '');
      out.giada = S[chiave] || (S[chiave] = this.pezzoCofano(p, 'weapon', 4, PIU_COFANO.giada(giada)));
    }
    return out;
  },
  // Un pezzo che si può indossare subito. Un'arma ha un'anima che non si possiede ancora, finché ce n'è una.
  pezzoCofano(p, slot, r, up) {
    const id = this.idPremioEquip(p, p.lvl - 1, slot);
    if (!id) return null;
    const s = makeEquip(id, r, up, p.ch.via);
    if (s.an) {
      const ho = new Set([...Object.values(p.ch.equip), ...p.ch.inv, ...(this.deposito(p) || [])].map((x) => x && x.an).filter(Boolean));
      const nuove = animePer(ITEMS[id].wt, p.ch.via).filter((a) => !ho.has(a));
      if (nuove.length) s.an = nuove[Math.floor(Math.random() * nuove.length)];
    }
    return s;
  },
  // Il pezzo d'armatura che si ha più indietro: livello, rarità e potenziamento insieme.
  slotIndietro(p) {
    const vale = (s) => (s && ITEMS[s.id] ? ITEMS[s.id].lvl + (s.r || 0) * 4 + (s.up || 0) * 2 : -1);
    return ['body', 'head', 'feet'].sort((a, b) => vale(p.ch.equip[a]) - vale(p.ch.equip[b]))[0];
  },

  // Quello che serve alla finestra di Yun.
  statoCofani(p) {
    const C = this.cofaniDi(p);
    return { k: C.k, fine: Math.max(0, fineSettimana(C.s) - NOW()), p: C.pronti ? C.pronti.k : null, dentro: this.dentroCofani(p) };
  },

  // Se ne apre uno; gli altri due si richiudono.
  apriCofano(p, npc, quale) {
    const F = Object.hasOwn(COFANI, quale) ? COFANI[quale] : null, C = this.cofaniDi(p);
    if (!F) return;
    if (!C.pronti) return this.err(p, 'Non ci sono cofani da aprire: si apriranno lunedì');
    const kl = valeCofano(C.pronti.k, quale);
    if (!kl) return this.err(p, `Il ${F.nome} vuole ${F.n} sigilli: ne avevi ${C.pronti.k.length}`);
    const D = this.dentroCofani(p)[quale], got = [], liberi = p.ch.inv.filter((s) => !s).length;
    let pezzo = null;
    if (quale === 'ferro') {
      // tutto insieme o niente (`entrano`, server/sociale.js). Contando le caselle oggetto per oggetto, più pile quasi piene «ci stavano» tutte grazie alla stessa casella
      // libera: il cofano si apriva, la prima se la prendeva e l'avanzo delle altre spariva.
      if (!entrano(p.ch.inv, D.oggetti.map(([id, n]) => ({ id, n })))) return this.err(p, `Fai posto nella borsa: il ${F.nome} non si apre finché non ci sta tutto`);
      for (const [id, n] of D.oggetti) { const resto = this.addItem(p, id, n); if (resto) this.spawnDrop(id, resto, p.x, p.z, p.id); got.push(`${ITEMS[id].name} x${n}`); }
      p.ch.tael += D.tael; got.push(`${D.tael.toLocaleString('it-IT')} tael`);
    } else {
      if (!D) return this.err(p, 'Questo cofano è vuoto. Yun allarga le braccia.');
      if (!liberi) return this.err(p, 'Inventario pieno');
      pezzo = D;
      this.addItem(p, D.id, 1, D.up, D);
      got.push(colNome(D) + (D.up ? ` +${D.up}` : ''));
      if (D.an) p.ch.sete = 0;                    // l'ha avuta: la sete si calma (server/anime.js)
    }
    C.pronti = null;
    p.selfDirty = true; p.invDirty = true;
    this.send(p, { t: 'cofano', q: quale, got, ...(pezzo ? { s: pezzo } : {}) });
    this.sys(p, `Custode Yun: ${F.detto}`);
    if (pezzo && pezzo.an) this.broadcast({ t: 'sys', m: `${p.name} ha aperto il ${F.nome}: ${colNome(pezzo)}!` });
    this.mandaCofani(p);
    if (npc) this.sendTrialInfo(p, npc.id);
  },

  // ------------------------------------------------------------ l'albo della settimana
  albo() { return this.db.data.albo || (this.db.data.albo = { sett: settimana(NOW()), r: {}, primi: [], ultimo: null }); },

  // Una Prova finita in tempo: di ogni compagnia resta solo la migliore.
  segnaAlbo(id, kl, secondi, nomi) {
    const A = this.albo(), prima = A.r[id] || [], n = [...nomi].sort(), v = { kl, t: Math.round(secondi), n };
    const mia = prima.find((x) => x.n.join() === n.join());
    if (!n.length || (mia && migliore(mia, v) <= 0)) return;
    A.r[id] = [...prima.filter((x) => x !== mia), v].sort(migliore).slice(0, 5);
    const scavalcata = A.r[id][0] === v && prima[0] && prima[0] !== mia;
    if (scavalcata) this.broadcast({ t: 'sys', m: `Albo della settimana, ${PROVE[id].name}: in testa ${elenco(n)} con un +${kl} in ${mmss(v.t)}.` });
  },
  primoAlbo(id) { return (this.albo().r[id] || [])[0] || null; },
  // Un personaggio eliminato esce dall'albo e perde il titolo: l'albo va per nome, e chi ne rifaceva uno con lo stesso nome se li ritrovava.
  alboDimentica(ch) {
    const A = this.albo();
    A.primi = (A.primi || []).filter((n) => n !== ch.name);
    for (const id of Object.keys(A.r)) A.r[id] = A.r[id].map((v) => (v.n.includes(ch.name) ? { ...v, n: v.n.filter((n) => n !== ch.name) } : v)).filter((v) => v.n.length);
  },

  // Il lunedì: la Prova più alta della settimana dà il titolo a chi l'ha finita, e i cofani si possono aprire.
  chiudiAlbo() {
    const A = this.albo(), prima = A.primi || [];
    const primo = Object.entries(A.r).filter(([, l]) => l.length).map(([id, l]) => ({ ...l[0], id })).sort((a, b) => b.kl - a.kl || quota(a) - quota(b))[0] || null;
    this.db.data.albo = { sett: settimana(NOW()), r: {}, primi: primo ? primo.n : [], ultimo: primo };
    for (const q of this.players) {
      const T = q.ch.titolo && TITOLI[q.ch.titolo], suo = primo && primo.n.includes(q.name);
      if (T && T.settimana && !this.titoliDi(q.ch).includes(q.ch.titolo)) q.ch.titolo = null;
      if (suo || prima.includes(q.name)) { q.vis++; this.touch(q); }
      if (suo) this.sys(q, `Il titolo «${TITOLI.sigillo_alto.nome}» è tuo per una settimana: lo si sceglie dalle Imprese ({imprese}).`);
      if (this.cofaniDi(q).pronti) this.cofaniEntra(q); else this.mandaCofani(q);
    }
    if (primo) this.broadcast({ t: 'notice', m: `Il Sigillo più alto della settimana: +${primo.kl} di ${elenco(primo.n)}, ${PROVE[primo.id].name}.` });
  },

  // ------------------------------------------------------------ comandi per le prove
  // /cofani                       a che punto si è
  // /cofani pronti [n] [livello]  come se la settimana scorsa si fossero finite n Prove a quel sigillo
  // /cofani sigillo [livello]     un sigillo in più in questa settimana       /cofani lunedi   passa la settimana (solo per i propri cofani)
  // /cofani albo prova livello secondi Nome,Nome      una riga nell'albo       /cofani albo chiudi     chiude l'albo e dà il titolo
  comandoCofani(p, a) {
    const num = (v, sennò, mn, mx) => Math.max(mn, Math.min(mx, parseInt(v, 10) || sennò)), C = this.cofaniDi(p);
    if (a[0] === 'pronti') {
      const n = num(a[1], 6, 1, SIGILLI_MAX), kl = num(a[2], 8, 2, 30);
      C.pronti = { k: Array(n).fill(kl), cosa: {} };
      this.cofaniEntra(p);
    } else if (a[0] === 'sigillo') this.cofaniProva(p, num(a[1], 5, 2, 30));
    else if (a[0] === 'lunedi' || a[0] === 'lunedì') {
      if (!C.k.length) return this.sys(p, 'Questa settimana non hai ancora sigilli: prima /cofani sigillo 6.');
      C.s--; this.cofaniDi(p); this.cofaniEntra(p);
    } else if (a[0] === 'albo') {
      if (a[1] === 'chiudi') return this.chiudiAlbo();
      if (Object.hasOwn(PROVE, a[1] || '')) this.segnaAlbo(a[1], num(a[2], 8, 2, 30), num(a[3], 400, 30, 3600), (a[4] || p.name).split(',').filter(Boolean));
      const r = this.albo().r;
      return this.sys(p, `Albo: ${Object.keys(r).map((id) => `${id} ${r[id].map((v) => `+${v.kl} ${mmss(v.t)} ${v.n.join(' ')}`).join(' · ')}`).join(' — ') || 'vuoto'}`);
    } else this.sys(p, `Sigilli di questa settimana: ${C.k.map((v) => '+' + v).join(' ') || 'nessuno'}. Cofani da aprire: ${C.pronti ? ORDINE_COFANI.filter((id) => valeCofano(C.pronti.k, id)).join(', ') : 'nessuno'}. Uso: /cofani pronti [quanti] [sigillo] | sigillo [n] | lunedi | albo`);
  },
};

export function installaCofani(World) { Object.assign(World.prototype, metodi); }

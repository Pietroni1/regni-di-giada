// I mestieri: impararli, raccogliere nel mondo, lavorare accanto al maestro, e quello che fanno le cose fatte a mano. Metodi aggiunti a World (installaMestieri in fondo a server/world.js).
// Nomi, ricette ed effetti in shared/mestieri.js, i posti in shared/nodi.js, il progetto in note/mestieri.md.
//
//   p.ch.mest  = { io: { erborista: punti, … }, nodi: { indice: quando torna }, gu gualdrappa (la tinta dell'armatura: server/guardaroba.js), sella: 10 }
//   p.ch.doni  = { effetto: quando finisce }      decotti, filo, fodere e talismani: restano uscendo dal gioco e cadendo
//
// Dal client { t: 'mest', npc, a: … }: info · impara k · dimentica k · raccogli i · lascia · fai id n x
// Al client: { t: 'mest', … } lo stato intero · { t: 'racc', i, ms } si comincia · { t: 'racno' } interrotto · { t: 'raccolto', i, l, p } · { t: 'mestfatto', id, l, s } un lavoro è finito
import { ITEMS, BUFFS, MOBS, NPC_ROLES, MESTIERI, MESTIERI_IDS, MESTIERE, RANGHI, rango, imparaRaccolta, imparaRicetta, NODI, NODI_TIPI, CUOI, cuoioDi, BESTIE, RICETTE, SCELTE, esceDa, MISURA, TALISMANI, LAMINA, INV_SIZE,
  expToNext, CLASSES } from '../shared/data.js';
import { nodi, rigoglioso } from '../shared/nodi.js';
import { entrano, inserisci } from './sociale.js';
import { equipAdatto } from './bottino.js';
import { nomeDi } from './anime.js';
import { makeEquip } from './world.js';

const NOW = () => Date.now();
const intero = (v) => (Number.isSafeInteger(v) ? v : NaN);
const giornoDi = (t) => Math.floor(t / 86400000);
const sua = (k) => Object.hasOwn(MESTIERI, k);

const metodi = {
  mestieriDi(p) { return p.ch.mest || (p.ch.mest = { io: {}, nodi: {} }); },
  // Il rango in un mestiere: 0 = non lo sa fare.
  rangoDi(p, k) { const m = p.ch.mest; return m && Object.hasOwn(m.io, k) ? rango(m.io[k]) : 0; },
  mestiereNodo(tipo) { return MESTIERI_IDS.find((k) => MESTIERI[k].raccoglie === NODI_TIPI[tipo]); },

  mestieriEntra(p) {
    const t = NOW(), M = p.ch.mest, D = p.ch.doni;
    if (M) for (const i of Object.keys(M.nodi)) if (!(M.nodi[i] > t)) delete M.nodi[i];
    this.rimettiDoni(p);
    if (D && Object.keys(D).length) this.conPiuVita(p);
    this.mandaMestieri(p);
  },
  // Decotti, filo, fodere, talismani: gli effetti si rimettono da capo da quando finiscono (entrando, e rialzandosi).
  rimettiDoni(p) {
    const t = NOW(), D = p.ch.doni;
    if (!D) return;
    for (const id of Object.keys(D)) {
      const def = BUFFS[id];
      if (!def || !def.posto || !(D[id] > t + 1000)) { delete D[id]; continue; }
      const stats = {};
      for (const k in def.stats || {}) stats[k] = def.stats[k][0];
      p.buffs = p.buffs.filter((b) => b.id !== id);
      p.buffs.push({ id, stats, until: D[id] });
    }
  },
  mettiDono(p, id) {
    const D = p.ch.doni || (p.ch.doni = {}), posto = BUFFS[id].posto;
    for (const k of Object.keys(D)) if (BUFFS[k] && BUFFS[k].posto === posto) { delete D[k]; p.buffs = p.buffs.filter((b) => b.id !== k); }
    D[id] = NOW() + BUFFS[id].dur * 1000;
    this.rimettiDoni(p); this.conPiuVita(p); p.selfDirty = true;
    this.fx(p, { k: 'dono', s: p.id, b: id });
  },
  // Un effetto che allarga la vita dà anche quella in più: sennò a bere la Tartaruga ci si ritrovava feriti.
  conPiuVita(p) { const era = p.maxHp; this.recalc(p); if (p.maxHp > era && p.hp > 0 && !p.dead) { p.hp += p.maxHp - era; this.touch(p); } },
  levaDono(p, id) { if (p.ch.doni) delete p.ch.doni[id]; p.buffs = p.buffs.filter((b) => b.id !== id); this.recalc(p); p.selfDirty = true; },

  // Lo stato di un personaggio. `npc`: gli si è parlato (il maestro), e il client può offrire di imparare.
  mandaMestieri(p, npc = 0) {
    const t = NOW(), M = p.ch.mest || { io: {}, nodi: {} };
    this.send(p, { t: 'mest', io: M.io, nodi: Object.fromEntries(Object.entries(M.nodi).filter(([, v]) => v > t).map(([k, v]) => [k, v - t])), g: giornoDi(t) + (this.mestieriScarto || 0), sella: M.sella || 0, ...(npc ? { npc } : {}) });
  },
  maestroVicino(p, k) {
    const ruolo = MESTIERI[k].maestro;
    for (const e of this.ents.values()) if (e.kind === 'npc' && e.role === ruolo && Math.hypot(e.x - p.x, e.z - p.z) <= MESTIERE.vicino) return e;
    return null;
  },

  onMestiere(p, m) {
    if (p.dead && m.a !== 'info') return;
    switch (m.a) {
      case 'info': return this.mandaMestieri(p);
      case 'impara': return this.imparaMestiere(p, String(m.k || ''));
      case 'dimentica': {
        const M = this.mestieriDi(p);
        if (!sua(m.k) || !Object.hasOwn(M.io, m.k)) return;
        delete M.io[m.k]; p.selfDirty = true; this.salvaPresto();
        this.sys(p, `Non sei più ${MESTIERI[m.k].nome}. Quello che sapevi se n'è andato con lui.`);
        return this.mandaMestieri(p);
      }
      case 'raccogli': return this.cominciaRaccolta(p, intero(m.i));
      case 'lascia': return this.lasciaRaccolta(p);
      case 'fai': return this.lavora(p, String(m.id || ''), intero(m.n), typeof m.x === 'string' ? m.x : '');
    }
  },
  imparaMestiere(p, k, gratis = false) {
    if (!sua(k)) return;
    const M = this.mestieriDi(p);
    if (Object.hasOwn(M.io, k)) return this.err(p, `Sei già ${MESTIERI[k].nome}`);
    if (Object.keys(M.io).length >= MESTIERE.quanti) return this.err(p, `Più di ${MESTIERE.quanti === 2 ? 'due' : MESTIERE.quanti} mestieri non ci stanno in due mani: prima dimenticane uno`);
    if (!gratis) {
      if (p.lvl < MESTIERE.liv) return this.err(p, `Serve il livello ${MESTIERE.liv}`);
      const e = this.maestroVicino(p, k);
      if (!e) return this.err(p, `Lo insegna ${NPC_ROLES[MESTIERI[k].maestro].name}: vai a parlarci`);
      if (p.ch.tael < MESTIERE.impara) return this.err(p, 'Tael insufficienti');
      p.ch.tael -= MESTIERE.impara;
    }
    M.io[k] = 0; p.selfDirty = true; this.salvaPresto();
    this.send(p, { t: 'mestfatto', k: 'imparato', m: k });
    this.mandaMestieri(p);
  },
  // Punti in un mestiere; se si sale di rango lo si dice.
  imparaPunti(p, k, n) {
    const M = this.mestieriDi(p);
    if (!(n > 0) || !Object.hasOwn(M.io, k)) return 0;
    const era = rango(M.io[k]); M.io[k] += n;
    const ora = rango(M.io[k]);
    if (ora > era) this.send(p, { t: 'mestfatto', k: 'rango', m: k, r: ora });
    return n;
  },

  // ------------------------------------------------------------ raccogliere
  cominciaRaccolta(p, i) {
    const n = nodi()[i];
    if (!n || p.racc) return;
    const k = this.mestiereNodo(n[0]), r = this.rangoDi(p, k), t = NOW(), nome = NODI[NODI_TIPI[n[0]]][n[1]][0];
    if (!r) return this.err(p, `Serve il mestiere di ${MESTIERI[k].nome}: lo insegna ${NPC_ROLES[MESTIERI[k].maestro].name}`);
    if (r < n[1] + 1) return this.err(p, `${nome}: serve un ${RANGHI[n[1]][0]}`);
    if (Math.hypot(n[2] - p.x, n[3] - p.z) > MESTIERE.raggio) return this.err(p, 'Sei troppo lontano');
    if ((this.mestieriDi(p).nodi[i] || 0) > t) return;
    if (p.casting || p.inst) return;          // (chi gioca ha `casting`; `cast` è dei mostri, e qui non fermava niente)
    if (p.mounted) { p.mounted = false; this.recalc(p); p.vis++; this.touch(p); }
    p.racc = { i, at: t + MESTIERE.gesto, x: p.x, z: p.z, hp: p.hp, gcd: p.gcdUntil };
    (this.raccolgono || (this.raccolgono = new Set())).add(p);
    this.send(p, { t: 'racc', i, ms: MESTIERE.gesto });
    this.fx(p, { k: 'racc', s: p.id, i, ms: MESTIERE.gesto });
  },
  lasciaRaccolta(p) {
    if (!p.racc) return;
    p.racc = null; if (this.raccolgono) this.raccolgono.delete(p);
    this.send(p, { t: 'racno' });
  },
  mestieriPng(p, n) { if (MESTIERI_IDS.some((k) => MESTIERI[k].maestro === n.role)) this.mandaMestieri(p, n.id); },
  tickMestieri(t) {
    // chi è caduto e si rialza ritrova decotti, filo e fodere (cadendo gli effetti si tolgono tutti)
    if (t - (this._doniT || 0) >= 1000) {
      this._doniT = t;
      for (const p of this.players) if (!p.dead && p.ch.doni) for (const id of Object.keys(p.ch.doni)) if (!p.buffs.some((b) => b.id === id)) { this.rimettiDoni(p); this.recalc(p); p.selfDirty = true; break; }
    }
    if (this.raccolgono && this.raccolgono.size) {
      for (const p of [...this.raccolgono]) {
        const R = p.racc;
        if (!R || !p.online) { this.raccolgono.delete(p); if (p) p.racc = null; continue; }
        // ci si è mossi, si è cominciata una tecnica (un lancio, o una che parte subito: il tempo globale è andato avanti) o qualcuno ha colpito: si lascia lì
        if (p.dead || p.casting || p.gcdUntil > R.gcd || p.hp < R.hp || Math.hypot(p.x - R.x, p.z - R.z) > 0.9) { this.lasciaRaccolta(p); continue; }
        if (t >= R.at) { p.racc = null; this.raccolgono.delete(p); this.raccolto(p, R.i, t); }
      }
    }
    if (this.calderoni && this.calderoni.length && this.calderoni[0].until <= t) { const c = this.calderoni.shift(); this.remove(c.e); }
  },
  raccolto(p, i, t = NOW()) {
    const n = nodi()[i], k = this.mestiereNodo(n[0]), r = this.rangoDi(p, k), M = this.mestieriDi(p);
    if (!r) return;
    const ricco = rigoglioso(i, giornoDi(t) + (this.mestieriScarto || 0)), id = NODI[NODI_TIPI[n[0]]][n[1]][1];
    const q = (2 + (r > n[1] + 1 ? 1 : 0) + (Math.random() < 0.35 ? 1 : 0)) * (ricco ? 3 : 1);
    M.nodi[i] = t + MESTIERE.torna;
    const resto = this.addItem(p, id, q);
    if (resto) this.spawnDrop(id, resto, p.x, p.z, p.id);
    const punti = this.imparaPunti(p, k, imparaRaccolta(n[1], r) * (ricco ? 2 : 1));
    this.gainExp(p, Math.max(1, Math.round(expToNext(p.lvl) * 0.0015 * (ricco ? 2 : 1))));
    this.casataFatto([p], 0, { raccolta: q });          // un impegno della casata (server/casata.js)
    p.selfDirty = true;
    this.send(p, { t: 'raccolto', i, l: [[id, q]], p: punti, m: k, tot: M.io[k], ms: MESTIERE.torna, ...(ricco ? { ricco: 1 } : {}) });
    this.fx(p, { k: 'raccolto', s: p.id, i });
  },
  // Una bestia abbattuta lascia il cuoio a ogni Conciatore che c'era.
  cuoioMorte(m, chi) {
    if (!m.d || m.d.stone || m.d.dummy || !BESTIE.includes(m.d.model)) return;
    for (const p of chi) {
      const r = this.rangoDi(p, 'conciatore'), f = cuoioDi(m.d.lvl);
      if (!r || r < f + 1) continue;
      const forte = m.postMax ? 2 : 1;
      if (Math.random() > MESTIERE.cuoio * forte) continue;
      const q = forte + (r > f + 1 && Math.random() < 0.5 ? 1 : 0), id = CUOI[f][1];
      if (this.addItem(p, id, q) >= q) continue;
      this.casataFatto([p], 0, { raccolta: q });
      const punti = Math.random() < 0.4 ? this.imparaPunti(p, 'conciatore', imparaRaccolta(f, r)) : 0;
      this.send(p, { t: 'raccolto', i: -1, l: [[id, q]], p: punti, m: 'conciatore', tot: this.mestieriDi(p).io.conciatore });
    }
  },

  // ------------------------------------------------------------ lavorare
  lavora(p, id, n, x) {
    const R = Object.hasOwn(RICETTE, id) ? RICETTE[id] : null;
    if (!R) return;
    const r = this.rangoDi(p, R.m), chi = NPC_ROLES[MESTIERI[R.m].maestro].name;
    if (!r) return this.err(p, `Serve il mestiere di ${MESTIERI[R.m].nome}`);
    if (r < R.r) return this.err(p, `Serve essere ${RANGHI[R.r - 1][0]}`);
    if (!this.maestroVicino(p, R.m)) return this.err(p, `Si lavora accanto a ${chi}, in un villaggio qualunque`);
    if (R.scelta && !SCELTE[R.scelta].includes(x)) return this.err(p, 'Prima scegli quale');
    n = Math.min(R.misura ? 1 : 20, Math.max(1, n || 1));
    for (const [o, q] of R.ing) n = Math.min(n, Math.floor(this.countItem(p, o) / q));
    if (!(n > 0)) { const manca = R.ing.find(([o, q]) => this.countItem(p, o) < q); return this.err(p, `Ti serve ${ITEMS[manca[0]].name} ×${manca[1]}`); }
    if (R.tael) n = Math.min(n, Math.floor(p.ch.tael / R.tael));
    if (!(n > 0)) return this.err(p, 'Tael insufficienti');
    let it;
    if (R.misura) it = this.pezzoSuMisura(p, R, x, r);
    else { const [o, q] = esceDa(id, x); it = { id: o, n: q * n, up: 0 }; }
    if (!it) return this.err(p, 'Stavolta non è venuto niente di buono');
    // si prova prima su una copia: i materiali liberano caselle, ma se non basta non si tocca niente
    const prova = { inv: p.ch.inv.map((s) => (s ? { ...s } : null)) };
    for (const [o, q] of R.ing) { let k = q * n; for (let i = 0; i < INV_SIZE && k > 0; i++) { const s = prova.inv[i]; if (s && s.id === o) { const m = Math.min(k, s.n); s.n -= m; k -= m; if (s.n <= 0) prova.inv[i] = null; } } }
    if (!entrano(prova.inv, [it])) return this.err(p, 'Inventario pieno');
    for (const [o, q] of R.ing) this.takeItem(p, o, q * n);
    p.ch.tael -= (R.tael || 0) * n;
    inserisci(p.ch.inv, it);
    p.invDirty = p.selfDirty = true;
    const punti = this.imparaPunti(p, R.m, imparaRicetta(R.r, r) * (R.misura ? 3 : Math.min(n, 5)));
    this.send(p, { t: 'mestfatto', k: 'fatto', id, q: it.n, c: nomeDi(it), s: { ...it, n: 1 }, p: punti });
    if (R.misura && it.r >= 4) this.broadcast({ t: 'sys', m: `${p.name} ha fatto con le sue mani ${nomeDi(it)}!` });
    this.mandaMestieri(p); this.salvaPresto();
  },
  // Un'arma o un pezzo d'armatura firmato: mai meno di raro, e più si è bravi più è facile che sia meglio.
  pezzoSuMisura(p, R, x, r) {
    const liv = Math.min(R.fino, Math.max(p.lvl, 1)), cls = R.misura === 'arma' ? Object.keys(CLASSES).find((c) => CLASSES[c].weapons.includes(x)) || p.cls : p.cls;
    const id = equipAdatto(liv, { cls, wt: R.misura === 'arma' ? x : null, slot: R.misura === 'arma' ? 'weapon' : x, esatto: true, classe: true });
    if (!id) return null;
    let c = Math.random() * 100, q = 2;
    for (const [i, v] of MISURA[r].entries()) { if (c < v) { q = i; break; } c -= v; }
    return { ...makeEquip(id, Math.max(2, q)), mk: p.name, nv: 1 };          // `nv`: al mercante vale poco (MERCATO.poco), fra giocatori quanto si vuole
  },

  // ------------------------------------------------------------ usare le cose fatte a mano
  // Dalla borsa (tipo `dono`): vero se se n'è occupato.
  usaDono(p, i) {
    const s = p.ch.inv[i], it = s && ITEMS[s.id];
    if (!it || it.type !== 'dono') return false;
    const M = this.mestieriDi(p);
    if (it.buff) this.mettiDono(p, it.buff);
    else if (it.tinta) { if (!this.tingi(p, it.tinta)) return this.err(p, 'È già di quel colore'), true; this.cambiaAspetto(p); this.sys(p, `I drappi della tua armatura sono ora color ${it.name.replace('Tinta ', '')}. La tinta resta nel tuo guardaroba: si può mettere dove si vuole.`); }
    else if (it.gualdrappa) {
      if (!p.ch.horse) return this.err(p, 'Prima ti serve un destriero'), true;
      if (M.gu === it.gualdrappa) return this.err(p, 'Ce l\'ha già addosso'), true;
      M.gu = it.gualdrappa; this.cambiaAspetto(p); this.sys(p, 'Il tuo destriero ha una gualdrappa nuova.');
    } else if (it.sella) {
      if (!p.ch.horse) return this.err(p, 'Prima ti serve un destriero'), true;
      if (M.sella) return this.err(p, 'Il tuo destriero la porta già'), true;
      M.sella = it.sella; this.recalc(p); this.sys(p, `La sella è stretta: il tuo destriero corre il ${it.sella}% più veloce, per sempre.`);
    } else if (it.posa) { if (!this.posaCalderone(p)) return true; }
    else return true;
    s.n--; if (s.n <= 0) p.ch.inv[i] = null;
    p.invDirty = p.selfDirty = true; this.salvaPresto();
    return true;
  },
  cambiaAspetto(p) { p.vis++; this.touch(p); this.send(p, { t: 'tinto', tn: this.tintaDi(p.ch), gu: this.mestieriDi(p).gu || null }); },
  posaCalderone(p) {
    if (this.inArena(p)) { this.err(p, 'Non nell\'Arena'); return false; }
    if (NOW() - (p.lastCombat || 0) < 4000) { this.err(p, 'Non mentre combatti'); return false; }
    const e = this.add({ kind: 'npc', role: 'calderone', kingdom: p.kingdom, name: 'Calderone della Festa', x: p.x + Math.sin(p.r || 0) * 1.6, z: p.z + Math.cos(p.r || 0) * 1.6, r: p.r || 0, inst: p.inst || 0, daChi: p.name, da: NOW() });
    (this.calderoni || (this.calderoni = [])).push({ e, until: NOW() + TALISMANI.calderone.ms });
    this.calderoni.sort((a, b) => a.until - b.until);
    this.fx(p, { k: 'calderone', s: p.id, x: e.x, z: e.z });
    for (const q of this.players) if (q !== p && !q.dead && Math.hypot(q.x - p.x, q.z - p.z) < 40) this.sys(q, `${p.name} ha messo su un calderone: chi vuole ne beva.`);
    return true;
  },
  beviCalderone(p, e) { this.mettiDono(p, 'festa'); this.sys(p, `Bevi dal calderone di ${e.daChi}. Per un'ora la forza della Tigre e il guscio della Tartaruga.`); },

  // Il Talismano della Carta Bruciata: sotto un quarto della vita. Si chiama dopo ogni danno a chi gioca.
  cartaBrucia(p) {
    if (p.hp <= 0 || p.dead || p.hp > p.maxHp * TALISMANI.carta.sotto / 100 || !(p.ch.doni && p.ch.doni.carta_bruciata)) return;
    if (!p.buffs.some((b) => b.id === 'carta_bruciata')) return;
    this.levaDono(p, 'carta_bruciata');
    p.shield = Math.max(p.shieldUntil > NOW() ? p.shield : 0, Math.round(p.maxHp * TALISMANI.carta.scudo / 100)); p.shieldUntil = NOW() + TALISMANI.carta.ms;
    this.fx(p, { k: 'carta', s: p.id });
  },
  // Il Talismano del Secondo Respiro: vero se resta in piedi.
  secondoRespiro(p) {
    if (!(p.ch.doni && p.ch.doni.secondo_respiro) || !p.buffs.some((b) => b.id === 'secondo_respiro') || this.inArena(p)) return false;
    this.levaDono(p, 'secondo_respiro');
    p.hp = Math.max(1, Math.round(p.maxHp * TALISMANI.respiro.vita / 100)); p.salvoFino = NOW() + 1500; p.resDirty = p.selfDirty = true; this.touch(p);
    this.fx(p, { k: 'respiro', s: p.id });
    this.send(p, { t: 'notice', m: 'Il talismano si fa cenere, e tu respiri ancora.' });
    return true;
  },
  // Dal fabbro: una lamina, sei punti in più. Si consuma comunque.
  laminaTempra(p, vuole) { if (!vuole || this.countItem(p, 'lamina_tempra') < 1) return 0; this.takeItem(p, 'lamina_tempra', 1); return LAMINA; },
  gualdrappaDi(ch) { return ch.mest && ch.mest.gu || null; },

  // ------------------------------------------------------------ comandi per le prove
  // /mestiere impara k · dimentica k · punti k n · roba [n] (tutti i materiali) · dono id [n] · nodo [tipo fascia] (ci porta) · tutto (un nodo dopo l'altro tornano) · calderone
  comandoMestiere(p, a) {
    const M = this.mestieriDi(p);
    switch (a[0]) {
      case 'impara': if (!sua(a[1])) break; if (Object.keys(M.io).length >= MESTIERE.quanti && !Object.hasOwn(M.io, a[1])) delete M.io[Object.keys(M.io)[0]]; this.imparaMestiere(p, a[1], true); return;
      case 'dimentica': return this.onMestiere(p, { a: 'dimentica', k: a[1] });
      case 'punti': if (!sua(a[1])) break; if (!Object.hasOwn(M.io, a[1])) this.comandoMestiere(p, ['impara', a[1]]); this.imparaPunti(p, a[1], parseInt(a[2], 10) || 100); return this.mandaMestieri(p);
      case 'roba': { const n = parseInt(a[1], 10) || 20; for (const id of new Set(Object.values(RICETTE).filter((R) => !Object.keys(M.io).length || Object.hasOwn(M.io, R.m)).flatMap((R) => R.ing.map((x) => x[0])))) this.addItem(p, id, n); return; }
      case 'dono': if (!ITEMS[a[1]] || ITEMS[a[1]].type !== 'dono') break; this.addItem(p, a[1], parseInt(a[2], 10) || 1); return;
      case 'nodo': {
        const t = ['erbe', 'vene', 'cristalli'].indexOf(a[1]), f = a[2] ? parseInt(a[2], 10) - 1 : -1, tipi = t >= 0 ? [t] : NODI_TIPI.map((_, i) => i).filter((i) => this.rangoDi(p, this.mestiereNodo(i)));
        let m = null, d = 1e9;
        nodi().forEach((n, i) => { const q = Math.hypot(n[2] - p.x, n[3] - p.z); if (tipi.length && !tipi.includes(n[0]) || f >= 0 && n[1] !== f || (M.nodi[i] || 0) > NOW() || q < 6 || (q >= d)) return; m = n; d = q; });
        if (!m) return this.sys(p, 'Nessun nodo così.');
        p.r = Math.PI; return this.teleport(p, m[2], m[3] + 2.4);
      }
      case 'tutto': M.nodi = {}; return this.mandaMestieri(p);
      case 'domani': this.mestieriScarto = (this.mestieriScarto || 0) + 1; return this.mandaMestieri(p);
      case 'calderone': this.posaCalderone(p); return;
    }
    this.sys(p, `${Object.entries(M.io).map(([k, v]) => `${MESTIERI[k].nome}: ${RANGHI[rango(v) - 1][0]}, ${v} punti`).join(' · ') || 'Nessun mestiere'}. Uso: /mestiere impara ${MESTIERI_IDS.join('|')} · punti k n · roba n · dono id n · nodo [erbe|vene|cristalli] [1-3] · tutto · calderone`);
  },
};

export function installaMestieri(World) { Object.assign(World.prototype, metodi); }
void MOBS;

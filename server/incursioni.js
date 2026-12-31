// Le incursioni: Omote, Nanashi, Kotoba e Tegata si combattono (da 1 a 10 giocatori). Metodi aggiunti a World (installaIncursioni in fondo a server/world.js), come server/prove.js.
// Dati, numeri e testi in shared/incursioni.js; il progetto in note/incursioni.md.
//
//  · si firma dalla Viandante Lu (`inc` dal client: apri, firma, ritira, via); chi ha firmato entra in un'istanza come quelle delle Prove (`inst`), con in più `inst.inc`;
//  · un colosso non si sposta: ha un giro di MOSSE per ogni fase, sempre nello stesso ordine, una alla volta; ognuna si annuncia (forme a terra, parole, gesti) e poi colpisce;
//  · chi cade lascia un pegno: abbatterlo lo rimette in piedi. Cadono tutti: il re garante risponde, finché ha parole; poi lo scontro ricomincia da capo, nella stessa arena;
//  · tutto ciò che è a tempo passa da `fraInc`: una sconfitta cambia `epoca` e quello che era in volo si perde;
//  · Tegata, l'ultimo, ha le sue mosse e la sua domanda in server/finale.js; qui c'è quello che ha in comune con gli altri.
//
// Messaggi al client: { t: 'inc', k: … }: registro (la finestra della firma), zona, raggi, luce, parola, faccia, sguardo, spinta, filo, nomi, legge, batti, gesto, fase, pulisci, bordo, stato, vinta.
// Le coordinate delle forme sono quelle dell'arena (il client ci aggiunge l'origine). Lo stato generale è il messaggio `boss` di server/altolivello.js.
import { MOBS, ITEMS, RARITIES, GEM_TYPES, TITOLI, ONORI, expToNext } from '../shared/data.js';
import { componiPianta, grafoStanze } from '../shared/prove.js';
import { INCURSIONI, SANGUE, PAROLE, NOMI_PRESI, PREMI_INCURSIONE, LIV_INCURSIONE, MAX_INCURSIONE, RAGGIO_FIRMA, scalaIncursione, dentroForma } from '../shared/incursioni.js';
import { rollRarity } from './world.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10, r2 = (v) => Math.round(v * 100) / 100;
const caso = (a, b) => a + Math.random() * (b - a);
const scegli = (l) => l[Math.floor(Math.random() * l.length)];
const mescola = (l) => { const o = [...l]; for (let i = o.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [o[i], o[j]] = [o[j], o[i]]; } return o; };
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const TOLLERA = 0.35;               // metri di grazia ai bordi: la posizione che il server ha è sempre un po' vecchia
const RESPIRO = [2600, 2000, 1500]; // fra una mossa e l'altra, fase per fase
const RESPIRO_TEGATA = [1900, 1500, 1200, 900, 1300];         // nell'ultimo atto, fra una mossa e l'altra, c'è già la bocca

// Il giro delle mosse, fase per fase (metodi `m_…` qui sotto). La prima di ogni fase nuova è la sua novità.
const GIRI = {
  omote: [
    ['hannya', 'artigli', 'okina', 'ventaglio', 'tengu', 'vento', 'fanciulla', 'sguardo'],
    ['fili', 'hannya', 'artigli', 'okina', 'ventaglio', 'fili', 'tengu', 'vento', 'fanciulla', 'sguardo'],
    ['faccia', 'hannya', 'artigli', 'sguardo', 'okina', 'ventaglio', 'faccia', 'tengu', 'vento', 'fili'],
  ],
  nanashi: [
    ['appello', 'rotoli', 'pennellata', 'appello', 'pennellata'],
    ['registro', 'appello', 'rotoli', 'anime', 'pennellata'],
    ['inchino', 'appello', 'registro', 'pennellata', 'rotoli', 'anime'],
  ],
  kotoba: [
    ['parola', 'mano', 'rintocco', 'parola', 'mano'],
    ['bocche', 'parola', 'rintocco', 'eclissi', 'mano', 'parola'],
    ['parola', 'macerie', 'rintocco', 'parola', 'eclissi', 'mano', 'bocche'],
  ],
  tegata: [
    ['impronte', 'fendente', 'timbri', 'impronte', 'incasso', 'conta'],
    ['conta', 'falciata', 'impronte', 'firme', 'piega', 'fendente', 'impronte', 'incasso', 'timbri'],
    ['doppi', 'suprema', 'falciata', 'impronte', 'timbri', 'conta', 'fendente', 'impronte', 'incasso', 'piega', 'firme'],
    ['mille', 'suprema', 'doppi', 'impronte', 'fendente', 'conta', 'mille', 'falciata', 'impronte', 'incasso', 'piega'],
    ['impronte', 'fendente', 'impronte', 'mille', 'incasso'],          // niente sigilli né pagine: il respiro trascina, e ci si finirebbe sotto senza colpa
  ],
};

// Con la Firma di Sangue: le stesse mosse, più quelle nuove, e una quarta fase.
const GIRI_SANGUE = {
  omote: [
    ['hannya', 'artigli', 'okina', 'ventaglio', 'canovaccio', 'tengu', 'vento', 'fanciulla', 'sguardo', 'canovaccio'],
    ['fili', 'hannya', 'artigli', 'canovaccio', 'okina', 'ventaglio', 'fili', 'tengu', 'vento', 'canovaccio'],
    ['faccia', 'canovaccio', 'artigli', 'sguardo', 'fili', 'ventaglio', 'faccia', 'canovaccio', 'vento'],
    ['duetto', 'canovaccio', 'fili', 'artigli', 'duetto', 'faccia', 'vento', 'canovaccio'],
  ],
  nanashi: [
    ['appello', 'righe', 'rotoli', 'pennellata', 'righe', 'appello'],
    ['registro', 'righe', 'appello', 'rotoli', 'anime', 'pennellata', 'righe'],
    ['inchino', 'righe', 'registro', 'pennellata', 'rotoli', 'anime', 'righe'],
    ['righe', 'inchino', 'rotoli', 'registro', 'pennellata', 'righe', 'anime'],
  ],
  kotoba: [
    ['parola', 'mano', 'ordini', 'rintocco', 'mano', 'ordini'],
    ['bocche', 'ordini', 'rintocco', 'eclissi', 'mano', 'ordini'],
    ['parola', 'macerie', 'ordini', 'rintocco', 'eclissi', 'mano', 'bocche', 'ordini'],
    ['campane', 'ordini', 'macerie', 'campane', 'eclissi', 'ordini', 'bocche'],
  ],
};
// Il canovaccio di Omote: [maschera, nome, mossa, quanto dura recitata a memoria]
const COPIONE = [[1, 'Hannya', 'artigli', 3100], [0, 'Okina', 'ventaglio', 3100], [2, 'La fanciulla', 'sguardo', 2100], [3, 'Tengu', 'vento', 2900]];

const metodi = {
  // ------------------------------------------------------------ la firma
  onIncursione(p, msg) {
    const npc = this.nearNpc(p, msg.npc, ['guida', 'scrivano']);
    if (msg.a === 'esci') return p.inst ? this.leaveTrial(p) : undefined;
    if (msg.a === 'rispondi') return this.rispondiTegata(p, String(msg.v || ''));          // server/finale.js
    if (!npc || p.inst) return;
    if (!this.registri) this.registri = new Map();
    let R = this.registri.get(npc.id);
    if (R) for (const id of [...R.firme]) { const q = this.ents.get(id); if (!q || !q.online || q.inst || dist(q, npc) > RAGGIO_FIRMA + 10) R.firme.delete(id); }
    if (R && !R.firme.size) { this.registri.delete(npc.id); R = null; }
    if (msg.a === 'firma') {
      const I = Object.hasOwn(INCURSIONI, String(msg.id)) ? INCURSIONI[msg.id] : null;
      if (!I) return;
      if (p.lvl < I.liv) return this.err(p, `Per firmare serve il livello ${I.liv}`);
      if (R && R.id !== I.id && R.firme.size > (R.firme.has(p.id) ? 1 : 0)) return this.err(p, `Il Registro è aperto alla pagina di ${INCURSIONI[R.id].chi}: aspetta che si chiuda`);
      const sangue = !!msg.s, solo = R && R.firme.size === 1 && R.firme.has(p.id);          // come si firma lo decide chi apre la pagina; gli altri firmano allo stesso modo
      if (!R || R.id !== I.id || (solo && R.sangue !== sangue)) {
        if (I.chiede && !this.paginaAperta(p, I)) return this.err(p, 'Quella pagina la apre solo chi ha firmato contro tutti e tre, e ha vinto');
        if (sangue && !I.sangue) return;
        if (sangue && !((p.ch.incursioni || {})[I.id] || {}).n) return this.err(p, `Col sangue firma solo chi ha già chiuso il conto con ${I.chi} una volta`);
        this.registri.set(npc.id, R = { id: I.id, sangue, firme: new Set(), da: NOW() });
      }
      if (R.firme.size >= MAX_INCURSIONE && !R.firme.has(p.id)) return this.err(p, `Le righe sono ${MAX_INCURSIONE}, e sono finite`);
      const nuova = !R.firme.has(p.id);
      R.firme.add(p.id);
      if (nuova && R.firme.size === 1) for (const q of this.players) if (q !== p && !q.inst && q.lvl >= I.liv && dist(q, npc) < RAGGIO_FIRMA) this.sys(q, `${p.name} ha firmato${R.sangue ? ' col sangue' : ''} contro ${I.chi}. Chi vuole andare con lui firmi dalla ${npc.name}.`);
    } else if (msg.a === 'ritira') {
      if (R) { R.firme.delete(p.id); if (!R.firme.size) { this.registri.delete(npc.id); R = null; } }
    } else if (msg.a === 'via') {
      if (!R || [...R.firme][0] !== p.id) return this.err(p, 'Decide chi ha firmato per primo');
      const chi = [...R.firme].map(id => this.ents.get(id)).filter(q => q && q.online && !q.dead && !q.inst && dist(q, npc) < RAGGIO_FIRMA);
      this.registri.delete(npc.id);
      return this.avviaIncursione(R.id, chi, R.sangue);
    }
    for (const q of this.players) if (q === p || (q.registroDa === npc.id && dist(q, npc) < RAGGIO_FIRMA)) this.mandaRegistro(q, npc);
  },

  /** L'ultima pagina la apre chi ha già battuto quei tre (con l'inchiostro o col sangue). */
  paginaAperta(p, I) { const v = p.ch.incursioni || {}; return I.chiede.every((id) => v[id] && (v[id].n || 0) + (v[id].sn || 0) > 0); },
  mandaRegistro(p, npc) {
    const R = this.registri && this.registri.get(npc.id), oggi = Math.floor(NOW() / 86400000), v = p.ch.incursioni || {};
    p.registroDa = npc.id;
    this.send(p, {
      t: 'inc', k: 'registro', npc: npc.id, liv: LIV_INCURSIONE, max: MAX_INCURSIONE, aperta: R ? R.id : '', sangue: R && R.sangue ? 1 : 0, mia: R && R.firme.has(p.id) ? 1 : 0, capo: R && [...R.firme][0] === p.id ? 1 : 0,
      quarta: this.paginaAperta(p, INCURSIONI.tegata) ? 2 : (R && R.id === 'tegata') || INCURSIONI.tegata.chiede.some((id) => v[id]) ? 1 : 0,          // la pagina di Tegata: 0 non si vede, 1 si legge, 2 si può aprire
      firme: R ? [...R.firme].map(id => this.ents.get(id)).filter(Boolean).map(q => ({ n: q.name, cls: q.cls, lvl: q.lvl })) : [],
      fatte: Object.fromEntries(Object.keys(INCURSIONI).map(id => [id, v[id] ? { n: v[id].n, tempo: v[id].tempo, oggi: v[id].giorno === oggi ? 1 : 0, sn: v[id].sn || 0, stempo: v[id].stempo || 0, soggi: v[id].sgiorno === oggi ? 1 : 0 } : { n: 0, tempo: 0, oggi: 0, sn: 0, stempo: 0, soggi: 0 }])),
    });
  },

  // /incursione omote | nanashi | kotoba [sangue] | tegata     (Game Master) si entra subito, col gruppo che si ha vicino
  comandoIncursione(p, a) {
    const id = String(a[0] || '');
    if (p.inst && ['fase', 'vita', 'mossa', 'domanda'].includes(id)) return this.provaIncursione(p, id, a[1]);
    if (!Object.hasOwn(INCURSIONI, id)) return this.sys(p, 'Uso: /incursione omote | nanashi | kotoba [sangue] | tegata   ·   da dentro: /incursione fase 2 · vita 40 · mossa artigli · domanda (solo Tegata)');
    if (p.inst) return this.err(p, 'Prima esci da dove sei');
    const party = this.partyOf(p);
    const chi = (party ? party.members.map(q => this.ents.get(q)) : [p]).filter(q => q && q.kind === 'player' && q.online && !q.dead && !q.inst && (q === p || dist(q, p) < 60));
    this.avviaIncursione(id, chi, a[1] === 'sangue' && !!INCURSIONI[id].sangue);
  },

  avviaIncursione(id, chi, sangue = false) {
    if (!chi.length) return;
    sangue = sangue && !!INCURSIONI[id].sangue;          // Tegata non ha la versione difficile
    const I = INCURSIONI[id], dg = { id, name: I.nome, trial: I.nome, minLevel: I.liv, startKey: 0, maxKey: 0, timeLimit: 36000, deathPenalty: 0, forcesNeeded: 0, originX: 1200, slotSpacing: 400, ...componiPianta(id, 0, {}) };
    dg.grafo = grafoStanze(dg);
    let slot = 0;
    while (this.instSlots[slot]) slot++;
    const ox = dg.originX + slot * dg.slotSpacing, oz = 0, n = chi.length, sc = scalaIncursione(n, I.danni);
    if (sangue) { sc.vita *= SANGUE.vita; sc.danni *= SANGUE.danni; }
    const inst = {
      id: this.nextInst++, slot, ox, oz, kl: 0, dg, affixes: [], members: new Set(chi.map(q => q.id)), owner: chi[0].id, ownerCh: chi[0].ch.id, key: null, players: n, start: NOW(), deaths: 0, forces: 0,
      bossDead: false, bossId: 0, done: false, result: null, mobs: new Set(), hazards: [], timers: [], closeAt: 0, lastSend: 0, overtime: false,
    };
    this.instSlots[slot] = inst;
    this.instances.set(inst.id, inst);
    const m = this.spawnMob(I.boss, ox + dg.boss.x, oz + dg.boss.z, null, false);
    m.inst = inst.id; m.r = Math.PI; m.maxHp = m.hp = Math.round(m.d.hp * sc.vita); m.atk = Math.round(m.d.atk * sc.danni);
    m.nonCade = id === 'tegata';          // a un punto vita si ferma, e fa la sua domanda (server/finale.js)
    inst.mobs.add(m.id); inst.bossId = m.id;
    inst.inc = { id, I, m, n, sc, sangue, giri: (sangue ? GIRI_SANGUE : GIRI)[id], fasi: sangue ? [...m.d.mecc.fasi, I.sangue.fase] : m.d.mecc.fasi, epoca: 1, stato: 'attesa', fase: 0, giro: 0, prossima: 0, zid: 0, zone: [], pegni: new Map(), impronte: [], garanzie: 0, tentativi: 0, da: 0, colpoAt: 0, mille: 0 };
    this.azzeraIncursione(inst);
    for (const q of chi) {
      q.inst = inst.id;
      if (q.mounted) { q.mounted = false; this.recalc(q); q.vis++; }
      q.known.clear(); q.knownVis.clear();
      this.teleport(q, ox + dg.spawn[0] + caso(-3, 3), oz + dg.spawn[1] + caso(-1, 1));
      this.entraInIncursione(q, inst);
    }
    return inst;
  },

  entraInIncursione(q, inst) {
    const inc = inst.inc;
    this.send(q, { t: 'dg_start', ox: inst.ox, oz: inst.oz, kl: 0, affixes: [], dg: inst.dg.id, inc: 1, sa: inc.sangue ? 1 : 0, pianta: { v: 0, id: 'unica', nome: '', nota: '', stanze: inst.dg.stanze, porte: {}, rit: '', tes: 0 } });
    this.sendTrialState(inst);
  },

  // Da capo: vita piena, prima fase, nessuna forma a terra.
  azzeraIncursione(inst) {
    const inc = inst.inc, m = inc.m;
    this.pulisciIncursione(inst);
    Object.assign(inc, { stato: 'attesa', fase: 0, giro: 0, da: 0, prossima: 0, garanzie: inc.sangue ? 0 : inc.I.voci ? 1 + Math.min(inc.I.voci.length - 1, inc.tentativi || 0) : (inc.n <= 2 ? 2 : 1), furia: 0, bordo: null, strappo: 0, bocca: null, cadute: new Map(), margine: 0, nomi: 0, finale: false });
    m.hp = m.maxHp; m.aggro.clear(); m.target = null; m.dots = []; m.debuffs = []; m.riduzione = 0; m.esaFaccia = 0; m.post = m.postMax; m.squil = false; m.squilUntil = 0;
    this.touch(m);
  },

  // Via tutto quello che è in volo: forme, raggi, candele, servitori.
  pulisciIncursione(inst) {
    const inc = inst.inc;
    inc.epoca++; inst.timers = [];
    if (this.pericoli) this.pericoli = this.pericoli.filter(z => z.inst !== inst.id);
    inc.zone = []; inc.raggi = null; inc.luce = null; inc.registro = null; inc.parola = null; inc.memoria = false; inc.pegni.clear(); inc.impronte = []; inc.domanda = null;
    for (const id of [...inst.mobs]) if (id !== inc.m.id) { const q = this.ents.get(id); if (q) this.remove(q); inst.mobs.delete(id); }
    inc.m.esaFaccia = 0; inc.m.riduzione = 0;
    this.instBroadcast(inst, { t: 'inc', k: 'pulisci' });
  },

  // ------------------------------------------------------------ attrezzi
  viviInc(inst) { return this.instMembers(inst).filter(q => !q.dead); },
  dici(inst, k, altro = {}) { this.instBroadcast(inst, { t: 'inc', k, ...altro }); },
  fraInc(inst, ms, fn) {
    const e = inst.inc.epoca;
    inst.timers.push({ at: NOW() + ms, fn: () => { if (inst.inc.epoca === e && !inst.done) fn(); } });
  },
  /** Bersagli a caso, tutti diversi. */
  miraInc(inst, n) { return mescola(this.viviInc(inst)).slice(0, n); },

  // Un colpo di una mossa: `parte` della vita massima, poi scudi e riduzioni.
  colpoInc(inst, q, parte, sk = 'esattore') {
    if (q.dead || NOW() < (q.incSalvo || 0)) return;
    const inc = inst.inc, r = this.mitigate(q, Math.max(1, Math.round(q.maxHp * parte * inc.sc.danni)), inc.m);
    const ev = { k: 'hit', s: inc.m.id, d: q.id, v: r.dmg, sk };
    if (r.ab) ev.ab = r.ab;
    this.fx(q, ev);
    this.applyDamage(q, r.dmg, inc.m);
    if (!q.dead) this.unicoSubito(q, inc.m, r.dmg + (r.ab || 0));
  },

  // Una forma a terra: si vede per `ms`, poi colpisce chi c'è dentro. `chi`: segue un giocatore. `su(q)`: che altro succede a chi è preso; `dopo(f)`: quando ha colpito.
  zonaInc(inst, f, ms, parte, o = {}) {
    const inc = inst.inc, id = ++inc.zid;
    const giri = { ...f };
    for (const k of ['x', 'z', 'r', 'da', 'l', 'w']) if (giri[k] !== undefined) giri[k] = r1(giri[k]);
    if (giri.a !== undefined) giri.a = r2(giri.a);
    if (giri.punti) giri.punti = giri.punti.map(q => q.map(r1));
    this.dici(inst, 'zona', { id, ...giri, ms, st: o.st || inc.id, chi: o.chi || 0 });
    this.segna(inc.m, f, ms, { ox: inst.ox, oz: inst.oz, chi: o.chi || 0 });          // chi ne esce per un soffio riparte lanciato (server/giganti.js)
    this.fraInc(inst, ms, () => {
      const c = o.chi ? this.ents.get(o.chi) : null;
      if (o.chi && (!c || c.dead)) return;
      const F = c ? { ...f, x: c.x - inst.ox, z: c.z - inst.oz } : f;
      for (const q of this.viviInc(inst)) if (dentroForma(F, q.x - inst.ox, q.z - inst.oz, -TOLLERA)) { this.colpoInc(inst, q, parte, o.sk); if (o.su && !q.dead) o.su(q); }
      if (o.dopo) o.dopo(F);
    });
    return id;
  },

  // Una chiazza che resta: `parte` di vita al secondo.
  pozzaInc(inst, x, z, r, s, parte, st) {
    inst.inc.zone.push({ x, z, r, fino: NOW() + s * 1000, parte, prossimo: NOW() + 600 });
    this.dici(inst, 'pozza', { x: r1(x), z: r1(z), r, ms: s * 1000, st: st || inst.inc.id });
  },

  // Un servitore dello scontro (`vita`: per un giocatore solo; `piu`: quanta in più per ogni altro).
  servoInc(inst, tipo, x, z, piu = 0.5, vita = 1) {
    const inc = inst.inc;
    [x, z] = this.liberoProva(inst, inst.ox + x, inst.oz + z, 0.7);
    const m = this.spawnMob(tipo, x, z, null, false);
    m.inst = inst.id;
    m.maxHp = m.hp = Math.round(m.d.hp * vita * (1 + piu * (inc.n - 1)));
    m.atk = Math.round(m.d.atk * inc.sc.danni);
    inst.mobs.add(m.id);
    this.fx(m, { k: 'tp', s: m.id });
    return m;
  },

  // Il colosso barcolla: niente mosse per `s` secondi, e i colpi gli fanno di più.
  barcollaInc(inst, s, testo) {
    const inc = inst.inc, m = inc.m;
    m.riduzione = -0.30;
    this.gigantePiegato(m);
    inc.prossima = Math.max(inc.prossima, NOW() + s * 1000);
    this.dici(inst, 'gesto', { g: 'barcolla', ms: s * 1000 });
    this.instBroadcast(inst, { t: 'notice', m: testo });
    this.fraInc(inst, s * 1000, () => { if (m.riduzione < 0) m.riduzione = 0; });
  },

  // ------------------------------------------------------------ il giro del mondo
  updateIncursione(inst, t) {
    const inc = inst.inc, m = inc.m;
    if (inst.timers.length) { const pronti = inst.timers.filter(x => t >= x.at); if (pronti.length) { inst.timers = inst.timers.filter(x => t < x.at); for (const x of pronti) x.fn(); } }
    if (t - inst.lastSend >= 500) { inst.lastSend = t; this.sendTrialState(inst); }
    if (inst.closeAt && t >= inst.closeAt) return this.closeTrial(inst);
    if (inst.done || inc.stato === 'caduti') return;
    if (inc.stato === 'domanda') return this.tickDomanda(inst, t);
    const vivi = this.viviInc(inst);
    if (inc.stato === 'attesa') {
      // comincia al primo colpo, o quando qualcuno gli va sotto
      if (m.hp < m.maxHp || vivi.some(q => dist(q, m) < m.d.raggio + (inc.id === 'nanashi' ? 6 : 13))) {
        inc.stato = 'lotta'; inc.da = t; inc.prossima = t + 2500; inc.colpoAt = t + 1500;
        this.dici(inst, 'fase', { f: 0, nome: inc.fasi[0].nome });
      }
      return;
    }
    if (!vivi.length) return;
    if (m.nonCade) { if (m.hp <= 1) return this.apriDomanda(inst); this.voceTegata(inst, t); this.tickTegata(inst, vivi, t); }
    // il passo di ognuno, per «fermo» e «corri»
    for (const q of vivi) { if (q.incX !== undefined) q.incPasso = (q.incPasso || 0) + Math.hypot(q.x - q.incX, q.z - q.incZ); q.incX = q.x; q.incZ = q.z; }
    // le fasi
    const F = inc.fasi;
    if (inc.fase + 1 < F.length && m.hp / m.maxHp < F[inc.fase + 1].sotto) {
      inc.fase++; inc.giro = 0; inc.prossima = Math.max(inc.prossima, t + 3200);
      m.riduzione = Math.max(m.riduzione || 0, 0.85);
      this.fraInc(inst, 3000, () => { if (m.riduzione > 0) m.riduzione = 0; });
      this.dici(inst, 'fase', { f: inc.fase, nome: F[inc.fase].nome });
      if (inc.id === 'tegata') this.faseTegata(inst);
      if (inc.id === 'omote' && inc.fase === 2) { inc.bordo = { x: 16.5, z: -15.5 }; this.dici(inst, 'bordo', inc.bordo); }
      if (inc.id === 'nanashi' && inc.fase === 3) { inc.margine = 17; this.dici(inst, 'bordo', { r: 17 }); }
      if (inc.id === 'nanashi' && inc.fase === 1) { inc.nomi = 1; this.dici(inst, 'nomi', { v: 1 }); }
    }
    // il colpo di sempre: a chi si è fatto notare di più
    if (t >= inc.colpoAt && !(m.riduzione < 0)) {
      inc.colpoAt = t + m.d.aspd * (inc.furia ? 0.5 : 1);
      let chi = null, v = -1;
      for (const q of vivi) { const a = m.aggro.get(q.id) || 0; if (a > v) { v = a; chi = q; } }
      if (chi) { m.target = chi.id; this.hit(m, chi, m.atk * 1.25, { auto: 3 }); }
    }
    // le chiazze, i rotoli, il buio, il fuoco sull'orlo
    inc.zone = inc.zone.filter(z => z.fino > t);
    for (const z of inc.zone) if (t >= z.prossimo) { z.prossimo = t + 1000; for (const q of vivi) if (Math.hypot(q.x - inst.ox - z.x, q.z - inst.oz - z.z) < z.r - 0.2) this.colpoInc(inst, q, z.parte, 'pozza'); }
    if (inc.raggi) this.tickRaggi(inst, vivi, t);
    if (inc.luce) this.tickLuce(inst, vivi, t);
    if (t - inc.mille >= 1000) {
      inc.mille = t;
      if (inc.bordo) for (const q of vivi) if (Math.abs(q.x - inst.ox) > inc.bordo.x || q.z - inst.oz < inc.bordo.z) this.colpoInc(inst, q, 0.05, 'pozza');
      if (inc.margine) for (const q of vivi) if (Math.hypot(q.x - inst.ox, q.z - inst.oz) > inc.margine) this.colpoInc(inst, q, 0.06, 'pozza');
      for (const id of inst.mobs) { const d = this.ents.get(id); if (d && d.filo && d.hp > 0) { const q = this.ents.get(d.filo); if (q && !q.dead) this.colpoInc(inst, q, 0.018, 'filo'); } }
      this.tickAnime(inst);
      if (!inc.furia && t - inc.da > (inc.I.furiaS + (inc.sangue ? SANGUE.furia : 0)) * 1000) { inc.furia = t; this.instBroadcast(inst, { t: 'notice', m: `La scadenza è arrivata: ${inc.I.chi} non aspetta più!` }); this.dici(inst, 'gesto', { g: 'furia', ms: 2000 }); }
      if (inc.furia && Math.floor((t - inc.furia) / 1000) % 2 === 0) for (const q of vivi) this.colpoInc(inst, q, 0.22, 'furia');
    }
    this.tickBocche(inst, t);
    if (inc.id === 'kotoba' && !inc.finale && m.hp / m.maxHp < (inc.sangue ? SANGUE.finale : 0.08)) { inc.finale = true; inc.prossima = t + 1500; inc.giro = -1; }
    if (m.squil) inc.prossima = Math.max(inc.prossima, t + 700);          // Squilibrato: aspetta anche lui
    if (t < inc.prossima) return;
    const giro = inc.giri[inc.fase], quale = inc.giro < 0 ? 'scadenza' : giro[inc.giro % giro.length];
    inc.giro++;
    const dura = this['m_' + quale](inst, t) || 0;
    inc.prossima = t + dura + (dura > 1400 ? (inc.id === 'tegata' ? RESPIRO_TEGATA[inc.fase] : RESPIRO[Math.min(2, inc.fase)]) * (inc.sangue ? SANGUE.respiro : 1) : 300);
  },

  // ------------------------------------------------------------ Omote
  // Le quattro maschere: ognuna annuncia la mossa che viene dopo.
  m_hannya(inst) { return this.mascheraInc(inst, 1, 'Hannya, la gelosia'); },
  m_okina(inst) { return this.mascheraInc(inst, 0, 'Okina, il vecchio'); },
  m_tengu(inst) { return this.mascheraInc(inst, 3, 'Tengu, il vento'); },
  m_fanciulla(inst) { return this.mascheraInc(inst, 2, 'La fanciulla'); },
  mascheraInc(inst, v, nome) { this.dici(inst, 'faccia', { v, nome }); return 1300; },

  // Cinque corsie lunghe quanto il palco: le dispari, le pari, e dalla seconda fase quella dove sta qualcuno.
  m_artigli(inst) {
    const inc = inst.inc, corsia = (i) => ({ f: 'striscia', x: -16 + i * 8, z: 0, l: 19, w: 4, a: 0 });
    const prima = Math.random() < 0.5 ? [0, 2, 4] : [1, 3], poi = prima.length === 3 ? [1, 3] : [0, 2, 4];
    const cala = (quali, fra, ms) => this.fraInc(inst, fra, () => { this.dici(inst, 'gesto', { g: 'mani', ms, a: quali.map(i => [-16 + i * 8, 2]) }); for (const i of quali) this.zonaInc(inst, corsia(i), ms, 0.48, { sk: 'artiglio' }); });
    if (inc.memoria) { cala(prima, 0, 2400 * SANGUE.memoria); cala(poi, 1500, 2400 * SANGUE.memoria); return 0; }
    cala(prima, 0, 2400); cala(poi, 1700, 2400);
    if (inc.fase === 0) return 4100;
    this.fraInc(inst, 3600, () => { const q = scegli(this.viviInc(inst)); if (q) cala([Math.max(0, Math.min(4, Math.floor((q.x - inst.ox + 20) / 8)))], 0, 1700); });
    return 5300;
  },

  // Sei spicchi che partono da lui: tre, poi gli altri tre (e nell'ultima fase di nuovo i primi).
  m_ventaglio(inst) {
    const inc = inst.inc, sp = (i) => ({ f: 'settore', x: 0, z: 25, r: 50, a: Math.PI + (-50 + i * 20) * Math.PI / 180, ap: 10 * Math.PI / 180 });
    const via = Math.random() < 0.5 ? 0 : 1, volte = inc.fase >= 2 && !inc.memoria ? 3 : 2, ms = 2300 * (inc.memoria ? SANGUE.memoria : 1);
    for (let k = 0; k < volte; k++) this.fraInc(inst, k * 1500, () => { this.dici(inst, 'gesto', { g: 'ventaglio', ms }); for (let i = (via + k) % 2; i < 6; i += 2) this.zonaInc(inst, sp(i), ms, 0.46, { sk: 'ventaglio' }); });
    return 2300 + (volte - 1) * 1500;
  },

  // Il vento: chi non è abbastanza vicino a lui finisce sugli aghi in fondo al palco.
  m_vento(inst) {
    const ms = 3600 * (inst.inc.memoria ? SANGUE.memoria : 1), spinge = 13;
    this.dici(inst, 'gesto', { g: 'vento', ms });
    this.dici(inst, 'zona', { id: ++inst.inc.zid, f: 'striscia', x: 0, z: -15.5, l: 3.5, w: 20, a: 0, ms: ms + 500, st: 'aghi', chi: 0 });
    this.fraInc(inst, ms, () => {
      for (const q of this.viviInc(inst)) {
        const z = Math.max(-18.3, q.z - inst.oz - spinge);
        this.spingiInc(inst, q, q.x - inst.ox, z, 480);
        if (z < -12) this.fraInc(inst, 480, () => this.colpoInc(inst, q, 0.52, 'aghi'));
      }
    });
    return ms + 700;
  },

  // Sposta un giocatore in un attimo; per quel tempo i suoi passi non contano.
  spingiInc(inst, q, x, z, ms) {
    const [wx, wz] = this.liberoProva(inst, inst.ox + x, inst.oz + z, 0.6);
    q.x = wx; q.z = wz; q.incX = wx; q.incZ = wz; q.spintoFino = NOW() + ms; q.lastMoveAt = NOW() + ms;
    if (q.casting) this.cancelCast(q);
    this.touch(q);
    this.send(q, { t: 'inc', k: 'spinta', x: r1(wx), z: r1(wz), ms });
  },

  // Apre gli occhi: chi la sta guardando resta incantato.
  m_sguardo(inst) {
    const ms = 2800 * (inst.inc.memoria ? SANGUE.memoria : 1), m = inst.inc.m;
    if (inst.inc.fase >= 2 && !inst.inc.memoria) this.dici(inst, 'faccia', { v: 2, nome: 'La fanciulla' });
    this.dici(inst, 'sguardo', { ms });
    this.fraInc(inst, ms, () => {
      for (const q of this.viviInc(inst)) {
        let d = Math.atan2(m.x - q.x, m.z - q.z) - (q.r || 0);
        d = Math.abs(Math.atan2(Math.sin(d), Math.cos(d)));
        if (d > 1.30) continue;
        this.colpoInc(inst, q, 0.36, 'sguardo');
        if (!q.dead) this.stun(q, 2.2);
      }
    });
    return ms + 500;
  },

  // Il filo rosso: un doppio per uno di loro (o più, se sono tanti). Finché sta in piedi, il filo gli tira via la vita.
  m_fili(inst) {
    const inc = inst.inc;
    if ([...inst.mobs].some(id => { const d = this.ents.get(id); return d && d.filo && d.hp > 0; })) return 0;
    this.dici(inst, 'faccia', { v: 4, nome: 'Lo spettro' });
    for (const q of this.miraInc(inst, inc.sc.mira)) this.doppioInc(inst, q, false);
    this.instBroadcast(inst, { t: 'notice', m: 'I fili: abbattete il doppio!' });
    return 1600;
  },
  doppioInc(inst, q, pegno) {
    const a = caso(0, Math.PI * 2), d = this.servoInc(inst, 'esa_doppio', q.x - inst.ox + Math.cos(a) * 3, q.z - inst.oz + Math.sin(a) * 3, 0.55);
    d.name = `Doppio di ${q.name}`; d.copia = q; d.vis = (d.vis || 0) + 1;
    if (pegno) d.pegno = q.id; else { d.filo = q.id; this.dici(inst, 'filo', { s: q.id, d: d.id }); }
    const b = scegli(this.viviInc(inst));
    if (b) { d.target = b.id; d.aggro.set(b.id, 1); }
    return d;
  },

  // Si mette la faccia di chi gli ha fatto più male: quello non può più toccarlo, finché qualcuno non rompe lo specchio.
  m_faccia(inst) {
    const inc = inst.inc, m = inc.m;
    if (m.esaFaccia) return 0;
    let chi = null, v = -1;
    for (const q of this.viviInc(inst)) { const a = m.aggro.get(q.id) || 0; if (a > v) { v = a; chi = q; } }
    if (!chi) return 0;
    m.esaFaccia = chi.id;
    this.dici(inst, 'faccia', { v: 9, nome: `La faccia di ${chi.name}`, s: chi.id, sx: chi.ch.sex === 'f' ? 'f' : 'm', asp: chi.ch.asp || null });
    const s = this.servoInc(inst, 'esa_specchio', caso(-13, 13), caso(-1, 10), 0.45);          // mai fra la visuale e chi gioca
    s.specchio = 1;
    return 1800;
  },

  // ------------------------------------------------------------ Nanashi
  m_appello(inst) {
    const inc = inst.inc, chi = this.miraInc(inst, inc.sc.mira);
    for (const q of chi) {
      this.dici(inst, 'chiama', { n: q.name, s: q.id });
      this.zonaInc(inst, { f: 'cerchio', x: q.x - inst.ox, z: q.z - inst.oz, r: 5 }, 4200, 0.40, { chi: q.id, sk: 'appello', dopo: (F) => this.pozzaInc(inst, F.x, F.z, 4.4, 16, 0.06) });
    }
    return 4300;
  },

  // I registri, tesi come lancette: girano attorno a lei. Dalla seconda fase sono tre; nell'ultima a metà tornano indietro.
  m_rotoli(inst, t) {
    const inc = inst.inc, n = inc.fase === 0 ? 2 : 3, w = (Math.random() < 0.5 ? 1 : -1) * 0.40, avviso = 2200, dura = 7600, inverti = inc.fase >= 2 ? 3800 : 0;
    // non partono mai addosso a qualcuno: si prova qualche angolo
    let a = 0, meglio = -1;
    for (let k = 0; k < 12; k++) {
      const x = k / 12 * Math.PI * 2 / n;
      const l = Math.min(...this.viviInc(inst).map(q => { const d = Math.atan2(q.x - inst.ox, q.z - inst.oz) - x, p = Math.PI * 2 / n; return Math.abs(((d % p) + p * 1.5) % p - p / 2); }));
      if (l > meglio) { meglio = l; a = x; }
    }
    inc.raggi = { a, w, n, da: t + avviso, fino: t + avviso + dura, inverti: inverti ? t + avviso + inverti : 0 };
    this.dici(inst, 'raggi', { a: r2(a), w, n, ms: avviso, dura, inverti, largo: 1.3, r0: 7.5, r1: 27 });
    if (inverti) this.fraInc(inst, avviso + inverti - 1000, () => this.instBroadcast(inst, { t: 'notice', m: 'I rotoli tornano indietro!' }));
    return avviso + dura;
  },
  angoloRaggi(R, t) {
    if (t <= R.da) return R.a;
    const s = (t - R.da) / 1000;
    if (!R.inverti || t < R.inverti) return R.a + R.w * s;
    const s1 = (R.inverti - R.da) / 1000;
    return R.a + R.w * s1 - R.w * (s - s1);
  },
  tickRaggi(inst, vivi, t) {
    const R = inst.inc.raggi;
    if (t > R.fino) { inst.inc.raggi = null; return; }
    if (t < R.da) return;
    const a = this.angoloRaggi(R, t);
    for (const q of vivi) {
      if (t < (q.incRaggio || 0)) continue;
      const x = q.x - inst.ox, z = q.z - inst.oz;
      for (let k = 0; k < R.n; k++) {
        const g = a + k * Math.PI * 2 / R.n;
        if (!dentroForma({ f: 'striscia', x: Math.sin(g) * 17, z: Math.cos(g) * 17, l: 10.5, w: 1.3, a: g }, x, z, -0.15)) continue;
        q.incRaggio = t + 900;
        this.colpoInc(inst, q, 0.30, 'rotolo');
        break;
      }
    }
  },

  m_pennellata(inst) {
    const q = scegli(this.viviInc(inst)), a = q ? Math.atan2(q.x - inst.ox, q.z - inst.oz) : 0;
    const meta = (g, ms) => { this.dici(inst, 'gesto', { g: 'pennello', ms, d: r2(g) }); this.zonaInc(inst, { f: 'settore', x: 0, z: 0, r: 27, a: g, ap: 1.62 }, ms, 0.54, { sk: 'pennello' }); };
    meta(a, 2400);
    this.fraInc(inst, 1700, () => meta(a + Math.PI, 2300));
    return 4000;
  },

  // Le tavolette: legge un nome; solo quella giusta la ferma. Spezzarne una sbagliata libera un'anima e fa male a tutti.
  m_registro(inst) {
    const inc = inst.inc, chi = scegli(this.viviInc(inst));
    if (!chi) return 0;
    const n = Math.min(7, 4 + Math.floor(inc.n / 3)), ms = inc.fase >= 2 ? 14000 : 16500, giro = inc.margine ? 14 : 18.5, giusta = Math.floor(Math.random() * n);
    const altri = mescola([...this.instMembers(inst).filter(q => q !== chi).map(q => q.name), ...NOMI_PRESI]).slice(0, n);
    const da = caso(0, 6.28);
    inc.registro = { chi: chi.id, nome: chi.name, fino: NOW() + ms, tav: [] };
    for (let i = 0; i < n; i++) {
      const a = da + i / n * Math.PI * 2, s = this.servoInc(inst, 'esa_tavoletta', Math.sin(a) * giro, Math.cos(a) * giro, 0.30, 0.60);
      s.name = i === giusta ? chi.name : altri[i]; s.giusta = i === giusta ? 1 : 0; s.tavoletta = 1; s.r = a + Math.PI; s.vis = (s.vis || 0) + 1;
      inc.registro.tav.push(s.id);
    }
    this.dici(inst, 'legge', { n: chi.name, s: chi.id, ms });
    this.fraInc(inst, ms, () => {
      if (!inc.registro) return;
      this.chiudiRegistro(inst);
      const q = this.ents.get(chi.id);
      if (q && !q.dead) this.colpoInc(inst, q, inc.n === 1 ? 0.85 : 2.5, 'cancellato');
      this.instBroadcast(inst, { t: 'notice', m: `«${chi.name}» non risulta.` });
    });
    return Math.min(ms, 7000);            // intanto le altre mosse vanno avanti
  },
  chiudiRegistro(inst) {
    const inc = inst.inc;
    if (!inc.registro) return;
    for (const id of inc.registro.tav) { const s = this.ents.get(id); if (s) { this.remove(s); inst.mobs.delete(id); } }
    inc.registro = null;
    this.dici(inst, 'legge', { n: '', s: 0, ms: 0 });
  },

  m_anime(inst) {
    const n = Math.min(9, 2 + inst.inc.n), da = caso(0, 6.28);
    for (let i = 0; i < n; i++) { const a = da + i / n * Math.PI * 2, s = this.servoInc(inst, 'esa_anima', Math.sin(a) * 25, Math.cos(a) * 25, 0.25, 0.42); s.anima = 1; }
    this.instBroadcast(inst, { t: 'notice', m: 'Le anime tornano da lei: fermatele!' });
    return 2200;
  },
  tickAnime(inst) {
    const inc = inst.inc;
    for (const id of [...inst.mobs]) {
      const s = this.ents.get(id);
      if (!s || !s.anima || s.hp <= 0) continue;
      const x = s.x - inst.ox, z = s.z - inst.oz, d = Math.hypot(x, z), passo = s.d.speed * (s.slowUntil > NOW() ? 0.5 : 1) * (s.stunUntil > NOW() ? 0 : 1);
      if (d < 9) {
        inc.m.hp = Math.min(inc.m.maxHp, inc.m.hp + Math.round(inc.m.maxHp * 0.007)); this.touch(inc.m);
        this.fx(inc.m, { k: 'heal', d: inc.m.id, v: Math.round(inc.m.maxHp * 0.007) });
        this.remove(s); inst.mobs.delete(id);
        continue;
      }
      s.x -= x / d * passo; s.z -= z / d * passo; s.r = Math.atan2(-x, -z);
      this.touch(s);
    }
  },

  // I capelli spazzano tre quarti dell'isola; il quarto buono gira di un quarto a ogni colpo, sempre dalla stessa parte.
  m_inchino(inst) {
    const verso = Math.random() < 0.5 ? 1 : -1, da = Math.floor(Math.random() * 4) * Math.PI / 2 + Math.PI / 4;
    this.instBroadcast(inst, { t: 'notice', m: "L'inchino: segui il quarto che resta libero!" });
    for (let k = 0; k < 4; k++) {
      const buono = da + verso * k * Math.PI / 2, ms = k ? 1900 : 3000;
      this.fraInc(inst, k ? 3000 + k * 1700 - 1900 : 0, () => { this.dici(inst, 'gesto', { g: 'inchino', ms, d: r2(buono + Math.PI) }); this.zonaInc(inst, { f: 'settore', x: 0, z: 0, r: 27, a: buono + Math.PI, ap: Math.PI * 0.75 }, ms, 0.40, { sk: 'capelli' }); });
    }
    return 3000 + 3 * 1700 + 200;
  },

  // ------------------------------------------------------------ Kotoba
  m_rintocco(inst) {
    const inc = inst.inc, volte = 1 + Math.min(2, inc.fase), r = 4.2 + 0.22 * inc.n, quanti = inc.n > 4 || inc.fase === 0 ? 2 : 1;
    let vecchi = null, fra = 0;
    for (let k = 0; k < volte; k++) {
      const punti = [];
      for (let i = 0; i < quanti; i++) {
        let p = null;
        for (let g = 0; g < 40; g++) {
          p = [caso(-19, 19), caso(-15, 12), r];
          if (punti.some(q => Math.hypot(q[0] - p[0], q[1] - p[1]) < r * 2 + 3)) continue;
          // il cerchio dopo si raggiunge da quello prima: né lo stesso posto, né dall'altra parte della riva
          if (vecchi) { const d = Math.min(...vecchi.map(q => Math.hypot(q[0] - p[0], q[1] - p[1]))); if (d < r + 4 || d > 15) continue; }
          break;
        }
        punti.push(p);
      }
      const ms = k ? 2900 : 3900;
      this.fraInc(inst, fra, () => { this.zonaInc(inst, { f: 'salvo', x: 0, z: 0, punti }, ms, 0.54, { sk: 'rintocco' }); this.fraInc(inst, ms - 120, () => this.dici(inst, 'batti')); });
      fra += ms; vecchi = punti;
    }
    return fra + 200;
  },

  m_parola(inst) {
    const inc = inst.inc, volte = inc.fase === 0 ? 1 : 2;
    for (let k = 0; k < volte; k++) this.fraInc(inst, k * 5200, () => this.unaParola(inst));
    return volte * 5000;
  },
  unaParola(inst) {
    const inc = inst.inc, vivi = this.viviInc(inst), soli = vivi.length < 2;
    let quale = scegli(Object.keys(PAROLE).filter(k => (!soli || PAROLE[k].solo) && k !== inc.ultima));
    inc.ultima = quale;
    const bugia = inc.fase >= 2 && Math.random() < 0.55, vera = bugia ? PAROLE[quale].opposta : quale, P = PAROLE[quale], ms = 3300;
    const punto = vera === 'insieme' ? [r1(caso(-12, 12)), r1(caso(-10, 8)), 5] : null;
    this.dici(inst, 'parola', { p: quale, ordine: P.ordine, dice: P.dice, bugia: bugia ? 1 : 0, ms, punto });
    if (vera === 'avanti' || vera === 'indietro') this.dici(inst, 'zona', { id: ++inc.zid, f: 'striscia', x: 0, z: vera === 'avanti' ? -6 : 7, l: vera === 'avanti' ? 14 : 11, w: 24, a: 0, ms, st: 'parola', chi: 0 });
    this.fraInc(inst, ms, () => {
      for (const q of this.viviInc(inst)) q.incPasso = 0;
      const giudica = () => { this.giudicaParola(inst, vera, punto); this.dici(inst, 'parola', { p: '', ordine: '', dice: '', bugia: 0, ms: 0, punto: null }); };
      if (vera === 'fermo' || vera === 'corri') this.fraInc(inst, 1100, giudica); else giudica();
    });
  },
  // Chi ha ubbidito e chi no. `punto`: dove ci si trova, per «insieme».
  giudicaParola(inst, vera, punto) {
    const ora = this.viviInc(inst), dentro = punto ? ora.filter(q => Math.hypot(q.x - inst.ox - punto[0], q.z - inst.oz - punto[1]) < punto[2] + TOLLERA) : [];
    for (const q of ora) {
      const z = q.z - inst.oz;
      let male = 0;
      if (vera === 'fermo') male = (q.incPasso || 0) > 1.0 ? 0.50 : 0;
      else if (vera === 'corri') male = (q.incPasso || 0) < 3.2 ? 0.50 : 0;
      else if (vera === 'avanti') male = z < 8 - TOLLERA ? 0.50 : 0;
      else if (vera === 'indietro') male = z > -4 + TOLLERA ? 0.50 : 0;
      else if (vera === 'insieme') male = dentro.includes(q) ? Math.min(0.50, 0.80 / dentro.length) : 0.50;
      else if (vera === 'soli') male = ora.some(o => o !== q && dist(o, q) < 5 - TOLLERA) ? 0.50 : 0;
      if (male) this.colpoInc(inst, q, male, 'parola');
    }
  },

  m_mano(inst) {
    for (const q of this.miraInc(inst, inst.inc.sc.mira)) {
      const x = q.x - inst.ox, z = q.z - inst.oz;
      this.dici(inst, 'gesto', { g: 'mano', ms: 2600, a: [[r1(x), r1(z)]] });
      this.zonaInc(inst, { f: 'cerchio', x, z, r: 6.5 }, 2600, 0.55, { sk: 'mano' });
      this.fraInc(inst, 1700, () => this.zonaInc(inst, { f: 'anello', x, z, da: 6.5, r: 13 }, 2100, 0.30, { sk: 'mano' }));
    }
    return 3900;
  },

  // Le bocche pregano dodici secondi: ognuna che arriva in fondo piega tutti. Si abbattono, o si interrompono (e ricominciano).
  m_bocche(inst, t) {
    const inc = inst.inc, posti = mescola([[-17, 9], [17, 9], [-17, -9], [17, -9], [0, -14], [-9, 0], [9, 0]]).slice(0, Math.min(6, 2 + Math.floor(inc.n / 3)));
    for (const [x, z] of posti) {
      const s = this.servoInc(inst, 'esa_bocca', x, z, 0.32, 0.48);
      s.bocca = 1; s.r = Math.atan2(-x, -z);
      s.pregaDa = t + 600;
    }
    this.instBroadcast(inst, { t: 'notice', m: 'Le bocche pregano: fatele tacere prima che finiscano!' });
    return 5200;
  },
  tickBocche(inst, t) {
    for (const id of [...inst.mobs]) {
      const s = this.ents.get(id);
      if (!s || !s.bocca || s.hp <= 0) continue;
      if (s.cast) {
        if (t < s.cast.until) continue;
        s.cast = null;
        this.fx(s, { k: 'mcastend', s: s.id });
        for (const q of this.viviInc(inst)) this.colpoInc(inst, q, 0.30, 'litania');
        this.dici(inst, 'gesto', { g: 'litania', ms: 800 });
        this.remove(s); inst.mobs.delete(id);
      } else if (s.pregato) { s.pregato = false; s.pregaDa = t + 4000; }          // interrotta: riprende da capo dopo quattro secondi
      else if (t >= s.pregaDa) {
        s.pregato = true;
        s.cast = { until: t + 13000, tid: 0, def: { name: 'Litania', ms: 13000, cd: 4000, mult: 0 } };
        this.fx(s, { k: 'mcast', s: s.id, n: 'Litania', ms: 13000, r: 0 });
      }
    }
  },

  // Buio: solo attorno alla candela, che cammina.
  m_eclissi(inst, t) {
    const pt = [[caso(-12, 12), caso(-9, 7)]], avviso = 2800, dura = 11000, vel = 2.9;
    let quando = [0], s = 0;
    while (s < dura / 1000) {
      const [x, z] = pt[pt.length - 1];
      let nx = 0, nz = 0, d = 0;
      for (let g = 0; g < 30 && (d < 8 || d > 20); g++) { nx = caso(-18, 18); nz = caso(-14, 11); d = Math.hypot(nx - x, nz - z); }
      s += d / vel; pt.push([nx, nz]); quando.push(s);
    }
    inst.inc.luce = { pt, quando, da: t + avviso, fino: t + avviso + dura, r: 6.6, prossimo: t + avviso + 500 };
    this.dici(inst, 'luce', { pt: pt.map(q => q.map(r1)), q: quando.map(r2), ms: avviso, dura, r: 6.6 });
    return avviso + dura;
  },
  dovELaLuce(L, t) {
    const s = Math.max(0, (t - L.da) / 1000);
    for (let i = 1; i < L.pt.length; i++) if (s <= L.quando[i]) { const k = (s - L.quando[i - 1]) / (L.quando[i] - L.quando[i - 1]); return [L.pt[i - 1][0] + (L.pt[i][0] - L.pt[i - 1][0]) * k, L.pt[i - 1][1] + (L.pt[i][1] - L.pt[i - 1][1]) * k]; }
    return L.pt[L.pt.length - 1];
  },
  tickLuce(inst, vivi, t) {
    const L = inst.inc.luce;
    if (t > L.fino) { inst.inc.luce = null; return; }
    if (t < L.prossimo) return;
    L.prossimo = t + 700;
    const [x, z] = this.dovELaLuce(L, t);
    for (const q of vivi) if (Math.hypot(q.x - inst.ox - x, q.z - inst.oz - z) > L.r + TOLLERA) this.colpoInc(inst, q, 0.075, 'buio');
  },

  m_macerie(inst) {
    for (let k = 0; k < 3; k++) this.fraInc(inst, k * 1000, () => {
      const posti = this.viviInc(inst).map(q => [q.x - inst.ox, q.z - inst.oz]).slice(0, 4);
      while (posti.length < 6) posti.push([caso(-22, 22), caso(-18, 15)]);
      for (const [x, z] of posti) this.zonaInc(inst, { f: 'cerchio', x, z, r: 3.1 }, 1800, 0.30, { st: 'macerie', sk: 'macerie' });
    });
    return 4000;
  },

  // L'ultimo respiro della campana: ventidue secondi, poi è finita per tutti.
  m_scadenza(inst) {
    const inc = inst.inc, ms = 22000;
    this.dici(inst, 'parola', { p: 'comodo', ordine: 'CON COMODO', dice: 'Con comodo.', bugia: 0, ms: 4000, punto: null });
    this.dici(inst, 'fiato', { ms });
    for (let k = 1; k <= 5; k++) this.fraInc(inst, k * 3800, () => this.m_macerie(inst));
    this.fraInc(inst, ms, () => { this.dici(inst, 'batti'); for (const q of this.viviInc(inst)) this.colpoInc(inst, q, 3, 'rintocco'); });
    return ms + 4000;
  },

  // ------------------------------------------------------------ la Firma di Sangue: le mosse nuove
  // Omote, il canovaccio: tre maschere in fila, poi le loro mosse nello stesso ordine, coi segni a terra che durano poco più di mezzo avviso: chi se le ricorda è già al suo posto.
  m_canovaccio(inst) {
    const inc = inst.inc, parti = mescola(COPIONE).slice(0, 3), mostra = 1250, pausa = 900;
    this.dici(inst, 'canovaccio', { v: parti.map(q => q[0]), nomi: parti.map(q => q[1]), ms: mostra });
    parti.forEach((q, k) => this.fraInc(inst, k * mostra, () => this.dici(inst, 'faccia', { v: q[0], nome: `${k + 1}. ${q[1]}`, muta: 1 })));
    let fra = parti.length * mostra + 300;
    this.fraInc(inst, fra, () => { inc.memoria = true; this.dici(inst, 'faccia', { v: 4, nome: '' }); this.dici(inst, 'recita', { n: parti.length }); });
    fra += pausa;
    for (const q of parti) { this.fraInc(inst, fra, () => this['m_' + q[2]](inst)); fra += q[3]; }
    this.fraInc(inst, fra, () => { inc.memoria = false; });
    return fra + 300;
  },
  // Il ventaglio e lo sguardo insieme.
  m_duetto(inst) {
    const dura = this.m_ventaglio(inst);
    this.fraInc(inst, 900, () => this.m_sguardo(inst));
    return Math.max(dura, 3700) + 300;
  },
  // Nanashi, le righe: tre volte un fascio di strisce parallele, ogni volta girato di sessanta gradi.
  m_righe(inst) {
    const da = caso(0, Math.PI), w = 2.5, passo = 10.4, ms = 2300, ogni = 1900;
    for (let k = 0; k < 3; k++) this.fraInc(inst, k * ogni, () => {
      const a = da + k * Math.PI / 3, da0 = caso(0, passo);
      this.dici(inst, 'gesto', { g: 'pennello', ms, d: r2(a) });
      for (let s = -26 + da0; s < 27; s += passo) this.zonaInc(inst, { f: 'striscia', x: Math.cos(a) * s, z: -Math.sin(a) * s, l: Math.sqrt(Math.max(9, 27 * 27 - s * s)), w, a }, ms, 0.42, { sk: 'righe' });
    });
    return ogni * 2 + ms + 200;
  },
  // Kotoba, due ordini in una volta: il secondo si esegue tre secondi dopo il primo, e non lo ripete.
  m_ordini(inst) {
    const inc = inst.inc, [a, b] = mescola(Object.keys(PAROLE).filter(k => PAROLE[k].solo)).slice(0, 2), ms = 4000, dopo = 3000;
    const bugia = inc.fase >= 2 && Math.random() < 0.4, vera = (k) => bugia ? PAROLE[k].opposta : k;
    this.dici(inst, 'parola', { p: a, poi: b, ordine: `${PAROLE[a].ordine}, POI ${PAROLE[b].ordine}`, dice: 'Due cose soltanto. Con comodo.', bugia: bugia ? 1 : 0, ms, punto: null });
    let fra = ms;
    [a, b].forEach((k, i) => {
      const v = vera(k), mossa = v === 'fermo' || v === 'corri';
      if (mossa) this.fraInc(inst, fra, () => { for (const q of this.viviInc(inst)) q.incPasso = 0; });
      this.fraInc(inst, fra + (mossa ? 1100 : 0), () => { this.giudicaParola(inst, v, null); this.dici(inst, 'parola', i ? { p: '', ordine: '', dice: '', bugia: 0, ms: 0, punto: null } : { p: '', ordine: '', dice: '', bugia: 0, ms: 0, punto: null, resta: 1 }); });
      fra += dopo;
    });
    return ms + dopo + 1400;
  },
  // Il rintocco e la mano: dove uno stava quando comincia, cala la mano.
  m_campane(inst) {
    const dura = this.m_rintocco(inst);
    for (let k = 0; k < 3; k++) this.fraInc(inst, 300 + k * 3000, () => {
      for (const q of this.miraInc(inst, inst.inc.sc.mira)) {
        const x = q.x - inst.ox, z = q.z - inst.oz;
        this.dici(inst, 'gesto', { g: 'mano', ms: 2000, a: [[r1(x), r1(z)]] });
        this.zonaInc(inst, { f: 'cerchio', x, z, r: 3.6 }, 2000, 0.34, { sk: 'mano' });
      }
    });
    return dura;
  },

  // ------------------------------------------------------------ chi cade
  incursioneCaduto(p, inst) {
    const inc = inst.inc;
    if (inst.done || inc.stato === 'caduti') return;
    const altri = this.viviInc(inst).length;
    this.send(p, { t: 'inc', k: 'caduto', m: altri ? inc.I.caduto : inc.garanzie > 0 ? (inc.I.voci ? 'Qualcuno, da qualche parte, sta dicendo di no al posto tuo.' : 'Il re garante sta rispondendo per voi.') : 'Il Registro si chiude. Fra poco potete riprovare.' });
    if (inc.m.esaFaccia === p.id) this.rompiSpecchio(inst, false);
    if (!this.viviInc(inst).length) return this.tuttiCaduti(inst);
    let s;
    if (inc.id === 'omote') s = this.doppioInc(inst, p, true);
    else {
      const volte = inc.id === 'tegata' ? (inc.cadute.get(p.id) || 0) : 0;          // il pugno di Tegata stringe di più a ogni caduta della stessa persona, e tanto più quante sono le mani che possono aprirlo (in tre, col guaritore, diventava una spirale)
      inc.cadute.set(p.id, volte + 1);
      s = this.servoInc(inst, { nanashi: 'esa_tavoletta', tegata: 'esa_pugno' }[inc.id] || 'esa_pegno', p.x - inst.ox, p.z - inst.oz, 0.22, 0.75 * Math.min(1 + 0.5 * inc.n, 1 + 0.1 * inc.n * volte));
      s.name = { nanashi: `Tavoletta di ${p.name}`, tegata: `Il pugno che tiene ${p.name}` }[inc.id] || `La parola di ${p.name}`; s.pegno = p.id; s.vis = (s.vis || 0) + 1;
    }
    inc.pegni.set(p.id, s.id);
    for (const q of this.viviInc(inst)) this.send(q, { t: 'notice', m: `${p.name} è a terra: riscattate ${inc.I.pegno}!` });
  },

  riscatta(inst, pid, x, z, quanta = 0.55) {
    const q = this.ents.get(pid);
    inst.inc.pegni.delete(pid);
    if (!q || !q.dead || q.inst !== inst.id) return;
    const [wx, wz] = this.liberoProva(inst, x, z, 0.6);
    q.x = wx; q.z = wz; q.dead = false; q.hp = Math.max(1, Math.round(q.maxHp * quanta)); q.lastCombat = 0; q.incSalvo = NOW() + 2500; q.incX = undefined;
    if (q.rtype === 'mana') q.res = Math.round(q.rmax * 0.6);
    this.touch(q); q.selfDirty = true;
    this.send(q, { t: 'pos', x: r1(q.x), z: r1(q.z), alive: 1 });
    this.fx(q, { k: 'tp', s: q.id });
  },

  // Tutti a terra: risponde il re garante, finché può; poi si ricomincia da capo.
  tuttiCaduti(inst) {
    const inc = inst.inc, resta = inc.garanzie, da = inc.stato;
    inc.stato = 'caduti';
    const m = inc.m, fase = inc.fase, bordo = inc.bordo, margine = inc.margine, nomi = inc.nomi, finale = inc.finale, strappo = inc.strappo, bocca = inc.bocca, epoca = inc.epoca + 1;
    const dove = () => [inst.ox + (strappo ? (Math.random() < 0.5 ? -1 : 1) * caso(5, 10) : inst.dg.spawn[0] + caso(-4, 4)), inst.oz + inst.dg.spawn[1] + caso(-1, 1)];          // col foglio spaccato ci si rialza di qua o di là, non nel mezzo
    this.pulisciIncursione(inst);
    if (resta > 0 && da === 'lotta') {
      inc.garanzie--;
      const quale = inc.vociUsate || 0, voce = inc.I.voci ? inc.I.voci[quale % inc.I.voci.length] : null;          // con Tegata il re non può garantire: rialzano quelli che hanno detto di no. Il conto (`vociUsate`) non riparte a ogni tentativo: ogni volta parla qualcuno che non si era ancora sentito
      inc.vociUsate = quale + 1;
      this.instBroadcast(inst, { t: 'notice', m: voce ? `${voce[0]}: «${voce[1]}»` : 'Una voce dal fondo del lago: «Rispondo io per loro.»' });
      inst.timers.push({ at: NOW() + 4200, fn: () => {
        if (inc.epoca !== epoca || inst.done) return;
        for (const q of this.instMembers(inst)) this.riscatta(inst, q.id, ...dove(), 0.9);
        if (!inc.I.voci) { m.hp = Math.min(m.maxHp, m.hp + Math.round(m.maxHp * 0.05)); this.touch(m); }          // a Tegata quello che si è levato resta levato: sennò le voci in più si annullavano da sole
        Object.assign(inc, { stato: 'lotta', fase, bordo, margine, nomi, finale, strappo: strappo ? NOW() : 0, bocca: bocca ? { at: NOW() + 5200, n: Math.max(0, bocca.n - 3) } : null, prossima: NOW() + 4000, colpoAt: NOW() + 3000, giro: finale ? -1 : 1 });
        if (bordo) this.dici(inst, 'bordo', bordo);
        if (nomi) this.dici(inst, 'nomi', { v: 1 });
        this.sendTrialState(inst);
      } });
    } else {
      inc.tentativi++;
      this.instBroadcast(inst, { t: 'notice', m: inc.I.voci && inc.tentativi < inc.I.voci.length ? `Il Foglio è ancora bianco. Ma qualcuno vi ha sentito: la prossima volta a rialzarvi saranno in ${['', 'uno', 'due', 'tre', 'quattro', 'cinque', 'sei', 'sette', 'otto', 'nove', 'dieci'][1 + inc.tentativi]}.` : `${inc.I.chi} chiude il Registro. Il conto resta aperto: potete riprovare.` });
      this.dici(inst, 'gesto', { g: 'vittoria', ms: 4000 });
      inst.timers.push({ at: NOW() + 6000, fn: () => {
        if (inc.epoca !== epoca || inst.done) return;
        for (const q of this.instMembers(inst)) this.riscatta(inst, q.id, inst.ox + inst.dg.spawn[0] + caso(-4, 4), inst.oz + inst.dg.spawn[1] + caso(-1, 1), 1);
        this.azzeraIncursione(inst);
        this.dici(inst, 'fase', { f: 0, nome: '' });
        this.sendTrialState(inst);
      } });
    }
  },

  rompiSpecchio(inst, premio) {
    const inc = inst.inc;
    inc.m.esaFaccia = 0;
    for (const id of [...inst.mobs]) { const s = this.ents.get(id); if (s && s.specchio && s.hp > 0) { this.remove(s); inst.mobs.delete(id); } }
    this.dici(inst, 'faccia', { v: 4, nome: '' });
    if (premio) this.barcollaInc(inst, 7, 'Lo specchio va in pezzi, e la faccia con lui: adesso!');
  },

  // Un mostro dello scontro è caduto (da trialMobDied).
  incursioneMorto(inst, m) {
    const inc = inst.inc;
    if (m === inc.m) return this.vinciIncursione(inst);
    if (m.pegno) return this.riscatta(inst, m.pegno, m.x, m.z);
    if (m.specchio) return this.rompiSpecchio(inst, true);
    if (m.filo) { this.dici(inst, 'filo', { s: m.filo, d: 0 }); return; }
    if (m.tavoletta && inc.registro) {
      if (m.giusta) { this.chiudiRegistro(inst); return this.barcollaInc(inst, 6, 'Il nome torna a chi appartiene: perde il segno!'); }
      inc.registro.tav = inc.registro.tav.filter(id => id !== m.id);
      for (const q of this.viviInc(inst)) this.colpoInc(inst, q, 0.10, 'anima');
      const a = this.servoInc(inst, 'esa_anima', (m.x - inst.ox) * 1.25, (m.z - inst.oz) * 1.25, 0.25, 0.42); a.anima = 1;
      this.instBroadcast(inst, { t: 'notice', m: `«${m.name}» non era quello giusto.` });
    }
  },

  // ------------------------------------------------------------ la vittoria
  vinciIncursione(inst) {
    const inc = inst.inc, I = inc.I, t = NOW(), sec = Math.max(1, Math.round((t - inc.da) / 1000));
    const m = inc.m, ultimo = inc.id === 'tegata', finali = ultimo ? this.finaliTegata(inst) : null;          // prima di pulire: le risposte se ne vanno con la domanda
    this.pulisciIncursione(inst);
    inst.done = true; inst.bossDead = true; inc.stato = 'finita'; inst.closeAt = t + (ultimo ? 200000 : 90000);
    for (const q of this.instMembers(inst)) if (q.dead) this.riscatta(inst, q.id, q.x, q.z, 0.6);
    const mm = Math.floor(sec / 60), ss = String(sec % 60).padStart(2, '0');
    this.dici(inst, 'vinta', { id: inc.id, sec, sa: inc.sangue ? 1 : 0, ...(ultimo ? { finali, chi: this.instMembers(inst).map(q => q.name) } : {}) });
    this.instBroadcast(inst, { t: 'notice', m: { omote: 'La ruota si ferma. Le facce tornano a casa, una alla volta.', nanashi: 'Le tavolette si voltano da sole: dietro non c\'è scritto niente.', kotoba: 'La campana si apre in due. Dentro c\'era una parola sola, ed era tua.' }[inc.id] || '' });
    for (const q of this.instMembers(inst)) this.premiIncursione(q, inc.id, sec, inc.sangue);
    if (ultimo && !inc.vociUsate && !inc.tentativi) for (const q of this.instMembers(inst)) this.daiTitolo(q, 'mano_ferma');          // al primo colpo, e senza che nessuno li rialzasse
    this.casataFatto(this.instMembers(inst), ONORI.esattore, { esattore: 1 }, `il conto con ${I.chi} è chiuso`);          // server/casata.js
    const nomi = this.instMembers(inst).map(q => q.name);
    this.broadcast({ t: 'sys', m: `${nomi.join(', ')} ${nomi.length > 1 ? 'hanno' : 'ha'} ${ultimo ? 'risposto a Tegata' : `chiuso il conto con ${I.chi}`}${inc.sangue ? ', col sangue,' : ''} in ${mm}:${ss}.` });
    m.removeAt = t + (ultimo ? 190000 : 6000);          // l'ultimo resta finché il finale non l'ha guardato bruciare
    this.sendTrialState(inst);
  },

  premiIncursione(q, id, sec, sangue = false) {
    const P = { ...PREMI_INCURSIONE, ...(id === 'tegata' ? PREMI_INCURSIONE.tegata : {}), ...(sangue ? PREMI_INCURSIONE.sangue : {}) }, I = INCURSIONI[id], oggi = Math.floor(NOW() / 86400000), got = [];
    const v = (q.ch.incursioni = q.ch.incursioni || {})[id] || { n: 0, tempo: 0, giorno: 0 };
    // col sangue il premio pieno del giorno è un altro: chi ha già vinto oggi con l'inchiostro lo prende lo stesso
    const piena = (sangue ? v.sgiorno : v.giorno) !== oggi, k = piena ? 1 : P.ripetuta;
    q.ch.incursioni[id] = sangue ? { ...v, sn: (v.sn || 0) + 1, stempo: v.stempo ? Math.min(v.stempo, sec) : sec, sgiorno: oggi } : { ...v, n: v.n + 1, tempo: v.tempo ? Math.min(v.tempo, sec) : sec, giorno: oggi };
    const give = (oid, n = 1, pezzo = null) => { const left = this.addItem(q, oid, n, 0, pezzo); if (left) { if (pezzo) this.dropInstance(pezzo, q.x, q.z, q.id); else this.spawnDrop(oid, left, q.x, q.z, q.id); } };
    for (let i = 0; i < (piena ? P.pezzi : 1); i++) {
      const r = Math.max(rollRarity('boss'), piena && i === 0 ? P.rarita + 1 : P.rarita), it = this.premioEquip(q, Math.max(P.livPezzi, Math.min(q.lvl + 2, 80)), null, r) || this.premioEquip(q, 45, null, r);
      if (it) { give(it.id, 1, it); got.push(`${ITEMS[it.id].name} (${RARITIES[r].name})`); }
    }
    const unico = piena && this.premioUnico(q, I.boss, sangue);          // i pezzi unici: shared/unici.js
    if (unico) { give(unico.id, 1, unico); got.unshift(`${ITEMS[unico.id].name} (${RARITIES[unico.r].name})`); this.broadcast({ t: 'sys', m: `${q.name} ha ottenuto un pezzo unico: ${ITEMS[unico.id].name}!` }); }
    give(I.trofeo, 1); got.push(ITEMS[I.trofeo].name);
    const ess = Math.max(1, Math.round(P.essenze * k)); give('essenza_celeste', ess); got.push(`Essenza Celeste x${ess}`);
    if (piena) {
      give('pietra_affinamento', P.pietre); got.push(`Pietra dell'Affinamento x${P.pietre}`);
      const gemme = Object.keys(GEM_TYPES), g = `gemma_${scegli(gemme)}_${P.gemma}`; if (ITEMS[g]) { give(g); got.push(ITEMS[g].name); }
    }
    const tael = Math.round(caso(...MOBS[I.boss].tael) * k); q.ch.tael += tael; got.push(`${tael.toLocaleString('it-IT')} tael`);
    this.gainExp(q, Math.round(expToNext(q.lvl) * P.esp * k));
    const titolo = sangue ? I.sangue.titolo : I.titolo;
    if (!this.titoliDi(q.ch).includes(titolo)) { q.ch.titoli = [...(q.ch.titoli || []), titolo]; this.sys(q, `Nuovo titolo: «${TITOLI[titolo].nome}». Sceglilo dalla finestra delle Imprese ({imprese}).`); }
    q.selfDirty = true; q.invDirty = true;
    this.send(q, { t: 'dg_reward', got, inc: 1 });
  },

  // ------------------------------------------------------------ lo stato, due volte al secondo
  statoIncursione(inst) {
    const inc = inst.inc, m = inc.m, t = NOW();
    this.instBroadcast(inst, { t: 'boss', id: m.id, ty: m.type, n: m.name, hp: Math.round(m.hp), mhp: m.maxHp, f: inc.fase, sc: 0, fu: inc.furia ? 1 : 0, fuS: inc.stato === 'lotta' && !inc.furia ? Math.max(0, Math.round(inc.I.furiaS + (inc.sangue ? SANGUE.furia : 0) - (t - inc.da) / 1000)) : -1, mondo: 0, sa: inc.sangue ? 1 : 0 });
    this.instBroadcast(inst, {
      t: 'inc', k: 'stato', id: inc.id, st: inc.stato, f: inc.fase, sa: inc.sangue ? 1 : 0, gar: inc.garanzie, ten: inc.tentativi, sec: inc.da ? Math.round((t - inc.da) / 1000) : 0, chiude: inst.closeAt ? Math.max(0, inst.closeAt - t) : 0,
      chi: this.instMembers(inst).map(q => ({ id: q.id, n: q.name, cls: q.cls, lvl: q.lvl, hp: Math.round(q.hp), mhp: q.maxHp, dead: q.dead ? 1 : 0, x: r1(q.x - inst.ox), z: r1(q.z - inst.oz) })),
    });
  },

  // /incursione fase 2 · vita 40 · mossa artigli     (Game Master, dentro l'arena: per provare un pezzo dello scontro)
  provaIncursione(p, che, a) {
    const inst = this.instances.get(p.inst), inc = inst && inst.inc;
    if (!inc) return this.err(p, 'Non sei in un\'incursione');
    if (inc.stato === 'attesa') { inc.stato = 'lotta'; inc.da = NOW(); }
    if (che === 'domanda') { if (!inc.m.nonCade) return this.err(p, 'La domanda la fa solo Tegata'); inc.m.hp = 1; return this.touch(inc.m); }
    if (che === 'mossa') {
      if (!this['m_' + a]) return this.err(p, `Mosse: ${[...new Set(GIRI[inc.id].flat())].join(', ')}`);
      const dura = this['m_' + a](inst, NOW()) || 0;
      inc.prossima = NOW() + dura + 60000;
      return;
    }
    const F = inc.fasi, parte = che === 'fase' ? Math.max(0.02, F[Math.max(0, Math.min(F.length - 1, (parseInt(a, 10) || 1) - 1))].sotto - 0.01) : Math.max(0.0005, Math.min(1, (parseFloat(a) || 100) / 100));
    inc.m.hp = Math.round(inc.m.maxHp * parte); this.touch(inc.m); inc.prossima = NOW() + 1500;
    if (che === 'vita') {           // senza il passaggio di fase: ci si trova già dentro
      inc.fase = Math.max(0, F.filter(f => parte < f.sotto).length - 1); inc.giro = 0; inc.m.esaFaccia = 0; inc.m.riduzione = 0; inc.prossima = NOW() + 6000;
      this.dici(inst, 'fase', { f: inc.fase, nome: F[inc.fase].nome });
    }
  },
};

export function installaIncursioni(World) {
  Object.assign(World.prototype, metodi);
  // chi ha firmato insieme sta dalla stessa parte, anche se i regni sono diversi: ci si cura e non ci si colpisce
  const insieme = (a, b) => !!(a.inst && a.inst === b.inst);
  const { canAttack, alleato, mitigate } = World.prototype;
  World.prototype.canAttack = function (a, b) { return b && b.kind === 'player' && a.kind === 'player' && insieme(a, b) ? false : canAttack.call(this, a, b); };
  World.prototype.alleato = function (p, q) { return q && q.kind === 'player' && insieme(p, q) ? true : alleato.call(this, p, q); };
  // la faccia di qualcuno: quello non gli fa niente
  World.prototype.mitigate = function (tgt, dmg, src) { return tgt.esaFaccia && src && src.id === tgt.esaFaccia ? { dmg: 0, ab: dmg } : mitigate.call(this, tgt, dmg, src); };
}

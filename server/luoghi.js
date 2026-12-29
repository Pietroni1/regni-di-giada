// Le cose da fare nei luoghi del mondo aperto (dati in shared/luoghi.js). Metodi aggiunti a World (installaLuoghi in
// fondo a server/world.js), come server/mappe.js.
//
//  · I `punti` dei luoghi (fuochi, altare, bracieri) sono entità di tipo PNG: ci si parla come con un personaggio
//    (messaggio `npc`), e il loro stato `st` arriva al client nelle info (0 spento, 1 acceso, 2 braci).
//  · FUOCHI (ruolo «falo»): chi sta entro RIPOSO.raggio metri, fuori dal combattimento, recupera in fretta vita e
//    Mana; dopo RIPOSO.dopoS secondi è «Ben riposato». Parlando col fuoco lo si sceglie come punto di rinascita
//    (`ch.falo`: vale solo per chi cade nel mondo aperto; messaggio `dead` con `falo`, rinascita `mode: 'falo'`).
//  · ALTARE del Santuario: un'offerta in tael (per livello) dà il «Favore delle Campanelle». Si chiede conferma:
//    il primo tocco dice quanto costa, il secondo (entro 20 s) paga.
//  · BRACIERI del Tempio: accesi tutti e tre (restano accesi `accesoS` secondi) destano il custode al centro del
//    cerchio. Abbattuto, lascia a ciascuno di chi l'ha combattuto un pezzo della sua classe e i bracieri restano
//    braci per `riposoS` secondi; se nessuno lo affronta per `pazienzaS` secondi torna alla pietra.
//  · Gli effetti dei luoghi (BUFFS con `luogo: true`) si perdono cadendo e si ritrovano rientrando in gioco
//    (`ch.favori`: id → scadenza).
import { LUOGHI, luogoMondo, RIPOSO, FRASI_VETERANO, RIMEDIO_VETERANO } from '../shared/luoghi.js';
import { BUFFS, MOBS, NPC_ROLES } from '../shared/data.js';
import { DUNGEON_X } from '../shared/world.js';

const NOW = () => Date.now();
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const PASSO_MS = 1000;
const LIV_PREMIO = 25;                 // livello dei pezzi lasciati dal custode del Tempio
const RARITA_PREMIO = [[1, 0.55], [2, 0.33], [3, 0.12]];   // Pregiato, Raro, Epico

const metodi = {
  initLuoghi() {
    this.fuochi = [];      // entità dei fuochi
    this.riti = [];        // { l, bracieri, stato: 'freddo' | 'desto' | 'riposo', fino, mob, visto }
    this._luoghiT = 0;
    for (const l of LUOGHI) {
      const bracieri = [];
      for (const q of l.punti || []) {
        const c = luogoMondo(l, q.x, q.z);
        const e = this.add({ kind: 'npc', role: q.ruolo, kingdom: '', name: q.nome || NPC_ROLES[q.ruolo].name, x: c.x, z: c.z, r: l.rot, luogo: l.id, st: q.ruolo === 'falo' ? 1 : 0, tg: q.tg || 0, fino: 0 });
        if (q.ruolo === 'falo') this.fuochi.push(e);
        if (q.ruolo === 'braciere') bracieri.push(e);
      }
      if (l.rito) this.riti.push({ l, bracieri, stato: 'freddo', fino: 0, mob: null, visto: 0 });
      for (const b of l.branchi || []) { const c = luogoMondo(l, b.x, b.z); this.addBranco(b.tipi, c.x, c.z); }
    }
  },

  // Lo stato di un punto è cambiato: ai client va rimandata l'info intera (`vis`), non solo la posizione.
  cambia(e) { e.vis++; this.touch(e); },

  // Il fuoco scelto da un personaggio (o null): l'entità, se esiste ancora.
  faloDi(p) {
    const id = p.ch.falo;
    return id ? this.fuochi.find(f => f.luogo === id) || null : null;
  },
  // Si può rinascere al fuoco? Solo se si è caduti nel mondo aperto (non nelle Prove, nelle mappe lontane, nell'arena).
  faloPerRinascere(p) {
    return !p.inst && p.x < DUNGEON_X ? this.faloDi(p) : null;
  },

  // Un effetto dei luoghi: come addBuff, ma la scadenza si salva col personaggio.
  mettiFavore(p, id) {
    this.addBuff(p, id, 1, true);
    (p.ch.favori || (p.ch.favori = {}))[id] = NOW() + BUFFS[id].dur * 1000;
    p.selfDirty = true;
  },
  // All'ingresso: gli effetti dei luoghi non ancora scaduti tornano.
  luoghiEntra(p) {
    const t = NOW(), f = p.ch.favori;
    if (p.ch.falo && !this.faloDi(p)) delete p.ch.falo;
    if (!f) return;
    for (const id of Object.keys(f)) {
      const def = BUFFS[id];
      if (!def || !def.luogo || f[id] < t + 5000) { delete f[id]; continue; }
      const stats = {};
      for (const k in def.stats || {}) stats[k] = def.stats[k][0];
      p.buffs = p.buffs.filter(b => b.id !== id);
      p.buffs.push({ id, stats, until: f[id] });
    }
    this.recalc(p);
  },
  // Chi cade perde i favori dei luoghi.
  luoghiCaduto(p) { if (p.ch.favori) delete p.ch.favori; },

  // Parlare con un punto di un luogo (o col veterano del bivacco). true = fatto, il resto di onNpc non serve.
  luoghiPng(p, n) {
    if (n.role === 'falo') return this.toccaFalo(p, n), true;
    if (n.role === 'altare') return this.toccaAltare(p, n), true;
    if (n.role === 'braciere') return this.toccaBraciere(p, n), true;
    if (n.role === 'veterano') {
      // il rimedio dei Senza Nome (missione n03): stavolta il racconto lo finisce
      if (p.ch.mis && p.ch.mis.att && p.ch.mis.att.n03 && p.ch.mis.att.n03.p[0] < 1) {
        this.missioniPng(p, n);
        this.send(p, { t: 'dialog', npc: n.id, n: `${n.name} — ${NPC_ROLES.veterano.title}`, m: RIMEDIO_VETERANO });
        return true;
      }
      p.fraseVet = ((p.fraseVet ?? -1) + 1) % FRASI_VETERANO.length;
      this.send(p, { t: 'dialog', npc: n.id, n: `${n.name} — ${NPC_ROLES.veterano.title}`, m: FRASI_VETERANO[p.fraseVet] });
      return true;
    }
    return false;
  },

  toccaFalo(p, n) {
    const l = LUOGHI.find(q => q.id === n.luogo);
    if (p.ch.falo === n.luogo) return this.sys(p, `${l.nome}: è già il tuo fuoco. Restagli accanto, fuori dal combattimento, per riprendere le forze.`);
    p.ch.falo = n.luogo;
    p.selfDirty = true;
    this.fx(n, { k: 'luogo', a: 'falo', s: n.id });
    this.send(p, { t: 'notice', m: `Il fuoco ti riconosce: se cadi nel mondo aperto potrai rinascere qui (${l.nome}).` });
  },

  toccaAltare(p, n) {
    const l = LUOGHI.find(q => q.id === n.luogo), o = l.offerta, t = NOW();
    const def = BUFFS[o.buff], costo = o.taelPerLivello * p.lvl;
    const gia = p.buffs.find(b => b.id === o.buff);
    if (gia && gia.until - t > def.dur * 1000 * 0.8) return this.sys(p, 'Le campanelle tacciono: il favore che porti è ancora fresco.');
    if (!(p.offerta && p.offerta.id === n.id && t - p.offerta.t < 20000)) {
      p.offerta = { id: n.id, t };
      return this.send(p, { t: 'dialog', npc: n.id, n: `${n.name} — ${l.nome}`, m: `Una cassa per le offerte, annerita dall'incenso. Chi lascia ${costo} tael riceve il ${def.name} per ${Math.round(def.dur / 60)} minuti: più tael e più bottino dai mostri. Chi cade lo perde.\n\nTocca di nuovo l'altare per lasciare l'offerta.` });
    }
    p.offerta = null;
    if (p.ch.tael < costo) return this.err(p, `Servono ${costo} tael per l'offerta`);
    p.ch.tael -= costo;
    this.mettiFavore(p, o.buff);
    this.fx(n, { k: 'luogo', a: 'offerta', s: n.id, d: p.id });
    this.send(p, { t: 'notice', m: `Le campanelle rispondono: ${def.name} per ${Math.round(def.dur / 60)} minuti.` });
  },

  toccaBraciere(p, n) {
    const rito = this.riti.find(r => r.bracieri.includes(n)), t = NOW();
    if (!rito) return;
    const d = MOBS[rito.l.rito.mostro];
    if (rito.stato === 'riposo') return this.sys(p, `Braci ancora calde: il rito è stato compiuto da poco. Torna fra ${Math.max(1, Math.ceil((rito.fino - t) / 60000))} min.`);
    if (rito.stato === 'desto') return this.sys(p, `${d.name} è già desto.`);
    if (n.st === 1) return this.sys(p, 'Questo braciere arde già.');
    n.st = 1; n.fino = t + rito.l.rito.accesoS * 1000; this.cambia(n);
    this.fx(n, { k: 'luogo', a: 'braciere', s: n.id });
    const accesi = rito.bracieri.filter(b => b.st === 1).length;
    if (accesi < rito.bracieri.length) return this.sys(p, `Il braciere si accende di una fiamma fredda (${accesi} di ${rito.bracieri.length}). Accendili tutti prima che si spengano.`);
    // tutti accesi: il custode si desta al centro del cerchio
    const c = luogoMondo(rito.l, rito.l.rito.x, rito.l.rito.z);
    const m = this.spawnMob(rito.l.rito.mostro, c.x, c.z, null, false);
    m.r = rito.l.rot; m.rito = rito.l.id;
    rito.stato = 'desto'; rito.mob = m; rito.visto = t;
    for (const b of rito.bracieri) b.fino = Infinity;
    this.fx(m, { k: 'luogo', a: 'desto', s: m.id });
    for (const q of this.players) if (dist(q, m) < 70) this.send(q, { t: 'notice', m: `I tre bracieri ardono. ${d.name} si desta!` });
  },

  // Il custode del rito è caduto: bracieri in braci, un pezzo della propria classe a chi l'ha combattuto.
  luoghiMorte(m, killer) {
    if (!m.rito) return;
    const rito = this.riti.find(r => r.mob === m);
    if (!rito) return;
    const t = NOW();
    rito.stato = 'riposo'; rito.fino = t + rito.l.rito.riposoS * 1000; rito.mob = null;
    for (const b of rito.bracieri) { b.st = 2; b.fino = 0; this.cambia(b); }
    const visti = new Set();
    for (const pid of m.aggro.keys()) {
      const q = this.ents.get(pid);
      if (!q || q.kind !== 'player') continue;
      const compagni = q.party && this.parties.get(q.party) ? this.parties.get(q.party).members.map(id => this.ents.get(id)) : [q];
      for (const c of compagni) if (c && c.kind === 'player' && c.online && dist(c, m) <= 60) visti.add(c);
    }
    if (killer && killer.kind === 'player') visti.add(killer);
    for (const q of visti) {
      let r = Math.random(), rar = RARITA_PREMIO[0][0];
      for (const [id, peso] of RARITA_PREMIO) { if ((r -= peso) <= 0) { rar = id; break; } }
      const pezzo = this.premioEquip(q, LIV_PREMIO, undefined, rar);
      if (pezzo) this.dropInstance(pezzo, m.x + (Math.random() - 0.5) * 3, m.z + (Math.random() - 0.5) * 3, q.id, true);
      this.send(q, { t: 'notice', m: `${m.name} torna alla pietra. I bracieri si spengono.` });
    }
  },

  tickLuoghi(t) {
    if (t - this._luoghiT < PASSO_MS) return;
    this._luoghiT = t;
    // riposo accanto ai fuochi
    for (const p of this.players) {
      if (p.dead || p.inst || p.x > DUNGEON_X) { p.riposo = 0; continue; }
      const vicino = t - (p.lastCombat || 0) > RIPOSO.quieteMs && this.fuochi.some(f => dist(f, p) <= RIPOSO.raggio);
      if (!vicino) { p.riposo = 0; continue; }
      p.riposo = (p.riposo || 0) + 1;
      if (p.hp < p.maxHp) { p.hp = Math.min(p.maxHp, p.hp + p.maxHp * RIPOSO.pctS / 100); this.touch(p); p.resDirty = true; }
      if (p.rtype === 'mana' && p.res < p.rmax) { p.res = Math.min(p.rmax, p.res + p.rmax * RIPOSO.pctS / 100); p.resDirty = true; }
      if (p.riposo === 1) this.sys(p, 'Ti scaldi al fuoco: le forze tornano.');
      if (p.riposo >= RIPOSO.dopoS) {
        const b = p.buffs.find(q => q.id === RIPOSO.buff);
        if (!b || b.until - t < BUFFS[RIPOSO.buff].dur * 1000 * 0.9) {
          const prima = !b;
          this.mettiFavore(p, RIPOSO.buff);
          if (prima) this.send(p, { t: 'notice', m: `${BUFFS[RIPOSO.buff].name}: ${BUFFS[RIPOSO.buff].desc}` });
        }
      }
    }
    // riti dei bracieri
    for (const rito of this.riti) {
      if (rito.stato === 'freddo') {
        for (const b of rito.bracieri) if (b.st === 1 && t > b.fino) { b.st = 0; this.cambia(b); }
      } else if (rito.stato === 'riposo') {
        if (t > rito.fino) { rito.stato = 'freddo'; for (const b of rito.bracieri) { b.st = 0; this.cambia(b); } }
      } else if (rito.stato === 'desto') {
        const m = rito.mob;
        if (!m || !this.ents.has(m.id)) {
          // sparito senza passare da luoghiMorte (non dovrebbe): si ricomincia
          rito.stato = 'freddo'; rito.mob = null;
          for (const b of rito.bracieri) { b.st = 0; b.fino = 0; this.cambia(b); }
          continue;
        }
        if (m.hp <= 0) continue;
        if (m.target || [...this.players].some(q => !q.dead && dist(q, m) < 60)) rito.visto = t;
        if (t - rito.visto > rito.l.rito.pazienzaS * 1000) {
          this.fx(m, { k: 'luogo', a: 'pietra', s: m.id });
          this.remove(m);
          rito.stato = 'freddo'; rito.mob = null;
          for (const b of rito.bracieri) { b.st = 0; b.fino = 0; this.cambia(b); }
        }
      }
    }
  },

  // GM: /rito [pronto] — stato dei riti; «pronto» azzera l'attesa.
  comandoLuoghi(p, cmd, a) {
    if (cmd !== 'rito') return false;
    if (!p.gm) return false;
    for (const rito of this.riti) {
      if (a[0] === 'pronto' && rito.stato === 'riposo') { rito.stato = 'freddo'; for (const b of rito.bracieri) { b.st = 0; this.cambia(b); } }
      this.sys(p, `${rito.l.nome}: ${rito.stato}, bracieri ${rito.bracieri.map(b => b.st).join(' ')}.`);
    }
    return true;
  },
};

export function installaLuoghi(World) {
  Object.assign(World.prototype, metodi);
}

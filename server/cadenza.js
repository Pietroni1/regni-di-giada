// La Cadenza nel server: chi preme quando, che cosa parte, che cosa si guadagna. Metodi aggiunti a World (installaCadenza in fondo a
// server/world.js), come server/mappe.js. Le regole e i numeri stanno in shared/cadenza.js, il progetto in note/cadenza.md.
//
// Il giro di una tecnica del tempo globale:
//   · `lancia` la fa partire e segna la **battuta** (`p.battuta`): quando arriva il suo colpo, da quando può partire la prossima;
//   · chi gioca preme la prossima: il messaggio `skill` porta `c`, quanti millisecondi dopo l'inizio della tecnica in corso l'ha premuta
//     **per i suoi occhi** (il server la sente partire prima e arrivare dopo: senza `c` chi ha la linea lenta sarebbe sempre in ritardo);
//   · `premi` giudica, avvisa tutti (`fx` `cad`) e la mette in coda: parte da sé al momento giusto, al millesimo, per lenta che sia la linea.
// Un client (o un bot) che non manda `c` gioca come prima della Cadenza: tempo globale intero, niente Slancio.
import { SKILLS, BUFFS, ITEMS, SLANCIO, PTS_MAX } from '../shared/data.js';
import { CADENZA, battuta, battutaScatto, giudica, attesa, lancioSvelto } from '../shared/cadenza.js';

const NOW = () => Date.now();
const NUOVA_FRASE = 900;          // ms oltre il tempo globale: chi riprende dopo una pausa comincia una frase nuova
const VICINO = 1500;              // ms fra due barcollate: due zone che scoppiano insieme fanno barcollare una volta sola
const MIRATE = ['strike', 'aoe_target', 'debuff', 'taunt'];

const metodi = {
  armaDi(p) { const w = p.ch.equip.weapon; return w ? ITEMS[w.id].wt : 'fists'; },

  // ------------------------------------------------------------ la premuta
  // Una tecnica del tempo globale premuta a tecnica in corso (o da fermi). I controlli di onSkill sono già passati.
  premi(p, sid, tid, visto) {
    const t = NOW(), b = p.battuta;
    if (p.coda) {                                  // già premuta in questa battuta: si può cambiare tecnica, non il giudizio…
      const q = p.coda;
      q.ancora = q.sid === sid ? (q.ancora || 0) + 1 : 0;
      q.sid = sid; q.tid = tid; q.varco = this.varcoDi(p, SKILLS[sid], tid);
      if (q.come !== 'x' && b && b.sid && q.ancora >= CADENZA.ripete) {          // … ma chi continua a battere lo stesso tasto lo sta pestando
        q.come = 'x'; p.comeEra = 'x';
        q.at = Math.max(t, b.t0 + attesa(b, 'x'));
        this.segnaTempo(p, 'x', sid, q.at - t);
        this.alMomento(p, q.at - t);
      }
      return;
    }
    if (!b || (t > b.t0 + b.pieno + NUOVA_FRASE && !p.casting)) {
      p.frase = t < (p.fraseFino || 0) ? p.frase + 1 : 1;          // la prima dopo una pausa apre una frase nuova; dopo un contrattempo continua quella
      p.comeEra = '';                              // … e non ha niente su cui andare a tempo
      return this.lancia(p, sid, tid, '');
    }
    const mio = t - b.t0;
    const dopo = mio - visto >= -CADENZA.reteAnticipo && mio - visto <= CADENZA.rete ? visto : mio;
    const come = visto < 0 ? 'l' : giudica(b, dopo, p.comeEra);          // −1: non l'ha premuta la mano adesso (era lontano e si è avvicinato): non si giudica
    p.comeEra = come;
    if (b.scatto && !p.frase) p.frase = come === 'p' || come === 't' ? 0 : 1;          // dopo uno scatto la prima tecnica apre la catena comunque
    const at = Math.max(b.t0 + attesa(b, come), p.cds[sid] || 0, t);
    // il varco si guarda qui e di nuovo quando parte: vale se c'era in uno dei due istanti (fra l'uno e l'altro il nemico può aver finito di caricare)
    const varco = come === 'p' || come === 't' ? this.varcoDi(p, SKILLS[sid], tid) : '';
    this.segnaTempo(p, come, sid, at - t, varco);
    if (at <= t + 3 && !p.casting) return this.lancia(p, sid, tid, come, varco);
    p.coda = { sid, tid, come, at, varco };
    this.alMomento(p, at - t);
  },

  // Il giro del mondo passa ogni 50 ms: le tecniche in coda e i lanci che finiscono hanno la loro sveglia, sennò il passo sarebbe zoppo.
  alMomento(p, ms) {
    setTimeout(() => { if (p.online && !p.dead) try { this.cadenzaOra(p, NOW()); } catch (e) { console.error('Errore nella Cadenza:', e); } }, Math.max(0, ms));
  },

  // Da updatePlayer e dalla sveglia: finisce il lancio, poi parte la tecnica in coda.
  cadenzaOra(p, t) {
    if (p.casting && t >= p.casting.until) {
      const c = p.casting;
      p.casting = null;
      this.send(p, { t: 'castend', ok: 1 });
      p.come = c.come || ''; p.varco = c.varco || '';
      this.resolveSkill(p, c.sid, c.tid, 0, c.peso);
      p.come = ''; p.varco = '';
    }
    if (p.coda && !p.casting && t >= p.coda.at - 1) this.scocca(p);
  },

  // La tecnica in coda parte. Se intanto il suo bersaglio è caduto passa a chi ci sta già combattendo, il più vicino.
  scocca(p) {
    const q = p.coda, sk = SKILLS[q.sid], t = NOW();
    p.coda = null;
    const lvl = this.lvlOf(p, q.sid);
    if (!lvl || p.mounted) return this.skfail(p, q.sid);
    if (p.stunUntil > t) return this.skfail(p, q.sid, 'Stordimento: aspetta che passi');
    if ((p.cds[q.sid] || 0) > t + 150) return this.skfail(p, q.sid);
    if (MIRATE.includes(sk.type) && !this.canAttack(p, this.ents.get(q.tid))) q.tid = this.ilPiuAddosso(p, sk);
    const chk = this.checkSkill(p, sk, lvl, q.tid);
    if (chk.err) return this.skfail(p, q.sid, q.tid ? chk.err : '');
    this.lancia(p, q.sid, q.tid, q.come, q.varco);
  },

  // Il nemico più vicino a portata che ce l'ha già con p (mai uno che non c'entra: non si svegliano altri branchi).
  ilPiuAddosso(p, sk) {
    const portata = (sk.range === 'weapon' ? p.range : sk.range || 0) + 2;
    let meglio = 0, md = Infinity;
    for (const e of this.ents.values()) {
      if (e.kind !== 'mob' || !this.canAttack(p, e) || !(e.target === p.id || (e.aggro && e.aggro.has(p.id)))) continue;
      const d = Math.hypot(e.x - p.x, e.z - p.z) - this.radiusOf(e);
      if (d <= portata && d < md) { md = d; meglio = e.id; }
    }
    return meglio;
  },

  // Una tecnica del tempo globale parte adesso. `come`: il giudizio della premuta ('' = nessuno); `varco`: la situazione che premia c'era già premendo.
  lancia(p, sid, tid, come, varco = '') {
    const sk = SKILLS[sid], t = NOW(), pieno = this.gcdMs(p);
    p.gcdUntil = t + pieno;
    if (sk.mount) { p.battuta = null; return this.resolveSkill(p, sid, tid, pieno); }          // in sella non c'è Cadenza
    const legata = come === 'p' || come === 't';
    const sveglia = (sk.ruolo === 'accumulo' || sk.base) && p.buffs.some(b => BUFFS[b.id].risveglio && BUFFS[b.id].risveglio.istantanei);
    let lancio = 0, peso = 0;
    if (sk.cast && !sveglia && !this.hasBuffWith(p, 'instant', sid)) {
      ({ ms: lancio, peso } = this.ritmoTecnica(p, sk.cast));
      if (legata) lancio = lancioSvelto(lancio, pieno, p.slancio);
    }
    p.battuta = { ...battuta({ sk, arma: this.armaDi(p), pieno, slancio: p.slancio, lancio, legata }), t0: t, sid, preso: true };
    if (lancio) {
      p.casting = { sid, tid, until: t + lancio, x: p.x, z: p.z, peso, come, varco };
      this.send(p, { t: 'cast', s: sid, ms: lancio, gcd: pieno, ba: this.battutaMsg(p) });
      this.fx(p, { k: 'cast', s: p.id, sk: sid, ms: lancio });
      this.alMomento(p, lancio);
      return;
    }
    p.come = come; p.varco = varco;
    this.resolveSkill(p, sid, tid, pieno);
    p.come = ''; p.varco = '';
  },

  // ------------------------------------------------------------ i varchi
  // La situazione che questa tecnica premia (`premia` in SKILLS, VARCHI in shared/cadenza.js) c'è, adesso? Rende il suo nome, o ''.
  varcoDi(p, sk, tid) {
    if (!sk || !sk.premia) return '';
    const t = NOW(), C = CADENZA, e = this.ents.get(tid);
    const nemico = e && (e.kind === 'mob' || e.kind === 'player') && this.canAttack(p, e) ? e : null;
    let si = false;
    switch (sk.premia) {
      case 'carica': si = !!nemico && !!(nemico.cast || nemico.casting); break;
      case 'scoperto': si = !!nemico && (nemico.stunUntil > t || !!nemico.squil); break;
      case 'spalle': si = !!nemico && this.isBehind(p, nemico); break;
      case 'ferito': si = !!nemico && nemico.hp / nemico.maxHp <= C.ferito; break;
      case 'arrivo': si = t - (p.scattoAt || 0) <= C.arrivo; break;
      case 'rivalsa': si = t - (p.presoAt || 0) <= C.rivalsa; break;
      case 'mucchio': { const c = sk.type === 'aoe_self' ? p : nemico; si = !!c && this.hostilesAround(p, c.x, c.z, C.mucchioRaggio).length >= C.mucchio; break; }
      case 'soccorso': { const q = e && e.kind === 'player' && !nemico ? e : this.piuFerito(p, 25); si = !!q && q.hp / q.maxHp <= C.feritoAmico; break; }
    }
    return si ? sk.premia : '';
  },

  // Uno scatto addosso al nemico è già una battuta, se non ce n'è un'altra in corso: la tecnica dopo si preme quando il piede tocca terra.
  arriva(p, sid) {
    const t = NOW(), b = p.battuta;
    p.scattoAt = t;
    if (p.coda || p.casting || (b && t <= b.t0 + b.pieno + NUOVA_FRASE)) return false;
    const s = battutaScatto(sid);
    if (!s) return false;
    p.battuta = { ...s, t0: t, sid, preso: true, scatto: true };
    if (t >= (p.fraseFino || 0)) p.frase = 0;
    p.comeEra = '';
    return true;
  },

  // Un colpo grosso arrivato addosso a chi gioca (anche fermato dallo scudo): per un attimo vale la rivalsa. `quanto` = danno e scudo insieme.
  incassa(p, quanto, grosso) {
    if (p.dead || !(grosso || quanto >= p.maxHp * CADENZA.rivalsaPct / 100)) return;
    p.presoAt = NOW(); p.resDirty = true;
  },
  // Quanto resta della rivalsa, per il client (messaggi `me` e `r`).
  rivalsaMsg(p) { const ms = (p.presoAt || 0) + CADENZA.rivalsa - NOW(); return ms > 0 ? { rv: Math.round(ms) } : {}; },

  // Quello che il client deve sapere della battuta: [arrivo del colpo, passo svelto, passo pieno, quasi, ondate, prima]
  battutaMsg(p) { const b = p.battuta; return b ? [b.segno, b.svelto, b.pieno, b.quasi, b.onde, b.prima] : undefined; },

  // ------------------------------------------------------------ che cosa si guadagna e che cosa si perde
  segnaTempo(p, come, sid, fra, varco = '') {
    const C = CADENZA, bene = come === 'p' || come === 't', era = p.cadenza;
    if (bene && p.battuta.preso) {                 // solo se il colpo su cui si è premuto ha preso qualcuno: non ci si scalda nell'aria
      p.cadenza++; p.frase += varco && SKILLS[sid].ruolo === 'accumulo' ? 1 + C.varcoFrase : 1;          // nel varco un colpo base conta doppio
      this.tacche(p, C.tacche[come]);
      this.tieniCadenza(p);
    } else if (come === 'x') {
      this.primato(p);
      p.cadenza = 0; p.frase = 0; p.fraseFino = 0;
      this.tacche(p, C.tacche.x);
    }
    this.fx(p, { k: 'cad', s: p.id, q: come, n: p.cadenza, f: p.frase, sl: p.slancio, sk: sid, ms: Math.max(0, Math.round(fra)), ...(come === 'x' && era ? { era } : {}), ...(varco ? { v: varco } : {}) });
    p.resDirty = true;
  },

  tacche(p, quante) {
    const prima = p.slancio;
    p.slancio = Math.max(0, Math.min(SLANCIO.max, p.slancio + quante));
    this.tieniSlancio(p);
    if (p.slancio !== prima) this.recalc(p);
  },
  // Un colpo a segno, anche normale, tiene accese le tacche che ci sono; a guadagnarne è solo chi va a tempo.
  tieniSlancio(p) { p.slancioUntil = NOW() + SLANCIO.windowMs; },
  tieniCadenza(p) { p.cadenzaFino = NOW() + CADENZA.tiene; },

  // A ogni giro: la Cadenza si spegne da sola se si smette (in Serie resta viva fra un branco e l'altro).
  tickCadenza(p, t, inSerie) {
    if (p.cadenza > 0 && t > p.cadenzaFino && !inSerie) { this.primato(p); p.cadenza = 0; p.frase = 0; p.resDirty = true; }
  },

  // Il primato di chi gioca resta nel personaggio; si dice quando la Cadenza finisce.
  primato(p) {
    if (p.cadenza < 10 || p.cadenza <= (p.ch.cadenza || 0)) return;
    p.ch.cadenza = p.cadenza;
    this.send(p, { t: 'notice', m: `Nuovo primato: Cadenza ×${p.cadenza}` });
  },

  /** Il finale a tempo chiude la frase: quante note aveva, e quanto vale in più. */
  chiusaDi(p, sk) {
    const come = p.come || '';
    if (!sk.finale || (come !== 'p' && come !== 't')) return null;
    const note = Math.max(0, Math.min(CADENZA.chiusaMax, p.frase - 1));       // l'ultima è il finale stesso
    return note ? { note, pct: note * CADENZA.chiusa + (come === 'p' ? CADENZA.chiusaPrecisa : 0) } : null;
  },

  // Un colpo grosso preso in pieno (le zone che si aprono a terra): la Cadenza si spezza e per un attimo non si lancia niente. Chi è saldo
  // (scudo che regge, Baluardo, pelle di pietra o di bronzo) non barcolla. Riprendersi è una battuta come le altre: chi preme quando
  // il piede torna a terra è già a tempo.
  barcolla(p, assorbito) {
    const t = NOW();
    if (p.dead || t < (p.barcollaAt || 0) + VICINO) return;
    if (assorbito || p.buffs.some(b => BUFFS[b.id].saldo)) return;
    p.barcollaAt = t;
    this.primato(p);
    if (p.casting) this.cancelCast(p);
    const ms = CADENZA.barcolla;
    p.cadenza = 0; p.frase = 0; p.fraseFino = 0; p.coda = null;
    p.gcdUntil = Math.max(p.gcdUntil, t + ms);
    p.battuta = { segno: ms, svelto: ms, pieno: ms, quasi: ms, onde: 1, prima: CADENZA.prima, vel: 1, t0: t, sid: '', preso: true };
    this.tacche(p, -SLANCIO.max);
    this.fx(p, { k: 'cad', s: p.id, q: 'h', n: 0, f: 0, sl: 0, ms });
    this.send(p, { t: 'cd', s: '', ms: 0, gcd: ms, ba: this.battutaMsg(p) });
    p.resDirty = true;
  },

  // Il contrattempo: l'interruzione data all'ultimo istante rivolta il colpo contro chi lo stava dando. `manca` = ms che mancavano al colpo
  // per gli occhi di chi gioca. Vero se è riuscito (e allora l'interruzione torna pronta in metà tempo: resolveSkill).
  contrattempo(p, m, sid, manca) {
    if (!(manca <= CADENZA.contrattempo)) return false;
    const base = Math.max(p.atk, p.matk) * CADENZA.contraccolpo * (1 + p.dmgPct / 100);
    p.cadenza += 2; p.frase = Math.max(1, Math.min(CADENZA.chiusaMax + 1, p.frase + 2));
    p.fraseFino = NOW() + CADENZA.tiene;
    this.tacche(p, SLANCIO.max);
    this.tieniCadenza(p);
    this.fx(m, { k: 'cad', s: p.id, d: m.id, q: 'c', n: p.cadenza, f: p.frase, sl: p.slancio, sk: sid });
    if (m.hp > 0) this.hit(p, m, base, { sk: sid, critPiu: 100, post: m.postMax ? m.postMax * CADENZA.contraPostura : 0 });
    if (m.hp > 0) this.stun(m, CADENZA.contraStun);
    p.pts = Math.min(PTS_MAX, p.pts + 2);
    p.resDirty = true;
    return true;
  },
};

export function installaCadenza(World) {
  Object.assign(World.prototype, metodi);
}

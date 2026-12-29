// Contro un colosso si scorre così. Metodi aggiunti a World (installaGiganti in fondo a server/world.js); numeri in GIGANTI, shared/data.js; il perché in note/combattimento.md.
//
//  · ogni segno a terra di un boss è un «pericolo» (`segna`): il mondo sa dove, quando scoppia, e chi c'era dentro un attimo prima;
//  · PER UN SOFFIO: chi ne esce nell'ultimo istante riparte lanciato (Slancio pieno, scatto pronto), e il colpo dopo lo porta sul boss da molto lontano, più forte;
//  · un colpo che porta dal nemico (siPorta, world.js) non posa mai dentro un segno: gira attorno al boss fino a un posto pulito (`postoPulito`), e se non ce n'è aspetta lo scoppio (`aspetta`);
//  · il boss salta altrove (`salto` nei suoi dati): balzo, carica o miraggio; chi lo insegue ci arriva con un colpo solo;
//  · SQUILIBRATO il boss è a terra: i suoi segni si richiudono, tutti ripartono lanciati, e i finali gli salgono addosso (`scala` in siPorta).
import { GIGANTI, SLANCIO } from '../shared/data.js';
import { heightAt, safeZoneAt } from '../shared/world.js';
import { dentroForma } from '../shared/incursioni.js';

const NOW = () => Date.now();
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const r1 = (v) => Math.round(v * 10) / 10;
const GIRO = [0, 0.45, -0.45, 0.9, -0.9, 1.35, -1.35, 1.8, -1.8, 2.3, -2.3, 2.75, -2.75, Math.PI];      // dove si cerca un posto pulito attorno al boss, dal più vicino a dove si arriva

const metodi = {
  // ------------------------------------------------------------ i segni a terra
  // Un segno che scoppia fra `ms`. `f`: la forma (come `dentroForma`), nelle coordinate del mondo meno `ox`/`oz`. `o.riparo`: ci si salva stando dentro. `o.chi`: segue un giocatore.
  // `o.lancio`: è la mira di quel lancio (m.cast): se viene interrotto non vale più.
  segna(m, f, ms, o = {}) {
    const t = NOW(), z = { f, m, ms, fino: t + ms, ox: o.ox || 0, oz: o.oz || 0, riparo: !!o.riparo, chi: o.chi || 0, lancio: o.lancio || null, inst: m.inst || 0, dentro: new Map(), via: false };
    (this.pericoli || (this.pericoli = [])).push(z);
    return z;
  },

  // Il punto (x, z) è dove quel segno colpirà? `margine` lo allarga.
  colpisceQui(z, x, zz, margine = 0) {
    let f = z.f;
    if (z.chi) { const c = this.ents.get(z.chi); if (!c) return false; f = { ...f, x: c.x - z.ox, z: c.z - z.oz }; }
    return z.riparo ? !dentroForma(f, x - z.ox, zz - z.oz, -margine) : dentroForma(f, x - z.ox, zz - z.oz, margine);
  },

  // Fra quanto scoppia quello che c'è in quel punto (0 = niente). Le pozze che restano a terra valgono come se scoppiassero adesso.
  pericoloIn(p, x, z) {
    const t = NOW(), inst = p.inst || 0;
    let ms = 0;
    for (const q of this.pericoli || []) if (q.fino > t && q.inst === inst && q.chi !== p.id && this.colpisceQui(q, x, z, 0.3)) ms = Math.max(ms, q.fino - t);
    if (ms) return ms;
    for (const q of this.pozze) if (q.fino > t && q.inst === inst && Math.hypot(x - q.x, z - q.z) < q.r + 0.2) return -1;
    const I = inst ? this.instances.get(inst) : null;
    if (I) {
      for (const q of I.hazards) if (q.until > t && Math.hypot(x - q.x, z - q.z) < q.r + 0.2) return -1;
      if (I.inc) for (const q of I.inc.zone) if (q.fino > t && Math.hypot(x - I.ox - q.x, z - I.oz - q.z) < q.r + 0.1) return -1;
    }
    return 0;
  },

  // Dove posarsi attorno a `t`, a `off` metri, arrivando dalla parte `da_lui`: il punto pulito più vicino. null = attorno è tutto segnato.
  postoPulito(p, t, off, da_lui) {
    let ripiego = null;
    for (const g of GIRO) {
      const [x, z] = this.arrivoScatto(p, t.x + Math.sin(da_lui + g) * off, t.z + Math.cos(da_lui + g) * off);
      if (Math.hypot(x - t.x, z - t.z) > off + 0.8) continue;                 // di là c'è un muro
      const q = this.pericoloIn(p, x, z);
      if (!q) return [x, z];
      if (q < 0 && !ripiego) ripiego = [x, z];                                // una pozza: scotta, ma se non c'è altro ci si va
    }
    return ripiego;
  },

  // Quanti millesimi deve aspettare un colpo che porterebbe in mezzo allo scoppio (0 = può partire). Solo i boss: gli altri segni sono piccoli.
  daAspettare(p, sk, t) {
    if (!sk.porta || !t || t.kind !== 'mob' || !t.d.boss || !(this.pericoli || []).length) return 0;
    const raggio = this.radiusOf(t);
    if (dist(p, t) - raggio <= (typeof sk.range === 'number' ? sk.range : p.range) + 0.5) return 0;      // è già sotto: decide lui se restarci
    const off = raggio + (sk.arriva || 1.4), da = Math.atan2(p.x - t.x, p.z - t.z);
    if (this.postoPulito(p, t, off, da)) return 0;
    return this.pericoloIn(p, t.x + Math.sin(da) * off, t.z + Math.cos(da) * off);
  },

  // Da quanti metri un colpo porta da quel nemico: di più dopo un «per un soffio», e verso un boss che è appena saltato via.
  portaDi(p, sk, t) {
    if (!sk.porta) return typeof sk.range === 'number' ? sk.range : 0;
    const ora = NOW();
    return t && t.kind === 'mob' && (p.soffio > ora || (t.saltato || 0) > ora) ? Math.max(sk.porta, GIGANTI.soffio.porta) : sk.porta;
  },

  // A ogni giro: chi sta dentro a un segno, e, quando scoppia, chi ne è appena uscito.
  tickPericoli(t) {
    if (!this.pericoli || !this.pericoli.length) return;
    const S = GIGANTI.soffio, restano = [];
    for (const z of this.pericoli) {
      if (z.via || z.m.hp <= 0 || !this.ents.has(z.m.id) || (z.lancio && z.m.cast !== z.lancio && t < z.fino - 150)) continue;
      const scoppia = t >= z.fino;
      for (const q of this.players) {
        if (q.dead || (q.inst || 0) !== z.inst || (!z.inst && dist(q, z.m) > 60)) continue;
        if (this.colpisceQui(z, q.x, q.z)) { if (!scoppia) z.dentro.set(q.id, t); }
        else if (scoppia && z.dentro.has(q.id) && z.fino - z.dentro.get(q.id) <= S.entro && t - q.lastCombat < 9000) this.perUnSoffio(q);
      }
      if (!scoppia) restano.push(z);
    }
    this.pericoli = restano;
  },

  perUnSoffio(p) {
    const t = NOW(), S = GIGANTI.soffio;
    if (t < (p.soffioProssimo || 0)) return;
    p.soffioProssimo = t + S.ancora;
    p.soffio = t + S.dura;
    this.lanciato(p);
    this.fx(p, { k: 'soffio', s: p.id, ms: S.dura, m: S.porta });
  },

  // Riparte di slancio: Slancio pieno e scatto pronto.
  lanciato(p) {
    this.gainSlancio(p, SLANCIO.max);
    this.scattiPronti(p);
  },

  // I segni di un boss che va a terra si richiudono: quello che doveva scoppiare non scoppia più.
  chiudiPericoli(m) {
    for (const z of this.pericoli || []) if (z.m === m && !z.via) { z.via = true; this.fx(m, { k: 'spegni', x: r1(z.f.x + z.ox), z: r1(z.f.z + z.oz) }); }
    if (m.salto && !m.salto.via) { m.saltoAt = NOW() + m.salto.S.ogni * 0.6; m.salto = null; }
  },

  // Un boss Squilibrato (o un Esattore che barcolla): chi lo stava combattendo riparte lanciato.
  gigantePiegato(m) {
    if (!m.d.boss) return;
    if (!m.d.incursione) this.chiudiPericoli(m);
    for (const q of this.players) if (!q.dead && (m.inst ? q.inst === m.inst : dist(q, m) < 40) && m.aggro.has(q.id)) this.lanciato(q);
  },
  // Da che parte scende chi gli è salito addosso: sull'altro fianco, e dei due quello che chi gioca vede (`vista`: dov'è la sua visuale, la manda col colpo). Dietro al boss sparirebbe.
  scendeDa(p, t) {
    const da = Math.atan2(p.x - t.x, p.z - t.z);
    if (!Number.isFinite(p.vista)) return da + (p.lato = -(p.lato || 1)) * 1.9;
    return Math.cos(da + 1.9 - p.vista) > Math.cos(da - 1.9 - p.vista) ? da + 1.9 : da - 1.9;
  },
  piegato(m) { return m.kind === 'mob' && !!m.d.boss && (m.squil || (m.d.incursione && m.riduzione < 0)); },

  // ------------------------------------------------------------ il boss salta altrove
  // `salto` nei dati del boss (o in `mecc`): { name, come: 'balzo' | 'carica' | 'miraggio', ogni, ms, raggio, mult, lungo, alto }.
  passoGigante(m, t) {
    const S = m.d.salto || (m.d.mecc && m.d.mecc.salto);
    if (!S || m.cast || m.salto) return;
    if (!m.saltoAt || t - (m.saltoVisto || 0) > 9000) m.saltoAt = t + S.ogni * 0.55;      // prima volta, o ripresa dopo un riposo
    m.saltoVisto = t;
    if (t < m.saltoAt || (this.pericoli || []).some(z => z.m === m && !z.via)) return;     // uno alla volta: mai sopra un altro segno
    const G = GIGANTI.salto, bers = this.bersagliBoss(m, 34);
    // verso chi sta più lontano; se gli stanno tutti addosso, dove capita
    let meta = null, d = G.lontano;
    for (const q of bers) { const l = dist(q, m); if (l > d && this.terraBuona(m, q.x, q.z)) { d = l; meta = [q.x, q.z]; } }
    for (let i = 0; i < 14 && !meta; i++) {
      const a = Math.random() * Math.PI * 2, x = m.x + Math.sin(a) * S.lungo, z = m.z + Math.cos(a) * S.lungo;
      const [ax, az] = this.arrivoScatto(m, x, z);
      if (Math.hypot(ax - m.x, az - m.z) > S.lungo * 0.6 && this.terraBuona(m, ax, az)) meta = [ax, az];
    }
    if (!meta) { m.saltoAt = t + 4000; return; }
    const da = { x: m.x, z: m.z }, l = Math.hypot(meta[0] - da.x, meta[1] - da.z) || 1, volo = S.come === 'carica' ? Math.max(260, l * G.msMetro) : S.come === 'miraggio' ? 60 : G.volo;
    const presi = new Set(), s = m.salto = { S, da, x: meta[0], z: meta[1], parte: t + S.ms - (S.come === 'carica' ? 0 : volo), arriva: t + S.ms + (S.come === 'carica' ? volo : 0), volo, via: false };
    m.r = Math.atan2(s.x - m.x, s.z - m.z);
    this.touch(m);
    if (!m.saltoDetto) { m.saltoDetto = true; this.avvisoBoss(m, `${S.name}: ${m.d.name.split(',')[0]} va altrove, inseguitel${m.d.fem ? 'a' : 'o'}!`); }
    this.fx(m, { k: 'mprepara', s: m.id, ms: s.parte - t, tot: s.arriva - t, c: S.come });
    if (S.come === 'carica') {
      // la strada si apre a pezzi davanti a lui, uno dopo l'altro
      const n = Math.max(2, Math.ceil(l / (S.raggio * 1.35)));
      for (let i = 1; i <= n; i++) this.segnoBoss(m, da.x + (s.x - da.x) * i / n, da.z + (s.z - da.z) * i / n, S, S.ms + volo * i / n, presi);
    } else {
      this.segnoBoss(m, s.x, s.z, S, S.ms, presi);
      // i miraggi: altri posti in cui potrebbe comparire. Scoppiano anche quelli
      const a0 = Math.atan2(s.x - m.x, s.z - m.z);
      for (let i = 0; i < (S.finti || 0); i++) {
        const a = a0 + (i % 2 ? -1 : 1) * (0.9 + 0.8 * Math.floor(i / 2) + Math.random() * 0.4), [x, z] = this.arrivoScatto(m, m.x + Math.sin(a) * l, m.z + Math.cos(a) * l);
        if (this.terraBuona(m, x, z)) this.segnoBoss(m, x, z, S, S.ms, presi);
      }
    }
    // il resto delle sue mosse aspetta che abbia finito
    if (m.mc) {
      const dopo = s.arriva + G.respiro;
      m.mc.prossZona = Math.max(m.mc.prossZona, dopo); m.mc.prossAnello = Math.max(m.mc.prossAnello, dopo);
      m.mc.pronto = m.mc.pronto.map(q => Math.max(q, dopo));
    }
    if (m.ringAt) m.ringAt = Math.max(m.ringAt, s.arriva + G.respiro);
    if (m.slamAt) m.slamAt = Math.max(m.slamAt, s.arriva + G.respiro);
    if (m.nextCast) m.nextCast = Math.max(m.nextCast, s.arriva + G.respiro);
  },

  // Un segno tondo di un boss, che scoppia una volta: chi è già in `presi` non lo prende due volte.
  segnoBoss(m, x, z, S, ms, presi) {
    this.fx(m, { k: 'warn', x: r1(x), z: r1(z), r: S.raggio, ms: Math.round(ms) });
    const q = this.segna(m, { f: 'cerchio', x, z, r: S.raggio }, ms);
    this.altoTimer.push({ at: NOW() + ms, fn: () => {
      if (m.hp <= 0 || !this.ents.has(m.id) || q.via) return;
      this.fx(m, { k: 'slam', x: r1(x), z: r1(z), r: S.raggio });
      for (const p of this.bersagliBoss(m, 60)) if (!presi.has(p.id) && Math.hypot(p.x - x, p.z - z) < S.raggio) { presi.add(p.id); this.hit(m, p, (m.mc ? m.mc.atkBase : m.atk) * S.mult, { grosso: true }); }
    } });
  },

  // Il boss che si sta raccogliendo, o è in volo. Torna true finché è occupato.
  tickSalto(m, t) {
    const s = m.salto;
    if (!s) return false;
    if (!s.via) {
      if (m.stunUntil > t) return false;
      if (t < s.parte) return true;
      s.via = true;
      this.fx(m, { k: 'balzo', s: m.id, x: r1(m.x), z: r1(m.z), tx: r1(s.x), tz: r1(s.z), ms: s.volo, h: s.S.alto || 0, c: s.S.come });
      m.x = s.x; m.z = s.z; m.sottoAt = 0;
      m.saltato = t + s.volo + GIGANTI.salto.insegui;
      this.touch(m);
    }
    if (t < s.arriva) return true;
    m.salto = null;
    m.saltoAt = t + s.S.ogni;
    m.nextAttack = Math.max(m.nextAttack, t + 900);
    return false;
  },

  // /gigante salta | cede | segno | anello (Game Master): fa succedere subito quello che in una lotta capita ogni tanto, col boss più vicino.
  provaGigante(p, che) {
    const m = [...this.ents.values()].filter(e => e.kind === 'mob' && e.d.boss && e.hp > 0 && dist(e, p) < 45).sort((a, b) => dist(a, p) - dist(b, p))[0];
    if (!m || !['salta', 'cede', 'segno', 'anello'].includes(che)) this.sys(p, m ? 'Uso: /gigante salta | cede | segno (sotto di te) | anello (attorno a lui)' : 'Nessun boss qui attorno');
    else if (che === 'salta') { m.saltoAt = 1; m.saltoVisto = NOW(); }
    else if (che === 'cede') { m.squilUntil = 0; this.colpisciPostura(m, m.postMax + 1); }
    else if (che === 'anello') this.segnoBoss(m, m.x, m.z, { raggio: 9, mult: 2 }, 2300, new Set());
    else this.segnoBoss(m, p.x, p.z, { raggio: 3.5, mult: 2 }, 2300, new Set());
    return true;
  },

  // Un posto dove un boss può posare i piedi.
  terraBuona(m, x, z) {
    if (m.inst) { const [ax, az] = this.arrivoScatto(m, x, z); return Math.hypot(ax - x, az - z) < 0.6; }
    return heightAt(x, z) > 0.2 && !safeZoneAt(x, z) && Math.hypot(x - m.spawn.x, z - m.spawn.z) < GIGANTI.salto.casa;
  },
};

export function installaGiganti(World) { Object.assign(World.prototype, metodi); }

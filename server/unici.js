// I poteri dei pezzi unici degli Esattori (numeri e testi in shared/unici.js). Metodi installati su World, come server/vie.js.
// world.js chiama: unicoColpo (chi gioca ha colpito), unicoBase (ha usato un colpo base), unicoSubito (ha preso un colpo), unicoSalva (sta per morire),
// unicoMorte (è caduto un nemico), unicoPct (danni in più su un nemico scritto). `p.poteri`, quelli che ha indosso, li conta recalc.
// Un colpo nato da un potere (`opts.unico`) non ne fa scattare altri. Gli eventi per il client: fx `unico` (u: quale).
import { ITEMS, EQUIP_SLOTS } from '../shared/data.js';
import { POTERI, UNICI_DI, PREMI_UNICI } from '../shared/unici.js';
import { rollRarity } from './world.js';
import { armaDi } from './bottino.js';
import { grosso } from './vie.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);

const metodi = {
  poteriDi(p) { return EQUIP_SLOTS.map((s) => p.ch.equip[s] && ITEMS[p.ch.equip[s].id]?.potere).filter(Boolean); },
  haPotere(p, che) { return !!p.poteri && p.poteri.includes(che); },
  conti(p) { return p.unici || (p.unici = {}); },

  // Chi è già nella lotta attorno a un punto: un potere non va a svegliare i branchi vicini
  inLotta(p, x, z, m, quanti, primo) {
    return this.hostilesAround(p, x, z, m).filter((e) => e === primo || e.kind !== 'mob' || e.aggro.has(p.id) || e.d.dummy)
      .sort((a, b) => Math.hypot(a.x - x, a.z - z) - Math.hypot(b.x - x, b.z - z)).slice(0, quanti);
  },
  // Il danno di un potere: `mult` volte l'attacco di chi lo porta, il più alto dei due
  colpoUnico(p, e, mult, sk, extra = {}) {
    return this.hit(p, e, Math.max(p.atk, p.matk) * mult * (1 + (p.dmgPct || 0) / 100), { sk, aoe: true, unico: true, ...extra });
  },

  unicoColpo(p, e, r, opts) {
    if (!p.poteri || !p.poteri.length || opts.unico || opts.servo || r.miss || p.dead) return;
    const u = this.conti(p), t = NOW();
    if (this.haPotere(p, 'prestito') && e.kind === 'mob' && grosso(e) && !e.d.dummy && t >= (u.prestaAt || 0)) {
      if (u.prestaAt) this.facciaPresa(p, e, POTERI.prestito.maxGrossi);          // la prima faccia dopo un po' di lotta, non al primo colpo
      u.prestaAt = t + POTERI.prestito.grossi * 1000;
    }
    if (this.haPotere(p, 'due_facce') && r.crit && t >= (u.facceAt || 0)) {
      const D = POTERI.due_facce;
      u.facceAt = t + D.ogni * 1000; u.riso = !u.riso;
      if (u.riso) this.heal(p, p.maxHp * D.riso / 100, 'silent');
      else if (e.hp > 0) this.applyDot(p, e, { id: 'pianto', dot: D.pianto }, 1, 0, p.atk, p.dmgPct || 0);
      this.fx(e, { k: 'unico', u: 'due_facce', s: p.id, d: e.id, a: u.riso ? 'riso' : 'pianto' });
    }
    if (this.haPotere(p, 'sipario')) {
      const S = POTERI.sipario;
      u.sipario = (u.sipario || 0) + 1;
      if (u.sipario >= S.colpi && t >= (u.siparioAt || 0)) {
        u.sipario = 0; u.siparioAt = t + S.ogni * 1000;
        const x = e.x, z = e.z;
        this.fx(e, { k: 'unico', u: 'sipario', s: p.id, d: e.id, x: r1(x), z: r1(z), m: S.m });
        for (const q of this.inLotta(p, x, z, S.m, S.quanti, e)) if (this.canAttack(p, q)) this.colpoUnico(p, q, S.mult * (q === e ? 1 : S.altri), 'sipario');
      }
    }
    if (this.haPotere(p, 'rintocco')) {
      const S = POTERI.rintocco;
      u.rintocco = (u.rintocco || 0) + 1;
      if (u.rintocco >= S.colpi && t >= (u.rintoccoAt || 0)) {
        u.rintocco = 0; u.rintoccoAt = t + S.ogni * 1000;
        this.fx(p, { k: 'unico', u: 'rintocco', s: p.id, x: r1(p.x), z: r1(p.z), m: S.m });
        for (const q of this.inLotta(p, p.x, p.z, S.m, S.quanti, e)) if (this.canAttack(p, q)) this.colpoUnico(p, q, S.mult * (q === e ? 1 : S.altri), 'rintocco', { threat: S.minaccia });
      }
    }
    if (this.haPotere(p, 'pennello') && e.hp > 0) {
      const S = POTERI.pennello;
      if (!(e.scritto && e.scritto.di === p.id && e.scritto.fino - t > 1500)) {
        u.pennello = (u.pennello || 0) + 1;
        if (u.pennello >= S.colpi) {
          u.pennello = 0; e.scritto = { di: p.id, fino: t + S.dur * 1000 };
          this.fx(e, { k: 'unico', u: 'pennello', s: p.id, d: e.id, ms: S.dur * 1000 });
        }
      }
    }
  },

  // Un colpo base (ruolo `accumulo`), qualunque cosa prenda: sette, e il registro si chiude
  unicoBase(p) {
    if (!this.haPotere(p, 'registro')) return;
    const u = this.conti(p);
    u.registro = (u.registro || 0) + 1;
    if (u.registro < POTERI.registro.basi) return;
    u.registro = 0;
    this.addBuff(p, 'occasione', 1);
    this.fx(p, { k: 'unico', u: 'registro', s: p.id });
  },

  unicoPct(p, e) { return e && e.scritto && e.scritto.di === p.id && e.scritto.fino > NOW() ? POTERI.pennello.pct : 0; },

  facciaPresa(p, da, al = POTERI.prestito.max) {
    const P = POTERI.prestito, u = this.conti(p), t = NOW();
    const ora = t < (u.voltiFino || 0) ? u.volti : 0;
    u.volti = Math.max(ora, Math.min(al, ora + 1));
    u.voltiFino = t + P.dur * 1000;
    this.addBuff(p, 'volto_prestito', u.volti);
    this.fx(da, { k: 'unico', u: 'prestito', s: p.id, d: da.id, x: r1(da.x), z: r1(da.z), n: u.volti, ms: P.dur * 1000 });
  },

  unicoMorte(m, killer) {
    const t = NOW();
    if (m.d.dummy) return;
    const S = m.scritto;
    if (S && S.fino > t) {
      const p = this.ents.get(S.di), P = POTERI.pennello;
      if (p && !p.dead && this.haPotere(p, 'pennello')) {
        this.fx(m, { k: 'unico', u: 'schizzo', s: p.id, d: m.id, x: r1(m.x), z: r1(m.z), m: P.m });
        for (const q of this.inLotta(p, m.x, m.z, P.m, P.quanti)) if (q !== m && this.canAttack(p, q)) this.colpoUnico(p, q, P.mult, 'pennello');
      }
      m.scritto = null;
    }
    if (killer && killer.kind === 'player' && !killer.dead && killer.poteri) {
      if (this.haPotere(killer, 'prestito')) this.facciaPresa(killer, m);
      if (this.haPotere(killer, 'sipario')) { const u = this.conti(killer); u.sipario = (u.sipario || 0) + POTERI.sipario.caduto - 1; }
    }
  },

  // Ha preso un colpo (anche se lo ha fermato lo scudo): la Campana Muta
  unicoSubito(p, src, quanto) {
    if (!this.haPotere(p, 'campana_muta') || p.dead || !(quanto > 0)) return;
    const C = POTERI.campana_muta, u = this.conti(p), t = NOW();
    u.campana = (u.campana || 0) + 1;
    if (u.campana < C.colpi || t < (u.campanaAt || 0)) return;
    u.campana = 0; u.campanaAt = t + C.attesa * 1000;
    p.shield = Math.max(p.shieldUntil > t ? p.shield : 0, p.maxHp * C.scudo / 100);
    p.shieldUntil = Math.max(p.shieldUntil > t ? p.shieldUntil : 0, t + C.dur * 1000);
    p.selfDirty = true;
    this.fx(p, { k: 'unico', u: 'campana_muta', s: p.id, x: r1(p.x), z: r1(p.z), m: C.m });
    for (const q of this.inLotta(p, p.x, p.z, C.m, 12, src)) if (this.canAttack(p, q)) this.stun(q, C.stun);
  },

  // Il colpo che lo ucciderebbe: con il Velo il suo nome non è scritto. `p.ch.maiAt`: quando torna pronto (sta nel salvataggio: uscire e rientrare non lo ricarica).
  unicoSalva(p) {
    const t = NOW(), V = POTERI.mai_scritto;
    if (!this.haPotere(p, 'mai_scritto') || this.inArena(p) || t < (p.ch.maiAt || 0)) return false;
    p.ch.maiAt = t + V.attesa * 1000;
    p.hp = Math.max(1, Math.round(p.maxHp * V.torna / 100));
    p.salvoFino = p.incSalvo = t + V.salvo * 1000;
    p.riparoFino = t + V.scordano * 1000;           // i mostri non lo vedono (validMobTarget); se colpisce, il riparo finisce
    for (const m of this.ents.values()) if (m.kind === 'mob' && m.aggro.has(p.id)) { m.aggro.delete(p.id); if (m.target === p.id) m.target = null; }
    p.resDirty = p.selfDirty = true; this.touch(p);
    this.fx(p, { k: 'unico', u: 'mai_scritto', s: p.id, x: r1(p.x), z: r1(p.z), n: p.name });
    this.send(p, { t: 'notice', m: 'Il tuo nome non è scritto da nessuna parte.' });
    return true;
  },

  // Il pezzo unico alla prima vittoria del giorno su un Esattore: la sua arma se la lascia, sennò il copricapo. Rende l'oggetto, o null.
  // `sangue`: la Firma di Sangue ne dà di più, e metà sono Leggendari.
  premioUnico(q, boss, sangue = false) {
    const P = { ...PREMI_UNICI, ...(sangue ? PREMI_UNICI.sangue : {}) }, ch = q.ch, lista = UNICI_DI[boss] || [];
    ch.pieta = ch.pieta || {};
    ch.pieta[boss] = (ch.pieta[boss] || 0) + 1;
    if (!lista.length || (Math.random() >= P.pct && ch.pieta[boss] < P.pieta)) return null;
    ch.pieta[boss] = 0;
    const mia = lista.find((id) => ITEMS[id].wt && ITEMS[id].wt === armaDi(q)), capo = lista.find((id) => !ITEMS[id].wt);
    const id = mia && Math.random() < P.arma ? mia : capo;
    return this.pezzoUnico(id, Math.random() < (P.leggendario || 0) ? 4 : Math.max(3, rollRarity('boss')));
  },
};

export function installaUnici(World) { Object.assign(World.prototype, metodi); }

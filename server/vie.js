// Le otto Vie, quello che i campi delle tecniche da soli non dicono (numeri e testi in shared/vie.js). Metodi aggiunti a World (installaVie in fondo a
// server/world.js). `resolveSkill` li chiama in quattro punti:
//   viaPrima   prima di colpire: quello che la tecnica costa oltre alla risorsa (la vita del Salasso), quante pietre si spendono
//   viaPct     +% di danni di un colpo su quel bersaglio (furia del Salasso, nemici maturi della Messe)
//   viaTipo    le tecniche di forma nuova: cavalca, richiamo, covone, bevi, rialza
//   viaDopo    dopo aver colpito: folgore che salta, massi, teste, luna, scheletri che scoppiano, cure
// e il resto del mondo in altri: viaTick (a ogni giro), viaColpito (chi gioca ha preso un colpo), viaFerito (un nemico ha preso un colpo da chi gioca),
// viaMorte (è morto un nemico), viaOndata (un'ondata di una Suprema), viaPulisci (si cade, si cambia Via).
import { SKILLS, BUFFS, PTS_MAX, skillVal } from '../shared/data.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const VUOTO = Object.freeze({});
// chi non si trascina, non muore sul colpo e non si stordisce
export const grosso = (e) => e.kind !== 'mob' || !!(e.d.boss || e.d.stone || e.d.dummy || e.d.mecc || e.postMax);

const metodi = {
  // i numeri della sua Via, con dentro quello che cambiano i Segreti (server/segreti.js)
  motore(p) { return this.segretiDi(p).motore; },
  // il Risveglio acceso (i suoi numeri), se c'è
  svegliato(p) { const b = p.buffs.find((q) => BUFFS[q.id].risveglio); return b ? BUFFS[b.id].risveglio : null; },

  // ---------------------------------------------------------------- segni sui nemici (Marchi, Statica, frecce, fili): mettiMarchi in world.js
  segniDella(p) { return this.segretiDi(p).segni; },

  // I nemici che portano i segni di p entro `raggio` da un punto.
  segnati(p, x, z, raggio) {
    const out = [];
    for (const e of this.ents.values()) {
      if (e.marchi && e.marchi[p.id] && this.marchiDi(e, p) && this.canAttack(p, e) && Math.hypot(e.x - x, e.z - z) <= raggio + this.radiusOf(e)) out.push(e);
    }
    return out;
  },

  // Trapasso: si tengono pochi fili insieme; legando un altro nemico si molla quello legato da più tempo.
  filiLiberi(p, e) {
    const max = (this.svegliato(p) || VUOTO).fili || this.motore(p).fili || 3;
    const miei = this.segnati(p, p.x, p.z, 60).filter((q) => q !== e).sort((a, b) => a.marchi[p.id].until - b.marchi[p.id].until);
    while (miei.length >= max) this.togliMarchi(p, miei.shift());
  },
  quantiFili(p) { return this.segnati(p, p.x, p.z, 60).length; },

  // Toglie secondi alla ricarica di una tecnica, e lo dice al client.
  accorcia(p, sid, s) {
    const t = NOW();
    if (!s || (p.cds[sid] || 0) <= t) return;
    p.cds[sid] -= s * 1000;
    this.send(p, { t: 'cd', s: sid, ms: Math.max(0, p.cds[sid] - t), tot: this.tecnicaDi(p, sid).cd * 1000, rid: 1 });
  },

  // ---------------------------------------------------------------- punti
  viaPunti(p, n) {
    const era = p.pts;
    p.pts = Math.max(0, Math.min(PTS_MAX, n));
    if (p.pts !== era) p.resDirty = true;
  },

  maturo(p, e) {
    if (p.ch.via !== 'messe' || e.hp <= 0) return false;
    const M = this.motore(p), C = e.covone && e.covone.di === p.id && e.covone.fino > NOW() ? e.covone.soglia : 0;          // legato nel Covone Grande (server/segreti.js)
    return e.hp / e.maxHp * 100 <= Math.max(C, p.maturoOra || 0, (this.svegliato(p) || VUOTO).maturo || 0, grosso(e) ? M.maturoGrossi : M.maturo);          // maturoOra: Filo Nuovo (server/mano.js)
  },
  sanguina(p, e) { return e.dots.some((d) => d.src === p.id && d.sid === 'ferita'); },

  viaPct(p, sk, tgt) {
    switch (p.ch.via) {
      case 'salasso': return this.motore(p).furia * ((this.svegliato(p) || VUOTO).furia || p.buffs.some((b) => b.id === 'coppa_piena') ? 1 : 1 - p.hp / p.maxHp);
      case 'messe':
        if (!tgt || !this.maturo(p, tgt)) return 0;
        return sk.perMaturo || (sk.mozza && grosso(tgt) ? this.motore(p).grossi : 0);
      default: return 0;
    }
  },

  // ---------------------------------------------------------------- prima di colpire
  viaPrima(p, sk) {
    if (sk.vita && p.hp / p.maxHp * 100 > (this.motore(p).sotto || 0)) {
      p.hp = Math.max(1, p.hp - p.maxHp * sk.vita / 100);
      p.resDirty = true;
      this.touch(p);
    }
    if (sk.sbatte) { const n = p.pts; this.viaPunti(p, 0); return n; }
    return 0;
  },

  // Controlli delle tecniche di forma nuova: { target } o { err }; null = non è una di loro.
  viaControlla(p, sk, target) {
    switch (sk.type) {
      case 'cavalca':
        if (!this.canAttack(p, target)) return { err: 'Nessun bersaglio valido' };
        if (dist(p, target) > sk.range + 2 + this.radiusOf(target)) return { err: 'Bersaglio troppo lontano' };
        return { target };
      case 'richiamo':
        if (!this.frecceFuori(p)) return { err: 'Non hai frecce da richiamare: piantane qualcuna' };
        return { target: null };
      case 'rialza': {
        const S = this.motore(p).servi;
        if (!S) return { err: 'Non conosci ancora questa abilità' };
        if (p.servi && p.servi.lista.length >= S.max) return { err: `Hai già ${S.max} scheletri in piedi: falli scoppiare con le Fauci` };
        if (p.pts < 1) return { err: "Ti serve almeno un Osso" };
        return { target: null };
      }
      case 'covone': case 'bevi': return { target: null };
    }
    return null;
  },

  // ---------------------------------------------------------------- tecniche di forma nuova. c: quello che prepara resolveSkill
  viaTipo(c) {
    const { p, sk, fxd } = c, m = this.motore(p);
    switch (sk.type) {
      case 'cavalca': {
        // Cavalcafulmine: dal bersaglio al nemico più vicino non ancora attraversato, e così via; finiti i nemici si ripassa sugli stessi
        const giro = [], punti = [[r1(p.x), r1(p.z)]];
        let da = c.target;
        for (let i = 0; i < sk.salti && da; i++) {
          giro.push(da);
          const vicini = this.hostilesAround(p, da.x, da.z, sk.passo).filter((e) => e !== da && !(e.kind === 'mob' && (e.d.stone || (!e.aggro.has(p.id) && !this.marchiDi(e, p) && !e.d.dummy))));
          vicini.sort((a, b) => giro.filter((q) => q === a).length - giro.filter((q) => q === b).length || dist(a, da) - dist(b, da));
          da = vicini[0] || da;
        }
        let ux = p.x, uz = p.z;
        giro.forEach((e, i) => {
          const l = Math.hypot(e.x - ux, e.z - uz) || 1, via = this.radiusOf(e) + 1.2;
          const nx = e.x + (e.x - ux) / l * via * (i % 2 && giro[i - 1] === e ? -1 : 1), nz = e.z + (e.z - uz) / l * via;
          punti.push([r1(nx), r1(nz)]);
          ux = nx; uz = nz;
          if (this.canAttack(p, e)) c.strikeOne(e, i);
        });
        const [ax, az] = this.arrivoScatto(p, ux, uz), u = giro[giro.length - 1];
        p.x = ax; p.z = az; p.r = Math.atan2(u.x - ax, u.z - az);
        punti[punti.length - 1] = [r1(ax), r1(az)];
        if (p.casting) p.casting = null;
        this.touch(p);
        this.send(p, { t: 'pos', x: r1(p.x), z: r1(p.z), r: Math.round(p.r * 100) / 100 });
        Object.assign(fxd, { d: c.target.id, fx: punti[0][0], fz: punti[0][1], tx: r1(ax), tz: r1(az), via: punti, a: giro.map((e) => e.id) });
        c.offensive = true;
        break;
      }
      case 'richiamo': this.richiama(p, c); break;
      case 'covone': {
        const presi = this.hostilesAround(p, p.x, p.z, sk.raccoglie).filter((e) => !(e.kind === 'mob' && e.d.stone));
        for (const e of presi) { c.strikeOne(e); this.trascina(p, e, 2.4, {}); }
        this.addBuff(p, sk.buff, c.lvl);
        Object.assign(fxd, { x: r1(p.x), z: r1(p.z), a: presi.map((e) => e.id) });
        c.offensive = presi.length > 0;
        break;
      }
      case 'bevi': {
        const B = m.bevi, t = c.t, feriti = this.hostilesAround(p, p.x, p.z, B.m).filter((e) => this.sanguina(p, e));
        for (const e of feriti) {
          const d = e.dots.find((q) => q.src === p.id && q.sid === 'ferita');
          const scatti = Math.max(0, Math.floor((d.until - Math.max(d.next, t)) / d.every) + 1);
          e.dots = e.dots.filter((q) => q !== d);
          this.fx(e, { k: 'aff', d: e.id, a: 'ferita', ms: 0 });
          const v = this.mitigate(e, Math.max(1, Math.round(d.dmg * scatti * B.resa / 100 * (1 + p.dmgPct / 100))), p);
          this.fx(e, { k: 'hit', s: p.id, d: e.id, v: v.dmg, sk: sk.id });
          this.applyDamage(e, v.dmg, p);
        }
        const cura = p.maxHp * (B.cura + B.perFerito * Math.min(B.quanti, feriti.length)) / 100, manca = p.maxHp - p.hp;
        this.heal(p, cura);
        c.cura = cura;
        if (cura > manca) { p.shield = Math.min(p.maxHp * B.scudo / 100, (p.shieldUntil > t ? p.shield : 0) + cura - manca); p.shieldUntil = t + 10000; p.selfDirty = true; }
        Object.assign(fxd, { a: feriti.map((e) => e.id) });
        c.offensive = feriti.length > 0;
        break;
      }
      case 'rialza': this.rialza(p, c); break;
    }
  },

  // ---------------------------------------------------------------- dopo aver colpito
  viaDopo(c) {
    const { p, sk, target, fxd, risv } = c, m = this.motore(p);
    if (sk.salta && target) {
      // Folgorata: la folgore passa agli altri carichi; se il bersaglio è solo e lo era già, torna su di lui
      const S = { ...m.salto, ...((risv && risv.salto) || {}) };
      const altri = this.segnati(p, target.x, target.z, S.m).filter((e) => e !== target).sort((a, b) => dist(a, target) - dist(b, target)).slice(0, S.quanti);
      if (altri.length) {
        c.scala(S.pct / 100);
        for (const e of altri) { c.strikeOne(e, 1); this.mettiMarchi(p, e, 1, c.lvl); }
      } else if (c.eraSegnato) {
        c.scala(S.solo / 100); c.strikeOne(target, 1);
        if (S.torna) { c.scala(S.torna / 100); c.strikeOne(target, 2); fxd.to = 1; }          // Un Ago Solo (shared/segreti.js)
      }
      c.scala(1);
      fxd.a = altri.map((e) => e.id);
    }
    if (sk.tuono && target) {
      // col Cielo Carico (server/mano.js) cade anche su chi non è carico
      const altri = (c.lampo && c.lampo.tutti ? this.inLotta(p, target.x, target.z, m.tuono.m, 8) : this.segnati(p, target.x, target.z, m.tuono.m)).filter((e) => e !== target);
      c.scala(m.tuono.pct / 100);
      for (const e of altri) { c.strikeOne(e); this.togliMarchi(p, e); }
      c.scala(1);
      this.togliMarchi(p, target);
      this.accorcia(p, 'cavalca_fulmine', c.n * m.scarica);
      Object.assign(fxd, { n: c.n, a: altri.map((e) => e.id) });
    }
    if (sk.frana && target) {
      const F = sk.frana, altri = this.hostilesAround(p, target.x, target.z, F.raggio).filter((e) => e !== target);
      c.scala(F.pct / 100);
      for (const e of altri) c.strikeOne(e);
      c.scala(1);
      if (c.n) for (const e of [target, ...altri]) if (this.canAttack(p, e)) this.stun(e, F.stun * c.n);
      fxd.n = c.n;
      if (c.n) {
        p.tornano = { at: c.t + m.tornano.ms, n: c.lampo && c.lampo.tornano ? c.n : Math.ceil(c.n * m.tornano.parte), x: target.x, z: target.z };
        this.accorcia(p, 'radici_monte', c.n * m.radici);
      }
    }
    if (sk.sbatte) fxd.n = c.pietre;
    if (sk.scudo) { p.shield = Math.max(p.shieldUntil > c.t ? p.shield : 0, p.maxHp * sk.scudo / 100); p.shieldUntil = c.t + 12000; p.selfDirty = true; }
    if (sk.mozza && !sk.sup && target) {
      // il giro continua: cadono i maturi attorno, gli altri prendono il filo di passaggio
      const attorno = this.hostilesAround(p, target.x, target.z, m.giro).filter((e) => e !== target);
      const maturi = attorno.filter((e) => this.maturo(p, e)).slice(0, m.quanti);
      for (const e of maturi) c.strikeOne(e);
      c.scala(0.4);
      for (const e of attorno) if (!maturi.includes(e)) c.strikeOne(e);
      c.scala(1);
      const teste = [target, ...maturi].filter((e) => e.kind === 'mob' && e.hp <= 0 && e.mozzata);
      if (teste.length) {
        p.res = Math.min(p.rmax, p.res + c.speso);
        c.punti = m.tornaPts;
        this.scattiPronti(p, 'balzo_corvo');
        fxd.a = teste.map((e) => e.id);
      }
      fxd.g = attorno.length ? 1 : 0;
    }
    if (sk.luna && target) {
      const L = m.luna, feriti = this.hostilesAround(p, target.x, target.z, L.m).filter((e) => e !== target && this.sanguina(p, e));
      c.scala(L.pct / 100);
      for (const e of feriti) c.strikeOne(e);
      c.scala(1);
      this.heal(p, p.maxHp * (L.cura + L.perFerito * Math.min(L.quanti, feriti.length + (c.eraFerito ? 1 : 0))) / 100 * c.peso * ((c.lampo && c.lampo.cura) || 1));
      this.accorcia(p, 'balzo_corvo', L.balzo * (feriti.length + (c.eraFerito ? 1 : 0)));
      fxd.a = feriti.map((e) => e.id);
    }
    if (sk.ordina && target) this.ordinaServi(p, target);
    if (sk.fauci && target) this.scoppianoServi(p, c);
    if (sk.versa && target) {
      const V = m.versa, fili = this.quantiFili(p), presi = [];
      if (fili) for (const q of this.players) {
        if (q === target || q.dead || !this.alleato(p, q) || dist(q, target) > V.m) continue;
        this.heal(q, c.cura * Math.min(100, fili * V.perFilo) / 100);
        presi.push(q.id);
      }
      Object.assign(fxd, { n: fili, a: presi });
    }
    if (sk.lega && target) target.gabbia = { di: p.id, fino: c.t + 15000 };
    if (sk.beve) this.viaBeve(p, sk, c.colpiti.size);
    if (sk.traghetta) this.traghetta(p, sk, c.lvl, true);
    if (sk.terra) this.frecceATerra(p, c);
    if (sk.richiama) p.richiamaAt = c.t + (sk.waves - 1) * sk.waveGap * 1000 + 420;
    if (sk.laccio && fxd.fx !== undefined) {
      p.lacci = (p.lacci || []).slice(-1);
      const L = { id: this.nuovoSegno = (this.nuovoSegno || 0) + 1, x: fxd.fx, z: fxd.fz, da: c.t + 300, fino: c.t + m.laccio.dur * 1000 };
      p.lacci.push(L);
      this.fx(p, { k: 'laccio', s: p.id, id: L.id, x: L.x, z: L.z, ms: m.laccio.dur * 1000 });
    }
    // Luna del Cacciatore: il tiro passa dall'altra parte e va avanti
    if (risv && risv.trapassa && sk.type === 'strike' && target) {
      const T = m.trapassa, l = dist(p, target) || 1, ax = target.x + (target.x - p.x) / l * T.oltre, az = target.z + (target.z - p.z) / l * T.oltre;
      c.scala(T.pct / 100);
      for (const e of this.hostilesLinea(p, target.x, target.z, ax, az, 1.2)) if (e !== target) c.strikeOne(e);
      c.scala(1);
      fxd.tx2 = r1(ax); fxd.tz2 = r1(az);
    }
    // punti in più secondo quanti se ne prendono: coppie [almeno, punti]
    if (sk.colpitiPts) {
      let q = 0;
      for (let i = 0; i < sk.colpitiPts.length; i += 2) if (c.colpiti.size >= sk.colpitiPts[i]) q = sk.colpitiPts[i + 1];
      if (q) this.viaPunti(p, p.pts + q + ((risv && risv.ptsExtra) || 0));
    }
  },

  // ---------------------------------------------------------------- Arco: frecce piantate, a terra, e il loro ritorno
  frecceFuori(p) {
    const R = this.motore(p).richiamo;
    if (!R) return 0;
    let n = 0;
    for (const e of this.segnati(p, p.x, p.z, R.m)) n += this.marchiDi(e, p);
    for (const q of p.terra || []) if (Math.hypot(q.x - p.x, q.z - p.z) <= R.m) n += q.n;
    return n;
  },

  piantaATerra(p, punti, fra = 0) {
    const M = this.motore(p), ms = M.terraDur * 1000;
    if (!M.richiamo) return;
    const nuove = punti.map(([x, z, n]) => ({ id: this.nuovoSegno = (this.nuovoSegno || 0) + 1, x: r1(x), z: r1(z), n, da: NOW() + fra, fino: NOW() + fra + ms }));
    p.terra = [...(p.terra || []), ...nuove].slice(-14);
    this.fx(nuove[0], { k: 'terra', s: p.id, q: nuove.map((q) => [q.id, q.x, q.z, q.n]), fra, ms });
  },

  frecceATerra(p, c) {
    const punti = [], x = c.fxd.x ?? c.target.x, z = c.fxd.z ?? c.target.z, R = c.sk.radius * 0.8;
    for (let i = 0; i < c.sk.terra; i++) { const a = (i + Math.random() * 0.7) / c.sk.terra * Math.PI * 2, d = R * (0.45 + Math.random() * 0.55); punti.push([x + Math.cos(a) * d, z + Math.sin(a) * d, 1]); }
    this.piantaATerra(p, punti, Math.round((c.sk.waves - 1) * c.sk.waveGap * 1000));
  },

  richiama(p, c) {
    const R = this.motore(p).richiamo, sk = c.sk, casa = { x: p.x, z: p.z };
    const presi = this.segnati(p, p.x, p.z, R.m).map((e) => ({ e, n: this.marchiDi(e, p), x: e.x, z: e.z })).sort((a, b) => b.n - a.n);
    const terra = (p.terra || []).filter((q) => q.da <= NOW() + 60 && Math.hypot(q.x - p.x, q.z - p.z) <= R.m);
    p.terra = (p.terra || []).filter((q) => !terra.includes(q));
    let tutte = 0, morti = 0;
    const voli = [];
    presi.forEach((q, i) => {
      tutte += q.n;
      voli.push([q.e.id, r1(q.x), r1(q.z), q.n]);
      c.scala((1 + q.n * R.pct / 100) * (i ? R.altri / 100 : 1));
      if (this.canAttack(p, q.e)) c.strikeOne(q.e);
      this.togliMarchi(p, q.e);
      if (q.e.kind === 'mob' && q.e.hp <= 0) morti++;
    });
    for (const q of terra) { tutte += q.n; voli.push([-q.id, q.x, q.z, q.n]); }
    // chi sta sulla strada: ogni volo lo trapassa, una volta sola per volo, tre voli al più
    const passati = new Map();
    for (const v of voli) {
      for (const e of this.hostilesLinea(p, v[1], v[2], casa.x, casa.z, R.larga)) {
        if (e.id === v[0] || (passati.get(e) || 0) >= 3) continue;
        passati.set(e, (passati.get(e) || 0) + 1);
        c.scala(v[0] < 0 ? R.terra * (1 + (v[3] - 1) * 0.4) : R.passa / 100 * (1 + v[3] * 0.2));
        if (this.canAttack(p, e)) c.strikeOne(e, 1);
        if (e.kind === 'mob' && e.hp <= 0) morti++;
      }
    }
    c.scala(1);
    if (morti && sk.energia) {
      this.giveRes(p, sk.energia);
      this.scattiPronti(p);
    } else this.accorcia(p, 'ala_vento', tutte * R.vento);
    Object.assign(c.fxd, { q: voli, n: tutte });
    c.offensive = c.offensive || c.colpiti.size > 0;
  },

  // Gli scatti tornano pronti (un'uccisione dell'Ombra, qualunque uccisione della Via del Fulmine).
  scattiPronti(p, solo = null) {
    const t = NOW();
    for (const id of Object.keys(p.cds)) {
      if (!SKILLS[id] || !SKILLS[id].scatto || p.cds[id] <= t || (solo && id !== solo)) continue;
      p.cds[id] = t;
      this.send(p, { t: 'cd', s: id, ms: 0, tot: this.tecnicaDi(p, id).cd * 1000, rid: 1 });
    }
  },

  // ---------------------------------------------------------------- Trapasso: la barca
  traghetta(p, sk, lvl, prima = false) {
    const T = sk.traghetta;
    if (prima) {
      let caduto = null, d0 = 25;
      for (const q of this.players) { const d = dist(p, q); if (q.dead && q.online && q !== p && this.alleato(p, q) && !this.inArena(q) && d < d0) { d0 = d; caduto = q; } }
      if (caduto) {
        Object.assign(caduto, { dead: false, hp: Math.max(1, Math.round(caduto.maxHp * T.rialza / 100)), lastCombat: 0, riparoFino: NOW() + 2500 });
        if (caduto.rtype === 'mana') caduto.res = Math.max(caduto.res, Math.round(caduto.rmax * 0.4));
        this.touch(caduto); caduto.selfDirty = true;
        this.send(caduto, { t: 'pos', x: r1(caduto.x), z: r1(caduto.z), alive: 1 });
        this.sys(caduto, `${p.name} ti ha riportato indietro.`);
        this.fx(caduto, { k: 'riportato', d: caduto.id, s: p.id });
      }
    }
    for (const q of this.players) if (!q.dead && this.alleato(p, q) && dist(p, q) <= T.m) this.heal(q, q.maxHp * skillVal(T.cura, lvl) / 100 * (1 + p.healPct / 100));
  },

  viaBeve(p, sk, quanti) { if (quanti) this.heal(p, p.maxHp * sk.beve / 100 * Math.min(4, quanti) / 2, true); },

  // Un'ondata di una Suprema (la prima la fa resolveSkill). `ultima`: è quella che chiude.
  viaOndata(p, w, sk, presi) {
    const lvl = this.lvlOf(p, w.sid) || 1;
    if (sk.beve) this.viaBeve(p, sk, presi);
    if (sk.traghetta) this.traghetta(p, sk, lvl);
  },

  // ---------------------------------------------------------------- il resto del mondo
  viaTick(p, t) {
    const via = p.ch.via;
    if (via === 'montagna') {
      const R = this.svegliato(p);
      if (R && R.pietre && t >= (p.pietraRis || 0)) { p.pietraRis = t + R.pietre; this.viaPunti(p, p.pts + 1); }
      if (p.tornano && t >= p.tornano.at) {
        // le pietre della Frana tornano rotolando da dove erano cadute
        const T = p.tornano; p.tornano = null;
        this.viaPunti(p, p.pts + T.n);
        this.fx(p, { k: 'tornano', s: p.id, x: r1(T.x), z: r1(T.z), n: T.n });
      }
      if (p.pts !== (p.pietreViste || 0)) { p.pietreViste = p.pts; this.fx(p, { k: 'pietre', s: p.id, n: p.pts }); }
    } else if (via === 'arco') {
      if (p.terra && p.terra.length) p.terra = p.terra.filter((q) => q.fino > t);
      if (p.richiamaAt && t >= p.richiamaAt) {
        p.richiamaAt = 0;
        const sk = SKILLS.richiamo;
        if (this.frecceFuori(p) && this.checkSkill(p, sk, 1, 0).err === undefined) this.resolveSkill(p, 'richiamo', 0, 0, 0, true);
      }
      if (p.lacci && p.lacci.length) {
        const L = this.motore(p).laccio;
        p.lacci = p.lacci.filter((q) => {
          if (q.fino <= t) return false;
          if (t < q.da) return true;
          const chi = this.hostilesAround(p, q.x, q.z, L.raggio).filter((e) => !(e.kind === 'mob' && (e.d.stone || e.d.dummy)));
          if (!chi.length) return true;
          for (const e of chi) { this.stun(e, L.stun); this.slow(e, L.stun + L.lento); this.mettiMarchi(p, e, 1, 1); if (e.kind === 'mob' && !e.target) { e.aggro.set(p.id, (e.aggro.get(p.id) || 0) + 1); e.target = p.id; } }
          this.fx(p, { k: 'laccio', s: p.id, id: q.id, ms: 0, a: chi.map((e) => e.id) });
          return false;
        });
      }
    }
  },

  // Chi gioca ha preso un colpo (dopo le riduzioni). ab: quanto ne ha fermato lo scudo.
  viaColpito(p, src, dmg, ab) {
    const t = NOW();
    if (p.ch.via === 'montagna' && src.kind === 'mob' && dmg + ab > 0 && t >= (p.pietraAt || 0)) {
      p.pietraAt = t + this.motore(p).ogni;
      this.viaPunti(p, p.pts + 1);
      this.segretiPietra(p, src);
    }
    const g = p.gabbia;
    if (g && ab > 0 && g.fino > t && src.kind === 'mob') {
      const H = this.ents.get(g.di);
      if (H && !H.dead && H.ch.via === 'trapasso' && this.canAttack(H, src)) {
        if (!this.marchiDi(src, H)) this.mettiMarchi(H, src, 1, 1);
        this.segretiGabbia(H, src, p);
      }
    }
  },

  // Un nemico ha preso un colpo da chi gioca: se è legato a un filo, il danno diventa cura.
  viaFerito(src, tgt, dmg) {
    if (!tgt.marchi || dmg <= 0 || src.dead) return;
    for (const pid of Object.keys(tgt.marchi)) {
      const H = this.ents.get(+pid);
      if (!H || H.kind !== 'player' || H.dead || H.ch.via !== 'trapasso' || !this.marchiDi(tgt, H)) continue;
      const m = this.motore(H), k = 1 + H.healPct / 100;
      if (src === H) {
        if ((this.svegliato(H) || VUOTO).tutti) { for (const q of this.players) if (!q.dead && this.alleato(H, q) && dist(H, q) <= m.m) this.heal(q, dmg * m.mio / 100 * k * 0.6); }
        else this.heal(this.piuFerito(H, m.m), dmg * m.mio / 100 * k);
      } else if (this.alleato(H, src)) this.heal(src, Math.min(src.maxHp * 0.02, dmg * m.altri / 100) * k, 'silent');
    }
  },

  // È morto un nemico: frecce che restano a terra, ossa e anime che qualcuno raccoglie, Carica di nuovo pronta, contagio.
  viaMorte(m, killer) {
    if (m.d.dummy) return;
    if (m.marchi) for (const pid of Object.keys(m.marchi)) {
      const p = this.ents.get(+pid);
      if (!p || p.kind !== 'player' || p.dead) continue;
      const n = this.marchiDi(m, p);
      if (!n) continue;
      if (p.ch.via === 'arco') this.piantaATerra(p, [[m.x, m.z, n]]);
      else if (p.ch.via === 'trapasso') { this.viaPunti(p, p.pts + 1); this.fx(m, { k: 'raccolto', s: p.id, d: m.id, x: r1(m.x), z: r1(m.z), a: 'anima' }); }
    }
    for (const pid of m.aggro.keys()) {
      const p = this.ents.get(pid);
      if (!p || p.kind !== 'player' || p.dead) continue;
      if (p.ch.via === 'ossario' && dist(p, m) <= this.motore(p).osso.m + 6) { this.viaPunti(p, p.pts + 1); this.fx(m, { k: 'raccolto', s: p.id, d: m.id, x: r1(m.x), z: r1(m.z), a: 'osso' }); }
      if (p.ch.via === 'fulmine' && p === killer) { this.scattiPronti(p, 'carica'); this.accorcia(p, 'cavalca_fulmine', this.motore(p).caduto); }
    }
  },

  // Il Morso della Vipera ha ucciso: il veleno passa ai vicini.
  contagia(p, da, lvl) {
    const C = this.motore(p).contagio;
    if (!C) return;
    const presi = this.hostilesAround(p, da.x, da.z, C.m).filter((e) => e !== da && e.kind === 'mob' && !e.d.stone && (e.aggro.has(p.id) || e.d.dummy)).sort((a, b) => dist(a, da) - dist(b, da)).slice(0, C.quanti);
    for (const e of presi) this.mettiMarchi(p, e, C.marchi, lvl);
    if (presi.length) this.fx(da, { k: 'contagio', s: p.id, x: r1(da.x), z: r1(da.z), a: presi.map((e) => e.id) });
  },

  // Si cade o si cambia Via: niente pietre, scheletri, frecce, fili.
  viaPulisci(p) {
    p.pts = 0; p.terra = []; p.lacci = []; p.richiamaAt = 0; p.gabbia = null; p.tornano = null;
    if (p.pietreViste) { p.pietreViste = 0; this.fx(p, { k: 'pietre', s: p.id, n: 0 }); }
    if (p.servi) this.congedaServi(p);
    if (p.ch.via === 'arco') this.fx(p, { k: 'terra', s: p.id, q: [], ms: 0 });
    for (const e of this.ents.values()) if (e.marchi && e.marchi[p.id]) this.togliMarchi(p, e);
  },
};

export function installaVie(World) { Object.assign(World.prototype, metodi); }

// I segni nel server: chi li mette, come esplodono, che cosa si guadagna. Metodi aggiunti a World (installaSegni in fondo a server/world.js), come
// server/mappe.js. Regole e numeri stanno in shared/segni.js, il progetto in note/segni.md.
//
//   · la **coda**: la tecnica premuta nell'ultimo mezzo secondo di quella in corso aspetta qui e parte da sé al millesimo, per lenta che sia la linea.
//     Nessuno giudica quando si preme: vale l'ultima premuta;
//   · i **segni** stanno sul nemico, uno per giocatore (`e.segni[id]`): li mettono le tecniche con `marca`, li fa esplodere il colpo finale (`esplode`);
//   · l'**esplosione corre** da un nemico segnato al più vicino (`corri`), e chi muore segnato scoppia (`scoppiaMorto`): sono colpi che arrivano dopo,
//     ognuno al suo momento, in `p.scoppi`;
//   · il **lampo** della Via, le tacche di **Slancio**, chi **barcolla**, i **lumi** che escono da chi cade.
import { SKILLS, BUFFS, VIE, SLANCIO, SEGNI, GCD_MS, segnoDi, lampoDi } from '../shared/data.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;
const LUCE_MS = 130;              // un incantesimo finisce tanto prima del tempo globale: la luce fa in tempo a lasciare le mani
const MIRATE = ['strike', 'aoe_target', 'debuff', 'taunt'];
const lontani = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);

const metodi = {
  maestriaDi(p) { return (p.ch.via && VIE[p.ch.via].maestria) || {}; },

  // ------------------------------------------------------------ il passo e la coda
  // Lo Slancio accorcia il tempo globale e i lanci: è quello che si sente quando si gioca bene.
  passo(p) { return 1 - (p.slancio || 0) * SLANCIO.passoPct / 100; },
  // … e il gesto va svelto quanto serve a starci dentro (nel client: Gesti.FRETTA)
  velocitaGesto(p) { return Math.round(Math.max(1, Math.min(1.35, GCD_MS / this.gcdMs(p))) * 100) / 100; },

  // Quanto manca a chi gioca per poter lanciare un'altra tecnica del tempo globale (ms).
  occupato(p, t) { return Math.max(0, p.gcdUntil - t, p.casting ? p.casting.until - t : 0); },

  accoda(p, sid, tid, manca) {
    p.coda = { sid, tid, at: NOW() + manca };
    this.alMomento(p, manca);
  },

  // Il giro del mondo passa ogni 50 ms: la tecnica in coda, i lanci che finiscono e gli scoppi hanno la loro sveglia, sennò il passo sarebbe zoppo.
  alMomento(p, ms) {
    setTimeout(() => { if (p.online && !p.dead) try { this.passoOra(p, NOW()); } catch (e) { console.error('Errore nel combattimento:', e); } }, Math.max(0, ms));
  },

  // Da updatePlayer e dalla sveglia: gli scoppi che toccano adesso, il lancio che finisce, la tecnica in coda.
  passoOra(p, t) {
    while (p.scoppi.length && p.scoppi[0].at <= t) p.scoppi.shift().fa();
    if (p.casting && t >= p.casting.until) {
      const c = p.casting;
      p.casting = null;
      this.send(p, { t: 'castend', ok: 1 });
      this.resolveSkill(p, c.sid, this.ancoraVivo(p, SKILLS[c.sid], c.tid), 0, c.peso);
    }
    if (p.coda && !p.casting && t >= p.coda.at - 1) this.scocca(p);
  },

  // La tecnica in coda parte. Se intanto il suo bersaglio è caduto passa a chi ci sta già combattendo, il più vicino.
  scocca(p) {
    const q = p.coda, sk = SKILLS[q.sid], t = NOW();
    p.coda = null;
    const lvl = this.lvlOf(p, q.sid);
    if (!lvl || (p.mounted && !sk.mount)) return this.skfail(p, q.sid);
    if (p.stunUntil > t) return this.skfail(p, q.sid, 'Stordimento: aspetta che passi');
    if ((p.cds[q.sid] || 0) > t + 150) return this.skfail(p, q.sid);
    const chi = this.ancoraVivo(p, sk, q.tid), chk = this.checkSkill(p, sk, lvl, chi);
    if (chk.err) return this.skfail(p, q.sid, chi ? chk.err : '');
    this.lancia(p, q.sid, chi);
  },

  // A chi va una tecnica il cui bersaglio è appena caduto, magari di uno scoppio che a schermo non è ancora arrivato: a chi ce l'ha già con p, il più vicino.
  // Un colpo finale solo a chi ha abbastanza segni (o col lampo acceso): a vuoto su un altro costerebbe caro a chi non ha sbagliato niente. 0 = a nessuno, e in silenzio.
  ancoraVivo(p, sk, tid) {
    const e = this.ents.get(tid);
    if (!tid || !MIRATE.includes(sk.type) || (e && !e.dead && !(e.kind === 'mob' && e.hp <= 0))) return tid;
    if (!sk.finale || p.buffs.some((b) => BUFFS[b.id].finaleGratis || (BUFFS[b.id].lampo && (BUFFS[b.id].consume || []).includes(sk.id)))) return this.ilPiuAddosso(p, sk);
    const [m] = this.addosso(p, sk, 40).sort((a, b) => this.segniDi(b, p) - this.segniDi(a, p));
    return m && this.segniDi(m, p) >= SEGNI.buono ? m.id : 0;
  },

  // Il nemico più vicino a portata che ce l'ha già con p (mai uno che non c'entra: non si svegliano altri branchi).
  ilPiuAddosso(p, sk) {
    const [e] = this.addosso(p, sk, 1);
    return e ? e.id : 0;
  },
  addosso(p, sk, quanti) { return this.giaAddosso(p, p.x, p.z, (sk.range === 'weapon' ? p.range : sk.range || 0) + 2, quanti); },
  // … e tutti quelli attorno a un punto. `tranne`: chi non vale.
  giaAddosso(p, x, z, raggio, quanti, tranne = null) {
    const l = [];
    for (const e of this.ents.values()) {
      if (e.kind !== 'mob' || e === tranne || !this.canAttack(p, e) || !(e.target === p.id || (e.aggro && e.aggro.has(p.id)) || e.d.dummy)) continue;
      const d = Math.hypot(e.x - x, e.z - z) - this.radiusOf(e);
      if (d <= raggio) l.push({ e, d });
    }
    return l.sort((a, b) => a.d - b.d).slice(0, quanti).map((q) => q.e);
  },

  // Sta già combattendo con qualcuno (o è un altro giocatore): le esplosioni prendono solo questi, sennò una catena sveglia i branchi vicini che non c'entravano.
  inLotta(e) { return e.kind !== 'mob' || !!e.d.dummy || !!e.target || !!(e.aggro && e.aggro.size); },

  // Una tecnica del tempo globale parte adesso.
  lancia(p, sid, tid) {
    const sk = SKILLS[sid], t = NOW(), pieno = this.gcdMs(p);
    p.gcdUntil = t + pieno;
    p.coda = null;
    const sveglia = (sk.ruolo === 'accumulo' || sk.base) && p.buffs.some((b) => BUFFS[b.id].risveglio && BUFFS[b.id].risveglio.istantanei);
    if (sk.cast && !sveglia && !this.hasBuffWith(p, 'instant', sid)) {
      const { ms, peso } = this.ritmoTecnica(p, sk.cast), giro = Math.max(pieno, Math.round(ms * this.passo(p))), lancio = Math.max(300, giro - LUCE_MS);
      p.gcdUntil = t + giro;                       // un lancio lungo (la Sfera) occupa più del tempo globale
      p.casting = { sid, tid, until: t + lancio, x: p.x, z: p.z, peso };
      this.send(p, { t: 'cast', s: sid, ms: lancio, gcd: giro });
      this.fx(p, { k: 'cast', s: p.id, sk: sid, ms: lancio });
      return this.alMomento(p, lancio);
    }
    this.resolveSkill(p, sid, tid, pieno);
  },

  // ------------------------------------------------------------ i segni
  segniDi(e, p) {
    const m = e && e.segni && e.segni[p.id];
    return m && m.until > NOW() ? m.n : 0;
  },

  // `da`: il nemico da cui il segno è saltato (la Scintilla del Fulmine, lo scoppio di chi cade): il client lo fa vedere arrivare da lì.
  mettiSegni(p, e, k, lvl = 1, da = 0) {
    if (!k || !this.canAttack(p, e)) return 0;
    const n = Math.min(SEGNI.max, this.segniDi(e, p) + k);
    (e.segni || (e.segni = {}))[p.id] = { n, until: NOW() + SEGNI.dur * 1000 };
    this.fx(e, { k: 'segni', d: e.id, s: p.id, g: segnoDi(p.cls, p.ch.via).id, n, ms: SEGNI.dur * 1000, ...(da ? { da } : {}) });
    const mae = this.maestriaDi(p);          // Via dei Pugnali: ogni Marchio avvelena
    if (mae.veleno) this.applyDot(p, e, { id: 'veleno', dot: mae.veleno }, lvl, 0, p.atk, p.dmgPct);
    return n;
  },

  // I segni se ne vanno esplodendo: rende quanti erano. `di_piu`: { da } da chi è saltata l'esplosione, { verso } a chi volano (il guaritore).
  togliSegni(p, e, di_piu = {}) {
    const n = this.segniDi(e, p), cera = !!(e.segni && e.segni[p.id]);
    if (e.segni) delete e.segni[p.id];
    if (n || cera) this.fx(e, { k: 'segni', d: e.id, s: p.id, g: segnoDi(p.cls, p.ch.via).id, n: 0, boom: n, ...di_piu });
    return n;
  },

  // ------------------------------------------------------------ il colpo finale
  // Quanti segni trova, e quanti ne vale: un lampo o l'Occasione lo fanno contare di più. null se la tecnica non fa esplodere niente.
  finaleDi(p, sk, target, usati) {
    const E = sk.esplode;
    if (!E) return null;
    const f = { n: 0, vale: 0, tutti: false, scudo: 1, cura: 1, fonti: null, lampo: false };
    if (E.cura) {          // il guaritore: contano i Petali di tutti i nemici attorno
      f.fonti = this.hostilesAround(p, p.x, p.z, 25).filter((e) => this.segniDi(e, p));
      f.n = Math.min(SEGNI.max, f.fonti.reduce((a, e) => a + this.segniDi(e, p), 0));
    } else f.n = this.segniDi(target, p);
    f.vale = f.n;
    for (const b of usati) {
      const d = BUFFS[b.id];
      f.vale = Math.max(f.vale, d.vale || 0);
      if (d.tutti) f.tutti = true;
      f.scudo *= d.scudo || 1; f.cura *= d.cura || 1;
      f.lampo = f.lampo || !!(d.lampo || d.finaleGratis);
    }
    return f;
  },

  // Com'è andato il finale, per lo Slancio. `saltati`: { quanti, segni } di quelli presi dalla catena; `caduto`: il bersaglio è morto. Rende true se è stato a vuoto.
  contaFinale(p, f, saltati, caduto) {
    const S = SEGNI.slancio, tutti = f.vale + saltati.segni;
    let n = (f.lampo ? S.lampo : 0) + (saltati.quanti >= 2 ? S.catena : 0) + (caduto ? S.uccide : 0), vuoto = false;
    if (f.vale >= SEGNI.max) n += S.pieno;
    else if (tutti >= 8) n += S.branco;
    else if (!f.lampo && !caduto && tutti < SEGNI.buono) { vuoto = tutti <= SEGNI.vuoto; n += vuoto ? S.vuoto : S.pochi; }
    if (n) this.tacche(p, n);
    return vuoto;
  },

  // L'esplosione corre: da un nemico segnato al più vicino che lo è ancora, un salto alla volta. Con `tutti` prende anche chi non ha segni,
  // vicino al primo. `colpisci(e, segni, da)` dà il colpo, al suo momento. Rende quanti ne prenderà e quanti segni hanno.
  corri(p, primo, tutti, colpisci) {
    const S = SEGNI, resto = new Set(), fatti = [{ e: primo, at: 0 }];
    for (const e of this.hostilesAround(p, primo.x, primo.z, S.raggio * 3)) {
      if (e !== primo && (this.segniDi(e, p) || (tutti && this.inLotta(e) && lontani(e, primo) <= S.raggio + this.radiusOf(e)))) resto.add(e);
    }
    let ultimo = 0, quanti = 0, segni = 0;
    while (resto.size) {
      let chi = null, padre = null, md = Infinity;
      for (const f of fatti) for (const e of resto) {
        const d = lontani(e, f.e) - this.radiusOf(e);
        if (d <= S.raggio && d < md) { chi = e; padre = f; md = d; }
      }
      if (!chi) break;
      resto.delete(chi);
      const at = Math.round(Math.max(padre.at + S.salto, ultimo + S.salto * 0.45));
      fatti.push({ e: chi, at }); ultimo = at; quanti++; segni += this.segniDi(chi, p);
      const da = padre.e.id;
      this.scoppia(p, at, () => { if (this.canAttack(p, chi)) colpisci(chi, this.segniDi(chi, p), da); });          // se intanto è caduto, è già scoppiato da sé
    }
    return { quanti, segni };
  },

  // Un colpo che arriva fra `ms` millisecondi.
  scoppia(p, ms, fa) {
    p.scoppi.push({ at: NOW() + ms, fa });
    p.scoppi.sort((a, b) => a.at - b.at);
    this.alMomento(p, ms);
  },

  // Quello che rende ogni segno esploso, secondo la Via: lo scudo di schegge della Montagna, la cura del Loto.
  resaSegni(p, n, f = null) {
    const mae = this.maestriaDi(p), t = NOW();
    if (!n || p.dead) return;
    if (mae.scudo) {
      p.shield = Math.min(Math.round(p.maxHp * 0.3), Math.round((p.shieldUntil > t ? p.shield : 0) + p.maxHp * mae.scudo / 100 * n * (f ? f.scudo : 1)));
      p.shieldUntil = t + 9000;
      p.selfDirty = true;
    }
    if (mae.curaSegno) this.heal(p, p.maxHp * mae.curaSegno / 100 * n * (f ? f.cura : 1));
  },

  // ------------------------------------------------------------ chi muore segnato scoppia
  scoppiaMorto(m) {
    const t = NOW();
    for (const [pid, s] of Object.entries(m.segni || {})) {
      const p = this.ents.get(+pid);
      if (!p || p.kind !== 'player' || p.dead || !(s.n > 0) || s.until <= t) continue;
      this.scoppia(p, SEGNI.morte.fra, () => this.scoppio(p, m, s.n));
    }
  },
  scoppio(p, m, n) {
    const M = SEGNI.morte, mae = this.maestriaDi(p);
    const base = Math.max(p.atk, p.matk) * M.mult * n * (1 + p.dmgPct / 100);
    this.fx(m, { k: 'scoppio', d: m.id, s: p.id, g: segnoDi(p.cls, p.ch.via).id, n, x: r1(m.x), z: r1(m.z), r: r1(M.raggio + this.radiusOf(m) * 0.5) });
    let caduti = 0;
    for (const e of this.hostilesAround(p, m.x, m.z, M.raggio + this.radiusOf(m) * 0.5)) {
      if (e === m || !this.inLotta(e)) continue;
      const r = this.hit(p, e, base * (1 + this.vulnFrom(e, p) / 100), { sk: 'scoppio', aoe: true });
      if (e.kind === 'mob' && e.hp <= 0) caduti++;
      else if (!r.miss) this.mettiSegni(p, e, M.segna, 1, m.id);
    }
    if (caduti) this.tacche(p, SEGNI.slancio.morto);
    if (mae.curaSegno) this.resaSegni(p, n);
    this.provaLampo(p, 'morto');
    p.lastCombat = NOW();
  },

  // Via del Fulmine: ogni Squarcio fa saltare una Scintilla su chi sta lì vicino (tre, se il bersaglio era già pieno).
  saltaScintilla(p, target, era, lvl) {
    const S = this.maestriaDi(p).salta;
    if (!S) return;
    for (const e of this.giaAddosso(p, target.x, target.z, S.raggio, era >= SEGNI.max ? S.pieno : S.n, target)) this.mettiSegni(p, e, 1, lvl, target.id);
  },

  // ------------------------------------------------------------ il lampo della Via
  // È successa una cosa che può accenderlo: 'base' (un colpo base a segno; `q`: in quali casi vale doppio), 'preso' (un colpo subito; `q` = grosso),
  // 'morto' (un nemico segnato è scoppiato). Mentre è acceso la conta resta ferma.
  provaLampo(p, che, q = null) {
    const L = lampoDi(p.cls, p.ch.via);
    if (!L || p.dead || p.buffs.some((b) => b.id === L.buff)) return;
    if (che === 'preso') {
      if (!L.presi) return;
      p.presi = (p.presi || 0) + (q ? L.presi : 1);
      if (p.presi >= L.presi) this.accendiLampo(p);
      return;
    }
    if (che === 'morto') { if (L.morti) p.lampoConta += L.morti; return; }
    p.lampoConta += L.doppio && q && q[L.doppio] ? 2 : 1;
    if (Math.random() * 100 < L.ogni * p.lampoConta) this.accendiLampo(p);
  },
  accendiLampo(p) {
    const L = lampoDi(p.cls, p.ch.via), t = NOW();
    // prima di conoscere la tecnica che accende (la Pioggia di Frecce si impara al 10) vale l'Occasione, che va bene per qualunque finale
    const D = BUFFS[L.buff], id = D.consume && !D.consume.some((s) => this.lvlOf(p, s)) ? 'occasione' : L.buff;
    p.lampoConta = 0; p.presi = 0;
    this.addBuff(p, id, 1);
    for (const s of BUFFS[id].pronta || []) {
      if ((p.cds[s] || 0) <= t) continue;
      p.cds[s] = t;
      this.send(p, { t: 'cd', s, ms: 0, tot: SKILLS[s].cd * 1000, rid: 1 });
    }
  },
  // Il lampo del guaritore: qualcuno del suo gruppo (o lui stesso) è appena sceso sotto metà vita.
  lampoFerito(q) {
    const t = NOW();
    for (const p of this.players) {
      const L = lampoDi(p.cls, p.ch.via);
      if (!L || !L.ferito || p.dead || q.hp / q.maxHp > L.ferito || t < (p.lampoAt || 0) || p.buffs.some((b) => b.id === L.buff)) continue;
      if (p !== q && !(p.party && p.party === q.party && lontani(p, q) <= 30)) continue;
      p.lampoAt = t + L.riposo * 1000;
      this.accendiLampo(p);
    }
  },

  // ------------------------------------------------------------ Slancio
  tacche(p, quante) {
    const prima = p.slancio;
    p.slancio = Math.max(0, Math.min(SLANCIO.max, p.slancio + quante));
    this.tieniSlancio(p);
    if (p.slancio !== prima) { this.recalc(p); p.resDirty = true; }
  },
  // Un colpo a segno, anche normale, tiene accese le tacche che ci sono; non ne dà di nuove.
  tieniSlancio(p) { p.slancioUntil = NOW() + SLANCIO.windowMs; },

  // Un colpo grosso preso in pieno (le zone che si aprono a terra): lo Slancio se ne va e per un attimo non si lancia niente. Chi è saldo
  // (scudo che regge, Baluardo, pelle di pietra o di bronzo) non barcolla.
  barcolla(p, assorbito) {
    const t = NOW();
    if (p.dead || t < (p.barcollaAt || 0) + SEGNI.saldoMs) return;
    if (assorbito || p.buffs.some((b) => BUFFS[b.id].saldo)) return;
    p.barcollaAt = t;
    if (p.casting) this.cancelCast(p);
    const ms = SEGNI.barcolla;
    p.coda = null;
    p.gcdUntil = Math.max(p.gcdUntil, t + ms);
    this.tacche(p, -SLANCIO.max);
    this.fx(p, { k: 'barcolla', s: p.id, ms });
    this.send(p, { t: 'cd', s: '', ms: 0, gcd: ms });
  },

  // ------------------------------------------------------------ i lumi
  // Da chi cade escono braci di vita o di risorsa. Ognuno vede e raccoglie le sue: basta passarci vicino.
  lasciaLumi(m) {
    const L = SEGNI.lumi, t = NOW();
    if (m.d.dummy || !m.aggro) return;
    const segnato = !!m.segni && Object.values(m.segni).some((s) => s.n > 0 && s.until > t);
    const pochi = m.d.boss || m.d.stone ? L.boss : m.maxHp >= 1000 ? L.elite : 0;
    for (const pid of m.aggro.keys()) {
      const p = this.ents.get(pid);
      if (!p || p.kind !== 'player' || p.dead || !p.online || lontani(p, m) > 40) continue;
      let n = pochi;
      if (!n && Math.random() * 100 < (segnato ? L.catena : L.pct)) n = 1;
      for (let i = 0; i < n; i++) {
        // serve di più quello che manca di più
        const vita = Math.random() < (p.hp / p.maxHp < 0.6 ? 0.75 : p.hp >= p.maxHp ? 0.1 : 0.35);
        const a = Math.random() * Math.PI * 2, d = n > 1 ? 0.8 + Math.random() * 1.6 : Math.random() * 0.6;
        const q = { id: this.nuovoLume = (this.nuovoLume || 0) + 1, x: m.x + Math.sin(a) * d, z: m.z + Math.cos(a) * d, vita, da: t + L.dopo + i * 90, fino: t + L.dur * 1000 };
        p.lumi.push(q);
        this.send(p, { t: 'fx', k: 'lume', id: q.id, x: r1(q.x), z: r1(q.z), v: vita ? 1 : 0, ms: L.dur * 1000 });
      }
    }
  },
  tickLumi(p, t) {
    const L = SEGNI.lumi;
    p.lumi = p.lumi.filter((q) => {
      if (t > q.fino) return false;
      if (t < q.da || Math.hypot(p.x - q.x, p.z - q.z) > L.raggio) return true;
      if (q.vita) this.heal(p, p.maxHp * L.vita / 100);
      else this.giveRes(p, L.risorsa);
      this.send(p, { t: 'fx', k: 'lume', id: q.id, preso: 1 });
      return false;
    });
  },
};

export function installaSegni(World) {
  Object.assign(World.prototype, metodi);
}

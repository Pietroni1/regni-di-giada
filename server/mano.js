// LA MANO — chi gioca bene la sua Via accelera, chi scarica a caso si impaccia. Metodi aggiunti a World (installaMano in fondo a server/world.js); numeri e parole in
// shared/mano.js, il perché in note/mano.md. Le otto Vie (server/vie.js) restano quelle che sono: qui si guarda solo come vengono usate.
//
//   · `giudica`      un colpo finale è partito: quanto era preparato, che cosa rende o toglie in Slancio, se è stato a vuoto;
//   · `provaLampo`   ogni Via ha il suo lampo: un tasto che si accende, gratis e più forte (`lampoSu` dice quale vale per la tecnica che parte);
//   · `scoppiaMorto` chi cade carico (di Statica, di Marchi, di ferite) scoppia addosso ai vicini e li carica: sono colpi che arrivano dopo, in `p.scoppi`;
//   · `barcolla`     una zona a terra presa in pieno: via lo Slancio, e per un attimo non si lancia niente;
//   · `lasciaLumi`   le braci di vita e di risorsa che escono da chi cade.
import { SKILLS, BUFFS, SLANCIO, MANO, LAMPI } from '../shared/data.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;
const lontani = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);

const metodi = {
  // ------------------------------------------------------------ colpi che arrivano dopo
  // Un colpo fra `ms` millisecondi. Il giro del mondo passa ogni 50 ms: questi hanno la loro sveglia, sennò una catena andrebbe a scatti.
  scoppia(p, ms, fa) {
    p.scoppi.push({ at: NOW() + ms, fa });
    p.scoppi.sort((a, b) => a.at - b.at);
    setTimeout(() => { if (p.online && !p.dead) try { this.passoOra(p, NOW()); } catch (e) { console.error('Errore in un colpo che arriva dopo:', e); } }, Math.max(0, ms));
  },
  passoOra(p, t) { while (p.scoppi.length && p.scoppi[0].at <= t) p.scoppi.shift().fa(); },

  // ------------------------------------------------------------ il colpo finale
  // Quanto è preparato, da 0 a 5, prima che parta (`n`: i punti che spende). Ogni Via lo misura a modo suo. null = non lo giudica nessuno: non è un finale, o si sta ancora
  // imparando (prima della Via).
  preparato(p, sk, target, n) {
    if (!sk.finale || !p.ch.via) return null;
    let q = n;
    switch (p.ch.via) {
      case 'arco': q = this.frecceFuori(p); break;                                                        // le frecce che torneranno
      case 'ossario': q = p.servi ? p.servi.lista.length : 0; break;                                      // gli scheletri da gettarci dentro
      case 'messe': q = target && (this.maturo(p, target) || this.inLotta(p, target.x, target.z, this.motore(p).giro, 9).some((e) => this.maturo(p, e))) ? MANO.pieno : n; break;      // se c'è una testa matura, va sempre bene
      case 'trapasso': q = MANO.pieno; break;                                                             // una cura non è mai sprecata
      default: if (sk.esplode) q = this.marchiDi(target, p);                                              // i Marchi da far scoppiare
    }
    return Math.min(MANO.pieno, q);
  },

  // Com'è andato il finale (il colpo stesso ha già pesato quello che valeva: `resa`, in resolveSkill).
  giudica(p, c) {
    const { fxd, target, pronto: n } = c, S = MANO.slancio;
    if (n === null || c.gratis) return;
    const caduto = !!target && target.kind === 'mob' && target.hp <= 0;
    let t = (c.lampo ? S.lampo : 0) + (c.colpiti.size >= 3 ? S.catena : 0) + (caduto ? S.uccide : 0);
    if (n >= MANO.pieno) t += S.pieno;
    else if (n >= MANO.buono) t += S.buono;
    else if (!caduto && c.colpiti.size < 3) {
      t += n <= MANO.vuoto ? S.vuoto : S.scarso;
      if (n <= MANO.vuoto) { fxd.vu = 1; c.rimbalzo = MANO.rimbalzo; p.gcdUntil = Math.max(p.gcdUntil, c.t) + MANO.rimbalzo; }
    }
    fxd.pr = n;
    if (t) this.tacche(p, t);
  },

  // ------------------------------------------------------------ Slancio (CORSA, shared/data.js, dice che cosa fa a ogni classe quando è pieno)
  tacche(p, quante) {
    const prima = p.slancio;
    p.slancio = Math.max(0, Math.min(SLANCIO.max, p.slancio + quante));
    p.slancioResto = 0;
    this.tieniSlancio(p);
    if (p.slancio !== prima) { this.recalc(p); p.resDirty = true; }
  },
  tieniSlancio(p) { p.slancioUntil = NOW() + SLANCIO.windowMs; },

  // ------------------------------------------------------------ il lampo della Via
  // Quello acceso che vale per questa tecnica (la sua voce in BUFFS), se c'è.
  lampoSu(p, sid) {
    const b = p.buffs.find((q) => BUFFS[q.id].lampo && BUFFS[q.id].consume.includes(sid));
    return b ? BUFFS[b.id] : null;
  },

  // È successa una cosa che può accenderlo: 'base' (un colpo base a segno, `c` quello di resolveSkill), 'preso' (un colpo subito; `c` = grosso), 'morto' (un nemico è caduto
  // vicino). La probabilità cresce finché non arriva, e mentre è acceso la conta resta ferma.
  provaLampo(p, che, c = null) {
    const L = LAMPI[p.ch.via];
    if (!L || p.dead || p.buffs.some((b) => b.id === L.buff)) return;
    if (che === 'preso') {
      if (!L.presi) return;
      p.presi = (p.presi || 0) + (c ? L.presi : 1);
      if (p.presi >= L.presi) this.accendiLampo(p);
      return;
    }
    if (che === 'morto') { p.lampoConta += L.morti || 0; return; }
    p.lampoConta += L.doppio && this.valeDoppio(p, L.doppio, c) ? 2 : 1;
    if (Math.random() * 100 < L.ogni * p.lampoConta) this.accendiLampo(p);
  },
  valeDoppio(p, che, c) {
    switch (che) {
      case 'corsa': return !!c.fxd.co;
      case 'spalle': return !!c.target && this.isBehind(p, c.target);
      case 'lontano': return !!c.target && lontani(p, c.target) > 8;
      case 'maturo': return c.eraMaturo;
      case 'ferito': return p.hp < p.maxHp * 0.5;
      case 'servi': return !!p.servi && p.servi.lista.length >= 3;
    }
    return false;
  },
  accendiLampo(p) {
    const L = LAMPI[p.ch.via], t = NOW();
    if (!L) return;
    const D = BUFFS[L.buff];
    p.lampoConta = 0; p.presi = 0;
    // prima di conoscere la tecnica che accende (la Pioggia di Frecce si impara al 10) vale l'Occasione, che va bene per il finale
    if (!D.consume.some((s) => this.lvlOf(p, s))) return this.addBuff(p, 'occasione', 1);
    this.addBuff(p, L.buff, 1, true);
    for (const s of D.pronta || []) {
      if ((p.cds[s] || 0) <= t) continue;
      p.cds[s] = t;
      this.send(p, { t: 'cd', s, ms: 0, tot: this.tecnicaDi(p, s).cd * 1000, rid: 1 });
    }
  },
  // Il lampo del guaritore: uno del suo gruppo (o lui stesso) è appena sceso sotto metà vita.
  lampoCompagno(q) {
    const t = NOW();
    for (const p of this.players) {
      const L = LAMPI[p.ch.via];
      if (!L || !L.compagno || p.dead || q.hp / q.maxHp > L.compagno || t < (p.lampoAt || 0) || p.buffs.some((b) => b.id === L.buff)) continue;
      if (p !== q && !(p.party && p.party === q.party && lontani(p, q) <= 30)) continue;
      p.lampoAt = t + L.riposo * 1000;
      this.accendiLampo(p);
    }
  },

  // ------------------------------------------------------------ chi cade carico scoppia
  // Quanta carica di p aveva addosso (0 = niente): Statica, Marchi, o la ferita del Salasso.
  carico(p, m) {
    if (!MANO.scoppio[p.ch.via]) return 0;
    return p.ch.via === 'salasso' ? (this.sanguina(p, m) ? 1 : 0) : this.marchiDi(m, p);
  },
  scoppiaMorto(m) {
    if (m.d.dummy || !m.aggro) return;
    for (const pid of m.aggro.keys()) {
      const p = this.ents.get(pid);
      if (!p || p.kind !== 'player' || p.dead) continue;
      if (lontani(p, m) <= 30) this.provaLampo(p, 'morto');
      const n = this.carico(p, m);
      if (n) this.scoppia(p, MANO.scoppio.fra, () => this.scoppio(p, m, n));
    }
  },
  scoppio(p, m, n) {
    const S = MANO.scoppio[p.ch.via];
    if (!S) return;                          // intanto ha cambiato Via
    const base = Math.max(p.atk, p.matk) * S.mult * n * (1 + p.dmgPct / 100);
    this.fx(m, { k: 'scoppio', d: m.id, s: p.id, g: S.tipo, n, x: r1(m.x), z: r1(m.z), r: S.m });
    let caduti = 0;
    for (const e of this.inLotta(p, m.x, m.z, S.m, 8)) {
      if (e === m) continue;
      const r = this.hit(p, e, base * (1 + this.vulnFrom(e, p) / 100), { sk: 'scoppio', aoe: true, servo: true });          // `servo`: non chiama altri branchi
      if (e.kind === 'mob' && e.hp <= 0) caduti++;
      else if (!r.miss && this.canAttack(p, e)) {
        if (S.tipo === 'sangue') this.ferisci(p, e);          // server/anime.js
        else this.mettiMarchi(p, e, 1, 1);
      }
    }
    if (S.vita) this.heal(p, p.maxHp * S.vita / 100, 'silent');
    if (caduti) this.tacche(p, MANO.slancio.morto);
    p.lastCombat = NOW();
  },

  // ------------------------------------------------------------ una zona a terra presa in pieno
  // Chi è saldo no: uno scudo che l'ha fermata tutta, la Pelle di Pietra, tre pietre che girano attorno. `altro`: non era un segno a terra (il client non spiega i segni).
  barcolla(p, fermata, altro) {
    const t = NOW();
    if (p.dead || fermata || t < (p.barcollaAt || 0) + MANO.saldoMs) return;
    if (p.buffs.some((b) => b.id === 'pelle_pietra' || b.id === 'sudario') || (p.ch.via === 'montagna' && p.pts >= 3)) return;
    p.barcollaAt = t;
    if (p.casting) this.cancelCast(p);
    p.gcdUntil = Math.max(p.gcdUntil, t + MANO.barcolla);
    this.tacche(p, -SLANCIO.max);
    this.fx(p, { k: 'barcolla', s: p.id, ms: MANO.barcolla, ...(altro ? { altro: 1 } : {}) });
    this.send(p, { t: 'cd', s: '', ms: 0, gcd: MANO.barcolla });
  },

  // ------------------------------------------------------------ i lumi
  // Da chi cade escono braci di vita o di risorsa. Ognuno vede e raccoglie le sue: basta passarci vicino.
  lasciaLumi(m) {
    const L = MANO.lumi, t = NOW();
    if (m.d.dummy || !m.aggro) return;
    const pochi = m.d.boss || m.d.stone ? L.boss : m.d.hp >= 1000 ? L.elite : 0;
    for (const pid of m.aggro.keys()) {
      const p = this.ents.get(pid);
      if (!p || p.kind !== 'player' || p.dead || !p.online || lontani(p, m) > 40) continue;
      let n = pochi;
      if (!n && Math.random() * 100 < (this.carico(p, m) ? L.carico : L.pct)) n = 1;
      for (let i = 0; i < n; i++) {
        const vita = Math.random() < (p.hp / p.maxHp < 0.6 ? 0.75 : p.hp >= p.maxHp ? 0.1 : 0.35);          // serve di più quello che manca di più
        const a = Math.random() * Math.PI * 2, d = n > 1 ? 0.8 + Math.random() * 1.6 : Math.random() * 0.6;
        const q = { id: this.nuovoLume = (this.nuovoLume || 0) + 1, x: m.x + Math.sin(a) * d, z: m.z + Math.cos(a) * d, vita, da: t + L.dopo + i * 90, fino: t + L.dur * 1000 };
        p.lumi.push(q);
        this.send(p, { t: 'fx', k: 'lume', id: q.id, x: r1(q.x), z: r1(q.z), v: vita ? 1 : 0, ms: L.dur * 1000 });
      }
    }
  },
  tickLumi(p, t) {
    const L = MANO.lumi;
    p.lumi = p.lumi.filter((q) => {
      if (t > q.fino) return false;
      if (t < q.da || Math.hypot(p.x - q.x, p.z - q.z) > L.raggio) return true;
      if (q.vita) this.heal(p, p.maxHp * L.vita / 100);
      else this.giveRes(p, L.risorsa);
      this.send(p, { t: 'fx', k: 'lume', id: q.id, preso: 1 });
      return false;
    });
  },

  // Si cade, o si cambia Via.
  manoPulisci(p) { p.scoppi = []; p.lampoConta = 0; p.presi = 0; p.maturoOra = 0; p.buffs = p.buffs.filter((b) => !BUFFS[b.id].lampo); },

  // /pieno (Game Master, prove e foto): il colpo finale è pronto al massimo, come lo vuole la Via; chi lo combatte (e chi si è chiamato con /spawn) è carico, ferito, o maturo.
  riempi(p) {
    const vicini = this.hostilesAround(p, p.x, p.z, 22).filter((e) => e.kind !== 'mob' || e.d.dummy || e.evocato || e.aggro.has(p.id));          // non chi sta nella sala accanto e non sa niente
    p.pts = 5; p.lastCombat = NOW(); p.selfDirty = true;
    for (const e of vicini) {
      this.mettiMarchi(p, e, 5, this.lvlOf(p, 'colpo_rapido') || 1);
      if (p.ch.via === 'salasso') this.ferisci(p, e);
      if (p.ch.via === 'messe' && e.kind === 'mob' && !e.d.dummy && !e.d.boss && !e.d.stone) { e.hp = Math.min(e.hp, Math.ceil(e.maxHp * 0.28)); this.touch(e); }          // maturi
    }
    this.rialzaGratis(p, 5);
  },

  // /lampo, /slancio n, /barcolla (Game Master)
  provaMano(p, che, n) {
    if (che === 'lampo') { if (!p.ch.via) return this.sys(p, 'Il lampo arriva con la Via.'); return this.accendiLampo(p); }
    if (che === 'slancio') return this.tacche(p, (Number.isFinite(n) ? n : SLANCIO.max) - p.slancio);
    p.barcollaAt = 0; this.barcolla(p, false);
  },
};

export function installaMano(World) { Object.assign(World.prototype, metodi); }

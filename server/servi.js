// L'esercito della Via dell'Ossario: ogni Osso rialza uno scheletro (tecnica `evoca_servi`), fino a cinque, che per un po' combatte da solo; le Fauci
// della Tomba li fanno scoppiare tutti. I numeri in shared/vie.js (VIE.ossario.motore).
//
// Sul server non sono entità: niente vita, niente minaccia propria, niente strada da cercare. Sono colpi a tempo di chi li ha
// chiamati, ognuno col suo passo e la sua scadenza; dove stanno e come si muovono lo disegna il client (godot/script/servi.gd), che a ogni colpo
// `evoca_servi` fa colpire il servo `i` (da 1 a 5: il posto, non il numero). Un loro colpo (`servo`) non fa chiamare il branco a chi lo prende:
// altrimenti, passando da uno all'altro, svegliavano mezza zona e chi li aveva chiamati ne restava sommerso. Così non pesano sul server e non
// possono restare incastrati in una Prova.
import { skillVal } from '../shared/data.js';

const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);

export function installaServi(World) {
  Object.assign(World.prototype, {
    // Tutte le Ossa che servono: una a testa, nei posti liberi.
    rialza(p, c) {
      const S = this.motore(p).servi, t = c.t, V = p.servi || (p.servi = { lista: [], ordine: 0, lvl: 1 });
      V.lvl = c.lvl;
      const su = [];
      for (let i = 1; i <= S.max && p.pts > 0; i++) {
        if (V.lista.some((q) => q.i === i)) continue;
        p.pts--;
        // salgono dalla terra in un secondo, uno dopo l'altro; poi ognuno ha il suo tempo
        V.lista.push({ i, prox: t + 1000 + su.length * 160 + Math.random() * 300, fino: t + S.dur * 1000 + su.length * 160 });
        su.push(i);
      }
      p.resDirty = true;
      this.fx(p, { k: 'servi', s: p.id, su, ms: S.dur * 1000 });
    },

    // Uno scheletro che nessuno ha pagato: chi muore nelle Fauci aperte (server/anime.js), quelli della Danza Macabra (server/mano.js). Rende quanti se ne sono alzati.
    rialzaGratis(p, quanti) {
      const S = this.motore(p).servi, t = Date.now();
      if (!S || p.dead) return 0;
      const V = p.servi || (p.servi = { lista: [], ordine: 0, lvl: this.lvlOf(p, 'evoca_servi') || 1 }), su = [];
      for (let i = 1; i <= S.max && su.length < quanti; i++) {
        if (V.lista.some((q) => q.i === i)) continue;
        V.lista.push({ i, prox: t + 1000 + su.length * 160 + Math.random() * 300, fino: t + S.dur * 1000 + su.length * 160 });
        su.push(i);
      }
      if (su.length) this.fx(p, { k: 'servi', s: p.id, su, ms: S.dur * 1000 });
      return su.length;
    },

    congedaServi(p) {
      if (!p.servi) return;
      p.servi = null;
      this.fx(p, { k: 'servi', s: p.id, n: 0 });
    },

    ordinaServi(p, e) { if (p.servi) p.servi.ordine = e.id; },

    // Chi colpiscono: chi è stato indicato con la Punta d'Osso; sennò gli altri che ce l'hanno con chi li ha chiamati, il più vicino a lui; se non ce
    // n'è, quello che sta colpendo.
    bersaglioServi(p, raggio) {
      const o = this.ents.get(p.servi.ordine);
      if (o && this.canAttack(p, o) && dist(p, o) <= raggio + this.radiusOf(o)) return o;
      p.servi.ordine = 0;
      const e = this.ents.get(p.ultimoColpito);
      let scelto = null, min = raggio;
      for (const m of this.hostilesAround(p, p.x, p.z, raggio)) {
        if (m === e || m.kind !== 'mob' || m.d.stone || m.d.dummy || !m.aggro.has(p.id) || !this.canAttack(p, m)) continue;
        const d = dist(p, m);
        if (d < min) { min = d; scelto = m; }
      }
      return scelto || (e && this.canAttack(p, e) && dist(p, e) <= raggio + this.radiusOf(e) ? e : null);
    },

    tickServi(p, t) {
      const V = p.servi, S = this.motore(p).servi;
      if (!S || p.dead || p.hidden) return this.congedaServi(p);
      const finiti = V.lista.filter((q) => t >= q.fino);
      if (finiti.length) {
        V.lista = V.lista.filter((q) => t < q.fino);
        this.fx(p, { k: 'servi', s: p.id, giu: finiti.map((q) => q.i) });
      }
      if (!V.lista.length) { p.servi = null; return; }
      for (const q of V.lista) {
        if (t < q.prox) continue;
        q.prox = t + S.ogni * 1000;
        const e = this.bersaglioServi(p, S.raggio);
        if (!e) continue;
        const colpo = p.matk * skillVal(S.mult, V.lvl);
        const pct = (tgt) => 1 + (p.dmgPct + this.vulnFrom(tgt, p) + (tgt.id === V.ordine ? S.ordine : 0)) / 100;
        this.hit(p, e, colpo * pct(e), { sk: 'evoca_servi', i: q.i, servo: true });
        // il colpo è largo: ne prende anche chi gli sta accanto, se ce l'ha già con chi li ha chiamati (a svegliare altri non ci pensano)
        for (const m of this.hostilesAround(p, e.x, e.z, S.attorno)) {
          if (m !== e && m.kind === 'mob' && !m.d.stone && (m.d.dummy || m.aggro.has(p.id)) && this.canAttack(p, m)) this.hit(p, m, colpo * S.aCanto * pct(m), { sk: 'evoca_servi', servo: true });
        }
      }
    },

    // Le Fauci li chiamano tutti: ognuno si getta sul bersaglio e scoppia. Lui li prende uno per uno, chi gli sta attorno tutti insieme.
    scoppianoServi(p, c) {
      const B = this.motore(p).scoppio, V = p.servi;
      if (!V || !V.lista.length) { c.fxd.n = 0; return; }
      const chi = V.lista.map((q) => q.i), e = c.target, k = skillVal(B.mult, c.lvl) / skillVal(c.sk.mult, c.lvl);
      p.servi = null;
      const attorno = this.hostilesAround(p, e.x, e.z, B.raggio).filter((m) => m !== e);
      c.scala(k);
      chi.forEach((_, i) => c.strikeOne(e, i + 1));
      c.scala(k * chi.length * B.altri / 100);
      for (const m of attorno) c.strikeOne(m, 1);
      c.scala(1);
      c.fxd.n = chi.length;
      this.fx(p, { k: 'servi', s: p.id, giu: chi, su_di: e.id });
      if (c.lampo && c.lampo.restano) this.scoppia(p, 900, () => this.rialzaGratis(p, chi.length));          // Danza Macabra: ci si gettano, e si rialzano (server/mano.js)
    },
  });
}

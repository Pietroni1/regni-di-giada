// I servi del Negromante (Via dell'Ossario, tecnica `evoca_servi`): tre scheletri che per la durata dell'effetto si gettano su
// ciò che chi li ha chiamati sta colpendo.
//
// Sul server non sono entità: niente vita, niente minaccia propria, niente strada da cercare. Sono colpi a tempo di chi li ha
// chiamati, ognuno col suo passo; dove stanno e come si muovono lo disegna il client (godot/script/servi.gd), che a ogni colpo
// `evoca_servi` fa colpire il servo `i`. Un loro colpo (`servo`) non fa chiamare il branco a chi lo prende: altrimenti, passando da
// uno all'altro, svegliavano mezza zona e chi li aveva chiamati ne restava sommerso. Così non pesano sul server e non possono restare incastrati in una Prova.
import { SKILLS, BUFFS, skillVal } from '../shared/data.js';

const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);

export function installaServi(World) {
  Object.assign(World.prototype, {
    chiamaServi(p, sk, lvl, t) {
      const S = sk.servi, ms = BUFFS[sk.buff].dur * 1000;
      p.servi = { sid: sk.id, lvl, fino: t + ms, prox: [] };
      // salgono dalla terra in un secondo, uno dopo l'altro; poi ognuno ha il suo tempo
      for (let i = 0; i < S.quanti; i++) p.servi.prox.push(t + 1100 + i * S.ogni * 1000 / S.quanti);
      this.fx(p, { k: 'servi', s: p.id, n: S.quanti, ms });
    },

    // Chi colpiscono: prima gli altri che ce l'hanno con chi li ha chiamati, il più vicino a lui, e solo se non ce n'è quello che sta colpendo.
    // (Tutti sullo stesso sembrava più utile ed era peggio: glielo ammazzavano a metà del lancio, e il lancio andava perso.)
    bersaglioServi(p, raggio) {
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
      const V = p.servi, sk = SKILLS[V.sid], S = sk.servi;
      if (t >= V.fino || p.dead || p.hidden) { p.servi = null; this.fx(p, { k: 'servi', s: p.id, n: 0 }); return; }
      for (let i = 0; i < V.prox.length; i++) {
        if (t < V.prox[i]) continue;
        V.prox[i] = t + S.ogni * 1000;
        const e = this.bersaglioServi(p, S.raggio);
        if (!e) continue;
        this.hit(p, e, p.matk * skillVal(S.mult, V.lvl) * (1 + (p.dmgPct + this.vulnFrom(e, p)) / 100), { sk: V.sid, i: i + 1, servo: true });
        // il colpo è largo: ne prende anche chi gli sta accanto, se ce l'ha già con chi li ha chiamati (a svegliare altri non ci pensano)
        for (const q of this.hostilesAround(p, e.x, e.z, S.attorno)) {
          if (q !== e && q.kind === 'mob' && !q.d.stone && (q.d.dummy || q.aggro.has(p.id)) && this.canAttack(p, q)) this.hit(p, q, p.matk * skillVal(S.mult, V.lvl) * S.aCanto * (1 + (p.dmgPct + this.vulnFrom(q, p)) / 100), { sk: V.sid, servo: true });
        }
      }
    },
  });
}

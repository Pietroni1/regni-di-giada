// La mischia: i mostri che danno addosso a qualcuno si fanno largo fra loro. Metodi aggiunti a World (installaMischia in fondo a
// server/world.js), come server/mappe.js.
//
// Ognuno corre dritto al suo bersaglio e si ferma quando ci arriva: da soli finivano tutti nello stesso punto, e cinque lupi sembravano uno solo
// con venti zampe. Qui chi ha un compagno addosso gli scivola di lato girando attorno al bersaglio, sempre alla stessa distanza: chi era a portata
// ci resta e nessun colpo va perso.
//  · lo spazio di ognuno viene dalla sua stazza (`radiusOf`); davanti e dietro conta la metà che di lato, perché le bestie sono lunghe;
//  · chi pesa di più cede meno; chi lancia, chi è stordito e i boss non si spostano: sono gli altri a girargli attorno;
//  · in tanti attorno allo stesso bersaglio ci si stringe quanto serve per starci tutti, sennò si spingerebbero in eterno.
import { calpestabile } from '../shared/prove.js';

const LARGO = 0.85;            // quanta parte delle due stazze sommate serve fra l'uno e l'altro, di lato
const FILA = 0.5;              // quanto vale la distanza davanti-dietro rispetto a quella di lato
const PASSO_LATO = 1.8;        // metri al secondo, al più, scostandosi
const TOLLERA = 0.04;          // sotto questi metri non vale la pena di muoversi
const LONTANI = 4;             // oltre, nessuno dà fastidio a nessuno (i più grossi hanno 2,4 m di stazza)

const metodi = {
  // chi: i mostri vivi con un bersaglio, raccolti dal giro (`tick`)
  faiLargo(chi, dt, t) {
    if (chi.length < 2) return;
    const q = [], occupa = new Map();
    for (const m of chi) {
      const tgt = this.ents.get(m.target);
      if (!tgt) continue;
      const dx = tgt.x - m.x, dz = tgt.z - m.z, d = Math.hypot(dx, dz);
      if (d < 0.3) continue;
      const r = this.radiusOf(m);
      q.push({ m, tgt, d, ux: dx / d, uz: dz / d, r, lato: 0, fermo: !!(m.cast || m.d.boss || m.d.mecc || m.d.dungeonBoss || m.stunUntil > t) });
      if (d < 6) occupa.set(tgt.id, (occupa.get(tgt.id) || 0) + 2 * r * LARGO);
    }
    for (const [id, metri] of occupa) { const e = this.ents.get(id); e.calca = metri; e.calcaAt = t; }           // quanti metri di fronte gli tolgono: chi arriva a posti finiti resta fuori (world.js)
    q.sort((a, b) => a.m.x - b.m.x);
    for (const e of q) e.stretto = Math.min(1, 5 * Math.max(1.5, e.d) / (occupa.get(e.tgt.id) || 1));          // (5 e non 2π: non ci si incastra mai alla perfezione)
    for (let i = 0; i < q.length; i++) {
      const a = q[i];
      for (let j = i + 1; j < q.length && q[j].m.x - a.m.x < LONTANI; j++) {
        const b = q[j];
        if (Math.abs(b.m.z - a.m.z) > LONTANI) continue;
        const serve = (a.r + b.r) * LARGO * Math.min(a.stretto, b.stretto);
        spinge(a, b, serve, 1);
        spinge(b, a, serve, -1);
      }
    }
    for (const e of q) {
      if (Math.abs(e.lato) < TOLLERA * 0.5) continue;
      const passo = Math.max(-PASSO_LATO * dt, Math.min(PASSO_LATO * dt, e.lato * 0.5));
      const vx = e.m.x - e.uz * passo - e.tgt.x, vz = e.m.z + e.ux * passo - e.tgt.z, k = e.d / Math.hypot(vx, vz);
      const x = e.tgt.x + vx * k, z = e.tgt.z + vz * k;
      if (e.m.inst) {
        const inst = this.instances.get(e.m.inst);
        if (inst && !calpestabile(x - inst.ox, z - inst.oz, 0.4, inst.dg)) continue;          // contro il muro ci si stringe
      }
      e.m.x = x; e.m.z = z;
      this.touch(e.m);
    }
  },
};

// Quanto `a` deve scostarsi (a destra o a sinistra di chi guarda il bersaglio) perché `b` gli lasci posto.
function spinge(a, b, serve, verso) {
  if (a.fermo) return;
  const dx = b.m.x - a.m.x, dz = b.m.z - a.m.z;
  const avanti = dx * a.ux + dz * a.uz, lato = dz * a.ux - dx * a.uz;
  const manca = serve - Math.hypot(lato, avanti * FILA);
  if (manca < TOLLERA) return;
  const quota = b.fermo ? 1 : b.r * b.r / (a.r * a.r + b.r * b.r);
  a.lato -= (Math.abs(lato) > 0.02 ? Math.sign(lato) : verso) * manca * quota;
}

export function installaMischia(World) {
  Object.assign(World.prototype, metodi);
}

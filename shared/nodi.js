// Dove si raccoglie: i nodi dei mestieri nel mondo aperto e nelle quattro mappe lontane. Escono sempre uguali da un seme loro, sul server e nell'esportazione per il client (godot/dati/nodi.json):
// l'indice nell'elenco è il nome del nodo (sta nei salvataggi, per nove minuti). Le aggiunte vanno in coda.
import { heightAt, mulberry32, buildColliders, resolveCollisions, roadDistance, KINGDOMS, KINGDOM_IDS, CENTER, LAME, noise2 } from './world.js';
import { MAPPE, zonaSicuraMappa, occupatoMappa } from './mappe.js';
import { inLuogo, inSmossa } from './luoghi.js';
import { NODI_TIPI, MESTIERE } from './mestieri.js';

const pendenza = (x, z) => Math.hypot(heightAt(x + 1.5, z) - heightAt(x - 1.5, z), heightAt(x, z + 1.5) - heightAt(x, z - 1.5)) / 3;
let fatti = null;

// [tipo (0 erbe, 1 vene, 2 cristalli), fascia (0-2), x, z, giro]
export function nodi() {
  if (fatti) return fatti;
  const rng = mulberry32(20261231), urti = buildColliders(), out = [];
  const libero = (x, z) => { const p = resolveCollisions(x, z, 1.0, urti), a = Array.isArray(p) ? p : [p.x, p.z]; return Math.hypot(a[0] - x, a[1] - z) < 0.02; };
  const lontano = (x, z, sep) => out.every((n) => Math.hypot(n[2] - x, n[3] - z) >= sep);
  // Che cosa cerca ogni tipo: le vene i pendii, le erbe il piano, i cristalli i posti lontani dalle strade.
  const voto = [(x, z) => -pendenza(x, z) * 2 + noise2(x * 0.05, z * 0.05, 71), (x, z) => pendenza(x, z) * 2 + noise2(x * 0.05, z * 0.05, 72) * 0.5, (x, z) => (x > 800 ? 0 : Math.min(1, roadDistance(x, z) / 40)) + noise2(x * 0.05, z * 0.05, 73)];
  const semina = (tipo, fascia, quanti, sep, punto, vale) => {
    for (let k = 0, prove = 0; k < quanti && prove < 400; prove++) {
      let meglio = null, v = -1e9;
      for (let i = 0; i < 6; i++) {
        const [x, z] = punto();
        if (!vale(x, z) || !lontano(x, z, sep) || pendenza(x, z) > 0.85 || !libero(x, z)) continue;
        const q = voto[tipo](x, z);
        if (q > v) { v = q; meglio = [x, z]; }
      }
      if (!meglio) continue;
      out.push([tipo, fascia, Math.round(meglio[0] * 10) / 10, Math.round(meglio[1] * 10) / 10, Math.round(rng() * 628) / 100]);
      k++;
    }
  };
  const anello = (cx, cz, r0, r1) => () => { const a = rng() * Math.PI * 2, r = Math.sqrt(r0 * r0 + rng() * (r1 * r1 - r0 * r0)); return [cx + Math.cos(a) * r, cz + Math.sin(a) * r]; };
  const terra = (x, z) => Math.abs(x) < 236 && Math.abs(z) < 236 && heightAt(x, z) > 0.75 && !inSmossa(x, z, 'giu') && !inLuogo(x, z, 'libero') && Math.hypot(x + 228, z + 228) > 50 && roadDistance(x, z) > 4.5
    && KINGDOM_IDS.every((k) => Math.hypot(x - KINGDOMS[k].village.x, z - KINGDOMS[k].village.z) > 50) && LAME.every((l) => Math.hypot(x - (l.x ?? l[0]), z - (l.z ?? l[1])) > 6);
  // il mondo aperto: la prima fascia attorno ai tre villaggi, la seconda sull'altopiano e nelle terre di confine
  for (const kid of KINGDOM_IDS) {
    const v = KINGDOMS[kid].village;
    for (let t = 0; t < 3; t++) { semina(t, 0, 9, 15, anello(v.x, v.z, 52, 112), terra); semina(t, 0, 5, 15, anello(v.x, v.z, 112, 176), (x, z) => terra(x, z) && Math.hypot(x - CENTER.x, z - CENTER.z) > 95); }
  }
  for (let t = 0; t < 3; t++) semina(t, 1, 9, 13, anello(CENTER.x, CENTER.z, 38, 94), terra);
  // le mappe lontane: [mappa, quanti per tipo della seconda fascia, della terza]
  for (const [id, due, tre] of [['selva', 12, 2], ['distesa', 5, 8], ['vestigia', 0, 13], ['lago', 0, 13]]) {
    const m = MAPPE[id], vale = (x, z) => Math.hypot(x - m.cx, z - m.cz) < m.raggio - 8 && !zonaSicuraMappa(x, z) && !occupatoMappa(id, x - m.cx, z - m.cz, 1.2) && !(m.radura && Math.hypot(x - m.cx - m.radura.x, z - m.cz - m.radura.z) < m.radura.piano + 2) && (m.acqua === undefined || heightAt(x, z) > m.acqua - 0.35);
    for (let t = 0; t < 3; t++) { if (due) semina(t, 1, due, 17, anello(m.cx, m.cz, 0, m.raggio - 8), vale); semina(t, 2, tre, 17, anello(m.cx, m.cz, 0, m.raggio - 8), vale); }
  }
  void NODI_TIPI;
  return (fatti = out);
}
// Quel giorno è rigoglioso? (uguale sul client: godot/script/raccolta.gd)
export const rigoglioso = (i, giorno) => ((i * 7919 + (giorno % 4096) * 104729 + 13) >>> 3) % MESTIERE.rigoglio === 0;

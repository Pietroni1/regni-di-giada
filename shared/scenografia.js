// Scenografia del mondo aperto: gli oggetti sparsi che danno l'atmosfera (alberi morti, lapidi, ossa, rovine, statue
// consumate, edicole e lanterne lungo le strade, carri abbandonati, spaventapasseri, stendardi laceri; sull'Altopiano
// le spade giganti e le lance infisse del vecchio campo di battaglia). Nessun import: `generaScenografia` riceve da
// shared/world.js le funzioni della geografia. L'elenco è lo stesso per server (ostacoli) e client (li costruisce
// godot/script/scenografia.gd): si genera da un seme fisso, quindi non cambia da un avvio all'altro.
//
// Ogni voce: { t: tipo, x, z, rot, s: scala }. `r` in SCENA_TIPI è il raggio dell'ostacolo (0 = ci si passa sopra).

export const SCENA_TIPI = {
  albero_morto: { r: 0.45 },
  ceppo: { r: 0 },
  tombe: { r: 0 },
  ossa: { r: 0 },
  carcassa: { r: 0.9 },        // le costole di una bestia enorme
  colonne: { r: 1.1 },
  arco: { r: 1.0 },
  statua: { r: 0.8 },
  pietra_runica: { r: 0.6 },
  spaventapasseri: { r: 0.3 },
  edicola: { r: 0.6 },
  lanterna_palo: { r: 0.25 },
  gabbia: { r: 0.3 },
  carro: { r: 1.3 },
  stendardo: { r: 0.2 },
  spada_gigante: { r: 0.7 },
  lance: { r: 0.45 },
};

// Scelta pesata: [[tipo, peso], …]
function scegli(voci, r) {
  let tot = 0;
  for (const v of voci) tot += v[1];
  let x = r * tot;
  for (const v of voci) { x -= v[1]; if (x <= 0) return v[0]; }
  return voci[0][0];
}

const SELVAGGIO = [['albero_morto', 30], ['ceppo', 8], ['tombe', 13], ['ossa', 10], ['carcassa', 5], ['colonne', 9], ['arco', 4],
  ['statua', 6], ['pietra_runica', 9], ['spaventapasseri', 6]];
const ALTOPIANO = [['spada_gigante', 30], ['lance', 26], ['ossa', 16], ['stendardo', 14], ['pietra_runica', 8], ['carcassa', 6]];
const STRADA = [['lanterna_palo', 44], ['edicola', 16], ['gabbia', 10], ['stendardo', 12], ['carro', 8], ['tombe', 10]];

// G: { heightAt, roadDistance, fbm, mulberry32, ROADS, KINGDOMS, CENTER, inLuogo, LUOGHI }
export function generaScenografia(G) {
  const rnd = G.mulberry32(90317);
  const out = [];
  const villaggi = Object.values(G.KINGDOMS).map((k) => k.village);
  const r2 = (v) => Math.round(v * 100) / 100;
  const libero = (x, z, strada) => {
    if (Math.abs(x) > 284 || Math.abs(z) > 284) return false;
    if (G.heightAt(x, z) < 1.3) return false;                                   // acqua e rive
    for (const v of villaggi) if (Math.hypot(x - v.x, z - v.z) < 58) return false;
    for (const l of G.LUOGHI) if (Math.hypot(x - l.x, z - l.z) < Math.max(l.quiete || 0, l.libero || 0) + 6) return false;
    if (Math.hypot(x + 228, z + 228) < 56) return false;                        // la radura delle simulazioni
    if (Math.hypot(x - 0, z - 206) < 34) return false;                          // l'arena del Colosso
    if (Math.hypot(x - G.CENTER.x, z - G.CENTER.z) < 24) return false;          // il cuore dell'Altopiano
    if (!strada && G.roadDistance(x, z) < 4.5) return false;
    // niente sui pendii ripidi (gli oggetti resterebbero per aria)
    const h = G.heightAt(x, z);
    if (Math.abs(G.heightAt(x + 1.5, z) - h) > 1.1 || Math.abs(G.heightAt(x, z + 1.5) - h) > 1.1) return false;
    return true;
  };
  const lontano = (x, z, d) => { for (const o of out) if (Math.hypot(o.x - x, o.z - z) < d) return false; return true; };

  // 1. lungo le strade: lanterne appese, edicole, gabbie, stendardi, qualche carro
  let manca = 6 + rnd() * 8;                 // metri che mancano al prossimo oggetto (i tratti sono corti: si conta lungo tutta la strada)
  for (const seg of G.ROADS) {
    {
      const ax = seg[0], az = seg[1], bx = seg[2], bz = seg[3];      // ogni tratto è [x1, z1, x2, z2]
      const lung = Math.hypot(bx - ax, bz - az);
      if (lung < 1) continue;
      const nx = -(bz - az) / lung, nz = (bx - ax) / lung;
      let d = manca;
      manca -= lung;
      for (; d < lung; d += 11 + rnd() * 7, manca = d - lung) {
        const lato = rnd() < 0.5 ? -1 : 1;
        const t = scegli(STRADA, rnd());
        const fuori = t === 'carro' ? 7 : t === 'tombe' ? 8 : 5.2;
        const x = ax + (bx - ax) * d / lung + nx * lato * fuori, z = az + (bz - az) * d / lung + nz * lato * fuori;
        const giro = rnd(), scala = rnd();
        if (!libero(x, z, true) || G.roadDistance(x, z) < 3.6 || !lontano(x, z, 8)) continue;
        // rivolti verso la strada
        out.push({ t, x: r2(x), z: r2(z), rot: r2(Math.atan2(-nx * lato, -nz * lato) + (giro - 0.5) * 0.5), s: r2(0.92 + scala * 0.2) });
      }
    }
  }

  // 2. nel resto del mondo: a chiazze (i posti «cupi» li decide un rumore), radi altrove; l'Altopiano ha i resti della battaglia
  for (let gx = -280; gx <= 280; gx += 12) for (let gz = -280; gz <= 280; gz += 12) {
    const x = gx + (rnd() - 0.5) * 10, z = gz + (rnd() - 0.5) * 10;
    const caso = rnd(), tipo = rnd(), giro = rnd(), scala = rnd();
    if (!libero(x, z, false)) continue;
    const dA = Math.hypot(x - G.CENTER.x, z - G.CENTER.z);
    const cupo = G.fbm(x * 0.021, z * 0.021, 3, 77);
    let t;
    if (dA < 96) {
      if (caso > 0.5) continue;
      t = scegli(ALTOPIANO, tipo);
    } else {
      if (caso > (cupo > 0.54 ? 0.62 : 0.1)) continue;
      t = scegli(SELVAGGIO, tipo);
    }
    if (!lontano(x, z, 6)) continue;
    out.push({ t, x: r2(x), z: r2(z), rot: r2(giro * Math.PI * 2), s: r2(0.85 + scala * 0.45) });
  }
  return out;
}

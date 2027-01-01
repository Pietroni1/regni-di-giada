// Geografia del mondo, condivisa da server e client.
// Tutto è deterministico: server e client calcolano esattamente lo stesso terreno.
import { MAPPE_X, altezzaMappa, zonaSicuraMappa, zonaMappa, urtiMappe } from './mappe.js';
import { LUOGHI, luogoMondo, quotaLuoghi, quotaSmossa, inLuogo, inSmossa, pitturaLuoghi } from './luoghi.js';
export { LUOGHI, inLuogo, inSmossa, luogoMondo, pitturaLuoghi };
import { SCENA_TIPI, generaScenografia } from './scenografia.js';
export { SCENA_TIPI };

export const WORLD_HALF = 300;
export const PLAY_LIMIT = 280;
export const SAFE_RADIUS = 44;
export const WALL_RADIUS = 40;
export const VILLAGE_HEIGHT = 3;
export const CENTER = { x: 0, z: 10 };

// `hex` è il colore del regno nell'interfaccia; `stoffa`, dove c'è, quello di mantelli e drappi (il vermiglio, giusto in un
// emblema, su un mantello intero abbagliava).
export const KINGDOMS = {
  fenice: {
    name: 'Regno della Fenice Vermiglia', short: 'Fenice', color: '#d0452f', hex: 0xd0452f, stoffa: 0x8c3430, roof: 0x6e2a22,
    village: { x: 0, z: -195 }, villageName: 'Borgo delle Braci',
    desc: 'Popolo fiero delle pianure del nord. Onora il fuoco, il coraggio e la parola data.',
  },
  tigre: {
    name: 'Regno della Tigre Bianca', short: 'Tigre', color: '#d8dce4', hex: 0xd8dce4, roof: 0x45484e,
    village: { x: -172, z: 110 }, villageName: 'Rocca dei Bambù',
    desc: "Clan delle foreste d'occidente. Cacciatori pazienti, maestri della strategia.",
  },
  drago: {
    name: 'Regno del Drago di Giada', short: 'Drago', color: '#2fae7e', hex: 0x2fae7e, roof: 0x1f4a3c,
    village: { x: 172, z: 110 }, villageName: 'Approdo delle Nebbie',
    desc: "Genti dei fiumi d'oriente. Disciplinate, colte, custodi delle arti antiche.",
  },
};
export const KINGDOM_IDS = Object.keys(KINGDOMS);

// ---------------------------------------------------------------- rumore
function hash2(ix, iz, seed) {
  let h = (Math.imul(ix, 374761393) + Math.imul(iz, 668265263) + Math.imul(seed, 982451653)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}
export const lerp = (a, b, t) => a + (b - a) * t;
export function smoothstep(e0, e1, x) {
  const t = Math.min(1, Math.max(0, (x - e0) / (e1 - e0)));
  return t * t * (3 - 2 * t);
}
export function noise2(x, z, seed = 0) {
  const ix = Math.floor(x), iz = Math.floor(z);
  const fx = x - ix, fz = z - iz;
  const a = hash2(ix, iz, seed), b = hash2(ix + 1, iz, seed);
  const c = hash2(ix, iz + 1, seed), d = hash2(ix + 1, iz + 1, seed);
  const u = fx * fx * (3 - 2 * fx), v = fz * fz * (3 - 2 * fz);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
export function fbm(x, z, oct = 4, seed = 0) {
  let s = 0, amp = 1, f = 1, norm = 0;
  for (let i = 0; i < oct; i++) {
    s += noise2(x * f, z * f, seed + i * 17) * amp;
    norm += amp; amp *= 0.5; f *= 2;
  }
  return s / norm;
}
export function mulberry32(seed) {
  return function () {
    seed |= 0; seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
function angDiff(a, b) {
  let d = a - b;
  while (d > Math.PI) d -= 2 * Math.PI;
  while (d < -Math.PI) d += 2 * Math.PI;
  return d;
}

// ---------------------------------------------------------------- villaggi
// Ogni villaggio ha un sistema di coordinate locale: +z punta verso il centro della mappa.
export function villageFrame(kid) {
  const v = KINGDOMS[kid].village;
  const a = Math.atan2(CENTER.x - v.x, CENTER.z - v.z);
  return { x: v.x, z: v.z, a, cos: Math.cos(a), sin: Math.sin(a) };
}
export function toWorld(f, lx, lz) {
  return { x: f.x + lx * f.cos + lz * f.sin, z: f.z - lx * f.sin + lz * f.cos };
}

export const VILLAGE_LAYOUT = {
  spawn: { x: 0, z: 12 },
  gates: [0, Math.PI / 2, -Math.PI / 2],
  gateHalf: 0.15,
  buildings: [
    { kind: 'pagoda', x: 0, z: -25, w: 10, d: 10, face: 0 },
    { kind: 'hall', x: -16, z: -25, w: 9, d: 6, face: 0 },
    { kind: 'forge', x: 16, z: -25, w: 8, d: 6, face: 0 },
    { kind: 'house', x: -22, z: -11, w: 7, d: 10, face: Math.PI / 2 },
    { kind: 'house', x: 22, z: -11, w: 7, d: 10, face: -Math.PI / 2 },
    { kind: 'house', x: -22, z: 14, w: 7, d: 10, face: Math.PI / 2 },
    { kind: 'house', x: 22, z: 14, w: 7, d: 10, face: -Math.PI / 2 },
  ],
  stalls: [
    { x: -9, z: 2, role: 'armi' },
    { x: 9, z: 2, role: 'erbe' },
  ],
  npcs: [
    { role: 'armi', x: -9, z: 0.3, face: 0 },
    { role: 'erbe', x: 9, z: 0.3, face: 0 },
    { role: 'fabbro', x: 16, z: -20.6, face: 0 },
    { role: 'maestro', x: 0, z: -18.6, face: 0 },
    { role: 'guardia', x: -5, z: 36.5, face: 0 },
    { role: 'guardia', x: 5, z: 36.5, face: 0 },
    { role: 'stalliere', x: -31, z: -3.5, face: Math.PI / 2 },
    { role: 'custode', x: 7.5, z: -18.4, face: 0 },
    { role: 'guida', x: 31, z: -3.5, face: -Math.PI / 2 },   // viaggi verso le mappe lontane (shared/mappe.js)
    { role: 'scrivano', x: -6.5, z: 9, face: Math.PI / 2 },   // incarichi giornalieri (shared/missioni.js)
    { role: 'magazziniere', x: 6.5, z: 9, face: -Math.PI / 2 },   // deposito dell'account (shared/sociale.js)
    { role: 'banditore', x: -7.4, z: 12.4, face: 0.9 },   // la Banditrice Nao, dove comincia il mercato (shared/mercato.js)
    { role: 'registro', x: -16, z: -19.8, face: 0 },   // la Vecchia Ume, davanti alla sala grande: le casate (shared/casata.js)
  ],
  // il Mercato delle Lanterne: sei banchi sui due lati della strada che entra dalla porta grande (shared/mercato.js). I primi tre sono dei forestieri del giorno
  banchi: [{ x: -8.6, z: 15.6, face: Math.PI / 2 }, { x: 8.6, z: 15.6, face: -Math.PI / 2 }, { x: -8.6, z: 20.4, face: Math.PI / 2 }, { x: 8.6, z: 20.4, face: -Math.PI / 2 }, { x: -8.6, z: 25.2, face: Math.PI / 2 }, { x: 8.6, z: 25.2, face: -Math.PI / 2 }],
  lanterns: [[-4, 18], [4, 18], [-4, 28], [4, 28], [-14, -8], [14, -8], [-14, 8], [14, 8]],
  trees: [[-28, -25], [28, -25], [-12, 25], [12, 25], [-30, 28], [30, 28]],
  dummies: [[-15, 21], [15, 21]],
  well: { x: 0, z: -7 },
  // elementi aggiunti con lo stile nuovo (li costruisce godot/script/edifici.gd): ostacoli tondi negli angoli liberi,
  // lontani dalle strade che vanno dalle porte alla piazza
  elementi: [
    { tipo: 'altarino', x: -8.3, z: -24.5, r: 1.4 }, // altarino degli antenati, fra la pagoda e la sala: candele e incenso
    { tipo: 'campana', x: 24, z: 26, r: 1.9 },       // la campana del borgo sotto la sua tettoia
    { tipo: 'desideri', x: -24, z: 26, r: 1.4 },     // l'albero dei desideri: nastri rossi e lumini
    // davanti alla sala grande, quattro pietre per gli stendardi delle casate: vuote finché non ce n'è una (shared/casata.js, godot/script/casata.gd)
    { tipo: 'zoccolo', x: -19.4, z: -20.0, r: 0.5 }, { tipo: 'zoccolo', x: -12.6, z: -20.0, r: 0.5 },
    { tipo: 'zoccolo', x: -22.8, z: -19.6, r: 0.5 }, { tipo: 'zoccolo', x: -9.4, z: -19.8, r: 0.5 },
  ],
};

export function wallAngles() {
  const out = [];
  const n = 64;
  for (let i = 0; i < n; i++) {
    const a = -Math.PI + (i + 0.5) * (2 * Math.PI / n);
    let gate = false;
    for (const g of VILLAGE_LAYOUT.gates) if (Math.abs(angDiff(a, g)) < VILLAGE_LAYOUT.gateHalf + 0.03) gate = true;
    if (!gate) out.push(a);
  }
  return out;
}

export function villageSpawn(kid, jitter = 3) {
  const f = villageFrame(kid);
  const s = VILLAGE_LAYOUT.spawn;
  return toWorld(f, s.x + (Math.random() - 0.5) * jitter, s.z + (Math.random() - 0.5) * jitter);
}

// Attorno alle mura di un villaggio (f: villageFrame) da un punto fuori a un altro fuori: [metri, il punto a cui mirare adesso]. Dritti se si può, sennò la tangente.
const GIRO = WALL_RADIUS + 4;
function attorno(f, da, a) {
  const px = da.x - f.x, pz = da.z - f.z, qx = a.x - f.x, qz = a.z - f.z, dx = qx - px, dz = qz - pz, l = Math.hypot(dx, dz);
  const u = -(px * dx + pz * dz) / Math.max(1e-6, l * l), cx = px + dx * u, cz = pz + dz * u;
  if (u <= 0 || u >= 1 || Math.hypot(cx, cz) >= WALL_RADIUS + 2) return [l, a];
  const D = Math.max(GIRO, Math.hypot(px, pz)), E = Math.max(GIRO, Math.hypot(qx, qz)), alfa = Math.acos(GIRO / D), beta = Math.acos(GIRO / E);
  const lato = px * qz - pz * qx >= 0 ? 1 : -1, fra = Math.abs(Math.atan2(px * qz - pz * qx, px * qx + pz * qz));
  const g = (alfa > 0.35 ? alfa : 0.35) * lato, r = (alfa > 0.35 ? GIRO : GIRO + 3) / Math.hypot(px, pz);            // rasente al muro si va avanti un pezzetto di cerchio alla volta
  return [Math.sqrt(D * D - GIRO * GIRO) + Math.sqrt(E * E - GIRO * GIRO) + GIRO * Math.max(0, fra - alfa - beta),
    { x: f.x + (px * Math.cos(g) - pz * Math.sin(g)) * r, z: f.z + (px * Math.sin(g) + pz * Math.cos(g)) * r }];
}

// La strada fra due punti contando le mura: da un villaggio si esce per una delle tre porte e ci si entra per una delle tre; se in mezzo c'è un villaggio
// intero gli si gira attorno. Rende { metri, x, z }: quanto è lunga e il punto a cui mirare adesso (la porta si prende in due tempi: prima davanti, poi oltre).
// La stessa cosa nel client: `Dati.strada`.
export function strada(da, a) {
  const m = (p, q) => Math.hypot(p.x - q.x, p.z - q.z), R = WALL_RADIUS;
  let metri = m(da, a), via = a;
  for (const kid of KINGDOM_IDS) {
    const f = villageFrame(kid), dentro = m(da, f) < R, la = m(a, f) < R;
    if (dentro && la) return { metri, x: a.x, z: a.z };
    if (!dentro && !la) {
      const [q, v] = attorno(f, da, a);
      if (v !== a) { metri = q; via = v; }
      continue;
    }
    metri = Infinity;
    for (const g of VILLAGE_LAYOUT.gates) {
      const nx = Math.sin(g) * f.cos + Math.cos(g) * f.sin, nz = Math.cos(g) * f.cos - Math.sin(g) * f.sin, alla = (r) => ({ x: f.x + nx * r, z: f.z + nz * r });
      const px = da.x - f.x, pz = da.z - f.z, davanti = Math.abs(px * nz - pz * nx) < 3.5 && px * nx + pz * nz > 0;      // già davanti alla porta: si mira dall'altra parte
      const [q, v] = dentro ? attorno(f, alla(R + 5), a) : attorno(f, da, alla(R + 5));
      const d = dentro ? m(da, alla(R + 5)) + q : q + m(alla(R + 5), a);
      if (d < metri) { metri = d; via = davanti ? alla(R + (dentro ? 5 : -5)) : dentro ? alla(R - 5) : v; }
    }
    return { metri, x: via.x, z: via.z };
  }
  return { metri, x: via.x, z: via.z };
}

// ---------------------------------------------------------------- strade
const ROAD_SEGS = [];
(function buildRoads() {
  const sides = { fenice: 1, tigre: -1, drago: 1 };
  for (const kid of KINGDOM_IDS) {
    const f = villageFrame(kid);
    const a = toWorld(f, 0, 0);
    const g = toWorld(f, 0, WALL_RADIUS + 2);
    ROAD_SEGS.push([a.x, a.z, g.x, g.z]);
    // curva verso il centro (bezier quadratica)
    const ctrlL = toWorld(f, 28 * sides[kid], (WALL_RADIUS + 205) / 2);
    const end = { x: CENTER.x - (CENTER.x - g.x) * 0.16, z: CENTER.z - (CENTER.z - g.z) * 0.16 };
    let prev = g;
    for (let i = 1; i <= 10; i++) {
      const t = i / 10;
      const p = {
        x: (1 - t) * (1 - t) * g.x + 2 * (1 - t) * t * ctrlL.x + t * t * end.x,
        z: (1 - t) * (1 - t) * g.z + 2 * (1 - t) * t * ctrlL.z + t * t * end.z,
      };
      ROAD_SEGS.push([prev.x, prev.z, p.x, p.z]);
      prev = p;
    }
    // sentieri dalle porte laterali
    for (const s of [-1, 1]) {
      const p0 = toWorld(f, s * (WALL_RADIUS - 6), 0);
      const p1 = toWorld(f, s * (WALL_RADIUS + 40), 8);
      ROAD_SEGS.push([p0.x, p0.z, p1.x, p1.z]);
    }
  }
})();
export const ROADS = ROAD_SEGS;

export function roadDistance(x, z) {
  let best = 1e9;
  for (const s of ROAD_SEGS) {
    const dx = s[2] - s[0], dz = s[3] - s[1];
    const l2 = dx * dx + dz * dz;
    let t = l2 > 0 ? ((x - s[0]) * dx + (z - s[1]) * dz) / l2 : 0;
    t = Math.max(0, Math.min(1, t));
    const px = s[0] + dx * t - x, pz = s[1] + dz * t - z;
    const d = px * px + pz * pz;
    if (d < best) best = d;
  }
  return Math.sqrt(best);
}

// ---------------------------------------------------------------- altezza
export const DUNGEON_X = 800; // oltre questa x ci sono le istanze delle Prove (pavimento piatto)

export function heightAt(x, z) {
  if (x > DUNGEON_X) return x > MAPPE_X ? altezzaMappa(x, z) : 0;   // oltre: cripta piatta, poi le mappe lontane
  let h = (fbm(x * 0.011, z * 0.011, 4, 11) - 0.43) * 30;
  h += (fbm(x * 0.045 + 100, z * 0.045 - 50, 2, 5) - 0.5) * 3;
  const edge = Math.max(Math.abs(x), Math.abs(z));
  if (edge > 222) {
    const t = (edge - 222) / 78;
    h = Math.max(h, 2) + t * t * 70 + fbm(x * 0.05, z * 0.05, 3, 5) * t * 18;
  }
  const dc = Math.hypot(x - CENTER.x, z - CENTER.z);
  if (dc < 75) h = lerp(4, h, smoothstep(34, 75, dc));
  const rd = roadDistance(x, z);
  if (rd < 10) h = lerp(Math.max(h * 0.75 + 0.6, 1.0), h, smoothstep(3, 10, rd));
  for (const kid of KINGDOM_IDS) {
    const v = KINGDOMS[kid].village;
    const d = Math.hypot(x - v.x, z - v.z);
    if (d < 82) h = lerp(VILLAGE_HEIGHT, h, smoothstep(47, 82, d));
  }
  return quotaSmossa(x, z, quotaLuoghi(x, z, h));          // i luoghi del mondo aperto col loro piano, e la fossa dei soldati (shared/luoghi.js)
}

// ---------------------------------------------------------------- zone
const RING_NAMES = { fenice: 'Piana dei Ciliegi Rossi', tigre: 'Boschi del Sussurro', drago: 'Riva delle Gru' };

export function safeZoneAt(x, z) {
  if (x > MAPPE_X) return zonaSicuraMappa(x, z);
  for (const kid of KINGDOM_IDS) {
    const v = KINGDOMS[kid].village;
    if (Math.hypot(x - v.x, z - v.z) < SAFE_RADIUS) return kid;
  }
  return null;
}

export function zoneAt(x, z) {
  if (x > MAPPE_X) return zonaMappa(x, z);
  if (x > DUNGEON_X) return { name: 'Prova del Sigillo', dungeon: true };
  const safe = safeZoneAt(x, z);
  if (safe) return { name: KINGDOMS[safe].villageName, safe };
  for (const l of LUOGHI) if (Math.hypot(x - l.x, z - l.z) < l.quiete) return { name: l.nome };
  if (Math.max(Math.abs(x), Math.abs(z)) > 236) return { name: 'Monti Nebbiosi' };
  if (Math.hypot(x - CENTER.x, z - CENTER.z) < 95) return { name: 'Altopiano delle Spade Spezzate' };
  for (const kid of KINGDOM_IDS) {
    const v = KINGDOMS[kid].village;
    if (Math.hypot(x - v.x, z - v.z) < 125) return { name: RING_NAMES[kid] };
  }
  return { name: 'Terre di Confine' };
}

// ---------------------------------------------------------------- collisioni
// Le «terre morte»: chiazze del mondo aperto dove la terra è spoglia (0 = terra viva … 1 = terra morta). Lì la
// scenografia è fitta (alberi morti, ossa, rovine), l'esportazione toglie quasi tutti gli alberi vivi e dipinge terra
// nuda ed erba secca. È lo stesso rumore che usa shared/scenografia.js per i posti «cupi».
export function terraMorta(x, z) {
  const m = smoothstep(0.515, 0.6, fbm(x * 0.021, z * 0.021, 3, 77));
  // attorno ai luoghi «aridi» (il Tempio) la terra è morta comunque
  return Math.max(m, pitturaLuoghi(x, z, fbm(x * 0.05 + 9, z * 0.05, 2, 13)).arida);
}

// La scenografia del mondo aperto (shared/scenografia.js): si genera una volta sola, uguale per server e client.
let _scena = null;
export function scenografia() {
  if (!_scena) _scena = generaScenografia({ heightAt, roadDistance, fbm, mulberry32, ROADS, KINGDOMS, CENTER, LUOGHI });
  return _scena;
}

// Le Nove Lame dell'Altopiano: una spada di pietra per capitano, piantata di punta attorno alla piazza del Generale, la faccia verso il centro. `a`: l'angolo in gradi (0 = +x, 90 = +z);
// le tre strade entrano a 30, 150 e 270, ognuna fra due lame. `t`: la forma (la mette godot/script/mondo.gd); la «caduta» è la metà alta di una spezzata, distesa fuori dal cerchio.
export const LAME = [
  { t: 'vuota', a: 10.2, r: 23.6 }, { t: 'volto', a: 50.2, r: 23.2 }, { t: 'rotta', a: 90.2, r: 24.0 }, { t: 'vuota', a: 130.2, r: 23.4 }, { t: 'volto', a: 170.2, r: 23.8 },
  { t: 'rotta', a: 210.2, r: 23.3 }, { t: 'vuota', a: 250.2, r: 23.9 }, { t: 'volto', a: 290.2, r: 23.5 }, { t: 'volto', a: 330.2, r: 23.4 },
  { t: 'caduta', a: 96.5, r: 28.6 }, { t: 'caduta', a: 203.0, r: 28.2 },
].map((l, i) => {
  const a = l.a * Math.PI / 180, x = CENTER.x + Math.cos(a) * l.r, z = CENTER.z + Math.sin(a) * l.r;
  // il davanti (+z) guarda la piazza; quella caduta è rovesciata all'indietro, il pomo in fuori e un po' di sbieco
  const giro = l.t === 'caduta' ? Math.atan2(x - CENTER.x, z - CENTER.z) + (i % 2 ? 0.42 : -0.55) : Math.atan2(CENTER.x - x, CENTER.z - z);
  return { t: l.t, x, z, giro };
});

// Quello che sta in piedi in mezzo al mercato (coordinate del villaggio): i portali di lacca del Borgo, col quarto puntellato, le costole della Rocca, gli alberi maestri
// dell'Approdo. Le stesse misure stanno in godot/script/villaggio_fenice.gd, villaggio_tigre.gd e villaggio_drago.gd.
const PORTALI = [31.8, 27.6, 22.8, 18.0, 13.2].flatMap((z) => [[-10.9, z, 0.45], [10.9, z, 0.45]]);
const ALBERI = [27.2, 22.6, 18.0, 13.4].flatMap((z) => [[-10.9, z, 0.4], [10.9, z, 0.4]]);
const COLONNE = { fenice: [...PORTALI, [12, 16.9, 0.3], [12, 19.1, 0.3]], tigre: PORTALI, drago: ALBERI };

export function buildColliders() {
  const list = [];
  for (const kid of KINGDOM_IDS) {
    const f = villageFrame(kid);
    for (const b of VILLAGE_LAYOUT.buildings) {
      const c = toWorld(f, b.x, b.z);
      list.push({ t: 'box', x: c.x, z: c.z, hw: b.w / 2, hd: b.d / 2, cos: f.cos, sin: f.sin });
    }
    for (const s of VILLAGE_LAYOUT.stalls) {
      const c = toWorld(f, s.x, s.z);
      list.push({ t: 'box', x: c.x, z: c.z, hw: 2.1, hd: 0.8, cos: f.cos, sin: f.sin });
    }
    const w = toWorld(f, VILLAGE_LAYOUT.well.x, VILLAGE_LAYOUT.well.z);
    list.push({ t: 'circle', x: w.x, z: w.z, r: 1.3 });
    for (const b of VILLAGE_LAYOUT.banchi) {                                          // il mercato: banchi girati di lato, larghi 2,6 lungo la strada
      const c = toWorld(f, b.x, b.z);
      list.push({ t: 'box', x: c.x, z: c.z, hw: 0.7, hd: 1.35, cos: f.cos, sin: f.sin });
    }
    for (const e of VILLAGE_LAYOUT.elementi) {
      const c = toWorld(f, e.x, e.z);
      list.push({ t: 'circle', x: c.x, z: c.z, r: e.r });
    }
    for (const a of wallAngles()) {
      const c = toWorld(f, Math.sin(a) * WALL_RADIUS, Math.cos(a) * WALL_RADIUS);
      list.push({ t: 'circle', x: c.x, z: c.z, r: 2.3 });
    }
  }
  // la scenografia: alberi morti, rovine, statue, spade giganti… (solo quelli con un raggio)
  for (const o of scenografia()) {
    const r = SCENA_TIPI[o.t].r;
    if (r > 0) list.push({ t: 'circle', x: o.x, z: o.z, r: r * o.s });
  }
  // gli ostacoli dei luoghi del mondo aperto
  for (const l of LUOGHI) {
    for (const u of l.urti) {
      const c = luogoMondo(l, u.x, u.z);
      if (u.t === 'b') list.push({ t: 'box', x: c.x, z: c.z, hw: u.hw, hd: u.hd, cos: Math.cos(l.rot + u.rot), sin: Math.sin(l.rot + u.rot) });
      else list.push({ t: 'circle', x: c.x, z: c.z, r: u.r });
    }
  }
  // le città delle mappe lontane (shared/mappe.js)
  for (const u of urtiMappe()) list.push(u);
  // le Nove Lame dell'Altopiano
  for (const l of LAME) {
    if (l.t === 'caduta') list.push({ t: 'box', x: l.x, z: l.z, hw: 0.95, hd: 2.4, cos: Math.cos(l.giro), sin: Math.sin(l.giro) });
    else list.push({ t: 'circle', x: l.x, z: l.z, r: 0.95 });
  }
  // nei villaggi, le colonne sulla strada e i torrioni: alla base sono larghi 4,4 metri, e i cerchi delle mura lasciavano fuori gli spigoli
  for (const kid of KINGDOM_IDS) {
    const f = villageFrame(kid);
    for (const [x, z, r] of COLONNE[kid] || []) list.push({ t: 'circle', ...toWorld(f, x, z), r });
    for (const vicino of [...VILLAGE_LAYOUT.gates.flatMap((g) => [g - 0.25, g + 0.25]), 0.74, -0.74, 3.09]) {
      const a = wallAngles().reduce((m, b) => (Math.abs(angDiff(b, vicino)) < Math.abs(angDiff(m, vicino)) ? b : m));
      const c = toWorld(f, Math.sin(a) * WALL_RADIUS, Math.cos(a) * WALL_RADIUS);
      list.push({ t: 'box', x: c.x, z: c.z, hw: 2.2, hd: 2.2, cos: Math.cos(f.a + a), sin: Math.sin(f.a + a) });
    }
  }
  return list;
}

export function resolveCollisions(x, z, rad, colliders) {
  for (const c of colliders) {
    const dx = x - c.x, dz = z - c.z;
    if (dx * dx + dz * dz > 400) continue;
    if (c.t === 'circle') {
      const d = Math.hypot(dx, dz), m = c.r + rad;
      if (d < m && d > 1e-6) { x = c.x + dx / d * m; z = c.z + dz / d * m; }
      continue;
    }
    let lx = dx * c.cos - dz * c.sin, lz = dx * c.sin + dz * c.cos;
    const px = Math.max(-c.hw, Math.min(c.hw, lx)), pz = Math.max(-c.hd, Math.min(c.hd, lz));
    const ex = lx - px, ez = lz - pz, d = Math.hypot(ex, ez);
    if (d >= rad) continue;
    if (d > 1e-6) { lx = px + ex / d * rad; lz = pz + ez / d * rad; }
    else {
      const ox = c.hw - Math.abs(lx), oz = c.hd - Math.abs(lz);
      if (ox < oz) lx = Math.sign(lx || 1) * (c.hw + rad); else lz = Math.sign(lz || 1) * (c.hd + rad);
    }
    x = c.x + lx * c.cos + lz * c.sin;
    z = c.z - lx * c.sin + lz * c.cos;
  }
  return [x, z];
}

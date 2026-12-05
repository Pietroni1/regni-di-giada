// Luoghi del mondo aperto (nessun import: lo importa shared/world.js). Ogni luogo dice dove sta, il terreno che gli
// serve (un piano: dentro r0 la quota è y, fra r0 e r1 torna al terreno di prima), gli ostacoli in coordinate locali
// (ruotati di `rot`, come i box dei villaggi) e quanto spazio tiene libero da piante e branchi. Il client Godot li
// costruisce da codice (godot/script/luoghi.gd); il server li conosce per altezze, urti e nascite dei mostri.
// Sono originali: presi dal genere degli spunti dell'autore (ponte di legno nel bosco di notte, giardino con la fonte
// di luce, torre in rovina fra i pini, cimitero sotto la luna, villaggio sulla neve sotto l'aurora), non da luoghi
// di altri giochi.
// Campi in più (facoltativi): `colli` [{ x, z, h, r }] gobbe sopra il piano (coordinate locali), `neve` { r0, r1 }
// neve dipinta sul terreno, `sentieri` [[[x, z], …], …] selciato dipinto lungo le linee, `png` [{ role, nome, x, z,
// face }] personaggi che il server fa nascere lì. Gli urti sono cerchi { t: 'c', x, z, r } o rettangoli ruotati
// { t: 'b', x, z, hw, hd, rot }.
const giro = (n, r, salta = () => false) => {
  const out = [];
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2;
    if (!salta(a)) out.push({ t: 'c', x: +(Math.sin(a) * r).toFixed(2), z: +(Math.cos(a) * r).toFixed(2), r: 0.65 });
  }
  return out;
};

// ------------------------------------------------------------------ Borgo dell'Aurora (villaggio sulla neve)
// Sei case attorno a una piazzetta col Lume dell'Aurora, la Torre della Vedetta su una gobba alle spalle (verso i
// monti), il sentiero di ciottoli che sale dal cancello, pini carichi di neve tutt'attorno. L'entrata (z locale
// positivo) guarda verso il centro del mondo. Le case guardano la piazzetta: `rot` = verso della porta.
const versoCentro = (x, z) => +Math.atan2(-x, -z).toFixed(3);
const CASE_BORGO = [
  { x: -12, z: 13, w: 7.0, d: 5.6 }, { x: 12.5, z: 15, w: 6.4, d: 5.4 },
  { x: -17, z: -3, w: 7.6, d: 6.0 }, { x: 16, z: -2, w: 7.0, d: 5.8 },
  { x: -10.5, z: -17, w: 6.0, d: 5.2 }, { x: 11.5, z: -15, w: 6.2, d: 5.4 },
].map(c => ({ ...c, rot: versoCentro(c.x, c.z) }));
const SENTIERI_BORGO = [
  [[0, 56], [2.8, 40], [-2.4, 24], [0, 7]],          // dal cancello alla piazzetta
  [[0, -6], [5.5, -12], [2.2, -19.5]],               // dalla piazzetta alla torre
  [[-5, 3], [-9.5, 8.5]], [[5, 4], [9.5, 10.5]], [[-6, -1], [-12.5, -2]], [[6, -1], [12, -1.5]],
  [[-3.5, -5.5], [-7.5, -13]], [[4, -5.5], [8.5, -11]],
];
const LAMPIONI_BORGO = [[-3.2, 47], [6.0, 37], [-5.6, 23], [3.6, 12], [-3.6, -9.5], [7.4, -16.5]];
// distanza di un punto da una spezzata
const distSpezzata = (x, z, linea) => {
  let m = Infinity;
  for (let i = 1; i < linea.length; i++) {
    const [ax, az] = linea[i - 1], [bx, bz] = linea[i];
    const t = Math.max(0, Math.min(1, ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2)));
    m = Math.min(m, Math.hypot(x - ax - (bx - ax) * t, z - az - (bz - az) * t));
  }
  return m;
};
// pini: un giro irregolare attorno al borgo (sempre gli stessi: il server ci mette gli urti, il client i tronchi)
const PINI_BORGO = (() => {
  const out = [];
  let seme = 4711;
  const caso = () => { seme = (seme * 1103515245 + 12345) & 0x7fffffff; return seme / 0x7fffffff; };
  for (let i = 0; i < 64 && out.length < 40; i++) {
    const a = caso() * Math.PI * 2, r = 25 + caso() * 19;
    const x = +(Math.sin(a) * r).toFixed(1), z = +(Math.cos(a) * r).toFixed(1), s = +(0.8 + caso() * 0.7).toFixed(2);
    if (SENTIERI_BORGO.some(l => distSpezzata(x, z, l) < 4.5)) continue;
    if (CASE_BORGO.some(c => Math.hypot(x - c.x, z - c.z) < 7.5) || Math.hypot(x, z + 25) < 8) continue;
    if (out.some(p => Math.hypot(x - p.x, z - p.z) < 3.4)) continue;
    out.push({ x, z, s });
  }
  return out;
})();

export const LUOGHI = [
  {
    id: 'ponte', nome: 'Passerella delle Lucciole', tipo: 'ponte', x: -116.3, z: 169, rot: 0,
    libero: 7, quiete: 12,
    // impalcato di legno lungo l'asse x locale: chi ci cammina sopra sta alla quota del ponte, non sul fondo dell'acqua
    ponte: { lung: 19, larg: 3.4, y: 1.0, arco: 0.35 },
    urti: [],
  },
  {
    id: 'giardino', nome: 'Giardino della Fonte Lunare', tipo: 'giardino', x: 96, z: 60, rot: 0.5,
    piano: { y: 1.9, r0: 16, r1: 26 }, libero: 22, quiete: 32,
    urti: [
      { t: 'c', x: 0, z: 0, r: 2.5 },                                             // la vasca
      ...[-60, -36, -12, 12, 36, 60].map(g => ({ t: 'c', x: +(Math.sin(g * Math.PI / 180) * 12.5).toFixed(2), z: +(-Math.cos(g * Math.PI / 180) * 12.5).toFixed(2), r: 0.8 })),   // i pilastri degli archi
      { t: 'c', x: -6.5, z: 5, r: 1.9 }, { t: 'c', x: 6.5, z: 5, r: 1.9 },         // le aiuole
      { t: 'c', x: -8, z: -3.5, r: 1.9 }, { t: 'c', x: 8, z: -3.5, r: 1.9 },
      { t: 'c', x: -4.5, z: 13, r: 0.45 }, { t: 'c', x: 4.5, z: 13, r: 0.45 },    // le lanterne all'ingresso
    ],
  },
  {
    id: 'torre', nome: 'Torre del Guardiano Muto', tipo: 'torre', x: -92, z: -172, rot: 0.9,
    piano: { y: 11.6, r0: 7, r1: 14 }, libero: 6, quiete: 16,
    urti: [
      { t: 'c', x: 0, z: 0, r: 3.5 },
      { t: 'c', x: 4.6, z: 2.2, r: 0.9 }, { t: 'c', x: -4.2, z: 3.4, r: 0.8 }, { t: 'c', x: 2.0, z: 5.2, r: 0.7 },
    ],
  },
  {
    id: 'cimitero', nome: 'Campo dei Senza Nome', tipo: 'cimitero', x: -100, z: 44, rot: 2.2,
    piano: { y: 3.7, r0: 12, r1: 20 }, libero: 14, quiete: 22,
    urti: [
      ...giro(30, 10.5, a => Math.abs(a - Math.PI) < 0.24),                        // lo steccato, col varco del cancello
      { t: 'c', x: 0, z: 0, r: 0.9 },                                             // l'albero secco
      { t: 'c', x: -2.3, z: -10.4, r: 0.62 }, { t: 'c', x: 2.3, z: -10.4, r: 0.62 },   // i pilastri del cancello
      ...[[-5, -4], [-2.5, -5.5], [2.5, -5.5], [5, -4], [-6, 1], [-3.5, 2], [3.5, 2], [6, 1], [-3, 5.5], [3, 5.5]].map(([x, z]) => ({ t: 'c', x, z, r: 0.5 })),
    ],
  },
  {
    id: 'borgo', nome: "Borgo dell'Aurora", tipo: 'neve', x: 196, z: -196, rot: -0.785,
    piano: { y: 9.5, r0: 30, r1: 54 }, libero: 46, quiete: 60,
    colli: [{ x: 0, z: -25, h: 5.5, r: 13 }],          // la gobba della torre
    neve: { r0: 52, r1: 92 },
    sentieri: SENTIERI_BORGO, piazza: 5.2,
    case: CASE_BORGO, pini: PINI_BORGO, lampioni: LAMPIONI_BORGO,
    torre: { x: 0, z: -25, r: 2.7 }, cancello: { z: 33, mezzo: 3.3 }, banco: { x: 6.6, z: 6.2, rot: versoCentro(6.6, 6.2) },
    png: [{ role: 'erbe', nome: 'Dama Xue', x: 5.2, z: 4.6, face: versoCentro(5.2, 4.6) }],
    urti: [
      { t: 'c', x: 0, z: 0, r: 1.25 },                                            // il Lume dell'Aurora
      { t: 'c', x: 0, z: -25, r: 3.0 },                                           // la torre
      ...CASE_BORGO.map(c => ({ t: 'b', x: c.x, z: c.z, hw: c.w / 2 + 0.35, hd: c.d / 2 + 0.35, rot: c.rot })),
      { t: 'b', x: 6.6, z: 6.2, hw: 2.1, hd: 0.8, rot: versoCentro(6.6, 6.2) },    // il banco dell'erborista
      { t: 'c', x: -3.3, z: 33, r: 0.45 }, { t: 'c', x: 3.3, z: 33, r: 0.45 },    // i pali del cancello
      ...LAMPIONI_BORGO.map(([x, z]) => ({ t: 'c', x, z, r: 0.3 })),
      ...PINI_BORGO.map(p => ({ t: 'c', x: p.x, z: p.z, r: +(0.55 * p.s).toFixed(2) })),
    ],
  },
];

// Da locale a mondo, come i box dei villaggi in shared/world.js.
export function luogoMondo(l, lx, lz) {
  const c = Math.cos(l.rot), s = Math.sin(l.rot);
  return { x: l.x + lx * c + lz * s, z: l.z - lx * s + lz * c };
}

// Quota del terreno dentro un luogo col piano (h = terreno di prima).
export function quotaLuoghi(x, z, h) {
  for (const l of LUOGHI) {
    if (!l.piano) continue;
    const dx = x - l.x, dz = z - l.z, d2 = dx * dx + dz * dz;
    if (d2 >= l.piano.r1 * l.piano.r1) continue;
    const t = Math.min(1, Math.max(0, (Math.sqrt(d2) - l.piano.r0) / (l.piano.r1 - l.piano.r0)));
    h = l.piano.y + (h - l.piano.y) * (t * t * (3 - 2 * t));
    for (const g of l.colli || []) {
      const c = luogoMondo(l, g.x, g.z), q = 1 - Math.hypot(x - c.x, z - c.z) / g.r;
      if (q > 0) h += g.h * q * q * (3 - 2 * q);
    }
  }
  return h;
}

// Da mondo a locale (l'inverso di luogoMondo).
export function luogoLocale(l, x, z) {
  const c = Math.cos(l.rot), s = Math.sin(l.rot), dx = x - l.x, dz = z - l.z;
  return { x: dx * c - dz * s, z: dx * s + dz * c };
}

// Quanta neve e quanto selciato dipingere in un punto del mondo (0-1): li usa l'esportazione del terreno.
export function pitturaLuoghi(x, z, rumore = 0) {
  let neve = 0, selciato = 0;
  for (const l of LUOGHI) {
    const d = Math.hypot(x - l.x, z - l.z);
    if (l.neve && d < l.neve.r1) {
      const t = Math.min(1, Math.max(0, (l.neve.r1 - d - rumore * 16) / (l.neve.r1 - l.neve.r0)));
      neve = Math.max(neve, t * t * (3 - 2 * t));
    }
    if (l.sentieri && d < l.quiete + 6) {
      const p = luogoLocale(l, x, z);
      let m = Math.hypot(p.x, p.z) - (l.piazza || 0) + 1.5;
      for (const linea of l.sentieri) m = Math.min(m, distSpezzata(p.x, p.z, linea));
      const t = Math.min(1, Math.max(0, (2.6 - m) / 1.3));
      selciato = Math.max(selciato, t * t * (3 - 2 * t));
    }
  }
  return { neve, selciato };
}

// Sta dentro lo spazio di un luogo? (campo: 'libero' per le piante, 'quiete' per i branchi)
export function inLuogo(x, z, campo = 'libero') {
  for (const l of LUOGHI) if (Math.hypot(x - l.x, z - l.z) < l[campo]) return true;
  return false;
}

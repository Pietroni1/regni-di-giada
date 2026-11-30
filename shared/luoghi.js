// Luoghi del mondo aperto (nessun import: lo importa shared/world.js). Ogni luogo dice dove sta, il terreno che gli
// serve (un piano: dentro r0 la quota è y, fra r0 e r1 torna al terreno di prima), gli ostacoli in coordinate locali
// (ruotati di `rot`, come i box dei villaggi) e quanto spazio tiene libero da piante e branchi. Il client Godot li
// costruisce da codice (godot/script/luoghi.gd); il server li conosce per altezze, urti e nascite dei mostri.
// Sono originali: presi dal genere degli spunti dell'autore (ponte di legno nel bosco di notte, giardino con la fonte
// di luce, torre in rovina fra i pini, cimitero sotto la luna), non da luoghi di altri giochi.
const giro = (n, r, salta = () => false) => {
  const out = [];
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2;
    if (!salta(a)) out.push({ t: 'c', x: +(Math.sin(a) * r).toFixed(2), z: +(Math.cos(a) * r).toFixed(2), r: 0.65 });
  }
  return out;
};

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
  }
  return h;
}

// Sta dentro lo spazio di un luogo? (campo: 'libero' per le piante, 'quiete' per i branchi)
export function inLuogo(x, z, campo = 'libero') {
  for (const l of LUOGHI) if (Math.hypot(x - l.x, z - l.z) < l[campo]) return true;
  return false;
}

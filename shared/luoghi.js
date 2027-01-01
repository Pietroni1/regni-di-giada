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
// `nota`: che cosa c'è, in una riga (la legge chi passa sul luogo nella mappa).
// Cose da fare (server/luoghi.js): `punti` [{ ruolo: 'falo' | 'altare' | 'braciere', nome, x, z }] diventano entità
// con cui si parla come coi PNG; `rito` (i tre bracieri che destano un custode), `offerta` (l'altare), `branchi`
// [{ tipi, x, z }] mostri propri del luogo, `terra` { r0, r1 } terra battuta dipinta attorno al centro, `arida`
// { r0, r1 } erba secca e terra nuda (terra morta) attorno al luogo.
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

// ------------------------------------------------------------------ Tempio dei Giuramenti Infranti (tempio caduto)
// Ai piedi dei monti dell'ovest, in terra morta. Si arriva da est (z locale positivo) lungo un viale di colonne
// spezzate; la sala è senza tetto: due file di colonne (alcune intere, altre mozze o a terra), il muro di fondo col
// grande occhio rotto, il Giurato di pietra inginocchiato e senza testa (la testa è rotolata fra le colonne), l'altare
// e tre bracieri spenti attorno al cerchio del rito. `h` = altezza della colonna (7.2 intera, meno = spezzata);
// `giu` = verso in cui è caduto il resto (angolo locale), per i rocchi a terra.
const COLONNE_TEMPIO = [
  { x: -8.5, z: -14, h: 7.2 }, { x: -8.5, z: -8, h: 7.2 }, { x: -8.5, z: -2, h: 3.4 }, { x: -8.5, z: 4, h: 7.2 }, { x: -8.5, z: 10, h: 1.3, giu: -1.9 },
  { x: 8.5, z: -14, h: 7.2 }, { x: 8.5, z: -8, h: 2.2, giu: 1.3 }, { x: 8.5, z: -2, h: 7.2 }, { x: 8.5, z: 4, h: 4.6 }, { x: 8.5, z: 10, h: 7.2 },
  // il viale: colonne più basse, quasi tutte rotte
  { x: -4.6, z: 19, h: 2.6, viale: 1 }, { x: 4.6, z: 19, h: 4.2, viale: 1 }, { x: -4.6, z: 31, h: 4.2, viale: 1 }, { x: 4.6, z: 31, h: 1.1, viale: 1, giu: 0.9 },
];
// rocchi a terra (cerchi d'urto): dove sono cadute le colonne spezzate, e la testa del Giurato
const ROCCHI_TEMPIO = COLONNE_TEMPIO.filter(c => c.giu != null).flatMap(c => [2.2, 4.3].map(d => ({
  x: +(c.x + Math.sin(c.giu) * d).toFixed(2), z: +(c.z + Math.cos(c.giu) * d).toFixed(2), r: 0.75, rot: c.giu })));
const BRACIERI_TEMPIO = [{ x: 0, z: 9 }, { x: -5.2, z: 0 }, { x: 5.2, z: 0 }];
// alberi morti attorno al tempio (sempre gli stessi: il server ci mette gli urti, il client i tronchi)
const ALBERI_TEMPIO = [[-17, 23, 1.2], [19, 30, 1.0], [-24, 6, 1.3], [23, 9, 1.1], [-21, -13, 1.0], [20, -24, 1.25], [-9, -27, 1.1], [9, 37, 0.9], [-13, 36, 1.05], [27, -8, 0.95]]
  .map(([x, z, s]) => ({ x, z, s }));

// ------------------------------------------------------------------ Santuario delle Cento Campanelle
// In cima a un colle a est, sopra il lago. Una scala di pietra sale da sud (z locale positivo) sotto sette portali fatti di
// due corna laccate, ognuno con la sua campana: la più piccola in basso, la più grande in cima. Sulla terrazza quattro
// suonatori di pietra reggono sulle spalle una campana spaccata: sotto di lei si lasciano le offerte. L'Albero Bianco di notte
// fiorisce di luce, e fra i pali corrono i fili con le campanelle.
const PORTALI_SANTUARIO = [13.5, 17.2, 20.9, 24.6, 28.3, 32, 35.7];
const PALI_SANTUARIO = [-150, -110, -70, -30, 30, 70, 110, 150].map(g => ({
  x: +(Math.sin(g * Math.PI / 180) * 9.6).toFixed(2), z: +(-Math.cos(g * Math.PI / 180) * 9.6).toFixed(2) }));

// ------------------------------------------------------------------ Bivacco dei Senza Strada (accampamento)
// A sud, fra i due regni, poco sopra la Valle delle Braci. Un grande falò in un cerchio di pietre, tronchi per sedersi,
// tre tende, un carro coperto, la pentola sul treppiede, la rastrelliera delle armi. L'entrata guarda a nord.
const TENDE_BIVACCO = [{ x: -7.5, z: -5.5, rot: 0.95 }, { x: 0.5, z: -9.2, rot: 0 }, { x: 8, z: -5, rot: -1.0 }];
// cavalli di frisia (pali incrociati e appuntiti) sul lato da cui arrivano le bestie
const BARRIERE_BIVACCO = [{ x: -11.6, z: -1.5, rot: 1.45 }, { x: -6.2, z: -10.4, rot: 0.55 }, { x: 6.6, z: -10.2, rot: -0.6 }, { x: 11.8, z: -1.0, rot: -1.5 }];

export const LUOGHI = [
  {
    id: 'ponte', nome: 'Passerella delle Lucciole', tipo: 'ponte', nota: "Un ponte di legno nel bosco: di notte lo accendono le lucciole.", x: -116.3, z: 169, rot: 0,
    libero: 7, quiete: 12,
    // impalcato di legno lungo l'asse x locale: chi ci cammina sopra sta alla quota del ponte, non sul fondo dell'acqua
    ponte: { lung: 19, larg: 3.4, y: 1.0, arco: 0.35 },
    urti: [],
  },
  {
    id: 'giardino', nome: 'Giardino della Fonte Lunare', tipo: 'giardino', nota: "Qui l'acqua cade in su, e riempie una luna che non è mai caduta.", x: 96, z: 60, rot: 0.5,
    piano: { y: 1.9, r0: 16, r1: 26 }, libero: 22, quiete: 32,
    urti: [
      { t: 'c', x: 0, z: 0, r: 2.5 },                                             // la vasca
      ...[-60, -36, -12, 12, 36, 60].map(g => ({ t: 'c', x: +(Math.sin(g * Math.PI / 180) * 12.5).toFixed(2), z: +(-Math.cos(g * Math.PI / 180) * 12.5).toFixed(2), r: 0.8 })),   // i pilastri degli archi
      { t: 'c', x: -6.5, z: 5, r: 1.9 }, { t: 'c', x: 6.5, z: 5, r: 1.9 },         // le aiuole
      { t: 'c', x: -8, z: -3.5, r: 1.9 }, { t: 'c', x: 8, z: -3.5, r: 1.9 },
      { t: 'c', x: -4.5, z: 13, r: 0.6 }, { t: 'c', x: 4.5, z: 13, r: 0.6 },      // i conigli con la lanterna, all'ingresso
      { t: 'c', x: 10.4, z: 8.4, r: 1.1 },                                        // il treppiede col secchio capovolto
    ],
  },
  {
    id: 'torre', nome: 'Torre del Guardiano Muto', tipo: 'torre', nota: "Da lontano è una torre mozza fra i pini. Da vicino ha una faccia, e la bocca gliel'hanno murata.", x: -92, z: -172, rot: 0.9,
    piano: { y: 11.6, r0: 7, r1: 14 }, libero: 6, quiete: 16,
    sgombro: [[0, 14, 9.5]],                           // davanti alla faccia niente alberi (li toglie l'esportazione): x, z, raggio
    urti: [
      { t: 'c', x: 0, z: 0, r: 3.5 },
      { t: 'c', x: 4.6, z: 2.2, r: 0.9 }, { t: 'c', x: -4.2, z: 3.4, r: 0.8 }, { t: 'c', x: 2.0, z: 5.2, r: 0.7 },
      { t: 'c', x: 3.25, z: 3.75, r: 0.7 },                                       // il corno caduto, nel mezzo
      { t: 'c', x: -5.3, z: -1.0, r: 1.9 }, { t: 'c', x: 5.5, z: -1.9, r: 1.3 },  // le spalle che escono dalla collina
      { t: 'c', x: -2.35, z: 3.35, r: 0.45 },                                     // la panca accanto alla porta
    ],
  },
  {
    id: 'cimitero', nome: 'Campo dei Senza Nome', tipo: 'cimitero', nota: "Lapidi senza nome e fuochi fatui, dentro uno steccato.", x: -100, z: 44, rot: 2.2,
    piano: { y: 3.7, r0: 12, r1: 20 }, libero: 14, quiete: 22,
    urti: [
      ...giro(30, 10.5, a => Math.abs(a - Math.PI) < 0.24),                        // lo steccato, col varco del cancello
      { t: 'c', x: 0, z: 0, r: 0.9 },                                             // l'albero secco
      { t: 'c', x: -2.3, z: -10.4, r: 0.62 }, { t: 'c', x: 2.3, z: -10.4, r: 0.62 },   // i pilastri del cancello
      ...[[-5, -4], [-2.5, -5.5], [2.5, -5.5], [5, -4], [-6, 1], [-3.5, 2], [3.5, 2], [6, 1], [-3, 5.5], [3, 5.5]].map(([x, z]) => ({ t: 'c', x, z, r: 0.5 })),
    ],
  },
  {
    id: 'borgo', nome: "Borgo dell'Aurora", tipo: 'neve', nota: "Sei case sulla neve attorno a un braciere azzurro. Dama Xue vende pozioni.", x: 196, z: -196, rot: -0.785,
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
  {
    id: 'tempio', nome: 'Tempio dei Giuramenti Infranti', tipo: 'tempio', nota: "Tre bracieri spenti. Accesi tutti e tre si desta chi giurò di custodirlo: livello 24, meglio in compagnia.", x: -203, z: -101, rot: 1.571,
    piano: { y: 6.2, r0: 28, r1: 44 }, libero: 42, quiete: 48, cancello: { z: 36 },
    arida: { r0: 30, r1: 58 },                         // terra morta tutt'attorno: erba secca e terra nuda
    sentieri: [[[0, 42], [0, 15]]], piazza: 0,
    colonne: COLONNE_TEMPIO, rocchi: ROCCHI_TEMPIO, testa: { x: 5.4, z: 5.6, r: 1.15 },
    statua: { x: 4.3, z: -12.4, r: 2.7 }, altare: { x: 0, z: -5.6 }, cerchio: { x: 0, z: 3, r: 6 }, alberi: ALBERI_TEMPIO,
    // il rito: accesi tutti e tre i bracieri si desta il custode (server/luoghi.js)
    rito: { mostro: 'giurato_caduto', x: 0, z: 3, accesoS: 90, riposoS: 600, pazienzaS: 150 },
    punti: [
      ...BRACIERI_TEMPIO.map((b, i) => ({ ruolo: 'braciere', nome: 'Braciere del Giuramento', x: b.x, z: b.z, k: i })),
    ],
    // gli spiriti che vegliano il viale (branchi propri del luogo: fuori di qui non ce ne sono)
    branchi: [{ tipi: ['spirito_lanterna', 'spirito_lanterna', 'spirito_lanterna'], x: -15, z: 27 }, { tipi: ['spirito_lanterna', 'spirito_lanterna', 'spirito_lanterna', 'spirito_lanterna'], x: 17, z: 21 }],
    urti: [
      ...COLONNE_TEMPIO.map(c => ({ t: 'c', x: c.x, z: c.z, r: c.viale ? 0.75 : 0.95 })),
      ...ROCCHI_TEMPIO.map(c => ({ t: 'c', x: c.x, z: c.z, r: c.r })),
      { t: 'c', x: 5.4, z: 5.6, r: 1.15 },                                       // la testa caduta
      { t: 'c', x: 4.3, z: -12.4, r: 2.7 },                                      // il Giurato di pietra: di lato, perché dal viale si veda l'occhio nel muro
      { t: 'b', x: 0, z: -5.6, hw: 1.5, hd: 0.8, rot: 0 },                       // l'altare
      { t: 'b', x: -6.6, z: -17, hw: 4.4, hd: 0.7, rot: 0 }, { t: 'b', x: 6.6, z: -17, hw: 4.4, hd: 0.7, rot: 0 }, { t: 'b', x: 0, z: -17, hw: 2.4, hd: 0.7, rot: 0 },   // il muro di fondo
      { t: 'b', x: -11, z: -11.5, hw: 0.7, hd: 5.6, rot: 0 }, { t: 'b', x: 11, z: -14.6, hw: 0.7, hd: 2.6, rot: 0 },   // i resti dei muri di lato
      ...BRACIERI_TEMPIO.map(b => ({ t: 'c', x: b.x, z: b.z, r: 0.6 })),
      { t: 'c', x: -5.6, z: 25, r: 1.0 }, { t: 'c', x: 5.6, z: 25, r: 1.0 },      // le due statue del viale
      ...ALBERI_TEMPIO.map(a => ({ t: 'c', x: a.x, z: a.z, r: +(0.45 * a.s).toFixed(2) })),
      { t: 'c', x: 12.3, z: 1.8, r: 0.9 },                                       // la trave scivolata fuori, dove si pianta in terra
    ],
  },
  {
    id: 'santuario', nome: 'Santuario delle Cento Campanelle', tipo: 'santuario', nota: "Un'offerta all'altare porta per mezz'ora più tael e più bottino.", x: 147, z: -49, rot: 0,
    piano: { y: 10.3, r0: 11, r1: 20 }, libero: 21, quiete: 30, cancello: { z: 38 },
    sentieri: [[[0, 41], [0, 9]]], piazza: 9.4,
    portali: PORTALI_SANTUARIO, pali: PALI_SANTUARIO, albero: { x: -5.6, z: 2.6 },
    // l'offerta all'altare: costo in tael per livello, effetto `favore_santuario`
    offerta: { taelPerLivello: 15, buff: 'favore_santuario' },
    punti: [{ ruolo: 'altare', nome: "Altare delle Campanelle", x: 0, z: -4.9 }],
    urti: [
      ...[-2.12, 2.12].flatMap(x => [-7.02, -2.78].map(z => ({ t: 'c', x, z, r: 0.95 }))),   // i quattro suonatori sotto la campana: fra l'uno e l'altro si passa
      { t: 'c', x: 0, z: -4.9, r: 0.75 },                                         // la cassa delle offerte
      { t: 'c', x: 5.9, z: -4.4, r: 0.8 },                                        // il pezzo di bronzo caduto dalla campana
      { t: 'c', x: -5.6, z: 2.6, r: 1.25 },                                       // l'Albero Bianco
      ...PALI_SANTUARIO.map(p => ({ t: 'c', x: p.x, z: p.z, r: 0.3 })),
      ...PORTALI_SANTUARIO.flatMap(z => [{ t: 'c', x: -1.95, z, r: 0.32 }, { t: 'c', x: 1.95, z, r: 0.32 }]),
      { t: 'c', x: -3.4, z: 9.6, r: 0.5 }, { t: 'c', x: 3.4, z: 9.6, r: 0.5 },     // le lanterne in cima alla scala
      { t: 'c', x: 5.2, z: 1.2, r: 0.7 },                                         // la conca dell'incenso
    ],
  },
  {
    id: 'bivacco', nome: 'Bivacco dei Senza Strada', tipo: 'bivacco', nota: "Chi si è fermato qui tiene la strada arrotolata accanto al fuoco. C'è da riposare, una vivandiera e un veterano che sa dove andare.", x: -22, z: 158, rot: 3.1416,
    piano: { y: 3.9, r0: 12, r1: 20 }, libero: 16, quiete: 26, terra: { r0: 7, r1: 13 },
    tende: TENDE_BIVACCO, carro: { x: -8.6, z: 5.4, rot: 0.5 }, barriere: BARRIERE_BIVACCO,
    punti: [{ ruolo: 'falo', nome: 'Falò del Bivacco', x: 0, z: 0, tg: 1.5 }],
    png: [
      { role: 'erbe', nome: 'Vivandiera Ruo', x: -6.2, z: 3.2, face: versoCentro(-6.2, 3.2) },
      { role: 'veterano', nome: 'Vecchio Han', x: 2.9, z: 1.5, face: versoCentro(2.9, 1.5) },
    ],
    urti: [
      { t: 'c', x: 0, z: 0, r: 1.25 },                                            // il falò
      ...TENDE_BIVACCO.map(t => ({ t: 'b', x: t.x, z: t.z, hw: 1.9, hd: 1.6, rot: t.rot })),
      { t: 'b', x: -8.6, z: 5.4, hw: 2.3, hd: 1.2, rot: 0.5 },                    // il carro
      { t: 'c', x: 3.2, z: -3.0, r: 0.6 },                                        // la pentola sul treppiede
      { t: 'c', x: 6.4, z: 3.6, r: 0.7 },                                         // la rastrelliera delle armi
      { t: 'c', x: -3.6, z: 10.4, r: 0.3 }, { t: 'c', x: 3.6, z: 10.4, r: 0.3 },   // i pali con le lanterne all'entrata
      { t: 'c', x: -3.4, z: -2.2, r: 0.55 }, { t: 'c', x: 0.2, z: 3.9, r: 0.55 },  // due tronchi per sedersi
      { t: 'c', x: -2.3, z: 8.3, r: 0.25 },                                       // il palo dei cartelli piallati
      ...BARRIERE_BIVACCO.map(b => ({ t: 'b', x: b.x, z: b.z, hw: 1.7, hd: 0.55, rot: b.rot })),
    ],
  },
  {
    id: 'fuoco_riva', nome: 'Fuoco del Barcaiolo', tipo: 'fuoco', nota: "Un fuoco per riposare, in riva al lago. Puoi sceglierlo come posto dove rinascere.", variante: 'barca', x: -214, z: -27, rot: 0.3,
    piano: { y: 2.6, r0: 5, r1: 11 }, libero: 7, quiete: 15, terra: { r0: 2.5, r1: 6 },
    punti: [{ ruolo: 'falo', nome: 'Fuoco del Barcaiolo', x: 0, z: 0 }],
    urti: [{ t: 'c', x: 0, z: 0, r: 0.95 }, { t: 'c', x: -2.6, z: 1.2, r: 0.5 }, { t: 'b', x: 3.4, z: 2.6, hw: 2.0, hd: 0.8, rot: 0.6 }],
  },
  {
    id: 'fuoco_pietre', nome: 'Fuoco delle Tre Pietre', tipo: 'fuoco', nota: "Un fuoco per riposare, al riparo di tre pietre. Puoi sceglierlo come posto dove rinascere.", variante: 'pietre', x: 117, z: -138, rot: 0.7,
    piano: { y: 4.9, r0: 5, r1: 11 }, libero: 7, quiete: 15, terra: { r0: 2.5, r1: 6 },
    punti: [{ ruolo: 'falo', nome: 'Fuoco delle Tre Pietre', x: 0, z: 0 }],
    urti: [{ t: 'c', x: 0, z: 0, r: 0.95 }, { t: 'c', x: -2.6, z: 1.2, r: 0.5 },
      { t: 'c', x: -1.6, z: -4.2, r: 0.8 }, { t: 'c', x: 1.5, z: -4.6, r: 0.9 }, { t: 'c', x: 4.2, z: -2.6, r: 0.75 }],
  },
];

// ------------------------------------------------------------------ cose da fare nei luoghi (server/luoghi.js)
// Riposo accanto a un fuoco (`punti` di ruolo «falo»): fuori dal combattimento, entro `raggio` metri, vita e Mana
// tornano in fretta; dopo `dopoS` secondi si è «Ben riposati» (effetto `ben_riposato`). Parlando col fuoco lo si
// sceglie come punto di rinascita (al posto del villaggio, solo per chi cade nel mondo aperto).
export const RIPOSO = { raggio: 6.5, quieteMs: 5000, pctS: 6, dopoS: 6, buff: 'ben_riposato' };
// Effetti dati dai luoghi (aggiunti a BUFFS in shared/data.js): durano a lungo e si ritrovano rientrando in gioco.
export const BUFFS_LUOGHI = {
  ben_riposato: { name: 'Ben riposato', glyph: '休', dur: 1200, luogo: true, stats: { expPct: [5, 0] }, desc: 'Ti sei scaldato a un fuoco: 5% di esperienza in più dai mostri.' },
  favore_santuario: { name: 'Favore delle Campanelle', glyph: '鈴', dur: 1800, luogo: true, stats: { taelPct: [12, 0], dropPct: [8, 0] }, desc: "Hai lasciato un'offerta al Santuario: più tael e più bottino dai mostri." },
};
// Personaggi e cose con cui si parla nei luoghi (aggiunti a NPC_ROLES in shared/data.js).
export const NPC_LUOGHI = {
  falo: { name: 'Fuoco', title: 'Riposo' },
  altare: { name: 'Altare', title: 'Offerta' },
  braciere: { name: 'Braciere', title: 'Rito' },
  veterano: { name: 'Vecchio Han', title: 'Veterano dei Senza Strada' },
};
// Il custode che il rito dei tre bracieri desta nel Tempio (aggiunto a MOBS in shared/data.js).
export const MOBS_LUOGHI = {
  giurato_caduto: { name: 'Il Giurato Senza Riposo', cast: { name: 'Giuramento Infranto', ms: 2600, mult: 2.5, cd: 12000, raggio: 8 },
    lvl: 24, hp: 15000, atk: 104, def: 40, exp: 5200, speed: 4.6, aggro: 16, range: 3.2, aspd: 2000, model: 'terracotta', color: 0x3a4a5a, scale: 1.55,
    respawn: 0, rito: true, tael: [900, 1600],
    drops: [['ginseng_g', 0.6, 1, 2], ['loto_g', 0.4, 1, 2], ['minerale_ferro', 0.5, 1, 3], ['frammento_obelisco', 0.12]] },
};
// Quello che racconta a chi ci arriva con la missione «Una striscia di lino» (n03).
export const RIMEDIO_VETERANO = "Il nome che va e viene? Capitò a mio cugino, quello che vendeva... no, quella è lunga. Vai al Campo dei Senza Nome e guarda le pietre: lisce. Quella gente il nome non l'ha mai scritto da nessuna parte. Una cosa non scritta non si può né prendere né vendere.";

export const FRASI_VETERANO = [
  'Siediti, il fuoco è di tutti. Chi si scalda qui riparte con la testa più sgombra, e se cade si risveglia accanto alle braci: basta dirlo al fuoco.',
  'A sud la valle ogni tanto si accende. Quando senti la terra tremare non andarci da solo: il Colosso non ha fretta, e non ha pietà.',
  "A ovest, sotto i monti, c'è un tempio senza tetto. Tre bracieri freddi attorno a un cerchio: dicono che accesi tutti e tre destino chi giurò di custodirlo. Io non ho mai avuto il coraggio.",
  "Sul colle a est suonano cento campanelle. Lascia un'offerta all'altare, se passi: la fortuna, da queste parti, va pagata in anticipo.",
  'Senza Strada ci chiamano, perché le strade dei tre regni non arrivano fin qui. Meglio così: dove finiscono le strade cominciano le storie.',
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

// La terra smossa fuori dai luoghi, dove si giocano gli incontri all'aperto (shared/incontri.js prende da qui i suoi posti). `qui`: [x, z, verso]; `da`, `a`: gli angoli del rettangolo contando da lì, x di
// lato e z in avanti lungo il verso. `giu`: quanto è scavata, con `scarpa` metri di pendio ai lati e `rampa` dalla parte da cui si arriva; `ciglio`: quanto è alta, sull'orlo, la terra buttata fuori.
// `sgombro`: per quanti metri attorno non crescono piante. `terra`: quanta se ne vede, nuda.
export const SMOSSA = {
  fossa: { qui: [26, -12, 0.6], da: [-9.4, -5.6], a: [10.0, 9.8], giu: 1.7, scarpa: 2.9, rampa: 4.4, ciglio: 0.6, sgombro: 7, terra: 1 },
  pianoro: { qui: [-24, -32, 0], da: [-17, -17], a: [17, 17], sgombro: 2, terra: 0.9 },
  miglio_fenice: { qui: [-114.6, -147.5, 1.571], da: [-7.5, -2], a: [7.5, 50], sgombro: 3.5, terra: 0.8 },
  miglio_tigre: { qui: [-99.3, 152, 2.618], da: [-7.5, -2], a: [7.5, 50], sgombro: 3.5, terra: 0.8 },
  miglio_drago: { qui: [87, 132.8, 0], da: [-7.5, -2], a: [7.5, 50], sgombro: 3.5, terra: 0.8 },
};
// Quanto si è fuori dal rettangolo (negativo: dentro), e dove, contando dal suo punto.
function dallOrlo(q, x, z) {
  const s = Math.sin(q.qui[2]), c = Math.cos(q.qui[2]), dx = x - q.qui[0], dz = z - q.qui[1], px = dx * c - dz * s, pz = dx * s + dz * c, lx = Math.max(q.da[0] - px, px - q.a[0]), lz = Math.max(q.da[1] - pz, pz - q.a[1]);
  return { px, pz, d: lx > 0 && lz > 0 ? Math.hypot(lx, lz) : Math.max(lx, lz) };
}
const VICINE = Object.values(SMOSSA).map((q) => ({ q, r2: (Math.max(...[[0, 0], [1, 0], [0, 1], [1, 1]].map(([i, j]) => Math.hypot((i ? q.a : q.da)[0], (j ? q.a : q.da)[1]))) + 9) ** 2 }));
const vicine = (x, z) => VICINE.filter(({ q, r2 }) => (x - q.qui[0]) ** 2 + (z - q.qui[1]) ** 2 < r2).map((v) => v.q);
const dolce = (t) => { t = Math.min(1, Math.max(0, t)); return t * t * (3 - 2 * t); };
export function quotaSmossa(x, z, h) {
  for (const q of vicine(x, z)) {
    if (!q.giu) continue;
    const { px, pz, d } = dallOrlo(q, x, z);
    if (d < 0) h -= q.giu * dolce(Math.min((px - q.da[0]) / q.scarpa, (q.a[0] - px) / q.scarpa, (q.a[1] - pz) / q.scarpa, (pz - q.da[1]) / q.rampa));
    else if (d < 3.4) h += q.ciglio * Math.sin(Math.PI * d / 3.4) ** 2 * dolce((pz - q.da[1]) / 2.5);          // dalla parte della rampa non ce n'è: è da lì che l'hanno portata fuori
  }
  return h;
}
// `solo`: conta soltanto quelle che hanno quella voce (`giu`: la fossa)
export function inSmossa(x, z, solo = '') { return vicine(x, z).some((q) => (!solo || q[solo]) && dallOrlo(q, x, z).d < q.sgombro); }

// Quanta neve, quanto selciato e quanta terra battuta dipingere in un punto del mondo (0-1): li usa
// l'esportazione del terreno.
export function pitturaLuoghi(x, z, rumore = 0) {
  let neve = 0, selciato = 0, terra = 0, arida = 0;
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
    if (l.arida && d < l.arida.r1) {
      const t = Math.min(1, Math.max(0, (l.arida.r1 - d - rumore * 14) / (l.arida.r1 - l.arida.r0)));
      arida = Math.max(arida, t * t * (3 - 2 * t));
    }
    if (l.terra && d < l.terra.r1) {
      const t = Math.min(1, Math.max(0, (l.terra.r1 - d - rumore * 3) / (l.terra.r1 - l.terra.r0)));
      terra = Math.max(terra, t * t * (3 - 2 * t));
    }
  }
  for (const q of vicine(x, z)) terra = Math.max(terra, (q.terra || 0) * dolce((2.2 - dallOrlo(q, x, z).d - rumore * 3.4) / 2.8));
  return { neve, selciato, terra, arida };
}

// Sta dentro lo spazio di un luogo? (campo: 'libero' per le piante, 'quiete' per i branchi)
export function inLuogo(x, z, campo = 'libero') {
  for (const l of LUOGHI) if (Math.hypot(x - l.x, z - l.z) < l[campo]) return true;
  return false;
}

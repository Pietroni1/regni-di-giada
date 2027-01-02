// Prepara i dati per il client Godot (cartella godot/): `npm run godot:dati`.
// - godot/dati/gioco.json   tabelle del gioco (shared/data.js) e geografia (shared/world.js)
// - godot/dati/terreno.bin  altezze e pesi dei materiali del terreno, calcolati con le stesse funzioni del server
// - godot/dati/mappe.bin    altezze delle mappe da esperienza e dell'arena (shared/mappe.js), una griglia per mappa
// - godot/modelli/*.glb     copie dei modelli di client/assets senza compressione Draco (Godot non la legge)
// Va rilanciato ogni volta che cambiano shared/data.js, shared/world.js o i modelli.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import * as D from '../../shared/data.js';
import * as W from '../../shared/world.js';
import * as M from '../../shared/mappe.js';
import { POSTURA } from '../../shared/postura.js';
import * as A from '../../shared/aspetto.js';
import { PRESENTAZIONI } from '../../shared/presentazioni.js';
import { PIANTE, componiPianta } from '../../shared/prove.js';
import * as INC from '../../shared/incursioni.js';
import * as FIN from '../../shared/finale.js';
import * as COF from '../../shared/cofani.js';
import * as GUA from '../../shared/guardaroba.js';
import { nodi } from '../../shared/nodi.js';
import { togliDraco } from './togli_draco.mjs';
import { improntaRegole } from '../../server/impronta.js';

const radice = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const uscita = path.join(radice, 'godot');
fs.mkdirSync(path.join(uscita, 'dati'), { recursive: true });
fs.mkdirSync(path.join(uscita, 'modelli'), { recursive: true });

// ------------------------------------------------------------------ tabelle
const r2 = (v) => Math.round(v * 100) / 100;
const villaggi = {};
for (const kid of W.KINGDOM_IDS) {
  const f = W.villageFrame(kid);
  villaggi[kid] = { x: f.x, z: f.z, a: f.a, cos: f.cos, sin: f.sin };
}

// Vegetazione: stesso algoritmo (e stesso seme) di makeVegetation in client/js/world3d.js.
function vegetazione() {
  const rnd = W.mulberry32(4242);
  const liste = { pino: [], ciliegio: [], bambu: [], acero: [], roccia: [], cespuglio: [] };
  for (let x = -292; x < 292; x += 5.5) for (let z = -292; z < 292; z += 5.5) {
    const px = x + (rnd() - 0.5) * 5, pz = z + (rnd() - 0.5) * 5;
    const r = rnd(), rr = rnd();
    const h = W.heightAt(px, pz);
    if (h < 0.9) continue;
    let salta = false;
    for (const kid of W.KINGDOM_IDS) { const v = W.KINGDOMS[kid].village; if (Math.hypot(px - v.x, pz - v.z) < 52) salta = true; }
    if (salta || Math.hypot(px - W.CENTER.x, pz - W.CENTER.z) < 40 || W.roadDistance(px, pz) < 5 || W.inLuogo(px, pz, 'libero')) continue;
    const dens = W.fbm(px * 0.018, pz * 0.018, 3, 31);
    // nelle terre morte restano pochi pini e qualche roccia (la sorte viene dalla posizione: non sposta gli altri alberi)
    const morta = W.terraMorta(px, pz), sorte = Math.abs(Math.sin(px * 12.9898 + pz * 78.233) * 43758.5453) % 1;
    const s = 0.8 + rnd() * 0.5, rot = rnd() * Math.PI * 2;
    const el = [r2(px), r2(h - 0.2), r2(pz), r2(s), r2(rot)];
    if (W.LUOGHI.some((l) => (l.sgombro || []).some(([sx, sz, sr]) => { const m = W.luogoMondo(l, sx, sz); return Math.hypot(px - m.x, pz - m.z) < sr; }))) { if (r >= 0.04 && r < 0.047 && h < 14) rnd(); continue; }   // davanti alle cose da vedere
    if (W.inSmossa(px, pz)) { if (!(dens > 0.53 && r < (dens - 0.5) * 2.6) && r >= 0.04 && r < 0.047 && h < 14) rnd(); continue; }          // i campi e la fossa degli incontri (la sorte si consuma lo stesso: gli altri alberi non si spostano)
    const viva = (lista) => { if (morta > 0.35 && sorte < (lista === liste.pino ? 0.7 : 0.94) * morta) return; lista.push(el); };
    if (dens > 0.53 && r < (dens - 0.5) * 2.6) {
      const ovest = px < -60 && pz > -60, sud = pz < -90, est = px > 60 && pz > -60;
      if (h > 16) viva(liste.pino);
      else if (ovest && rr < 0.45) viva(liste.bambu);
      else if (sud && rr < 0.35) viva(liste.ciliegio);
      else if (est && rr < 0.3) viva(liste.acero);
      else if (rr < 0.12) viva(liste.ciliegio);
      else viva(liste.pino);
    } else if (r < 0.018) liste.roccia.push(el);
    else if (r < 0.04 && h < 20) viva(liste.cespuglio);
    else if (r < 0.047 && h < 14) viva(rnd() < 0.5 ? liste.ciliegio : liste.acero);
  }
  for (const kid of W.KINGDOM_IDS) {
    const f = W.villageFrame(kid);
    for (const [lx, lz] of W.VILLAGE_LAYOUT.trees) {
      const p = W.toWorld(f, lx, lz);
      liste.ciliegio.push([r2(p.x), W.VILLAGE_HEIGHT - 0.1, r2(p.z), 1.1, r2(rnd() * 6)]);
    }
  }
  return liste;
}

// ------------------------------------------------------------------ mappe da esperienza e arena
// Griglie di altezze (float32, riga per riga lungo z) concatenate in godot/dati/mappe.bin; in gioco.json le definizioni,
// dove sta la griglia di ciascuna e le piante (stesso formato di `vegetazione`).
const PASSO_M = 2;
const griglieMappe = [];
let offsetMappe = 0;
// quanto è ripido un punto (metri di salita per metro)
function ripido(m, x, z) {
  const q = (a, b) => M.altezzaMappa(m.cx + a, m.cz + b);
  return Math.hypot(q(x + 1.5, z) - q(x - 1.5, z), q(x, z + 1.5) - q(x, z - 1.5)) / 3;
}
function pianteMappa(id) {
  const m = M.MAPPE[id], T = m.tema, rnd = W.mulberry32(9100 + m.terreno.seme);
  const liste = {};
  for (const sp of Object.keys(T.piante)) liste[sp] = [];
  const est = m.tipo === 'arena' ? 118 : m.raggio + 46, passo = T.fitta;
  const vuoti = [];   // spiazzi senza piante: arrivo e obelischi
  if (m.arrivo) vuoti.push([m.arrivo.x, m.arrivo.z, m.spoglio || 22]);
  for (const v of m.radure || []) vuoti.push(v);
  if (m.radura) vuoti.push([m.radura.x, m.radura.z, m.radura.piano + 2.2]);      // chioma compresa: i bambù stanno dietro le canne, non sopra
  for (const o of m.obelischi || []) vuoti.push([o[1], o[2], 10]);
  for (const p of m.pietre || []) for (const [x, z, r] of M.piediPietra(p)) vuoti.push([x, z, r + 1.2]);
  if (m.tipo === 'arena') for (const [forma, g, d] of [...PETALI, ...PUNTE]) vuoti.push([Math.sin(g * Math.PI / 180) * (d + 2), Math.cos(g * Math.PI / 180) * (d + 2), forma === 'petalo_largo' ? 9 : 7]);
  if (m.citta) {
    // niente piante sulla terrazza del tempio, lungo la via, dentro e attorno alle case
    const C = m.citta;
    vuoti.push([C.tempio.x, C.tempio.z, C.tempio.r + 20], [C.porta.x, C.porta.z, 14], [C.torre.x, C.torre.z, C.torre.r + 5]);
    for (let z = C.via.z0; z <= C.via.z1; z += 8) vuoti.push([0, z, C.via.larga + 4]);
    for (const [x, z, , w] of C.case) vuoti.push([x, z, w * 0.9]);
  }
  for (let lx = -est; lx < est; lx += passo) for (let lz = -est; lz < est; lz += passo) {
    const px = lx + (rnd() - 0.5) * passo, pz = lz + (rnd() - 0.5) * passo;
    const r = rnd(), s = 0.8 + rnd() * 0.5, rot = rnd() * Math.PI * 2;
    const d = Math.hypot(px, pz);
    if (d > est) continue;
    if (m.tipo === 'arena' && d < 84) continue;
    if (vuoti.some(([vx, vz, vr]) => Math.hypot(px - vx, pz - vz) < vr)) continue;
    // sentiero libero dall'arrivo verso il centro (nella Selva e nella Distesa è proprio quello dipinto)
    if (m.arrivo && pz > m.arrivo.z && pz < 30 && Math.abs(px - (m.dritto ? M.stradaMappa(m, pz) : Math.sin(pz * 0.03) * 10)) < (m.dritto ? 4 : 5)) continue;
    if (m.terreno.forma === 'lago') {
      // le piante stanno solo sulle isole, mai su spiazzi e passerelle
      if (M.altezzaMappa(m.cx + px, m.cz + pz) < m.terreno.acqua + 0.45) continue;
      if (d > m.raggio - 4) {
        // sulle rive oltre il confine solo pini, fitti: fanno da cornice
        if (r < 0.55 && ripido(m, px, pz) < 1.05) liste.pino.push([r2(m.cx + px), r2(M.altezzaMappa(m.cx + px, m.cz + pz) - 0.2), r2(m.cz + pz), r2(s * 1.25), r2(rot)]);
        continue;
      }
      if (m.terreno.spiazzi.some(([sx, sz, sr]) => Math.hypot(px - sx, pz - sz) < sr + 3)) continue;
    }
    // sui monti che chiudono la mappa le piante stanno sulle cime e nelle valli, non appese alle pareti
    if (d > m.raggio && ripido(m, px, pz) > 0.95) continue;
    const dens = M.fbmMappa(px * 0.02, pz * 0.02, 3, m.terreno.seme + 31);
    let acc = 0;
    for (const [sp, p] of Object.entries(T.piante)) {
      const mul = sp === 'bambu' ? W.smoothstep(0.32, 0.6, dens) * 1.6 : (sp === 'roccia' ? 1 : 0.6 + dens * 0.8);
      acc += p * mul;
      if (r < acc) {
        const x = m.cx + px, z = m.cz + pz;
        liste[sp].push([r2(x), r2(M.altezzaMappa(x, z) - 0.2), r2(z), r2(sp === 'bambu' ? s * 1.15 : s), r2(rot)]);
        break;
      }
    }
  }
  return liste;
}
// I petali di pietra attorno all'Arena del Loto (tools/effetti/arena.py → modelli/arena.glb; li mette godot/script/arena_loto.gd, li dipinge mappe_dipinte.py):
// otto mazzi di tre, due davanti e uno largo dietro, fra una porta e una pagoda d'angolo. Nei varchi restano le porte, le pagode, la luna e le rupi.
// [forma, gradi dal +z verso il +x, metri dal centro, misura, giro in più, piega in fuori (gradi)]. Tre sono spezzati, e la punta giace lì vicino.
const PETALI = [];
for (let q = 0; q < 4; q++) for (const [g, r, forma] of [[12, 74.8, 'petalo'], [22.5, 84.5, 'petalo_largo'], [33, 74.8, 'petalo'], [57, 74.8, 'petalo'], [67.5, 84.5, 'petalo_largo'], [78, 74.8, 'petalo']]) {
  const n = PETALI.length, rotto = [3, 12, 20].includes(n), caso = W.mulberry32(7100 + n), t = () => caso() * 2 - 1;
  PETALI.push([rotto ? 'petalo_rotto' : forma, q * 90 + g + t() * 0.5, r + t() * 0.4, (forma === 'petalo' ? 1.0 : 1.02) + t() * 0.045, t() * 3.5, 1.0 + t() * 2.2]);
}
const PUNTE = [['petalo_punta', 49.5, 84.5, 1.0], ['petalo_punta', 186.5, 86, 1.0], ['petalo_punta', 313, 83.5, 1.0]];
function petaliMappa(m) {
  const giu = (a, d) => { let y = 1e9; for (let i = 0; i < 8; i++) y = Math.min(y, M.altezzaMappa(m.cx + Math.sin(a) * d + Math.cos(i * 0.785) * 2.6, m.cz + Math.cos(a) * d + Math.sin(i * 0.785) * 2.6)); return y; };
  const fuori = [];
  for (const [forma, g, d, misura, giro = 0, piega = 0] of [...PETALI, ...PUNTE]) {
    const a = g * Math.PI / 180;
    fuori.push([forma, r2(m.cx + Math.sin(a) * d), r2(giu(a, d)), r2(m.cz + Math.cos(a) * d), Math.round((a + giro * Math.PI / 180) * 1000) / 1000, r2(misura), Math.round(piega * Math.PI / 1.8) / 100]);
  }
  return fuori;
}
// Le rupi che chiudono la vista: rocce scolpite (tools/effetti/rocce.py → modelli/rupi.glb) oltre il cerchio dove si cammina. Per ogni mappa le sue
// corone: quali forme, quante, a quanti metri dal confine, quanto grandi; `lungo` = di traverso alla vista (mura, archi); `dove` = angoli scelti; `tranne` = da un angolo a un altro nessuna.
// Le disegna godot/script/rupi.gd; i pini stanno in piedi sulle cenge misurate da rocce.py (dati/rupi.json).
const RUPI = JSON.parse(fs.readFileSync(path.join(uscita, 'dati', 'rupi.json'), 'utf8'));
const ACQUEDOTTO = (A => [A.da - 0.08, A.da + A.passo * (A.quante - 1) + 0.08])(M.MAPPE.vestigia.citta.acquedotto);
const CORONE = {
  selva: [
    { forme: ['stelo_doppio', 'stelo_alto', 'stelo_ago', 'stelo_alto', 'stelo_largo', 'stelo_doppio'], quante: 16, da: 34, a: 52, misura: [1.05, 1.65] },
    { forme: ['stelo_largo', 'stelo_ago', 'stelo_doppio'], quante: 10, da: 15, a: 26, misura: [0.6, 0.95] },
  ],
  distesa: [
    // un secondo arco nel varco dei tavolati: ci passa la luna
    { forme: ['arco'], dove: [5.59], da: 10, a: 10, misura: [1.7, 1.7], lungo: 1 },
    { forme: ['bastione'], quante: 14, da: 21, a: 27, misura: [0.95, 1.4], lungo: 1 },
    { forme: ['camino_gemelli', 'camino_alto', 'camino_alto'], quante: 13, da: 5, a: 16, misura: [0.8, 1.5] },
  ],
  vestigia: [
    // dove passa l'acquedotto (`tranne`) niente mura né torri sul confine; dietro, tre torri alte sulla cresta
    { forme: ['mura_rotte'], quante: 10, da: 5, a: 9, misura: [0.95, 1.15], lungo: 1, tranne: ACQUEDOTTO },
    { forme: ['torre_rotta'], quante: 7, da: 12, a: 20, misura: [0.85, 1.1], tranne: ACQUEDOTTO },
    { forme: ['torre_rotta'], dove: [-0.46, 0.66, 1.36], da: 30, a: 34, misura: [1.1, 1.3] },
  ],
  lago: [
    { forme: ['salto'], dove: M.MAPPE.lago.terreno.cascate, da: 22, a: 22, misura: [0.95, 1.12], lungo: 1 },
    { forme: ['stelo_doppio', 'stelo_ago', 'stelo_alto'], quante: 9, da: 34, a: 52, misura: [0.6, 1.0] },
  ],
  arena: [
    { forme: ['stelo_alto', 'stelo_ago', 'stelo_doppio', 'stelo_largo'], quante: 12, da: 20, a: 34, misura: [0.5, 0.85] },
  ],
};
// Le isole sospese sopra il Lago del Cielo Capovolto: [x, z, metri sopra l'acqua, giro, misura, 1 = ne cade un filo d'acqua]. Fuori dalla strada della luna.
const ISOLE = {
  lago: [[-104, 30, 30, 0.4, 1.25, 1], [116, 92, 44, 2.1, 2.0, 1], [-62, 176, 62, 3.6, 2.6, 0], [150, -46, 34, 5.0, 1.15, 0], [-150, -72, 50, 1.2, 1.7, 0], [46, 214, 88, 4.3, 1.6, 0], [-20, 128, 40, 2.8, 0.7, 0]],
};
function rupiMappa(id) {
  const m = M.MAPPE[id], rnd = W.mulberry32(5200 + m.terreno.seme), R = m.tipo === 'arena' ? m.terreno.piano : m.raggio;
  const messe = [], pezzi = [], pini = [], q = (x, z) => M.altezzaMappa(m.cx + x, m.cz + z);
  // `piedi`: i cerchi dove tocca terra. Posata sul terreno più basso che ha sotto: mai un bordo per aria
  const posa = (forma, x, z, giro, s, piedi, caso) => {
    let y = 1e9;
    for (const [px, pz, r] of piedi) { y = Math.min(y, q(px, pz)); for (let i = 0; i < 8; i++) y = Math.min(y, q(px + Math.cos(i * 0.785) * r * 0.8, pz + Math.sin(i * 0.785) * r * 0.8)); }
    pezzi.push([forma, r2(m.cx + x), r2(y - 0.3), r2(m.cz + z), r2(giro), r2(s)]);
    for (const [px, py, pz, ps] of RUPI[forma].cenge) {
      if (caso() < 0.2) continue;
      const cg = Math.cos(giro), sg = Math.sin(giro);
      pini.push([r2(m.cx + x + (px * cg + pz * sg) * s), r2(y - 0.3 + py * s - 0.25), r2(m.cz + z + (pz * cg - px * sg) * s), r2(ps * (0.55 + 0.45 * s)), r2(caso() * 6.28)]);
    }
  };
  // quelle dentro la mappa (shared/mappe.js, `pietre`), con un caso loro
  const caso = W.mulberry32(5300 + m.terreno.seme);
  for (const p of m.pietre || []) posa(p[0], p[1], p[2], p[3], p[4], M.piediPietra(p), caso);
  // le pagode dell'arena (terra_lontana.gd) hanno già il loro posto
  if (m.tipo === 'arena') for (let i = 0; i < m.porte; i++) { const a = (2 * i + 1) * Math.PI / m.porte; messe.push([Math.sin(a) * 92, Math.cos(a) * 92, 9]); }
  for (const c of CORONE[id] || []) {
    const quante = c.dove ? c.dove.length : c.quante;
    for (let k = 0; k < quante; k++) for (let prova = 0; prova < 20; prova++) {
      const forma = c.forme[k % c.forme.length], s = c.misura[0] + (c.misura[1] - c.misura[0]) * rnd(), largo = RUPI[forma].largo * s;
      const a = c.dove ? c.dove[k] : (k + 0.1 + 0.8 * rnd()) / quante * Math.PI * 2, d = R + c.da + (c.a - c.da) * rnd();
      const x = Math.sin(a) * d, z = Math.cos(a) * d, giro = c.lungo ? a + (rnd() - 0.5) * (c.dove ? 0.06 : 0.3) : rnd() * Math.PI * 2;
      if (c.tranne && ((a > Math.PI ? a - 2 * Math.PI : a) > c.tranne[0] && (a > Math.PI ? a - 2 * Math.PI : a) < c.tranne[1])) break;
      if (!c.dove && messe.some(([mx, mz, ml]) => Math.hypot(mx - x, mz - z) < (ml + largo) * 0.85)) continue;
      messe.push([x, z, largo]);
      posa(forma, x, z, giro, s, [[x, z, largo]], rnd);
      break;
    }
  }
  const altre = {};
  if (ISOLE[id]) altre.isole = ISOLE[id].map(([x, z, su, giro, s, filo]) => ({ x: r2(m.cx + x), y: r2(m.terreno.acqua + su), z: r2(m.cz + z), giro, misura: s, filo, pini: RUPI.isola_sospesa.cenge.map(([px, py, pz, ps]) => [px, r2(py - 0.2), pz, r2(ps * 0.9 / Math.sqrt(s)), r2(rnd() * 6.28)]) }));
  if (id === 'lago') altre.chioma = RUPI.tronco_sacro.cenge;
  return { pezzi, pini, ...altre };
}
function mappe() {
  const out = {};
  for (const id of M.MAPPE_IDS) {
    const m = M.MAPPE[id];
    const est = m.tipo === 'arena' ? 120 : m.raggio + 60;
    const lato = Math.round(2 * est / PASSO_M) + 1, x0 = m.cx - est, z0 = m.cz - est;
    const h = new Float32Array(lato * lato);
    for (let j = 0; j < lato; j++) for (let i = 0; i < lato; i++) h[j * lato + i] = M.altezzaMappa(x0 + i * PASSO_M, z0 + j * PASSO_M);
    griglieMappe.push(Buffer.from(h.buffer));
    const { branchi, ...resto } = m;   // `terreno` serve anche al client (acqua, spiazzi e passerelle del lago)
    // la strada dall'arrivo al centro, per chi dipinge la mappa
    if (m.dritto) resto.strada = Array.from({ length: Math.ceil((6 - m.arrivo.z) / 3) }, (_, i) => m.arrivo.z + i * 3).map(z => [r2(M.stradaMappa(m, z)), z]);
    out[id] = { ...resto, id, griglia: { x0, z0, lato, passo: PASSO_M, offset: offsetMappe }, vegetazione: pianteMappa(id), rupi: rupiMappa(id), ...(m.tipo === 'arena' ? { petali: petaliMappa(m) } : {}) };
    offsetMappe += h.byteLength;
  }
  return out;
}

// Piante delle Prove del Sigillo (shared/prove.js): i dati interi più, per ogni variante, la pianta composta con le
// porte chiuse (stanze, muri col tipo, vuoti, ostacoli, frane, branchi): il client disegna quella che il server
// gli nomina in `dg_start` e apre le porte quando lo stato cambia.
function piante() {
  const out = {};
  for (const [id, P] of Object.entries(PIANTE)) {
    out[id] = { ...P, composte: P.varianti.map((_, v) => componiPianta(id, v)) };
  }
  return out;
}

const gioco = {
  versione: D.DATA_VERSION,
  impronta: improntaRegole(),          // le regole con cui sono fatti questi dati: il server dice la sua all'accesso, e se è diversa il gioco avvisa (server/impronta.js)
  costanti: {
    PTS_MAX: D.PTS_MAX, QB_SIZE: D.QB_SIZE, INV_SIZE: D.INV_SIZE, GCD_MS: D.GCD_MS, VIA_LEVEL: D.VIA_LEVEL,
    WORLD_HALF: W.WORLD_HALF, PLAY_LIMIT: W.PLAY_LIMIT, SAFE_RADIUS: W.SAFE_RADIUS, WALL_RADIUS: W.WALL_RADIUS,
    VILLAGE_HEIGHT: W.VILLAGE_HEIGHT, CENTER: W.CENTER, DUNGEON_X: W.DUNGEON_X, MAPPE_X: M.MAPPE_X, MAPPE_REGIONE: M.MAPPE_REGIONE,
  },
  SLANCIO: D.SLANCIO, GIGANTI: D.GIGANTI, SUPREMA: D.SUPREMA, COMBAT: D.COMBAT, SERIE: D.SERIE, MANO: D.MANO, LAMPI: D.LAMPI, ANIME: D.ANIME, TRAVASO: D.TRAVASO, SEGRETI: D.SEGRETI, COFANI: COF.COFANI, GUARDAROBA: { pezzi: GUA.PEZZI, materie: GUA.MATERIE, colori: GUA.COLORI, fuochi: GUA.FUOCHI, auree: GUA.AUREE, bagliori: GUA.BAGLIORI, corone: GUA.CORONE, armi: GUA.ARMI_DI, posti: GUA.POSTI_COMPLETI, nome: GUA.NOME_MAX, voci: GUA.voci() }, MESTIERI: { ...D.MESTIERE, mestieri: D.MESTIERI, ranghi: D.RANGHI, nodi: D.NODI, tipi: D.NODI_TIPI, ricette: D.RICETTE, scelte: D.SCELTE, tinte: D.TINTE, lamina: D.LAMINA, misura: D.MISURA }, MERCATO: { ...D.MERCATO, sacchetto: D.SACCHETTO }, FORESTIERI: D.FORESTIERI, CASATA: { ...D.CASATA, ruoli: D.RUOLI_CASATA, figure: D.FIGURE_STEMMA, scudi: D.SCUDI_STEMMA, tinte: D.TINTE_STEMMA, gradi: D.GRADI_CASATA, impegni: Object.fromEntries(Object.entries(D.IMPEGNI).map(([k, v]) => [k, v.t])), premi: D.PREMI_IMPEGNI, sella: D.VESSILLO_SELLA, frangia: D.FRANGIA_ORO }, GRADINI: D.GRADINI, PER_SEGRETO: D.PER_SEGRETO, POSTURA,
  WEAPON_TYPES: D.WEAPON_TYPES, RESOURCES: D.RESOURCES, CLASSES: D.CLASSES, VIE: D.VIE, BUFFS: D.BUFFS,
  SKILLS: D.SKILLS, ITEMS: D.ITEMS, RARITIES: D.RARITIES, MOBS: D.MOBS, NPC_ROLES: D.NPC_ROLES,
  EQUIP_NAMES: D.EQUIP_NAMES, STAT_NAMES: D.STAT_NAMES, STAT_DESC: D.STAT_DESC, BONUS_STATS: D.BONUS_STATS, SHOPS: D.SHOPS, UPGRADE: D.UPGRADE,
  DUNGEON: D.DUNGEON, AFFIXES: D.AFFIXES, MOUNT_SKILLS: D.MOUNT_SKILLS,
  PIANTE: piante(),
  INCURSIONI: INC.INCURSIONI, INCURSIONE: { liv: INC.LIV_INCURSIONE, max: INC.MAX_INCURSIONE, sangue: INC.SANGUE.desc },          // gli scontri coi tre Esattori (shared/incursioni.js)
  INCONTRI: D.INCONTRI,          // le missioni in cui succede qualcosa (shared/incontri.js)
  RITROVATO: D.RITROVATO, ULTIMO: D.ULTIMO,          // l'ultimo livello e il drago che resta (shared/ultimo.js)
  FINALE: FIN.FINALE, CAMPANA: { raggio: FIN.CAMPANA.raggio },          // la risposta a Tegata, e la campana del villaggio (shared/finale.js)
  PROVE: D.PROVE, BOSS_MONDO: D.BOSS_MONDO, TITOLI: D.TITOLI, IMPRESE: D.IMPRESE,   // livello alto (shared/altolivello.js)
  HORSE: { minLevel: D.HORSE.minLevel, price: D.HORSE.price, maxLevel: D.HORSE.maxLevel, names: D.HORSE.names, trainPct: D.HORSE.trainPct,
    need: Array.from({ length: D.HORSE.maxLevel + 1 }, (_, l) => D.HORSE.need(l)), trainCost: Array.from({ length: D.HORSE.maxLevel + 1 }, (_, l) => D.HORSE.trainCost(l)) },
  EQUIP_SLOTS: D.EQUIP_SLOTS, SKILL_MAX: D.SKILL_MAX, SKILL_MAX_POINTS: D.SKILL_MAX_POINTS,
  KINGDOMS: W.KINGDOMS, VILLAGE_LAYOUT: W.VILLAGE_LAYOUT, villaggi,
  mura: W.wallAngles().map(r2 => Math.round(r2 * 1000) / 1000),
  strade: W.ROADS.map(s => s.map(r2)),
  ostacoli: W.buildColliders(),
  LUOGHI: W.LUOGHI, LAME: W.LAME, RIPOSO: D.RIPOSO,
  CIELO: D.CIELO,
  PRESENTAZIONI,
  // aspetto scelto alla creazione (shared/aspetto.js): capigliature, tinte, carnagioni, segni, lineamenti e volti pronti
  ASPETTO: {
    capelli: A.CAPELLI, tinte: A.TINTE_CAPELLI, pelli: A.PELLI, occhi: A.OCCHI, barbe: A.BARBE, segni: A.SEGNI, tinteSegni: A.TINTE_SEGNI,
    trucchi: A.TRUCCHI, lineamenti: A.LINEAMENTI, volti: A.VOLTI,
    classe: Object.fromEntries(Object.keys(D.CLASSES).map(c => [c, { m: A.aspettoDi(c, 'm'), f: A.aspettoDi(c, 'f') }])),
  },
  SCENOGRAFIA: W.scenografia().map(o => [o.t, o.x, o.z, o.rot, o.s]),
  vegetazione: vegetazione(),
  MAPPE: mappe(),
};
fs.writeFileSync(path.join(uscita, 'dati', 'gioco.json'), JSON.stringify(gioco));
fs.writeFileSync(path.join(uscita, 'dati', 'nodi.json'), JSON.stringify(nodi()));          // dove si raccoglie (shared/nodi.js, godot/script/raccolta.gd)
fs.writeFileSync(path.join(uscita, 'dati', 'mappe.bin'), Buffer.concat(griglieMappe));

// ------------------------------------------------------------------ terreno
// Intestazione: 'RDGT', lato della griglia delle altezze, passo (m), lato della griglia dei pesi, passo (m) — 5 × uint32/float32.
// Poi le altezze (float32, riga per riga lungo z) e i pesi (2 × RGBA8 per punto: erba secca/bosco/sabbia/terra e roccia/neve/lastricato/—;
// quello che manca a 255 è erba).
const META = W.WORLD_HALF;
const PASSO_H = 2, LATO_H = (2 * META) / PASSO_H + 1;
const PASSO_P = 1, LATO_P = (2 * META) / PASSO_P + 1;
const altezze = new Float32Array(LATO_H * LATO_H);
for (let j = 0; j < LATO_H; j++) for (let i = 0; i < LATO_H; i++) altezze[j * LATO_H + i] = W.heightAt(-META + i * PASSO_H, -META + j * PASSO_H);

// Quanto è lontana l'acqua vera (pelo a -0,05), in metri, fino a RIVA: la sabbia sta attorno ai laghi. Una conca asciutta nel prato è prato
// (prima bastava che il suolo fosse basso, e fuori dalla Fenice c'era una spiaggia senza mare).
const RIVA = 14;
const dall_acqua = new Float32Array(LATO_P * LATO_P).fill(RIVA);
{
  const passi = [[-1, 0, 1], [0, -1, 1], [-1, -1, Math.SQRT2], [1, -1, Math.SQRT2]];
  const d = dall_acqua;
  for (let j = 0; j < LATO_P; j++) for (let i = 0; i < LATO_P; i++) if (W.heightAt(-META + i * PASSO_P, -META + j * PASSO_P) < -0.05) d[j * LATO_P + i] = 0;
  for (const verso of [1, -1]) for (let n = 0; n < d.length; n++) {
    const k = verso > 0 ? n : d.length - 1 - n, i = k % LATO_P, j = (k - i) / LATO_P;
    for (const [a, b, c] of passi) {
      const x = i + a * verso, z = j + b * verso;
      if (x >= 0 && z >= 0 && x < LATO_P && z < LATO_P) d[k] = Math.min(d[k], d[z * LATO_P + x] + c);
    }
  }
}
const acquaVicina = (x, z) => dall_acqua[Math.round((z + META) / PASSO_P) * LATO_P + Math.round((x + META) / PASSO_P)];

// Pesi dei materiali: come weights() in client/js/terrain.js.
function pesi(x, z) {
  const h = W.heightAt(x, z);
  const w = { grass: 1, dirt: 0, rock: 0, sand: 0, plaza: 0, snow: 0, dry: 0, forest: 0 };
  const verso = (k, f) => { if (f <= 0) return; f = Math.min(1, f); for (const n in w) w[n] *= 1 - f; w[k] += f; };
  const n2 = W.fbm(x * 0.008 + 50, z * 0.008, 2, 77);
  if (n2 > 0.55) verso('dry', (n2 - 0.55) * 3);
  const bosco = W.fbm(x * 0.018, z * 0.018, 3, 31);
  if (bosco > 0.55) verso('forest', Math.min(0.85, (bosco - 0.55) * 3.2));
  // terre morte: terra nuda ed erba secca al posto del prato
  const morta = W.terraMorta(x, z);
  if (morta > 0) { verso('dry', morta * 0.6); verso('dirt', morta * 0.5 * W.fbm(x * 0.09, z * 0.09, 2, 5) * 1.6); }
  if (h < 1.3) verso('sand', W.smoothstep(1.3, 0.2, h) * W.smoothstep(RIVA, 7, acquaVicina(x, z)));
  if (h < -0.5) verso('dirt', W.smoothstep(-0.5, -3, h));
  const pend = Math.hypot(W.heightAt(x + 1, z) - W.heightAt(x - 1, z), W.heightAt(x, z + 1) - W.heightAt(x, z - 1)) / 2;
  if (pend > 0.5) verso('rock', W.smoothstep(0.5, 1.0, pend));
  if (h > 24) verso('rock', W.smoothstep(24, 32, h));
  if (h > 44) verso('snow', W.smoothstep(44, 52, h));
  const rd = W.roadDistance(x, z);
  if (rd < 4.8) verso('dirt', W.smoothstep(4.8, 2.4, rd) * 0.95);
  const dc = Math.hypot(x - W.CENTER.x, z - W.CENTER.z);
  if (dc < 34) verso('plaza', W.smoothstep(34, 26, dc) * 0.9);
  for (const kid of W.KINGDOM_IDS) {
    const v = W.KINGDOMS[kid].village;
    const d = Math.hypot(x - v.x, z - v.z);
    if (d < W.WALL_RADIUS + 1) verso('plaza', W.smoothstep(W.WALL_RADIUS + 1, W.WALL_RADIUS - 5, d) * 0.95);
  }
  // neve e selciato dipinti dai luoghi (shared/luoghi.js: il Borgo dell'Aurora); la roccia ripida resta un po' scoperta
  const pit = W.pitturaLuoghi(x, z, W.fbm(x * 0.05 + 9, z * 0.05, 2, 13));
  if (pit.neve > 0) verso('snow', pit.neve * (1 - 0.45 * W.smoothstep(0.7, 1.3, pend)));
  if (pit.selciato > 0) verso('plaza', pit.selciato * 0.92);
  if (pit.terra > 0) verso('dirt', pit.terra * 0.85);          // terra battuta attorno ai fuochi dei bivacchi
  return w;
}
const pa = new Uint8Array(LATO_P * LATO_P * 4), pb = new Uint8Array(LATO_P * LATO_P * 4);
const b8 = (v) => Math.max(0, Math.min(255, Math.round(v * 255)));
for (let j = 0; j < LATO_P; j++) for (let i = 0; i < LATO_P; i++) {
  const w = pesi(-META + i * PASSO_P, -META + j * PASSO_P), o = (j * LATO_P + i) * 4;
  pa[o] = b8(w.dry); pa[o + 1] = b8(w.forest); pa[o + 2] = b8(w.sand); pa[o + 3] = b8(w.dirt);
  pb[o] = b8(w.rock); pb[o + 1] = b8(w.snow); pb[o + 2] = b8(w.plaza); pb[o + 3] = 255;
}
const testa = Buffer.alloc(20);
testa.write('RDGT', 0, 'ascii');
testa.writeUInt32LE(LATO_H, 4); testa.writeFloatLE(PASSO_H, 8); testa.writeUInt32LE(LATO_P, 12); testa.writeFloatLE(PASSO_P, 16);
fs.writeFileSync(path.join(uscita, 'dati', 'terreno.bin'), Buffer.concat([testa, Buffer.from(altezze.buffer), Buffer.from(pa.buffer), Buffer.from(pb.buffer)]));

// ------------------------------------------------------------------ modelli
const origine = path.join(radice, 'client', 'assets');
const modelli = ['natura.glb', 'animali.glb', 'personaggio.glb', ...fs.readdirSync(path.join(origine, 'modelli')).filter(f => f.endsWith('.glb')).map(f => 'modelli/' + f)];
for (const f of modelli) {
  const dati = await togliDraco(fs.readFileSync(path.join(origine, f)));
  fs.writeFileSync(path.join(uscita, 'modelli', path.basename(f)), dati);
}
fs.copyFileSync(path.join(origine, 'modelli', 'indice.json'), path.join(uscita, 'dati', 'indice.json'));
fs.copyFileSync(path.join(origine, 'modelli', 'schiena.json'), path.join(uscita, 'dati', 'schiena.json'));     // quanto sporgono i capi dietro (capelli lunghi)

const n = Object.values(gioco.vegetazione).reduce((a, l) => a + l.length, 0);
const nm = Object.values(gioco.MAPPE).map(m => `${m.id} ${m.griglia.lato}×${m.griglia.lato} (${Object.values(m.vegetazione).reduce((a, l) => a + l.length, 0)} piante)`).join(', ');
console.log(`Dati per Godot scritti in godot/: ${Object.keys(gioco.SKILLS).length} tecniche, ${n} piante e rocce, terreno ${LATO_H}×${LATO_H}, ${modelli.length} modelli; mappe: ${nm}.`);

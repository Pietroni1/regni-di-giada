// Logica di gioco lato server: entità, combattimento, IA dei mostri, oggetti, PNG.
// Il server è autoritativo su danni, oggetti, esperienza e tael.
import fs from 'fs';
import path from 'path';
import {
  CLASSES, VIE, SKILLS, BUFFS, RESOURCES, ITEMS, MOBS, UPGRADE, SHOPS, NPC_ROLES, WEAPON_TYPES, GUARD_LINES,
  INV_SIZE, QB_SIZE, STACK_MAX, STAT_MAX, EQUIP_SLOTS, MAX_LEVEL, VIA_LEVEL, SKILL_MAX_POINTS, SKILL_MAX, BOOK_CHANCE,
  PTS_MAX, COMBAT, dungeonWalkable, GCD_MS, GCD_MIN_MS, GCD_PIENO_MS, ritmo, CORSA, GIGANTI, MANI_NUDE, DATA_VERSION, MOUNT_SKILLS, HORSE, DUNGEON, AFFIXES, activeAffixes, weeklyAffixes, trialScale, keyChange, RARITIES, RARITY_WEIGHTS, BONUS_STATS, TIER_SCALE, GEM_TYPES, PROVE,
  expToNext, skillVal, upgradedStat, equipSlotOf, SLANCIO, BONUS_RISORSA, SUPREMA, SERIE, dellaVia, radiceDi, ritirata, alPosto, MANO, SETE, ONORI, MERCATO,
} from '../shared/data.js';
import {
  KINGDOMS, KINGDOM_IDS, CENTER, WALL_RADIUS, heightAt, roadDistance, villageFrame, toWorld, VILLAGE_LAYOUT, safeZoneAt, villageSpawn,
  PLAY_LIMIT, mulberry32, DUNGEON_X, inLuogo, LUOGHI, luogoMondo, zoneAt,
} from '../shared/world.js';
import { mappaAt } from '../shared/mappe.js';
import { POSTURA, posturaBase, posturaColpo } from '../shared/postura.js';
import { pulisciAspetto } from '../shared/aspetto.js';
import { installaMappe, MAPPE, arrivoMappa } from './mappe.js';
import { installaBottino } from './bottino.js';
import { installaMissioni } from './missioni.js';
import { installaAltoLivello, radureBoss } from './altolivello.js';
import { installaSociale } from './sociale.js';
import { installaProve } from './prove.js';
import { installaCielo } from './cielo.js';
import { installaLuoghi } from './luoghi.js';
import { installaMischia } from './mischia.js';
import { installaServi } from './servi.js';
import { installaUltimo } from './ultimo.js';
import { installaIncontri } from './incontri.js';
import { installaVie, grosso } from './vie.js';
import { installaUnici } from './unici.js';
import { installaIncursioni } from './incursioni.js';
import { installaGiganti } from './giganti.js';
import { installaMano } from './mano.js';
import { installaAnime, haAnima, scegliAnima, nomeDi, colNome } from './anime.js';
import { installaSegreti } from './segreti.js';
import { installaCofani } from './cofani.js';
import { installaCasata } from './casata.js';
import { installaMercato } from './mercato.js';
import { installaMestieri } from './mestieri.js';
import { installaGuardaroba } from './guardaroba.js';
import { installaFinale } from './finale.js';
import { livPremioProva } from '../shared/cofani.js';
import { installaProvaTutto } from './provatutto.js';

const VIEW = 105;
const SEP_BRANCHI = 22;          // metri minimi fra due branchi
const RAGGIO_BRANCO = 10;        // metri entro cui i compagni accorrono se ne colpisci uno
const RAGGIO_DISPERSIONE = 3.4;  // raggio entro cui compaiono i mostri di un branco
const RIENTRO_MS = 5 * 60000;    // chi si disconnette ritrova gruppo e Prova se rientra entro 5 minuti
const CODA_LANCIO_MS = 400;      // la tecnica premuta mentre finisce un lancio aspetta qui, e parte nell'istante in cui il lancio è finito
const SCORTA_PASSI_S = 4;
const ANTICIPO_MS = 300;         // un attacco normale può arrivare un po' prima del suo momento (linea ballerina, Rapidità appena finita)
const ACCOSTA = 0.8;             // fin dove si fa sotto chi combatte da vicino: quattro quinti della sua portata. Fermo al limite, la lancia che ha in mano restava corta di mezzo metro (note/gesti.md)
const ACCOSTA_MS = 500;          // quanto può tardare un colpo per questo
const DOPO_COLPO = 1300;         // dopo un colpo i piedi restano piantati finché il gesto non è finito
const RIPARO_MS = 6000;          // chi entra nel mondo fra i mostri: per questo tempo non lo notano (o finché non colpisce lui)
const NOW = () => Date.now();
const rand = (a, b) => a + Math.random() * (b - a);
const randi = (a, b) => Math.floor(a + Math.random() * (b - a + 1));
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const r1 = v => Math.round(v * 10) / 10;
const r2 = v => Math.round(v * 100) / 100;
const pulita = (v, n) => v.replace(/[\u0000-\u001f]/g, ' ').slice(0, n).trim();

function expMod(plvl, mlvl) {
  const d = mlvl - plvl;
  if (d >= 0) return Math.min(1.25, 1 + d * 0.05);
  if (d >= -4) return 1;
  return Math.max(0.1, 1 + (d + 4) * 0.15);
}

// ------------------------------------------------------------------ oggetti con rarità e bonus

export function rollRarity(source) {
  const w = RARITY_WEIGHTS[source] || RARITY_WEIGHTS.mob;
  let r = Math.random() * w.reduce((a, b) => a + b, 0);
  for (let i = 0; i < w.length; i++) { if ((r -= w[i]) <= 0) return i; }
  return 0;
}

function rollValue(stat, tier) {
  const b = BONUS_STATS[stat], s = TIER_SCALE[tier] || 1;
  const q = Math.pow(Math.random(), 1.6); // i valori alti sono più rari
  const v = (b.range[0] + (b.range[1] - b.range[0]) * q) * s;
  return b.flat ? Math.max(1, Math.round(v)) : Math.max(0.1, Math.round(v * 10) / 10);
}

function rollBonuses(slot, tier, count, exclude) {
  const pool = Object.keys(BONUS_STATS).filter(k => BONUS_STATS[k].slots.includes(slot) && !exclude.includes(k));
  for (let i = pool.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [pool[i], pool[j]] = [pool[j], pool[i]]; }
  return pool.slice(0, Math.max(0, count)).map(k => [k, rollValue(k, tier)]);
}

// `via`: la Via di chi l'ha guadagnato, perché l'anima di un'arma leggendaria gli parli (server/anime.js)
export function makeEquip(id, r = 0, up = 0, via = null) {
  const it = ITEMS[id];
  r = Math.max(0, Math.min(4, r | 0));
  return { id, n: 1, up, r, b: rollBonuses(equipSlotOf(it), it.tier || 1, RARITIES[r].bonuses, []), s: Array(RARITIES[r].sockets).fill(null), fs: 0, ...(haAnima(it, r) ? { an: scegliAnima(it.wt, via) } : {}) };
}

function normalizeEquip(s) {
  if (!s) return s;
  if (s.r === undefined) s.r = 0;
  if (!s.b) s.b = [];
  if (!s.s) s.s = [];
  if (!s.fs) s.fs = 0;
  return s;
}

// La desinenza giusta per un personaggio (giocatore, voce salvata) o per un mostro (`fem: true` nei suoi dati): «entrat${oa(p)}».
export const oa = (x) => ((x.ch || x).sex === 'f' || x.fem ? 'a' : 'o');

// Il corredo di chi nasce «vale poco» (`nv`) come un pezzo comprato: sennò un personaggio creato, smontato ed eliminato era ferro gratis, quanto se ne voleva.
const corredo = (id) => ({ ...makeEquip(id), nv: 1 });
export function newCharacter(name, cls, kingdom, sex = 'm', aspetto = null) {
  const c = CLASSES[cls];
  const sp = villageSpawn(kingdom);
  const inv = Array(INV_SIZE).fill(null);
  const ch = {
    name, cls, kingdom, sex: sex === 'f' ? 'f' : 'm', lvl: 1, exp: 0, statPts: 0, skillPts: 0,
    stats: { ...c.start }, via: null, skills: {}, v: DATA_VERSION, passi: 0,          // passi: i primi passi già fatti (godot/script/primi_passi.gd), uno per bit
    inv, equip: { weapon: corredo(c.startWeapon), head: null, body: corredo('tunica_canapa'), feet: corredo('sandali') },
    tael: 300, x: sp.x, z: sp.z, hp: -1, mp: -1, qb: Array(QB_SIZE).fill(null), created: Date.now(),
  };
  // volto, capelli, carnagione e segni scelti alla creazione (shared/aspetto.js); senza, quelli della classe
  const asp = pulisciAspetto(aspetto, ch.sex);
  if (asp) ch.asp = asp;
  let i = 0;
  for (const id of c.extraItems) inv[i++] = corredo(id);
  inv[i++] = { id: 'ginseng_p', n: 10, up: 0 };
  inv[i++] = { id: 'loto_p', n: 6, up: 0 };
  inv[i++] = { id: 'pergamena_ritorno', n: 1, up: 0 };
  defaultQuickbar(ch);
  return ch;
}

function defaultQuickbar(ch) {
  const c = CLASSES[ch.cls];
  ch.qb = Array(QB_SIZE).fill(null);
  c.baseSkills.forEach((s, i) => { if (SKILLS[s] && SKILLS[s].lvl <= ch.lvl) ch.qb[i] = { k: 's', id: s }; });
  ch.qb[QB_SIZE - 2] = { k: 'i', id: 'ginseng_p' };
  ch.qb[QB_SIZE - 1] = { k: 'i', id: c.res === 'mana' ? 'loto_p' : 'pergamena_ritorno' };
}

// Tecniche tolte o cambiate di classe senza cambiare DATA_VERSION (es. Occhio del Falco → Ala di Vento): si
// restituiscono i punti spesi (fino al livello 10; i tomi oltre il 10 sono persi) e si toglie il tasto dalla barra.
function pulisciTecniche(ch) {
  // il livello è del posto (shared/data.js, radiceDi): chi aveva speso punti in due tecniche dello stesso posto tiene il più alto e riprende gli altri
  for (const sid of Object.keys(ch.skills || {})) {
    const r = radiceDi(sid), l = ch.skills[sid];
    if (r === sid) continue;
    delete ch.skills[sid];
    if (ch.skills[r]) ch.skillPts = (ch.skillPts || 0) + Math.max(0, Math.min(l, ch.skills[r], SKILL_MAX_POINTS) - 1);
    ch.skills[r] = Math.max(ch.skills[r] || 0, l);
  }
  for (const sid of Object.keys(ch.skills || {})) {
    if (SKILLS[sid] && SKILLS[sid].cls === ch.cls) continue;
    ch.skillPts = (ch.skillPts || 0) + Math.max(0, Math.min(ch.skills[sid], SKILL_MAX_POINTS) - 1);
    delete ch.skills[sid];
  }
  if (Array.isArray(ch.qb)) ch.qb = ch.qb.map(q => (q && q.k === 's' ? (SKILLS[ritirata(q.id)] && !SKILLS[ritirata(q.id)].mount ? { ...q, id: ritirata(q.id) } : null) : q));
}

// Adegua i personaggi creati con versioni precedenti dei dati.
function migrate(ch) {
  if (ch.horse === undefined) ch.horse = null;
  pulisciTecniche(ch);
  if (ch.v === DATA_VERSION) return;
  ch.skills = {};
  ch.skillPts = Math.max(0, ch.lvl - 1);
  if (ch.via && (!VIE[ch.via] || VIE[ch.via].cls !== ch.cls)) ch.via = null;
  defaultQuickbar(ch);
  ch.v = DATA_VERSION;
}

// Gli ultimi passi del giro del mondo, dopo giocatori, mostri, Prove, mappe e nascite, nell'ordine di sempre (ognuno nel suo modulo): `tick` li chiama uno per uno, ognuno nel suo `try`.
const PASSI_DEL_GIRO = ['tickBranchi', 'tickMissioni', 'tickPericoli', 'tickAltoLivello', 'tickCasata', 'tickMercato', 'tickMestieri', 'tickGuardaroba', 'tickCielo', 'tickLuoghi', 'tickSociale', 'tickUltimo', 'tickIncontri'];

export class World {
  constructor(db, cfg, saveConfig) {
    this.db = db;
    this.cfg = cfg;
    this.saveConfig = saveConfig || (() => {});
    this.ents = new Map();
    this.players = new Set();
    this.spawners = [];
    this.nextId = 1;
    this.parties = new Map();
    this.assenti = new Map();   // id del personaggio → { party, inst, until }: disconnessi che possono rientrare
    this.sospese = new Map();   // id del personaggio → { cds, supAt }: ricariche lasciate a metà uscendo dal mondo
    this.instances = new Map();
    this.incontri = new Map();   // le missioni in cui succede qualcosa: server/incontri.js
    this.instSlots = [];
    this.nextInst = 1;
    this.nextParty = 1;
    this.regenAcc = 0;
    this.initNpcs();
    this.initSpawns();
    this.initLuoghi();   // fuochi, altare, bracieri e mostri dei luoghi del mondo aperto (server/luoghi.js)
    this.initMappe();   // mappe da esperienza e arena (server/mappe.js)
    this.initAltoLivello();   // boss del mondo, stagioni dell'arena, imprese (server/altolivello.js)
    this.initCielo();   // ora del giorno e tempo per zona (server/cielo.js)
    this.creaBanchi();   // il mercato: sei banchi per villaggio, i forestieri del giorno (server/mercato.js)
  }

  start() {
    let last = NOW();
    setInterval(() => {
      const t = NOW();
      const dt = Math.min(0.25, Math.max(0, (t - last) / 1000));          // mai negativo: se l'orologio del computer torna indietro le risorse andavano sotto zero
      last = t;
      try { this.tick(dt, t); } catch (e) { console.error('Errore nel tick:', e); }
    }, 50);
    setInterval(() => { try { this.netTick(); } catch (e) { console.error('Errore di rete:', e); } }, 100);
  }

  // ------------------------------------------------------------ entità
  add(e) { e.id = this.nextId++; e.ver = 1; e.vis = 1; this.ents.set(e.id, e); return e; }
  remove(e) { this.ents.delete(e.id); }
  touch(e) { e.ver++; }
  radiusOf(e) {
    if (e.kind === 'mob' && e.d.raggio) return e.d.raggio;          // i colossi delle incursioni
    if (e.kind === 'mob') return 0.6 * (e.d.scale || 1) * (e.d.stone ? 2.2 : 1);
    return 0.5;
  }

  initNpcs() {
    for (const kid of KINGDOM_IDS) {
      const f = villageFrame(kid);
      for (const n of VILLAGE_LAYOUT.npcs) {
        const p = toWorld(f, n.x, n.z);
        this.add({ kind: 'npc', role: n.role, kingdom: kid, name: NPC_ROLES[n.role].name, x: p.x, z: p.z, r: f.a + (n.face || 0) });
      }
      for (const [lx, lz] of VILLAGE_LAYOUT.dummies) {
        const p = toWorld(f, lx, lz);
        const m = this.spawnMob('fantoccio', p.x, p.z, null, false);
        m.r = f.a + Math.PI;
      }
    }
    // i personaggi dei luoghi del mondo aperto (shared/luoghi.js): l'erborista del Borgo dell'Aurora
    for (const l of LUOGHI) {
      for (const n of l.png || []) {
        const p = luogoMondo(l, n.x, n.z);
        this.add({ kind: 'npc', role: n.role, kingdom: '', name: n.nome || NPC_ROLES[n.role].name, x: p.x, z: p.z, r: l.rot + (n.face || 0) });
      }
    }
  }

  // ------------------------------------------------------------ branchi (farming nel mondo aperto)
  // Il mondo aperto è fatto di BRANCHI: gruppi di 4-7 mostri della stessa famiglia a pochi metri l'uno dall'altro, con i
  // branchi distanziati (almeno SEP_BRANCHI metri), pensati per i colpi ad area e la Risonanza (3 o più nemici colpiti).
  //  · aggro di branco: se uno viene colpito (o ti nota), i compagni entro RAGGIO_BRANCO metri da lui ti attaccano;
  //  · rinascita: quando TUTTO il branco è a terra rinasce insieme dopo `respawn` secondi; i superstiti che restano
  //    soli non bloccano i morti, che tornano comunque dopo tre volte quel tempo;
  //  · accanto ai branchi ci sono solitari più forti (élite, vita base ≥ 1000: hanno la Postura) con rinascita singola.
  initSpawns() {
    const rng = mulberry32(20261113);
    const radura = (x, z) => Math.hypot(x + 228, z + 228) < 50 || radureBoss(x, z) || inLuogo(x, z, 'quiete');   // la radura di `npm run sim` (/tp -228 -228) e le arene dei boss restano libere
    const validPos = (x, z) => {
      if (Math.abs(x) > 245 || Math.abs(z) > 245) return false;
      if (heightAt(x, z) < 0.6 || radura(x, z)) return false;
      for (const kid of KINGDOM_IDS) {
        const v = KINGDOMS[kid].village;
        if (Math.hypot(x - v.x, z - v.z) < 58) return false;       // niente branchi alle porte dei villaggi
      }
      if (Math.hypot(x - CENTER.x, z - CENTER.z) < 32) return false;
      return true;
    };
    const lontano = (x, z, sep) => this.spawners.every(sp => Math.hypot(sp.x - x, sp.z - z) >= sep);
    const pick = (table) => {
      const tot = table.reduce((a, t) => a + t.peso, 0);
      let r = rng() * tot;
      for (const t of table) { if ((r -= t.peso) <= 0) return t; }
      return table[0];
    };
    // composizione: { peso, tipi: [[tipo, min, max], ...] }  →  elenco dei tipi dei singoli mostri
    const membri = (comp) => {
      const out = [];
      for (const [ty, mn, mx] of comp.tipi) { const n = mn + Math.floor(rng() * (mx - mn + 1)); for (let i = 0; i < n; i++) out.push(ty); }
      return out;
    };
    // `n` spawner nell'anello [rmin, rmax] attorno a (cx, cz); sep = distanza minima dagli altri
    const semina = (cx, cz, rmin, rmax, n, tabella, sep, filtro) => {
      let fatti = 0, prove = 0;
      while (fatti < n && prove++ < 800) {
        const a = rng() * Math.PI * 2, r = rmin + rng() * (rmax - rmin);
        const x = cx + Math.cos(a) * r, z = cz + Math.sin(a) * r;
        if (!validPos(x, z) || (filtro && !filtro(x, z)) || !lontano(x, z, sep)) continue;
        const comp = pick(tabella), elenco = membri(comp);
        if (comp.solo) this.addSpawner(elenco[0], x, z, 1);
        else this.addBranco(elenco, x, z);
        fatti++;
      }
    };
    const lontanoDalCentro = (x, z) => Math.hypot(x - CENTER.x, z - CENTER.z) > 95;
    const B = SEP_BRANCHI;
    for (const kid of KINGDOM_IDS) {
      const v = KINGDOMS[kid].village;
      // intorno al villaggio: lupi, cinghiali, il branco dei lupi giovani; élite: il Lupo Anziano
      semina(v.x, v.z, 62, 118, 16, [
        { peso: 3, tipi: [['lupo', 5, 7]] },
        { peso: 3, tipi: [['cinghiale', 4, 6]] },
        { peso: 2, tipi: [['lupo_branco', 6, 7]] },
      ], B, null);
      semina(v.x, v.z, 66, 118, 3, [{ peso: 1, solo: true, tipi: [['lupo_anziano', 1, 1]] }], 16, null);
      semina(v.x, v.z, 70, 118, 2, [{ peso: 1, solo: true, tipi: [['lupo_alfa', 1, 1]] }], 16, null);
      this.primaIDeboli(kid);
      // più lontano: banditi (con qualche arciere), predoni, scimmie; élite: l'orso nero
      semina(v.x, v.z, 122, 175, 18, [
        { peso: 3, tipi: [['bandito', 3, 5], ['arciere_bandito', 1, 2]] },
        { peso: 2, tipi: [['predone', 5, 7]] },
        { peso: 2, tipi: [['scimmia', 4, 6]] },
      ], B, lontanoDalCentro);
      semina(v.x, v.z, 125, 175, 3, [{ peso: 1, solo: true, tipi: [['orso_nero', 1, 1]] }], 16, lontanoDalCentro);
      // ancora più in là, nelle gole: i razziatori (livello 15), per chi è fra il 14 e il 18
      semina(v.x, v.z, 142, 182, 4, [{ peso: 1, tipi: [['razziatore_gola', 4, 6]] }], B, lontanoDalCentro);
      semina(v.x, v.z, 80, 160, 2, [{ peso: 1, solo: true, tipi: [['obelisco_minore', 1, 1]] }], 24, lontanoDalCentro);
    }
    // Altopiano delle Spade Spezzate: soldati di terracotta in branco, spiriti a piccoli gruppi, élite solitarie
    // Altopiano: al centro, attorno al Generale, la sua guardia di lancieri di bronzo (livello 24); più fuori i soldati
    semina(CENTER.x, CENTER.z, 36, 60, 5, [{ peso: 1, tipi: [['lanciere_bronzo', 4, 6]] }], B, null);
    semina(CENTER.x, CENTER.z, 52, 92, 10, [{ peso: 1, tipi: [['soldato_terracotta', 5, 7]] }], B, null);
    semina(CENTER.x, CENTER.z, 40, 92, 3, [{ peso: 1, tipi: [['spirito_lanterna', 3, 4]] }], B, null);
    semina(CENTER.x, CENTER.z, 42, 90, 4, [{ peso: 1, solo: true, tipi: [['terracotta', 1, 1]] }], 16, null);
    semina(CENTER.x, CENTER.z, 42, 90, 3, [{ peso: 1, solo: true, tipi: [['tigre_spettrale', 1, 1]] }], 16, null);
    semina(CENTER.x, CENTER.z, 45, 88, 3, [{ peso: 1, solo: true, tipi: [['obelisco_abisso', 1, 1]] }], 24, null);
    this.addSpawner('generale', CENTER.x, CENTER.z, 1);
    // le Armi dei Caduti (in coda: i branchi di prima restano dove sono): lame e lance erranti fra le spade spezzate,
    // e gli Stendardi (élite) attorno a cui si raccolgono
    semina(CENTER.x, CENTER.z, 46, 93, 3, [{ peso: 1, tipi: [['lama_errante', 4, 5], ['lancia_errante', 1, 2]] }], B - 3, null);
    semina(CENTER.x, CENTER.z, 44, 90, 2, [{ peso: 1, solo: true, tipi: [['stendardo_caduti', 1, 1]] }], 15, null);
    // i Vegliardi delle Nevi (élite, sempre in coda): sulla neve attorno al Borgo dell'Aurora, fuori dalla sua quiete
    const borgo = LUOGHI.find(l => l.id === 'borgo');
    if (borgo) semina(borgo.x, borgo.z, 61, 73, 2, [{ peso: 1, solo: true, tipi: [['vegliardo_nevi', 1, 1]] }], 22, null);
    // lungo le strade, finché si vede il villaggio, nessuno attacca per primo: chi comincia può camminarci e guardarsi attorno
    for (const sp of this.spawners) sp.quieto = roadDistance(sp.x, sp.z) < 16 && KINGDOM_IDS.some(kid => Math.hypot(sp.x - KINGDOMS[kid].village.x, sp.z - KINGDOMS[kid].village.z) < 138);
  }

  // Attorno a un villaggio i posti dei branchi li sceglie il caso; chi ci sta no: i più deboli vicino alle porte, i più forti lontano. Si scambiano i posti fra i branchi
  // già seminati (nessuno nasce e nessuno si sposta altrove: il caso delle semine dopo resta quello di prima).
  primaIDeboli(kid) {
    const f = villageFrame(kid), porte = VILLAGE_LAYOUT.gates.map(g => toWorld(f, Math.sin(g) * WALL_RADIUS, Math.cos(g) * WALL_RADIUS));
    const suoi = this.spawners.filter(sp => sp.branco && Math.hypot(sp.x - f.x, sp.z - f.z) < 120);
    const posti = suoi.map(sp => ({ x: sp.x, z: sp.z, d: Math.min(...porte.map(p => Math.hypot(sp.x - p.x, sp.z - p.z))) })).sort((a, b) => a.d - b.d);
    suoi.map((sp, i) => ({ sp, i, lvl: Math.max(...sp.slots.map(t => MOBS[t].lvl)) })).sort((a, b) => a.lvl - b.lvl || a.i - b.i).forEach(({ sp }, i) => {
      const dx = posti[i].x - sp.x, dz = posti[i].z - sp.z;
      sp.x += dx; sp.z += dz;
      for (const m of sp.membri) { m.x += dx; m.z += dz; m.spawn.x += dx; m.spawn.z += dz; }
    });
  }

  // Un branco: `slots` è l'elenco dei tipi dei suoi mostri.
  addBranco(slots, x, z) {
    const respawn = Math.max(...slots.map(ty => MOBS[ty].respawn));
    const sp = { type: slots[0], slots, x, z, count: slots.length, radius: RAGGIO_DISPERSIONE, pending: [], branco: true, membri: new Set(), rinasce: [], respawn };
    this.spawners.push(sp);
    for (const ty of slots) this.spawnFromSpawner(sp, ty);
    return sp;
  }

  addSpawner(type, x, z, count, radius = 6) {
    const sp = { type, x, z, count, radius, pending: [] };
    this.spawners.push(sp);
    for (let i = 0; i < count; i++) this.spawnFromSpawner(sp);
  }

  spawnFromSpawner(sp, tipo = sp.type) {
    let x = sp.x, z = sp.z;
    if (!MOBS[tipo].stone && !MOBS[tipo].boss) {
      for (let i = 0; i < 6; i++) {
        const a = Math.random() * Math.PI * 2, r = Math.sqrt(Math.random()) * sp.radius;
        const nx = sp.x + Math.cos(a) * r, nz = sp.z + Math.sin(a) * r;
        if (heightAt(nx, nz) > 0.3) { x = nx; z = nz; break; }
      }
    }
    const m = this.spawnMob(tipo, x, z, sp, false);
    if (sp.branco) { m.vaga = 2.5; sp.membri.add(m); }
    if (MOBS[tipo].boss) this.broadcast({ t: 'notice', m: `${m.name} è apparso sull'Altopiano delle Spade Spezzate!` });
    return m;
  }

  // Un mostro dello spawner è morto: programma la rinascita (singola, o di tutto il branco insieme).
  programmaRinascita(m) {
    const sp = m.spawner, t = NOW();
    if (!sp.branco) { sp.pending.push(t + m.d.respawn * 1000 * rand(0.9, 1.15)); return; }
    sp.membri.delete(m);
    if (sp.membri.size === 0) {
      const quando = t + sp.respawn * 1000 * rand(0.9, 1.15);
      sp.rinasce = sp.slots.map(ty => ({ t: quando, ty }));
    } else sp.rinasce.push({ t: t + m.d.respawn * 3000, ty: m.type });
  }

  tickBranchi(t) {
    for (const sp of this.spawners) {
      if (!sp.branco || !sp.rinasce.length) continue;
      for (let i = sp.rinasce.length - 1; i >= 0; i--) {
        if (sp.rinasce[i].t <= t) { const { ty } = sp.rinasce[i]; sp.rinasce.splice(i, 1); this.spawnFromSpawner(sp, ty); }
      }
    }
  }

  // Aggro di branco: chi colpisce (o viene notato da) un mostro chiama i compagni del suo branco vicini a lui.
  chiamaBranco(m, p) {
    if (m.inst) return this.chiamaBrancoProva(m, p);   // branchi delle Prove (server/prove.js)
    const sp = m.spawner;
    if (!sp || !sp.branco || !p || p.kind !== 'player') return;
    for (const q of sp.membri) {
      if (q === m || q.hp <= 0 || q.target || q.state === 'return' || q.chiamato) continue;
      if (dist(q, m) > RAGGIO_BRANCO) continue;
      q.chiamato = true;
      q.aggro.set(p.id, 1);
      q.target = p.id;
    }
  }

  spawnMob(type, x, z, spawner, temp) {
    const d = MOBS[type];
    const pb = posturaBase(d);
    return this.add({
      postBase: pb, postMax: pb, post: pb, squil: false, squilUntil: 0, postBackAt: 0, postHitAt: 0, squilN: 0,
      kind: 'mob', type, d, name: d.name, lvl: d.lvl, x, z, r: Math.random() * Math.PI * 2,
      hp: d.hp, maxHp: d.hp, atk: d.atk, def: d.def, spawn: { x, z }, spawner, temp,
      state: 'idle', target: null, aggro: new Map(), nextAttack: 0, wanderAt: NOW() + rand(1000, 8000), dest: null,
      stunUntil: 0, slowUntil: 0, dots: [], debuffs: [], waveIdx: 0, removeAt: 0, lastActive: NOW(),
    });
  }

  // solo: il bottino è soltanto di owner, non del suo gruppo (oggetti delle missioni «raccogli»)
  spawnDrop(id, n, x, z, owner, source = 'mob', solo = false) {
    const it = ITEMS[id];
    if (it.stack) return this.dropInstance({ id, n, up: 0 }, x, z, owner, solo);
    for (let i = 0; i < n; i++) this.dropInstance(makeEquip(id, rollRarity(source)), x, z, owner, solo);
  }

  dropInstance(inst, x, z, owner, solo = false) {
    const op = owner ? this.ents.get(owner) : null;
    return this.add({
      kind: 'drop', item: inst, x: x + rand(-1.8, 1.8), z: z + rand(-1.8, 1.8),
      owner: owner || 0, ownerParty: (!solo && op && op.party) || 0, ownerUntil: NOW() + (solo ? 60000 : 20000), expire: NOW() + 120000,
    });
  }

  // extraDrops (bottino per classe e livello) è in server/bottino.js

  // ------------------------------------------------------------ giocatori
  addPlayer(sess, ch) {
    migrate(ch);
    for (const s of [...ch.inv, ...Object.values(ch.equip)]) if (s && equipSlotOf(ITEMS[s.id])) normalizeEquip(s);
    const p = {
      kind: 'player', sess, ch, name: ch.name, cls: ch.cls, kingdom: ch.kingdom, lvl: ch.lvl,
      x: ch.x, z: ch.z, r: 0, hp: ch.hp, buffs: [], hots: [], dots: [], debuffs: [], cds: {},
      rtype: CLASSES[ch.cls].res, res: 0, rmax: 100, pts: 0, gcdUntil: 0, casting: null, chainIdx: 0, chainAt: 0,
      shield: 0, shieldUntil: 0, dmgPct: 0, haste: 0, mounted: false, mountUntil: 0, slancio: 0, slancioResto: 0, slancioUntil: 0, sup: 0, waves: [], scie: [], servi: null, terra: [], lacci: [], ultimoColpito: 0, scoppi: [], lumi: [], lampoConta: 0, presi: 0, maturoOra: 0, acceso: {},
      serie: 0, serieUntil: 0,
      nextAttack: 0, dead: false, known: new Map(), knownVis: new Map(), stunUntil: 0, slowUntil: 0,
      lastMoveAt: NOW(), strada: 6, arrivi: 0, arrivoDa: 0, lastCombat: 0, selfDirty: true, invDirty: true, resDirty: false, gm: !!sess.gm, online: true,
      riparoFino: NOW() + RIPARO_MS,
    };
    this.add(p);
    this.players.add(p);
    this.destaAnima(p);            // un'arma leggendaria di prima che ci fossero le anime, o con un'anima di una classe che non c'è più (server/anime.js)
    this.recalc(p);
    this.autoQuickbar(p, false);   // chi ha già una Via trova subito il suo finale nella barra
    const R = RESOURCES[p.rtype];
    p.res = p.rtype === 'mana' ? (ch.mp >= 0 ? Math.min(ch.mp, p.rmax) : p.rmax) : Math.round(R.start * p.rmax);
    if (!Number.isFinite(p.x) || !Number.isFinite(p.z) || p.hp === 0 || (p.x > DUNGEON_X && !this.rientraInMappa(p))) {
      const sp = villageSpawn(p.kingdom); p.x = sp.x; p.z = sp.z; p.hp = p.maxHp;
    }
    if (p.hp < 0 || p.hp > p.maxHp) p.hp = p.maxHp;
    this.send(p, {
      t: 'enter', id: p.id, name: p.name, cls: p.cls, kd: p.kingdom, sx: ch.sex === 'f' ? 'f' : 'm', asp: ch.asp || null, gm: p.gm ? 1 : 0, x: r1(p.x), z: r1(p.z),
      pvp: this.cfg.pvp ? 1 : 0, pvpMin: this.cfg.pvpMinLevel, ...(ch.passi !== undefined ? { pas: ch.passi } : {}), sp: this.specieDi(p), n: p.arrivi,
    });
    this.broadcast({ t: 'sys', m: `${p.name} (${KINGDOMS[p.kingdom].short}) è entrat${oa(p)} nel mondo.` });
    this.ultimoEntra(p);     // il limite del 65 (server/ultimo.js)
    this.missioniEntra(p);   // missioni (server/missioni.js): stato, incarichi del giorno, segni sui PNG
    this.altoLivelloEntra(p);   // boss del mondo, titoli, imprese (server/altolivello.js)
    this.cofaniEntra(p);        // i sigilli della settimana, e i cofani da aprire (server/cofani.js)
    this.riprendiRicariche(p);
    this.rientra(p);         // disconnesso da poco: torna nel gruppo e nella Prova
    this.socialeEntra(p);    // pegno di scambi interrotti, amici (server/sociale.js)
    this.mestieriEntra(p);   // mestieri, e decotti e talismani non ancora finiti (server/mestieri.js)
    this.guardaEntra(p);     // l'aspetto scelto, e quello che l'account ha trovato (server/guardaroba.js)
    this.mercatoEntra(p);    // tael e cose che aspettano al mercato (server/mercato.js)
    this.casataEntra(p);     // la propria casata, e gli stendardi di quelle dei tre regni (server/casata.js)
    this.cieloEntra(p);      // che ora è e che tempo fa (server/cielo.js)
    this.luoghiEntra(p);     // favori dei luoghi non ancora scaduti (server/luoghi.js)
    return p;
  }

  removePlayer(p) {
    this.incontriEsce(p);
    // chi si disconnette può rientrare entro RIENTRO_MS nel suo gruppo e nella Prova in corso (rientra, in addPlayer)
    const assente = { party: p.party || 0, inst: p.inst || 0, until: NOW() + RIENTRO_MS };
    this.leaveTrial(p, true, true);
    this.leaveParty(p, true, true);
    if (assente.party || assente.inst) this.assenti.set(p.ch.id, assente);
    this.sospendiRicariche(p);
    p.online = false;
    this.saveChar(p);
    p.ch.ult = Date.now();   // ultima volta in gioco: la schermata di scelta propone lui
    this.remove(p);
    this.players.delete(p);
    this.broadcast({ t: 'sys', m: `${p.name} ha lasciato il mondo.` });
    this.socialeEsci(p);   // scambio aperto annullato, amici avvisati (server/sociale.js)
    this.casataEsce(p);    // server/casata.js
    // lo stesso personaggio è già rientrato da un'altra sessione (la vecchia si chiude dopo): torna subito al suo posto
    const altro = [...this.players].find(q => q.ch.id === p.ch.id);
    if (altro) this.rientra(altro);
  }

  // Le ricariche non ripartono da zero uscendo e rientrando (il Risveglio ne ha 60 s): restano dove sono, a mondo acceso.
  sospendiRicariche(p) {
    const t = NOW();
    for (const [id, s] of this.sospese) if (Math.max(s.supAt, ...Object.values(s.cds)) <= t) this.sospese.delete(id);
    const cds = Object.fromEntries(Object.entries(p.cds).filter(([, fine]) => fine > t + 1000));
    if (Object.keys(cds).length || (p.supAt || 0) > t + 1000) this.sospese.set(p.ch.id, { cds, supAt: p.supAt || 0 });
    else this.sospese.delete(p.ch.id);
  }

  riprendiRicariche(p) {
    const s = this.sospese.get(p.ch.id), t = NOW();
    if (!s) return;
    this.sospese.delete(p.ch.id);
    p.supAt = s.supAt;
    for (const [id, fine] of Object.entries(s.cds)) {
      if (fine <= t || !SKILLS[id]) continue;
      p.cds[id] = fine;
      this.send(p, { t: 'cd', s: id, ms: fine - t, tot: this.tecnicaDi(p, id).cd * 1000, rid: 1 });
    }
  }

  // Prima di eliminare un personaggio: che cosa sparirebbe con lui senza che la finestra di conferma lo dica (lì c'è scritto «equipaggiamento, borsa e missioni»).
  // Finché c'è qualcosa, non lo si elimina, e si dice che cosa fare prima. Torna '' se si può.
  nonSiElimina(ch) {
    return this.mercatoTrattiene(ch) || this.casataTrattiene(ch) || '';
  }

  // Un personaggio eliminato: nessuno lo aspetta più, né nel gruppo né nella Prova (chi poi ne riusa il nome è un altro).
  // Si chiama PRIMA di toglierlo dall'archivio (server/index.js): così il salvataggio che segue lo scrive già senza le sue cose.
  dimentica(ch) {
    this.casataDimentica(ch);
    this.mercatoDimentica(ch);
    this.arenaDimentica(ch);          // classifica, premio e titoli della settimana vanno per nome: chi rifà un personaggio con lo stesso nome non li eredita
    this.alboDimentica(ch);
    this.assenti.delete(ch.id);
    this.sospese.delete(ch.id);
    for (const party of [...this.parties.values()]) {
      if (!party.assenti || !party.assenti.delete(ch.id)) continue;
      party.last = '';
      this.controllaAssenti(party);
    }
  }

  // Rientro dopo una disconnessione: di nuovo nel gruppo (se esiste ancora e ha posto) e nella Prova non ancora finita.
  rientra(p) {
    const chi = p.ch.id, a = this.assenti.get(chi);
    if (!a) return;
    this.assenti.delete(chi);
    const party = a.party ? this.parties.get(a.party) : null;
    if (party && party.assenti) party.assenti.delete(chi);
    if (NOW() > a.until) return;
    if (party && !p.party && party.members.length < 5) {
      party.members.push(p.id);
      p.party = party.id;
      party.last = '';
      this.partySys(party, `${p.name} è tornat${oa(p)} nel gruppo.`);
    }
    const inst = a.inst ? this.instances.get(a.inst) : null;
    if (inst && !inst.done && !p.inst) {
      inst.members.add(p.id);
      p.inst = inst.id;
      if (inst.ownerCh === p.ch.id) inst.owner = p.id;
      if (p.mounted) { p.mounted = false; this.recalc(p); p.vis++; }
      p.known.clear(); p.knownVis.clear();
      const rit = this.puntoRinascita(inst);
      this.teleport(p, rit.x, rit.z);
      this.send(p, { t: 'dg_start', ox: inst.ox, oz: inst.oz, kl: inst.kl, affixes: inst.affixes, dg: inst.dg.id, pianta: this.statoPianta(inst) });
      this.sendTrialState(inst);
    }
  }

  saveChar(p) {
    const ch = p.ch;
    ch.lvl = p.lvl; ch.x = r1(p.x); ch.z = r1(p.z);
    ch.hp = p.dead ? 0 : Math.round(p.hp); ch.mp = p.rtype === 'mana' ? Math.round(p.res) : -1;
  }
  saveAll() { for (const p of this.players) this.saveChar(p); }

  buffTotals(p) {
    const out = {};
    for (const b of p.buffs) for (const k in b.stats) out[k] = (out[k] || 0) + b.stats[k];
    return out;
  }

  // Livello effettivo di un'abilità per il giocatore (0 = non disponibile).
  lvlOf(p, sid) {
    const sk = SKILLS[sid];
    // tecniche a cavallo: quelle della propria classe, in sella, col destriero al livello richiesto (livello = quello del destriero)
    if (sk && sk.mount) return p.mounted && sk.cls === p.cls && p.ch.horse && p.ch.horse.lvl >= sk.hlvl ? Math.min(SKILL_MAX, p.ch.horse.lvl) : 0;
    if (!sk || sk.cls !== p.cls || p.lvl < sk.lvl) return 0;
    if (!dellaVia(sk, p.ch.via)) return 0;                   // il corredo di base lascia il posto a quello della Via
    return Math.max(1, p.ch.skills[radiceDi(sid)] || 0);
  }

  // I livelli per il client: quello di un posto vale per tutte le tecniche che ci stanno, di qualunque Via.
  livelli(p) {
    const out = { ...p.ch.skills };
    for (const [id, sk] of Object.entries(SKILLS)) if (sk.posto && sk.cls === p.cls) { const l = p.ch.skills[radiceDi(id)]; if (l) out[id] = l; }
    return out;
  }

  // Una tecnica nel tempo globale: ogni quanto può partire (`ms`) e quanto pesa (`ritmo` in shared/data.js). Quelle con un
  // tempo di lancio (`lancio`, in secondi) seguono la stessa regola: il lancio non finisce mai prima del tempo globale.
  ritmoTecnica(p, lancio = 0) {
    const base = Math.max(GCD_MS, lancio * 1000);
    return ritmo(base, (this.inCorsa(p) && CORSA[p.cls].gcdMin) || GCD_MIN_MS, base, Math.min(1 + p.haste / 100, base / GCD_PIENO_MS));
  }
  gcdMs(p) { return this.ritmoTecnica(p).ms; }
  // Chi corre più veloce (CORSA, shared/data.js): a Slancio pieno; il Salasso quando è ferito, o nella Sete Rossa
  inCorsa(p) {
    if (!CORSA[p.cls]) return false;
    const S = this.motore(p).corre;
    return S ? p.hp < p.maxHp * S / 100 || p.buffs.some((b) => b.id === 'sete_rossa') : p.slancio >= SLANCIO.max;
  }

  // Un colpo che porta dal nemico (`porta`): se `t` è oltre la portata ci si arriva col colpo, fermandosi davanti al primo muro; ogni classe a modo suo (CORSA). Torna i metri fatti.
  // `affondo`: il terzo colpo di fila dell'Ombra, che passa oltre il nemico e finisce alle sue spalle.
  siPorta(p, sk, t, fxd, affondo = false) {
    const C = CORSA[p.cls] || CORSA.lama, raggio = this.radiusOf(t), d = dist(p, t), daSe = typeof sk.range === 'number';
    if (!daSe && p.range > 6) return 0;                                   // con l'arco si tira da dove si è
    const lontano = (t.kind === 'player' ? Math.min(sk.porta, CORSA.arena) : this.portaDi(p, sk, t)) + 2 + raggio;
    // il finale dell'Ombra esce alle spalle anche da vicino. Non a un obelisco, che non ne ha, né a chi gioca; e non ai boss: lì dove stare lo decide chi gioca, fra un segno a terra e l'altro
    const spalle = (sk.spalle || affondo) && t.kind === 'mob' && !t.d.stone && !t.d.boss && !this.isBehind(p, t);
    const addosso = d - raggio <= (daSe ? sk.range : p.range) - 0.3;
    const sale = !!sk.finale && this.piegato(t);                         // il boss è a terra: il finale gli sale addosso e scende dall'altro fianco (server/giganti.js)
    if (d > lontano || (addosso && !spalle && !sale)) return 0;
    const da = { x: p.x, z: p.z }, off = raggio + (sk.arriva || 1.4);
    let da_lui = Math.atan2(p.x - t.x, p.z - t.z);                        // da che parte del bersaglio si arriva
    if (spalle || C.fianco) p.lato = -(p.lato || 1);
    if (spalle) da_lui = (t.r || 0) + p.lato * C.spalle;
    else if (C.fianco) da_lui += p.lato * C.fianco;
    if (sale) da_lui = this.scendeDa(p, t);
    let [ax, az] = this.arrivoScatto(p, t.x + Math.sin(da_lui) * off, t.z + Math.cos(da_lui) * off);
    if (Math.hypot(ax - t.x, az - t.z) > off + 0.8 && C.fianco) {         // di là c'è un muro: davanti
      const a = Math.atan2(da.x - t.x, da.z - t.z);
      [ax, az] = this.arrivoScatto(p, t.x + Math.sin(a) * off, t.z + Math.cos(a) * off);
    }
    if (sale && t.d.incursione && addosso) { ax = da.x; az = da.z; }        // un Esattore è grande quanto un palazzo: ci si sale e si torna giù
    else if (t.kind === 'mob' && t.d.boss && this.pericoloIn(p, ax, az)) {   // mai dentro a un segno a terra: si gira attorno al boss fino a un posto pulito
      const q = this.postoPulito(p, t, off, da_lui);
      if (q) [ax, az] = q;
      else if (!addosso) return 0;
    }
    p.x = ax; p.z = az; p.r = Math.atan2(t.x - ax, t.z - az);
    if (C.immagine) this.lasciaImmagine(p);
    this.touch(p);
    this.eccoQui(p, { r: r2(p.r) });
    Object.assign(fxd, { fx: r1(da.x), fz: r1(da.z), tx: r1(ax), tz: r1(az), pa: 1 });
    if (sale) { fxd.sc = 1; p.sale = NOW(); }
    if (!addosso) return Math.hypot(ax - da.x, az - da.z);
    fxd.ol = 1;                                                           // era già lì: è passata dall'altra parte, non è arrivata da lontano
    return 0;
  }

  // Chi svanisce lascia indietro la propria immagine: per un momento i colpi dei mostri vanno a lei (vedi mobAttack). Le tecniche dei boss no.
  lasciaImmagine(p) {
    const C = CORSA.ombra, t = NOW();
    if (t < (p.immagineProssima || 0)) return;
    p.immagine = t + C.immagine;
    p.immagineProssima = t + C.ancora;
  }

  // Un passo verso chi ha colpito: i più grossi, le pietre e i fantocci restano dove sono.
  stringi(p, e, metri) {
    if (e.kind !== 'mob' || e.hp <= 0 || e.d.boss || e.d.stone || e.d.dummy || e.postMax) return;
    const d = dist(p, e), m = Math.min(metri, d - this.radiusOf(e) - 1.8);
    if (m < 0.2) return;
    [e.x, e.z] = this.arrivoScatto(e, e.x + (p.x - e.x) / d * m, e.z + (p.z - e.z) / d * m);
    this.touch(e);
  }

  recalc(p) {
    this.rifaiSegreti(p);                         // Via, livello o scelte possono essere cambiati (server/segreti.js)
    const c = CLASSES[p.cls], s = p.ch.stats, L = p.lvl, eq = p.ch.equip;
    const pas = (p.ch.via && VIE[p.ch.via].passive) || {};
    let watk = 0, wmatk = 0, def = 0, spdPct = 0, range = MANI_NUDE.range, arma = MANI_NUDE;
    const rm = (s) => RARITIES[(s && s.r) || 0].mult;
    if (eq.weapon) {
      const it = ITEMS[eq.weapon.id];
      arma = WEAPON_TYPES[it.wt];
      watk = upgradedStat(it.atk, eq.weapon.up, true) * rm(eq.weapon);
      wmatk = upgradedStat(it.matk, eq.weapon.up, true) * rm(eq.weapon);
      range = it.range || arma.range;
    }
    for (const k of ['head', 'body', 'feet']) if (eq[k]) {
      const it = ITEMS[eq[k].id];
      def += upgradedStat(it.def, eq[k].up, false) * rm(eq[k]);
      spdPct += it.speed || 0;
    }
    // bonus casuali e gemme
    const g = {};
    for (const slot of EQUIP_SLOTS) {
      const s = eq[slot];
      if (!s) continue;
      for (const [k, v] of s.b || []) g[k] = (g[k] || 0) + v;
      for (const gem of s.s || []) if (gem && ITEMS[gem]) { const gi = ITEMS[gem], gt = GEM_TYPES[gi.gem]; g[gt.stat] = (g[gt.stat] || 0) + gt.vals[gi.grade]; }
    }
    for (const k in g) g[k] = Math.round(g[k] * 10) / 10;
    p.gear = g;
    p.poteri = this.poteriDi(p);                  // i pezzi unici degli Esattori (server/unici.js)
    const b = this.buffTotals(p);
    const prim = c.primary === 'dex' ? s.dex : s.str;
    const sec = c.primary === 'dex' ? s.str : s.dex;
    p.maxHp = Math.round((c.hp[0] + L * c.hp[1] + s.vit * c.hp[2] + (g.hp || 0)) * (1 + ((pas.hpPct || 0) + (b.hpPct || 0)) / 100));
    p.rmax = p.rtype === 'mana' ? Math.round(c.mp[0] + L * c.mp[1] + s.int * c.mp[2]) : RESOURCES[p.rtype].fixedMax;
    p.atk = Math.round((watk + prim * 2 + sec * 0.5 + L * 2) * (1 + ((b.atkPct || 0) + (g.atkPct || 0)) / 100));
    p.matk = Math.round((wmatk + s.int * 2.5 + L * 2) * (1 + ((b.matkPct || 0) + (g.matkPct || 0)) / 100));
    p.def = Math.round((def + (g.def || 0) + s.vit * 1.2 + L) * (1 + (b.defPct || 0) / 100));
    p.crit = Math.min(75, 2 + s.dex * 0.4 + (b.critPct || 0) + (g.crit || 0));
    p.critMult = 1.6 + (g.critDmg || 0) / 100;
    p.evade = Math.min(25, s.dex * 0.2 + (g.evade || 0));
    p.haste = (b.hastePct || 0) + (g.haste || 0) + (p.slancio || 0) * SLANCIO.hastePct;
    ({ ms: p.aspd, peso: p.pesoColpo } = ritmo(arma.aspd, arma.min, arma.passo, 1 + p.haste / 100 + s.dex * 0.004));   // attacco normale: ogni quanto, e quanto pesa
    const spdSerie = Math.min(SERIE.velMax, (p.serie || 0) * SERIE.velPct);   // la serie di uccisioni fa correre
    p.speed = 8 * (1 + (spdPct + (g.moveSpd || 0) + (b.spdPct || 0) + spdSerie + (this.inCorsa(p) ? CORSA[p.cls].velPct : 0)) / 100) * (p.mounted && p.ch.horse ? HORSE.speed(p.ch.horse.lvl) * (1 + ((p.ch.mest && p.ch.mest.sella) || 0) / 100) : 1);
    p.monDmg = g.monDmg || 0; p.bossDmg = g.bossDmg || 0; p.aoeDmg = g.aoeDmg || 0;
    p.lifesteal = (g.lifesteal || 0) + (b.lifesteal || 0); p.dmgRed = Math.min(50, g.dmgRed || 0);
    p.expPct = (g.expPct || 0) + (b.expPct || 0); p.taelPct = (g.taelPct || 0) + (b.taelPct || 0); p.dropPct = (g.dropPct || 0) + (b.dropPct || 0);   // b: effetti dei luoghi (fuoco, santuario)
    p.range = range;
    p.hpRegen = b.hpRegen || 0;
    p.dmgPct = b.dmgPct || 0;
    p.dmgTaken = b.dmgTaken || 0;
    p.resRegenPct = (b.resRegenPct || 0) + (g.resRegen || 0) + (p.slancio || 0) * SLANCIO.regenPct;
    p.threat = pas.threat || 1;
    p.healPct = pas.healPct || 0;
    if (p.hp > p.maxHp) p.hp = p.maxHp;
    if (p.res > p.rmax) p.res = p.rmax;
    p.selfDirty = true;
  }

  // ------------------------------------------------------------ rete
  send(p, obj) { if (p.sess) p.sess.send(obj); }
  err(p, m) { this.send(p, { t: 'err', m }); }
  sys(p, m) { this.send(p, { t: 'sys', m }); }
  broadcast(obj) { for (const p of this.players) this.send(p, obj); }
  fx(src, obj) {
    for (const p of this.players) {
      if (Math.abs(p.x - src.x) < VIEW && Math.abs(p.z - src.z) < VIEW) this.send(p, { t: 'fx', ...obj });
    }
  }

  info(e) {
    const base = { id: e.id, x: r1(e.x), z: r1(e.z), r: r2(e.r || 0) };
    switch (e.kind) {
      case 'player': {
        const eq = e.ch.equip;
        return { ...base, k: 'p', n: e.name, cls: e.cls, kd: e.kingdom, sx: e.ch.sex === 'f' ? 'f' : 'm', asp: e.ch.asp || null, via: e.ch.via || null, lvl: e.lvl, hp: Math.round(e.hp), mhp: e.maxHp,
          w: eq.weapon ? eq.weapon.id : null, wu: eq.weapon ? eq.weapon.up : 0, wr: eq.weapon ? eq.weapon.r || 0 : 0,
          b: eq.body ? eq.body.id : null, bu: eq.body ? eq.body.up : 0, br: eq.body ? eq.body.r || 0 : 0, h: eq.head ? eq.head.id : null, hu: eq.head ? eq.head.up || 0 : 0, hr: eq.head ? eq.head.r || 0 : 0, f: eq.feet ? eq.feet.id : null,
          gm: e.gm ? 1 : 0, dead: e.dead ? 1 : 0, au: e.aura || null, ti: e.ch.titolo || null, cas: this.vessilloDi(e.ch), tn: this.tintaDi(e.ch), gr: this.aspettoScelto(e.ch), gu: this.gualdrappaDi(e.ch), mt: e.mounted && e.ch.horse ? HORSE.tierOf(e.ch.horse.lvl) : 0, ml: e.mounted && e.ch.horse ? e.ch.horse.lvl : 0 };
      }
      case 'mob': {
        const o = { ...base, k: 'm', ty: e.type, n: e.name, lvl: e.lvl, hp: Math.round(e.hp), mhp: e.maxHp };
        // Postura (solo élite, boss e fantoccio): po = % rimasta, sq = millisecondi di Squilibrio rimasti
        if (e.postMax) { o.po = Math.round(e.post / e.postMax * 100); if (e.squil) o.sq = Math.max(0, e.squilUntil - NOW()); }
        if (e.copia) { const q = this.info(e.copia); o.cp = { cls: q.cls, kd: q.kd, sx: q.sx, asp: q.asp, w: q.w, wu: q.wu, wr: q.wr, b: q.b, bu: q.bu, br: q.br, h: q.h, hu: q.hu, hr: q.hr, f: q.f, tn: q.tn, gr: q.gr }; }   // il doppio di qualcuno (server/incursioni.js)
        if (e.pegno) o.pg = 1;
        return o;
      }
      case 'npc': { const o = { ...base, k: 'n', role: e.role, kd: e.kingdom, n: e.name }; if (e.st != null) o.st = e.st; if (e.tg) o.tg = e.tg; if (e.cas) { o.cas = e.cas; if (e.da && NOW() - e.da < 1500) o.nu = 1; } if (e.fo) o.fo = e.fo; if (e.role === 'banco') o.ban = e.ban; return o; }   // st: stato dei punti dei luoghi (fuochi, bracieri)
      case 'drop': return { ...base, k: 'd', it: e.item.id, n: e.item.n, up: e.item.up, r: e.item.r || 0, ...(e.item.an ? { an: e.item.an } : {}), own: e.owner, op: e.ownerParty || 0 };
    }
    return base;
  }
  upd(e) {
    const u = [e.id, r1(e.x), r1(e.z), r2(e.r || 0), Math.round(e.hp || 0), e.maxHp || 0, e.lvl || 0, e.dead ? 1 : 0];
    if (e.postMax) u.push(Math.round(e.post / e.postMax * 100), e.squil ? 1 : 0);   // Postura in % e Squilibrio
    return u;
  }

  meMsg(p) {
    const ch = p.ch, t = NOW();
    const chain = this.chainOf(p) && t - p.chainAt < 6000 ? p.chainIdx : 0;
    return {
      t: 'me', lvl: p.lvl, exp: p.lvl >= MAX_LEVEL ? expToNext(p.lvl) : ch.exp, need: expToNext(p.lvl), ferma: this.barraFerma(p) ? 1 : 0, hp: Math.round(p.hp), mhp: p.maxHp,
      res: Math.floor(p.res), rmax: p.rmax, rt: p.rtype, pts: p.pts, sl: p.slancio, co: p.correva ? 1 : 0, su: this.supPct(p), sums: Math.max(0, Math.round((p.supAt || 0) - NOW())), chain, ...this.serieMsg(p, t), shield: Math.round(p.shieldUntil > t ? p.shield : 0),
      atk: p.atk, matk: p.matk, def: p.def, crit: r1(p.crit), ev: r1(p.evade), aspd: p.aspd, spd: r2(p.speed), range: p.range,
      haste: r1(p.haste), gcd: this.gcdMs(p), dmgPct: r1(p.dmgPct),
      sp: ch.statPts, kp: ch.skillPts, st: ch.stats, via: ch.via, sg: ch.sg || [], rit: (ch.via && (ch.rit || {})[ch.via]) || '', sk: this.livelli(p), tael: ch.tael, qb: ch.qb,
      // l'aura di un compagno dura 2,5 s ma si rinnova senza avvisare il client: la si manda come le auree (senza scadenza)
      buffs: p.buffs.map(b => ({ b: b.id, ms: b.compagno ? 1e11 : b.until - t })), dead: p.dead ? 1 : 0,
      g: p.gear, cm: r2(p.critMult),
      mounted: p.mounted ? 1 : 0, horse: p.ch.horse ? { lvl: p.ch.horse.lvl, exp: Math.floor(p.ch.horse.exp), need: HORSE.need(p.ch.horse.lvl) } : null,
    };
  }

  // serie di uccisioni per il client: se = uccisioni, sems = millisecondi prima che si spezzi
  serieMsg(p, t) { return p.serie > 0 ? { se: p.serie, sems: Math.max(0, p.serieUntil - t) } : { se: 0 }; }

  partyState(party) {
    return {
      t: 'party', id: party.id, leader: party.leader,
      members: party.members.map(id => this.ents.get(id)).filter(Boolean).map(q => ({
        id: q.id, n: q.name, cls: q.cls, lvl: q.lvl, hp: Math.round(q.hp), mhp: q.maxHp, res: Math.floor(q.res), rmax: q.rmax, rt: q.rtype,
        dead: q.dead ? 1 : 0, x: r1(q.x), z: r1(q.z), via: q.ch.via,
      })),
      // disconnessi che possono ancora rientrare
      off: party.assenti && party.assenti.size ? [...party.assenti.values()].map(a => ({ n: a.n, cls: a.cls, lvl: a.lvl })) : undefined,
    };
  }

  // Toglie i disconnessi che non sono rientrati in tempo; un gruppo rimasto con un solo membro (e nessuno da aspettare) si scioglie.
  controllaAssenti(party) {
    if (party.assenti) for (const [k, a] of party.assenti) if (NOW() > a.until) { party.assenti.delete(k); party.last = ''; }
    if (party.members.length > 1 || (party.members.length && party.assenti && party.assenti.size)) return false;
    for (const id of party.members) { const q = this.ents.get(id); if (q) { q.party = null; this.send(q, { t: 'party', none: 1 }); this.sys(q, 'Il gruppo si è sciolto.'); } }
    this.parties.delete(party.id);
    return true;
  }

  netTick() {
    for (const party of [...this.parties.values()]) {
      try {
        if (party.assenti && party.assenti.size && this.controllaAssenti(party)) continue;
        const st = this.partyState(party);
        const key = JSON.stringify(st);
        if (key === party.last) continue;
        party.last = key;
        for (const id of party.members) { const q = this.ents.get(id); if (q) this.send(q, st); }
      } catch (e) { this.guasto('notizie del gruppo', e, NOW()); }
    }
    for (const p of this.players) { try { this.notizieA(p); } catch (e) { this.guasto(`notizie a ${p.name}`, e, NOW()); } }
  }

  // Quello che un giocatore vede cambiare attorno a sé, e di sé. Ognuno nel suo `try` (netTick): se una cosa non si riesce a descrivere a uno, gli altri le notizie le ricevono lo stesso.
  notizieA(p) {
    const adds = [], ups = [], rms = [];
    const seen = new Set();
    for (const e of this.ents.values()) {
      if (e === p) continue;
      if (Math.abs(e.x - p.x) > VIEW || Math.abs(e.z - p.z) > VIEW) continue;
      seen.add(e.id);
      const kv = p.known.get(e.id);
      if (kv === undefined || p.knownVis.get(e.id) !== e.vis) {
        adds.push(this.info(e)); p.known.set(e.id, e.ver); p.knownVis.set(e.id, e.vis);
      } else if (kv !== e.ver) {
        ups.push(this.upd(e)); p.known.set(e.id, e.ver);
      }
    }
    for (const id of p.known.keys()) if (!seen.has(id)) { rms.push(id); p.known.delete(id); p.knownVis.delete(id); }
    if (adds.length || ups.length || rms.length) this.send(p, { t: 'v', a: adds, u: ups, r: rms });
    if (p.selfDirty) { p.selfDirty = false; p.resDirty = false; this.send(p, this.meMsg(p)); }
    else if (p.resDirty) { p.resDirty = false; this.send(p, { t: 'r', hp: Math.round(p.hp), res: Math.floor(p.res), pts: p.pts, sl: p.slancio, co: p.correva ? 1 : 0, su: this.supPct(p), sums: Math.max(0, Math.round((p.supAt || 0) - NOW())), ...this.serieMsg(p, NOW()) }); }
    if (p.invDirty) { p.invDirty = false; this.send(p, { t: 'inv', inv: p.ch.inv, eq: p.ch.equip }); }
  }

  // ------------------------------------------------------------ segnalazioni
  // «/segnala il ponte non si attraversa»: una riga in data/segnalazioni.log (accanto ai salvataggi) con chi, dove, che cosa stava facendo e quello che il client sa di sé
  // (fotogrammi, qualità, scheda video). È il filo fra chi prova il gioco e chi lo ripara: senza, di una serata di prova resta «a un certo punto si è rotto».
  // Lo stesso filo porta anche quello che il gioco di ognuno manda da sé (`rapporto`; godot/script/salute.gd): gli errori di script in cui è incappato, e ogni tanto quanti fotogrammi fa e su
  // che computer. `tipo`: 'detto' (l'ha scritto chi gioca), 'errori', 'misure'. Riassunto della serata: `npm run serata`.
  segnala(p, testo, info) {
    const t = NOW();
    testo = pulita(String(testo || ''), 500);
    if (!testo) return this.sys(p, 'Scrivi che cosa non va, per esempio: /segnala il ponte non si attraversa');
    if (t < (p.segnalaDopo || 0)) return this.sys(p, 'Una segnalazione alla volta: aspetta qualche secondo.');
    p.segnalaDopo = t + 8000;
    const voce = this.scriviSegnalazione(p, 'detto', { testo }, info);
    (this.segnalazioni ||= []).push(voce);
    if (this.segnalazioni.length > 60) this.segnalazioni.shift();
    console.log(`Segnalazione di ${p.name} (${voce.dove}, ${voce.x} ${voce.z}): ${testo}`);
    this.sys(p, 'Segnalazione scritta: grazie.');
    for (const q of this.players) if (q.gm && q !== p) this.sys(q, `Segnalazione di ${p.name}: ${testo}`);
  }

  scriviSegnalazione(p, tipo, che, info) {
    const dati = {};
    if (info && typeof info === 'object' && !Array.isArray(info)) {
      for (const k of Object.keys(info).slice(0, 16)) {
        const v = info[k];
        if (/^[a-z_]{1,16}$/.test(k) && (typeof v === 'string' || Number.isFinite(v))) dati[k] = typeof v === 'string' ? pulita(v, 80) : v;
      }
    }
    const inst = p.inst ? this.instances.get(p.inst) : null;
    const voce = {
      quando: new Date().toISOString(), tipo, account: p.sess && p.sess.user, nome: p.name, classe: p.cls, via: p.ch.via || null, liv: p.lvl,
      x: Math.round(p.x * 10) / 10, z: Math.round(p.z * 10) / 10, dove: inst ? `prova ${(inst.dg && inst.dg.id) || inst.id}` : this.doveSta(p),
      vita: Math.round(p.hp), caduto: !!p.dead, missione: (p.ch.mis && p.ch.mis.id) || null,
      ...che, client: dati,
    };
    if (this.db && this.db.file) {
      try { fs.appendFileSync(path.join(path.dirname(this.db.file), 'segnalazioni.log'), JSON.stringify(voce) + '\n'); }
      catch (e) { console.error('Segnalazione non scritta su disco:', e.message); }
    }
    return voce;
  }

  // Da solo, dal gioco di p: non più di uno ogni venti secondi, sessanta a collegamento. Un errore mai visto da quando il server è acceso lo si dice anche ai Game Master in linea.
  rapporto(p, err, info) {
    const t = NOW();
    if (t < (p.rapportoDopo || 0) || (p.rapporti || 0) >= 60) return;
    p.rapportoDopo = t + 20000; p.rapporti = (p.rapporti || 0) + 1;
    const errori = (Array.isArray(err) ? err : []).filter((e) => typeof e === 'string').slice(0, 8).map((e) => pulita(e, 260)).filter(Boolean);
    const voce = this.scriviSegnalazione(p, errori.length ? 'errori' : 'misure', errori.length ? { errori } : {}, info);
    (this.misure ||= new Map()).set(p.name, voce);
    if (this.misure.size > 200) this.misure.delete(this.misure.keys().next().value);
    this.erroriVisti ||= new Map();                                 // errore → { n, chi }
    for (const e of errori) {
      const m = /^(\d+)× /.exec(e), che = m ? e.slice(m[0].length) : e, visto = this.erroriVisti.get(che);
      if (visto) { visto.n += m ? +m[1] : 1; visto.chi.add(p.name); continue; }
      if (this.erroriVisti.size >= 200) continue;
      this.erroriVisti.set(che, { n: m ? +m[1] : 1, chi: new Set([p.name]) });
      console.log(`Errore nel gioco di ${p.name} (${voce.dove}, ${voce.x} ${voce.z}): ${che}`);
      for (const q of this.players) if (q.gm) this.sys(q, `Errore nel gioco di ${p.name}: ${che}`);
    }
  }

  doveSta(p) {
    try { const m = MAPPE[mappaAt(p.x, p.z)]; return m ? m.nome || m.id : zoneAt(p.x, p.z).name; } catch { return ''; }
  }

  // ------------------------------------------------------------ ciclo
  // Un passo che sbaglia non ferma gli altri: prima tutto il giro stava in un `try` solo, e bastava un personaggio o un mostro in uno stato storto perché il mondo
  // restasse fermo per tutti (mostri immobili, Prove bloccate) col server ancora acceso. L'errore si scrive una volta ogni cinque secondi per passo, col conto: a venti
  // giri al secondo riempirebbe il diario.
  guasto(dove, e, t) {
    const g = (this.guasti ||= new Map()), v = g.get(dove) || { n: 0, detto: -1e9 };
    v.n++; g.set(dove, v);
    if (t - v.detto > 5000) { v.detto = t; console.error(`Errore nel giro del mondo (${dove}; ${v.n} ${v.n === 1 ? 'volta' : 'volte'}):`, e); }
  }

  tick(dt, t) {
    this.regenAcc += dt;
    const regen = this.regenAcc >= 1;
    if (regen) this.regenAcc -= 1;
    for (const p of this.players) { try { this.updatePlayer(p, t, regen, dt); } catch (e) { this.guasto(`giocatore ${p.name}`, e, t); } }
    const mischia = [];
    for (const e of [...this.ents.values()]) {
      if (e.kind === 'mob') {
        try { this.updateMob(e, dt, t); } catch (err) { this.guasto(`mostro ${e.type}`, err, t); }
        if (e.target && e.hp > 0 && !e.d.stone && !e.d.dummy) mischia.push(e);
      } else if (e.kind === 'drop' && t > e.expire) this.remove(e);
    }
    try { this.faiLargo(mischia, dt, t); } catch (e) { this.guasto('mischia', e, t); }   // chi insegue la stessa persona non le finisce tutto nello stesso punto (server/mischia.js)
    for (const inst of [...this.instances.values()]) { try { this.updateTrial(inst, t, regen); } catch (e) { this.guasto(`prova ${(inst.dg && inst.dg.id) || inst.id}`, e, t); } }
    try { this.tickMappe(t); } catch (e) { this.guasto('tickMappe', e, t); }
    try {
      for (const sp of this.spawners) {
        for (let i = sp.pending.length - 1; i >= 0; i--) {
          if (sp.pending[i] <= t) { sp.pending.splice(i, 1); this.spawnFromSpawner(sp); }
        }
      }
    } catch (e) { this.guasto('nascite', e, t); }
    for (const passo of PASSI_DEL_GIRO) { try { this[passo](t); } catch (e) { this.guasto(passo, e, t); } }
  }

  updatePlayer(p, t, regen, dt) {
    if (p.dead) return;
    const before = p.buffs.length;
    p.buffs = p.buffs.filter(b => b.until > t);
    if (p.buffs.length !== before) this.recalc(p);
    this.tickAure(p, t);
    if (!p.supPronta && t >= (p.supAt || 0)) { p.supPronta = true; p.resDirty = true; }      // avvisa il client che la Suprema è pronta
    if (p.debuffs.length) p.debuffs = p.debuffs.filter(d => d.until > t);
    this.tickDots(p, t);
    if (p.dead) return;
    for (const h of p.hots) {
      if (t >= h.next && h.next <= h.until) { h.next += 1000; this.heal(p, h.amt, true); }
    }
    p.hots = p.hots.filter(h => h.next <= h.until);
    if (p.mountUntil && t >= p.mountUntil) {
      p.mountUntil = 0;
      p.mounted = true;
      this.send(p, { t: 'castend', ok: 1 });
      this.recalc(p); p.vis++; this.touch(p);
    }
    if (p.casting && t >= p.casting.until) {
      const c = p.casting;
      p.casting = null;
      this.send(p, { t: 'castend', ok: 1 });
      this.resolveSkill(p, c.sid, this.chiRestaDi(p, c), 0, c.peso);
      if (c.dopo && !p.dead) this.onSkill(p, ...c.dopo);
    }
    // ondate delle Tecniche Supreme
    if (p.waves.length && p.waves[0].at <= t) {
      const due = p.waves.filter(w => w.at <= t);
      p.waves = p.waves.filter(w => w.at > t);
      for (const w of due) {
        const sk = this.tecnicaDi(p, w.sid), rad = sk.radius || 0;
        if (sk.mount && !p.mounted) continue;
        if (sk.segue === 'se') { w.x = p.x; w.z = p.z; }
        else if (sk.segue === 'bersaglio') { const b = this.ents.get(w.tid); if (b && this.canAttack(p, b)) { w.x = b.x; w.z = b.z; } }
        const list = rad ? this.hostilesAround(p, w.x, w.z, rad) : [this.ents.get(w.tid)].filter(e => this.canAttack(p, e));
        for (const e of list) {
          for (let i = 0; i < (rad ? 1 : (sk.hits || 1)); i++) if (this.canAttack(p, e)) this.hit(p, e, w.dmg * (1 + (this.vulnFrom(e, p) + this.viaPct(p, sk, e) + this.unicoPct(p, e) + this.segretoPct(p, sk, e)) / 100), { sk: w.sid, aoe: rad > 0, i, post: w.post, mozza: sk.mozza && w.ultima && !grosso(e) && this.maturo(p, e) });
          if (sk.marca && sk.cls === p.cls) this.mettiMarchi(p, e, sk.marca + this.segretoMarca(p, sk, e), this.lvlOf(p, w.sid) || 1);
        }
        if (sk.via) this.viaOndata(p, w, sk, list.length);
      }
    }
    this.passoOra(p, t);           // i colpi che arrivano dopo: chi cade e scoppia, le anime (server/mano.js)
    this.tickPoteri(p, t);         // quello che le armi leggendarie hanno acceso (server/anime.js)
    this.segretiGiro(p, t);        // i Segreti che guardano la vita, o la terra (server/segreti.js)
    if (p.dead) return;
    if (p.lumi.length) this.tickLumi(p, t);
    if (p.scie.length) this.tickScie(p, t);
    if (p.servi) this.tickServi(p, t);
    if (p.ch.via) this.viaTick(p, t);
    if (this.inCorsa(p) !== !!p.correva) { p.correva = !p.correva; this.recalc(p); p.resDirty = true; }
    // risorsa
    const R = RESOURCES[p.rtype], ooc = t - p.lastCombat > 6000, old = p.res;
    const inSerie = p.serie > 0 && t <= p.serieUntil;
    if (p.serie > 0 && !inSerie) { p.serie = 0; this.recalc(p); p.resDirty = true; }
    if (R.regen) p.res = Math.min(p.rmax, p.res + R.regen * dt * (1 + p.haste / 100) * (1 + p.resRegenPct / 100));
    if (R.decay && ooc && !inSerie) p.res = Math.max(0, p.res - R.decay * dt);   // in serie l'Ira non cala fra un branco e l'altro
    if (R.regenPct) p.res = Math.min(p.rmax, p.res + p.rmax * (ooc ? R.regenPctOoc : R.regenPct) / 100 * dt);
    if (Math.floor(old) !== Math.floor(p.res)) p.resDirty = true;
    if (ooc && p.pts > 0 && t - p.lastCombat > 20000) { p.pts = 0; p.resDirty = true; }
    if (p.slancio > 0 && t > p.slancioUntil && !inSerie) { p.slancio--; p.slancioResto = 0; p.slancioUntil = t + SLANCIO.decayMs; this.recalc(p); p.resDirty = true; }
    if (regen && p.hp < p.maxHp) {
      p.hp = Math.min(p.maxHp, p.hp + p.maxHp * (ooc ? 0.02 : 0.004) + p.maxHp * p.hpRegen / 100);
      p.resDirty = true; this.touch(p);
    }
  }

  // Scie a terra (campo `scia` della tecnica, es. Zoccoli di Fiamma): finché dura, chi l'ha lanciata lascia un tratto
  // dove passa; a ogni scatto chi sta su un tratto ancora acceso subisce il colpo (una volta sola, anche su più tratti)
  // e si vede bruciare. Una tecnica a cavallo smette di lasciare tratti scendendo di sella; quelli già a terra restano.
  tickScie(p, t) {
    for (const s of p.scie) {
      if (t < s.prox) continue;
      const sk = SKILLS[s.sid], sc = sk.scia;
      s.prox += sc.ogni * 1000;
      if (t < s.fino && !(sk.mount && !p.mounted)) s.punti.push({ x: p.x, z: p.z, fino: t + sc.vita * 1000 });
      s.punti = s.punti.filter(q => q.fino > t);
      if (!s.punti.length) continue;
      for (const e of this.ents.values()) {
        if ((e.kind !== 'mob' && e.kind !== 'player') || !this.canAttack(p, e)) continue;
        const rg = sc.raggio + this.radiusOf(e);
        if (!s.punti.some(q => Math.hypot(e.x - q.x, e.z - q.z) <= rg)) continue;
        this.hit(p, e, s.dmg * (1 + this.vulnFrom(e, p) / 100), { sk: s.sid, aoe: true });
        this.fx(e, { k: 'aff', d: e.id, a: s.sid, ms: Math.round(sc.ogni * 1000 + 400) });
        p.lastCombat = t;
      }
    }
    p.scie = p.scie.filter(s => t < s.fino || s.punti.length);
  }

  tickDots(e, t) {
    if (!e.dots.length) return;
    for (const d of e.dots) {
      if (t >= d.next && d.next <= d.until) {
        d.next += d.every || 1000;
        const src = this.ents.get(d.src) || { kind: 'env', id: 0, name: 'Veleno', x: e.x, z: e.z };
        let v = d.dmg, crit = false;
        if (src.kind === 'player') {
          if (Math.random() * 100 < src.crit) { v = Math.round(v * (src.critMult || 1.6)); crit = true; }
          if (e.kind === 'mob') { v *= 1 + (src.monDmg || 0) / 100; if (e.d.boss || e.d.stone) v *= 1 + (src.bossDmg || 0) / 100; }
          v = Math.round(v);
        }
        if (e.squil) v = Math.round(v * (1 + POSTURA.vuln / 100));
        const m = this.mitigate(e, v, src);
        const ev = { k: 'hit', s: src.id, d: e.id, v: m.dmg, dot: 1, sk: d.sid };
        if (crit) ev.c = 1;
        if (m.ab) ev.ab = m.ab;
        this.fx(e, ev);
        this.applyDamage(e, m.dmg, src);
        const sk = SKILLS[d.sid];
        if (src.kind === 'player' && sk && sk.tickProc && Math.random() < sk.tickProc.chance) this.addBuff(src, sk.tickProc.buff, 1, true);
        if ((e.kind === 'mob' && e.hp <= 0) || e.dead) break;
      }
    }
    e.dots = e.dots.filter(d => d.next <= d.until);
  }

  // ------------------------------------------------------------ IA dei mostri
  validMobTarget(p) {
    return p && p.kind === 'player' && p.online && !p.dead && !safeZoneAt(p.x, p.z) && !p.hidden && !(p.riparoFino > NOW());
  }

  moveToward(m, tx, tz, step, stopDist) {
    if (m.inst) {
      // dentro una Prova i mostri girano attorno ai muri: si va al varco verso la stanza successiva (server/prove.js)
      const w = this.passoMostroProva(m, tx, tz);
      if (!w) return false;
      if (w[0] !== tx || w[1] !== tz) { tx = w[0]; tz = w[1]; stopDist = 0; }
    }
    const dx = tx - m.x, dz = tz - m.z, d = Math.hypot(dx, dz);
    if (d <= stopDist) return true;
    if (d < 1e-6) return false;
    const s = Math.min(step, d - stopDist);
    m.x += dx / d * s; m.z += dz / d * s; m.r = Math.atan2(dx, dz);
    if (m.inst) this.fuoriDagliOstacoli(m);
    this.touch(m);
    return false;
  }

  updateMob(m, dt, t) {
    if (m.hp <= 0) { if (t >= m.removeAt) this.remove(m); return; }
    if (m.debuffs.length) m.debuffs = m.debuffs.filter(x => x.until > t);
    this.tickDots(m, t);
    if (m.hp <= 0) return;
    const d = m.d;
    if (m.postMax) this.tickPostura(m, dt, t);
    if (d.incursione && m.type !== 'esa_doppio' && m.type !== 'esa_firma' && m.type !== 'esa_copia') return;          // i colossi e le loro cose li muove server/incursioni.js
    if (d.dummy) {
      if (t - m.lastActive > 6000 && (m.hp < m.maxHp || m.dots.length)) { m.hp = m.maxHp; m.dots = []; m.debuffs = []; this.touch(m); }
      return;
    }
    if (d.stone) {
      if (m.aggro.size && t - m.lastActive > 30000) { m.aggro.clear(); m.hp = m.maxHp; m.waveIdx = 0; this.touch(m); }
      return;
    }
    if (m.temp && !m.target && t - m.lastActive > 60000) { this.remove(m); return; }
    if (d.explode && m.explodeAt && t >= m.explodeAt) return this.explodeLantern(m);
    if (m.salto && this.tickSalto(m, t)) return;                    // si sta raccogliendo per saltare altrove, o è in volo (server/giganti.js)
    if (m.stunUntil > t) {
      if (m.cast) { m.cast = null; m.nextCast = t + (d.cast ? d.cast.cd * 0.5 : 4000); this.fx(m, { k: 'mcastend', s: m.id, int: 1 }); }   // stordito: il lancio salta
      return;
    }
    if (m.cast) {
      // sta lanciando: resta fermo; alla fine il colpo parte, a meno che sia stato interrotto
      if (t < m.cast.until) return;
      const c = m.cast.def || d.cast, bers = this.ents.get(m.cast.tid);   // def: lancio di un boss (server/altolivello.js)
      m.cast = null; m.nextCast = t + c.cd;
      this.fx(m, { k: 'mcastend', s: m.id });
      if (c.riaccende) return this.riaccendi(m);      // i Lumi del Giardino (server/prove.js)
      if (c.raggio) {
        this.fx(m, { k: 'slam', s: m.id, x: r1(m.x), z: r1(m.z), r: c.raggio });
        for (const q of this.players) if (this.validMobTarget(q) && dist(q, m) < c.raggio) this.hit(m, q, m.atk * c.mult, { grosso: true });
      } else if (this.validMobTarget(bers) && dist(bers, m) < (d.range || 2.2) + 8) this.hit(m, bers, m.atk * c.mult, { auto: 3 });
      if (c.pozze) this.pozzeLancio(m, c);
      return;
    }
    if (m.inc && this.guidaIncontro(m, dt, t)) return;              // ha altro da fare che guardare chi gioca (server/incontri.js)
    const spd = d.speed * (m.slowUntil > t ? 0.5 : 1);
    let tgt = m.target ? this.ents.get(m.target) : null;
    if (m.target && !this.validMobTarget(tgt)) { m.aggro.delete(m.target); m.target = null; tgt = null; }
    if (!tgt && m.state !== 'return') {
      let best = null, bv = -1;
      for (const [pid, v] of m.aggro) {
        const p = this.ents.get(pid);
        if (!this.validMobTarget(p) || dist(p, m) > 45) { m.aggro.delete(pid); continue; }
        if (v > bv) { bv = v; best = p; }
      }
      if (!best && d.aggro > 0 && !(m.spawner && m.spawner.quieto)) {
        for (const p of this.players) {
          if (!this.validMobTarget(p) || (p.quietoFino > t && !m.inc)) continue;          // chi sta giocando un incontro non lo disturba chi non c'entra (server/incontri.js)
          const dd = dist(p, m);
          if (dd < d.aggro && (!best || dd < dist(best, m)) && (!m.inst || this.vedeProva(m, p))) best = p;
        }
      }
      if (best) { tgt = best; m.target = best.id; if (!m.chiamato) { m.chiamato = true; this.chiamaBranco(m, best); } }
    }
    if (!tgt && m.chiamato && !m.aggro.size) m.chiamato = false;   // a riposo: potrà chiamare di nuovo il branco
    // un boss con meccaniche rimasto senza avversari per 6 s (tutti caduti o fuggiti) torna al suo posto e si ricompone:
    // niente vittorie a forza di rinascere sul posto (server/altolivello.js)
    if (!tgt && d.mecc && m.hp < m.maxHp && m.state !== 'return' && t - m.lastActive > 6000) { m.state = 'return'; m.aggro.clear(); }
    // minaccia: ogni mezzo secondo passa a chi ha più del 110% della minaccia del bersaglio attuale (così il
    // difensore, minaccia ×4, si riprende i mostri anche senza provocarli)
    if (tgt && m.aggro.size > 1 && t >= (m.minacciaAt || 0)) {
      m.minacciaAt = t + 500;
      let bv = (m.aggro.get(tgt.id) || 0) * 1.1;
      for (const [pid, v] of m.aggro) {
        if (v <= bv || pid === tgt.id) continue;
        const q = this.ents.get(pid);
        if (this.validMobTarget(q) && dist(q, m) <= 45) { tgt = q; bv = v; }
      }
      m.target = tgt.id;
    }
    if (tgt) {
      m.lastActive = t;
      const leash = m.inst ? 9999 : m.temp ? 70 : (d.boss ? 42 : 34);
      if (dist(m, m.spawn) > leash) {
        m.state = 'return'; m.target = null; m.aggro.clear();
      } else {
        const dd = dist(m, tgt);
        const reach = (d.range || 2.2) + this.radiusOf(m) * 0.5 + 0.4, stretta = reach * ACCOSTA, calca = tgt.calcaAt > t - 400 && tgt.calca > 5 * stretta;
        // chi combatte da vicino non si ferma appena ci arriva: entra ancora di un passo prima di colpire, e se poi il bersaglio si scosta gli si rifà sotto fra un colpo e l'altro. Il colpo che
        // toccava parte comunque: a rincorrere chi scappa si perde al più mezzo secondo. Se attorno al bersaglio non c'è più posto (server/mischia.js) chi arriva resta nella fila di fuori
        const sotto = !d.ranged && !calca && dd > stretta + 0.05 && t - (m.colpoAt || 0) > DOPO_COLPO;
        if (sotto && !m.sottoAt) m.sottoAt = t;
        if (dd > reach || (m.inst && dd > 1.2 && !this.vedeProva(m, tgt))) { m.sottoAt = 0; this.moveToward(m, tgt.x, tgt.z, spd * dt, stretta); }
        else if (sotto && (t < m.nextAttack || t - m.sottoAt < ACCOSTA_MS)) this.moveToward(m, tgt.x, tgt.z, spd * dt, stretta);
        else {
          m.sottoAt = 0;
          const nr = Math.atan2(tgt.x - m.x, tgt.z - m.z);
          if (Math.abs(nr - m.r) > 0.05) { m.r = nr; this.touch(m); }
          if (d.cast && t >= (m.nextCast ?? (m.nextCast = t + 2500 + Math.random() * 2500))) {
            m.cast = { until: t + d.cast.ms, tid: tgt.id };
            this.fx(m, { k: 'mcast', s: m.id, n: d.cast.name, ms: d.cast.ms, r: d.cast.raggio || 0 });
            if (d.cast.raggio) this.segna(m, { f: 'cerchio', x: m.x, z: m.z, r: d.cast.raggio }, d.cast.ms, { lancio: m.cast });
          } else if (t >= m.nextAttack) { m.nextAttack = t + d.aspd * (m.aspdMul || 1); m.colpoAt = t; this.mobAttack(m, tgt); }
        }
        if (d.boss) this.passoGigante(m, t);   // il boss va altrove, e lo si insegue (server/giganti.js)
        if (d.mecc) this.bossMecc(m, t);   // boss con meccaniche (server/altolivello.js)
        else if (d.dungeonBoss) this.trialBossLogic(m, t);
        else if (d.boss) this.bossLogic(m, t);
        return;
      }
    }
    if (m.state === 'return') {
      this.moveToward(m, m.spawn.x, m.spawn.z, spd * 1.7 * dt, 0.5);
      if (m.hp < m.maxHp) { m.hp = Math.min(m.maxHp, m.hp + m.maxHp * 0.25 * dt); this.touch(m); }
      if (dist(m, m.spawn) < 1) { m.state = 'idle'; m.hp = m.maxHp; m.summoned = 0; m.dots = []; m.debuffs = []; this.touch(m); }
      return;
    }
    if (m.dest) {
      if (this.moveToward(m, m.dest.x, m.dest.z, spd * 0.4 * dt, 0.3)) m.dest = null;
    } else if (t > m.wanderAt) {
      m.wanderAt = t + rand(4000, 11000);
      const a = Math.random() * Math.PI * 2, r = Math.random() * (m.vaga ?? 7);
      const nx = m.spawn.x + Math.cos(a) * r, nz = m.spawn.z + Math.sin(a) * r;
      if (heightAt(nx, nz) > 0.2 && !safeZoneAt(nx, nz)) m.dest = { x: nx, z: nz };
    }
  }

  mobAttack(m, tgt) {
    let base = m.atk;
    const inst = m.inst ? this.instances.get(m.inst) : null;
    if (inst && inst.affixes.includes('furia') && m.hp / m.maxHp < 0.3) base *= 1.4;
    if (m.attizzato) base *= m.attizzato;       // il mantice degli Spiriti della Fornace (server/prove.js)
    if (tgt.immagine > NOW()) return this.fx(tgt, { k: 'hit', s: m.id, d: tgt.id, sk: 'auto', a: m.d.ranged ? (m.d.magic ? 3 : 2) : 1, v: 0, miss: 1, im: 1 });      // ha colpito l'immagine
    this.hit(m, tgt, base, { auto: m.d.ranged ? (m.d.magic ? 3 : 2) : 1 });
  }

  bossLogic(m, t) {
    if (!m.slamAt) m.slamAt = t + 8000;
    if (t >= m.slamAt && !m.cast && !m.salto) {
      m.slamAt = t + 11000;
      this.segnoBoss(m, m.x, m.z, { raggio: 7, mult: 1.9 }, 1700, new Set());
    }
    const pct = m.hp / m.maxHp;
    const want = pct < 0.3 ? 2 : pct < 0.6 ? 1 : 0;
    if ((m.summoned || 0) < want) {
      m.summoned = want;
      this.fx(m, { k: 'wave', s: m.id });
      for (let i = 0; i < 3; i++) {
        const a = Math.random() * Math.PI * 2;
        const s = this.spawnMob('terracotta', m.x + Math.cos(a) * 4, m.z + Math.sin(a) * 4, null, true);
        s.target = m.target;
      }
    }
  }

  stoneWaves(m, src) {
    const th = [0.8, 0.6, 0.4, 0.2];
    m.lastActive = NOW();
    while (m.waveIdx < th.length && m.hp / m.maxHp < th[m.waveIdx]) {
      m.waveIdx++;
      this.fx(m, { k: 'wave', s: m.id });
      for (let i = 0; i < m.d.wave; i++) {
        const a = Math.random() * Math.PI * 2;
        const ty = m.d.waves[randi(0, m.d.waves.length - 1)];
        const s = this.spawnMob(ty, m.x + Math.cos(a) * 5, m.z + Math.sin(a) * 5, null, true);
        if (src.kind === 'player') { s.target = src.id; s.aggro.set(src.id, 1); }
      }
    }
  }

  // ------------------------------------------------------------ combattimento
  canAttack(a, b) {
    if (!b || b === a) return false;
    if (b.kind === 'mob') return b.hp > 0 && (!b.duello || a.kind !== 'player' || a.id === b.duello);          // duello: uno contro uno (server/incontri.js)
    if (b.kind === 'player') {
      const arena = this.pvpArena(a, b);   // nell'arena: tutti contro tutti tranne il gruppo
      if (arena !== null) return arena;
      if (!this.cfg.pvp || b.dead || a.kingdom === b.kingdom) return false;
      if (a.lvl < this.cfg.pvpMinLevel || b.lvl < this.cfg.pvpMinLevel) return false;
      if (safeZoneAt(a.x, a.z) || safeZoneAt(b.x, b.z)) return false;
      return true;
    }
    return false;
  }

  calcDamage(base, def, mult) {
    return Math.max(1, Math.round(base * mult * rand(0.9, 1.1) * 60 / (60 + def)));
  }

  hit(src, tgt, base, opts = {}) {
    let mult = 1, crit = false;
    if (src.kind === 'player') {
      if (Math.random() * 100 < src.crit) { crit = true; mult = src.critMult || 1.6; }
      if (tgt.kind === 'mob') {
        mult *= 1 + (src.monDmg || 0) / 100;
        if (tgt.d.boss || tgt.d.stone) mult *= 1 + (src.bossDmg || 0) / 100;
      }
      if (opts.aoe) mult *= 1 + (src.aoeDmg || 0) / 100;
      if (tgt.kind === 'player') mult *= 0.6;
    }
    if (tgt.squil) mult *= 1 + POSTURA.vuln / 100;   // Squilibrato: subisce più danni da chiunque
    if (tgt.velato) mult *= 1 - tgt.velato;          // il velo delle Lanterne (server/prove.js)
    const ev = { k: 'hit', s: src.id, d: tgt.id, sk: opts.sk || 'auto' };
    if (opts.auto) ev.a = opts.auto;
    if (opts.i) ev.i = opts.i;
    if (tgt.velato) ev.ve = 1;
    if (tgt.kind === 'player' && Math.random() * 100 < tgt.evade) {
      this.fx(tgt, { ...ev, v: 0, miss: 1 });
      return { miss: true };
    }
    const def = tgt.def * (1 - (opts.ignoreDef || 0) / 100);
    const m = this.mitigate(tgt, this.calcDamage(base, def, mult), src);
    const salva = tgt.kind === 'player' && this.segretoSalva(tgt, src, m.dmg);          // il colpo se lo prende qualcun altro: uno scheletro, un'ombra (server/segreti.js)
    if (salva) {
      this.fx(tgt, { ...ev, v: 0, miss: 1, sa: salva });
      return { miss: true };
    }
    if (opts.mozza) { m.dmg = Math.max(m.dmg, Math.ceil(tgt.hp)); tgt.mozzata = true; ev.mz = 1; }      // Decapitazione: chi è maturo muore sul colpo
    ev.v = m.dmg;
    if (crit) ev.c = 1;
    if (m.ab) ev.ab = m.ab;
    this.fx(tgt, ev);
    if (src.kind === 'player' && !opts.servo) src.ultimoColpito = tgt.id;      // i servi del Negromante si gettano su di lui (server/servi.js)
    if (src.kind === 'player' && tgt.kind === 'mob' && tgt.marchi) this.viaFerito(src, tgt, m.dmg);
    this.applyDamage(tgt, m.dmg, src, opts.threat || 1, opts.servo);
    if (tgt.kind === 'player' && !tgt.dead) {
      this.viaColpito(tgt, src, m.dmg, m.ab || 0);
      if (tgt.fiamma) this.fiammaColpita(tgt);
      this.provaLampo(tgt, 'preso', !!opts.grosso || m.dmg + (m.ab || 0) >= tgt.maxHp * 0.08);      // server/mano.js
      this.lampoCompagno(tgt);
      if (opts.grosso) this.barcolla(tgt, m.dmg <= 0);                                              // una zona a terra da cui ci si poteva togliere
      this.animaPreso(tgt, src);
    }
    if (opts.post > 0 && tgt.postMax) this.colpisciPostura(tgt, opts.post);
    if (src.kind === 'player' && src.lifesteal && m.dmg > 0 && !src.dead) this.heal(src, m.dmg * src.lifesteal / 100, 'silent');
    if (src.kind === 'player') { this.unicoColpo(src, tgt, { crit, dmg: m.dmg }, opts); this.animaFerito(src, tgt, m.dmg); }
    if (tgt.kind === 'player' && !tgt.dead) this.unicoSubito(tgt, src, m.dmg + (m.ab || 0));
    return { crit, dmg: m.dmg };
  }

  // Riduzioni dei danni subiti (effetti difensivi e scudi).
  mitigate(tgt, dmg, src) {
    if (tgt.kind !== 'player') return { dmg: tgt.riduzione ? Math.max(1, Math.round(dmg * (1 - tgt.riduzione))) : dmg };   // corazza di un boss
    if (tgt.dmgTaken) dmg = Math.max(1, Math.round(dmg * (1 + tgt.dmgTaken / 100)));
    if (tgt.pts && tgt.ch.via === 'montagna') dmg = Math.max(1, Math.round(dmg * (1 - this.motore(tgt).pietra * tgt.pts / 100)));      // le pietre attorno
    if (tgt.servi) dmg = Math.max(1, Math.round(dmg * (1 - (this.motore(tgt).servi || {}).para * tgt.servi.lista.length / 100)));      // gli scheletri si mettono in mezzo
    if (src && src.kind === 'mob' && tgt.dmgRed) dmg = Math.max(1, Math.round(dmg * (1 - tgt.dmgRed / 100)));
    const meno = this.segretoRiduce(tgt);
    if (meno) dmg = Math.max(1, Math.round(dmg * (1 - meno / 100)));
    let ab = 0;
    if (tgt.shield > 0 && tgt.shieldUntil > NOW()) {
      ab = Math.min(tgt.shield, dmg);
      tgt.shield -= ab; dmg -= ab;
      tgt.selfDirty = true;
    }
    return { dmg, ab };
  }

  applyDamage(tgt, dmg, src, threat = 1, servo = false) {
    if (tgt.kind === 'mob') {
      if (tgt.hp <= 0) return;
      tgt.lastActive = NOW();
      if (tgt.d.dummy) { tgt.hp = Math.max(1, tgt.hp - dmg); this.touch(tgt); if (src.kind === 'player') src.lastCombat = NOW(); return; }
      tgt.hp = Math.max(tgt.nonCade ? 1 : 0, tgt.hp - dmg);          // nonCade: Tegata, che prima fa una domanda (server/finale.js)
      this.touch(tgt);
      if (src.kind === 'player') {
        tgt.aggro.set(src.id, (tgt.aggro.get(src.id) || 0) + dmg * threat * (src.threat || 1));
        if (!tgt.target && tgt.state !== 'return') tgt.target = src.id;
        src.riparoFino = 0;          // appena entrato ma già all'attacco: niente più riparo
        if (!tgt.chiamato && !servo) { tgt.chiamato = true; this.chiamaBranco(tgt, src); }
        src.lastCombat = NOW();
      }
      if (tgt.d.stone && tgt.hp > 0) this.stoneWaves(tgt, src);
      if (tgt.hp <= 0) this.mobDie(tgt, src);
    } else if (tgt.kind === 'player') {
      if (tgt.dead || tgt.salvoFino > NOW()) return;
      tgt.hp = Math.max(tgt.immortale ? 1 : 0, tgt.hp - dmg);   // immortale: /immortale, per guardare i boss con calma
      tgt.lastCombat = NOW();
      if (tgt.rtype === 'ira' && dmg > 0) tgt.res = Math.min(tgt.rmax, tgt.res + dmg / tgt.maxHp * 60);
      tgt.resDirty = true;
      this.touch(tgt);
      if (src.kind === 'player') src.lastCombat = NOW();
      this.cartaBrucia(tgt);
      if (tgt.hp <= 0 && !this.unicoSalva(tgt) && !this.secondoRespiro(tgt)) this.playerDie(tgt, src);
    }
  }

  heal(q, amt, quiet) {
    if (q.dead) return;
    const before = q.hp;
    if (q.antiCuraUntil > NOW()) amt *= 1 - (q.antiCura || 0);   // ferita della furia di un boss
    q.hp = Math.min(q.maxHp, q.hp + amt);
    const v = Math.round(q.hp - before);
    if (q.kind === 'player') { q.resDirty = true; }
    this.touch(q);
    if (quiet === 'silent' || v <= 0) return;
    if (!quiet) this.fx(q, { k: 'heal', d: q.id, v });
    else this.send(q, { t: 'fx', k: 'heal', d: q.id, v, q: 1 });
  }

  stun(e, sec) {
    if (e.kind === 'player') {
      // rendimenti decrescenti: entro 15 s il secondo stordimento dura la metà, il terzo un quarto, poi immune
      // (la finestra dei 15 s riparte solo dagli stordimenti andati a segno: un tentativo respinto non la rinnova,
      // altrimenti in uno scontro lungo con più storditori l'immunità non finirebbe mai)
      const t0 = NOW();
      const n = t0 < (e.drUntil || 0) ? (e.drN || 0) + 1 : 0;
      sec *= [1, 0.5, 0.25][n] || 0;
      if (sec <= 0) return;
      e.drN = n; e.drUntil = t0 + 15000;
    }
    const until = NOW() + sec * 1000;
    if (e.d && (e.d.boss || e.d.stone || e.d.dummy)) return;
    e.stunUntil = Math.max(e.stunUntil || 0, until);
    if (e.kind === 'player') { this.send(e, { t: 'st', stun: Math.round(sec * 1000) }); if (e.casting) this.cancelCast(e); }
    this.fx(e, { k: 'stun', d: e.id, ms: Math.round(sec * 1000) });
  }

  // ------------------------------------------------------------ Postura (numeri in shared/postura.js)
  // Toglie Postura a un mostro; a zero lo Squilibra: stordito e vulnerabile, poi la Postura torna piena.
  colpisciPostura(m, punti) {
    if (m.kind !== 'mob' || !m.postMax || m.hp <= 0 || m.squilUntil) return;   // durante Squilibrio e recupero non cala
    const t = NOW();
    m.post = Math.max(0, m.post - punti);
    m.postHitAt = t;
    this.touch(m);
    if (m.post > 0) return;
    const ms = Math.round((m.d.boss ? POSTURA.durataBoss : POSTURA.durata) * 1000);
    m.squil = true; m.squilN++;
    m.squilUntil = t + ms;
    m.postBackAt = m.squilUntil + POSTURA.recupero * 1000;
    m.stunUntil = Math.max(m.stunUntil || 0, m.squilUntil);   // vale anche per boss e fantoccio, che ignorano gli stordimenti normali
    this.fx(m, { k: 'post', d: m.id, ms });
    this.gigantePiegato(m);
  }

  tickPostura(m, dt, t) {
    if (m.squilUntil) {
      if (m.squil && t >= m.squilUntil) { m.squil = false; this.touch(m); }
      if (t >= m.postBackAt) {
        // la tenacia alza la Postura massima a ogni Squilibrio
        m.postMax = Math.round(m.postBase * (1 + Math.min(POSTURA.tenaciaMax, m.squilN * POSTURA.tenacia)));
        m.post = m.postMax; m.squilUntil = 0; m.postBackAt = 0; m.postHitAt = t;
        this.touch(m);
      }
      return;
    }
    if (m.post < m.postMax && t - m.postHitAt > POSTURA.regenDopo * 1000) {
      const prima = Math.round(m.post / m.postMax * 100);
      m.post = Math.min(m.postMax, m.post + m.postMax * POSTURA.regenPct / 100 * dt);
      if (Math.round(m.post / m.postMax * 100) !== prima) this.touch(m);
    }
    // fuori dal combattimento da un po': la tenacia si azzera
    if (m.squilN && m.post >= m.postMax && t - m.lastActive > 20000) { m.squilN = 0; m.postMax = m.post = m.postBase; this.touch(m); }
  }

  slow(e, sec) {
    e.slowUntil = Math.max(e.slowUntil || 0, NOW() + sec * 1000);
    this.fx(e, { k: 'aff', d: e.id, a: '__lento', ms: Math.round(sec * 1000) });
    if (e.kind === 'player') this.send(e, { t: 'st', slow: Math.round(sec * 1000) });
  }

  mobDie(m, killer) {
    if (killer && killer.kind === 'player') this.giveRes(killer, BONUS_RISORSA.kill);
    this.uccisione(m, killer);
    this.lasciaLumi(m); this.scoppiaMorto(m);          // chi cade carico scoppia addosso agli altri (server/mano.js)
    this.viaMorte(m, killer);
    this.unicoMorte(m, killer);
    this.animaMorte(m);
    this.segretiMorte(m);
    this.incontroMorte(m);
    m.hp = 0; m.removeAt = NOW() + 2500; this.touch(m);
    this.fx(m, { k: 'die', d: m.id });
    const d = m.d;
    let total = 0;
    for (const v of m.aggro.values()) total += v;
    // il danno di un gruppo conta come un'unica quota, divisa tra i membri vicini (+10% per ogni compagno)
    const shares = new Map();
    let top = null, tv = -1;
    for (const [pid, v] of m.aggro) {
      const p = this.ents.get(pid);
      if (!p || p.kind !== 'player') continue;
      if (v > tv && !p.dead) { tv = v; top = p; }
      const key = p.party ? 'g' + p.party : 'p' + p.id;
      const sh = shares.get(key) || { dmg: 0, party: p.party ? this.parties.get(p.party) : null, solo: p };
      sh.dmg += v; shares.set(key, sh);
    }
    if (!top && killer && killer.kind === 'player') top = killer;
    const near = (q) => q && q.kind === 'player' && q.online && !q.dead && dist(q, m) <= 80;
    const groupOf = (q) => {
      const party = q && q.party ? this.parties.get(q.party) : null;
      return party ? party.members.map(id => this.ents.get(id)).filter(near) : (near(q) ? [q] : []);
    };
    for (const sh of shares.values()) {
      const members = sh.party ? sh.party.members.map(id => this.ents.get(id)).filter(near) : (near(sh.solo) ? [sh.solo] : []);
      if (!members.length) continue;
      const pool = d.exp * (total > 0 ? sh.dmg / total : 1) * this.cfg.rates.exp * (1 + 0.1 * (members.length - 1));
      const maxL = Math.max(...members.map(q => q.lvl));
      for (const q of members) {
        const gap = maxL - q.lvl > 15 ? 0.2 : 1; // niente "trasporto" di personaggi molto più bassi
        const got = Math.max(1, Math.round(pool / members.length * expMod(q.lvl, d.lvl) * gap * (1 + (q.expPct || 0) / 100) * this.casataEsp(q, members)));
        this.gainExp(q, got);
        if (q.mounted) this.gainHorseExp(q, pool / members.length * HORSE.expShare);
        if (!m.inst && !d.dummy) this.sete(q, m, Math.min(1, expMod(q.lvl, d.lvl)) * gap * (d.bott ?? 1));      // prima o poi un'arma leggendaria (server/anime.js)
      }
    }
    if (top && d.tael) {
      const amt = Math.round(randi(d.tael[0], d.tael[1]) * this.cfg.rates.tael * (1 + (top.taelPct || 0) / 100));
      // in gruppo si divide quello che il mostro aveva, senza crearne: prima «almeno 1 a testa» e l'arrotondamento facevano uscire più tael di quanti ce n'erano
      // (3 tael in cinque diventavano 5). Quello che avanza dalla divisione va uno a testa, a turno.
      const members = groupOf(top), n = members.length, tutto = Math.max(1, amt), base = n ? Math.floor(tutto / n) : 0, party = top.party ? this.parties.get(top.party) : null;
      let avanza = n ? tutto - base * n : 0;
      const da = party && n > 1 ? (party.turnoTael = ((party.turnoTael || 0) + 1) % n) : 0;
      for (let k = 0; k < n; k++) {
        const q = members[(da + k) % n], each = base + (avanza > 0 ? 1 : 0);
        if (avanza > 0) avanza--;
        if (each > 0) { q.ch.tael += each; q.selfDirty = true; this.send(q, { t: 'gain', tael: each }); }
      }
    }
    if (top && !d.dummy) this.casataFatto(groupOf(top), d.stone ? ONORI.obelisco : 0, d.stone ? { obelischi: 1 } : { caccia: 1 });          // server/casata.js
    if (top) this.cuoioMorte(m, groupOf(top));           // il cuoio, per i Conciatori (server/mestieri.js)
    this.missioniMorte(m, killer);   // server/missioni.js
    this.luoghiMorte(m, killer);     // il custode di un rito (server/luoghi.js)
    if (d.mondo) this.bossMondoMorto(m, top);   // boss del mondo: premi personali a chi ha partecipato (server/altolivello.js)
    if (m.inst) { this.trialMobDied(m); m.aggro.clear(); m.target = null; m.dots = []; m.debuffs = []; return; }
    const source = d.boss ? 'boss' : d.stone ? 'stone' : 'mob';
    const dmul = this.cfg.rates.drop * (1 + ((top && top.dropPct) || 0) / 100) * (d.bott ?? 1);
    for (const [id, ch, mn = 1, mx = 1] of d.drops || []) {
      if (Math.random() < ch * dmul) this.spawnDrop(id, randi(mn, mx), m.x, m.z, top ? top.id : 0, source);
    }
    // in gruppo i pezzi della classe vanno a turno ai compagni vicini (non sempre a chi fa più danni)
    const vicini = groupOf(top), party = top && top.party ? this.parties.get(top.party) : null;
    const perChi = party && vicini.length > 1 ? vicini[(party.turnoBottino = (party.turnoBottino || 0) + 1) % vicini.length] : top;
    if (!d.mondo) this.extraDrops(m, top, perChi);
    if (m.spawner) this.programmaRinascita(m);
    if (d.boss && !d.mondo) this.broadcast({ t: 'notice', m: `${top ? top.name : 'Un eroe'} ha sconfitto ${d.name}!` });
    m.aggro.clear(); m.target = null; m.dots = []; m.debuffs = [];
  }

  gainHorseExp(p, amt) {
    const h = p.ch.horse;
    if (!h || h.lvl >= HORSE.maxLevel) return;
    h.exp += amt;
    let up = false;
    while (h.lvl < HORSE.maxLevel && h.exp >= HORSE.need(h.lvl)) { h.exp -= HORSE.need(h.lvl); h.lvl++; up = true; }
    if (up) {
      const name = HORSE.names[HORSE.tierOf(h.lvl)];
      this.send(p, { t: 'notice', m: `Il tuo destriero è salito al livello ${h.lvl}!` });
      const unlocked = (MOUNT_SKILLS[p.cls] || []).filter(s => SKILLS[s].hlvl === h.lvl).map(s => SKILLS[s].name);
      if (unlocked.length) this.sys(p, `Nuova tecnica a cavallo: ${unlocked.join(', ')}`);
      if (h.lvl === 10 || h.lvl === 20) this.sys(p, `Il tuo cavallo è diventato un ${name}!`);
      this.recalc(p); p.vis++; this.touch(p);
    }
    p.selfDirty = true;
  }

  // Sale o scende dal destriero (salire richiede 1,5 s fermi).
  onMount(p) {
    if (p.dead) return;
    if (p.mounted) { p.mounted = false; this.recalc(p); p.vis++; this.touch(p); return; }
    if (p.fiamma) return this.err(p, 'La fiamma si porta a piedi');
    if (p.aPiedi && p.aPiedi.fino > NOW()) return this.err(p, p.aPiedi.perche);
    if (!p.ch.horse) return this.err(p, `Non hai un destriero: parla con lo Stalliere del villaggio (dal livello ${HORSE.minLevel})`);
    if (p.casting) this.cancelCast(p);
    p.mountUntil = NOW() + HORSE.mountMs;
    p.mountX = p.x; p.mountZ = p.z;
    this.send(p, { t: 'cast', s: '__mount', ms: HORSE.mountMs, gcd: 0 });
  }

  gainExp(p, amt) {
    if (this.barraFerma(p)) return;
    const prima = p.lvl;
    p.ch.exp += amt;
    if (amt) this.send(p, { t: 'gain', exp: amt });
    let up = false;
    while (p.lvl < MAX_LEVEL && p.ch.exp >= expToNext(p.lvl)) {
      if (p.lvl === MAX_LEVEL - 1 && !this.puoUltimo(p)) { p.ch.exp = expToNext(p.lvl); this.avvisaBarra(p); break; }          // l'ultimo livello lo dà la campana (server/ultimo.js)
      p.ch.exp -= expToNext(p.lvl);
      p.lvl++; p.ch.lvl = p.lvl;
      p.ch.statPts += 3; p.ch.skillPts += 1;
      up = true;
    }
    if (up) {
      this.recalc(p);
      p.hp = p.maxHp;
      if (p.rtype === 'mana') p.res = p.rmax;
      this.touch(p);
      this.fx(p, { k: 'lvl', s: p.id, u: p.lvl === MAX_LEVEL ? 1 : undefined });          // u: l'ultimo (salita.gd)
      this.send(p, { t: 'notice', m: `Sei salito al livello ${p.lvl}!` });
      this.autoQuickbar(p, true);
      this.missioniLivello(p, prima);   // avviso con ciò che si sblocca, missioni del nuovo livello
    }
    p.selfDirty = true;
  }

  playerDie(p, killer) {
    p.dead = true; p.hp = 0; p.deadAt = NOW();
    p.buffs = []; p.hots = []; p.dots = []; p.waves = []; p.scie = []; p.debuffs = []; this.viaPulisci(p); this.manoPulisci(p); this.spegniAnime(p); this.segretiPulisci(p); p.lumi = []; p.slancio = 0; p.casting = null; p.shield = 0; p.serie = 0;
    if (p.aura) { p.aura = null; this.fx(p, { k: 'aura', s: p.id, a: '' }); }
    p.mounted = false; p.mountUntil = 0; p.vis++;
    this.recalc(p);
    this.touch(p); p.selfDirty = true;
    let lost = 0;
    if (killer.kind === 'mob' && !this.inArena(p) && !(p.inst && (this.instances.get(p.inst) || {}).inc)) {
      lost = Math.min(p.ch.exp, Math.floor(expToNext(p.lvl) * 0.03));
      p.ch.exp -= lost;
    } else if (killer.kind === 'player' && !this.uccisioneArena(killer, p)) {
      this.broadcast({ t: 'sys', m: `${killer.name} (${KINGDOMS[killer.kingdom].short}) ha sconfitto ${p.name} (${KINGDOMS[p.kingdom].short}).` });
    }
    this.fx(p, { k: 'die', d: p.id });
    if (p.inst) { const inst = this.instances.get(p.inst); if (inst && !inst.done) inst.deaths++; if (inst && inst.inc) this.incursioneCaduto(p, inst); }
    this.luoghiCaduto(p);   // i favori dei luoghi si perdono cadendo
    p.racc = null;
    const falo = this.faloPerRinascere(p);
    this.send(p, { t: 'dead', by: killer.name || 'sconosciuto', lost, falo: falo ? falo.name : null });
  }

  respawn(p, mode) {
    if (!p.dead) return;
    if (p.inst && (this.instances.get(p.inst) || {}).inc) return;   // in un'incursione rimettono in piedi solo i compagni, o il re garante
    const el = NOW() - p.deadAt;
    if (this.inArena(p)) {
      if (el < 3000) return;
      this.rinasciInArena(p);   // nell'arena si rinasce sempre a una porta
    } else if (mode === 'falo' && this.faloPerRinascere(p)) {
      // al fuoco scelto (server/luoghi.js): come al villaggio, ma accanto alle braci
      if (el < 3000) return;
      const f = this.faloPerRinascere(p);
      p.x = f.x + Math.sin(f.r) * 2.4; p.z = f.z + Math.cos(f.r) * 2.4; p.hp = p.maxHp;
      if (p.rtype === 'mana') p.res = p.rmax;
    } else if (mode === 'here') {
      if (el < 8000) return;
      p.hp = Math.round(p.maxHp * 0.5);
      if (p.rtype === 'mana') p.res = Math.round(p.rmax * 0.5);
    } else {
      if (el < 3000) return;
      const inst = p.inst ? this.instances.get(p.inst) : null;
      const sp = inst ? this.puntoRinascita(inst) : villageSpawn(p.kingdom);
      p.x = sp.x; p.z = sp.z; p.hp = p.maxHp;
      if (p.rtype === 'mana') p.res = p.rmax;
    }
    p.dead = false; p.lastCombat = 0;
    this.touch(p); p.selfDirty = true;
    this.eccoQui(p, { alive: 1 });
  }

  clampPos(p, x, z) {
    const inst = p.inst ? this.instances.get(p.inst) : null;
    if (inst) return [clamp(x, inst.ox + inst.dg.boundsMin[0], inst.ox + inst.dg.boundsMax[0]), clamp(z, inst.oz + inst.dg.boundsMin[1], inst.oz + inst.dg.boundsMax[1])];
    const inMappa = this.limitaPosMappa(x, z);
    if (inMappa) return inMappa;
    return [clamp(x, -PLAY_LIMIT, PLAY_LIMIT), clamp(z, -PLAY_LIMIT, PLAY_LIMIT)];
  }

  // Le specie che vivono nella mappa in cui sta `p` (quelle dei tre regni, o quelle di una mappa lontana): chi arriva le prepara prima di incontrarle, sennò la
  // prima di ognuna ferma il suo gioco per un istante. Nelle Prove e nelle incursioni niente: chi c'è lo si vede entrando.
  specieDi(p) {
    if (p.inst) return [];
    const mappa = mappaAt(p.x, p.z) || 'regni';
    this._specie ||= new Map();
    if (!this._specie.has(mappa)) {
      const s = new Set();
      for (const e of this.ents.values()) if (e.kind === 'mob' && (mappaAt(e.x, e.z) || (e.x < DUNGEON_X ? 'regni' : '')) === mappa) s.add(e.type);
      this._specie.set(mappa, [...s]);
    }
    return this._specie.get(mappa);
  }

  teleport(p, x, z) {
    const da = { x: p.x, z: p.z };
    [p.x, p.z] = this.clampPos(p, x, z);
    if (dist(p, da) > 40) this.spegniAnime(p);
    const inst = p.inst ? this.instances.get(p.inst) : null;
    if (inst) [p.x, p.z] = this.liberoProva(inst, p.x, p.z);   // dentro una Prova: mai dentro un muro
    this.touch(p);
    this.eccoQui(p);
    if (mappaAt(p.x, p.z) !== mappaAt(da.x, da.z)) this.send(p, { t: 'specie', l: this.specieDi(p) });
  }

  // ------------------------------------------------------------ azioni del giocatore
  handle(p, msg) {
    switch (msg.t) {
      case 'move': return this.onMove(p, msg);
      case 'atk': return this.onAttack(p, msg.id);
      case 'skill':
        if (typeof msg.s !== 'string') return;                                    // (una lista col nome dentro passava, e arrivava tale e quale ai vicini)
        if (Number.isFinite(+msg.r) && msg.r !== null && Math.abs(+msg.r) < 1000 && !p.dead) p.r = +msg.r;   // direzione del Passo di Luce
        p.vista = Number.isFinite(+msg.v) && msg.v !== null ? +msg.v : NaN;                        // dove sta la sua visuale (la mandano i finali: server/giganti.js, scendeDa)
        return this.onSkill(p, msg.s, msg.id);
      case 'chat': return this.onChat(p, msg.m);
      case 'segnala': return this.segnala(p, msg.m, msg.info);   // il client ci aggiunge da sé fotogrammi, qualità e scheda video
      case 'rapporto': return this.rapporto(p, msg.err, msg.info);
      case 'pick': return this.onPickup(p, msg.id, msg.da === 1);
      case 'use': return this.onUse(p, msg.i | 0);
      case 'mv': return this.onMoveItem(p, msg.a, msg.b);
      case 'drop': return this.onDropItem(p, msg.i | 0);
      case 'stat': return this.onStat(p, msg.s);
      case 'skup': return this.onSkillUp(p, msg.s);
      case 'via': return this.onVia(p, msg.v);
      case 'segreto': return this.onSegreto(p, String(msg.id || ''), !!msg.rit);             // un Segreto della Via (server/segreti.js)
      case 'passi': if (p.ch.passi !== undefined && Number.isInteger(msg.n)) p.ch.passi |= msg.n & 1023; return;
      case 'qb': return this.onQuickbar(p, msg.i | 0, msg.v);
      case 'npc': return this.onNpc(p, msg.id);
      case 'mis': return this.onMissione(p, msg);
      case 'buy': return this.onBuy(p, msg.npc, msg.it, msg.n | 0);
      case 'sell': return this.onSell(p, msg.npc, msg.i | 0);
      case 'up': return this.onUpgrade(p, msg.npc, msg.i | 0, !!msg.seal, !!msg.lam);
      case 'salvage': return this.onSalvage(p, msg.npc, msg.i | 0);
      case 'travaso': return this.onTravaso(p, msg.npc, msg.i | 0, msg.da | 0);      // l'anima di un'arma in un'altra (server/anime.js)
      case 'apply': return this.onApply(p, msg.i | 0, msg.tgt);
      case 'combine': return this.onCombine(p, msg.i | 0);
      case 'respawn': return this.respawn(p, msg.mode);
      case 'cancel': if (p.casting) this.cancelCast(p); if (p.mountUntil) { p.mountUntil = 0; this.send(p, { t: 'castend', ok: 0 }); } return;
      case 'mount': return this.onMount(p);
      case 'trial': return this.onTrial(p, msg.npc, msg.a, msg.p);
      case 'tleave': return this.leaveTrial(p);
      case 'inc': return this.onIncursione(p, msg);                   // la firma contro gli Esattori (server/incursioni.js)
      case 'stable': return this.onStable(p, msg.npc, msg.a);
      case 'viaggio': return this.onViaggio(p, msg);
      case 'casata': return this.onCasata(p, msg);      // server/casata.js
      case 'merc': return this.onMercato(p, msg);       // server/mercato.js
      case 'mest': return this.onMestiere(p, msg);      // server/mestieri.js
      case 'gua': return this.onGuardaroba(p, msg);     // server/guardaroba.js
      case 'incontro': return this.onIncontro(p, msg);          // le missioni in cui succede qualcosa (server/incontri.js)
      case 'campana': return this.onCampana(p);         // la campana del villaggio (server/finale.js)
      case 'alto': return this.onAltoLivello(p, msg);   // titoli, negozio dell'onore, imprese (server/altolivello.js)
      case 'pinv': return this.onPartyInvite(p, msg.id ? this.ents.get(msg.id) : this.playerByName(msg.n));
      case 'preply': return this.onPartyReply(p, !!msg.ok);
      case 'pleave': return this.leaveParty(p);
      case 'pkick': return this.onPartyKick(p, msg.id);
      case 'scambio': case 'dep': case 'amico': case 'amici': case 'ordina': case 'vendi_comuni': return this.sociale(p, msg);   // server/sociale.js
    }
  }

  // Chi viene spostato dal server (uno scatto, un viaggio, un passo rifiutato) riceve un numero nuovo, e lo ridice con ogni passo. Quelli partiti prima che lo sapesse portano il numero
  // vecchio e non contano: sennò, con una linea da 100 ms, dopo ogni scatto il server lo rivedeva dov'era prima e lo tirava indietro.
  eccoQui(p, altro) {
    p.arrivi++; p.arrivoDa = NOW();
    this.send(p, { t: 'pos', x: r1(p.x), z: r1(p.z), n: p.arrivi, ...altro });
  }

  onMove(p, msg) {
    if (p.dead) return;
    const t = NOW();
    if (msg.n !== undefined && msg.n !== p.arrivi) { if (t - p.arrivoDa > 2000) this.eccoQui(p); return; }      // (chi dopo due secondi non lo sa ancora lo risente)
    if (t < (p.spintoFino || 0)) return;                             // il vento di Omote lo sta portando
    const x = +msg.x, z = +msg.z;
    if (!Number.isFinite(x) || !Number.isFinite(z)) return;
    const da = Math.max(0, (t - p.lastMoveAt) / 1000), dt = Math.min(1.5, da), quanto = Math.hypot(x - p.x, z - p.z);
    p.lastMoveAt = t;
    // La strada che può aver fatto è quella del tempo passato (un quinto in più, per gli orologi e la Rapidità appena finita), e se ne mette da parte fino a quattro secondi: una linea che
    // singhiozza consegna i passi tutti insieme. Contato solo passo per passo (`maxD`), chi ne mandava tanti e piccoli correva dodici volte più veloce.
    p.strada = Math.min(p.speed * SCORTA_PASSI_S + 3, p.strada + p.speed * 1.2 * da);
    if (p.stunUntil > t) return this.eccoQui(p);
    const maxD = p.speed * Math.max(dt, 0.12) * 1.6 + 1.2;
    if (quanto > maxD || (quanto > p.strada && !p.gm)) return this.eccoQui(p);      // (un Game Master si sposta già come vuole: le prove attraversano le sale di corsa)
    p.strada -= quanto;
    // dentro una Prova i muri valgono anche per il server (server/prove.js)
    if (p.inst && !this.passoLecitoProva(p, x, z)) return this.eccoQui(p);
    [p.x, p.z] = this.clampPos(p, x, z);
    if (Number.isFinite(+msg.r) && Math.abs(+msg.r) < 1000) p.r = +msg.r;
    if (p.casting && !SKILLS[p.casting.sid].mobile && Math.hypot(p.x - p.casting.x, p.z - p.casting.z) > 0.35) this.cancelCast(p);
    if (p.mountUntil && Math.hypot(p.x - p.mountX, p.z - p.mountZ) > 0.35) { p.mountUntil = 0; this.send(p, { t: 'castend', ok: 0 }); }
    this.touch(p);
  }

  // ------------------------------------------------------------ Slancio e risorsa dinamica
  // Un colpo a segno vale tante tacche quanto pesa (una tecnica circa una, un attacco normale quasi due): la parte che avanza
  // resta per il prossimo.
  // Con la Via, coi soli colpi si arriva a MANO.daSole tacche: le ultime le guadagna chi gioca bene (server/mano.js).
  gainSlancio(p, quanto = 1) {
    const tetto = !p.ch.via || quanto >= SLANCIO.max ? SLANCIO.max : MANO.daSole;
    if (p.slancio >= tetto) return this.tieniSlancio(p);
    const old = p.slancio, tot = p.slancio + p.slancioResto + quanto;
    p.slancio = Math.min(tetto, Math.floor(tot));
    p.slancioResto = p.slancio < tetto ? tot - p.slancio : 0;
    p.slancioUntil = NOW() + SLANCIO.windowMs;
    if (p.slancio !== old) { this.recalc(p); p.resDirty = true; }
  }

  // Risorsa generata giocando: cresce con lo Slancio; per il Mana i punti valgono un quarto, in % del massimo.
  giveRes(p, amount) {
    if (!amount || p.dead) return;
    const v = amount * (1 + p.slancio * SLANCIO.genPct / 100);
    p.res = Math.min(p.rmax, p.res + (p.rtype === 'mana' ? p.rmax * v * 0.25 / 100 : v));
    p.resDirty = true;
  }

  onAttack(p, id) {
    if (p.dead) return;
    const t = NOW();
    if (p.stunUntil > t) return;
    if (p.casting && CLASSES[p.cls].autoMagic) return;
    const e = this.ents.get(id);
    if (!this.canAttack(p, e)) return;
    if (t < p.nextAttack - ANTICIPO_MS) return;
    if (dist(p, e) > p.range + 2 + this.radiusOf(e)) return;
    p.nextAttack = Math.max(t, p.nextAttack) + p.aspd;   // chi arriva in anticipo non accorcia il ritmo: il colpo dopo si conta da quando toccava questo
    p.lastCombat = t;
    // tutto ciò che un colpo dà (danni, risorsa dal critico, Slancio) va a peso: al secondo rende sempre lo stesso
    const peso = p.pesoColpo;
    const base = (CLASSES[p.cls].autoMagic ? p.matk * 0.8 : p.atk) * peso * (1 + (p.dmgPct + this.viaPct(p, SKILLS.auto || {}, e)) / 100) * (1 + this.vulnFrom(e, p) / 100);
    const wt = p.ch.equip.weapon ? ITEMS[p.ch.equip.weapon.id].wt : 'fists';
    const r = this.hit(p, e, base, { auto: wt === 'bow' ? 2 : wt === 'staff' ? 3 : 1, sk: 'auto' });
    const ar = CLASSES[p.cls].autoRes;
    if (r.miss) return;
    if (ar) this.giveRes(p, ar * p.aspd / 1000);
    if (r.crit) this.giveRes(p, BONUS_RISORSA.crit * peso);
    this.gainSlancio(p, peso);
  }

  // ------------------------------------------------------------ motore delle abilità
  // `fra`: era solo presto, e di quanto (il client la richiede da sé al momento giusto)
  skfail(p, sid, m, fra) { if (m) this.err(p, m); this.send(p, { t: 'skfail', s: sid, g: fra ? Math.round(fra) : undefined }); }

  hasBuffWith(p, key, sid) { return p.buffs.some(b => { const d = BUFFS[b.id]; return d[key] && d[key].includes(sid); }); }

  costOf(p, sk) {
    if (!sk.cost) return 0;
    if (this.hasBuffWith(p, 'free', sk.id)) return 0;
    if (sk.finale && p.buffs.some(b => BUFFS[b.id].finaleGratis)) return 0;   // Occasione
    if (sk.ruolo === 'accumulo' && p.buffs.some(b => BUFFS[b.id].risveglio && BUFFS[b.id].risveglio.gratis)) return 0;   // Risveglio
    let c = sk.cost;
    for (const b of p.buffs) { const cm = BUFFS[b.id].costMod; if (cm && cm[sk.id]) c += cm[sk.id]; }
    c = Math.max(0, c);
    return p.rtype === 'mana' ? Math.round(p.rmax * c / 100) : c;
  }

  vulnFrom(tgt, p) {
    let v = 0;
    const t = NOW();
    for (const d of tgt.debuffs || []) if (d.src === p.id && d.until > t) v += d.vuln || 0;
    return v;
  }

  isBehind(p, tgt) {
    const fx = Math.sin(tgt.r || 0), fz = Math.cos(tgt.r || 0);
    const dx = p.x - tgt.x, dz = p.z - tgt.z, l = Math.hypot(dx, dz) || 1;
    return (fx * dx + fz * dz) / l < -0.25;
  }

  // Chi sta giocando un incontro nel mondo aperto (server/incontri.js): i branchi della zona non lo vedono (`quietoFino`), e i suoi colpi che si allargano o rimbalzano non vanno a svegliarli. Chi lo sta già combattendo sì.
  // Vale solo a incontro cominciato: chi è ancora lì attorno a cacciare deve colpire tutti come sempre.
  nonCEntra(p, e) { return p.inIncontroFino > NOW() && e.kind === 'mob' && !e.inc && !e.d.boss && e.target !== p.id && !e.aggro.has(p.id); }
  hostilesAround(p, cx, cz, rad) {
    const out = [];
    for (const e of this.ents.values()) {
      if (this.nonCEntra(p, e)) continue;
      if ((e.kind === 'mob' || e.kind === 'player') && this.canAttack(p, e) && Math.hypot(e.x - cx, e.z - cz) <= rad + this.radiusOf(e)) out.push(e);
    }
    return out;
  }

  // Nemici entro `larg` metri dal segmento (x1,z1)-(x2,z2): cariche che travolgono, onde che corrono dritte.
  hostilesLinea(p, x1, z1, x2, z2, larg) {
    const out = [], dx = x2 - x1, dz = z2 - z1, l2 = dx * dx + dz * dz || 1e-6;
    for (const e of this.ents.values()) {
      if ((e.kind !== 'mob' && e.kind !== 'player') || !this.canAttack(p, e) || this.nonCEntra(p, e)) continue;
      const k = clamp(((e.x - x1) * dx + (e.z - z1) * dz) / l2, 0, 1);
      if (Math.hypot(e.x - (x1 + dx * k), e.z - (z1 + dz * k)) <= larg + this.radiusOf(e)) out.push(e);
    }
    return out;
  }

  friendly(p, target, range) {
    return (target && target.kind === 'player' && this.alleato(p, target) && !target.dead && dist(target, p) <= range + 2) ? target : p;
  }

  // L'alleato del regno con meno vita (in %) entro il raggio, sé compreso: bersaglio delle cure quando si ha un nemico selezionato.
  piuFerito(p, raggio) {
    let best = p, bv = p.hp / p.maxHp;
    for (const q of this.players) {
      if (q === p || !this.alleato(p, q) || q.dead || dist(q, p) > raggio) continue;
      const v = q.hp / q.maxHp;
      if (v < bv) { bv = v; best = q; }
    }
    return best;
  }

  // Controlla se l'abilità può partire ora; restituisce { target } oppure { err }.
  checkSkill(p, sk, lvl, tid) {
    const t = NOW();
    if (sk.req) {
      const w = p.ch.equip.weapon;
      if (!w || ITEMS[w.id].wt !== sk.req) return { err: sk.req === 'bow' ? 'Serve un arco equipaggiato' : 'Servono dei pugnali equipaggiati' };
    }
    if (this.costOf(p, sk) > p.res + 0.001) return { err: `${RESOURCES[p.rtype].name} insufficiente` };
    if (sk.sup && NOW() < (p.supAt || 0)) return { err: 'La Tecnica Suprema non è ancora pronta' };
    if (sk.ptsCost && p.pts < sk.ptsCost && !p.buffs.some(b => b.id === 'occasione')) return { err: `Servono ${sk.ptsCost} ${(CLASSES[p.cls].pts || {}).name || 'punti'}` };
    if (sk.spend && sk.type !== 'heal_aoe' && p.pts < (sk.minPts || 1)) return { err: `Servono almeno ${sk.minPts || 1} ${(CLASSES[p.cls].pts || {}).name || 'punti'}` };
    const target = tid ? this.ents.get(tid) : null;
    const range = Math.max(sk.range === 'weapon' ? p.range : (sk.range || 0), this.portaDi(p, sk, target));
    const suo = this.viaControlla(p, sk, target);
    if (suo) return suo;
    switch (sk.type) {
      case 'strike': case 'aoe_target': case 'debuff': case 'taunt': {
        if (!this.canAttack(p, target)) return { err: 'Nessun bersaglio valido' };
        if (dist(p, target) > range + 2 + this.radiusOf(target)) return { err: 'Bersaglio troppo lontano' };
        if (sk.execute && target.hp / target.maxHp > sk.execute) return { err: `Il bersaglio deve essere sotto il ${Math.round(sk.execute * 100)}% di vita` };
        if (sk.type === 'taunt' && target.kind !== 'mob') return { err: 'Puoi sfidare solo i mostri' };
        return { target };
      }
      case 'heal_target': case 'hot_target': case 'shield': case 'heal_aoe': {
        const amico = target && target.kind === 'player' && this.alleato(p, target) && !target.dead && dist(target, p) <= (range || 20) + 2;
        return { target: amico ? target : (sk.finale ? this.piuFerito(p, range || 20) : p) };
      }
      default:
        return { target: null };
    }
  }

  onSkill(p, sid, tid) {
    const sk = this.tecnicaDi(p, sid);
    if (!sk || p.dead) return;
    const t = NOW();
    const lvl = this.lvlOf(p, sid);
    if (p.mounted && !sk.mount) return this.skfail(p, sid, 'Scendi da cavallo per usare le tecniche della tua classe ({cavalcatura})');
    if (!lvl) return this.skfail(p, sid, sk.mount ? (sk.cls !== p.cls ? 'Questa tecnica a cavallo è di un\'altra classe' : p.mounted ? `Il destriero deve essere di livello ${sk.hlvl}` : 'Le tecniche a cavallo si usano in sella ({cavalcatura})') : 'Non conosci ancora questa abilità');
    if (p.stunUntil > t) return this.skfail(p, sid, 'Stordimento: aspetta che passi');
    if ((p.cds[sid] || 0) > t + 150) return this.skfail(p, sid, 'Abilità in ricarica');
    if (!sk.offgcd && p.casting && p.casting.until - t <= CODA_LANCIO_MS && p.gcdUntil <= p.casting.until + 150) { p.casting.dopo = [sid, tid]; return; }
    if (!sk.offgcd && (p.gcdUntil > t + 150 || p.casting)) return this.skfail(p, sid, '', Math.max(p.gcdUntil, p.casting ? p.casting.until : 0) - t);
    if (this.animaPrima(p, sid, tid)) return;                      // la si è ripremuta mentre è ancora accesa (server/anime.js)
    const chk = this.checkSkill(p, sk, lvl, tid);
    if (chk.err) return this.skfail(p, sid, chk.err);
    // porterebbe in mezzo a uno scoppio, e attorno al boss non c'è un posto pulito: il colpo aspetta, e parte appena è passato (lo ripete il client)
    const aspetta = this.daAspettare(p, sk, chk.target || (tid && this.ents.get(tid)));
    if (aspetta > 0) return this.send(p, { t: 'aspetta', s: sid, id: tid, ms: Math.round(aspetta) });
    let gcd = sk.offgcd ? 0 : this.gcdMs(p);
    if (gcd) { p.gcdUntil = Math.max(t, p.gcdUntil) + gcd; gcd = Math.round(p.gcdUntil - t); }   // chi arriva in anticipo non accorcia il ritmo: il tempo si conta da quando toccava a questa
    const svegliaIst = (sk.ruolo === 'accumulo' || sk.base) && p.buffs.some(b => BUFFS[b.id].risveglio && BUFFS[b.id].risveglio.istantanei);
    if (sk.cast && !svegliaIst && !this.hasBuffWith(p, 'instant', sid)) {
      const { ms, peso } = this.ritmoTecnica(p, sk.cast);
      p.casting = { sid, tid, until: t + ms, x: p.x, z: p.z, peso };
      this.send(p, { t: 'cast', s: sid, ms, gcd });
      this.fx(p, { k: 'cast', s: p.id, sk: sid, ms });
      return;
    }
    this.resolveSkill(p, sid, tid, gcd);
  }

  // Il bersaglio è caduto mentre si lanciava (l'ha finito un compagno, o un servo): il colpo passa al più vicino che ce l'ha con chi lancia.
  chiRestaDi(p, c) {
    const sk = this.tecnicaDi(p, c.sid), e = this.ents.get(c.tid);
    if (!['strike', 'aoe_target'].includes(sk.type) || !c.tid || (e && this.canAttack(p, e))) return c.tid;
    let scelto = c.tid, min = typeof sk.range === 'number' ? sk.range : 15;
    for (const m of this.hostilesAround(p, p.x, p.z, min)) {
      if (m.kind !== 'mob' || m.d.stone || !m.aggro.has(p.id)) continue;
      const d = dist(p, m);
      if (d < min) { min = d; scelto = m.id; }
    }
    return scelto;
  }

  cancelCast(p) {
    p.casting = null;
    p.gcdUntil = Math.min(p.gcdUntil, NOW());
    this.send(p, { t: 'castend', ok: 0 });
    this.fx(p, { k: 'castend', s: p.id });
  }

  applyDot(p, target, sk, lvl, n, base, pct) {
    const t = NOW();
    const dur = (sk.dot.durPerPt ? sk.dot.durPerPt * Math.max(1, n) : sk.dot.dur) * 1000;
    const every = sk.dot.every * 1000;
    const tick = Math.max(1, Math.round(base * skillVal(sk.dot.mult, lvl) * (1 + pct / 100) * 60 / (60 + target.def)));
    const ex = target.dots.find(d => d.src === p.id && d.sid === sk.id);
    if (ex) {
      const carry = Math.min(Math.max(0, ex.until - t), dur * 0.3);
      ex.dmg = tick; ex.until = t + dur + carry;
      this.send(p, { t: 'dot', d: target.id, s: sk.id, ms: ex.until - t });
      this.fx(target, { k: 'aff', d: target.id, a: sk.id, ms: ex.until - t });
    } else {
      target.dots.push({ src: p.id, sid: sk.id, dmg: tick, every, next: t + every, until: t + dur });
      this.send(p, { t: 'dot', d: target.id, s: sk.id, ms: dur });
      this.fx(target, { k: 'aff', d: target.id, a: sk.id, ms: dur });   // a tutti i vicini: l'effetto si vede sul nemico
    }
  }

  // ---- Marchi dell'Ombra: stanno sul nemico, per chi li ha incisi (shared/data.js, CLASSES.ombra.marchi)
  marchiDi(e, p) {
    const m = e && e.marchi && e.marchi[p.id];
    return m && m.until > NOW() ? m.n : 0;
  }

  mettiMarchi(p, e, k, lvl = 1) {
    const M = this.segniDella(p);
    if (!M || !k || !this.canAttack(p, e)) return;
    if (M.tipo === 'filo' && !this.marchiDi(e, p)) this.filiLiberi(p, e);
    const n = Math.min(M.max, this.marchiDi(e, p) + k);
    (e.marchi || (e.marchi = {}))[p.id] = { n, until: NOW() + M.dur * 1000 };
    this.fx(e, { k: 'marchi', d: e.id, s: p.id, n, ms: M.dur * 1000, ti: M.tipo });
    // Via dei Pugnali: ogni Marchio avvelena
    const mae = this.maestria(p);
    if (mae.veleno) this.applyDot(p, e, { id: 'veleno', dot: mae.veleno }, lvl, 0, p.atk, p.dmgPct);
  }

  // l'Esecuzione consuma i Marchi: ritorna quanti erano; `boom` = effetto dell'esplosione nel client
  togliMarchi(p, e) {
    const n = this.marchiDi(e, p), cera = !!(e.marchi && e.marchi[p.id]);
    if (e.marchi) delete e.marchi[p.id];
    if (n || cera) this.fx(e, { k: 'marchi', d: e.id, s: p.id, n: 0, boom: n, ti: (this.segniDella(p) || {}).tipo });
    return n;
  }

  // pesoLancio: la tecnica arriva dalla fine di un tempo di lancio vero (non resa istantanea da un effetto), e questo è il
  // peso deciso quando il lancio è cominciato
  // gratis: la chiama il gioco (il ritorno delle frecce alla fine del Cielo Cade), non costa e non pesa sul tempo globale
  resolveSkill(p, sid, tid, gcd, pesoLancio = 0, gratis = false) {
    const sk = this.tecnicaDi(p, sid), parte = { x: p.x, z: p.z };          // l'arma leggendaria e i Segreti possono averla cambiata (server/segreti.js)
    const lvl = this.lvlOf(p, sid);
    if (!sk || !lvl || p.dead) return;
    const t = NOW();
    const chk = this.checkSkill(p, sk, lvl, tid);
    if (chk.err) return this.skfail(p, sid, chk.err);
    const target = chk.target;
    const lampo = gratis ? null : this.lampoSu(p, sid);                       // il lampo della Via acceso su questa tecnica (server/mano.js)
    p.maturoOra = (lampo && lampo.maturo) || 0;
    if (lampo && lampo.marchi && target) this.mettiMarchi(p, target, Math.max(0, lampo.marchi - this.marchiDi(target, p)), lvl);
    // La Rapidità che non accorcia più il tempo globale (o il lancio) diventa peso del colpo: danno, Postura, cura e tutto ciò
    // che la tecnica rende (risorsa, Slancio, Suprema più vicina, Occasione). Costi, punti e Marchi restano a lancio. Non vale
    // per chi ha una ricarica sua: quella parte quando è pronta, con qualunque Rapidità.
    const peso = sk.offgcd || sk.cd || sk.sup ? 1 : pesoLancio || this.ritmoTecnica(p).peso;
    // costo, punti e bonus dagli effetti attivi (calcolati prima di consumarli)
    const speso = gratis ? 0 : this.costOf(p, sk);
    p.res = Math.max(0, p.res - speso);
    let n = 0;
    const pietre = this.viaPrima(p, sk);            // la vita del Salasso, le pietre sbattute a terra
    if (((sk.spend && sk.type !== 'heal_aoe') || sk.finale) && !sk.tienePunti) { n = p.pts; p.pts = 0; }
    // Occasione: il finale è gratuito (vedi costOf) e vale come se la Concentrazione fosse piena
    const occasione = sk.finale && !gratis && !lampo && p.buffs.some(b => b.id === 'occasione');          // se un lampo rende già gratis questo finale, l'Occasione resta da parte
    if (occasione) { n = Math.max(n, PTS_MAX); p.buffs = p.buffs.filter(b => b.id !== 'occasione'); }
    if (lampo && lampo.pieno) n = Math.max(n, PTS_MAX);
    // scarichi a Punti (kit dell'Ombra): costo fisso; con l'Occasione non consumano nulla
    if (sk.ptsCost) {
      if (p.buffs.some(b => b.id === 'occasione')) p.buffs = p.buffs.filter(b => b.id !== 'occasione');
      else p.pts = Math.max(0, p.pts - sk.ptsCost);
      if ((p.supAt || 0) > NOW()) p.supAt -= sk.ptsCost * (SUPREMA.puntoS || 0) * 1000;
    }
    // Risveglio (cooldown offensivo): i colpi base cambiano finché dura
    const rb = p.buffs.find(b => BUFFS[b.id].risveglio);
    const risv = rb && (sk.ruolo === 'accumulo' || sk.base) ? BUFFS[rb.id].risveglio : null;
    let scalaColpo = 1;
    // Flusso: una tecnica di rotazione diversa dalla precedente fa più danni; ripeterla lo spezza
    const cls = CLASSES[p.cls];
    const rotazione = !!(cls.flusso && sk.ruolo);
    const inFlusso = rotazione && !!p.ultimaTecnica && p.ultimaTecnica !== sid;
    // Ferita (o Veleno con la Via dei Pugnali): il segno lasciato dalle tecniche `affligge`
    const mae = this.maestria(p);
    const affl = sk.affligge ? (mae.veleno ? { id: 'veleno', dot: mae.veleno } : (cls.ferita ? { id: 'ferita', dot: cls.ferita } : null)) : null;
    const afflitto = (e) => e.dots.some(d => d.src === p.id && (d.sid === 'veleno' || d.sid === 'ferita'));
    // Risonanza: il finale diventa ad area (e la consuma)
    const ris = !!sk.finale && p.buffs.some(b => b.id === 'risonanza');
    if (ris) p.buffs = p.buffs.filter(b => b.id !== 'risonanza');
    // la barra Suprema si riempie spendendo risorsa e punti; la Suprema stessa la svuota
    if (sk.sup) { p.supAt = NOW() + SUPREMA.cd * 1000; p.supPronta = false; }
    else if (sk.finale && (p.supAt || 0) > NOW()) p.supAt -= SUPREMA.finaleS * 1000 * peso;      // ogni finale avvicina la prossima Suprema
    let bonus = 0, alPrimo = 0;          // alPrimo: solo per il bersaglio scelto, non per chi gli sta attorno
    for (const b of p.buffs) {
      const d = BUFFS[b.id];
      if (d.skillDmg && d.skillDmg[sid]) bonus += d.skillDmg[sid];
      if (d.primoDmg && d.primoDmg[sid]) alPrimo += d.primoDmg[sid];
      if (sk.spend && d.spenderDmg) bonus += d.spenderDmg;
    }
    const behind = !!(sk.behind && target && (this.isBehind(p, target) || this.hasBuffWith(p, 'consume', sid) && p.buffs.some(b => BUFFS[b.id].behind)));
    // un effetto «prossimo lancio istantaneo» ottenuto mentre il lancio era già in corso resta per il lancio dopo
    p.buffs = p.buffs.filter(b => {
      const d = BUFFS[b.id];
      if (pesoLancio && d.instant && d.instant.includes(sid)) return true;
      return !((d.consume && d.consume.includes(sid)) || (sk.spend && d.consumeSpender));
    });
    // quanto è preparato un colpo finale (server/mano.js): a vuoto la lama scivola via, e fa la metà
    const pronto = gratis ? null : occasione || (lampo && lampo.pieno) ? MANO.pieno : this.preparato(p, sk, target, n), resa = pronto === null ? 1 : MANO.resa[pronto];
    const base = (sk.dmg === 'magic' ? p.matk : sk.dmg === 'hybrid' ? (p.atk + p.matk) * 0.55 : sk.dmg === 'best' ? Math.max(p.atk, p.matk) : p.atk) * (sk.mount ? 1 : COMBAT.scalaTecniche || 1);
    let corsa = 0;          // i metri fatti da un colpo che porta dal nemico
    const soffio = (p.soffio || 0) > t && !!sk.mult && !sk.sup && !sk.mount && !gratis;      // è appena uscita per un soffio da un segno a terra (server/giganti.js)
    const CC = CORSA[p.cls] || CORSA.lama;
    let areaAfflitti = 0;   // Ventaglio: +% per ogni nemico già afflitto dentro l'area
    if (sk.perAfflitto && target) {
      let k = 0;
      for (const e of this.hostilesAround(p, target.x, target.z, sk.radius)) if (afflitto(e)) k++;
      areaAfflitti = Math.min(sk.perAfflitto.max, k) * sk.perAfflitto.pct;
    }
    const pctFor = (tgt) => {
      let pct = p.dmgPct + bonus + (behind ? sk.behind.dmg : 0) + this.vulnFrom(tgt, p);
      if (tgt === target) pct += alPrimo;
      if (inFlusso) pct += cls.flusso;
      if (sk.bonusAfflitto && afflitto(tgt)) pct += sk.bonusAfflitto;
      pct += areaAfflitti;
      if (sk.bonusVs && tgt.dots.some(d => d.src === p.id && d.sid === sk.bonusVs.dot)) pct += sk.bonusVs.dmg;
      // Vie
      if (mae.distanza && dist(p, tgt) > mae.distanza.m) pct += grosso(tgt) ? mae.distanza.grossi : mae.distanza.pct;
      pct += this.viaPct(p, sk, tgt) + this.unicoPct(p, tgt) + this.segretoPct(p, sk, tgt);
      if (pietre) pct += sk.sbatte.pct * pietre;
      if (corsa >= CORSA.m) pct += CC.pct;
      if (soffio) pct += GIGANTI.soffio.pct;
      if (fxd.sc) pct += GIGANTI.scala.pct;
      return pct;
    };
    // finale: su un bersaglio vale di più per ogni punto di Concentrazione; con la Risonanza colpisce tutti ma meno forte
    const fin = sk.finale ? (ris ? COMBAT.risPct / 100 : 1 + n * (sk.perPunto || COMBAT.concPct) / 100) : 1;
    const dmgFor = (tgt) => base * peso * (sk.mult ? skillVal(sk.mult, lvl) : 0) * (sk.spend ? n : 1) * fin * resa * scalaColpo * (sk.esplode ? 1 + this.marchiDi(tgt, p) * sk.esplode.pct / 100 : 1) * (1 + pctFor(tgt) / 100);
    let inflitti = 0;
    const opts = { sk: sid, ignoreDef: sk.ignoreDef, threat: sk.threat };
    // Postura: la riducono solo le tecniche che spendono risorsa o punti (costo nominale in % del massimo) e le Supreme
    const costoPct = sk.ptsCost ? sk.ptsCost * 14 : sk.cost > 0 ? (p.rtype === 'mana' ? sk.cost : sk.cost / Math.max(1, p.rmax) * 100) : 0;
    const postDi = (colpi) => posturaColpo(sk, costoPct, n, colpi);
    let crit = false, offensive = false;
    const colpiti = new Set();
    const strikeOne = (tgt, i = 0, colpi = 1) => {
      if (!sk.mult || !this.canAttack(p, tgt)) return;
      const r = this.hit(p, tgt, dmgFor(tgt), { ...opts, i, aoe: sk.type === 'aoe_self' || sk.type === 'aoe_target', post: postDi(colpi) * peso, mozza: sk.mozza && !sk.sup && !grosso(tgt) && this.maturo(p, tgt) });
      if (r.crit) crit = true;
      if (!r.miss) { colpiti.add(tgt.id); inflitti += r.dmg || 0; }
    };
    const control = (tgt) => {
      if (!this.canAttack(p, tgt)) return;
      if (sk.stun) this.stun(tgt, skillVal(sk.stun, lvl) + (pietre ? sk.sbatte.stun * pietre : 0));
      if (sk.slow) this.slow(tgt, sk.slow.dur);
    };
    const fxd = { k: 'sk', s: p.id, sk: sid, l: lvl };   // l: livello dell'abilità, per l'aspetto dell'effetto nel client
    if (risv) fxd.pot = 1;                                // colpo base risvegliato: altri colori ed effetti nel client
    if (ris) fxd.ris = 1;                                 // finale ad area: il client lo mostra su tutta la zona
    if (lampo || occasione) fxd.la = 1;                   // presa col lampo acceso: più grossa
    if (sk !== SKILLS[sid]) {                             // un Segreto l'ha allargata: chi guarda la vede grande com'è
      if (sk.radius !== SKILLS[sid].radius) fxd.ra = sk.radius;
      if (sk.waves !== SKILLS[sid].waves) fxd.on = sk.waves;
    }
    // quello che serve alle Vie (server/vie.js)
    const c = {
      p, sk, sid, lvl, target, t, n, peso, risv, fxd, colpiti, strikeOne, control, speso, pietre, cura: 0, punti: 0, offensive: false, scala: (v) => { scalaColpo = v; }, lampo, occasione, gratis, parte, pronto, rimbalzo: 0, da: target ? { x: target.x, z: target.z } : null,
      eraMaturo: !!target && target.kind === 'mob' && this.maturo(p, target),
      eraSegnato: !!target && target.kind === 'mob' && this.marchiDi(target, p) > 0, eraFerito: !!target && target.kind === 'mob' && this.sanguina(p, target),
    };
    const dotDi = sk.dot && (sk.dot.tipo === 'sangue' && sk.via ? { id: 'ferita', dot: sk.dot } : sk);      // le ferite del Salasso sono una sola, da qualunque colpo vengano
    if (sk.porta || (sk.finale && target && p.range <= 6 && this.piegato(target))) {
      // chi colpisce attorno a sé (`aoe_self`) entra in mezzo a loro: verso il bersaglio scelto, se attorno non ha già nessuno
      const verso = target || (tid && this.ents.get(tid)) || null, qui = { x: p.x, z: p.z };
      let affondo = false;
      if (sk.affonda) {
        const n = p.fila && p.fila.sid === sid && t < p.fila.fino ? p.fila.n + 1 : 1;
        affondo = n >= sk.affonda;
        p.fila = { sid, n: affondo ? 0 : n, fino: t + CORSA.fila };
      }
      if (verso && this.canAttack(p, verso) && !(sk.type === 'aoe_self' && this.hostilesAround(p, p.x, p.z, sk.radius * 0.75).length)) corsa = this.siPorta(p, sk, verso, fxd, affondo);
      if (corsa >= CORSA.m) fxd.co = 1;
      if (corsa >= CORSA.m && CC.linea) {
        const strada = this.hostilesLinea(p, qui.x, qui.z, p.x, p.z, CC.linea).filter(e => e !== verso && !(e.kind === 'mob' && (e.d.stone || (!e.aggro.has(p.id) && !e.d.dummy))));
        scalaColpo = CC.lineaPct / 100;
        for (const e of strada) { strikeOne(e, 1); if (sk.marca) this.mettiMarchi(p, e, 1, lvl); if (CC.raccoglie) this.trascina(p, e, CC.raccoglie, {}); }
        scalaColpo = 1;
        if (CC.raccoglie && strada.length) fxd.st = strada.map(e => e.id);
      }
    }
    switch (sk.type) {
      case 'strike': {
        const partenza = { x: p.x, z: p.z };
        if (sk.dash) {
          const ang = Math.atan2(target.x - p.x, target.z - p.z);
          const off = this.radiusOf(target) + 1.1;
          const from = { x: r1(p.x), z: r1(p.z) };
          // carica: ci si ferma davanti al bersaglio, sulla linea da cui si arriva;
          // teletrasporto (behindDash): si riappare alle sue spalle, cioè dalla parte opposta a dove guarda
          let dx = -Math.sin(ang) * off, dz = -Math.cos(ang) * off;
          if (sk.behindDash) { dx = -Math.sin(target.r || 0) * off; dz = -Math.cos(target.r || 0) * off; fxd.tp = 1; }
          // riposizionamento (Ala di Vento): si arriva a dashDist metri dal bersaglio, sulla linea fra lui e te
          if (sk.dashDist) { const l = Math.hypot(p.x - target.x, p.z - target.z) || 1; dx = (p.x - target.x) / l * sk.dashDist; dz = (p.z - target.z) / l * sk.dashDist; }
          // passaggio (oltre): lo scatto attraversa il bersaglio e finisce più in là, sulla stessa linea
          if (sk.oltre) { dx = Math.sin(ang) * sk.oltre; dz = Math.cos(ang) * sk.oltre; }
          // arrivo dello scatto: dentro i limiti della zona in cui si è (mondo o istanza della cripta) e, nella cripta,
          // su un punto calpestabile — altrimenti si arretra lungo la traiettoria finché lo è
          const [ax, az] = this.arrivoScatto(p, target.x + dx, target.z + dz);
          p.x = ax; p.z = az;
          p.r = sk.oltre ? ang : Math.atan2(target.x - p.x, target.z - p.z);
          if (p.casting) p.casting = null;
          this.touch(p);
          this.eccoQui(p, { r: r2(p.r) });
          fxd.fx = from.x; fxd.fz = from.z; fxd.tx = r1(p.x); fxd.tz = r1(p.z);
          if (sk.behindDash && sk.scatto) this.lasciaImmagine(p);
        }
        for (let i = 0; i < (sk.hits || 1); i++) strikeOne(target, i, sk.hits || 1);
        const presi = new Set([target]);
        if (sk.splash) for (const e of this.hostilesAround(p, target.x, target.z, sk.splash)) if (e !== target) { presi.add(e); strikeOne(e); control(e); }
        if (sk.linea) {
          // colpo in linea: dalla partenza all'arrivo dello scatto, oppure (senza scatto) fino al bersaglio e un po' oltre
          let ax = p.x, az = p.z;
          if (!sk.dash) {
            const l = Math.hypot(target.x - p.x, target.z - p.z) || 1, piu = sk.lineaOltre || 0;
            ax = target.x + (target.x - p.x) / l * piu; az = target.z + (target.z - p.z) / l * piu;
            fxd.tx = r1(ax); fxd.tz = r1(az);
          }
          for (const e of this.hostilesLinea(p, partenza.x, partenza.z, ax, az, sk.linea)) if (!presi.has(e)) { presi.add(e); strikeOne(e); control(e); }
        }
        if (CC.oltre && sk.ruolo === 'accumulo' && sk.range === 'weapon' && this.inCorsa(p)) {
          // la falce lanciata non si ferma sul primo: passa in chi trova a portata
          scalaColpo = CC.oltre.pct / 100;
          for (const e of this.hostilesAround(p, p.x, p.z, p.range + 0.8).filter(e => e !== target && !(e.kind === 'mob' && (e.d.stone || (!e.aggro.has(p.id) && !e.d.dummy)))).slice(0, CC.oltre.quanti)) strikeOne(e, 1);
          scalaColpo = 1;
        }
        if (ris) { for (const e of this.hostilesAround(p, target.x, target.z, COMBAT.risRaggio)) if (e !== target) { strikeOne(e); control(e); } fxd.x = r1(target.x); fxd.z = r1(target.z); }
        if (sk.interrupt) this.interrompi(p, target);
        control(target);
        if (sk.tira) this.trascina(p, target, sk.tira, fxd);
        if (sk.dot && this.canAttack(p, target)) this.applyDot(p, target, dotDi, lvl, n, base, pctFor(target));
        fxd.d = target.id; offensive = true;
        break;
      }
      case 'aoe_self':
        for (const e of this.hostilesAround(p, p.x, p.z, sk.radius)) {
          strikeOne(e); control(e);
          if (sk.dot && this.canAttack(p, e)) this.applyDot(p, e, dotDi, lvl, n, base, pctFor(e));
          if (sk.provoca && e.kind === 'mob') this.provoca(p, e);
        }
        if (sk.stringe) for (const id of colpiti) { const e = this.ents.get(id); if (e) this.stringi(p, e, sk.stringe); }
        fxd.x = r1(p.x); fxd.z = r1(p.z); offensive = true;
        break;
      case 'blink': {
        // Passo di Luce: dist metri avanti nella direzione in cui si guarda (arretrando se si finisce fuori dalla zona)
        const from = { x: r1(p.x), z: r1(p.z) };
        const [ax, az] = this.arrivoScatto(p, p.x + Math.sin(p.r || 0) * sk.dist, p.z + Math.cos(p.r || 0) * sk.dist);
        p.x = ax; p.z = az;
        if (p.casting) { p.casting.x = p.x; p.casting.z = p.z; }
        this.touch(p);
        this.eccoQui(p, { r: r2(p.r || 0) });
        fxd.fx = from.x; fxd.fz = from.z; fxd.tx = r1(p.x); fxd.tz = r1(p.z); fxd.tp = 1;
        break;
      }
      case 'aoe_target': {
        const cx = target.x, cz = target.z;
        for (const e of this.hostilesAround(p, cx, cz, sk.radius)) { strikeOne(e); control(e); if (sk.dot && this.canAttack(p, e)) this.applyDot(p, e, dotDi, lvl, n, base, pctFor(e)); if (sk.provoca && e.kind === 'mob') this.provoca(p, e); }
        fxd.d = target.id; fxd.x = r1(cx); fxd.z = r1(cz); offensive = true;
        break;
      }
      case 'debuff': {
        const d = BUFFS[sk.debuff];
        target.debuffs = (target.debuffs || []).filter(x => !(x.id === sk.debuff && x.src === p.id));
        target.debuffs.push({ id: sk.debuff, src: p.id, until: t + d.dur * 1000, vuln: skillVal(d.vuln || 0, lvl) });
        this.send(p, { t: 'dot', d: target.id, s: sk.debuff, ms: d.dur * 1000 });
        this.fx(target, { k: 'aff', d: target.id, a: sk.debuff, ms: d.dur * 1000 });
        fxd.d = target.id; offensive = true;
        break;
      }
      case 'taunt': {
        this.provoca(p, target);
        fxd.d = target.id; offensive = true;
        break;
      }
      case 'buff': {
        this.addBuff(p, sk.buff, lvl);
        if (sk.risveglio) this.fx(p, { k: 'risveglio', s: p.id, a: sk.buff, ms: BUFFS[sk.buff].dur * 1000 });   // a tutti: il corpo arde finché dura
        if (sk.gruppo && p.party) {
          // potenziamenti di gruppo: anche i compagni vivi entro il raggio
          const party = this.parties.get(p.party);
          for (const id of (party ? party.members : [])) {
            const q = this.ents.get(id);
            if (q && q !== p && !q.dead && this.alleato(p, q) && dist(p, q) <= sk.gruppo) { this.addBuff(q, sk.buff, lvl, true); this.recalc(q); this.fx(q, { k: 'sk', s: q.id, sk: sid, ally: 1 }); }
          }
        }
        if (sk.manaPct && p.rtype === 'mana') { p.res = Math.min(p.rmax, p.res + p.rmax * sk.manaPct / 100); p.resDirty = true; }
        break;
      }
      case 'aura':
        // aura di classe: si accende e resta finché non la si spegne (stesso tasto) o si cade
        if (p.aura === sk.buff) { this.mettiAura(p, null); fxd.off = 1; } else this.mettiAura(p, sk.buff, lvl, sk.gruppo || 0);
        break;
      case 'buff_allies':
        for (const q of this.players) {
          if (this.alleato(p, q) && !q.dead && dist(q, p) <= sk.radius) {
            this.addBuff(q, sk.buff, lvl);
            if (q !== p) this.fx(q, { k: 'sk', s: q.id, sk: sid, ally: 1 });
          }
        }
        break;
      case 'heal_self': this.heal(p, p.maxHp * skillVal(sk.heal, lvl)); break;
      case 'heal_target': {
        const cura = (p.matk * skillVal(sk.heal, lvl) + 40) * (1 + p.healPct / 100) * fin * peso * ((lampo && lampo.cura) || 1);
        c.prima = target.hp;
        if (ris) {
          for (const q of this.players) if (this.alleato(p, q) && !q.dead && dist(q, target) <= 10) this.heal(q, cura);
          fxd.x = r1(target.x); fxd.z = r1(target.z);
        } else this.heal(target, cura);
        c.cura = cura;
        fxd.d = target.id;
        break;
      }
      case 'heal_aoe': {
        let extra = 0;
        if (sk.spendBonus && p.pts > 0) { extra = p.pts * sk.spendBonus; this.supDaPunti(p, p.pts); p.pts = 0; }
        for (const q of this.players) {
          if (!this.alleato(p, q) || q.dead || dist(q, target) > sk.radius) continue;
          const amt = sk.healPct ? q.maxHp * skillVal(sk.heal, lvl) : p.matk * skillVal(sk.heal, lvl) + 40;
          this.heal(q, amt * (1 + (p.healPct + extra) / 100));
        }
        fxd.d = target.id;
        break;
      }
      case 'hot_self': p.hots.push({ amt: p.maxHp * skillVal(sk.heal, lvl), until: t + sk.dur * 1000, next: t + 1000 }); break;
      case 'hot_target':
        target.hots.push({ amt: target.maxHp * skillVal(sk.heal, lvl) * (1 + p.healPct / 100), until: t + sk.dur * 1000, next: t + 1000 });
        fxd.d = target.id;
        break;
      case 'shield': {
        let extra = 0;
        if (sk.spendBonus && p.pts > 0) { extra = p.pts * sk.spendBonus; this.supDaPunti(p, p.pts); p.pts = 0; }
        target.shield = Math.round(p.matk * skillVal(sk.shield, lvl) * (1 + (p.healPct + extra) / 100));
        target.shieldUntil = t + 15000;
        target.selfDirty = true;
        fxd.d = target.id;
        break;
      }
      default: this.viaTipo(c);
    }
    offensive = offensive || c.offensive;
    if (sk.esplode && target) {
      // Esecuzione: i Marchi del bersaglio esplodono; se ce n'erano, saltano a catena quelli dei nemici marchiati vicini
      const era = this.togliMarchi(p, target);
      fxd.mk = era;
      if (era) {
        scalaColpo = sk.esplode.catena / 100;
        for (const e of this.hostilesAround(p, target.x, target.z, sk.esplode.raggio)) {
          if (e === target || !this.marchiDi(e, p)) continue;
          strikeOne(e, 1);
          this.togliMarchi(p, e);
        }
        scalaColpo = 1;
      }
      // assassinio riuscito: Energia resa e scatti di nuovo pronti
      if ((target.kind === 'mob' && target.hp <= 0) || target.dead) {
        this.giveRes(p, sk.esplode.energia || 0);
        this.scattiPronti(p);
        this.contagia(p, target, lvl);
      } else this.accorcia(p, 'passo_ombra', era * (this.motore(p).scarica || 0));
    }
    if (sk.marca && offensive) {
      const k = sk.marca + (behind && sk.behind.marchi ? sk.behind.marchi : 0) + (risv && risv.marchiExtra ? risv.marchiExtra : 0);
      let chi = [...colpiti];
      if (this.motore(p).fili) chi = chi.slice(0, (this.svegliato(p) || {}).fili || this.motore(p).fili);
      for (const id of chi) { const e = this.ents.get(id); this.mettiMarchi(p, e, k + this.segretoMarca(p, sk, e), lvl); }
    }
    this.viaDopo(c);
    if (risv && offensive && sk.mult) {
      const presi = [...colpiti].map(id => this.ents.get(id)).filter(Boolean);
      if (risv.scoppio && sk.type === 'strike' && target) {
        // il colpo singolo esplode attorno al bersaglio
        scalaColpo = risv.scoppio.pct / 100;
        for (const e of this.hostilesAround(p, target.x, target.z, risv.scoppio.raggio)) if (e !== target) strikeOne(e, 1);
      } else if (risv.eco) {
        // eco: un secondo colpo su chi è stato preso
        scalaColpo = risv.eco / 100;
        for (const e of presi) strikeOne(e, 1);
      }
      scalaColpo = 1;
    }
    if (sk.scia) {
      p.scie = p.scie.filter(s => s.sid !== sid);
      p.scie.push({ sid, fino: t + sk.scia.dur * 1000, prox: t, punti: [], dmg: base * skillVal(sk.scia.mult, lvl) * (1 + (p.dmgPct + bonus) / 100) });
    }
    if (sk.waves > 1 && offensive) {
      const cx = sk.type === 'aoe_self' ? p.x : target.x, cz = sk.type === 'aoe_self' ? p.z : target.z;
      const dmg = base * skillVal(sk.mult, lvl) * (1 + (p.dmgPct + bonus + (inFlusso ? cls.flusso : 0) + areaAfflitti) / 100);
      for (let i = 1; i < sk.waves; i++) p.waves.push({ at: t + i * sk.waveGap * 1000, sid, x: cx, z: cz, tid: target ? target.id : 0, dmg, post: postDi(sk.radius ? 1 : (sk.hits || 1)), ultima: i === sk.waves - 1 });
    }
    // generazione di risorsa e punti, effetti su di sé
    if (sk.gen) this.giveRes(p, sk.gen * peso * (risv && risv.genPct ? 1 + risv.genPct / 100 : 1));
    if (colpiti.size) {
      // più bersagli insieme e colpi critici rendono risorsa; ogni tecnica a segno alimenta lo Slancio
      if (colpiti.size > 1) this.giveRes(p, Math.min(BONUS_RISORSA.multiMax, (colpiti.size - 1) * BONUS_RISORSA.multi) * peso);
      if (crit) this.giveRes(p, BONUS_RISORSA.crit * peso);
      if (sk.finale && p.ch.via && !gratis) this.tieniSlancio(p); else this.gainSlancio(p, peso);          // un finale non ne dà di suo: conta com'era preparato (`giudica`)
    }
    if (sk.pts) p.pts = Math.min(PTS_MAX, p.pts + sk.pts + (behind ? sk.behind.pts || 0 : 0) + (risv && risv.ptsExtra ? risv.ptsExtra : 0));
    if (sk.risonanza && colpiti.size >= COMBAT.risMin) this.addBuff(p, 'risonanza', 1);
    if (affl) for (const id of colpiti) { const e = this.ents.get(id); if (e && this.canAttack(p, e)) this.applyDot(p, e, affl, lvl, 0, base, p.dmgPct); }
    if (rotazione) {
      if (inFlusso || !p.ultimaTecnica) this.addBuff(p, 'flusso', 1);
      else if (p.buffs.some(b => b.id === 'flusso')) { p.buffs = p.buffs.filter(b => b.id !== 'flusso'); this.fx(p, { k: 'flusso', s: p.id, rotto: 1 }); }
      p.ultimaTecnica = sid;
    }
    if (sk.riduceCd) {
      for (const id of sk.riduceCd.ids) {
        if ((p.cds[id] || 0) <= t) continue;
        p.cds[id] -= sk.riduceCd.s * 1000;
        this.send(p, { t: 'cd', s: id, ms: Math.max(0, p.cds[id] - t), tot: this.tecnicaDi(p, id).cd * 1000, rid: 1 });
      }
    }
    if (sk.ruolo === 'accumulo') {
      if (mae.critPts && crit) p.pts = Math.min(PTS_MAX, p.pts + mae.critPts);
      p.ultimoBase = sid;
      this.unicoBase(p);
      // a volte un colpo base accende il lampo della Via (server/mano.js); prima della Via apre un'Occasione: il prossimo finale è gratuito e a Concentrazione piena
      if (colpiti.size && p.ch.via) this.provaLampo(p, 'base', c);
      else if (colpiti.size && Math.random() * 100 < (cls.occasionePct || COMBAT.occasionePct) * peso) this.addBuff(p, 'occasione', 1);
    }
    if (sk.buff && (sk.type === 'strike' || sk.type === 'aoe_self')) this.addBuff(p, sk.buff, lvl);
    const viaOk = (o) => !o.via || o.via === p.ch.via;
    if (crit && sk.onCrit && viaOk(sk.onCrit)) this.addBuff(p, sk.onCrit.buff, 1);
    if (sk.proc && viaOk(sk.proc) && Math.random() < sk.proc.chance) this.addBuff(p, sk.proc.buff, 1);
    this.advanceChain(p, sid, t);
    if (c.punti) this.viaPunti(p, Math.max(p.pts, c.punti));
    if (sk.cd) { p.cds[sid] = t + sk.cd * 1000; }
    if (offensive) p.lastCombat = t;
    this.giudica(p, c);                   // com'era preparato il finale: accelera, o rimbalza (server/mano.js)
    if (lampo && !sk.finale) this.tacche(p, MANO.slancio.lampo);
    p.maturoOra = 0;
    this.animaDopo(p, c);                 // quello che l'arma leggendaria fa di questa tecnica (server/anime.js)
    this.segretiDopo(p, c);               // e quello che ne fanno i Segreti (server/segreti.js)
    this.dragoDopo(p, c);                 // e il drago di chi è in cima (server/ultimo.js)
    if (soffio && colpiti.size) { p.soffio = 0; fxd.so = colpiti.has(tid) ? tid : [...colpiti][0]; }
    p.selfDirty = true; this.touch(p);
    if (!gratis) this.send(p, { t: 'cd', s: sid, ms: (sk.cd || 0) * 1000, gcd: (gcd ?? (sk.offgcd ? 0 : this.gcdMs(p))) + c.rimbalzo });
    this.fx(p, fxd);
  }

  // Uncino (campo `tira`): il bersaglio finisce a `quanto` metri da chi lo ha preso, sulla linea fra i due. Chi è troppo
  // grosso (boss, élite, obelischi, fantocci) o è già vicino resta dov'è.
  trascina(p, e, quanto, fxd) {
    if (!this.canAttack(p, e) || (e.kind === 'mob' && (e.d.boss || e.d.stone || e.d.dummy || e.postMax))) return;
    const d = dist(p, e), stacco = quanto + this.radiusOf(e);
    if (d <= stacco + 0.5) return;
    const [x, z] = this.arrivoScatto(e, p.x + (e.x - p.x) / d * stacco, p.z + (e.z - p.z) / d * stacco);
    fxd.fx = r1(e.x); fxd.fz = r1(e.z);
    e.x = x; e.z = z;
    fxd.tx = r1(x); fxd.tz = r1(z); fxd.tira = 1;
    this.touch(e);
    if (e.kind === 'player') this.eccoQui(e, { r: r2(e.r || 0) });
  }

  // Provocazione: il mostro mette p in cima alla sua minaccia (fantocci e pietre non hanno minaccia).
  provoca(p, m) {
    if (!m || m.kind !== 'mob' || m.d.dummy || m.d.stone || m.hp <= 0) return;
    let max = 0;
    for (const v of m.aggro.values()) max = Math.max(max, v);
    m.aggro.set(p.id, max * 1.1 + 100);
    m.target = p.id;
    if (m.state === 'return') m.state = 'idle';
  }

  // Serie di uccisioni (SERIE in shared/data.js): la allungano tutti i giocatori che hanno combattuto il mostro, vicini.
  uccisione(m, killer) {
    const t = NOW(), chi = new Set();
    if (killer && killer.kind === 'player') chi.add(killer);
    for (const pid of m.aggro.keys()) { const q = this.ents.get(pid); if (q && q.kind === 'player') chi.add(q); }
    // anche i compagni di gruppo vicini (il guaritore che cura e non colpisce): in serie si corre più veloci e il
    // gruppo deve restare insieme
    for (const q of [...chi]) {
      const party = q.party ? this.parties.get(q.party) : null;
      if (party) for (const id of party.members) { const c = this.ents.get(id); if (c && c.kind === 'player') chi.add(c); }
    }
    for (const q of chi) {
      if (q.dead || !q.online || dist(q, m) > 40) continue;
      q.serie = t <= q.serieUntil ? q.serie + 1 : 1;
      q.serieUntil = t + SERIE.finestraMs;
      if (q.slancio > 0) q.slancioUntil = Math.max(q.slancioUntil, t + SLANCIO.windowMs);
      // le uccisioni accorciano le ricariche di scatti e potenziamento (il client riceve la ricarica nuova, `rid`)
      for (const sid of Object.keys(q.cds)) {
        const sk = SKILLS[sid], meno = sk && (sk.scatto ? SERIE.scattoS : sk.potenziamento ? SERIE.potS : 0);
        if (!meno || q.cds[sid] <= t) continue;
        q.cds[sid] -= meno * 1000;
        this.send(q, { t: 'cd', s: sid, ms: Math.max(0, q.cds[sid] - t), tot: this.tecnicaDi(q, sid).cd * 1000, rid: 1 });
      }
      if (q.serie % SERIE.occasioneOgni === 0) this.addBuff(q, 'occasione', 1);
      this.recalc(q);
      q.resDirty = true;
    }
  }

  // Punto d'arrivo valido per uno scatto verso (x, z): rispetta i confini della zona e i muri della cripta.
  arrivoScatto(p, x, z) {
    [x, z] = this.clampPos(p, x, z);
    const inst = p.inst ? this.instances.get(p.inst) : null;
    if (!inst) return [x, z];
    return this.scattoProva(p, inst, x, z);   // ci si ferma davanti al primo muro, vuoto od ostacolo
  }

  // Interruzione: spezza il lancio del bersaglio (mostro o giocatore) e rende un po' di risorsa.
  interrompi(p, target) {
    if (!target || !this.canAttack(p, target)) return;
    if (target.kind === 'mob' && target.cast) {
      const def = target.cast.def;
      target.cast = null;
      if (def && def.post && target.postMax) this.colpisciPostura(target, target.postMax * def.post);   // lancio di un boss interrotto: barcolla
      target.nextCast = NOW() + (target.d.cast ? target.d.cast.cd : 8000);
      this.fx(target, { k: 'mcastend', s: target.id, int: 1 });
      this.giveRes(p, COMBAT.genInterr);
      this.addBuff(p, 'occasione', 1);       // interruzione riuscita: finestra per un finale gratuito e pieno
      this.tacche(p, MANO.slancio.interrompe);
      p.resDirty = true;
    } else if (target.kind === 'player' && target.casting) {
      this.cancelCast(target);
      this.fx(target, { k: 'mcastend', s: target.id, int: 1 });
      this.giveRes(p, COMBAT.genInterr);
      this.addBuff(p, 'occasione', 1);
    }
  }

  // Punti consumati da cure e scudi (`spendBonus`): riempiono la barra Suprema come quelli degli scarichi.
  supDaPunti(p, n) {
    // (la Suprema ora ha una ricarica: i punti non la riempiono più)
  }

  // Sequenze di tecniche (campo `chain` di una classe o di una Via): oggi nessuna ne ha.
  advanceChain(p, sid, t) {
    const c = CLASSES[p.cls];
    const chain = this.chainOf(p);
    if (!chain || !chain.includes(sid)) return;
    if (t - p.chainAt > 6000) p.chainIdx = 0;
    if (sid === chain[p.chainIdx]) { p.chainIdx++; p.chainAt = t; }
    else if (sid === chain[0]) { p.chainIdx = 1; p.chainAt = t; }
    else p.chainIdx = 0;
    if (p.chainIdx >= chain.length) {
      p.chainIdx = 0;
      p.pts = Math.min(PTS_MAX, p.pts + 2);
      const pr = p.ch.via && VIE[p.ch.via].passive.chainRes;
      if (pr) p.res = Math.min(p.rmax, p.res + pr);
      const ph = p.ch.via && VIE[p.ch.via].passive.chainHeal;
      if (ph) this.heal(p, p.maxHp * ph / 100);
      this.addBuff(p, c.chainBuff, 1, true);
    }
  }

  chainOf(p) {
    const v = p.ch.via && VIE[p.ch.via].passive.chain;
    return v || CLASSES[p.cls].chain || null;
  }

  // Mette nella barra rapida le abilità appena sbloccate.
  autoQuickbar(p, announce) {
    const c = CLASSES[p.cls];
    // ogni posto della barra resta quello che era: cambia la tecnica che ci sta (scelta una Via, o cambiata)
    p.ch.qb = p.ch.qb.map((q) => {
      if (!q || q.k !== 's' || !SKILLS[q.id] || dellaVia(SKILLS[q.id], p.ch.via)) return q;
      const nuova = SKILLS[q.id].posto && alPosto(p.cls, p.ch.via, SKILLS[q.id].posto);
      return nuova ? { k: 's', id: nuova.id } : null;
    });
    const known = new Set(p.ch.qb.filter(Boolean).filter(q => q.k === 's').map(q => q.id));
    const list = [...c.baseSkills, ...(p.ch.via ? Object.values(SKILLS).filter(s => s.via === p.ch.via && !s.sup).map(s => s.id) : [])];
    for (const sid of list) {
      if (!this.lvlOf(p, sid) || known.has(sid)) continue;
      const slot = p.ch.qb.findIndex((q, i) => !q && i < QB_SIZE - 2);
      if (slot >= 0) p.ch.qb[slot] = { k: 's', id: sid };
      if (announce) this.sys(p, `Nuova abilità: ${SKILLS[sid].name}`);
    }
    p.selfDirty = true;
  }

  /** Aura di classe: effetto senza scadenza (BUFFS[..].aura); id nullo la spegne. Chi è in vista lo sa da `au` nelle info
   *  e dall'effetto `aura`; con `raggio` i compagni di gruppo vicini la ricevono finché restano nel raggio (tickAure). */
  mettiAura(p, id, lvl = 1, raggio = 0) {
    // via la propria aura e la copia della stessa aura ricevuta da un compagno (non si sommano)
    p.buffs = p.buffs.filter(b => !b.aura && !(id && b.id === id));
    p.aura = id || null;
    p.auraLvl = lvl; p.auraRaggio = raggio;
    if (id) {
      const def = BUFFS[id], stats = {};
      for (const k in def.stats) stats[k] = Math.round(skillVal(def.stats[k], lvl) * 10) / 10;
      p.buffs.push({ id, stats, until: NOW() + 1e11, aura: true });
    }
    this.recalc(p);
    p.selfDirty = true;
    this.fx(p, { k: 'aura', s: p.id, a: id || '' });
  }

  /** Una volta al secondo: le auree di gruppo arrivano ai compagni vivi entro il raggio (effetto breve, rinnovato). */
  tickAure(p, t) {
    if (!p.aura || !p.auraRaggio || !p.party || p.dead || t < (p.auraTick || 0)) return;
    p.auraTick = t + 1000;
    const party = this.parties.get(p.party), def = BUFFS[p.aura];
    for (const id of (party ? party.members : [])) {
      const q = this.ents.get(id);
      if (!q || q === p || q.dead || q.aura === p.aura || !this.alleato(p, q) || dist(p, q) > p.auraRaggio) continue;
      const stats = {};
      for (const k in def.stats) stats[k] = Math.round(skillVal(def.stats[k], p.auraLvl) * 10) / 10;
      const nuovo = !q.buffs.some(b => b.id === p.aura);
      q.buffs = q.buffs.filter(b => b.id !== p.aura);
      q.buffs.push({ id: p.aura, stats, until: t + 2500, compagno: p.id });   // rinnovata ogni secondo finché si resta nel raggio
      if (nuovo) { this.recalc(q); q.selfDirty = true; }
    }
  }

  /** Ricarica della Suprema in percentuale (100 = pronta), per la barra del client e per i bot. */
  supPct(p) {
    const manca = (p.supAt || 0) - NOW();
    return manca <= 0 ? SUPREMA.max : Math.max(0, Math.floor(SUPREMA.max * (1 - manca / (SUPREMA.cd * 1000))));
  }

  addBuff(p, id, lvl = 1, notify = false) {
    const def = BUFFS[id];
    if (!def) return;
    const stats = {};
    if (def.stats) for (const k in def.stats) stats[k] = Math.round(skillVal(def.stats[k], lvl) * 10) / 10;
    p.buffs = p.buffs.filter(b => b.id !== id);
    p.buffs.push({ id, stats, until: NOW() + this.durataDi(p, id) * 1000 });
    this.recalc(p);
    if (notify || def.proc) this.send(p, { t: 'fx', k: 'proc', s: p.id, b: id });
  }

  onStable(p, npcId, action) {
    if (!this.nearNpc(p, npcId, ['stalliere'])) return;
    const h = p.ch.horse;
    if (action === 'buy') {
      if (h) return this.err(p, 'Hai già un destriero');
      if (p.lvl < HORSE.minLevel) return this.err(p, `Serve il livello ${HORSE.minLevel}`);
      if (p.ch.tael < HORSE.price) return this.err(p, 'Tael insufficienti');
      p.ch.tael -= HORSE.price;
      p.ch.horse = { lvl: 1, exp: 0 };
      p.selfDirty = true;
      this.send(p, { t: 'notice', m: 'Hai un nuovo Puledro! Premi {cavalcatura} per salire in sella.' });
    } else if (action === 'train') {
      if (!h) return;
      if (h.lvl >= HORSE.maxLevel) return this.err(p, 'Il destriero ha raggiunto il massimo');
      const cost = HORSE.trainCost(h.lvl);
      if (p.ch.tael < cost) return this.err(p, 'Tael insufficienti');
      p.ch.tael -= cost;
      this.gainHorseExp(p, HORSE.need(h.lvl) * HORSE.trainPct / 100);
      this.sys(p, `Addestramento completato (-${cost} tael).`);
    }
  }

  // ------------------------------------------------------------ Prove del Sigillo
  sendTrialInfo(p, npcId) {
    const key = p.ch.inv.find(s => s && s.id === 'sigillo_prova');
    const party = this.partyOf(p);
    const migliori = p.ch.prove || {};
    this.send(p, {
      t: 'trial', npc: npcId, key: key ? key.kl : null, best: p.ch.trialBest || 0, week: weeklyAffixes(),
      leader: !party || party.leader === p.id, party: party ? party.members.length : 1, minLevel: DUNGEON.minLevel,
      // le Prove fra cui scegliere (Cripta e Forgia): stesso sigillo, livelli e premi diversi
      prove: Object.values(PROVE).map(dg => ({ id: dg.id, n: dg.name, tr: dg.trial, min: dg.minLevel, tl: dg.timeLimit, desc: dg.desc || '', best: dg.id === 'cripta' ? Math.max(p.ch.trialBest || 0, migliori.cripta || 0) : (migliori[dg.id] || 0),
        pianta: this.infoPianta(p, dg.id), albo: this.primoAlbo(dg.id) })),   // la variante della settimana e le strade (server/prove.js) · la migliore di tutti (server/cofani.js)
      cof: this.statoCofani(p),
    });
  }

  onTrial(p, npcId, action, prova) {
    const npc = this.nearNpc(p, npcId, ['custode']);
    if (!npc) return;
    if (action === 'key') {
      if (p.lvl < DUNGEON.minLevel) return this.err(p, `Serve il livello ${DUNGEON.minLevel}`);
      if (p.ch.inv.some(s => s && s.id === 'sigillo_prova')) return this.err(p, 'Hai già un Sigillo della Prova');
      if (this.addItem(p, 'sigillo_prova', 1, 0, { id: 'sigillo_prova', n: 1, kl: DUNGEON.startKey })) return this.err(p, 'Inventario pieno');
      this.sys(p, `Hai ricevuto un Sigillo della Prova +${DUNGEON.startKey}.`);
      return this.sendTrialInfo(p, npcId);
    }
    if (action === 'open') return this.openTrial(p, npc, prova);
    if (action === 'cofano') return this.apriCofano(p, npc, String(prova || ''));
  }

  openTrial(p, npc, prova) {
    if (p.inst) return;
    const base = Object.hasOwn(PROVE, String(prova || '')) ? PROVE[prova] : DUNGEON;
    // la pianta dell'istanza: la Prova con la variante della settimana e le porte ancora chiuse (server/prove.js)
    const dg = this.piantaProva(base, this.varianteProva(p, base.id));
    const key = p.ch.inv.find(s => s && s.id === 'sigillo_prova');
    if (!key) return this.err(p, 'Ti serve un Sigillo della Prova');
    const party = this.partyOf(p);
    if (party && party.leader !== p.id) return this.err(p, 'Solo il capogruppo può aprire la prova');
    const members = (party ? party.members.map(id => this.ents.get(id)) : [p])
      .filter(q => q && q.kind === 'player' && q.online && !q.dead && !q.inst && dist(q, npc) < 40);
    if (!members.includes(p)) return;
    const low = members.find(q => q.lvl < dg.minLevel);
    if (low) return this.err(p, `${low.name} non ha ancora il livello ${dg.minLevel} per la ${dg.name}`);
    let slot = 0;
    while (this.instSlots[slot]) slot++;
    const ox = dg.originX + slot * dg.slotSpacing, oz = 0;
    const kl = key.kl || dg.startKey;
    const inst = {
      id: this.nextInst++, slot, ox, oz, kl, dg, affixes: activeAffixes(kl), members: new Set(members.map(q => q.id)), owner: p.id, ownerCh: p.ch.id, key,
      players: members.length, start: NOW(), deaths: 0, forces: 0, bossDead: false, bossId: 0, done: false, result: null,
      mobs: new Set(), hazards: [], timers: [], closeAt: 0, lastSend: 0, overtime: false,
    };
    this.instSlots[slot] = inst;
    this.instances.set(inst.id, inst);
    this.preparaProva(inst);
    const sc = trialScale(kl, members.length);
    for (const pack of dg.packs) {
      inst.vivi.set(pack.id, pack.mobs.length);
      pack.mobs.forEach((type, i) => {
        const a = i / pack.mobs.length * Math.PI * 2, rg = pack.mobs.length > 1 ? 2.4 : 0;
        const m = this.spawnTrialMob(inst, type, ox + pack.x + Math.cos(a) * rg, oz + pack.z + Math.sin(a) * rg, sc);
        m.pk = pack.id;
        m.r = Math.PI;   // rivolti verso chi arriva dall'ingresso
      });
    }
    const boss = this.spawnTrialMob(inst, dg.boss.type, ox + dg.boss.x, oz + dg.boss.z, sc);
    boss.r = Math.PI;
    inst.bossId = boss.id;
    for (const q of members) {
      q.inst = inst.id;
      if (q.mounted) { q.mounted = false; this.recalc(q); q.vis++; }
      q.known.clear(); q.knownVis.clear();
      this.teleport(q, ox + dg.spawn[0] + rand(-2, 2), oz + dg.spawn[1] + rand(-1, 1));
      this.send(q, { t: 'dg_start', ox, oz, kl, affixes: inst.affixes, dg: dg.id, pianta: this.statoPianta(inst) });
      this.send(q, { t: 'notice', m: `${dg.trial} +${kl}: ${Math.round(dg.timeLimit / 60)} minuti. Buona fortuna!` });
      if (dg.variante.nota) this.sys(q, `Questa settimana: ${dg.variante.nota}`);
    }
    this.sendTrialState(inst);
  }

  spawnTrialMob(inst, type, x, z, sc) {
    [x, z] = this.liberoProva(inst, x, z, 0.7);   // mai dentro un muro o un ostacolo
    const m = this.spawnMob(type, x, z, null, false);
    const d = m.d;
    let hpMul = sc.hp, dmgMul = sc.dmg;
    if (inst.affixes.includes('pietra') && !d.boss) { hpMul *= 1.25; dmgMul *= 1.15; }
    if (inst.affixes.includes('tiranno') && d.boss) { hpMul *= 1.3; dmgMul *= 1.15; }
    m.maxHp = m.hp = Math.max(1, Math.round(d.hp * hpMul));
    m.atk = Math.round(d.atk * dmgMul);
    m.lvl = d.lvl + Math.max(0, inst.kl - 2);
    m.inst = inst.id;
    if (d.explode) { m.explodeAt = NOW() + d.explode.after * 1000; m.explodeDmg = Math.round(120 * sc.dmg * d.explode.mult); }
    inst.mobs.add(m.id);
    return m;
  }

  instMembers(inst) { return [...inst.members].map(id => this.ents.get(id)).filter(q => q && q.kind === 'player'); }
  instBroadcast(inst, obj) { for (const q of this.instMembers(inst)) this.send(q, obj); }

  trialBossLogic(m, t) {
    const inst = this.instances.get(m.inst);
    if (!inst) return;
    if (!m.ringAt) { m.ringAt = t + 8000; m.addsAt = t + 16000; }
    if (t >= m.ringAt && !m.salto) {
      m.ringAt = t + 14000;
      const x = m.x, z = m.z, r = 9;
      this.fx(m, { k: 'warn', x: r1(x), z: r1(z), r, ms: 2500 });
      const segno = this.segna(m, { f: 'cerchio', x, z, r }, 2500);
      this.instBroadcast(inst, { t: 'notice', m: 'Anello di fiamme: allontanati da Shen!' });
      inst.timers.push({ at: t + 2500, fn: () => {
        if (m.hp <= 0 || segno.via) return;
        this.fx(m, { k: 'slam', s: m.id, x: r1(x), z: r1(z), r });
        for (const q of this.instMembers(inst)) if (!q.dead && Math.hypot(q.x - x, q.z - z) < r) this.hit(m, q, m.atk * 2.5, { grosso: true });
      } });
    }
    if (t >= m.addsAt) {
      m.addsAt = t + 24000;
      this.fx(m, { k: 'wave', s: m.id });
      this.instBroadcast(inst, { t: 'notice', m: 'Shen evoca le Lanterne Instabili: distruggetele prima che esplodano!' });
      const sc = trialScale(inst.kl, inst.players);
      for (let i = 0; i < 3; i++) {
        const a = Math.random() * Math.PI * 2;
        this.spawnTrialMob(inst, 'lanterna_instabile', inst.ox + inst.dg.boss.x + Math.cos(a) * 15, inst.oz + inst.dg.boss.z - 6 + Math.sin(a) * 12, sc);
      }
    }
    if (!m.enraged && m.hp / m.maxHp < 0.3) {
      m.enraged = true; m.aspdMul = 0.7; m.atk = Math.round(m.atk * 1.2);
      this.instBroadcast(inst, { t: 'notice', m: 'Shen è in furia!' });
    }
  }

  explodeLantern(m) {
    const inst = this.instances.get(m.inst);
    const r = m.d.explode.radius;
    this.fx(m, { k: 'slam', s: m.id, x: r1(m.x), z: r1(m.z), r });
    if (inst) for (const q of this.instMembers(inst)) if (!q.dead && Math.hypot(q.x - m.x, q.z - m.z) < r) this.hit(m, q, m.explodeDmg, {});
    m.hp = 0; this.touch(m);
    this.fx(m, { k: 'die', d: m.id });
    if (inst) inst.mobs.delete(m.id);
    m.removeAt = NOW() + 500;
  }

  trialMobDied(m) {
    const inst = this.instances.get(m.inst);
    if (!inst) return;
    inst.mobs.delete(m.id);
    if (inst.done) return;
    if (inst.inc) return this.incursioneMorto(inst, m);
    const d = m.d;
    this.provaMostroCaduto(inst, m);   // l'ultimo del branco apre la porta o lo scrigno legati a lui (server/prove.js)
    const dg = inst.dg;
    if (!m.riacceso) inst.forces += dg.forces[m.type] || 0;
    if (d.dungeonBoss) {
      inst.bossDead = true;
      if (inst.forces < dg.forcesNeeded) this.instBroadcast(inst, { t: 'notice', m: `${d.name.split(',')[0]} è cadut${oa(d)}! Mancano ancora forze nemiche (${Math.round(inst.forces)}%/${dg.forcesNeeded}%).` });
    }
    if (inst.affixes.includes('brace') && !d.boss && !d.explode) {
      inst.hazards.push({ x: m.x, z: m.z, r: 3, until: NOW() + 6000, dmg: Math.max(1, Math.round(m.atk * 0.35)) });
      this.fx(m, { k: 'hazard', x: r1(m.x), z: r1(m.z), r: 3, ms: 6000 });
    }
    if (inst.affixes.includes('eco') && !d.boss && !d.explode && m.type !== 'eco_spirito' && Math.random() < 0.25) {
      this.spawnTrialMob(inst, 'eco_spirito', m.x, m.z, trialScale(inst.kl, inst.players));
    }
    if (inst.bossDead && inst.forces >= dg.forcesNeeded) this.completeTrial(inst);
  }

  completeTrial(inst) {
    inst.done = true;
    const dg = inst.dg;
    const elapsed = (NOW() - inst.start) / 1000 + inst.deaths * dg.deathPenalty;
    const change = keyChange(elapsed, dg.timeLimit);
    const oldKl = inst.kl, newKl = clamp(oldKl + change, dg.startKey, dg.maxKey);
    if (inst.key) inst.key.kl = newKl;
    const owner = this.ents.get(inst.owner);
    if (owner) owner.invDirty = true;
    inst.result = { elapsed: Math.round(elapsed), change, oldKl, newKl, inTime: change > 0 };
    inst.closeAt = NOW() + 120000;
    for (const q of this.instMembers(inst)) {
      if (change > 0 && dg.id === 'cripta') q.ch.trialBest = Math.max(q.ch.trialBest || 0, oldKl);
      if (change > 0) { q.ch.prove = q.ch.prove || {}; q.ch.prove[dg.id] = Math.max(q.ch.prove[dg.id] || 0, oldKl); }
      this.trialRewards(q, oldKl, change > 0, dg);
      this.missioniEvento(q, 'prova');
      this.impresaProva(q, dg.id, oldKl, change > 0);   // imprese e titoli (server/altolivello.js)
      if (change > 0) this.cofaniProva(q, oldKl);       // un sigillo per i cofani del Custode Yun (server/cofani.js)
    }
    if (change > 0) this.segnaAlbo(dg.id, oldKl, elapsed, this.instMembers(inst).map(q => q.name));
    if (change > 0) this.casataFatto(this.instMembers(inst), ONORI.prova(oldKl), { prove: 1, insieme: 1, sigillo: oldKl }, `${dg.name} +${oldKl} finita in tempo`);          // server/casata.js
    else this.casataFatto(this.instMembers(inst), Math.ceil(ONORI.prova(oldKl) / 2), { insieme: 1 }, `${dg.name} +${oldKl} finita`);
    const mm = Math.floor(elapsed / 60), ss = String(Math.round(elapsed % 60)).padStart(2, '0');
    this.instBroadcast(inst, { t: 'notice', m: change > 0 ? `Prova completata in ${mm}:${ss}! Sigillo +${oldKl} → +${newKl}` : `Prova completata fuori tempo (${mm}:${ss}). Sigillo +${oldKl} → +${newKl}` });
    const names = this.instMembers(inst).map(q => q.name);
    if (change >= 2) this.broadcast({ t: 'sys', m: `${names.join(', ')} ${names.length > 1 ? 'hanno' : 'ha'} completato la ${dg.trial} +${oldKl} in ${mm}:${ss}!` });
    this.sendTrialState(inst);
  }

  trialRewards(q, kl, inTime, dg = DUNGEON) {
    const got = [];
    const give = (id, n = 1, inst = null) => {
      const left = this.addItem(q, id, n, 0, inst);
      if (left) { if (inst) this.dropInstance(inst, q.x, q.z, q.id); else this.spawnDrop(id, left, q.x, q.z, q.id); }
    };
    const rolls = Math.min(6, 1 + Math.floor(kl / 2) + (inTime ? 1 : 0)) + (dg.scrigno ? 1 : 0);   // scrigno del tesoro aperto: un pezzo in più
    for (let i = 0; i < rolls; i++) {
      let r = rollRarity('boss');
      if (kl >= 6) r = Math.max(r, 2);
      if (kl >= 10) r = Math.max(r, 3);
      // pezzi della classe, qualche livello sopra il personaggio (dal 30 in su, il sigillo alto alza il livello: shared/cofani.js)
      const it = this.premioEquip(q, livPremioProva(q.lvl, kl, dg.livPremi), null, r);
      if (!it) continue;
      give(it.id, 1, it);
      got.push(`${colNome(it)} (${RARITIES[r].name})`);
    }
    const arma = this.assetato(q, SETE.prova + SETE.provaSigillo * kl);          // la Prova disseta (server/anime.js)
    if (arma) { give(arma.id, 1, arma); got.push(`${colNome(arma)} (${RARITIES[4].name})`); }
    const ess = Math.ceil(kl / 2) + (dg.livPremi ? 1 : 0) + (dg.scrigno ? 1 : 0);   // la Forgia rende un'essenza in più, lo scrigno un'altra
    give('essenza_celeste', ess); got.push(`Essenza Celeste x${ess}`);
    const gems = Object.keys(GEM_TYPES);
    const gem = `gemma_${gems[randi(0, gems.length - 1)]}_${kl >= 8 ? 2 : 1}`;
    give(gem); got.push(ITEMS[gem].name);
    const stones = 1 + Math.floor(kl / 4);
    give('pietra_affinamento', stones); got.push(`Pietra dell'Affinamento x${stones}`);
    const tael = Math.round(1500 * kl * (inTime ? 1 : 0.5) * (dg.livPremi ? 1.4 : 1) * (dg.scrigno ? 1.3 : 1));
    q.ch.tael += tael; got.push(`${tael.toLocaleString('it-IT')} tael`);
    this.gainExp(q, Math.round(expToNext(q.lvl) * (dg.livPremi ? 0.06 : 0.05) * (1 + kl * 0.1) * (inTime ? 1 : 0.5)));
    q.selfDirty = true;
    this.send(q, { t: 'dg_reward', got });
  }

  sendTrialState(inst) {
    if (inst.inc) return this.statoIncursione(inst);
    const boss = this.ents.get(inst.bossId), dg = inst.dg;
    const elapsed = NOW() - inst.start;
    this.instBroadcast(inst, {
      t: 'dg', dg: dg.id, name: dg.name, kl: inst.kl, affixes: inst.affixes, elapsed, limit: dg.timeLimit * 1000, penalty: inst.deaths * dg.deathPenalty * 1000,
      forces: Math.round(inst.forces * 10) / 10, need: dg.forcesNeeded, deaths: inst.deaths, bossName: dg.id === 'cripta' ? 'Custode' : boss ? boss.name.split(',')[0] : 'Boss',
      boss: inst.bossDead ? 0 : boss ? Math.round(boss.hp / boss.maxHp * 1000) / 10 : 100, bossDead: inst.bossDead ? 1 : 0,
      done: inst.done ? 1 : 0, result: inst.result, closeIn: inst.closeAt ? Math.max(0, inst.closeAt - NOW()) : 0,
      po: dg.porte, rit: inst.ritorno ? inst.ritorno.id : '', tes: inst.scrigno ? 1 : 0,
      chi: this.instMembers(inst).map(q => [q.id, r1(q.x - inst.ox), r1(q.z - inst.oz), q.dead ? 1 : 0]),
    });
  }

  updateTrial(inst, t, regen) {
    if (inst.inc) return this.updateIncursione(inst, t);             // gli Esattori (server/incursioni.js)
    if (inst.timers.length) inst.timers = inst.timers.filter(tm => { if (t >= tm.at) { tm.fn(); return false; } return true; });
    if (regen && inst.hazards.length) {
      inst.hazards = inst.hazards.filter(h => h.until > t);
      const env = { kind: 'env', id: 0, name: 'Braci ardenti' };
      for (const h of inst.hazards) for (const q of this.instMembers(inst)) {
        if (q.dead || Math.hypot(q.x - h.x, q.z - h.z) > h.r) continue;
        this.fx(q, { k: 'hit', s: 0, d: q.id, v: h.dmg, dot: 1, sk: 'brace' });
        this.applyDamage(q, h.dmg, env);
      }
    }
    if (!inst.done && !inst.overtime && (t - inst.start) / 1000 + inst.deaths * inst.dg.deathPenalty > inst.dg.timeLimit) {
      inst.overtime = true;
      this.instBroadcast(inst, { t: 'notice', m: 'Tempo scaduto! Potete completare la prova, ma il sigillo scenderà.' });
    }
    this.tickProva(inst, t);   // leve, Braciere del Ritorno, trappole (server/prove.js)
    if (t - inst.lastSend >= 1000) { inst.lastSend = t; this.sendTrialState(inst); }
    if (inst.closeAt && t >= inst.closeAt) this.closeTrial(inst);
  }

  // disconnesso: chi cade dalla rete non abbassa il sigillo (può rientrare, vedi rientra); se la prova si chiude
  // incompiuta senza più nessuno dentro, il sigillo scende in closeTrial
  leaveTrial(p, silent, disconnesso = false) {
    if (!p.inst) return;
    const inst = this.instances.get(p.inst);
    p.inst = null;
    if (inst) {
      inst.members.delete(p.id);
      if (!inst.done && p.id === inst.owner && inst.key && !disconnesso) {
        inst.key.kl = Math.max(inst.dg.startKey, inst.kl - 1);
        p.invDirty = true;
        inst.key = null;
        const giu = Math.max(inst.dg.startKey, inst.kl - 1);
        if (!silent) this.sys(p, `Hai abbandonato la prova: il sigillo ${giu < inst.kl ? 'scende' : 'resta'} a +${giu}.`);
      }
      if (!inst.members.size) this.closeTrial(inst);
    }
    if (!silent) {
      const sp = villageSpawn(p.kingdom);
      if (p.dead) { p.dead = false; p.hp = p.maxHp; this.touch(p); p.selfDirty = true; }
      p.known.clear(); p.knownVis.clear();
      this.teleport(p, sp.x, sp.z);
      this.send(p, { t: 'dg_end' });
    }
  }

  closeTrial(inst) {
    for (const q of this.instMembers(inst)) this.leaveTrial(q);
    if (!inst.done && inst.key) {   // chiusa incompiuta (il capo si era disconnesso): il sigillo scende come per un abbandono
      inst.key.kl = Math.max(inst.dg.startKey, inst.kl - 1);
      inst.key = null;
      const capo = this.ents.get(inst.owner);
      if (capo) capo.invDirty = true;
    }
    for (const id of inst.mobs) { const m = this.ents.get(id); if (m) this.remove(m); }
    this.pozze = this.pozze.filter(z => z.inst !== inst.id);   // pozze ardenti dei boss della Prova
    for (const e of [...this.ents.values()]) {
      if (e.kind === 'mob' && e.inst === inst.id) this.remove(e);
      if (e.kind === 'drop' && e.x > inst.ox + inst.dg.boundsMin[0] - 20 && e.x < inst.ox + inst.dg.boundsMax[0] + 20) this.remove(e);
    }
    this.instSlots[inst.slot] = null;
    this.instances.delete(inst.id);
  }

  // ------------------------------------------------------------ gruppi
  playerByName(n) {
    const name = String(n || '').toLowerCase();
    return [...this.players].find(q => q.name.toLowerCase() === name) || null;
  }

  partyOf(p) { return p.party ? this.parties.get(p.party) : null; }

  partySys(party, m) { for (const id of party.members) { const q = this.ents.get(id); if (q) this.sys(q, m); } }

  onPartyInvite(p, q) {
    if (!q || q.kind !== 'player' || !q.online) return this.err(p, 'Giocatore non trovato');
    if (q === p) return;
    if (q.kingdom !== p.kingdom) return this.err(p, 'Puoi formare gruppi solo con il tuo regno');
    if (q.party) return this.err(p, `${q.name} è già in un gruppo`);
    const party = this.partyOf(p);
    if (party && party.leader !== p.id) return this.err(p, 'Solo il capogruppo può invitare');
    if (party && party.members.length >= 5) return this.err(p, 'Il gruppo è al completo');
    q.pendingInvite = { from: p.id, at: NOW() };
    this.send(q, { t: 'pinv', from: p.id, n: p.name });
    this.sys(p, `Invito inviato a ${q.name}.`);
  }

  onPartyReply(q, ok) {
    const inv = q.pendingInvite;
    q.pendingInvite = null;
    if (!inv || NOW() - inv.at > 60000) return;
    const p = this.ents.get(inv.from);
    if (!p || p.kind !== 'player' || !p.online) return this.err(q, "L'invito non è più valido");
    if (!ok) return this.sys(p, `${q.name} ha rifiutato l'invito.`);
    if (q.party) return;
    let party = this.partyOf(p);
    if (!party) {
      party = { id: this.nextParty++, leader: p.id, members: [p.id] };
      this.parties.set(party.id, party);
      p.party = party.id;
    }
    if (party.members.length >= 5) return this.err(q, 'Il gruppo è al completo');
    party.members.push(q.id);
    q.party = party.id;
    this.partySys(party, `${q.name} si è unit${oa(q)} al gruppo.`);
  }

  // disconnesso: il posto resta tenuto per RIENTRO_MS (party.assenti) e il gruppo non si scioglie nel frattempo
  leaveParty(p, silent, disconnesso = false) {
    const party = this.partyOf(p);
    if (!party) return;
    party.members = party.members.filter(id => id !== p.id);
    p.party = null;
    this.send(p, { t: 'party', none: 1 });
    if (!silent) this.sys(p, 'Hai lasciato il gruppo.');
    if (disconnesso) {
      party.assenti = party.assenti || new Map();
      party.assenti.set(p.ch.id, { n: p.name, cls: p.cls, lvl: p.lvl, until: NOW() + RIENTRO_MS });
    }
    if (this.controllaAssenti(party)) return;
    if (party.leader === p.id) party.leader = party.members[0];
    party.last = '';
    this.partySys(party, disconnesso ? `${p.name} si è disconness${oa(p)}: se rientra entro 5 minuti torna nel gruppo.` : `${p.name} ha lasciato il gruppo.`);
  }

  onPartyKick(p, id) {
    const party = this.partyOf(p);
    if (!party || party.leader !== p.id) return this.err(p, 'Solo il capogruppo può espellere');
    const q = this.ents.get(id);
    if (!q || !party.members.includes(q.id) || q === p) return;
    this.sys(q, 'Il capogruppo ti ha tolto dal gruppo.');
    this.leaveParty(q, true);
  }

  // ------------------------------------------------------------ chat e comandi
  onChat(p, raw) {
    let msg = String(raw || '').replace(/[\u0000-\u001f]/g, '').slice(0, 200).trim();
    if (!msg) return;
    if (msg[0] === '/') return this.command(p, msg);
    if (p.inst && this.chatTegata(p, msg)) return;          // con Tegata la parola può non essere più tua (server/finale.js)
    if (!'#%@'.includes(msg[0])) this.ricordaDetto(p, msg.replace(/^!\s*/, ''));
    msg = this.collegaOggetti(p, msg);   // «[[3]]» = oggetto della casella 3 mostrato in chat (server/sociale.js)
    if (!msg) return;
    if (msg[0] === '!') {
      const m = msg.slice(1).trim();
      if (!m) return;
      for (const q of this.players) if (q.kingdom === p.kingdom) this.send(q, { t: 'chat', ch: 'shout', n: p.name, kd: p.kingdom, m });
      return;
    }
    if (msg[0] === '#') {
      const party = this.partyOf(p), m = msg.slice(1).trim();
      if (!party) return this.sys(p, 'Non sei in un gruppo.');
      if (!m) return;
      for (const id of party.members) { const q = this.ents.get(id); if (q) this.send(q, { t: 'chat', ch: 'party', n: p.name, kd: p.kingdom, m }); }
      return;
    }
    if (msg[0] === '%') return this.parlaCasata(p, msg.slice(1).trim());          // la casata (server/casata.js)
    if (msg[0] === '@') {
      const sp = msg.indexOf(' ');
      if (sp < 0) return;
      const name = msg.slice(1, sp).toLowerCase(), m = msg.slice(sp + 1).trim();
      const q = [...this.players].find(x => x.name.toLowerCase() === name);
      if (!q) return this.sys(p, 'Giocatore non trovato o non in linea.');
      this.send(q, { t: 'chat', ch: 'wh', n: p.name, m });
      this.send(p, { t: 'chat', ch: 'wh', n: p.name, to: q.name, m });
      return;
    }
    for (const q of this.players) if (dist(q, p) < 50) this.send(q, { t: 'chat', ch: 'say', id: p.id, n: p.name, kd: p.kingdom, m: msg });
  }

  command(p, line) {
    const [cmdRaw, ...a] = line.slice(1).split(/\s+/);
    const c = (cmdRaw || '').toLowerCase();
    const sys = m => this.sys(p, m);
    switch (c) {
      case 'aiuto': case 'help':
        sys('Qualcosa non va? /segnala e poi che cosa è successo: lo legge chi tiene il server, con dove eri e che cosa stavi facendo.');
        sys('Comandi: /online, /pos, /ora, /meteo, /invita nome, /lascia, /espelli nome, /titolo [id], /aiuto. Chat: !testo = grido al regno, #testo = gruppo, %testo = casata, @nome testo o /s nome testo = sussurro, /r = rispondi, [[3]] = mostra l\'oggetto della casella 3. Amici e scambi: /amico nome, /amici, /scambia nome.');
        if (p.gm) sys('GM: /item id [n] [+liv] [rarità 0-4], /level n, /exp n, /tael n, /tp x z | /tp nome | /tp fenice|tigre|drago|selva|distesa|vestigia|lago|arena, /missione c01..c34|fatta|giorno, /spawn mostro [n] [raggio], /heal, /vita %, /risorsa, /punti, /suprema, /abilita id livello, /uccidi, /pronto [livello], /grado 1-5, /potenzia n, /prova cripta|forgia|giardino [sigillo], /vicino mostro, /presso fabbro, /sfida boss, /immortale, /pioggia, /sali, /via nome, /segreto [id | nessuno | tutti duelli], /destriero livello, /sigillo livello, /pianta [n], /invisibile, /rate exp|drop|tael valore, /items, /mobs, /save, /annuncio testo, /boss [id qui|via|tra min], /gigante salta|cede|segno|anello, /onore n, /stagione [chiudi|punti n], /impresa id Cielo: /ora 0-24 | ferma | vai, /meteo tempo [zona | tutte] | auto.');
        return;
      case 'invita': return this.onPartyInvite(p, this.playerByName(a[0]));
      case 'lascia': return this.leaveParty(p);
      case 'espelli': { const q = this.playerByName(a[0]); return q ? this.onPartyKick(p, q.id) : sys('Giocatore non trovato.'); }
      case 'online': return sys(`In linea (${this.players.size}): ${[...this.players].map(q => `${q.name} [${q.lvl}]`).join(', ')}`);
      case 'pos': return sys(`Posizione: ${Math.round(p.x)}, ${Math.round(p.z)}`);
      case 'segnala': return this.segnala(p, a.join(' '));
    }
    if (this.comandoAltoLivello(p, c, a)) return;   // /titolo, e per i GM /boss, /onore, /stagione, /impresa
    if (this.comandoSociale(p, c, a)) return;   // /s /r /amico /amici /scambia (server/sociale.js)
    if (this.comandoCasata(p, c, a)) return;   // /c /aduna /casata (server/casata.js)
    if (this.comandoCielo(p, c, a)) return;   // /ora, /meteo (server/cielo.js)
    if (this.comandoLuoghi(p, c, a)) return;  // /rito (server/luoghi.js)
    if (this.comandoProvaTutto(p, c, a)) return;   // GM: /pronto /prova /vicino /immortale /pioggia /sali (server/provatutto.js)
    if (!p.gm) return sys('Comando sconosciuto. Scrivi /aiuto');
    switch (c) {
      case 'segnalazioni': {
        // le ultime scritte da chi gioca (tutte stanno in data/segnalazioni.log); `errori`: quelli arrivati da soli; `misure`: come va a ognuno
        if (a[0] === 'errori') {
          const v = [...(this.erroriVisti || new Map())].sort((x, y) => y[1].n - x[1].n).slice(0, 12);
          if (!v.length) return sys('Nessun errore nei giochi collegati, da quando il server è acceso.');
          for (const [che, e] of v) sys(`${e.n}× ${che} (${[...e.chi].slice(0, 4).join(', ')})`);
          return;
        }
        if (a[0] === 'misure') {
          const v = [...(this.misure || new Map()).values()].slice(-12);
          if (!v.length) return sys('Nessuna misura ancora: arrivano tre minuti dopo l\'entrata.');
          for (const x of v) { const c = x.client; sys(`${x.nome}: ${c.mezzo > 0 ? Math.round(1000 / c.mezzo) : c.fps || '?'} fotogrammi al secondo, il peggiore ${c.peggio || '?'} ms, grafica ${['bassa', 'media', 'alta'][c.qualita] || '?'}, ${c.scheda || '?'}, ${c.schermo || '?'}, linea ${c.linea ?? '?'} ms`); }
          return;
        }
        const v = (this.segnalazioni || []).slice(-(clamp(parseInt(a[0], 10) || 5, 1, 20)));
        if (!v.length) return sys('Nessuna segnalazione da quando il server è acceso (quelle di prima sono in data/segnalazioni.log).');
        for (const x of v) sys(`${x.quando.slice(11, 16)} ${x.nome} [${x.liv}] ${x.dove} (${x.x}, ${x.z}): ${x.testo}`);
        return;
      }
      case 'registrazioni': {
        // chiuse: chi non ha già un account non può farsene uno. Si aprono la sera in cui arrivano gli amici, poi si richiudono.
        if (a[0] === 'apri' || a[0] === 'chiudi') { this.cfg.registrazioni = a[0] === 'apri'; this.saveConfig(); }
        return sys(`Registrazioni ${this.cfg.registrazioni === false ? 'chiuse: chi non ha un account non entra' : 'aperte'}. /registrazioni apri | chiudi`);
      }
      case 'item': {
        const id = a[0];
        if (!Object.hasOwn(ITEMS, id || '')) return sys('Oggetto inesistente. Scrivi /items per la lista.');
        const n = clamp(parseInt(a[1], 10) || 1, 1, STACK_MAX), up = clamp(parseInt(a[2], 10) || 0, 0, UPGRADE.max);
        const r = clamp(parseInt(a[3], 10) || 0, 0, 4);
        let left = 0;
        if (ITEMS[id].stack) left = this.addItem(p, id, n);
        else for (let k = 0; k < n; k++) { const it = ITEMS[id].fissi ? this.pezzoUnico(id, r) : makeEquip(id, r, up); it.up = up; left += this.addItem(p, id, 1, up, it); }
        return sys(left ? 'Inventario pieno.' : `Ricevuto: ${ITEMS[id].name} x${n}${up ? ' +' + up : ''}${r ? ' (' + RARITIES[r].name + ')' : ''}`);
      }
      case 'level': {
        const L = clamp(parseInt(a[0], 10) || 1, 1, MAX_LEVEL), diff = L - p.lvl;
        p.lvl = L; p.ch.lvl = L; p.ch.exp = 0; delete p.ch.ferma;
        if (diff > 0) { p.ch.statPts += diff * 3; p.ch.skillPts += diff; }
        this.recalc(p); p.hp = p.maxHp; if (p.rtype === 'mana') p.res = p.rmax; this.touch(p);
        this.autoQuickbar(p, false);
        sys(`Livello impostato a ${L}.`);
        if (p.ch.mis) { if (diff > 0) this.missioniLivello(p, L - diff); else { this.giornoMissioni(p, true); this.mandaMissioni(p); } }
        return;
      }
      case 'exp': return this.gainExp(p, Math.max(0, parseInt(a[0], 10) || 0));
      case 'tael': p.ch.tael = Math.max(0, p.ch.tael + (parseInt(a[0], 10) || 0)); p.selfDirty = true; return;
      case 'tp': {
        if (a.length >= 2 && !isNaN(+a[0]) && !isNaN(+a[1])) return this.teleport(p, +a[0], +a[1]);
        if (Object.hasOwn(KINGDOMS, a[0])) { const s = villageSpawn(a[0]); return this.teleport(p, s.x, s.z); }
        if (Object.hasOwn(MAPPE, a[0] || '')) { const s = arrivoMappa(a[0]); return this.teleport(p, s.x, s.z); }   // /tp selva | distesa | arena
        { const l = LUOGHI.find(q => q.id === a[0]); if (l) { const s = luogoMondo(l, 0, (l.cancello ? l.cancello.z : l.libero) + 4); return this.teleport(p, s.x, s.z); } }   // /tp borgo | giardino | torre | cimitero | ponte
        const q = [...this.players].find(x => x.name.toLowerCase() === String(a[0]).toLowerCase());
        if (!q) return sys('Destinazione non trovata.');
        return this.teleport(p, q.x + 1.5, q.z);
      }
      case 'spawn': {
        const ty = a[0];
        if (!Object.hasOwn(MOBS, ty || '')) return sys('Mostro inesistente. Scrivi /mobs per la lista.');
        // terzo parametro facoltativo: raggio della dispersione (predefinito 5), usato da tools/sim per gruppi compatti
        const n = clamp(parseInt(a[1], 10) || 1, 1, 30), rg = clamp(parseFloat(a[2]) || 5, 0.05, 30);
        for (let i = 0; i < n; i++) this.spawnMob(ty, p.x + rand(-rg, rg), p.z + rand(-rg, rg), null, true).evocato = true;
        return;
      }
      case 'sgombra': {                                                          // toglie chi è stato chiamato con /spawn, fantocci compresi, entro 80 metri
        const via = [...this.ents.values()].filter((e) => e.evocato && dist(e, p) < 80);
        for (const e of via) this.remove(e);
        return sys(via.length ? `Via: ${via.length}.` : 'Qui non c\'è nessuno chiamato con /spawn.');
      }
      case 'heal': p.hp = p.maxHp; if (p.rtype !== 'ira') p.res = p.rmax; p.selfDirty = true; this.touch(p); return;
      case 'risorsa': p.res = p.rmax; p.selfDirty = true; return;
      case 'vita': {                                                             // per le prove: /vita % (0 = cadi)
        const v = clamp(parseFloat(a[0]), 0, 100);
        if (!Number.isFinite(v) || p.dead) return;
        if (v <= 0) return this.playerDie(p, { kind: 'env', id: 0, name: 'GM' });
        p.hp = Math.max(1, Math.round(p.maxHp * v / 100)); p.resDirty = true; this.touch(p);
        return;
      }
      case 'abilita': {                                                          // per le prove: /abilita id livello
        const sk = SKILLS[a[0]];
        if (!sk || sk.cls !== p.cls || sk.mount) return sys('Abilità inesistente o di un\'altra classe.');
        const l = p.ch.skills[radiceDi(a[0])] = clamp(parseInt(a[1], 10) || 1, 1, SKILL_MAX);
        p.selfDirty = true;
        return sys(`${sk.name} portata al livello ${l}.`);
      }
      case 'punti': p.pts = PTS_MAX; p.lastCombat = NOW(); p.selfDirty = true; return;                 // per le prove: punti combo/sfere/cariche al massimo
      case 'pieno': return this.riempi(p);                                       // per le prove: il colpo finale pronto al massimo, come lo vuole la Via (server/mano.js)
      case 'anima': return this.comandoAnima(p, a.join(' '));                     // per le prove: /anima [id o nome | nessuna | borsa]
      case 'mestiere': return this.comandoMestiere(p, a);                        // /mestiere impara k | punti k n | roba n | nodo tipo fascia
      case 'guardaroba': return this.comandoGuardaroba(p, a);                     // /guardaroba tutto | niente | spoglia | caso | z.s=ombra4 t.dr=giada au=corvi…
      case 'mercato': return this.comandoMercato(p, a);                           // /mercato prova | giorno | venduto | svuota
      case 'cofani': return this.comandoCofani(p, a);                             // i tre cofani di Yun e l'albo: /cofani pronti 6 8
      case 'segreto': return this.comandoSegreto(p, a.join(' '));                 // per le prove: /segreto [id o nome | nessuno | tutti duelli]
      case 'ricarica': this.azzeraRicariche(p); return sys('Tecniche pronte.');
      case 'lampo': case 'slancio': case 'barcolla': return this.provaMano(p, c, parseInt(a[0], 10));
      case 'suprema': p.supAt = 0; p.selfDirty = true; return;           // per le prove: barra Suprema piena
      case 'uccidi': {
        let best = null, bd = 20;
        for (const e of this.ents.values()) {
          if (e.kind !== 'mob' || e.hp <= 0 || e.d.dummy) continue;
          const dd = dist(e, p);
          if (dd < bd) { bd = dd; best = e; }
        }
        if (!best) return sys('Nessun nemico entro 20 metri.');
        best.aggro.set(p.id, (best.aggro.get(p.id) || 0) + best.hp);
        this.applyDamage(best, best.hp, p);
        return;
      }
      case 'invisibile': p.hidden = !p.hidden; return sys(p.hidden ? 'I mostri non ti vedono più (per le prove e le foto).' : 'I mostri ti vedono di nuovo.');
      case 'pianta': {                                                           // per le prove: /pianta n forza la variante delle Prove che apri (senza numero: quella della settimana)
        const v = parseInt(a[0], 10);
        p.piantaForzata = Number.isInteger(v) ? v : undefined;
        return sys(Number.isInteger(v) ? `Le Prove che apri useranno la variante ${v}.` : 'Le Prove che apri useranno la variante della settimana.');
      }
      case 'sigillo': {
        const L = clamp(parseInt(a[0], 10) || DUNGEON.startKey, DUNGEON.startKey, DUNGEON.maxKey);
        const key = p.ch.inv.find(x => x && x.id === 'sigillo_prova');
        if (key) key.kl = L; else this.addItem(p, 'sigillo_prova', 1, 0, { id: 'sigillo_prova', n: 1, kl: L });
        p.invDirty = true;
        return sys(`Sigillo della Prova impostato a +${L}.`);
      }
      case 'destriero': {
        const L = clamp(parseInt(a[0], 10) || 1, 1, HORSE.maxLevel);
        p.ch.horse = { lvl: L, exp: 0 }; this.recalc(p); p.vis++; this.touch(p); p.selfDirty = true;
        return sys(`Destriero impostato al livello ${L}.`);
      }
      case 'via': {
        if (!CLASSES[p.cls].vie.includes(a[0])) return sys(`Vie disponibili: ${CLASSES[p.cls].vie.join(', ')}`);
        this.cambiaVia(p, a[0]);
        return sys(`Via impostata: ${VIE[a[0]].name}`);
      }
      case 'rate': {
        const k = a[0], v = parseFloat(a[1]);
        if (!['exp', 'drop', 'tael'].includes(k) || !(v > 0)) return sys('Uso: /rate exp|drop|tael valore (es. /rate exp 2)');
        this.cfg.rates[k] = v; this.saveConfig();
        return this.broadcast({ t: 'sys', m: `Moltiplicatore ${k} impostato a x${v}.` });
      }
      case 'items': return sys(Object.keys(ITEMS).join(', '));
      case 'mobs': return sys(Object.keys(MOBS).join(', '));
      case 'save': this.saveAll(); this.db.save(); return sys('Salvataggio completato.');
      case 'missione': return this.comandoMissione(p, a);   // /missione c05 | fatta | giorno
      case 'incursione': return this.comandoIncursione(p, a); // /incursione omote | nanashi | kotoba (da dentro: fase n, vita %, mossa nome)
      case 'appare': return this.comandoAppare(p, a);       // /appare omote | nanashi | kotoba | tutti
      case 'risposta': return this.comandoRisposta(p, a);   // /risposta no | si | annulla: che cosa si è detto a Tegata (server/finale.js)
      case 'incontro': return this.comandoIncontro(p, a);             // /incontro fuoco: la missione aperta, davanti al posto
      case 'campana': return this.suonaCampana(p, p.kingdom);          // /campana: suona adesso quella del proprio villaggio, senza contare i giorni
      case 'annuncio': return this.broadcast({ t: 'notice', m: a.join(' ').slice(0, 120) });
    }
    sys('Comando sconosciuto. Scrivi /aiuto');
  }

  // ------------------------------------------------------------ inventario
  addItem(p, id, n = 1, up = 0, inst = null) {
    const it = ITEMS[id], inv = p.ch.inv;
    if (it.stack) {
      for (let i = 0; i < INV_SIZE && n > 0; i++) {
        const s = inv[i];
        if (s && s.id === id && s.n < STACK_MAX) { const k = Math.min(n, STACK_MAX - s.n); s.n += k; n -= k; }
      }
      for (let i = 0; i < INV_SIZE && n > 0; i++) if (!inv[i]) { const k = Math.min(n, STACK_MAX); inv[i] = { id, n: k, up: 0 }; n -= k; }
    } else {
      for (let i = 0; i < INV_SIZE && n > 0; i++) if (!inv[i]) {
        inv[i] = inst ? normalizeEquip({ ...inst, n: 1, b: (inst.b || []).map(x => [...x]), s: [...(inst.s || [])] }) : makeEquip(id, 0, up);
        inst = null; n--;
      }
    }
    p.invDirty = true;
    return n;
  }

  canAdd(p, id, n) {
    const it = ITEMS[id];
    let room = 0;
    for (const s of p.ch.inv) {
      if (!s) room += it.stack ? STACK_MAX : 1;
      else if (it.stack && s.id === id) room += STACK_MAX - s.n;
      if (room >= n) return true;
    }
    return room >= n;
  }

  countItem(p, id) { return p.ch.inv.reduce((s, x) => s + (x && x.id === id ? x.n : 0), 0); }

  takeItem(p, id, n) {
    if (this.countItem(p, id) < n) return false;
    const inv = p.ch.inv;
    for (let i = 0; i < INV_SIZE && n > 0; i++) {
      const s = inv[i];
      if (s && s.id === id) { const k = Math.min(n, s.n); s.n -= k; n -= k; if (s.n <= 0) inv[i] = null; }
    }
    p.invDirty = true;
    return true;
  }

  canEquip(p, it) {
    if (it.lvl > p.lvl) return `Serve il livello ${it.lvl}`;
    if (it.type === 'weapon' && !CLASSES[p.cls].weapons.includes(it.wt)) return 'La tua classe non può usare questa arma';
    return null;
  }

  equip(p, slot) {
    const s = p.ch.inv[slot];
    if (!s) return;
    const it = ITEMS[s.id], es = equipSlotOf(it);
    if (!es) return;
    const e = this.canEquip(p, it);
    if (e) return this.err(p, e);
    p.ch.inv[slot] = p.ch.equip[es];
    p.ch.equip[es] = s;
    this.afterEquip(p);
  }

  afterEquip(p) {
    this.destaAnima(p);
    if (p.impugna !== p.ch.equip.weapon) { p.impugna = p.ch.equip.weapon; this.spegniAnime(p); }          // cambiata l'arma: quello che la sua anima aveva acceso si spegne
    this.recalc(p);
    p.invDirty = true; p.vis++; this.touch(p);
  }

  onMoveItem(p, a, b) {
    if (!a || !b) return;
    const inv = p.ch.inv, eq = p.ch.equip;
    const validInv = i => Number.isInteger(i) && i >= 0 && i < INV_SIZE;
    if (a.k === 'i' && b.k === 'i') {
      if (!validInv(a.i) || !validInv(b.i) || a.i === b.i) return;
      const sa = inv[a.i], sb = inv[b.i];
      if (!sa) return;
      if (sb && sa.id === sb.id && ITEMS[sa.id].stack) {
        const k = Math.min(sa.n, STACK_MAX - sb.n);
        sb.n += k; sa.n -= k;
        if (sa.n <= 0) inv[a.i] = null;
      } else { inv[a.i] = sb; inv[b.i] = sa; }
      p.invDirty = true;
    } else if (a.k === 'i' && b.k === 'e') {
      if (!validInv(a.i) || !inv[a.i]) return;
      if (equipSlotOf(ITEMS[inv[a.i].id]) !== b.i) return this.err(p, 'Questo oggetto non va in quello spazio');
      this.equip(p, a.i);
    } else if (a.k === 'e' && b.k === 'i') {
      if (!EQUIP_SLOTS.includes(a.i) || !eq[a.i] || !validInv(b.i)) return;
      const target = inv[b.i];
      if (!target) { inv[b.i] = eq[a.i]; eq[a.i] = null; this.afterEquip(p); }
      else if (equipSlotOf(ITEMS[target.id]) === a.i) this.equip(p, b.i);
      else {
        const free = inv.findIndex(x => !x);
        if (free < 0) return this.err(p, 'Inventario pieno');
        inv[free] = eq[a.i]; eq[a.i] = null; this.afterEquip(p);
      }
    }
  }

  onDropItem(p, i) {
    const s = p.ch.inv[i];
    if (!s || p.dead) return;
    if (ITEMS[s.id].type === 'key') return this.err(p, 'Il Sigillo della Prova non si può gettare');
    p.ch.inv[i] = null;
    p.invDirty = true;
    this.add({ kind: 'drop', item: { ...s }, x: p.x + rand(-1, 1), z: p.z + rand(-1, 1), owner: 0, ownerUntil: 0, expire: NOW() + 60000 });
  }

  // `daSe`: non l'ha chiesto chi gioca, gli vola addosso perché ci è passato vicino (gioco.gd, _segue_bottino). Solo ciò che si è guadagnato, da un po' più lontano; con la borsa piena lo si dice una volta ogni tanto.
  onPickup(p, id, daSe = false) {
    const d = this.ents.get(id);
    if (!d || d.kind !== 'drop' || p.dead) return;
    if (dist(d, p) > (daSe ? 9 : 4)) return;
    if (daSe && !(d.owner && (d.owner === p.id || (d.ownerParty && d.ownerParty === p.party)))) return;
    if (d.owner && d.owner !== p.id && !(d.ownerParty && d.ownerParty === p.party) && NOW() < d.ownerUntil) return this.err(p, 'Questo bottino appartiene a un altro giocatore');
    const it = ITEMS[d.item.id];
    if (!this.canAdd(p, d.item.id, d.item.n)) {
      if (daSe && NOW() < (p.pienoDetto || 0)) return;
      p.pienoDetto = NOW() + 30000;
      return this.err(p, 'Inventario pieno');
    }
    this.addItem(p, d.item.id, d.item.n, d.item.up, it.stack ? null : d.item);
    this.remove(d);
    const r = d.item.r || 0;
    this.send(p, { t: 'gain', item: it.name, n: d.item.n, up: d.item.up, r, ...(d.item.an ? { an: d.item.an } : {}) });
    this.missioniRaccolta(p, d.item.id, d.item.n);
    if (r >= 4) this.broadcast({ t: 'sys', m: `${p.name} ha trovato un oggetto Leggendario: ${colNome(d.item)}!` });
  }

  onUse(p, i) {
    if (p.dead) return;
    const s = p.ch.inv[i];
    if (!s) return;
    const it = ITEMS[s.id];
    if (equipSlotOf(it)) return this.equip(p, i);
    if (it.type === 'potion') {
      if (it.hp && p.hp >= p.maxHp) return this.err(p, 'La vita è già al massimo');
      if (it.mpPct && p.rtype !== 'mana') return this.err(p, 'Non usi il Mana');
      if (it.mpPct && p.res >= p.rmax) return this.err(p, 'Il Mana è già al massimo');
      if (it.hp) this.heal(p, it.hp);
      if (it.mpPct) { p.res = Math.min(p.rmax, p.res + p.rmax * it.mpPct / 100); p.resDirty = true; }
      s.n--; if (s.n <= 0) p.ch.inv[i] = null;
      p.invDirty = true;
      return;
    }
    if (it.type === 'scroll') {
      if (NOW() - p.lastCombat < 5000) return this.err(p, 'Non puoi usarla durante un combattimento');
      s.n--; if (s.n <= 0) p.ch.inv[i] = null;
      p.invDirty = true;
      const sp = villageSpawn(p.kingdom);
      this.fx(p, { k: 'tp', s: p.id });
      return this.teleport(p, sp.x, sp.z);
    }
    if (this.usaDono(p, i)) return;          // cose fatte a mano (server/mestieri.js)
    if (it.type === 'book') return this.sys(p, "I tomi si usano dalla finestra Abilità ({abilita}): premi + su un'abilità di livello 10 o superiore.");
    if (it.type === 'seal') return this.sys(p, 'Il sigillo si usa dal Fabbro, durante un potenziamento.');
    if (it.type === 'material') return this.sys(p, 'Questo oggetto si vende ai mercanti o serve al fabbro.');
  }

  onStat(p, s) {
    if (!['vit', 'str', 'dex', 'int'].includes(s)) return;
    if (p.ch.statPts <= 0) return;
    if (p.ch.stats[s] >= STAT_MAX) return this.err(p, 'Valore massimo raggiunto');
    p.ch.statPts--; p.ch.stats[s]++;
    this.recalc(p);
  }

  onSkillUp(p, sid) {
    const sk = SKILLS[sid];
    if (!sk || sk.cls !== p.cls || sk.mount) return;
    if (!dellaVia(sk, p.ch.via)) return this.err(p, "Questa abilità appartiene a un'altra Via");
    const cur = this.lvlOf(p, sid), r = radiceDi(sid);
    if (!cur) return this.err(p, `Si sblocca al livello ${sk.lvl}`);
    if (cur >= SKILL_MAX) return this.err(p, 'Abilità già al livello massimo');
    if (cur < SKILL_MAX_POINTS) {
      if (p.ch.skillPts <= 0) return this.err(p, 'Nessun punto abilità disponibile');
      p.ch.skillPts--; p.ch.skills[r] = cur + 1;
    } else {
      if (!this.takeItem(p, 'tomo_tecnica', 1)) return this.err(p, 'Serve un Tomo della Tecnica per studiare oltre il livello 10');
      if (Math.random() < BOOK_CHANCE) { p.ch.skills[r] = cur + 1; this.sys(p, `Studio riuscito! ${sk.name} è ora al livello ${cur + 1}.`); }
      else this.sys(p, 'Lo studio non ha dato frutti: il tomo è andato perduto.');
    }
    p.selfDirty = true;
  }

  // La Via si sceglie una volta dalla finestra Abilità; per passare all'altra si torna dal Maestro di un villaggio. Livelli delle tecniche e posti
  // della barra restano (sono del posto, non della Via).
  onVia(p, via) {
    if (p.lvl < VIA_LEVEL) return this.err(p, `Potrai scegliere una Via al livello ${VIA_LEVEL}`);
    if (!VIE[via] || !CLASSES[p.cls].vie.includes(via) || p.ch.via === via || p.dead) return;
    if (p.ch.via) {
      if (![...this.ents.values()].some((e) => e.kind === 'npc' && e.role === 'maestro' && dist(e, p) <= 8)) return this.err(p, 'Per cambiare Via parla col Maestro di un villaggio');
      if (NOW() - p.lastCombat < 6000) return this.err(p, 'Prima finisci di combattere');
    }
    const prima = p.ch.via;
    this.cambiaVia(p, via);
    this.send(p, { t: 'notice', m: prima ? `Ora cammini sulla ${VIE[via].name}` : `Hai intrapreso la ${VIE[via].name}` });
  }

  cambiaVia(p, via) {
    if (p.casting) this.cancelCast(p);
    this.viaPulisci(p); this.manoPulisci(p); this.spegniAnime(p); this.segretiPulisci(p);
    this.fx(p, { k: 'risveglio', s: p.id, a: '', ms: 0 });
    p.ch.via = via;
    p.buffs = p.buffs.filter((b) => b.aura || b.compagno || !Object.values(SKILLS).some((s) => s.buff === b.id && s.cls === p.cls));
    this.recalc(p);
    p.vis++;
    this.autoQuickbar(p, false);
  }

  onQuickbar(p, i, v) {
    if (i < 0 || i >= QB_SIZE) return;
    if (v === null) { p.ch.qb[i] = null; p.selfDirty = true; return; }
    if (!v || typeof v !== 'object') return;
    if (v.k === 's' && SKILLS[v.id] && SKILLS[v.id].cls === p.cls && !SKILLS[v.id].mount) p.ch.qb[i] = { k: 's', id: v.id };
    else if (v.k === 'i' && ITEMS[v.id]) p.ch.qb[i] = { k: 'i', id: v.id };
    else return;
    p.selfDirty = true;
  }

  // ------------------------------------------------------------ PNG, negozi, fabbro
  nearNpc(p, id, roles) {
    const n = this.ents.get(id);
    if (!n || n.kind !== 'npc' || dist(n, p) > 8) return null;
    if (roles && !roles.includes(n.role)) return null;
    return n;
  }

  onNpc(p, id) {
    const n = this.nearNpc(p, id);
    if (!n) return;
    if (this.luoghiPng(p, n)) return;   // fuochi, altare, bracieri, veterano (server/luoghi.js)
    // missioni da dare o da consegnare (server/missioni.js): il loro dialogo si apre accanto alla finestra del PNG;
    // per maestro e guardie prende il posto delle solite frasi
    const mis = this.missioniPng(p, n);
    if (n.role === 'scrivano') { if (!mis) this.missioniPng(p, n, true); this.mestieriPng(p, n); return; }          // il mestiere dopo gli incarichi: si offre in fondo al loro dialogo
    this.mestieriPng(p, n);             // i maestri dei mestieri (server/mestieri.js): il client offre d'imparare accanto a quello che già fanno
    if (mis && (n.role === 'maestro' || n.role === 'guardia')) return;
    if (n.role === 'armi' || n.role === 'erbe') return this.send(p, { t: 'shop', npc: n.id, role: n.role, items: SHOPS[n.role] });
    if (n.role === 'magazziniere') return this.apriDeposito(p, n);
    if (n.role === 'registro') return this.mandaCasata(p, n);          // la Vecchia Ume (server/casata.js)
    if (n.role === 'vessillo') return;                                  // uno stendardo piantato non parla
    if (n.role === 'calderone') return this.beviCalderone(p, n);          // server/mestieri.js
    if (n.role === 'banco' || n.role === 'banditore' || n.role === 'forestiero') return this.mandaMercato(p, n);          // server/mercato.js
    if (n.role === 'fabbro') return this.send(p, { t: 'smith', npc: n.id });
    if (n.role === 'stalliere') return this.send(p, { t: 'stable', npc: n.id });
    if (n.role === 'custode') return this.sendTrialInfo(p, n.id);
    if (n.role === 'araldo') this.mandaOnori(p, n);   // stagione dell'arena e negozio dell'onore (server/altolivello.js)
    if (n.role === 'guida' || n.role === 'araldo') return this.sendViaggio(p, n);
    let m;
    if (n.role === 'maestro') {
      const c = CLASSES[p.cls], liberi = this.segretiLiberi(p).length;
      if (liberi) m = `Ho tre segreti da dirti, e te ne dirò uno solo${liberi > 1 ? `. Per ${liberi} volte` : ''}. Scegli tu quale: finestra Abilità ({abilita}), pagina Segreti. Se poi cambi idea torna a sceglierne un altro: basta che nessuno ti stia combattendo.`;
      else if (p.ch.via) m = `Cammini sulla ${VIE[p.ch.via].name}. Oltre il decimo livello di un'abilità serviranno i Tomi della Tecnica. Se un giorno vorrai provare la ${VIE[c.vie.find(v => v !== p.ch.via)].name}, dimmelo: quello che hai imparato non si perde.`;
      else if (p.lvl < VIA_LEVEL) m = `Giovane ${c.name}, torna da me quando avrai raggiunto il livello ${VIA_LEVEL}. Allora potrai scegliere tra ${c.vie.map(v => VIE[v].name).join(' e ')}.`;
      else m = `Sei pronto. Apri la finestra Abilità ({abilita}) e scegli tra ${c.vie.map(v => VIE[v].name).join(' e ')}. Se cambierai idea, torna da me.`;
    } else {
      m = n.kingdom === p.kingdom ? GUARD_LINES[randi(0, GUARD_LINES.length - 1)] : 'Straniero... tieni la spada nel fodero finché sei tra queste mura.';
    }
    const altra = n.role === 'maestro' && p.ch.via ? CLASSES[p.cls].vie.find((v) => v !== p.ch.via) : undefined;      // il Maestro offre di passare all'altra Via
    this.send(p, { t: 'dialog', npc: n.id, n: `${n.name} — ${NPC_ROLES[n.role].title}`, m, via: altra });
  }

  onBuy(p, npcId, itemId, n) {
    const npc = this.nearNpc(p, npcId, ['armi', 'erbe']);
    if (!npc || !SHOPS[npc.role].includes(itemId)) return;
    const it = ITEMS[itemId];
    n = it.stack ? clamp(n || 1, 1, STACK_MAX) : 1;
    const cost = it.price * n;
    if (p.ch.tael < cost) return this.err(p, 'Tael insufficienti');
    if (!this.canAdd(p, itemId, n)) return this.err(p, 'Inventario pieno');
    p.ch.tael -= cost;
    // un pezzo comprato «vale poco» (`nv`, shared/mercato.js) come quelli dei forestieri: al mercante torna per un niente e il fabbro non ne cava materiali.
    // Senza, i Sandali da 80 tael diventavano un Minerale di Ferro che un forestiero paga 320
    if (it.stack) this.addItem(p, itemId, n); else this.addItem(p, itemId, 1, 0, { ...makeEquip(itemId), nv: 1 });
    p.selfDirty = true;
    this.sys(p, `Acquistato: ${it.name}${n > 1 ? ' x' + n : ''} per ${cost} tael.`);
  }

  onSell(p, npcId, i) {
    const npc = this.nearNpc(p, npcId, ['armi', 'erbe']);
    const s = p.ch.inv[i];
    if (!npc || !s) return;
    if (ITEMS[s.id].type === 'key') return this.err(p, 'Il Sigillo della Prova non si può vendere');
    const it = ITEMS[s.id];
    const val = Math.floor(it.price / 5 * (1 + (s.up || 0) * 0.5) * (1 + (s.r || 0) * 0.6) * (s.nv ? MERCATO.poco : 1)) * s.n;
    p.ch.inv[i] = null;
    p.ch.tael += val;
    p.invDirty = true; p.selfDirty = true;
    this.sys(p, `Venduto: ${nomeDi(s)}${s.n > 1 ? ' x' + s.n : ''} per ${val} tael.`);
  }

  onUpgrade(p, npcId, i, useSeal, useLam = false) {
    if (!this.nearNpc(p, npcId, ['fabbro'])) return;
    const s = normalizeEquip(p.ch.inv[i]);
    if (!s) return;
    const it = ITEMS[s.id];
    if (!equipSlotOf(it)) return this.err(p, 'Il fabbro lavora solo armi e armature');
    if (s.up >= UPGRADE.max) return this.err(p, 'Questo oggetto è già al massimo');
    const lv = s.up, cost = UPGRADE.cost[lv], mat = UPGRADE.mats[lv];
    if (p.ch.tael < cost) return this.err(p, 'Tael insufficienti');
    if (mat && this.countItem(p, mat[0]) < mat[1]) return this.err(p, `Servono ${mat[1]}x ${ITEMS[mat[0]].name}`);
    const risky = lv >= UPGRADE.safeBelow;
    if (useSeal && this.countItem(p, 'sigillo_fabbro') < 1) useSeal = false;
    p.ch.tael -= cost;
    if (mat) this.takeItem(p, mat[0], mat[1]);
    const bonus = Math.min(UPGRADE.failBonusMax, (s.fs || 0) * UPGRADE.failBonus) + this.laminaTempra(p, useLam);          // la lamina dei Battiferro (server/mestieri.js)
    const ok = Math.random() * 100 < UPGRADE.chance[lv] + bonus;
    let destroyed = false, sealUsed = false, down = false;
    if (ok) { s.up++; s.fs = 0; }
    else {
      s.fs = (s.fs || 0) + 1;
      if (risky) {
        if (useSeal) {
          this.takeItem(p, 'sigillo_fabbro', 1); sealUsed = true;
          if (lv >= UPGRADE.downgradeFrom) { s.up--; down = true; }
        } else { p.ch.inv[i] = null; destroyed = true; }
      }
    }
    p.invDirty = true; p.selfDirty = true;
    this.send(p, { t: 'smith_res', ok, destroyed, sealUsed, down, up: s.up, name: nomeDi(s), i, fs: s.fs });
    if (ok && s.up >= 10) this.broadcast({ t: 'sys', m: `${p.name} ha portato ${nomeDi(s)} a +${s.up}!` });
  }

  // Smonta un oggetto in materiali (e restituisce le gemme incastonate).
  onSalvage(p, npcId, i) {
    if (!this.nearNpc(p, npcId, ['fabbro'])) return;
    const s = normalizeEquip(p.ch.inv[i]);
    if (!s || !equipSlotOf(ITEMS[s.id])) return this.err(p, 'Si possono smontare solo armi e armature');
    // quello che «vale poco» (`nv`: comprato da un mercante o da un forestiero, uscito da un sacchetto, del corredo di chi nasce, fatto su misura) non rende materiali:
    // il fabbro lo dice e lo lascia com'è (si può sempre venderlo; le gemme escono con lo Scalpello).
    // La regola: nessuno deve cercare una cosa a più di quanto costa procurarsela, smontaggio compreso (note/mercato.md)
    if (s.nv) return this.err(p, `${nomeDi(s)} non rende materiali: è un pezzo comprato, del corredo di partenza o fatto su misura. Resta com'è${s.s.some(Boolean) ? '; le gemme si tolgono con lo Scalpello' : ''}.`);
    const t = ITEMS[s.id].tier || 1, r = s.r || 0, up = s.up || 0;
    const out = [['minerale_ferro', t + r]];
    if (r >= 2 || up >= 7) out.push(['frammento_obelisco', Math.max(r - 1, 0) + (up >= 7 ? Math.floor(up / 3) : 0)]);
    if (r >= 4 || up >= 10) out.push(['essenza_celeste', 1 + (up >= 12 ? 1 : 0)]);
    for (const gem of s.s) if (gem) out.push([gem, 1]);
    p.ch.inv[i] = null;
    const got = [];
    for (const [id, n] of out) {
      if (n <= 0) continue;
      const left = this.addItem(p, id, n);
      if (left) this.spawnDrop(id, left, p.x, p.z, p.id);
      got.push(`${ITEMS[id].name} x${n}`);
    }
    this.send(p, { t: 'smith_res', salvaged: 1, name: nomeDi(s), got });
    this.sys(p, `Smontato ${ITEMS[s.id].name}: ${got.join(', ')}.`);
  }

  // Applica un modificatore o una gemma a un oggetto (dall'inventario o equipaggiato).
  onApply(p, i, tgt) {
    const m = p.ch.inv[i];
    if (!m || !tgt) return;
    const mi = ITEMS[m.id];
    if (mi.type !== 'mod' && mi.type !== 'gem') return;
    const target = tgt.k === 'e' ? (EQUIP_SLOTS.includes(tgt.i) ? p.ch.equip[tgt.i] : null) : p.ch.inv[tgt.i | 0];
    if (!target || !equipSlotOf(ITEMS[target.id])) return this.err(p, 'Si applica solo ad armi e armature');
    normalizeEquip(target);
    const it = ITEMS[target.id], slot = equipSlotOf(it), tier = it.tier || 1;
    const consume = () => { m.n--; if (m.n <= 0) p.ch.inv[i] = null; };
    let msg = '';
    if (mi.type === 'gem') {
      const free = target.s.indexOf(null);
      if (free < 0) return this.err(p, target.s.length ? 'Nessun incavo libero (usa lo Scalpello per liberarli)' : 'Questo oggetto non ha incavi');
      target.s[free] = m.id; consume();
      msg = `${mi.name} incastonata in ${it.name}.`;
    } else if (mi.mod === 'refine') {
      if (!target.b.length) return this.err(p, 'Questo oggetto non ha bonus da affinare');
      target.b = target.b.map(([k]) => [k, rollValue(k, tier)]); consume();
      msg = `Bonus di ${it.name} affinati.`;
    } else if (mi.mod === 'reroll') {
      if (!target.b.length) return this.err(p, 'Questo oggetto non ha bonus da rimescolare');
      target.b = rollBonuses(slot, tier, target.b.length, []); consume();
      msg = `Bonus di ${it.name} rimescolati.`;
    } else if (mi.mod === 'ascend') {
      if (target.r >= 4) return this.err(p, "L'oggetto è già Leggendario");
      consume();
      if (Math.random() < 0.35) {
        target.r++;
        const R = RARITIES[target.r];
        target.b.push(...rollBonuses(slot, tier, R.bonuses - target.b.length, target.b.map(x => x[0])));
        while (target.s.length < R.sockets) target.s.push(null);
        msg = `Ascensione riuscita! ${it.name} è ora ${R.name}.`;
        if (haAnima(it, target.r)) { target.an = scegliAnima(it.wt, p.ch.via); msg = `Ascensione riuscita! L'anima si desta: ${it.name} è ora ${nomeDi(target)}.`; }
        if (target.r >= 4) this.broadcast({ t: 'sys', m: `${p.name} ha elevato ${it.name} a Leggendario!${target.an ? ` Il suo nome è ${nomeDi(target)}.` : ''}` });
      } else msg = "L'ascensione non è riuscita: il sigillo si è dissolto.";
    } else if (mi.mod === 'extract') {
      const gems = target.s.filter(Boolean);
      if (!gems.length) return this.err(p, 'Nessuna gemma da estrarre');
      consume();
      target.s = target.s.map(() => null);
      for (const gem of gems) { const left = this.addItem(p, gem, 1); if (left) this.spawnDrop(gem, 1, p.x, p.z, p.id); }
      msg = gems.length === 1 ? `Estratta 1 gemma da ${it.name}.` : `Estratte ${gems.length} gemme da ${it.name}.`;
    }
    if (tgt.k === 'e') this.recalc(p);
    p.invDirty = true; p.selfDirty = true;
    this.send(p, { t: 'applied', m: msg });
  }

  onCombine(p, i) {
    const s = p.ch.inv[i];
    if (!s) return;
    const it = ITEMS[s.id];
    if (it.type !== 'gem' || it.grade >= 2) return this.err(p, 'Questa gemma non si può fondere');
    if (this.countItem(p, s.id) < 3) return this.err(p, 'Servono 3 gemme uguali');
    const next = `gemma_${it.gem}_${it.grade + 1}`;
    this.takeItem(p, s.id, 3);
    const left = this.addItem(p, next, 1);
    if (left) this.spawnDrop(next, 1, p.x, p.z, p.id);
    this.send(p, { t: 'applied', m: `Fusione riuscita: ${ITEMS[next].name}.` });
  }
}

installaMappe(World);
installaBottino(World);
installaMissioni(World);
installaAltoLivello(World);
installaSociale(World);
installaProve(World);
installaCielo(World);
installaLuoghi(World);
installaMischia(World);
installaServi(World);
installaUltimo(World);
installaIncontri(World);
installaVie(World);
installaUnici(World);
installaIncursioni(World);
installaGiganti(World);
installaMano(World);
installaAnime(World);
installaSegreti(World);
installaCofani(World);
installaCasata(World);
installaMercato(World);
installaMestieri(World);
installaGuardaroba(World);
installaFinale(World);
installaProvaTutto(World, makeEquip);

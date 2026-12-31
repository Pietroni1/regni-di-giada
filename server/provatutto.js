// Comandi per provare tutto il gioco senza doverselo guadagnare (solo Game Master). Li scrive in chat il pannello «Prova
// tutto» del client (godot/script/pannello_prova.gd, tasto G), ma funzionano anche scritti a mano.
//
//   /pronto [livello]            livello, Via, tecniche, attributi, armatura e arma migliori, destriero, Sigillo, scorte
//   /prova cripta|forgia|giardino [sigillo]     apre subito quella Prova, da dovunque ci si trovi      /prova esci
//   /vicino parola               porta accanto al mostro più vicino che ha quella parola nel nome o nel tipo («obelisco», «orso»)
//   /immortale                   sì o no: i colpi feriscono ma non fanno cadere
//   /pioggia [rarità]            una cosa per tipo cade a terra attorno, con le sue lanterne
//   /sali                        esperienza quanto basta per salire di un livello (con la festa)
//   /potenzia n                  porta a +n l'arma e l'armatura che si hanno addosso (gli effetti cambiano a +7, +9, +12, +15)
//   /grado 1..5                  arma e armatura di quel grado, addosso subito
//   /presso ruolo                accanto all'abitante più vicino con quel mestiere (fabbro, erbe, armi, stalliere, magazziniere…)
//   /sfida id                    il boss del mondo compare al suo posto (se non c'è già) e ci si trova lì davanti
//   /prova boss                  dentro una Prova: davanti al suo boss
//
// In fondo `mettiPersonaggiPronti`: i quattro personaggi già cresciuti della copia da provare.
import { ITEMS, SKILLS, CLASSES, MOBS, DUNGEON, PROVE, HORSE, UPGRADE, expToNext, MAX_LEVEL, dellaVia, radiceDi } from '../shared/data.js';
import { BOSS_MONDO } from '../shared/altolivello.js';
import { MAPPE } from '../shared/mappe.js';
import { aspettoDi } from '../shared/aspetto.js';
import { UNICI_DI } from '../shared/unici.js';
import { heightAt, toWorld, villageFrame } from '../shared/world.js';
import { campanaDi } from './missioni.js';

const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const stretto = (v, a, b) => Math.max(a, Math.min(b, v));
const LIVELLO_GRADO = [0, 1, 10, 20, 60];      // i cinque gradi d'armatura: senza corazza, poi i quattro dei pezzi (`tier`)
const ARMA_VIA = { arco: 'bow' };            // la Via che cambia arma; le altre usano la prima della classe
const SCORTE = [
  ['ginseng_g', 60], ['loto_g', 60], ['pergamena_ritorno', 10], ['pietra_affinamento', 20], ['pergamena_mutamento', 10],
  ['sigillo_fabbro', 10], ['tomo_tecnica', 10], ['essenza_celeste', 20], ['scalpello', 5],
  ['gemma_rubino_1', 3], ['gemma_zaffiro_1', 3], ['gemma_giada_1', 3],
];

/** Il pezzo migliore che si può portare a quel livello (`wt`: tipo d'arma). */
function migliore(tipo, livello, wt = null) {
  let id = null;
  for (const [k, v] of Object.entries(ITEMS)) {
    if (v.type !== tipo || v.boss || (v.lvl || 1) > livello || (wt && v.wt !== wt)) continue;
    if (!id || (v.lvl || 1) > (ITEMS[id].lvl || 1)) id = k;
  }
  return id;
}

const armaDi = (cls, via) => ARMA_VIA[via] || CLASSES[cls].weapons[0];

/** Tecniche della classe (e della Via) che si conoscono a quel livello. */
function tecnicheDi(cls, via, livello) {
  return Object.keys(SKILLS).filter((id) => {
    const k = SKILLS[id];
    return k.cls === cls && !k.mount && (k.lvl || 1) <= livello && dellaVia(k, via);
  });
}

/** Spende i punti attributo come farebbe chi gioca: due terzi sull'attributo della classe, il resto in Vitalità. */
function spendiPunti(ch) {
  const n = Math.max(0, ch.statPts | 0), forti = Math.round(n * 2 / 3);
  ch.stats[CLASSES[ch.cls].primary] += forti;
  ch.stats.vit += n - forti;
  ch.statPts = 0;
}

const metodi = {
  comandoProvaTutto(p, c, a) {
    if (!p.gm) return false;
    switch (c) {
      case 'pronto': this.rendiPronto(p, stretto(parseInt(a[0], 10) || 60, 1, MAX_LEVEL)); return true;
      case 'prova': this.provaSubito(p, a[0], a[1]); return true;
      case 'immortale':
        p.immortale = !p.immortale;
        this.sys(p, p.immortale ? 'Adesso i colpi ti feriscono ma non puoi cadere.' : 'Adesso puoi cadere di nuovo.');
        return true;
      case 'sali': this.gainExp(p, Math.max(1, expToNext(p.lvl) - p.ch.exp)); return true;
      case 'vicino': {
        const parola = a.join(' ').toLowerCase();
        if (!parola) { this.sys(p, 'Uso: /vicino parola (per esempio /vicino obelisco), /vicino campana, /vicino relitti'); return true; }
        if (parola === 'campana') { const c = campanaDi(p.kingdom), v = villageFrame(p.kingdom); this.davantiA(p, c, 3.6, Math.atan2(v.x - c.x, v.z - c.z)); return true; }          // la corda della campana del proprio villaggio
        if (parola === 'relitti') { const c = toWorld(villageFrame(p.kingdom), 0, 45), v = toWorld(villageFrame(p.kingdom), 0, 75); this.teleport(p, c.x, c.z); this.send(p, { t: 'guarda', x: Math.round(v.x * 10) / 10, z: Math.round(v.z * 10) / 10, d: 13 }); return true; }          // fuori dalla porta grande: quello che resta dei tre, o loro in persona
        let m = null;
        for (const e of this.ents.values()) {
          if (e.kind !== 'mob' || e.hp <= 0 || e.inst || !(e.type.includes(parola) || String(e.name || MOBS[e.type].name).toLowerCase().includes(parola))) continue;
          if (!m || dist(e, p) < dist(m, p)) m = e;
        }
        if (!m) { this.sys(p, `Nessun mostro vivo con «${parola}» nel nome.`); return true; }
        this.davantiA(p, m, m.type.startsWith('obelisco') ? 11 : MOBS[m.type].boss ? 20 : 8);
        this.sys(p, `${m.name || MOBS[m.type].name}, livello ${MOBS[m.type].lvl}.`);
        return true;
      }
      case 'potenzia': {
        const n = stretto(parseInt(a[0], 10) || 0, 0, UPGRADE.max);
        for (const s of Object.values(p.ch.equip)) if (s) s.up = n;
        this.rivesti(p);
        this.sys(p, `Arma e armatura a +${n}.`);
        return true;
      }
      case 'grado': {
        const g = stretto(parseInt(a[0], 10) || 1, 1, 5), liv = LIVELLO_GRADO[g - 1];
        for (const slot of ['weapon', 'head', 'body', 'feet']) {
          const era = p.ch.equip[slot];
          if (!liv && (slot === 'body' || slot === 'head')) { p.ch.equip[slot] = null; continue; }
          p.ch.equip[slot] = this.pezzoNuovo(migliore(slot, liv || 1, slot === 'weapon' ? armaDi(p.cls, p.ch.via) : null), era ? era.r : 4, era ? era.up : 0, p.ch.via);
        }
        this.rivesti(p);
        this.sys(p, `Addosso hai il grado ${g} della tua classe.`);
        return true;
      }
      case 'presso': {
        let n = null;
        for (const e of this.ents.values()) if (e.kind === 'npc' && e.role === a[0] && (!n || dist(e, p) < dist(n, p))) n = e;
        if (!n) { this.sys(p, 'Nessuno con quel mestiere.'); return true; }
        this.davantiA(p, n, 2.6, n.r || 0);
        return true;
      }
      case 'sfida': {
        if (!Object.hasOwn(BOSS_MONDO, String(a[0]))) { this.sys(p, `Boss: ${Object.keys(BOSS_MONDO).join(', ')}.`); return true; }
        const m = this.compareBoss(a[0]), R = (MAPPE[BOSS_MONDO[a[0]].luogo] || {}).radura;
        this.davantiA(p, m, R ? 17 : 22, R ? Math.atan2(R.porta[0], R.porta[1]) : null);          // chi ha una radura sua lo si incontra appena passata la porta
        return true;
      }
      case 'unico': {
        // i pezzi unici di un Esattore (omote, nanashi, kotoba), o uno solo col suo id: indosso, se sono per questa classe
        const lista = UNICI_DI['esa_' + a[0]] || (ITEMS[a[0]] && ITEMS[a[0]].unico ? [a[0]] : null);
        if (!lista) { this.sys(p, 'Uso: /unico omote | nanashi | kotoba, oppure il nome di un pezzo (volto_omote, spada_rintocco…)'); return true; }
        const messi = [];
        for (const id of lista) {
          const it = ITEMS[id];
          if (it.wt && it.wt !== armaDi(p.cls, p.ch.via)) continue;
          const era = p.ch.equip[it.type], libero = p.ch.inv.findIndex((s) => !s);
          if (era && libero < 0) { this.sys(p, 'La borsa è piena.'); return true; }
          if (era) p.ch.inv[libero] = era;
          p.ch.equip[it.type] = Object.assign(this.pezzoUnico(id, 4), { up: 9 });
          messi.push(it.name);
        }
        this.rivesti(p);
        this.sys(p, messi.length ? `Indossi: ${messi.join(', ')}.` : 'Quell\'arma non è della tua classe.');
        return true;
      }
      case 'pioggia': {
        const r = a.length ? stretto(parseInt(a[0], 10) || 0, 0, 4) : -1;
        const cose = [migliore('weapon', p.lvl, armaDi(p.cls, p.ch.via)), migliore('head', p.lvl), migliore('body', p.lvl), migliore('feet', p.lvl),
          'ginseng_g', 'loto_g', 'gemma_rubino_1', 'gemma_zaffiro_2', 'pergamena_ritorno', 'sigillo_fabbro', 'tomo_tecnica', 'frammento_obelisco', 'zanna_lupo'];
        cose.filter(Boolean).forEach((id, i) => {
          const ang = i / cose.length * Math.PI * 2, x = p.x + Math.cos(ang) * 4.5, z = p.z + Math.sin(ang) * 4.5;
          if (ITEMS[id].stack) this.dropInstance({ id, n: 1, up: 0 }, x, z, p.id);
          else this.dropInstance(this.pezzoNuovo(id, r < 0 ? i % 5 : r, 0, p.ch.via), x, z, p.id);
        });
        return true;
      }
    }
    return false;
  },

  /** Dopo aver cambiato quello che si ha addosso: numeri, borsa, e la figura che vedono gli altri. */
  rivesti(p) {
    p.invDirty = p.selfDirty = true;
    this.recalc(p);
    p.hp = Math.min(p.hp, p.maxHp);
    p.vis++;
    this.touch(p);
  },

  /** Il personaggio com'è dopo settimane di gioco, a quel livello. I pezzi che portava addosso finiscono nella borsa. */
  rendiPronto(p, livello) {
    if (p.inst) return this.sys(p, 'Prima esci dalla Prova.');
    this.command(p, `/level ${livello}`);
    if (livello >= 5 && !p.ch.via) this.command(p, `/via ${CLASSES[p.cls].vie[0]}`);
    const ch = p.ch;
    for (const id of tecnicheDi(p.cls, ch.via, livello)) ch.skills[radiceDi(id)] = Math.max(ch.skills[radiceDi(id)] || 0, livello >= 50 ? 20 : 12);
    ch.skillPts = 0;
    spendiPunti(ch);
    let pieni = 0;
    for (const slot of ['weapon', 'head', 'body', 'feet']) {
      const id = migliore(slot, livello, slot === 'weapon' ? armaDi(p.cls, ch.via) : null);
      const era = ch.equip[slot];
      if (!id || (era && era.id === id && era.r >= 3)) continue;
      if (era) {
        const libero = ch.inv.findIndex((s) => !s);
        if (libero < 0) { pieni++; continue; }
        ch.inv[libero] = era;
      }
      ch.equip[slot] = this.pezzoNuovo(id, 4, livello >= 50 ? 13 : 9, ch.via);
    }
    if (livello >= HORSE.minLevel) ch.horse = { lvl: Math.max(ch.horse ? ch.horse.lvl : 1, livello >= 50 ? HORSE.maxLevel : 10), exp: 0 };
    ch.tael = Math.max(ch.tael, 1000000);
    for (const [id, n] of SCORTE) {
      const ha = ch.inv.reduce((s, v) => s + (v && v.id === id ? v.n : 0), 0);
      if (ha < n) this.addItem(p, id, n - ha);
    }
    if (livello >= DUNGEON.minLevel && !ch.inv.some((s) => s && s.id === 'sigillo_prova')) this.command(p, '/sigillo 2');
    p.supAt = 0;
    p.invDirty = p.selfDirty = true;
    this.recalc(p);
    p.hp = p.maxHp;
    if (p.rtype !== 'ira') p.res = p.rmax;
    p.vis++;
    this.touch(p);
    this.autoQuickbar(p, false);
    this.sys(p, pieni ? 'Pronti, ma la borsa è piena: qualche pezzo nuovo non ci stava.' : `Pronti: livello ${livello}, tecniche, armatura, destriero e scorte.`);
  },

  /** Davanti a un'entità, alla distanza voluta e dal lato più in alto e sgombro (o da quello di `verso`); il client ci gira la visuale. */
  davantiA(p, e, d, verso = null) {
    let dove = null;
    for (let i = 0; i < (verso === null ? 12 : 1); i++) {
      const a = verso ?? i * Math.PI / 6, x = e.x + Math.sin(a) * d, z = e.z + Math.cos(a) * d;
      const [lx, lz] = this.clampPos(p, x, z), storto = Math.hypot(lx - x, lz - z), y = p.inst ? 0 : heightAt(lx, lz);
      const voto = -storto * 4 - Math.abs(y - (p.inst ? 0 : heightAt(e.x, e.z))) * 1.5 - (!p.inst && y < 0.6 ? 20 : 0);      // in piano, all'asciutto, dentro i confini
      if (!dove || voto > dove.voto) dove = { x: lx, z: lz, voto };
    }
    this.teleport(p, dove.x, dove.z);
    this.send(p, { t: 'guarda', x: Math.round(e.x * 10) / 10, z: Math.round(e.z * 10) / 10, d: d > 15 ? 13 : 9 });
  },

  /** Dalla porta di casa alla porta della Prova: ci si trova accanto al Custode più vicino col Sigillo giusto, e la si apre. */
  provaSubito(p, id, sigillo) {
    if (id === 'esci' || id === 'boss') {
      const inst = p.inst && this.instances.get(p.inst);
      if (!inst) return this.sys(p, 'Non sei in una Prova.');
      if (id === 'esci') return this.leaveTrial(p);
      const b = this.ents.get(inst.bossId);
      return b ? this.davantiA(p, b, 11, Math.PI) : this.sys(p, 'Il boss è già caduto.');
    }
    if (!Object.hasOwn(PROVE, String(id || ''))) return this.sys(p, `Prove: ${Object.keys(PROVE).join(', ')}. Uso: /prova id [sigillo]`);
    if (p.dead) return this.sys(p, 'Prima rialzati.');
    if (p.inst) this.leaveTrial(p, true);
    if (p.lvl < PROVE[id].minLevel) return this.sys(p, `Serve il livello ${PROVE[id].minLevel}: usa «Rendimi pronto».`);
    let npc = null;
    for (const e of this.ents.values()) if (e.kind === 'npc' && e.role === 'custode' && (!npc || dist(e, p) < dist(npc, p))) npc = e;
    if (!npc) return this.sys(p, 'Non trovo il Custode delle Prove.');
    p.known.clear(); p.knownVis.clear();
    this.teleport(p, npc.x + 1.5, npc.z + 1.5);
    this.command(p, `/sigillo ${parseInt(sigillo, 10) || DUNGEON.startKey}`);
    return this.openTrial(p, npc, id);
  },
};

export function installaProvaTutto(World, makeEquip) {
  Object.assign(World.prototype, metodi, { pezzoNuovo: (id, r, up = 0, via = null) => makeEquip(id, r, up, via) });
}

/** I personaggi già cresciuti della copia da provare (config `personaggiPronti`): si aggiungono una volta sola a un account,
 *  accanto a quelli che ci sono già (cancellandone uno, non torna). `chi`: 0 il primo giocatore, 1 chi apre una seconda copia del gioco. */
const PRONTI = [
  { nomi: ['Kaede', 'Akane'], cls: 'lama', regno: 'fenice', sessi: 'mf', via: 'fulmine', livello: 60, up: 15 },
  { nomi: ['Suiren', 'Kuro'], cls: 'ombra', regno: 'tigre', sessi: 'fm', via: 'pugnali', livello: 60, up: 15 },
  { nomi: ['Daigo', 'Izumi'], cls: 'mietitore', regno: 'drago', sessi: 'mf', via: 'messe', livello: 60, up: 15 },
  { nomi: ['Hoshimi', 'Tenzo'], cls: 'negromante', regno: 'fenice', sessi: 'fm', via: 'ossario', livello: 60, up: 15 },
];

export function mettiPersonaggiPronti(db, utente, chi, newCharacter, makeEquip) {
  const dati = db.data.pronti && typeof db.data.pronti === 'object' ? db.data.pronti : (db.data.pronti = {});
  if (dati[utente] || !PRONTI[0].nomi[chi] || !db.account(utente)) return 0;
  let quanti = 0;
  for (const v of PRONTI) {
    const nome = v.nomi[chi], sesso = v.sessi[chi];
    if (db.nameTaken(nome)) continue;
    const c = newCharacter(nome, v.cls, v.regno, sesso, aspettoDi(v.cls, sesso));
    c.lvl = v.livello; c.via = v.via;
    c.statPts = (v.livello - 1) * 3; spendiPunti(c);
    c.skillPts = 0;
    for (const id of tecnicheDi(v.cls, v.via, v.livello)) c.skills[radiceDi(id)] = 20;
    for (const slot of ['weapon', 'head', 'body', 'feet']) c.equip[slot] = makeEquip(migliore(slot, v.livello, slot === 'weapon' ? armaDi(v.cls, v.via) : null), 4, v.up, v.via);
    c.horse = { lvl: HORSE.maxLevel, exp: 0 };
    c.tael = 1000000;
    c.inv.fill(null);
    let i = 0;
    for (const wt of CLASSES[v.cls].weapons.slice(1)) c.inv[i++] = makeEquip(migliore('weapon', v.livello, wt), 4, v.up);   // l'altra arma della classe
    for (const [id, n] of SCORTE) c.inv[i++] = { id, n, up: 0 };
    c.inv[i++] = { id: 'sigillo_prova', n: 1, kl: 5 };
    c.qb = c.qb.map((q) => (q && q.id === 'ginseng_p' ? { k: 'i', id: 'ginseng_g' } : q && q.id === 'loto_p' ? { k: 'i', id: 'loto_g' } : q));
    db.createChar(utente, c);
    quanti++;
  }
  dati[utente] = 1;
  db.save();
  return quanti;
}

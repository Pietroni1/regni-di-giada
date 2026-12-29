// Le anime delle armi leggendarie nel server: quale arma ne ha una, che cosa fa, come si travasa. Metodi aggiunti a World (installaAnime in fondo a
// server/world.js), come server/segni.js. Nomi, testi e numeri stanno in shared/anime.js, il progetto in note/anime.md.
//
// Un potere è una voce di POTERI e reagisce a quello che succede:
//   dopo     la sua tecnica (`tec`) è appena andata a segno       base     un colpo base qualunque ha preso qualcuno
//   finale   un colpo finale è appena partito
//   preso    chi porta l'arma è stato colpito                     prima    si ripreme la sua tecnica (true = se ne è occupata lei)
//   giro     a ogni giro del mondo, finché c'è qualcosa di acceso in `p.poteri`
// `c` (dopo, base, finale): { sk, sid, lvl, target, colpiti: Set di id, fin, caduto, peso, parte: { x, z } da dove si è partiti }.
// I colpi partono dopo, al loro momento (`this.scoppia`): il client riceve subito `fx` `anima` con `ms` = fra quanto arrivano, e intanto li fa vedere arrivare.
import { ANIME, animePer, animaAscolta, TRAVASO, costoTravaso, SETE, SKILLS, ITEMS, CLASSES, SEGNI, WEAPON_TYPES, skillVal } from '../shared/data.js';
import { fonteDi } from './bottino.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;
const lontani = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const pesca = (l) => l[Math.floor(Math.random() * l.length)];

// Le tecniche come diventano per chi porta l'arma (`cambia` in shared/anime.js): una copia sola per anima.
const CAMBIATE = Object.fromEntries(Object.values(ANIME).filter((a) => a.cambia).map((a) => [a.id, { ...SKILLS[a.tec], ...a.cambia }]));

export const haAnima = (it, r) => !!it && it.type === 'weapon' && (r || 0) >= 4;
// Un'anima per un'arma di tipo `wt`, che parli a chi segue `via`.
export const scegliAnima = (wt, via = null) => pesca(animePer(wt, via)) || null;
// Come si chiama un oggetto: le armi leggendarie hanno un nome loro.
export const nomeDi = (s) => (s && s.an && ANIME[s.an] ? ANIME[s.an].nome : s && ITEMS[s.id] ? ITEMS[s.id].name : '');
const colNome = (s) => (s.an && ANIME[s.an] ? `${ANIME[s.an].nome} (${ITEMS[s.id].name})` : ITEMS[s.id].name);

const POTERI = {
  // ------------------------------------------------------------ spade
  passatuono: {          // si attraversa il branco; poi, uno dopo l'altro, arriva il tuono
    dopo(w, p, a, c, t) {
      const presi = [...c.colpiti].map((id) => w.ents.get(id)).filter(Boolean).sort((q, z) => lontani(q, c.parte) - lontani(z, c.parte));
      if (!presi.length) return;
      w.anticipa(p, a.tec, Math.min(a.resaMax, a.resa * presi.length), t);
      w.vediAnima(p, a, { x: r1(c.parte.x), z: r1(c.parte.z), x2: r1(p.x), z2: r1(p.z), su: presi.map((e) => e.id), ms: a.fra });
      presi.forEach((e, i) => w.scoppia(p, a.fra + i * 55, () => w.colpoAnima(p, e, a, a.mult, { aoe: true })));
    },
  },
  chiodo: {              // la spada di fulmine resta piantata; i colpi base la fanno scaricare
    dopo(w, p, a, c, t) {
      p.poteri.chiodo = { x: c.target.x, z: c.target.z, fino: t + a.dur * 1000 };
      w.vediAnima(p, a, { f: 'pianta', x: r1(c.target.x), z: r1(c.target.z), ms: a.dur * 1000 });
    },
    base(w, p, a, c, t) {
      const k = p.poteri.chiodo;
      if (!k || t > k.fino || lontani(p, k) > a.raggio * 2) return;
      const su = w.inMischia(p, k.x, k.z, a.raggio, a.quanti);
      if (!su.length) return;
      w.vediAnima(p, a, { f: 'saetta', x: r1(k.x), z: r1(k.z), su: su.map((e) => e.id), ms: 340 });
      su.forEach((e, i) => w.scoppia(p, 340 + i * 45, () => w.colpoAnima(p, e, a, a.mult)));
    },
  },
  frana: {               // la terra risponde al Martello
    dopo(w, p, a, c) {
      const x = c.target.x, z = c.target.z;
      w.vediAnima(p, a, { x: r1(x), z: r1(z), r: a.raggio, ms: a.fra });
      w.scoppia(p, a.fra, () => { for (const e of w.inMischia(p, x, z, a.raggio)) w.colpoAnima(p, e, a, a.mult, { aoe: true, marca: a.marca, threat: 3 }); });
    },
  },
  monte: {               // sei macigni attorno; ognuno parte addosso a chi colpisce
    dopo(w, p, a, c, t) {
      p.poteri.sassi = { n: a.n, fino: t + a.dur * 1000, prox: 0 };
      w.vediAnima(p, a, { f: 'sorge', n: a.n, ms: a.dur * 1000 });
    },
    preso(w, p, a, src, t) {
      const s = p.poteri.sassi;
      if (!s || t < s.prox || !w.canAttack(p, src) || lontani(p, src) > a.raggio) return;
      s.prox = t + a.ogni;
      w.scagliaSasso(p, a, src, t, 0);
    },
    finale(w, p, a, c, t) { for (let i = 0; i < a.martello && !c.caduto; i++) w.scagliaSasso(p, a, c.target, t, 260 + i * 150); },
  },
  // ------------------------------------------------------------ pugnali e archi
  mezzanotte: {          // l'ombra resta, e ripete
    dopo(w, p, a, c, t) {
      p.poteri.ombra = { fino: t + a.dur * 1000 };
      w.vediAnima(p, a, { f: 'resta', x: r1(c.parte.x), z: r1(c.parte.z), d: c.target.id, ms: a.dur * 1000 });
    },
    base(w, p, a, c, t) {
      const o = p.poteri.ombra;
      if (!o || t > o.fino || !c.target) return;
      const mult = skillVal(c.sk.mult, c.lvl) * a.pct / 100 * c.peso, presi = [...c.colpiti].map((id) => w.ents.get(id)).filter(Boolean);
      w.vediAnima(p, a, { f: 'colpo', d: c.target.id, sk: c.sid, ms: a.fra + 260 });
      w.scoppia(p, a.fra + 260, () => { for (const e of presi) w.colpoAnima(p, e, a, mult, { aoe: presi.length > 1, marca: e === c.target ? a.marca : 0 }); });
    },
  },
  serpi: {               // i Marchi esplosi si schiudono
    dopo(w, p, a, c) {
      const n = Math.min(a.n, Math.ceil(c.fin.vale / 2));
      if (!n) return;
      const altri = w.inMischia(p, c.target.x, c.target.z, a.raggio).filter((e) => e !== c.target)
        .sort((q, z) => w.segniDi(q, p) - w.segniDi(z, p) || lontani(q, c.target) - lontani(z, c.target)).slice(0, n);
      const via = altri.length;          // da qui in poi tornano dal bersaglio: morsi piccoli, e un Marchio solo in tutto
      while (altri.length < n && !c.caduto) altri.push(c.target);
      if (!altri.length) return;
      const su = altri.map((e, i) => [e.id, Math.round(a.fra + 160 + i * 90 + lontani(e, c.target) / a.passo * 1000)]);
      w.vediAnima(p, a, { x: r1(c.target.x), z: r1(c.target.z), su });
      altri.forEach((e, i) => w.scoppia(p, su[i][1], () => w.colpoAnima(p, e, a, i < via ? a.mult : a.piccolo, { marca: i < via ? a.marca : i === via ? 1 : 0, lvl: c.lvl })));
    },
  },
  airone: {              // la freccia passa, si volta e torna
    dopo(w, p, a, c) {
      const d = lontani(p, c.target) || 1, vx = (c.target.x - p.x) / d, vz = (c.target.z - p.z) / d;
      const da = { x: p.x, z: p.z }, fin = { x: c.target.x + vx * a.oltre, z: c.target.z + vz * a.oltre };
      const vola = 300 + Math.round(lontani(da, fin) * 14);
      w.vediAnima(p, a, { x: r1(da.x), z: r1(da.z), x2: r1(fin.x), z2: r1(fin.z), d: c.target.id, vola, ms: vola + a.fra });
      for (const e of w.inLinea(p, da, fin, a.largo)) if (e !== c.target) w.scoppia(p, 300 + lontani(da, e) * 14, () => w.colpoAnima(p, e, a, a.mult, { aoe: true }));
      w.scoppia(p, vola + a.fra * 0.35, () => {
        const presi = w.inLinea(p, fin, p, a.largo);
        for (const e of presi) w.scoppia(p, a.fra * 0.65 * lontani(fin, e) / (lontani(fin, p) || 1), () => w.colpoAnima(p, e, a, a.ritorno, { aoe: true, marca: a.marca }));
        if (presi.length) w.scoppia(p, a.fra * 0.65, () => w.giveRes(p, Math.min(a.energiaMax, a.energia * presi.length)));
      });
    },
  },
  autunno: {             // le frecce restano a terra finché la Perforante non le chiama
    dopo(w, p, a, c, t) {
      const ondate = (c.sk.waves || 1) * (c.sk.waveGap || 0) * 1000;
      p.poteri.frecce = { x: c.target.x, z: c.target.z, da: t + ondate, fino: t + ondate + a.dur * 1000 };
      w.vediAnima(p, a, { f: 'restano', x: r1(c.target.x), z: r1(c.target.z), r: c.sk.radius, n: a.n, ms: ondate + a.dur * 1000 });
    },
    finale(w, p, a, c, t) {
      const f = p.poteri.frecce;
      if (!f || t > f.fino || lontani(f, c.target) > a.portata) return;
      p.poteri.frecce = null;
      const mira = c.target, ms = a.fra + Math.round(lontani(f, mira) * 16);
      w.vediAnima(p, a, { f: 'chiama', d: mira.id, x: r1(f.x), z: r1(f.z), r: SKILLS[a.tec].radius, n: a.n, ms });
      let dove = { x: mira.x, z: mira.z };
      for (let i = 0; i < a.volate; i++) {
        w.scoppia(p, ms + i * 65, () => {
          if (w.canAttack(p, mira)) { dove = { x: mira.x, z: mira.z }; w.colpoAnima(p, mira, a, a.mult / a.volate); }
          for (const e of w.inMischia(p, dove.x, dove.z, a.raggio)) if (e !== mira) w.colpoAnima(p, e, a, a.mult / a.volate / 2, { aoe: true });
        });
      }
    },
  },
  // ------------------------------------------------------------ pugni
  gru: {                 // due gru di carta vanno da chi il calcio non ha preso
    dopo(w, p, a, c) {
      const tutti = w.inMischia(p, p.x, p.z, a.raggio), fuori = tutti.filter((e) => !c.colpiti.has(e.id)).slice(0, a.n);
      const presi = tutti.filter((e) => c.colpiti.has(e.id)).sort((q, z) => w.segniDi(q, p) - w.segniDi(z, p));
      const chi = [...fuori];
      for (let i = 0; chi.length < a.n && presi.length; i++) chi.push(presi[i % presi.length]);
      if (!chi.length) return;
      const su = chi.map((e, i) => [e.id, Math.round(a.fra + 260 + i * 110 + lontani(e, p) / a.passo * 1000)]);
      w.vediAnima(p, a, { su });
      chi.forEach((e, i) => w.scoppia(p, su[i][1], () => w.colpoAnima(p, e, a, a.mult, { marca: fuori.includes(e) ? a.marca : 0 })));
    },
  },
  centounesimo: {        // l'ultimo pugno attraversa tutto
    dopo(w, p, a, c) {
      const d = lontani(p, c.target) || 1, vx = (c.target.x - p.x) / d, vz = (c.target.z - p.z) / d;
      const da = { x: c.target.x - vx, z: c.target.z - vz }, fin = { x: c.target.x + vx * a.lungo, z: c.target.z + vz * a.lungo };
      w.vediAnima(p, a, { x: r1(da.x), z: r1(da.z), x2: r1(fin.x), z2: r1(fin.z), d: c.target.id, ms: a.fra });
      w.scoppia(p, a.fra, () => { for (const e of w.inLinea(p, da, fin, a.largo)) w.scoppia(p, lontani(da, e) * 20, () => w.colpoAnima(p, e, a, e === c.target ? a.mult : a.dietro, { aoe: true, marca: a.marca })); });
    },
  },
  fornace: {             // il bronzo si arroventa coi colpi presi; quando si apre, brucia
    dopo(w, p, a, c, t) {
      p.poteri.calore = { n: 0, fino: t + a.dur * 1000 };
      w.vediAnima(p, a, { f: 'accende', ms: a.dur * 1000 });
    },
    preso(w, p, a, src, t) {
      w.scalda(p, a, 1, t);
    },
    finale(w, p, a, c, t) { w.scalda(p, a, c.fin.n, t); },
    prima(w, p, a) {
      if (!p.poteri.calore) return false;
      w.apriFornace(p, a);
      return true;
    },
    giro(w, p, a, t) { if (p.poteri.calore && t >= p.poteri.calore.fino) w.apriFornace(p, a); },
  },
  fiore: {               // il loto del Vortice non si richiude subito
    dopo(w, p, a, c, t) {
      const l = p.poteri.fiori || (p.poteri.fiori = []);
      l.push({ x: c.target.x, z: c.target.z, fino: t + a.dur * 1000 + 100, prox: t + a.ogni, giri: 0 });
      while (l.length > a.quanti) l.shift();
      w.vediAnima(p, a, { f: 'sboccia', x: r1(c.target.x), z: r1(c.target.z), r: a.raggio, ms: a.dur * 1000 });
    },
    giro(w, p, a, t) {
      const l = p.poteri.fiori;
      if (!l || !l.length) return;
      for (const f of l) {
        if (t < f.prox || f.prox > f.fino) continue;
        f.prox += a.ogni; f.giri++;
        for (const e of w.inMischia(p, f.x, f.z, a.raggio)) w.colpoAnima(p, e, a, a.mult, { aoe: true, marca: f.giri % a.marcaOgni === 0 ? a.marca : 0 });
        for (const q of w.players) if (!q.dead && w.alleato(p, q) && lontani(q, f) <= a.raggio) w.heal(q, q.maxHp * a.cura / 100, true);
      }
      p.poteri.fiori = l.filter((f) => t < f.fino);
    },
  },
  // ------------------------------------------------------------ bastoni
  sasso: {               // il Dardo rimbalza
    dopo(w, p, a, c) {
      const visti = new Set([c.target]), su = [], dardo = skillVal(c.sk.mult, c.lvl) / 100, mult = dardo * a.pct;
      let da = c.target, ms = 430;
      for (let i = 0; i < a.salti; i++) {
        const e = w.inMischia(p, da.x, da.z, a.raggio).find((q) => !visti.has(q));
        if (!e) break;
        ms += a.ogni + Math.round(lontani(da, e) * 12);
        su.push([e, ms, mult * (1 + a.cresce / 100 * i), a.marca]);
        visti.add(e); da = e;
      }
      if (!su.length && !c.caduto) su.push([c.target, ms + a.ogni, dardo * a.solo, 0]);          // è solo: ricade su di lui
      if (!su.length) return;
      w.vediAnima(p, a, { d: c.target.id, su: su.map((q) => [q[0].id, q[1]]) });
      for (const [e, fra, m, k] of su) w.scoppia(p, fra, () => w.colpoAnima(p, e, a, m, { marca: k }));
    },
  },
  luna: {                // la Sfera resta sospesa, e la sua luce cade
    dopo(w, p, a, c, t) {
      const viva = p.poteri.luna && t < p.poteri.luna.fino;
      p.poteri.luna = { su: c.target.id, x: c.target.x, z: c.target.z, fino: t + a.dur * 1000 + 100, prox: viva ? p.poteri.luna.prox : t + a.ogni, fase: Math.min(a.fasi, viva ? p.poteri.luna.fase + 1 : 1), giri: viva ? p.poteri.luna.giri : 0 };
      w.vediAnima(p, a, { f: 'sorge', d: c.target.id, fase: p.poteri.luna.fase, ms: a.dur * 1000 });
    },
    giro(w, p, a, t) {
      const l = p.poteri.luna;
      if (!l) return;
      if (t >= l.fino) { p.poteri.luna = null; return; }
      if (t < l.prox) return;
      l.prox += a.ogni; l.giri++;
      let sotto = w.ents.get(l.su);
      if (!w.canAttack(p, sotto)) {          // chi aveva sotto è caduto: scivola sopra il più vicino
        sotto = w.inMischia(p, l.x, l.z, a.raggio * 2, 1)[0];
        if (sotto) { l.su = sotto.id; w.vediAnima(p, a, { f: 'va', d: sotto.id }); }
      }
      if (sotto) { l.x = sotto.x; l.z = sotto.z; }
      w.vediAnima(p, a, { f: 'luce', x: r1(l.x), z: r1(l.z), r: a.raggio });
      for (const e of w.inMischia(p, l.x, l.z, a.raggio)) w.colpoAnima(p, e, a, a.mult * l.fase, { aoe: true, marca: l.giri % a.marcaOgni === 0 ? 1 : 0 });
    },
  },
  ultima: {              // una Stella resta appesa, e pesa sempre di più
    dopo(w, p, a, c, t) {
      const e = c.target, era = e.ultima && e.ultima.da === p.id && t < e.ultima.fino ? e.ultima.peso : 0, piena = c.fin.n >= SEGNI.max;
      if (!era && !piena) return;
      const peso = piena && !c.caduto ? Math.min(a.grande, era + 1) : 0;
      e.ultima = peso ? { da: p.id, peso, fino: t + a.dur * 1000 } : null;
      w.vediAnima(p, a, { d: e.id, era, peso, ms: a.fra, dur: a.dur * 1000 });
      if (era) w.scoppia(p, a.fra, () => w.colpoAnima(p, e, a, a.mult * era));
      if (peso) w.scoppia(p, a.fra + 60, () => { if (w.canAttack(p, e)) w.mettiSegni(p, e, a.restano, 1); });
    },
  },
  ciliegio: {            // su chi è curato fiorisce un ciliegio: chi lo tocca si riempie di Petali
    dopo(w, p, a, c, t) {
      const q = c.target;
      q.ciliegio = { da: p.id, fino: t + a.dur * 1000, chi: {} };
      q.hots = q.hots.filter((h) => !h.ciliegio);
      q.hots.push({ ciliegio: 1, amt: q.maxHp * a.cura / 100 * (1 + p.healPct / 100), until: t + a.dur * 1000, next: t + 1000 });
      w.vediAnima(p, a, { f: 'fiorisce', d: q.id, ms: a.dur * 1000 });
    },
  },
  specchio: {            // lo Scudo va in schegge quando si rompe, quando finisce, o quando se ne mette un altro
    dopo(w, p, a, c) {
      const q = c.target;
      q.specchio = { da: p.id, pieno: q.shield, fino: q.shieldUntil };
      w.vediAnima(p, a, { f: 'chiude', d: q.id });
    },
    prima(w, p, a, tid) {          // rilanciato prima che finisca: quello di prima scoppia
      const sk = SKILLS[a.tec], c = w.checkSkill(p, sk, 1, tid);
      if (c.target && c.target.specchio && !((p.cds[a.tec] || 0) > NOW())) w.rompiSpecchio(c.target);          // lo Scudo è fuori dal tempo globale: quello nuovo arriva subito
      return false;
    },
  },
};

const metodi = {
  // L'anima che agisce adesso: quella dell'arma in mano, se parla alla Via di chi la porta.
  anima(p) {
    const s = p.ch.equip.weapon;
    return s && s.an && (s.r || 0) >= 4 && animaAscolta(s.an, p.cls, p.ch.via) ? ANIME[s.an] : null;
  },
  // Una tecnica com'è nelle mani di p.
  tecnicaDi(p, sid) {
    const a = this.anima(p);
    return (a && a.tec === sid && CAMBIATE[a.id]) || SKILLS[sid];
  },

  // ------------------------------------------------------------ gli agganci (chiamati da server/world.js)
  animaDopo(p, c) {
    const a = this.anima(p);
    if (!a || p.dead) return;
    const P = POTERI[a.id], t = NOW();
    if (c.fin && c.target && c.sk.cls === p.cls && !c.sk.mount && P.finale) P.finale(this, p, a, c, t);
    if (c.sid === a.tec && P.dopo) P.dopo(this, p, a, c, t);
    if (c.sk.ruolo === 'accumulo' && c.colpiti.size && P.base) P.base(this, p, a, c, t);
  },
  animaPrima(p, sid, tid) {
    const a = this.anima(p);
    return !!a && a.tec === sid && !!POTERI[a.id].prima && POTERI[a.id].prima(this, p, a, tid);
  },
  // Qualcuno ha colpito p: i macigni, il bronzo, il ciliegio di chi l'ha curato.
  animaPreso(p, src) {
    const t = NOW(), a = this.anima(p), c = p.ciliegio;
    if (a && POTERI[a.id].preso) POTERI[a.id].preso(this, p, a, src, t);
    if (!c) return;
    const chi = this.ents.get(c.da);
    if (t > c.fino || !chi || !chi.online || chi.dead) { p.ciliegio = null; return; }
    if (t < (c.chi[src.id] || 0) || !this.canAttack(chi, src)) return;
    c.chi[src.id] = t + ANIME.ciliegio.ogni;
    this.vediAnima(chi, ANIME.ciliegio, { f: 'petalo', d: src.id, da: p.id });
    this.mettiSegni(chi, src, ANIME.ciliegio.marca, 1);
  },
  tickAnime(p, t) {
    if (p.specchio && (t >= p.specchio.fino || p.shield <= 0)) this.rompiSpecchio(p);
    const a = this.anima(p);
    if (a && POTERI[a.id].giro) POTERI[a.id].giro(this, p, a, t);
  },
  // Cambiata l'arma, caduti, portati altrove: quello che era acceso si spegne.
  spegniAnime(p) {
    p.poteri = {}; p.ciliegio = null; p.specchio = null;
    this.fx(p, { k: 'anima', s: p.id, a: '', f: 'via' });
  },

  // ------------------------------------------------------------ attrezzi dei poteri
  vediAnima(p, a, di_piu) { this.fx(p, { k: 'anima', s: p.id, a: a.id, ...di_piu }); },
  // I nemici che stanno già combattendo entro `raggio` da un punto, dal più vicino (`quanti`: al massimo). Mai uno che non c'entra: non si svegliano altri branchi.
  inMischia(p, x, z, raggio, quanti = 99) {
    return this.hostilesAround(p, x, z, raggio).filter((e) => this.inLotta(e)).sort((a, b) => Math.hypot(a.x - x, a.z - z) - Math.hypot(b.x - x, b.z - z)).slice(0, quanti);
  },
  inLinea(p, da, a, largo) { return this.hostilesLinea(p, da.x, da.z, a.x, a.z, largo).filter((e) => this.inLotta(e)); },
  // Un colpo dell'anima: `mult` attacchi. o: { aoe, marca: segni che lascia, lvl, threat }
  colpoAnima(p, e, a, mult, o = {}) {
    if (!this.canAttack(p, e)) return null;
    const base = Math.max(p.atk, p.matk) * mult * (1 + (p.dmgPct + this.vulnFrom(e, p)) / 100);
    const r = this.hit(p, e, base, { sk: 'anima_' + a.id, aoe: !!o.aoe, threat: o.threat });
    if (!r.miss && o.marca) this.mettiSegni(p, e, o.marca, o.lvl || 1);
    p.lastCombat = NOW();
    return r;
  },
  // Una ricarica in corso si accorcia.
  anticipa(p, sid, ms, t) {
    if ((p.cds[sid] || 0) <= t) return;
    p.cds[sid] = Math.max(t, p.cds[sid] - ms);
    this.send(p, { t: 'cd', s: sid, ms: p.cds[sid] - t, tot: SKILLS[sid].cd * 1000, rid: 1 });
  },
  // Un macigno di quelli che girano attorno a p va addosso a `e`.
  scagliaSasso(p, a, e, t, dopo) {
    const s = p.poteri.sassi;
    if (!s || !s.n || t > s.fino) return;
    s.n--;
    const ms = Math.round(dopo + 200 + lontani(p, e) * 22);
    this.vediAnima(p, a, { f: 'parte', d: e.id, n: s.n, dopo, ms });
    this.scoppia(p, ms, () => this.colpoAnima(p, e, a, a.mult, { marca: a.marca, threat: 3 }));
  },
  scalda(p, a, quanto, t) {
    const k = p.poteri.calore;
    if (!k || t > k.fino || k.n >= a.max || !quanto) return;
    k.n = Math.min(a.max, k.n + quanto);
    this.vediAnima(p, a, { f: 'caldo', n: k.n });
  },
  apriFornace(p, a) {
    const n = p.poteri.calore.n;
    p.poteri.calore = null;
    if (p.buffs.some((b) => b.id === 'pelle_bronzo')) { p.buffs = p.buffs.filter((b) => b.id !== 'pelle_bronzo'); this.recalc(p); }
    this.vediAnima(p, a, { f: 'scoppia', n, r: a.raggio, ms: 160 });
    this.scoppia(p, 160, () => { for (const e of this.inMischia(p, p.x, p.z, a.raggio)) this.colpoAnima(p, e, a, a.mult + a.colpo * n, { aoe: true, marca: 1 + Math.floor(n / a.ogniBraci) }); });
  },
  rompiSpecchio(q) {
    const s = q.specchio, a = ANIME.specchio, chi = this.ents.get(s.da), fermato = Math.max(0, s.pieno - Math.max(0, q.shield));
    q.specchio = null; q.shield = 0; q.selfDirty = true;
    if (!chi || !chi.online || chi.dead) return;
    this.vediAnima(chi, a, { f: 'rompe', d: q.id, x: r1(q.x), z: r1(q.z), r: a.raggio, ms: 140 });
    this.scoppia(chi, 140, () => { for (const e of this.inMischia(chi, q.x, q.z, a.raggio)) this.colpoAnima(chi, e, a, a.mult, { aoe: true, marca: a.marca }); });
    if (fermato > 0 && !q.dead) this.heal(q, fermato * a.resa / 100 * (1 + chi.healPct / 100));
  },

  // ------------------------------------------------------------ gli oggetti
  // L'anima di un'arma trovata prima che ci fossero dorme: si desta quando qualcuno la impugna, e parla alla sua Via.
  destaAnima(p) {
    const s = p.ch.equip.weapon;
    if (!s || !haAnima(ITEMS[s.id], s.r) || ANIME[s.an]) return;
    s.an = scegliAnima(ITEMS[s.id].wt, p.ch.via);
    this.sys(p, `L'arma si desta nella tua mano: ${colNome(s)}.`);
    p.invDirty = true;
  },
  // La sete (shared/anime.js): q ha abbattuto m, e prima o poi un'arma leggendaria cade per lui solo. `quota`: quanto conta (meno per i mostri di molto sotto il suo livello).
  sete(q, m, quota) {
    const arma = this.assetato(q, SETE[fonteDi(m.d)] * quota);
    if (arma) this.dropInstance(arma, m.x, m.z, q.id, true);
  },
  // Aggiunge `peso` a quello che ha già aspettato; torna l'arma, quando è l'ora.
  assetato(q, peso) {
    if (q.lvl < SETE.liv || !(peso > 0)) return null;
    const s = q.ch.sete = (q.ch.sete || 0) + peso;
    return Math.random() < peso * SETE.k * s * s ? this.premioEquip(q, q.lvl, 'weapon', 4) : null;
  },
  // Dal fabbro: l'anima di `da` passa all'arma `i` (tutte e due nella borsa); `da` si scioglie, le sue gemme restano.
  onTravaso(p, npcId, i, da) {
    if (!this.nearNpc(p, npcId, ['fabbro'])) return;
    const a = p.ch.inv[i], b = p.ch.inv[da];
    if (!a || !b || a === b) return;
    const ia = ITEMS[a.id], ib = ITEMS[b.id];
    if (!haAnima(ia, a.r) || !haAnima(ib, b.r) || !ANIME[b.an]) return this.err(p, 'Un\'anima passa solo fra due armi leggendarie');
    if (ia.wt !== ib.wt) return this.err(p, `Quest'anima vuole un'arma dello stesso tipo: ${WEAPON_TYPES[ib.wt].name}`);
    const mat = TRAVASO.mat, { tael, essenze: quanti } = costoTravaso(ia.lvl);
    if (p.ch.tael < tael) return this.err(p, 'Tael insufficienti');
    if (this.countItem(p, mat) < quanti) return this.err(p, `Servono ${quanti}x ${ITEMS[mat].name}`);
    p.ch.tael -= tael;
    if (quanti) this.takeItem(p, mat, quanti);
    a.an = b.an;
    p.ch.inv[da] = null;
    for (const g of b.s || []) if (g) { const resta = this.addItem(p, g, 1); if (resta) this.spawnDrop(g, 1, p.x, p.z, p.id); }
    p.invDirty = true; p.selfDirty = true;
    this.send(p, { t: 'smith_res', travaso: 1, name: ia.name, an: a.an });
    this.sys(p, `L'anima è passata: adesso ${ia.name} è ${ANIME[a.an].nome}.`);
  },

  // Comando GM: /anima [id o nome | nessuna | muta | borsa]. Cambia arma e Via se serve, così il potere si può provare subito.
  comandoAnima(p, testo) {
    const q = testo.trim().toLowerCase(), sue = Object.values(ANIME).filter((a) => a.cls === p.cls);
    if (!q) return this.sys(p, `Anime della tua classe: ${sue.map((a) => `${a.id} («${a.nome}»)`).join(', ')}. Uso: /anima id · /anima nessuna`);
    const s = p.ch.equip.weapon;
    if (q === 'borsa') {          // due armi leggendarie del suo tipo nella borsa, con due anime diverse: per provare il travaso
      const wt = s ? ITEMS[s.id].wt : CLASSES[p.cls].weapons[0], due = animePer(wt, p.ch.via).sort(() => Math.random() - 0.5);
      for (const [i, liv] of [p.lvl, Math.max(1, p.lvl - 12)].entries()) {
        const pezzo = this.pezzoNuovo(this.armaMigliore(liv, wt), 4, 0, p.ch.via);
        pezzo.an = due[i % due.length];
        if (this.addItem(p, pezzo.id, 1, 0, pezzo)) return this.err(p, 'Inventario pieno');
      }
      p.ch.tael = Math.max(p.ch.tael, 200000); this.addItem(p, TRAVASO.mat, 4); p.selfDirty = true;
      return this.sys(p, 'Due armi leggendarie nella borsa: portale dal fabbro.');
    }
    if (q === 'muta') { if (s) { s.r = 4; delete s.an; } this.spegniAnime(p); this.rivesti(p); return this.sys(p, 'Arma leggendaria, ma senza anima: per misurare quanto conta (tools/sim/anime.mjs).'); }
    if (q === 'nessuna') { if (s) { delete s.an; s.r = Math.min(s.r || 0, 3); } this.spegniAnime(p); this.rivesti(p); return this.sys(p, 'L\'arma non ha più un\'anima (e non è più leggendaria).'); }
    const a = sue.find((x) => x.id === q) || sue.find((x) => x.nome.toLowerCase().includes(q));
    if (!a) return this.sys(p, 'Quest\'anima non è della tua classe. Scrivi /anima per l\'elenco.');
    const via = a.via || p.ch.via || CLASSES[p.cls].vie[0];
    if (p.ch.via !== via) this.command(p, `/via ${via}`);
    if (!s || !a.wt.includes(ITEMS[s.id].wt) || (via === 'arco') !== (ITEMS[s.id].wt === 'bow')) {
      const wt = via === 'arco' ? 'bow' : a.wt[0];
      p.ch.equip.weapon = this.pezzoNuovo(this.armaMigliore(p.lvl, wt), 4, s ? s.up : 9);
    }
    Object.assign(p.ch.equip.weapon, { r: 4, an: a.id });
    this.spegniAnime(p);
    this.rivesti(p);
    this.azzeraRicariche(p);
    this.sys(p, `${a.nome} — ${SKILLS[a.tec].name}. ${a.desc}`);
  },
  // Comando GM /ricarica: tutte le tecniche pronte e la risorsa piena.
  azzeraRicariche(p) {
    for (const s of Object.keys(p.cds)) this.send(p, { t: 'cd', s, ms: 0, tot: 1000, rid: 1 });
    p.cds = {}; p.supAt = 0; p.res = p.rmax; p.selfDirty = true;
  },
  armaMigliore(livello, wt) {
    let id = null;
    for (const [k, v] of Object.entries(ITEMS)) if (v.type === 'weapon' && v.wt === wt && (v.lvl || 1) <= livello && (!id || v.lvl > ITEMS[id].lvl)) id = k;
    return id;
  },
};
export { colNome };

export function installaAnime(World) {
  Object.assign(World.prototype, metodi);
}

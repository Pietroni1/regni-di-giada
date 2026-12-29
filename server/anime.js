// Le anime delle armi leggendarie nel server: quale arma ne ha una, che cosa fa, come si travasa. Metodi aggiunti a World (installaAnime in fondo a
// server/world.js). Nomi, testi e numeri stanno in shared/anime.js, il progetto in note/anime.md. Lavorano sui motori delle otto Vie (server/vie.js):
// Statica, pietre, Marchi, frecce piantate, teste, ferite, scheletri, fili.
//
// Un potere è una voce di POTERI e reagisce a quello che succede:
//   dopo     la sua tecnica (`tec`) è appena andata a segno       base     un colpo base qualunque ha preso qualcuno
//   preso    chi porta l'arma è stato colpito                     ferito   chi porta l'arma ha appena fatto male a qualcuno
//   prima    si ripreme la sua tecnica (true = se ne è occupata lei)
//   muore    è caduto un nemico che combatteva con chi porta l'arma
//   giro     a ogni giro del mondo, finché c'è qualcosa di acceso in `p.acceso`
// `c` (dopo, base) è quello di resolveSkill: { sk, sid, lvl, target, colpiti: Set di id, fxd, n, peso, eraMaturo, parte: { x, z } da dove si è partiti }.
// I colpi partono dopo, al loro momento (`this.scoppia`, server/mano.js): il client riceve subito `fx` `anima` con `ms` = fra quanto arrivano, e intanto li fa vedere arrivare.
// (`p.poteri` è un'altra cosa: i pezzi unici degli Esattori, server/unici.js. Un pezzo unico ha già il suo potere, e non ha un'anima.)
import { ANIME, animePer, animaAscolta, TRAVASO, costoTravaso, SETE, SKILLS, ITEMS, CLASSES, WEAPON_TYPES, skillVal } from '../shared/data.js';
import { fonteDi } from './bottino.js';
import { grosso } from './vie.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10;
const lontani = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const pesca = (l) => l[Math.floor(Math.random() * l.length)];

// Le tecniche come diventano per chi porta l'arma (`cambia` in shared/anime.js): una copia sola per anima.
const CAMBIATE = Object.fromEntries(Object.values(ANIME).filter((a) => a.cambia).map((a) => [a.id, { ...SKILLS[a.tec], ...a.cambia }]));

export const haAnima = (it, r) => !!it && it.type === 'weapon' && !it.unico && (r || 0) >= 4;
// Un'anima per un'arma di tipo `wt`, che parli a chi segue `via`.
export const scegliAnima = (wt, via = null) => pesca(animePer(wt, via)) || null;
// Come si chiama un oggetto: le armi leggendarie hanno un nome loro.
export const nomeDi = (s) => (s && s.an && ANIME[s.an] ? ANIME[s.an].nome : s && ITEMS[s.id] ? ITEMS[s.id].name : '');
export const colNome = (s) => (s.an && ANIME[s.an] ? `${ANIME[s.an].nome} (${ITEMS[s.id].name})` : ITEMS[s.id].name);

const vivi = (w, p, ids) => [...ids].map((id) => w.ents.get(id)).filter((e) => w.canAttack(p, e));

const POTERI = {
  // ------------------------------------------------------------ spade
  passatuono: {          // si attraversa il branco; poi, uno dopo l'altro, arriva il tuono
    dopo(w, p, a, c, t) {
      const presi = [...c.colpiti].map((id) => w.ents.get(id)).filter(Boolean).sort((q, z) => lontani(q, c.parte) - lontani(z, c.parte));
      if (!presi.length) return;
      w.accorcia(p, a.tec, Math.min(a.resaMax, a.resa * presi.length) / 1000);
      w.vediAnima(p, a, { x: r1(c.parte.x), z: r1(c.parte.z), x2: r1(p.x), z2: r1(p.z), su: presi.map((e) => e.id), ms: a.fra });
      presi.forEach((e, i) => w.scoppia(p, a.fra + i * 55, () => { w.colpoAnima(p, e, a, a.mult, { aoe: true, marca: 1 }); }));
    },
  },
  chiodo: {              // la spada di fulmine resta piantata; i colpi base la fanno scaricare
    dopo(w, p, a, c, t) {
      p.acceso.chiodo = { x: c.target.x, z: c.target.z, fino: t + a.dur * 1000 };
      w.vediAnima(p, a, { f: 'pianta', x: r1(c.target.x), z: r1(c.target.z), ms: a.dur * 1000 });
    },
    base(w, p, a, c, t) {
      const k = p.acceso.chiodo;
      if (!k || t > k.fino || lontani(p, k) > a.raggio * 2) return;
      const su = w.inLotta(p, k.x, k.z, a.raggio, a.quanti);
      if (!su.length) return;
      w.vediAnima(p, a, { f: 'saetta', x: r1(k.x), z: r1(k.z), su: su.map((e) => e.id), ms: 340 });
      su.forEach((e, i) => w.scoppia(p, 340 + i * 45, () => w.colpoAnima(p, e, a, a.mult, { marca: a.marca })));
    },
  },
  frana: {               // la terra risponde alla Frana, e le pietre tornano tutte
    dopo(w, p, a, c) {
      const x = c.target.x, z = c.target.z;
      if (p.tornano) p.tornano.n = c.n;
      w.vediAnima(p, a, { x: r1(x), z: r1(z), r: a.raggio, ms: a.fra });
      w.scoppia(p, a.fra, () => { for (const e of w.inLotta(p, x, z, a.raggio, 12)) w.colpoAnima(p, e, a, a.mult, { aoe: true, threat: 3 }); });
    },
  },
  monte: {               // a ogni passo la terra salta attorno a chi cammina
    dopo(w, p, a, c, t) {
      p.acceso.monte = { fino: t + a.dur * 1000, x: p.x, z: p.z, da: t, n: 0 };
      w.vediAnima(p, a, { f: 'cammina', ms: a.dur * 1000 });
    },
    giro(w, p, a, t) {
      const m = p.acceso.monte;
      if (!m) return;
      if (t > m.fino) { p.acceso.monte = null; return; }
      const fa = t - m.da;
      if (fa < a.svelto || (lontani(p, m) < a.passo && fa < a.fermo)) return;
      Object.assign(m, { x: p.x, z: p.z, da: t });
      w.vediAnima(p, a, { f: 'passo', x: r1(p.x), z: r1(p.z), r: a.raggio });
      const presi = w.inLotta(p, p.x, p.z, a.raggio, 10);
      for (const e of presi) w.colpoAnima(p, e, a, a.mult, { aoe: true, threat: 4 });
      if (presi.length && ++m.n % a.pietra === 0) w.viaPunti(p, p.pts + 1);
    },
  },
  // ------------------------------------------------------------ pugnali e archi
  mezzanotte: {          // l'ombra resta, e ripete
    dopo(w, p, a, c, t) {
      p.acceso.ombra = { fino: t + a.dur * 1000 };
      w.vediAnima(p, a, { f: 'resta', x: r1(c.parte.x), z: r1(c.parte.z), d: c.target.id, ms: a.dur * 1000 });
    },
    base(w, p, a, c, t) {
      const o = p.acceso.ombra;
      if (!o || t > o.fino || !c.target) return;
      const mult = skillVal(c.sk.mult, c.lvl) * a.pct / 100 * c.peso, presi = [...c.colpiti].map((id) => w.ents.get(id)).filter(Boolean);
      w.vediAnima(p, a, { f: 'colpo', d: c.target.id, sk: c.sid, ms: a.fra + 260 });
      w.scoppia(p, a.fra + 260, () => { for (const e of presi) w.colpoAnima(p, e, a, mult, { aoe: presi.length > 1, marca: e === c.target ? a.marca : 0 }); });
    },
  },
  serpi: {               // i Marchi esplosi si schiudono
    dopo(w, p, a, c) {
      const n = Math.min(a.n, Math.ceil((c.fxd.mk || 0) / 2));
      if (!n) return;
      const altri = w.inLotta(p, c.target.x, c.target.z, a.raggio, 20).filter((e) => e !== c.target)
        .sort((q, z) => w.marchiDi(q, p) - w.marchiDi(z, p) || lontani(q, c.target) - lontani(z, c.target)).slice(0, n);
      const via = altri.length;          // da qui in poi tornano dal bersaglio: morsi piccoli, e un Marchio solo in tutto
      while (altri.length < n && w.canAttack(p, c.target)) altri.push(c.target);
      if (!altri.length) return;
      const su = altri.map((e, i) => [e.id, Math.round(a.fra + 160 + i * 90 + lontani(e, c.target) / a.passo * 1000)]);
      w.vediAnima(p, a, { x: r1(c.target.x), z: r1(c.target.z), su });
      altri.forEach((e, i) => w.scoppia(p, su[i][1], () => w.colpoAnima(p, e, a, i < via ? a.mult : a.piccolo, { marca: i < via ? a.marca : i === via ? 1 : 0, lvl: c.lvl })));
    },
  },
  airone: {              // una delle frecce che tornano passa sopra i nemici, e pianta quelle nuove
    dopo(w, p, a, c) {
      const da = (c.fxd.q || []).map((v) => ({ x: v[1], z: v[2] })).sort((q, z) => lontani(z, p) - lontani(q, p))[0];
      if (!da) return;
      const resto = w.inLotta(p, p.x, p.z, a.raggio, 30).filter((e) => !(e.kind === 'mob' && e.d.stone)), giro = [];
      let qui = da, ms = a.fra;
      while (giro.length < a.n && resto.length) {
        resto.sort((q, z) => lontani(q, qui) - lontani(z, qui));
        const e = resto.shift();
        ms += Math.max(110, lontani(e, qui) / a.passo * 1000);
        giro.push([e, Math.round(ms)]);
        qui = e;
      }
      if (!giro.length) return;
      w.vediAnima(p, a, { x: r1(da.x), z: r1(da.z), su: giro.map(([e, q]) => [e.id, q]), fra: a.fra, ms: Math.round(ms + Math.max(180, lontani(qui, p) / a.passo * 1000)) });
      for (const [e, q] of giro) w.scoppia(p, q, () => w.colpoAnima(p, e, a, a.mult, { aoe: true, marca: a.marca }));
    },
  },
  autunno: {             // le frecce a terra non aspettano: una alla volta saltano addosso al più vicino
    dopo(w, p, a, c, t) {
      const ondate = Math.round((c.sk.waves - 1) * c.sk.waveGap * 1000);
      p.acceso.autunno = { prox: t + ondate + 900 };
      w.vediAnima(p, a, { f: 'restano', q: (p.terra || []).filter((q) => q.da > t).map((q) => [q.id, q.x, q.z]), fra: ondate, ms: w.motore(p).terraDur * 1000 });
    },
    giro(w, p, a, t) {
      const f = p.acceso.autunno;
      if (!f || t < f.prox) return;
      const terra = (p.terra || []).filter((q) => q.da <= t && q.fino > t);
      if (!terra.length) { p.acceso.autunno = null; return; }
      f.prox = t + a.ogni;
      let meglio = null;
      for (const q of terra) for (const e of w.inLotta(p, q.x, q.z, a.raggio, 1)) { const d = lontani(q, e); if (!meglio || d < meglio.d) meglio = { q, e, d }; }
      if (!meglio) return;
      const { q, e } = meglio, ms = a.fra + Math.round(meglio.d * 16);
      p.terra = p.terra.filter((z) => z !== q);
      w.vediAnima(p, a, { f: 'salta', id: q.id, x: q.x, z: q.z, d: e.id, ms });
      w.scoppia(p, ms, () => w.colpoAnima(p, e, a, a.mult, { marca: a.marca }));
    },
  },
  // ------------------------------------------------------------ falci
  testa: {               // ogni testa rotola dal più vicino, e gli scoppia fra i piedi
    dopo(w, p, a, c) {
      let teste = (c.fxd.a || []).map((id) => w.ents.get(id)).filter(Boolean);
      if (!teste.length && c.eraMaturo && grosso(c.target)) teste = [c.target];          // un boss non la perde: ne esce solo la risata
      if (!teste.length) return;
      const su = [], gia = new Set();
      for (const m of teste.slice(0, a.n)) {
        const vicini = w.inLotta(p, m.x, m.z, a.raggio, 12).filter((e) => e.hp > 0), e = vicini.find((q) => !gia.has(q) && q !== m) || vicini[0];
        if (!e) continue;
        gia.add(e);
        su.push([m, e, Math.round(a.fra + su.length * 110 + lontani(m, e) / a.passo * 1000)]);
      }
      if (!su.length) return;
      w.vediAnima(p, a, { su: su.map(([m, e, ms]) => [r1(m.x), r1(m.z), e.id, ms]) });
      for (const [, e, ms] of su) w.scoppia(p, ms, () => {
        const x = e.x, z = e.z;
        w.colpoAnima(p, e, a, a.mult);
        for (const q of w.inLotta(p, x, z, a.attorno, 6)) if (q !== e) w.colpoAnima(p, q, a, a.mult * a.altri, { aoe: true });
      });
    },
  },
  covone: {              // chi è legato divide il dolore
    dopo(w, p, a, c, t) {
      const chi = vivi(w, p, c.colpiti).slice(0, a.quanti);
      if (chi.length < 2) return;
      p.acceso.covone = { chi: chi.map((e) => e.id), fino: t + a.dur * 1000 };
      w.vediAnima(p, a, { f: 'lega', su: chi.map((e) => e.id), ms: a.dur * 1000 });
    },
    ferito(w, p, a, e, dmg, t) {
      const L = p.acceso.covone;
      if (!L || t > L.fino || !L.chi.includes(e.id)) return;
      const altri = vivi(w, p, L.chi).filter((q) => q !== e && q.hp > 0 && lontani(q, e) <= a.lungo);
      if (!altri.length) return;
      w.vediAnima(p, a, { f: 'tira', d: e.id, su: altri.map((q) => q.id) });
      for (const q of altri) w.dannoSecco(p, q, dmg * a.pct / 100, a);
    },
  },
  corvi: {               // lo stormo becca chi si sta colpendo
    dopo(w, p, a, c, t) {
      p.acceso.corvi = { fino: t + a.dur * 1000, prox: t + 700, n: 0 };
      w.vediAnima(p, a, { f: 'stormo', d: c.target.id, ms: a.dur * 1000 });
    },
    giro(w, p, a, t) {
      const s = p.acceso.corvi;
      if (!s) return;
      if (t > s.fino) { p.acceso.corvi = null; return; }
      if (t < s.prox) return;
      s.prox = t + a.ogni;
      const u = w.ents.get(p.ultimoColpito), e = w.canAttack(p, u) && lontani(p, u) <= a.raggio + 4 ? u : w.inLotta(p, p.x, p.z, a.raggio, 1)[0];
      if (!e) return;
      w.vediAnima(p, a, { f: 'becca', d: e.id, ms: 200 });
      w.scoppia(p, 200, () => w.colpoAnima(p, e, a, a.mult));
      if (++s.n % a.pts === 0) { w.viaPunti(p, p.pts + 1); w.vediAnima(p, a, { f: 'porta', d: e.id }); }
    },
  },
  luna: {                // la Luna di Sangue resta sospesa, e la sua luce ferisce
    dopo(w, p, a, c, t) {
      const era = p.acceso.luna, viva = era && t < era.fino;
      p.acceso.luna = { su: c.target.id, x: c.target.x, z: c.target.z, fino: t + a.dur * 1000 + 100, prox: viva ? era.prox : t + a.ogni, fase: Math.min(a.fasi, viva ? era.fase + 1 : 1), giri: viva ? era.giri : 0, lvl: c.lvl };
      w.vediAnima(p, a, { f: 'sorge', d: c.target.id, fase: p.acceso.luna.fase, ms: a.dur * 1000 });
    },
    giro(w, p, a, t) {
      const l = p.acceso.luna;
      if (!l) return;
      if (t >= l.fino) { p.acceso.luna = null; return; }
      if (t < l.prox) return;
      l.prox += a.ogni; l.giri++;
      let sotto = w.ents.get(l.su);
      if (!w.canAttack(p, sotto)) {          // chi aveva sotto è caduto: scivola sopra il più vicino
        sotto = w.inLotta(p, l.x, l.z, a.raggio * 2, 1)[0];
        if (sotto) { l.su = sotto.id; w.vediAnima(p, a, { f: 'va', d: sotto.id }); }
      }
      if (sotto) { l.x = sotto.x; l.z = sotto.z; }
      w.vediAnima(p, a, { f: 'luce', x: r1(l.x), z: r1(l.z), r: a.raggio });
      const presi = w.inLotta(p, l.x, l.z, a.raggio, 10);
      for (const e of presi) { w.colpoAnima(p, e, a, a.mult * l.fase, { aoe: true }); if (l.giri % 2) w.ferisci(p, e, l.lvl); }
      if (presi.length) w.heal(p, p.maxHp * a.vita / 100 * l.fase, 'silent');
    },
  },
  gelo: {                // il sangue bevuto si gela addosso, e quando si rompe parte in schegge
    dopo(w, p, a, c, t) {
      p.shield = Math.max(p.shieldUntil > t ? p.shield : 0, p.maxHp * a.scudo / 100);
      p.shieldUntil = Math.max(p.shieldUntil > t ? p.shieldUntil : 0, t + a.dura * 1000);
      p.selfDirty = true;
      p.specchio = { a: a.id, da: p.id, pieno: p.shield, fino: p.shieldUntil };
      w.vediAnima(p, a, { f: 'chiude', d: p.id });
    },
    prima(w, p, a) { if (p.specchio && !((p.cds[a.tec] || 0) > NOW())) w.rompiSpecchio(p); return false; },
  },
  // ------------------------------------------------------------ bastoni d'ossa
  fame: {                // le Fauci restano aperte, e chi ci muore si rialza
    dopo(w, p, a, c, t) {
      p.acceso.fame = { x: c.target.x, z: c.target.z, fino: t + a.dur * 1000 + 100, prox: t + a.ogni };
      w.vediAnima(p, a, { f: 'apre', x: r1(c.target.x), z: r1(c.target.z), r: a.raggio, ms: a.dur * 1000 });
    },
    giro(w, p, a, t) {
      const f = p.acceso.fame;
      if (!f) return;
      if (t >= f.fino) { p.acceso.fame = null; return; }
      if (t < f.prox) return;
      f.prox += a.ogni;
      const presi = w.inLotta(p, f.x, f.z, a.raggio, 10);
      w.vediAnima(p, a, { f: 'morde', x: r1(f.x), z: r1(f.z), n: presi.length });
      for (const e of presi) { w.colpoAnima(p, e, a, a.mult, { aoe: true }); w.slow(e, a.lento); }
    },
    muore(w, p, a, m, t) {
      const f = p.acceso.fame;
      if (!f || t > f.fino || Math.hypot(m.x - f.x, m.z - f.z) > a.raggio + 1) return;
      if (w.rialzaGratis(p, 1)) w.vediAnima(p, a, { f: 'sputa', x: r1(f.x), z: r1(f.z) });
    },
  },
  dado: {                // la Punta d'Osso rimbalza, e a ogni rimbalzo fa un numero (mai l'uno)
    dopo(w, p, a, c) {
      const visti = new Set([c.target]), su = [], colpo = skillVal(c.sk.mult, c.lvl) * c.peso;
      let da = c.target, ms = 430;
      const tira = (pct, e) => { const n = 2 + Math.floor(Math.random() * 5); su.push([e, ms, colpo * pct / 100 * n, n]); };
      for (let i = 0; i < a.salti; i++) {
        const e = w.inLotta(p, da.x, da.z, a.raggio, 12).find((q) => !visti.has(q) && q.hp > 0);
        if (!e) break;
        ms += a.ogni + Math.round(lontani(da, e) * 12);
        tira(a.pct, e);
        visti.add(e); da = e;
      }
      if (!su.length && w.canAttack(p, c.target)) { ms += a.ogni; tira(a.solo, c.target); }          // è solo: ricade su di lui
      if (!su.length) return;
      w.vediAnima(p, a, { d: c.target.id, su: su.map((q) => [q[0].id, q[1], q[3]]) });
      for (const [e, fra, m, n] of su) w.scoppia(p, fra, () => { w.colpoAnima(p, e, a, m); if (n === 6) w.viaPunti(p, p.pts + 1); });
    },
  },
  ciliegio: {            // su chi è curato fiorisce un ciliegio: chi lo tocca resta legato
    dopo(w, p, a, c, t) {
      const q = c.target;
      q.ciliegio = { da: p.id, fino: t + a.dur * 1000, chi: {} };
      q.hots = q.hots.filter((h) => !h.ciliegio);
      q.hots.push({ ciliegio: 1, amt: q.maxHp * a.cura / 100 * (1 + p.healPct / 100), until: t + a.dur * 1000, next: t + 1000 });
      w.vediAnima(p, a, { f: 'fiorisce', d: q.id, ms: a.dur * 1000 });
    },
  },
  osso: {                // la Gabbia va in schegge quando si rompe, quando finisce, o quando se ne mette un'altra
    dopo(w, p, a, c) {
      const q = c.target;
      q.specchio = { a: a.id, da: p.id, pieno: q.shield, fino: q.shieldUntil };
      w.vediAnima(p, a, { f: 'chiude', d: q.id });
    },
    prima(w, p, a, tid) {          // rilanciata prima che finisca: quella di prima scoppia
      const c = w.checkSkill(p, SKILLS[a.tec], 1, tid);
      if (c.target && c.target.specchio && !((p.cds[a.tec] || 0) > NOW())) w.rompiSpecchio(c.target);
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
    if (c.sid === a.tec && P.dopo) P.dopo(this, p, a, c, t);
    if (c.sk.ruolo === 'accumulo' && c.colpiti.size && P.base) P.base(this, p, a, c, t);
  },
  animaPrima(p, sid, tid) {
    const a = this.anima(p);
    return !!a && a.tec === sid && !!POTERI[a.id].prima && POTERI[a.id].prima(this, p, a, tid);
  },
  // Chi porta l'arma ha appena fatto male a `e` (le catene del Covone).
  animaFerito(p, e, dmg) {
    const a = this.anima(p);
    if (a && dmg > 0 && POTERI[a.id].ferito) POTERI[a.id].ferito(this, p, a, e, dmg, NOW());
  },
  // È caduto un nemico: chi lo combatteva può averne bisogno (le Fauci aperte).
  animaMorte(m) {
    if (!m.aggro || m.d.dummy) return;
    for (const pid of m.aggro.keys()) {
      const p = this.ents.get(pid), a = p && p.kind === 'player' && !p.dead ? this.anima(p) : null;
      if (a && POTERI[a.id].muore) POTERI[a.id].muore(this, p, a, m, NOW());
    }
  },
  // Qualcuno ha colpito p: il ciliegio di chi l'ha curato.
  animaPreso(p, src) {
    const t = NOW(), a = this.anima(p), c = p.ciliegio;
    if (a && POTERI[a.id].preso) POTERI[a.id].preso(this, p, a, src, t);
    if (!c) return;
    const chi = this.ents.get(c.da);
    if (t > c.fino || !chi || !chi.online || chi.dead) { p.ciliegio = null; return; }
    if (t < (c.chi[src.id] || 0) || !this.canAttack(chi, src)) return;
    c.chi[src.id] = t + ANIME.ciliegio.ogni;
    this.vediAnima(chi, ANIME.ciliegio, { f: 'petalo', d: src.id, da: p.id });
    this.mettiMarchi(chi, src, ANIME.ciliegio.marca, 1);
  },
  tickAnime(p, t) {
    if (p.specchio && (t >= p.specchio.fino || p.shield <= 0)) this.rompiSpecchio(p);
    const a = this.anima(p);
    if (a && POTERI[a.id].giro) POTERI[a.id].giro(this, p, a, t);
  },
  // Cambiata l'arma, caduti, portati altrove: quello che era acceso si spegne.
  spegniAnime(p) {
    p.acceso = {}; p.ciliegio = null; p.specchio = null;
    this.fx(p, { k: 'anima', s: p.id, a: '', f: 'via' });
  },

  // ------------------------------------------------------------ attrezzi dei poteri
  vediAnima(p, a, di_piu) { this.fx(p, { k: 'anima', s: p.id, a: a.id, ...di_piu }); },
  // Un colpo dell'anima: `mult` attacchi. o: { aoe, marca: segni della Via che lascia, lvl, threat }. Chi può prenderlo: `inLotta` (server/unici.js), solo chi sta già
  // combattendo: non si svegliano altri branchi.
  colpoAnima(p, e, a, mult, o = {}) {
    if (!this.canAttack(p, e)) return null;
    const base = Math.max(p.atk, p.matk) * mult * (1 + (p.dmgPct + this.vulnFrom(e, p)) / 100);
    const r = this.hit(p, e, base, { sk: 'anima_' + a.id, aoe: !!o.aoe, threat: o.threat, servo: true });
    if (!r.miss && o.marca) this.mettiMarchi(p, e, o.marca, o.lvl || 1);
    p.lastCombat = NOW();
    return r;
  },
  // Danno che arriva com'è, senza passare di nuovo da difesa e critici.
  dannoSecco(p, e, v, a) {
    v = Math.max(1, Math.round(v));
    this.fx(e, { k: 'hit', s: p.id, d: e.id, sk: 'anima_' + a.id, i: 1, v });
    this.applyDamage(e, v, p, 1, true);
  },
  // La ferita del Salasso, come la lascia la Vena Aperta.
  ferisci(p, e, lvl = 0) {
    if (this.canAttack(p, e)) this.applyDot(p, e, { id: 'ferita', dot: SKILLS.vena_aperta.dot }, lvl || this.lvlOf(p, 'vena_aperta') || 1, 0, p.atk, p.dmgPct);
  },
  // Lo scudo di cristalli (Sangue Freddo) o la Gabbia d'Ossa (Osso Duro) vanno in schegge addosso a chi sta attorno a chi li portava.
  rompiSpecchio(q) {
    const s = q.specchio, a = ANIME[s.a], chi = this.ents.get(s.da), fermato = Math.max(0, s.pieno - Math.max(0, q.shield));
    q.specchio = null; q.shield = 0; q.selfDirty = true;
    if (!chi || !chi.online || chi.dead) return;
    this.vediAnima(chi, a, { f: 'rompe', d: q.id, x: r1(q.x), z: r1(q.z), r: a.raggio, ms: 140 });
    this.scoppia(chi, 140, () => this.inLotta(chi, q.x, q.z, a.raggio, 12).forEach((e, i) => {
      this.colpoAnima(chi, e, a, a.mult, { aoe: true, marca: i < (a.fili || 0) ? 1 : 0 });
      if (a.id === 'gelo') this.ferisci(chi, e);
    }));
    if (a.resa && fermato > 0 && !q.dead) this.heal(q, fermato * a.resa / 100 * (1 + chi.healPct / 100));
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

export function installaAnime(World) {
  Object.assign(World.prototype, metodi);
}

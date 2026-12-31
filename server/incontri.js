// Gli incontri (shared/incontri.js, note/incontri.md): undici missioni in cui non si contano i mostri. Metodi aggiunti a World (installaIncontri in fondo a server/world.js).
//
// Un incontro in corso è di chi ha la missione e l'ha cominciato; i compagni di gruppo vicini lo vedono e, se hanno la stessa missione, vale anche per loro. Gli altri vedono solo i mostri.
//   this.incontri  chiave → I = { id, D, p, chiave, mobs: Set, fatto (quanto della missione era già fatto), da, … quello che serve al suo tipo }
//   TIPI[tipo] = { sola (parte da sola, passandoci), apre, tocca, giro, morte, posto }
// Messaggi: { t: 'incontro', id, di, k, … }. Dal client: { t: 'incontro', id, a: 'tocca' | 'vedo', i }.
// I mostri che non guardano nessuno (chi soffia sul fuoco, chi tira i fili) li muove `guidaIncontro`, chiamato da updateMob.
import { INCONTRI, postoIncontro, doveSiTocca, postoFila, lungaStrada, puntoStrada, postoCespo, postoCanna, eco } from '../shared/incontri.js';
import { MISSIONI, CATENA } from '../shared/missioni.js';
import { MAPPE, occupatoMappa } from '../shared/mappe.js';

const NOW = () => Date.now();
const dist = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
const r1 = (v) => Math.round(v * 10) / 10;
const VICINO = 72;           // i compagni entro questa distanza ne fanno parte
const PORTATA = 4.6;         // da quanto lontano si tocca una cosa
const LONTANI_MS = 6000;     // nessuno nei paraggi per così tanto: finisce lì
const caso = (n) => Math.floor(Math.random() * n);

const mescola = (l) => { for (let i = l.length - 1; i > 0; i--) { const j = caso(i + 1); [l[i], l[j]] = [l[j], l[i]]; } return l; };

const TIPI = {
  // ------------------------------------------------------------ chi si è perso, e chi finge
  richiami: {
    apre(w, I, t) { Object.assign(I, { g: I.fatto, pausa: t + 1800, sbagli: 0 }); w.dicono(I, { k: 'lanterna', g: I.g }); },
    giro(w, I, t) {
      const D = I.D;
      if (I.trovato) return t >= I.trovato ? w.chiudiIncontro(I, true, '') : undefined;
      if (!I.chiamano) { if (t >= I.pausa) { TIPI.richiami.chiama(w, I); I.ridetto = 0; } return; }
      if (t >= I.ridetto) { I.ridetto = t + 4000; TIPI.richiami.dillo(w, I); }          // chi arriva dopo li sente anche lui
      for (const c of I.chiamano) {
        const p = c.via ? null : w.conChi(I).find((q) => !q.dead && dist(q, c) <= D.arriva);
        if (!p) continue;
        c.via = 1;
        if (!c.vero) {          // sotto il mantello sono in tre, una sull'altra
          const su = Array.from({ length: D.sotto[1] }, (_, k) => w.nasce(I, D.sotto[0], c.x + (k - 1) * 0.5, c.z, '', p).id);
          I.sbagli++;
          w.dicono(I, { k: 'finto', i: c.i, su, n: I.sbagli });
          continue;
        }
        I.g++; I.chiamano = null; I.pausa = t + D.respiro;
        w.dicono(I, { k: 'vero', i: c.i, m: D.veri[I.g - 1].grazie, g: I.g });
        if (I.g >= D.veri.length) I.trovato = t + D.finale; else w.avanzaIncontro(I, I.g);
        return;
      }
    },
    // Uno vero e gli altri no, tutt'attorno alla lanterna. Le parole coi nomi cambiano per ognuno di quelli che ascoltano.
    chiama(w, I) {
      const D = I.D, q = postoIncontro(D), m0 = MAPPE[D.mappa], primo = Math.random() * Math.PI * 2, scelta = (l) => l[caso(l.length)], volti = mescola(D.veri.map((v) => v.chi));
      const voci = [{ vero: 1, m: D.veri[I.g].dice, chi: D.veri[I.g].chi }, ...D.finti[I.g].map((f, k) => ({
        m: f === 'eco' ? D.veri[I.g - 1].dice : f === 'grazie' ? D.veri[I.g - 2].grazie : scelta(f === 'amico' ? D.amici : D.nomi), chi: volti[k] === D.veri[I.g].chi ? volti[3] : volti[k] }))];
      const gia = w.conChi(I).map((p) => ({ x: p.x, z: p.z }));          // nessuno compare addosso a chi gioca, né accanto a un altro: sceglierlo deve voler dire andarci
      I.chiamano = mescola(voci).map((c, k) => {
        for (let prova = 0; ; prova++) {
          const a = primo + (k + (Math.random() - 0.5) * (0.5 + prova * 0.06)) / voci.length * Math.PI * 2, d = D.da[0] + Math.random() * (D.da[1] - D.da[0]), x = q.x + Math.sin(a) * d, z = q.z + Math.cos(a) * d;
          if (prova < 60 && (occupatoMappa(D.mappa, x - m0.cx, z - m0.cz, 1) || gia.some((o) => Math.hypot(o.x - x, o.z - z) < D.lontano))) continue;
          gia.push({ x, z });
          return { ...c, i: k, x, z, per: {} };
        }
      });
    },
    dillo(w, I) {
      for (const p of w.conChi(I)) w.send(p, { t: 'incontro', id: I.id, di: I.p.id, k: 'chiamano', g: I.g, n: I.sbagli,
        su: I.chiamano.map((c) => ({ i: c.i, x: r1(c.x), z: r1(c.z), chi: c.chi, m: (c.per[p.id] ||= w.nomina(p, c.m)), ...(c.vero ? {} : { f: 1 }), ...(c.via ? { via: 1 } : {}) })) });
    },
  },

  // ------------------------------------------------------------ quattro cappelli fra le canne
  conta: {
    sola: true,
    vicino: (w, p, D) => dist(p, postoIncontro(D)) <= 4,
    apre(w, I, t) {
      const q = postoIncontro(I.D);
      Object.assign(I, { giri: 0, vita: 1, pausa: t + 1300, posti: null });
      I.ombra = w.nasce(I, I.D.chi, q.x, q.z, 'ombra'); w.remove(I.ombra); I.mobs.delete(I.ombra);          // finché sta fra le canne non lo vede nessuno: è lui che le fa scattare
      w.dicono(I, { k: 'zitti' });
    },
    giro(w, I, t) {
      const D = I.D, q = postoIncontro(D), tutti = w.conChi(I).filter((p) => !p.dead);
      if (I.m && I.m.hp <= 0) return w.chiudiIncontro(I, true, '');
      if (!tutti.some((p) => dist(p, q) <= D.campo)) return w.chiudiIncontro(I, false, 'I cappelli tornano giù, uno alla volta.');
      if (I.m) {          // è fuori: ci resta finché non ha perso un quarto della sua vita, o finché non gli conviene più
        const quarto = Math.max(0, Math.ceil(I.vita * 4 - 1e-6) - 1) / 4;
        I.m.lastActive = t;
        if (I.m.hp / I.m.maxHp > quarto + 1e-6 && t < I.rientra) return;
        I.vita = Math.max(quarto, I.m.hp / I.m.maxHp);
        return TIPI.conta.sparisce(w, I, t);
      }
      if (t < I.pausa) return;
      if (!I.posti) Object.assign(I, { posti: mescola([0, 1, 2, 3]), detti: 0, prossimo: t });
      if (I.detti < 3) {
        if (t < I.prossimo) return;
        const i = I.posti[I.detti++];
        I.prossimo = t + D.conta; I.salta = t + D.conta + D.attesa[0] + (D.attesa[1] - D.attesa[0]) * Math.min(1, I.giri / 4);
        w.dicono(I, { k: 'voce', i, n: I.detti });
        for (const p of tutti) if (dist(p, postoCespo(D, i)) <= D.prende - 0.4) { w.dicono(I, { k: 'frusta', i, chi: p.id }); w.hit(I.ombra, p, I.ombra.atk * D.frusta, {}); w.barcolla(p, false); }
        return;
      }
      // tre voci, e la quarta canna tace: è lì
      const i = I.posti[3], c = postoCespo(D, i), chi = tutti.find((p) => dist(p, c) <= D.prende);
      if (!chi && t < I.salta) return;
      const p = chi || tutti[caso(tutti.length)];
      I.posti = null; I.giri++; I.rientra = t + D.fuori;
      const m = I.m = chi ? w.nasce(I, D.chi, c.x + (q.x - c.x) * 0.16, c.z + (q.z - c.z) * 0.16, '', p) : w.nasce(I, D.chi, p.x - Math.sin(p.r) * 1.7, p.z - Math.cos(p.r) * 1.7, '', p);
      m.hp = Math.max(1, Math.round(m.maxHp * I.vita)); m.r = Math.atan2(p.x - m.x, p.z - m.z); w.touch(m);
      if (chi) {
        w.stun(m, D.giu / 1000);
        for (const u of tutti) m.debuffs.push({ id: 'scoperto', src: u.id, vuln: D.piega, until: t + D.giu });
        w.dicono(I, { k: 'preso', i, d: m.id, chi: p.id, ms: D.giu });
      } else {
        m.nextAttack = t + 1100;
        w.dicono(I, { k: 'spalle', i, d: m.id, chi: p.id, x: r1(m.x), z: r1(m.z) });
        w.hit(m, p, m.atk * D.spalle, {}); w.barcolla(p, false, true);
      }
    },
    sparisce(w, I, t) {
      const m = I.m;
      w.dicono(I, { k: 'sparisce', x: r1(m.x), z: r1(m.z) });
      I.m = null; I.mobs.delete(m); w.remove(m); I.pausa = t + I.D.respiro;
    },
  },

  // ------------------------------------------------------------ chi parla per primo è vivo
  eco: {
    sola: true,
    dove: (D, fatto) => postoIncontro(D, ...D.strada[Math.min(fatto, D.strada.length - 1)]),
    vicino: (w, p, D) => dist(p, TIPI.eco.dove(D, w.incontroAperto(p, DI_MISSIONE[D.mis]).fatto)) <= D.sente,
    apre(w, I, t) { I.k = I.fatto; TIPI.eco.anello(w, I, t + 700); },
    posto: (I) => TIPI.eco.dove(I.D, I.k ?? I.fatto),
    anello(w, I, quando) { Object.assign(I, { ferma: null, rotte: new Set(), vero: caso(I.D.canne), prossimo: quando, coda: [], agguato: false }); w.dicono(I, { k: 'anello', n: I.k }); w.indicano(I); },
    giro(w, I, t) {
      const D = I.D, k = I.k, tutti = w.conChi(I).filter((p) => !p.dead);
      if (I.trovato) return t >= I.trovato ? w.chiudiIncontro(I, true, '') : undefined;
      while (I.coda.length && t >= I.coda[0].t) { const v = I.coda.shift(); w.dicono(I, { k: 'voce', n: k, i: v.i, e: v.e, m: v.m, ...(v.e ? {} : { r: [...I.rotte] }) }); }
      if (t >= I.prossimo) {          // parla lei; poi le altre, una dietro l'altra, in un ordine sempre diverso
        const frase = D.dice[k], altre = mescola([...Array(D.canne).keys()].filter((i) => i !== I.vero && !I.rotte.has(i)));
        I.coda = [I.vero, ...altre].map((i, e) => ({ t: t + e * D.ritardi[k], i, e, m: k >= D.intere ? frase : eco(frase, e) }));
        I.prossimo = t + D.ogni; I.parlato = true;
      }
      if (!I.agguato && D.agguati[k] && tutti.some((p) => dist(p, TIPI.eco.posto(I)) <= D.raggio + 1)) { I.agguato = true; w.nascono(I, D.agguati[k], TIPI.eco.posto(I), [6, 9]); }
      if (!I.parlato) return;
      for (let i = 0; i < D.canne; i++) {
        const c = I.rotte.has(i) ? null : postoCanna(D, k, i), p = c && tutti.find((q) => dist(q, c) <= (i === I.vero ? D.prende : D.sfiora));          // quella viva si prende da lontano; le altre solo fermandosi lì, non passandoci accanto o combattendo
        if (!p) { if (I.ferma?.i === i) I.ferma = null; continue; }
        if (i !== I.vero) { if (I.ferma?.i !== i) I.ferma = { i, da: t }; if (t < I.ferma.da + D.sosta) continue; }
        I.parlato = false; I.coda = [];
        if (i !== I.vero) {
          I.rotte.add(i);
          const su = Array.from({ length: D.sotto[1] }, (_, j) => w.nasce(I, D.sotto[0], c.x + (j - 0.5) * 1.4, c.z + 0.4, '', p).id), resta = [...Array(D.canne).keys()].filter((j) => !I.rotte.has(j));
          I.vero = resta[caso(resta.length)]; I.prossimo = t + D.respiro + 900;
          return w.dicono(I, { k: 'spacca', n: k, i, su });
        }
        w.dicono(I, { k: 'giusta', n: k, i });
        if (k + 1 >= D.strada.length) { I.trovato = t + D.finale; return; }
        I.k++; w.avanzaIncontro(I, I.k);
        return TIPI.eco.anello(w, I, t + D.respiro);
      }
    },
  },

  // ------------------------------------------------------------ il fuoco da tenere acceso
  veglia: {
    apre(w, I, t) { Object.assign(I, { onda: I.fatto, vita: 100, pausa: t + 1500, respira: t + 500 }); w.dicono(I, { k: 'acceso', v: 100, o: I.onda }); },
    giro(w, I, t) {
      const D = I.D, q = postoIncontro(D);
      if (t >= I.respira) {
        I.respira = t + 500;
        const sopra = w.vivi(I).filter((m) => m.inc.fa === 'soffia' && !m.aggro.size && dist(m, q) <= D.soffioM);
        const prima = I.vita;
        I.vita -= sopra.length * D.soffia * 0.5;
        if (!w.conChi(I).some((p) => !p.dead && dist(p, q) <= D.raggio + 5)) I.vita -= 5;          // si va via: il fuoco lo sa
        if (I.vita <= 0) return w.chiudiIncontro(I, false, 'Il fuoco si è spento. Ravvivalo: quelli che sono già passati non tornano.');
        if (I.vita !== prima || t >= (I.dettoAt || 0)) { I.dettoAt = t + 1500; w.dicono(I, { k: 'fuoco', v: Math.round(I.vita), o: I.onda, su: sopra.map((m) => m.id) }); }
      }
      if (I.arriva && !w.vivi(I).length) {
        I.arriva = false; I.onda++; I.pausa = t + D.respiro; I.vita = Math.min(100, I.vita + 15);
        w.avanzaIncontro(I, I.onda);
        w.dicono(I, { k: 'fuoco', v: Math.round(I.vita), o: I.onda, passata: 1 });
        if (I.onda >= D.ondate.length) return w.chiudiIncontro(I, true, '');
      }
      if (!I.arriva && t >= I.pausa) { I.arriva = true; w.nascono(I, D.ondate[I.onda], q, D.da); }
    },
    morte(w, I) { I.vita = Math.min(100, I.vita + I.D.ridà); },
  },

  // ------------------------------------------------------------ sette statue, e una si volta
  fila: {
    vedo(w, I) { if (I.vero === undefined) I.vero = caso(I.D.quanti); w.dicono(I, { k: 'fila', vero: I.vero, su: I.sveglie || [] }); },
    tocca(w, I, p, i) {
      if (!(i >= 0 && i < I.D.quanti) || I.trovato || w.vivi(I).length || I.vero === undefined || dist(p, postoFila(I.D, i)) > PORTATA + (i === I.vero ? I.D.esce : 0)) return;      // (quello vero può essere uscito dalla fila)
      if (i === I.vero) { I.trovato = NOW() + 5600; return w.dicono(I, { k: 'trovato', i }); }
      I.sveglie = [i - 1, i, i + 1].filter((j) => j >= 0 && j < I.D.quanti && j !== I.vero);
      for (const j of I.sveglie) { const q = postoFila(I.D, j); w.nasce(I, I.D.sveglia, q.x, q.z, '', p); }
      w.dicono(I, { k: 'sbagliato', i, su: I.sveglie });
    },
    giro(w, I, t) {
      if (I.trovato && t >= I.trovato) return w.chiudiIncontro(I, true, '');
      if (I.sveglie && !w.vivi(I).length) {          // caduti quelli: gli altri si sono scambiati di posto mentre non si guardava
        I.sveglie = null;
        I.vero = (I.vero + 1 + caso(I.D.quanti - 1)) % I.D.quanti;
        w.dicono(I, { k: 'fila', vero: I.vero, su: [], nuova: 1 });
      }
    },
  },

  // ------------------------------------------------------------ il soldato che torna al suo posto
  cammino: {
    apre(w, I, t) { Object.assign(I, { s: 0, v: 0, lungo: lungaStrada(I.D.strada), sosta: 0, detto: 0, visto: t }); w.dicono(I, { k: 'parte', s: 0, v: 0 }); },
    posto: (I) => { const q = puntoStrada(I.D.strada, I.s || 0); return postoIncontro(I.D, q.x, q.z); },
    giro(w, I, t, dt) {
      const D = I.D, qui = TIPI.cammino.posto(I), vicino = w.conChi(I).some((p) => !p.dead && dist(p, qui) <= D.vicino);
      if (vicino) I.visto = t;
      if (I.arrivato) return t >= I.arrivato ? w.chiudiIncontro(I, true, '') : undefined;
      if (t - I.visto > D.aspetta) return w.chiudiIncontro(I, false, 'Il soldato ha perso la strada, ed è tornato alla fila.');
      const via = puntoStrada(D.strada, I.s).r, avanti = Math.max(...w.conChi(I).filter((p) => !p.dead && dist(p, qui) <= D.vicino).map((p) => (p.x - qui.x) * Math.sin(via) + (p.z - qui.z) * Math.cos(via)), -99);
      const v = !vicino || w.vivi(I).length ? 0 : avanti > 2.5 ? D.corre : D.passo;
      if (v === D.corre && !I.offeso && I.s > 8 && I.s < I.lungo - 12) { I.offeso = true; w.dicono(I, { k: 'dice', m: D.davanti }); }
      I.s = Math.min(I.lungo, I.s + v * dt);
      if (v !== I.v || t >= (I.dettoAt || 0)) { I.v = v; I.dettoAt = t + 1000; w.dicono(I, { k: 'passo', s: r1(I.s), v }); }
      if (t >= (I.indicaAt || 0)) { I.indicaAt = t + 3000; w.indicano(I); }
      const S = D.soste[I.sosta], B = D.dice[I.detto];
      if (B && I.s >= B[0]) { I.detto++; w.dicono(I, { k: 'dice', m: B[1] }); }
      if (S && I.s >= S.a) { I.sosta++; w.nascono(I, S.mob, qui, [9, 12]); }
      if (I.s >= I.lungo) { I.arrivato = t + 5200; w.dicono(I, { k: 'arrivato', s: r1(I.s), v: 0, m: D.fine }); }
    },
  },

  // ------------------------------------------------------------ cinque bracieri, tutti accesi insieme
  corsa: {
    sola: true,
    vicino: (w, p, D) => D.punti.some(([x, z]) => dist(p, postoIncontro(D, x, z)) <= D.tocco),
    apre(w, I) { I.fino = I.D.punti.map(() => 0); I.guardie = new Set(); },
    giro(w, I, t) {
      const D = I.D;
      I.fino.forEach((f, i) => { if (f && t >= f) { I.fino[i] = 0; w.dicono(I, { k: 'spegne', i }); } });
      for (const p of w.conChi(I)) if (!p.dead) D.punti.forEach(([x, z], i) => {
        const q = postoIncontro(D, x, z);
        if (I.fino[i] || dist(p, q) > D.tocco) return;
        I.fino[i] = t + D.dura;
        w.dicono(I, { k: 'accende', i, ms: D.dura, n: I.fino.filter(Boolean).length, chi: p.id });
        if (!I.guardie.has(i)) { I.guardie.add(i); w.nascono(I, [D.guardie], q, [6, 8], p); }
      });
      const accesi = I.fino.filter(Boolean).length;
      if (accesi === D.punti.length) {
        const giu = w.inginocchiano(I);
        for (const m of giu) for (const p of w.conChi(I)) m.debuffs.push({ id: 'ginocchio', src: p.id, vuln: D.piega, until: t + D.ginocchio });
        w.dicono(I, { k: 'strada', su: giu.map((m) => m.id), ms: D.ginocchio });
        return w.chiudiIncontro(I, true, '');
      }
      if (!accesi) w.chiudiIncontro(I, false, 'La strada è tornata buia. Il primo si spegne in fretta: gli altri vanno presi di corsa.');
    },
  },

  // ------------------------------------------------------------ le orme all'indietro
  orme: {
    sola: true,
    vicino: (w, p, D) => dist(p, postoIncontro(D)) <= D.arriva,
    apre(w, I) { I.k = 1; w.dicono(I, { k: 'orma', n: 1, m: '' }); },
    posto: (I) => postoIncontro(I.D, ...I.D.strada[Math.min(I.k, I.D.strada.length - 1)]),
    giro(w, I) {
      const D = I.D;
      if (I.preda) return I.preda.hp <= 0 ? w.chiudiIncontro(I, true, '') : undefined;
      const p = w.conChi(I).find((q) => !q.dead && dist(q, postoIncontro(D, ...D.strada[I.k])) <= D.arriva);
      if (!p) return;
      I.k++;
      if (I.k < D.strada.length) { w.indicano(I); return w.dicono(I, { k: 'orma', n: I.k, m: D.sussurri[I.k - 1] || '' }); }
      // in fondo non c'è nessuno: è dietro
      const x = p.x - Math.sin(p.r) * D.dietro, z = p.z - Math.cos(p.r) * D.dietro;
      I.preda = w.nasce(I, D.preda, x, z, '', p);
      I.preda.r = p.r; I.preda.stunUntil = NOW() + 1100;
      w.dicono(I, { k: 'dietro', d: I.preda.id, x: r1(x), z: r1(z) });
    },
  },

  // ------------------------------------------------------------ uno contro uno
  duello: {
    apre(w, I, t) {
      const D = I.D, q = postoIncontro(D, ...D.dove), m = I.m = w.nasce(I, D.chi, q.x, q.z, '', I.p);
      m.r = Math.atan2(I.p.x - q.x, I.p.z - q.z); m.duello = I.p.id; m.stunUntil = I.inchino = t + D.inchino;
      w.dicono(I, { k: 'inchino', d: m.id, ms: D.inchino });
    },
    giro(w, I, t) {
      const D = I.D, m = I.m, p = I.p;
      if (m.hp <= 0) return w.chiudiIncontro(I, true, '');
      if (I.inchino && (m.hp < m.maxHp || t >= I.inchino)) {
        const offeso = t < I.inchino;
        I.inchino = 0; m.stunUntil = 0; m.aggro.set(p.id, 1); m.target = p.id;
        if (offeso) { m.atk = Math.round(m.atk * D.offesa); w.dicono(I, { k: 'offeso', d: m.id, m: 'Lo hai colpito mentre si inchinava. Non te la farà passare.' }); }
        else { w.addBuff(p, 'onore_duello'); w.dicono(I, { k: 'comincia', d: m.id, m: 'Hai aspettato. Se ne ricorda, e combatte pulito.' }); }
      }
      if (dist(p, postoIncontro(D)) > D.campo) w.chiudiIncontro(I, false, 'Il Secondo rinfodera la spada e torna a guardare il trono.');
    },
  },

  // ------------------------------------------------------------ la fiamma da portare
  fiamma: {
    apre(w, I) { Object.assign(I, { vita: 100, sosta: 0 }); I.p.fiamma = I; if (I.p.mounted) w.onMount(I.p); w.dicono(I, { k: 'fiamma', v: 100, chi: I.p.id, presa: 1 }); },
    posto: (I) => I.p,
    giro(w, I, t) {
      const D = I.D, p = I.p, z0 = MAPPE[D.mappa].cz, S = D.soste[I.sosta];
      if (I.arrivata) return t >= I.arrivata ? w.chiudiIncontro(I, true, '') : undefined;
      if (I.vita <= 0) return w.chiudiIncontro(I, false, 'La fiamma si è spenta. A riva ce n\'è sempre un\'altra.');
      if (S && p.z - z0 >= S.z) { I.sosta++; w.nascono(I, S.mob, p, [10, 13]); }
      if (dist(p, postoIncontro(D, ...D.fine)) > D.arriva) return;
      // arrivata: la fiamma sale fin dentro la chioma, e finché sale nessuno combatte. Chi inseguiva si inginocchia, e poi se ne torna da dove è venuto.
      const giu = w.inginocchiano(I);
      for (const m of giu) { m.aggro.clear(); m.target = null; m.state = 'return'; }
      I.arrivata = t + D.sale; p.fiamma = null;
      w.dicono(I, { k: 'albero', chi: p.id, su: giu.map((m) => m.id), ms: D.ginocchio });
    },
    morte(w, I) { I.vita = Math.min(100, I.vita + I.D.ridà); w.dicono(I, { k: 'fiamma', v: Math.round(I.vita), chi: I.p.id }); },
  },

  // ------------------------------------------------------------ un filo per dito
  fili: {
    apre(w, I, t) { Object.assign(I, { g: I.fatto, persi: 0, pausa: t + 1600, dita: Array.from({ length: I.D.dita }, () => 0) }); w.dicono(I, { k: 'mano', g: I.g, persi: 0 }); },
    giro(w, I, t) {
      const D = I.D, q = postoIncontro(D), tirano = w.vivi(I).filter((m) => m.inc.fa === 'tira');
      if (I.scade) {
        if (tirano.length && t < I.scade) return;
        if (tirano.length) {          // il tempo è finito: quei diti cedono, e chi tirava se ne va col filo
          I.persi += tirano.length;
          w.dicono(I, { k: 'cede', su: tirano.map((m) => m.inc.dito), persi: I.persi });
          for (const m of tirano) w.remove(m);
          if (I.persi >= D.cede) return w.chiudiIncontro(I, false, 'La mano si è aperta. Le dita si richiudono piano: riprova quando sono di nuovo strette.');
        }
        I.scade = 0; I.g++; I.pausa = t + D.respiro;
        w.avanzaIncontro(I, I.g);
        if (I.g >= D.giri.length) return w.chiudiIncontro(I, true, '');
      }
      if (t < I.pausa) return;
      const G = D.giri[I.g], fili = [];
      const libere = I.dita.map((_, i) => i).sort(() => Math.random() - 0.5);
      for (let i = 0; i < G.tira; i++) {
        const a = D.raggi[libere[i]] + (Math.random() - 0.5) * 0.2, m = w.nasce(I, D.tira, q.x + Math.sin(a) * D.da, q.z + Math.cos(a) * D.da, 'tira');
        m.inc.dito = libere[i]; m.r = a;
        fili.push([m.id, libere[i]]);
      }
      I.scade = t + D.tempo;
      w.dicono(I, { k: 'fili', su: fili, ms: D.tempo, g: I.g, persi: I.persi });
      w.nascono(I, G.mob, q, [7, 11]);
    },
    morte(w, I, m) { if (m.inc.fa === 'tira') w.dicono(I, { k: 'spezza', d: m.id, dito: m.inc.dito }); },
  },
};

// `/incontro quasi`: ognuno al suo ultimo passo.
const la = (w, I, p, x, z) => { const q = postoIncontro(I.D, x, z); w.teleport(p, q.x, q.z); };
const QUASI = {
  richiami(w, I, p, t) { I.g = I.D.veri.length - 1; w.avanzaIncontro(I, I.g); I.chiamano = null; I.pausa = t + 700; la(w, I, p, I.D.x + 1.5, I.D.z - 3); w.dicono(I, { k: 'lanterna', g: I.g }); },
  conta(w, I, p, t) { if (I.m) { I.mobs.delete(I.m); w.remove(I.m); I.m = null; } I.vita = 0.25; I.posti = null; I.pausa = t + 900; la(w, I, p, I.D.x, I.D.z); },
  eco(w, I, p, t) { I.k = I.D.strada.length - 1; w.avanzaIncontro(I, I.k); TIPI.eco.anello(w, I, t + 900); const [x, z] = I.D.strada[I.k]; la(w, I, p, x, z); },
  veglia(w, I, p, t) { I.onda = I.D.ondate.length - 1; w.avanzaIncontro(I, I.onda); I.arriva = false; I.pausa = t + 800; },
  fila(w, I, p) { if (I.vero === undefined) return; const q = postoFila(I.D, I.vero); w.teleport(p, q.x - Math.sin(I.D.giro) * 3.4, q.z - Math.cos(I.D.giro) * 3.4); },          // davanti a lui, dalla parte da cui la fila si guarda
  cammino(w, I, p) { I.s = I.lungo - 12; I.sosta = I.D.soste.length; I.detto = I.D.dice.length - 1; const q = puntoStrada(I.D.strada, I.s); la(w, I, p, q.x - Math.sin(q.r) * 2, q.z - Math.cos(q.r) * 2); },
  corsa(w, I, p, t) { I.fino = I.fino.map((f, i, F) => (i < F.length - 1 ? t + I.D.dura : 0)); I.fino.forEach((f, i) => { I.guardie.add(i); if (f) w.dicono(I, { k: 'accende', i, ms: I.D.dura, n: i + 1, chi: p.id }); });
    const [x, z] = I.D.punti[I.fino.length - 1]; la(w, I, p, x, z - 9); },
  orme(w, I, p) { const S = I.D.strada, [x, z] = S[S.length - 1], [a, b] = S[S.length - 2], l = Math.hypot(x - a, z - b); if (I.preda) return; I.k = S.length - 1; la(w, I, p, x + (a - x) / l * 7, z + (b - z) / l * 7); },
  duello(w, I) { I.m.hp = Math.round(I.m.maxHp * 0.21); w.touch(I.m); },
  fiamma(w, I, p) { I.sosta = I.D.soste.length; la(w, I, p, I.D.fine[0], I.D.fine[1] - 14); },
  fili(w, I, p, t) { I.g = I.D.giri.length - 1; w.avanzaIncontro(I, I.g); I.scade = 0; I.pausa = t + 800; },
};

// `/incontro giusto` e `/incontro sbagliato [metri]`: dove sta quello che si dovrebbe scegliere, o uno degli altri. Coi metri ci si ferma prima, a sud, per guardarlo.
const SCEGLI = {
  richiami: (I, bene) => I.chiamano && I.chiamano.find((c) => !c.via && !!c.vero === bene),
  conta: (I, bene) => (bene ? I.posti && postoCespo(I.D, I.posti[3]) : postoIncontro(I.D)),
  eco: (I, bene) => postoCanna(I.D, I.k, bene ? I.vero : [0, 1, 2, 3, 4].find((i) => i !== I.vero && !I.rotte.has(i)) ?? I.vero),
  fila: (I, bene) => (I.vero === undefined ? null : postoFila(I.D, bene ? I.vero : (I.vero + 2) % I.D.quanti)),
};

const metodi = {
  // Dove comincia, per chi non l'ha ancora cominciato: di solito al suo posto; la voce fra le canne, dal giro a cui si era arrivati.
  doveComincia(p, id) { const D = this.datiIncontro(id), T = TIPI[D.tipo], ap = this.incontroAperto(p, id); return T.dove ? T.dove(D, ap ? ap.fatto : 0) : postoIncontro(D); },
  // Le parole delle scimmie: {io} è chi ascolta, {amico} uno che conosce davvero. Prima i compagni di gruppo, poi gli amici, poi la gente del villaggio.
  nomina(p, testo) {
    if (!testo.includes('{')) return testo;
    const g = p.party ? this.parties.get(p.party) : null, c = g ? g.members.map((id) => this.ents.get(id)).filter((q) => q && q !== p).map((q) => q.name) : [];
    const l = c.length ? c : (this.amiciDi ? this.amiciDi(p) : []), chi = l.length ? l : ['Dama Lin', 'Fabbro Gao', 'Mastro Bo'];
    return testo.replaceAll('{io}', p.name).replaceAll('{amico}', chi[caso(chi.length)]);
  },
  // La missione di quell'incontro, se è aperta e non ancora fatta: { a, i (quale obiettivo), n, fatto }.
  incontroAperto(p, id) {
    const D = INCONTRI[id], s = p.ch.mis, a = D && s && s.att && s.att[D.mis];
    if (!a) return null;
    const ob = MISSIONI[D.mis].ob, i = ob.findIndex((o) => o.tipo === 'incontro' && o.chi === id), n = i < 0 ? 0 : ob[i].n || 1;
    return i >= 0 && a.p[i] < n ? { a, i, n, fatto: a.p[i] } : null;
  },
  incontroDi(p, id) { for (const I of this.incontri.values()) if (I.id === id && (I.p === p || (p.party && p.party === I.p.party && dist(p, this.postoDi(I)) <= VICINO))) return I; return null; },
  // I suoi dati come valgono adesso: il Secondo si sposta quando sulla terrazza c'è il boss del mondo.
  datiIncontro(id) { const D = INCONTRI[id], A = D.altrove; return A && this.altrove && this.altrove[A.se] ? { ...D, ...A, spostato: 1 } : D; },
  postoDi(I) { const T = TIPI[I.D.tipo]; return T.posto && (I.D.tipo !== 'orme' || I.k) ? T.posto(I) : postoIncontro(I.D); },
  // Chi ne fa parte adesso: chi l'ha cominciato e i compagni di gruppo vicini.
  conChi(I) {
    const g = I.p.party ? this.parties.get(I.p.party) : null, q = this.postoDi(I);
    return (g ? g.members.map((id) => this.ents.get(id)) : [I.p]).filter((p) => p && p.online && (p === I.p || dist(p, q) <= VICINO));
  },
  dicono(I, m) { for (const p of this.conChi(I)) this.send(p, { t: 'incontro', id: I.id, di: I.p.id, ...m }); },
  // La freccia della missione punta dove si è adesso: il soldato che cammina, la prossima orma, l'albero.
  indicano(I) { for (const p of this.conChi(I)) if (this.incontroAperto(p, I.id)) this.mandaMissioni(p); },
  vivi: (I) => { const l = []; for (const m of I.mobs) if (m.hp > 0) l.push(m); else I.mobs.delete(m); return l; },

  apriIncontro(p, id) {
    const ap = this.incontroAperto(p, id), D = this.datiIncontro(id);
    if (!ap) return null;
    const I = { id, D, p, chiave: `${id}|${p.id}`, mobs: new Set(), fatto: ap.fatto, da: NOW(), giroAt: NOW(), soliAt: 0 };
    this.incontri.set(I.chiave, I);
    if (TIPI[D.tipo].apre) TIPI[D.tipo].apre(this, I, I.da);
    if (['orme', 'fiamma'].includes(D.tipo)) this.indicano(I);
    return I;
  },
  // Fa nascere `quali` ([tipo, quanti, che cosa fanno]) attorno a un punto, a `da` metri. Senza un compito vanno addosso a chi gioca.
  nascono(I, quali, q, da, su = null) {
    const m0 = MAPPE[I.D.mappa], primo = Math.random() * Math.PI * 2, quanti = quali.reduce((n, g) => n + g[1], 0);
    let k = 0;
    for (const [tipo, n, fa] of quali) for (let i = 0; i < n; i++, k++) {
      let x = q.x, z = q.z;
      for (let prova = 0; prova < 8; prova++) {
        const a = primo + (k + (prova ? Math.random() * quanti : 0)) / quanti * Math.PI * 2, d = da[0] + Math.random() * (da[1] - da[0]);
        x = q.x + Math.sin(a) * d; z = q.z + Math.cos(a) * d;
        if (Math.hypot(x - m0.cx, z - m0.cz) < m0.raggio - 6 && !occupatoMappa(I.D.mappa, x - m0.cx, z - m0.cz, 0.8)) break;
      }
      this.nasce(I, tipo, x, z, fa || '', su);
    }
  },
  nasce(I, tipo, x, z, fa = '', su = null) {
    const m = this.spawnMob(tipo, x, z, null, true), [vita, atk] = I.D.duri || [1, 1], quanti = this.conChi(I).length;
    m.inc = { I, fa };
    // più duri di quelli della zona, e ancora di più se si è in tanti
    m.maxHp = m.hp = Math.round(m.maxHp * (m.d.mecc ? 1 : vita) * (fa === 'tira' ? I.D.tiraVita || 1 : 1) * (1 + 0.55 * (quanti - 1)));
    if (!m.d.mecc) m.atk = Math.round(m.atk * atk);
    if (!fa) { const p = su || this.conChi(I).filter((q) => !q.dead).sort((a, b) => dist(a, m) - dist(b, m))[0] || I.p; m.aggro.set(p.id, 1); m.target = p.id; }
    I.mobs.add(m);
    return m;
  },
  avanzaIncontro(I, quanto) {
    for (const p of this.conChi(I)) {
      const ap = this.incontroAperto(p, I.id);
      if (ap && quanto > ap.fatto) { this.segnaObiettivo(p, I.D.mis, ap.i, Math.min(quanto, ap.n)); this.mandaMissioni(p); p.misDirty = false; }
    }
  },
  chiudiIncontro(I, bene, perche) {
    if (!this.incontri.delete(I.chiave)) return;
    if (I.p.fiamma === I) I.p.fiamma = null;
    this.dicono(I, { k: 'fine', ok: bene ? 1 : 0, m: perche || '' });
    if (bene) this.avanzaIncontro(I, 1e9);
    else { for (const m of this.vivi(I)) this.remove(m); if (['cammino', 'orme', 'fiamma', 'eco'].includes(I.D.tipo)) this.indicano(I); }
  },

  // Il tasto {interagisci} accanto a una cosa di un incontro (client: godot/script/incontri.gd).
  onIncontro(p, msg) {
    const id = String(msg.id || ''), D = Object.hasOwn(INCONTRI, id) ? this.datiIncontro(id) : null;
    if (!D || p.dead || p.inst || !this.incontroAperto(p, id)) return;
    const T = TIPI[D.tipo], I = this.incontroDi(p, id);
    if (msg.a === 'vedo') { if (T.vedo && dist(p, postoIncontro(D)) <= VICINO) { const J = I || this.apriIncontro(p, id); if (J) T.vedo(this, J); } return; }
    if (msg.a !== 'tocca') return;
    if (T.tocca) { if (I) T.tocca(this, I, p, msg.i | 0); return; }
    if (I || T.sola || dist(p, doveSiTocca(D)) > (D.portata || PORTATA)) return;
    this.apriIncontro(p, id);
  },

  tickIncontri(t) {
    if (t < (this._incAt || 0)) return;
    this._incAt = t + 100;
    if (t >= (this._altroveAt || 0)) {          // una volta al secondo: c'è un boss del mondo dove dovrebbe esserci un incontro?
      this._altroveAt = t + 1000;
      const prima = JSON.stringify(this.altrove || {}), ora = {};
      for (const id in INCONTRI) { const A = INCONTRI[id].altrove; if (A) for (const e of this.ents.values()) if (e.type === A.se && e.hp > 0) ora[A.se] = 1; }
      this.altrove = ora;
      if (JSON.stringify(ora) !== prima) for (const p of this.players) for (const id in INCONTRI) if (INCONTRI[id].altrove && this.incontroAperto(p, id)) this.mandaMissioni(p);
    }
    for (const p of this.players) {          // quelli che partono da soli, passandoci
      if (p.dead || p.inst || !p.ch.mis || !p.ch.mis.att) continue;
      for (const mis in p.ch.mis.att) {
        const id = DI_MISSIONE[mis], T = id && TIPI[INCONTRI[id].tipo];
        if (T && T.sola && this.incontroAperto(p, id) && !this.incontroDi(p, id) && T.vicino(this, p, INCONTRI[id])) this.apriIncontro(p, id);
      }
    }
    for (const I of [...this.incontri.values()]) {
      const dt = Math.min(0.5, (t - I.giroAt) / 1000), tutti = this.conChi(I), q = this.postoDi(I);
      I.giroAt = t;
      const solo = ['duello', 'fiamma'].includes(I.D.tipo), c_e = (p) => p.online && !p.dead && !p.inst;
      if (!this.incontroAperto(I.p, I.id) && !I.trovato && !I.arrivato) { this.chiudiIncontro(I, false, ''); continue; }          // missione lasciata, o già fatta
      if (solo ? !c_e(I.p) : !tutti.some(c_e)) { this.chiudiIncontro(I, false, I.D.tipo === 'fiamma' ? 'La fiamma si è spenta con te.' : ''); continue; }
      if (tutti.some((p) => c_e(p) && dist(p, q) <= VICINO)) I.soliAt = 0; else if (!I.soliAt) I.soliAt = t; else if (t - I.soliAt > LONTANI_MS && I.D.tipo !== 'cammino') { this.chiudiIncontro(I, false, ''); continue; }
      TIPI[I.D.tipo].giro(this, I, t, dt);
    }
  },
  // Da updateMob: true = questo mostro lo muove l'incontro. Chi soffia va dritto al fuoco finché qualcuno non lo colpisce; chi tira un filo non fa altro.
  guidaIncontro(m, dt, t) {
    const { I, fa } = m.inc;
    if (!fa || !this.incontri.has(I.chiave)) return false;
    if (fa === 'tira') { m.lastActive = t; return true; }
    if (m.aggro.size) return false;
    const q = postoIncontro(I.D);
    this.moveToward(m, q.x, q.z, m.d.speed * 0.85 * (m.slowUntil > t ? 0.5 : 1) * dt, I.D.soffioM - 0.8);
    m.lastActive = t;
    return true;
  },
  // Da mobDie.
  incontroMorte(m) { const c = m.inc; if (!c || !this.incontri.has(c.I.chiave)) return; const T = TIPI[c.I.D.tipo]; if (T.morte) T.morte(this, c.I, m); },
  // Chi sta combattendo con loro abbassa le armi: `ginocchio` millesimi in ginocchio. I boss no. Anche chi insegue senza essere mai stato colpito: quello ha solo il bersaglio, in `aggro` non c'è.
  inginocchiano(I) {
    const giu = new Set();
    for (const p of this.conChi(I)) for (const m of this.hostilesAround(p, p.x, p.z, 60)) if (m.kind === 'mob' && !m.d.boss && !m.d.stone && (m.target === p.id || m.aggro.has(p.id))) giu.add(m);
    for (const m of giu) this.stun(m, I.D.ginocchio / 1000);
    return [...giu];
  },
  // Da hit: chi porta la fiamma ha preso un colpo.
  fiammaColpita(p) { const I = p.fiamma, t = NOW(); if (t < (I.colpoAt || 0)) return; I.colpoAt = t + I.D.ogni; I.vita -= I.D.colpo; this.dicono(I, { k: 'fiamma', v: Math.max(0, Math.round(I.vita)), chi: p.id, giu: 1 }); },
  incontriEsce(p) { for (const I of [...this.incontri.values()]) if (I.p === p) this.chiudiIncontro(I, false, ''); },

  // /incontro id · /incontro vinci      (Game Master) la missione aperta, davanti al posto
  comandoIncontro(p, a) {
    const id = String(a[0] || ''), D = Object.hasOwn(INCONTRI, id) ? this.datiIncontro(id) : null;
    if (id === 'vinci') { for (const I of [...this.incontri.values()]) if (this.conChi(I).includes(p)) { const resta = this.vivi(I); this.chiudiIncontro(I, true, ''); for (const m of resta) this.remove(m); } return; }
    if (id === 'quasi') {          // a un passo dalla fine, per vedere come finisce
      const I = [...this.incontri.values()].find((q) => this.conChi(q).includes(p));
      if (!I) return this.sys(p, 'Prima va cominciato: /incontro e il nome, e poi il tasto che lo apre.');
      for (const m of this.vivi(I)) if (m !== I.m && m !== I.preda) this.remove(m);
      return QUASI[I.D.tipo](this, I, p, NOW());
    }
    if (id === 'giusto' || id === 'sbagliato') {
      const I = [...this.incontri.values()].find((q) => this.conChi(q).includes(p)), q = I && SCEGLI[I.D.tipo] && SCEGLI[I.D.tipo](I, id === 'giusto');
      return q ? this.teleport(p, q.x, q.z - (+a[1] || 0)) : this.sys(p, 'Qui adesso non c\'è niente da scegliere.');
    }
    if (!D) return this.sys(p, `Uso: /incontro ${Object.keys(INCONTRI).join(' | ')} | quasi | giusto | sbagliato | vinci`);
    this.incontriEsce(p);
    const liv = CATENA.find((m) => m.id === D.mis).liv;
    if (p.lvl < liv) this.command(p, `/level ${liv}`);
    this.command(p, `/missione ${D.mis}`);
    const varco = (D.giro || 0) + Math.PI * 0.75;          // fra un cespo e l'altro
    const q = postoIncontro(D, ...(D.tipo === 'corsa' || D.tipo === 'orme' ? [D.x, D.z - (D.tipo === 'corsa' ? 54 : 12)] : D.tipo === 'conta' ? [D.x + Math.sin(varco) * 11, D.z + Math.cos(varco) * 11] : [D.x, D.z - (D.tipo === 'eco' ? 13 : 7)]));
    this.command(p, `/tp ${Math.round(q.x)} ${Math.round(q.z)}`);
  },
};
const DI_MISSIONE = Object.fromEntries(Object.entries(INCONTRI).map(([id, D]) => [D.mis, id]));

export function installaIncontri(World) { Object.assign(World.prototype, metodi); }

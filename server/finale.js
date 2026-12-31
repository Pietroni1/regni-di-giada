// Il finale della storia (note/finale.md): le mosse di Tegata, la domanda che fa quando sta per cadere, la campana del villaggio. Metodi aggiunti a World (installaFinale in fondo a
// server/world.js). Lo scontro è un'incursione come le altre (server/incursioni.js, che chiama da qui `apriDomanda`, `tickDomanda` e `voceTegata`); dati in shared/incursioni.js e shared/finale.js.
//
//  · Tegata non cade: a un punto vita si ferma (`nonCade`) e chiede «Chi risponde?». Risponde chi è arrivato a quel punto della storia, una volta sola per personaggio (`ch.mis.risposta`);
//    gli altri guardano. Chi tace acconsente. Quando hanno risposto tutti lo scontro è vinto e ognuno vede il suo finale (client: godot/script/finale.gd);
//  · nella quarta fase la parola è sua: quello che si scrive in chat lo dice lui, e ogni tanto ripete le cose dette prima (`p.dette`, solo in memoria);
//  · la campana la suona chi ha risposto, una volta al giorno. Chi l'ha suonata per ultimo sta in `db.data.campane`.
import { CATENA } from '../shared/missioni.js';
import { IMPRONTE, FIRMA_RE } from '../shared/incursioni.js';
import { FINALE, CAMPANA } from '../shared/finale.js';
import { TITOLI } from '../shared/data.js';
import { KINGDOMS } from '../shared/world.js';
import { campanaDi } from './missioni.js';

const NOW = () => Date.now();
const r1 = (v) => Math.round(v * 10) / 10, r2 = (v) => Math.round(v * 100) / 100;
const caso = (a, b) => a + Math.random() * (b - a);
const scegli = (l) => l[Math.floor(Math.random() * l.length)];
const stretto = (v, a, b) => Math.max(a, Math.min(b, v));
const ORLO = 21;                                        // il foglio è un quadrato di quarantadue metri
const ALTO = { x: 0, z: 26 };                           // dove sta il gigante
const FOGLIO = CATENA.findIndex((m) => m.id === 'n10');  // da questa missione in poi la domanda è per chi gioca
const RISPOSTE = { no: 'ha_detto_no', si: 'garante' };

const metodi = {
  // ------------------------------------------------------------ le mosse
  // La mano cala dove stanno, e il segno resta sul foglio finché non arriva l'incasso.
  m_impronte(inst) {
    const inc = inst.inc, ondate = inc.fase >= 3 ? 3 : 2, ms = 2200, ogni = 1500;
    for (let k = 0; k < ondate; k++) this.fraInc(inst, k * ogni, () => {
      for (const q of this.miraInc(inst, inc.sc.mira + (inc.n > 1 ? 1 : 0))) this.improntaInc(inst, q.x - inst.ox, q.z - inst.oz, ms);
    });
    return (ondate - 1) * ogni + ms + 200;
  },
  improntaInc(inst, x, z, ms) {
    const inc = inst.inc, f = { f: 'mano', x: r1(stretto(x, -ORLO + 2, ORLO - 2)), z: r1(stretto(z, -ORLO + 2, ORLO - 2)), r: IMPRONTE.r, a: r2(caso(0, Math.PI * 2)), s: Math.random() < 0.5 ? 1 : -1 };
    this.dici(inst, 'gesto', { g: 'palmo', ms, a: [[f.x, f.z, f.a, f.s]] });
    this.zonaInc(inst, f, ms, 0.46, { sk: 'impronta', dopo: () => {
      const id = ++inc.zid;
      inc.impronte.push({ ...f, id });
      this.dici(inst, 'impronta', { id, x: f.x, z: f.z, r: f.r, a: f.a, s: f.s });
      if (inc.impronte.length > IMPRONTE.max) this.dici(inst, 'asciuga', { ids: inc.impronte.splice(0, inc.impronte.length - IMPRONTE.max).map((q) => q.id) });
    } });
  },
  // Tutte le impronte rimaste ricolpiscono insieme, e poi si asciugano.
  m_incasso(inst) {
    const inc = inst.inc, tutte = inc.impronte.splice(0), ms = 2700;
    if (!tutte.length) return 0;
    this.instBroadcast(inst, { t: 'notice', m: 'L\'incasso: le impronte si riprendono il posto!' });
    this.dici(inst, 'incasso', { ms, ids: tutte.map((q) => q.id) });
    for (const { id, ...f } of tutte) this.zonaInc(inst, f, ms, 0.42, { sk: 'incasso' });
    return ms + 400;
  },
  // Una corsia da un capo all'altro del foglio, poi le due accanto: si esce, e si rientra dove ha appena colpito.
  m_fendente(inst) {
    const inc = inst.inc, w = 4.3, ms = 2300, corsia = (x) => ({ f: 'striscia', x, z: 0, l: ORLO, w, a: 0 });
    const cala = (fra) => this.fraInc(inst, fra, () => {
      const q = scegli(this.viviInc(inst));
      if (!q) return;
      const x = r1(stretto(q.x - inst.ox, -16.6, 16.6));
      this.dici(inst, 'gesto', { g: 'fendente', ms, d: x });
      this.zonaInc(inst, corsia(x), ms, 0.55, { sk: 'fendente_tuo' });
      this.fraInc(inst, 1300, () => { for (const s of [-1, 1]) if (Math.abs(x + s * w * 2) < ORLO + 1) this.zonaInc(inst, corsia(x + s * w * 2), 2000, 0.40, { sk: 'fendente_tuo' }); });
    });
    cala(0);
    if (inc.fase < 3) return 3600;
    cala(2900);
    return 6400;
  },
  // Un giro largo dell'arma: prima chi sta lontano, poi chi sta vicino, o al contrario.
  m_falciata(inst) {
    const inc = inst.inc, R = 19, forme = [{ f: 'anello', ...ALTO, da: R, r: 70 }, { f: 'cerchio', ...ALTO, r: R }], via = Math.random() < 0.6 ? 0 : 1, volte = inc.fase >= 3 ? 3 : 2;
    for (let k = 0; k < volte; k++) this.fraInc(inst, k * 1700, () => {
      const lontano = (via + k) % 2 === 0, ms = k ? 2300 : 2600;
      this.dici(inst, 'gesto', { g: 'falciata', ms, v: lontano ? 1 : 0 });
      this.zonaInc(inst, forme[lontano ? 0 : 1], ms, 0.50, { sk: 'falciata_tua' });
    });
    return volte === 3 ? 5900 : 4200;
  },
  // Sigilli di pietra grandi come case, a scacchiera.
  m_timbri(inst) {
    const inc = inst.inc, ms = 2300, ogni = 1700, volte = inc.fase >= 2 ? 3 : 2, via = Math.random() < 0.5 ? 0 : 1;
    for (let k = 0; k < volte; k++) this.fraInc(inst, k * ogni, () => {
      const posti = [];
      for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) if ((i + j) % 2 === (via + k) % 2) posti.push([-14 + i * 14, -14 + j * 14]);
      this.dici(inst, 'gesto', { g: 'timbri', ms, a: posti });
      for (const [x, z] of posti) this.zonaInc(inst, { f: 'striscia', x, z, l: 7, w: 7, a: 0 }, ms, 0.50, { sk: 'timbro' });
    });
    return ms + (volte - 1) * ogni + 200;
  },
  // Una pagina si alza dalla piega in mezzo al foglio e si chiude su una metà, poi un'altra sull'altra metà.
  m_piega(inst) {
    const inc = inst.inc, lungo = inc.fase >= 2 && Math.random() < 0.5, lato = Math.random() < 0.5 ? 1 : -1;
    const meta = (s) => (lungo ? { f: 'striscia', x: 0, z: s * ORLO / 2, l: ORLO / 2, w: ORLO, a: 0 } : { f: 'striscia', x: s * ORLO / 2, z: 0, l: ORLO, w: ORLO / 2, a: 0 });
    const volta = (s, ms) => { this.dici(inst, 'gesto', { g: 'pagina', ms, v: lungo ? 1 : 0, d: s }); this.zonaInc(inst, meta(s), ms, 0.62, { sk: 'pagina' }); };
    volta(lato, 3000);
    this.fraInc(inst, 2500, () => volta(-lato, 2700));
    return 5400;
  },
  // Mani d'inchiostro che escono dagli orli e vengono a farsi dare una firma.
  m_firme(inst) {
    const inc = inst.inc, vive = [...inst.mobs].filter((id) => { const e = this.ents.get(id); return e && e.firma && e.hp > 0; }).length, n = Math.min(12 - vive, 3 + inc.n), da = caso(0, 6.28);
    for (let i = 0; i < n; i++) {
      const a = da + i / n * Math.PI * 2, x = stretto(Math.sin(a) * 27, -19.5, 19.5), z = stretto(Math.cos(a) * 27, -19.5, 17), s = this.servoInc(inst, 'esa_firma', x, z, 0.12), q = this.viviInc(inst).sort((u, v) => Math.hypot(u.x - s.x, u.z - s.z) - Math.hypot(v.x - s.x, v.z - s.z))[0];
      s.firma = 1;
      if (q) { s.target = q.id; s.aggro.set(q.id, 1); }
    }
    if (n > 0) this.instBroadcast(inst, { t: 'notice', m: 'Le firme camminano: fermatele!' });
    return 1800;
  },
  // La Suprema di chi guarda, fatta da un gigante: si salva solo chi sta sulla firma del re.
  m_suprema(inst) {
    const ms = inst.inc.fase >= 3 ? 4700 : 5500;
    this.dici(inst, 'gesto', { g: 'suprema', ms });
    this.zonaInc(inst, { f: 'salvo', x: 0, z: 0, punti: [[FIRMA_RE.x, FIRMA_RE.z, FIRMA_RE.r]] }, ms, 0.95, { sk: 'suprema_tua' });
    this.instBroadcast(inst, { t: 'notice', m: 'La tua Suprema! Sulla firma del re!' });
    return ms + 600;
  },

  // ------------------------------------------------------------ la parola
  // Quello che si è detto in chat, davanti a tutti: Tegata lo ripete. Resta in memoria finché si gioca, non si salva.
  ricordaDetto(p, msg) {
    if (msg.length < 3 || msg.length > 70 || msg.includes('[[')) return;
    p.dette = [...(p.dette || []).filter((x) => x !== msg), msg].slice(-6);
  },
  // Dentro lo scontro con Tegata la chat vale altro: la risposta si può scrivere, e nella quarta fase la parola è sua. Vero = il messaggio è finito qui.
  chatTegata(p, msg) {
    const inst = this.instances.get(p.inst), inc = inst && inst.inc;
    if (!inc || inc.id !== 'tegata' || inst.done) return false;
    if (inc.stato === 'domanda') {
      const v = { no: 'no', si: 'si', 'sì': 'si' }[msg.toLowerCase().replace(/[\s.,!?…]+$/, '')];
      if (v) this.rispondiTegata(p, v);
      return false;                                                       // e si legge anche in chat, come sempre
    }
    if (inc.stato !== 'lotta' || inc.fase < 3 || '!@%'.includes(msg[0])) return false;
    this.dici(inst, 'voce', { s: p.id, n: p.name, m: msg.replace(/^#\s*/, '').slice(0, 90) });
    return true;
  },
  // Ogni tanto dice una cosa di qualcuno dei presenti (o, se non hanno mai detto niente, una di quelle che dicono tutti).
  voceTegata(inst, t) {
    const inc = inst.inc;
    if (inc.fase < 3 || t < (inc.voceAt || 0)) return;
    inc.voceAt = t + 8500 + Math.random() * 3500;
    const q = scegli(this.viviInc(inst));
    if (!q) return;
    const sue = (q.dette && q.dette.length ? q.dette : FINALE.sue).filter((x) => x !== inc.ultimaVoce);
    if (sue.length) this.dici(inst, 'voce', { s: q.id, n: q.name, m: inc.ultimaVoce = scegli(sue) });
  },

  // ------------------------------------------------------------ la domanda
  /** '' = non è ancora a quel punto della storia; 'si' | 'no' = ha già risposto; 'ora' = la domanda è per lui. */
  puoRispondere(q) {
    const s = q.ch.mis;
    if (!s) return '';
    return s.risposta || (s.cat >= FOGLIO ? 'ora' : '');
  },
  apriDomanda(inst) {
    const inc = inst.inc, t = NOW();
    inc.stato = 'domanda';
    for (const q of this.instMembers(inst)) if (q.dead) this.riscatta(inst, q.id, q.x, q.z, 0.6);
    this.pulisciIncursione(inst);
    inc.m.target = null; inc.m.dots = []; inc.m.debuffs = [];
    const membri = this.instMembers(inst), chi = membri.filter((q) => this.puoRispondere(q));
    inc.domanda = { fino: t + (chi.length ? FINALE.domanda.ms : 7000), r: new Map(), chiude: 0 };
    for (const q of membri) this.send(q, { t: 'inc', k: 'domanda', ms: inc.domanda.fino - t, puo: this.puoRispondere(q) });
    if (!chi.length) this.instBroadcast(inst, { t: 'notice', m: FINALE.senzaVoce });
    this.sendTrialState(inst);
  },
  rispondiTegata(p, v, tace = 0) {
    const inst = this.instances.get(p.inst), inc = inst && inst.inc, D = inc && inc.stato === 'domanda' ? inc.domanda : null;
    if (!D || D.r.has(p.id) || !Object.hasOwn(RISPOSTE, String(v))) return;
    const puo = this.puoRispondere(p);
    if (!puo) return;
    const gia = puo !== 'ora';
    if (gia) v = puo; else this.segnaRisposta(p, v);
    D.r.set(p.id, v);
    this.dici(inst, 'risposta', { s: p.id, n: p.name, v, tace, gia: gia ? 1 : 0 });
  },
  // La parola data non torna indietro: resta nel personaggio, col suo titolo.
  segnaRisposta(p, v) {
    p.ch.mis.risposta = v;
    this.daiTitolo(p, RISPOSTE[v]);
    p.selfDirty = true;
    this.controllaMissioni(p); this.mandaMissioni(p);
    if (this.salvaPresto) this.salvaPresto();
  },
  daiTitolo(p, titolo) {
    if (this.titoliDi(p.ch).includes(titolo)) return;
    p.ch.titoli = [...(p.ch.titoli || []), titolo];
    this.sys(p, `Nuovo titolo: «${TITOLI[titolo].nome}». Sceglilo dalla finestra delle Imprese ({imprese}).`);
  },
  tickDomanda(inst, t) {
    const inc = inst.inc, D = inc.domanda, chi = this.instMembers(inst).filter((q) => this.puoRispondere(q)), mancano = chi.filter((q) => !D.r.has(q.id));
    if (t >= D.fino) for (const q of mancano) this.rispondiTegata(q, 'si', 1);                    // chi tace acconsente
    else if (mancano.length || !chi.length) return;
    if (!D.chiude) { D.chiude = t + 1400; return; }
    if (t < D.chiude) return;
    const m = inc.m, primo = this.instMembers(inst)[0];
    inc.stato = 'finita'; m.nonCade = false; m.riduzione = 0;
    if (primo) this.applyDamage(m, m.hp + 1, primo);
  },
  // La risposta di ognuno, per il finale che vede (vinciIncursione).
  finaliTegata(inst) { return Object.fromEntries([...(inst.inc.domanda ? inst.inc.domanda.r : new Map())]); },

  // /risposta no | si | annulla [nome]     (Game Master) quello che si è detto a Tegata, per provare che cosa cambia. Col nome vale per un altro che è in linea:
  // la risposta non torna indietro, e chi tace acconsente, quindi a chi è rimasto zitto perché gli è squillato il telefono può ridarla solo chi tiene il server.
  comandoRisposta(p, a) {
    const q = a[1] ? this.playerByName(a[1]) : p;
    if (!q) return this.sys(p, 'Giocatore non trovato: deve essere in linea.');
    const s = this.statoMissioni(q), di = q === p ? '' : ` (${q.name})`;
    if (a[0] === 'annulla') {
      delete s.risposta; q.ch.titoli = (q.ch.titoli || []).filter((x) => !Object.values(RISPOSTE).includes(x));
      if (Object.values(RISPOSTE).includes(q.ch.titolo)) { q.ch.titolo = null; q.vis++; this.touch(q); }
      q.selfDirty = true; this.controllaMissioni(q); this.mandaMissioni(q);
      if (q !== p) this.sys(q, 'La tua risposta a Tegata è stata tolta: il Foglio ti aspetta di nuovo.');
      return this.sys(p, `Tegata aspetta ancora una risposta${di}.`);
    }
    if (!Object.hasOwn(RISPOSTE, String(a[0]))) return this.sys(p, 'Uso: /risposta no | si | annulla [nome]');
    this.segnaRisposta(q, a[0]);
    return this.sys(p, `A Tegata ${q === p ? 'hai' : q.name + ' ha'} detto «${a[0] === 'no' ? 'No' : 'Sì'}».`);
  },

  // ------------------------------------------------------------ la campana del villaggio
  onCampana(p) {
    if (p.dead || p.inst) return;
    const kid = Object.keys(KINGDOMS).find((k) => { const c = campanaDi(k); return Math.hypot(p.x - c.x, p.z - c.z) <= CAMPANA.raggio; });
    if (!kid) return this.err(p, 'Non c\'è nessuna campana a portata di mano');
    const oggi = Math.floor(NOW() / 86400000), s = p.ch.mis;
    if (!s || !s.risposta) return this.send(p, { t: 'campana', k: 'muta', kid, m: CAMPANA.nonAncora });
    if (p.ch.campana === oggi) return this.send(p, { t: 'campana', k: 'muta', kid, m: CAMPANA.oggiNo });
    p.ch.campana = oggi;
    this.suonaCampana(p, kid);
  },
  suonaCampana(p, kid) {
    const c = campanaDi(kid), dove = KINGDOMS[kid].villageName || KINGDOMS[kid].name;
    this.db.data.campane = { n: p.name, t: NOW(), kid };
    let quanti = 0;
    for (const q of this.players) {
      this.send(q, { t: 'campana', k: 'suona', kid, x: r1(c.x), z: r1(c.z), n: p.name, io: q === p ? 1 : 0 });
      const cresce = q !== p && q.lvl <= CAMPANA.finoA && !q.dead;
      if (cresce) { this.mettiFavore(q, CAMPANA.buff); quanti++; }
      this.sys(q, `Suonano le campane: ${dove}. È ${p.name}${cresce ? ', e le suona per te: per mezz\'ora impari più in fretta.' : '. Qualcuno sta per arrivare.'}`);
    }
    if (quanti) { p.ch.onore = (p.ch.onore || 0) + CAMPANA.onore; this.sys(p, `Ti hanno sentito in ${quanti}. Onore +${CAMPANA.onore}.`); }
    p.selfDirty = true;
    this.missioniEvento(p, 'campana');
    if (this.salvaPresto) this.salvaPresto();
  },
  // Un personaggio appena nato: se oggi qualcuno ha suonato, l'ha fatto per lui.
  campaneEntra(p) {
    const C = this.db.data.campane;
    if (!C || NOW() - C.t > CAMPANA.ricorda || C.n === p.name) return;
    this.mettiFavore(p, CAMPANA.buff);
    this.sys(p, `Le campane, stanotte, le ha suonate ${C.n}. Per chi arrivava: cioè per te.`);
  },
};

export function installaFinale(World) {
  Object.assign(World.prototype, metodi);
}

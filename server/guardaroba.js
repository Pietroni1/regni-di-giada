// Il Guardaroba: l'aspetto scelto da chi gioca, separato dai numeri di quello che indossa. Metodi aggiunti a World (installaGuardaroba in fondo a server/world.js).
// Nomi, prezzi e regole stanno in shared/guardaroba.js; la nota in note/guardaroba.md.
//
//   ch.gua  = { ap, compl }     ap l'aspetto scelto (la forma è spiegata in shared/guardaroba.js) · compl i completi salvati: [{ n nome, ap } o null]
//   acc.guarda = [chiavi]       quello che l'account ha trovato: vale per tutti i suoi personaggi
//
// Messaggi al client: { t: 'gua', ap, compl, ho } quando si entra e quando cambia qualcosa · { t: 'gua_nuovo', k } le chiavi trovate adesso · nelle info di un giocatore `gr` (l'aspetto, o null).
// Dal client: { t: 'gua', a: 'metti', ap } · 'salva' { i, n } · 'indossa' { i } · 'scorda' { i } · 'sblocca' { k }.
import { pulisci, ha, voce, voci, dalLivello, daOggetto, dalTitolo, COLORI, AUREE, ARMI_DI, POSTI_COMPLETI, NOME_MAX } from '../shared/guardaroba.js';

const NOW = () => Date.now();
const vuoto = (ap) => !ap || !Object.keys(ap).length;
const pulitoNome = (n) => String(n || '').replace(/[\u0000-\u001f<>{}]/g, '').trim().slice(0, NOME_MAX);

const metodi = {
  guardaDi(p) { return this.guardaCh(p.ch); },
  // Chi si era tinto l'armatura prima che ci fosse il Guardaroba (ch.mest.tn) si ritrova il colore sui drappi.
  guardaCh(ch) {
    const G = ch.gua || (ch.gua = { ap: {}, compl: [] });
    if (ch.mest && ch.mest.tn) { G.ap.t = { dr: ch.mest.tn, ...(G.ap.t || {}) }; delete ch.mest.tn; }
    return G;
  },
  aspettoScelto(ch) { const ap = ch.gua && ch.gua.ap; return vuoto(ap) ? null : ap; },

  // ------------------------------------------------------------ quello che si è trovato
  guardaLista(p) {
    const acc = this.accountDi(p) || this.guardaDi(p);          // (senza account, i mondi di prova: sta nel personaggio)
    return Array.isArray(acc.guarda) ? acc.guarda : (acc.guarda = []);
  },
  guardaHo(p) { return new Set(this.guardaLista(p)); },
  // Le chiavi che un personaggio dà al suo account: il livello, quello che ha con sé, i titoli.
  chiaviDi(ch) {
    return [...dalLivello(ch.cls, ch.lvl), ...[...(ch.inv || []), ...Object.values(ch.equip || {})].filter(Boolean).flatMap((s) => daOggetto(s.id, ch.cls)), ...this.titoliDi(ch).flatMap(dalTitolo),
      ...(ch.mest && ch.mest.tn ? ['t:' + ch.mest.tn] : [])];
  },
  trova(p, chiavi, zitto = false) {
    const L = this.guardaLista(p), nuove = [...new Set(chiavi)].filter((k) => !L.includes(k) && voce(k) && !voce(k).libera);
    if (!nuove.length) return false;
    L.push(...nuove);
    if (!zitto) { this.mandaGuardaroba(p); this.send(p, { t: 'gua_nuovo', k: nuove }); }
    return true;
  },
  guardaEntra(p) {
    const acc = this.accountDi(p), suoi = acc ? this.db.charsOf(p.sess.user) : [p.ch];
    for (const ch of suoi) { this.trova(p, this.chiaviDi(ch), true); this.guardaCh(ch); }
    if (acc && Array.isArray(acc.deposito)) this.trova(p, acc.deposito.filter(Boolean).flatMap((s) => daOggetto(s.id, p.cls)), true);
    this.mandaGuardaroba(p);
  },
  mandaGuardaroba(p, apri = false) { const G = this.guardaDi(p); this.send(p, { t: 'gua', ap: G.ap, compl: G.compl, ho: this.guardaLista(p), ...(apri ? { apri: 1 } : {}) }); },
  // Ogni due secondi: qualcosa di nuovo in borsa, un livello, un titolo.
  tickGuardaroba(t) {
    if (t < (this.guardaAt || 0)) return;
    this.guardaAt = t + 2000;
    for (const p of this.players) this.trova(p, this.chiaviDi(p.ch));
  },

  // ------------------------------------------------------------ vestirsi
  mettiAspetto(p, x, forza = false) {
    const { ap, serve } = pulisci(x);
    if (!forza) {
      const ho = this.guardaHo(p), manca = serve.find((l) => !l.some((k) => ha(ho, k)));
      if (manca) { this.err(p, `Non ce l'hai ancora: ${voce(manca[0]).nome}. ${voce(manca[0]).come}.`); return false; }
    }
    this.guardaDi(p).ap = ap;
    p.vis++; this.touch(p); this.mandaGuardaroba(p); this.salvaPresto();
    return true;
  },
  onGuardaroba(p, m) {
    const G = this.guardaDi(p), i = m.i | 0, posto = Number.isInteger(m.i) && i >= 0 && i < POSTI_COMPLETI;
    if (m.a === 'salva') {
      if (!posto) return;
      while (G.compl.length < i) G.compl.push(null);
      G.compl[i] = { n: pulitoNome(m.n) || `Completo ${i + 1}`, ap: structuredClone(G.ap) };
      this.salvaPresto();
      return this.mandaGuardaroba(p);
    }
    if (m.a === 'scorda') { if (posto && G.compl[i]) { G.compl[i] = null; this.salvaPresto(); this.mandaGuardaroba(p); } return; }
    if (m.a === 'sblocca') {
      const V = typeof m.k === 'string' ? voce(m.k) : null;
      if (!V || !V.prezzo || ha(this.guardaHo(p), m.k)) return;
      if (p.ch.tael < V.prezzo) return this.err(p, 'Non hai abbastanza tael');
      p.ch.tael -= V.prezzo; p.selfDirty = true;
      this.trova(p, [m.k]); this.salvaPresto();
      return;
    }
    if (m.a !== 'metti' && m.a !== 'indossa') return;
    if (p.dead) return this.err(p, 'Prima rialzati');
    if (NOW() - (p.lastCombat || 0) < 4000) return this.err(p, 'Non mentre combatti');
    if (NOW() - (p.guardaDa || 0) < 400) return this.mandaGuardaroba(p);
    p.guardaDa = NOW();
    if (m.a === 'indossa') { if (posto && G.compl[i]) this.mettiAspetto(p, G.compl[i].ap); return; }
    this.mettiAspetto(p, m.ap);
  },

  // Una tinta dei Conciatori: il colore resta nel guardaroba, e intanto va sui drappi. Falso se ce li ha già di quel colore.
  tingi(p, colore) {
    const G = this.guardaDi(p), t = G.ap.t || {};
    if (t.dr === colore && this.guardaHo(p).has('t:' + colore)) return false;
    this.trova(p, ['t:' + colore], true);
    G.ap.t = { ...t, dr: colore };
    this.mandaGuardaroba(p);
    return true;
  },
  tintaDi(ch) { return (ch.gua && ch.gua.ap.t && ch.gua.ap.t.dr) || (ch.mest && ch.mest.tn) || null; },

  // ------------------------------------------------------------ comandi per le prove
  // /guardaroba (da solo apre la finestra) | tutto | niente | spoglia | caso | z.s=ombra4 z.m=- t.dr=giada a.sword=sword2 ba=- bc=sangue co=ombra au=corvi ac=viola dr=0
  comandoGuardaroba(p, a) {
    if (a[0] === 'tutto') { this.trova(p, Object.keys(voci()), true); this.mandaGuardaroba(p, true); return this.sys(p, 'Nel guardaroba adesso c\'è tutto.'); }
    if (a[0] === 'niente') { this.guardaLista(p).length = 0; this.trova(p, this.chiaviDi(p.ch), true); this.mettiAspetto(p, {}, true); return this.sys(p, 'Il guardaroba è quello di chi comincia da qui.'); }
    if (a[0] === 'spoglia') return void this.mettiAspetto(p, {}, true);
    if (a[0] === 'caso') {
      const uno = (l) => l[Math.floor(Math.random() * l.length)], cg = () => uno(Object.keys(ARMI_DI)) + uno([1, 2, 3, 4]), co = () => uno(Object.keys(COLORI));
      return void this.mettiAspetto(p, { z: Object.fromEntries([...'espmdbvgi'].map((k) => [k, cg()])), t: { st: co(), dr: co(), pi: co(), or: co(), cu: co() }, au: uno(Object.keys(AUREE)) }, true);
    }
    if (!a.length) return void this.mandaGuardaroba(p, true);
    const ap = structuredClone(this.guardaDi(p).ap);
    for (const q of a) {
      const [dove, v] = q.split('='), [s, k] = dove.split('.');
      if (v === undefined) continue;
      if (k) (ap[s] || (ap[s] = {}))[k] = v; else ap[s] = s === 'dr' ? +v : v;
    }
    this.mettiAspetto(p, ap, true);
    this.sys(p, `Guardaroba: ${JSON.stringify(this.guardaDi(p).ap)}. Uso: /guardaroba tutto | niente | spoglia | caso | z.s=ombra4 z.m=- t.dr=giada a.sword=sword2 ba=- bc=sangue au=corvi ac=viola dr=0`);
  },
};

export function installaGuardaroba(World) { Object.assign(World.prototype, metodi); }

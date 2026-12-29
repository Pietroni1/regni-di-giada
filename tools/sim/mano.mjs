// Quanto è bravo chi gioca (i segni: shared/segni.js). I bot di simula.mjs, farming.mjs, prova.mjs e boss.mjs scelgono qui la prossima tecnica e il
// momento in cui premerla. Un bot che sfrutta sempre tutto misura il massimo, non quello che farà un amico dell'autore: per tarare si guardano insieme
// almeno `buona`, `media` e `scarsa`.
//
//   --mano buona     prepara cinque segni (tre su un branco), scarica, prende i lampi, tiene lo Slancio (predefinita)
//   --mano media     scarica a due o tre segni, si accorge di un lampo su due, ogni tanto sbaglia colpo base e perde un attimo
//   --mano scarsa    preme quello che è acceso, a caso
//   (per prova.mjs e boss.mjs, e per tutti: variabile d'ambiente MANO)

export const MANI = {
  buona: { soglia: 5, branco: 3, lampo: 1, sbaglia: 0.04, perde: 0 },
  media: { soglia: 3, branco: 2, lampo: 0.55, sbaglia: 0.18, perde: 120 },
  scarsa: { caso: true, perde: 180 },
};

const ANTICIPO = 260;          // ms prima della fine del tempo globale in cui il bot preme la tecnica dopo: aspetta in coda sul server (CODA_MS)

export class Mano {
  constructor(nome = process.env.MANO || 'buona') {
    if (!MANI[nome]) throw new Error(`Mano sconosciuta: ${nome}. Ci sono: ${Object.keys(MANI).join(', ')}`);
    this.nome = nome;
    this.m = MANI[nome];
    this.finali = 0; this.vuoti = 0; this.segni = 0; this.lampi = 0; this.scoppi = 0; this.saltati = 0;
    this.sl = 0; this.slT = 0; this.slDa = 0; this.slVal = 0;
    this.visto = {};              // lampo → l'ha notato?
    this.libera();
  }

  // Niente in corso: si può premere subito.
  libera() { this.fine = 0; }

  // È partita una tecnica (messaggi `cd` e `cast`): `ms` = quanto manca alla prossima.
  parte(ms, ora) { this.fine = ora + ms - ANTICIPO + (this.m.perde ? ANTICIPO * 0.9 + Math.random() * this.m.perde : 0); }
  ora(t) { return t >= this.fine; }

  /**
   * La prossima tecnica del tempo globale.
   *   c   { f1, f2, fin, dan?, lampo, lampoSu, ritmo?, cura? }: colpo base singolo, ad area, finale, tecnica che segna un gruppo, id del lampo e il tasto che accende
   *   S   stato visto dal bot: ok(id), b(id) ms rimasti di un effetto, segni sul bersaglio, multi (più nemici), sup, ultimoBase, res, rmax, quasiMorto
   */
  scegli(S, c) {
    const M = this.m;
    if (M.caso) {
      const l = [c.f1, c.f2, c.fin, c.dan, S.sup].filter((id) => id && S.ok(id));
      return l[Math.floor(Math.random() * l.length)] || c.f1;
    }
    if (S.ok(S.sup)) return S.sup;
    for (const b of [c.lampo, 'occasione']) {
      if (!S.b(b)) { delete this.visto[b]; continue; }
      if (this.visto[b] === undefined) this.visto[b] = Math.random() < M.lampo;          // se ne accorge, o no, una volta sola
      const su = b === 'occasione' ? c.fin : c.lampoSu === 'base' ? (S.multi ? c.f2 : c.f1) : c.lampoSu || c.fin;
      if (this.visto[b] && !(c.cura && b === 'occasione') && S.ok(su)) return su;
    }
    const sbaglia = Math.random() < M.sbaglia;
    if (S.multi) {
      if (S.segni >= M.branco && S.ok(c.fin)) return c.fin;
      if (c.dan && S.ok(c.dan)) return c.dan;
      return S.ok(c.f2) && !sbaglia ? c.f2 : c.f1;
    }
    if ((S.segni >= M.soglia || (S.quasiMorto && S.segni >= 2)) && S.ok(c.fin)) return c.fin;
    if (c.dan && S.segni < 2 && S.ok(c.dan)) return c.dan;
    if (sbaglia && S.ok(c.f2)) return c.f2;
    return c.ritmo && S.ultimoBase === c.f1 ? c.f2 : c.f1;
  }

  // Un effetto del server che riguarda chi gioca: finali (con quanti segni, a vuoto), lampi, scoppi.
  detto(m) {
    if (m.k === 'sk' && m.mk !== undefined) { this.finali++; this.segni += m.mk; if (m.vu) this.vuoti++; }
    if (m.k === 'sk' && m.la) this.lampi++;
    if (m.k === 'scoppio') this.scoppi++;
    if (m.k === 'segni' && m.boom && m.da) this.saltati++;
  }
  // Quante tacche di Slancio, nel tempo.
  slancio(n, ora) {
    if (this.slDa) { this.sl += this.slVal * (ora - this.slDa); this.slT += ora - this.slDa; }
    this.slDa = ora; this.slVal = n || 0;
  }

  // Per le tabelle: segni in media per finale, finali a vuoto, Slancio medio, lampi presi, morti che scoppiano e nemici presi a catena.
  riassunto() {
    const n = this.finali || 1;
    return { finali: this.finali, segni: Math.round(this.segni / n * 10) / 10, vuoto: Math.round(this.vuoti / n * 100) + '%', slancio: Math.round((this.slT ? this.sl / this.slT : 0) * 10) / 10,
      lampi: this.lampi, scoppi: this.scoppi, saltati: this.saltati };
  }
}

// Con certe anime (shared/anime.js) si preme altro: col Dardo che rimbalza, in un branco conviene lui.
export const TASTI_ANIMA = { sasso: { f2: 'dardo_luce' } };

// I tasti di ogni Via, per i bot. `lampoSu`: quale tecnica accende il lampo ('base' = il colpo base che si sta usando); senza, il finale.
export const TASTI = {
  fulmine: { f1: 'squarcio', f2: 'fendente', fin: 'lama_tuono', lampo: 'scintilla' },
  montagna: { f1: 'squarcio', f2: 'fendente', fin: 'martello_monte', lampo: 'contraccolpo' },
  pugnali: { f1: 'colpo_rapido', f2: 'ventaglio', fin: 'taglio_finale', dan: 'danza_lame', lampo: 'nell_ombra' },
  arco: { f1: 'colpo_rapido', f2: 'ventaglio', fin: 'freccia_perforante', dan: 'pioggia_frecce', lampo: 'fuoco_rapido', lampoSu: 'pioggia_frecce' },
  ferro: { f1: 'pugno_ferro', f2: 'calcio_gru', fin: 'raffica', lampo: 'forma_perfetta', ritmo: true },
  loto: { f1: 'pugno_ferro', f2: 'calcio_gru', fin: 'vortice_interiore', lampo: 'rugiada' },
  tempesta: { f1: 'dardo_luce', f2: 'sfera_celeste', fin: 'giudizio_cielo', lampo: 'tempesta_imminente', lampoSu: 'base' },
  benedizione: { f1: 'dardo_luce', f2: 'sfera_celeste', fin: 'tocco_curativo', lampo: 'fonte_giada', cura: true },
};

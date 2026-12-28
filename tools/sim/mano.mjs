// Quanto è brava la mano di chi gioca (la Cadenza: shared/cadenza.js). I bot di simula.mjs, farming.mjs, prova.mjs e boss.mjs
// decidono qui quando premere la prossima tecnica. Un bot che va sempre a tempo misura il massimo, non quello che farà un amico
// dell'autore: per tarare si guardano insieme almeno `buona`, `calma` e `pesta`.
//
//   --mano maestro   sempre a tempo, e quasi sempre preciso            97% a tempo (±35 ms), il resto tardi
//   --mano buona     chi ha preso la mano (predefinita)                80% a tempo (±55), 5% presto, 15% tardi
//   --mano media     chi sta imparando                                 55% a tempo (±65), 12% presto, 33% tardi
//   --mano calma     aspetta sempre la fine del tempo globale: come si giocava prima della Cadenza, mai a tempo e mai presto
//   --mano pesta     preme il tasto cinque volte al secondo, sempre: inciampa a ogni colpo
//   (per prova.mjs e boss.mjs, e per tutti: variabile d'ambiente MANO)

export const MANI = {
  maestro: { bene: 0.97, presto: 0, scarto: 35 },
  buona: { bene: 0.80, presto: 0.05, scarto: 55 },
  media: { bene: 0.55, presto: 0.12, scarto: 65 },
  calma: { bene: 0, presto: 0, scarto: 0 },
  pesta: { bene: 0, presto: 1, scarto: 0, pesta: true },
};

const gauss = () => Math.sqrt(-2 * Math.log(1 - Math.random())) * Math.cos(2 * Math.PI * Math.random());

export class Mano {
  constructor(nome = process.env.MANO || 'buona') {
    if (!MANI[nome]) throw new Error(`Mano sconosciuta: ${nome}. Ci sono: ${Object.keys(MANI).join(', ')}`);
    this.nome = nome;
    this.m = MANI[nome];
    this.conto = { p: 0, t: 0, q: 0, l: 0, x: 0, h: 0, c: 0, '': 0 };
    this.massima = 0;
    this.libera();
  }

  // Niente in corso: si può premere subito (`c` = 0: il server vede che non c'è una battuta).
  libera() { this.b = null; this.da = 0; this.quando = 0; }

  // È partita una tecnica (messaggi `cd` e `cast`, campo `ba`): si decide quando premere la prossima.
  parte(ba, ora) {
    const [segno, svelto, pieno, quasi, onde, prima] = ba, m = this.m, r = Math.random();
    this.b = { segno, svelto, pieno, quasi, onde, prima }; this.da = ora;
    // cinque volte al secondo, sempre lo stesso tasto: la prima cade dove capita, le ribattute tolgono anche quella buona (CADENZA.ripete)
    if (m.pesta) this.quando = Math.random() * Math.max(5, Math.min(190, segno - prima - quasi - 5));
    else if (r < m.bene) this.quando = segno + 10 + gauss() * m.scarto;
    else if (r < m.bene + m.presto) this.quando = segno - 170 - Math.random() * 160;
    else this.quando = Math.max(segno + 230, pieno - 200 + Math.random() * 260);
    this.quando = Math.max(5, this.quando);
  }

  // È il momento di premere?
  ora(t) { return !this.b || t >= this.da + this.quando; }

  // Che cosa mandare nel campo `c`: l'istante scelto dalla mano, non quello in cui il giro del bot se n'è accorto.
  c(t) {
    if (!this.b) return 0;
    const ms = Math.round(t - this.da > this.quando + 400 ? t - this.da : this.quando);
    return ms;
  }

  // Il giudizio del server (`fx` `cad`).
  detto(m) { this.conto[m.q] = (this.conto[m.q] || 0) + 1; this.massima = Math.max(this.massima, m.n || 0); }

  // Una riga per le tabelle: quota a tempo (di cui precisi), presto, tardi, Cadenza più lunga.
  riassunto() {
    const k = this.conto, n = k.p + k.t + k.q + k.l + k.x || 1, pc = (v) => Math.round(v / n * 100) + '%';
    return { tempo: pc(k.p + k.t), precisi: pc(k.p), presto: pc(k.x), tardi: pc(k.l + k.q), massima: this.massima, contrattempi: k.c, barcollate: k.h };
  }
}

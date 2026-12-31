// Il Mercato delle Lanterne: sei banchi lungo la strada che entra nel villaggio, uguali nei tre regni (i mercanti non hanno regno). Tre sono di chi gioca, e restano aperti anche quando lui non
// c'è; negli altri tre ogni giorno arrivano dei forestieri, che vendono e cercano: così il mercato vive anche in quattro amici.
// Nessun import: lo importa data.js (che aggiunge i PNG alle NPC_ROLES). La logica è in server/mercato.js, la finestra in godot/script/mercato.gd, la nota in note/mercato.md.

export const NPC_MERCATO = {
  banditore: { name: 'Banditrice Nao', title: 'Mercato delle Lanterne' },
  banco: { name: 'Banco vuoto', title: '' },
  forestiero: { name: 'Forestiero', title: 'Di passaggio' },
};

export const MERCATO = {
  gabella: 5, meta: 2.5,                 // in % sul venduto; metà per chi è in una casata del settimo grado
  posti: 8,                              // cose in vendita a testa
  giorni: 5,                             // poi tornano a chi le ha messe
  prezzoMax: 50000000,
  note: 20,                              // vendite che si ricordano a chi non c'era
  poco: 0.05,                            // quello che un mercante dei villaggi dà, sul solito, per una cosa che «vale poco» (`nv`): fatta su misura, o comprata dai forestieri. Sennò diventava una zecca
};

// Il sacchetto di Tre Monete: un pezzo della propria classe e del proprio livello, della rarità che capita (in %, da comune a leggendario). Costa secondo il livello.
export const SACCHETTO = { prezzo: (lvl) => 400 + 260 * lvl, rarita: [38, 32, 20, 8.5, 1.5], alGiorno: 12 };

// `vende`: [oggetto, quanti per volta, prezzo, quante volte al giorno in tutto il server] · `sacchetti` · `lame`: pezzi unici di quel giorno, tirati a sorte · `cerca`: [oggetto, quanto lo paga
// l'uno, quanti ne prende a testa al giorno]; di quelli che cerca, ogni giorno due. `detto`: quello che dice quando ci si ferma.
export const FORESTIERI = {
  sesamo: {
    nome: 'Nonna Sesamo', sesso: 'f', detto: '«Assaggia pure. Se cadi, era l\'altro vaso.»',
    vende: [['ginseng_g', 10, 3000, 6], ['loto_g', 10, 3000, 6], ['pergamena_ritorno', 5, 600, 6]],
    cerca: [['cappella_fungo', 620, 20], ['pelle_serpe', 930, 15], ['zanna_lupo', 60, 40], ['vello_nevi', 440, 20], ['erba_brace', 55, 40], ['orchidea_nebbia', 150, 20]],
  },
  kin: {
    nome: 'Kin lo Zoppo', sesso: 'm', detto: '«Ferro. L\'ho portato io, su questa gamba qui.»',
    vende: [['minerale_ferro', 10, 3400, 6], ['frammento_obelisco', 2, 3200, 5], ['sigillo_fabbro', 1, 17500, 3], ['scalpello', 1, 1700, 4]],
    cerca: [['minerale_ferro', 320, 40], ['scheggia_lama', 260, 20], ['coccio_terracotta', 230, 30], ['frammento_obelisco', 1250, 10], ['argento_rugiada', 160, 20]],
  },
  moneta: {
    nome: 'Tre Monete', sesso: 'm', detto: '«Testa, croce, o quella che cade in piedi. Un sacchetto, un prezzo.»',
    vende: [['pietra_affinamento', 2, 5600, 4]], sacchetti: true,
    cerca: [['benda_bandito', 120, 30], ['squama_specchio', 1750, 10], ['polvere_trono', 1250, 15]],
  },
  vedova: {
    nome: 'La Vedova delle Gemme', sesso: 'f', detto: '«Le portava lui. Io non le ho mai messe.»',
    vende: [['gemma_rubino_1', 1, 2900, 3], ['gemma_zaffiro_1', 1, 2900, 3], ['gemma_giada_1', 1, 2900, 3], ['gemma_onice_1', 1, 2900, 3], ['gemma_perla_2', 1, 21000, 1]],
    cerca: [['gemma_ambra_0', 480, 10], ['gemma_onice_0', 480, 10], ['gemma_perla_0', 480, 10], ['squama_specchio', 1800, 10], ['quarzo_fonte', 60, 40], ['ametista_velata', 155, 20]],
  },
  cieco: {
    nome: 'Il Cieco delle Lame', sesso: 'm', detto: '«Di questa non ti dico com\'è. Te lo dice lei.»',
    vende: [], lame: 4,
    cerca: [['scheggia_lama', 280, 20], ['pelle_cinghiale', 75, 30], ['pelle_serpe', 950, 15]],
  },
  bottone: {
    nome: 'Signora Bottone', sesso: 'f', detto: '«Ce n\'è uno che manca a tutti. Il difficile è trovare la giacca.»',
    vende: [['pergamena_mutamento', 1, 6800, 4], ['tomo_tecnica', 1, 6400, 4], ['pietra_affinamento', 1, 2900, 6]],
    cerca: [['pelle_cinghiale', 80, 30], ['vello_nevi', 460, 20], ['benda_bandito', 130, 30], ['cuoio_grezzo', 50, 40], ['cuoio_spesso', 140, 20]],
  },
};
// Chi c'è oggi, e che cosa cerca: esce dal numero del giorno, uguale per tutti.
export function forestieriDi(giorno) {
  let s = (Math.imul(giorno + 77, 2654435761) >>> 0) || 1;
  const caso = (k) => { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 9) % k; };
  const tutti = Object.keys(FORESTIERI), out = [];
  while (out.length < 3) out.push(tutti.splice(caso(tutti.length), 1)[0]);
  return out.map((id) => { const c = FORESTIERI[id].cerca.slice(), due = []; while (due.length < 2 && c.length) due.push(c.splice(caso(c.length), 1)[0]); return { id, cerca: due }; });
}
